local _, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Swing timer (warriors only, off until turned on)
-- A bar for each hand that shows how far its current swing is, with the hand's
-- name on the left and the seconds left on the right ("Ready" between swings).
--   swings     the game says when a swing starts and how long it takes
--              (PLAYER_SWING). Attack speed is secret in combat, so haste
--              shows from the next swing there; out of combat a running swing
--              keeps the share it has done and takes the new length.
--   weapons    changing a weapon restarts both hands. A new weapon's length
--              can't be read in combat, so the length of the last swing (or
--              attack speed) seen with that weapon since login is used; a
--              weapon not seen yet shows "Ready" until its first swing.
--   parry      parrying an attack takes 40% of the swing's length off the
--              main hand's time left, down to 20% of the length.
--   Slam       a finished Slam restarts both hands, unless the player has
--              Improved Slam. The end of the main-hand bar can be marked,
--              where a Slam started then would land with or after the swing,
--              with a line a global cooldown before the swing.
--   queue      the bars change color while Heroic Strike or Cleave waits for
--              the next swing.
-- It has its own Edit Mode spot or snaps to the top or bottom of the rage bar
-- (swingSnap), and uses the rage bar style's texture. Moved and set up in Edit
-- Mode as "WU Swing Timer"; its switch, colors and effects are on the Swing
-- Timer sub-tab under General on the options page. It always shows in Edit
-- Mode (faded when off). It only draws; nothing is cast or queued.
-- Events: PLAYER_SWING, UNIT_ATTACK_SPEED, UNIT_SPELLCAST_SUCCEEDED (player),
--   UNIT_COMBAT (player; target is for Alerts.lua), WEAPON_SLOT_CHANGED,
--   SPELLS_CHANGED, TRAIT_CONFIG_UPDATED, PLAYER_ENTERING_WORLD
-- SavedVariables: swingOff, swingLayouts, swingSnap, swingWidth, swingHeight,
--   swingTextSize, swingHideTwoHand, swingHideDual, swingHideOne,
--   swingOffHand, swingFill, swingHideNames, swingHideTime,
--   swingCombatOnly, swingCombatAlpha, swingOocAlpha, swingMainColor, swingOffColor, swingTextColor,
--   swingQueueOn, swingHeroicColor, swingCleaveColor, swingSlam, swingSlamMs,
--   swingSlamLineOff, swingSlamColor, swingSparkOff, swingBorderOff, swingFade
--------------------------------------------------------------------------------
local ATTACK, HEROIC_STRIKE, CLEAVE, SLAM, IMPROVED_SLAM = 6603, 78, 845, 1464, 12862 -- rank 1 spell IDs
local PARRY_CUT, PARRY_FLOOR = 0.4, 0.2 -- shares of the swing's length
local GCD = 1.5
local FADE = 0.3 -- seconds to fade from hidden to full opacity
local GAP = 3 -- pixels between the bars
local WHITE = "Interface\\Buttons\\WHITE8X8"
local FONT = "Fonts\\FRIZQT__.TTF"
local DEFAULT_POS = { point = "CENTER", x = 0, y = -120 }
-- The setting that hides the timer with each kind of worn weapon.
local HIDE = { twohand = "swingHideTwoHand", dual = "swingHideDual", one = "swingHideOne" }

-- Each hand: inventory slot, name on the bar, color setting and swingQueueOn
-- choice. Filled in later: item, the worn item's ID (0 = none), and start and
-- length of its last swing (length nil = not known yet).
local MAIN = { slot = 16, label = "Main hand", color = "swingMainColor", key = "main", start = 0 }
local OFF = { slot = 17, label = "Off hand", color = "swingOffColor", key = "off", start = 0 }
local HANDS = { MAIN, OFF }
local BY_TYPE = { [Enum.PlayerSwingType.MainHand] = MAIN, [Enum.PlayerSwingType.OffHand] = OFF }

local holder, PlacePosition, offSpark, slamZone, slamLine
local alpha = 1
local worn = "one" -- "twohand", "dual" or "one" (one weapon or none)
local lengths = {} -- [item ID] = last swing length seen with it
local heroic, cleave -- spell ID of the player's rank, nil if not learned
local slamName -- Slam's name while it restarts swings, nil if not learned or with Improved Slam

--------------------------------------------------------------------------------
-- Swings
--------------------------------------------------------------------------------
-- Seconds left of hand's swing; 0 when it is ready.
local function Left(hand)
  return hand.length and math.max(0, hand.start + hand.length - GetTime()) or 0
end

-- Seconds left of the main hand's swing, 0 when it is ready, nil while its
-- length isn't known. Used by the not attacking alert, also with the timer off.
function ns.MainSwingLeft()
  return MAIN.length and Left(MAIN)
end

local function Swung(duration, swingType)
  local hand = BY_TYPE[swingType]
  if not hand then return end -- a ranged swing
  hand.start, hand.length, lengths[hand.item] = GetTime(), duration, duration
end

-- Starts both hands' swings over, at the length last seen with each weapon.
local function Restart()
  for _, hand in ipairs(HANDS) do
    hand.start, hand.length = GetTime(), lengths[hand.item]
  end
end

-- Gives hand its new attack speed, unless it is secret (in combat) or nil (no
-- weapon there). A running swing keeps its share done; a ready one stays ready.
local function SetSpeed(hand, speed)
  if issecretvalue(speed) or not speed then return end
  if hand.length then
    local left = Left(hand)
    local share = left > 0 and left / hand.length or 0
    hand.start = GetTime() - (1 - share) * speed
  end
  hand.length, lengths[hand.item] = speed, speed
end

local function ReadSpeeds()
  local main, off = UnitAttackSpeed("player")
  SetSpeed(MAIN, main)
  SetSpeed(OFF, off)
end

-- hand's item's equip type, or nil with nothing there.
local function EquipType(hand)
  return hand.item > 0 and C_Item.GetItemInventoryTypeByID(hand.item) or nil
end

-- Reads the worn weapons; returns true if either changed.
local function ReadWeapons()
  local changed = false
  for _, hand in ipairs(HANDS) do
    local item = GetInventoryItemID("player", hand.slot) or 0
    changed = changed or item ~= hand.item
    hand.item = item
  end
  local T, off = Enum.InventoryType, EquipType(OFF)
  if off == T.IndexWeaponType or off == T.IndexWeaponoffhandType then
    worn = "dual"
  else
    worn = EquipType(MAIN) == T.Index2HweaponType and "twohand" or "one"
  end
  return changed
end

-- Restarts the swings if a weapon changed. The speeds are read first, so out
-- of combat the restart has the new weapon's length.
local function CheckWeapons()
  if not ReadWeapons() then return end
  ReadSpeeds()
  Restart()
  ns.RefreshSwingTimer()
end

local function Parried(unit, action)
  if unit ~= "player" or issecretvalue(action) or action ~= "PARRY" then return end
  local left, length = Left(MAIN), MAIN.length
  if left > 0 and left > PARRY_FLOOR * length then
    left = math.max(left - PARRY_CUT * length, PARRY_FLOOR * length)
    MAIN.start = GetTime() + left - length
  end
end

--------------------------------------------------------------------------------
-- Spells and talents
--------------------------------------------------------------------------------
-- True if the player has put points in Improved Slam.
local function HasImprovedSlam()
  local config = C_ClassTalents.GetActiveConfigID()
  local info = config and C_Traits.GetConfigInfo(config)
  for _, tree in ipairs(info and info.treeIDs or {}) do
    for _, id in ipairs(C_Traits.GetTreeNodes(tree) or {}) do
      local node = C_Traits.GetNodeInfo(config, id)
      for _, entryID in ipairs(node and node.activeRank > 0 and node.entryIDs or {}) do
        local entry = C_Traits.GetEntryInfo(config, entryID)
        local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
        if definition and definition.spellID == IMPROVED_SLAM then return true end
      end
    end
  end
  return false
end

local function ReadSpells()
  local ranks = {}
  ns.EachSpell(function(id, name) ranks[name] = id end)
  heroic, cleave = ranks[C_Spell.GetSpellName(HEROIC_STRIKE)], ranks[C_Spell.GetSpellName(CLEAVE)]
  local name = C_Spell.GetSpellName(SLAM)
  slamName = ranks[name] and not HasImprovedSlam() and name or nil
end

-- The color for the queued next-swing attack, or nil while none is queued.
local function QueueColor()
  if heroic and C_Spell.IsCurrentSpell(heroic) then return db.swingHeroicColor end
  if cleave and C_Spell.IsCurrentSpell(cleave) then return db.swingCleaveColor end
end

--------------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------------
-- How full a bar is (0 to 1) with left seconds to go of a length-second swing.
local function Fill(left, length)
  local share = left > 0 and math.min(1, left / length) or 0
  return db.swingFill == "empty" and share or 1 - share
end

-- Centers texture tex on the point where bar is fill (0 to 1) full.
local function Put(tex, bar, fill)
  tex:SetPoint("CENTER", bar, "LEFT", fill * bar:GetWidth(), 0)
end

-- Draws hand's bar; returns its color and how full it is, for the off hand's
-- spark on the main-hand bar. queued: the queued attack's color, or nil.
local function DrawHand(hand, queued)
  local bar, left = hand.bar, Left(hand)
  local on = db.swingQueueOn
  local c = queued and (on == "both" or on == hand.key) and queued or db[hand.color]
  local fill = Fill(left, hand.length)
  bar:SetStatusBarColor(c.r, c.g, c.b)
  bar:SetValue(fill)
  Put(bar.spark, bar, fill)
  bar.spark:SetShown(left > 0 and not db.swingSparkOff)
  if left > 0 then bar.time:SetFormattedText("%.1f", left) else bar.time:SetText("Ready") end
  return c, fill
end

-- Draws the Slam mark at the swing's end of the main-hand bar, and the line.
local function DrawSlam()
  local length = MAIN.length
  local on = slamName and length and (db.swingSlam == "any" or db.swingSlam == "twohand" and worn == "twohand") or false
  slamZone:SetShown(on and db.swingSlamMs > 0)
  slamLine:SetShown(on and not db.swingSlamLineOff and length > GCD)
  if not on then return end
  local from, to = Fill(db.swingSlamMs / 1000, length), Fill(0)
  slamZone:SetWidth(math.abs(to - from) * MAIN.bar:GetWidth())
  Put(slamZone, MAIN.bar, (from + to) / 2)
  Put(slamLine, MAIN.bar, Fill(GCD, length))
end

-- The opacity the timer should have now. Edit Mode ignores the settings, so
-- the timer can always be found there.
local function WantedAlpha()
  if LEM:IsInEditMode() then return db.swingOff and 0.4 or 1 end
  if db.swingFade and not C_Spell.IsCurrentSpell(ATTACK) then return 0 end
  if UnitAffectingCombat("player") then return db.swingCombatAlpha / 100 end
  return db.swingCombatOnly and 0 or db.swingOocAlpha / 100
end

-- Runs every frame while the timer is shown.
local function Draw(_, elapsed)
  local step = elapsed / FADE
  alpha = math.max(alpha - step, math.min(alpha + step, WantedAlpha()))
  holder:SetAlpha(alpha)
  local queued = QueueColor()
  DrawHand(MAIN, queued)
  local c, fill = DrawHand(OFF, queued)
  offSpark:SetColorTexture(c.r, c.g, c.b)
  Put(offSpark, MAIN.bar, fill)
  DrawSlam()
end

--------------------------------------------------------------------------------
-- Layout and Edit Mode
--------------------------------------------------------------------------------
-- Anchors the timer to the rage bar, clear of its border art and mark values,
-- and returns true; does nothing and returns false when not set to snap. Both
-- corners are anchored, so it follows the rage bar's moves and width.
local function Snap()
  if db.swingSnap == "none" then return false end
  local rageBar, _, above, below = ns.RageBarEdges()
  holder:ClearAllPoints()
  if db.swingSnap == "top" then
    holder:SetPoint("BOTTOMLEFT", rageBar, "TOPLEFT", 0, above)
    holder:SetPoint("BOTTOMRIGHT", rageBar, "TOPRIGHT", 0, above)
  else
    holder:SetPoint("TOPLEFT", rageBar, "BOTTOMLEFT", 0, -below)
    holder:SetPoint("TOPRIGHT", rageBar, "BOTTOMRIGHT", 0, -below)
  end
  return true
end

-- Applies every swing timer setting; used when built, after a setting, a
-- weapon or Edit Mode changes, when the rage bar's look or size changes (see
-- RageBar.lua) and after /wu reset.
function ns.RefreshSwingTimer()
  if not PlacePosition then return end -- not built (druids)
  local height = db.swingHeight
  local offHand = worn == "dual" and db.swingOffHand or "hidden"
  holder:SetSize(db.swingWidth, offHand == "bar" and 2 * height + GAP or height)
  PlacePosition()
  local _, texture = ns.RageBarEdges()
  local text = db.swingTextColor
  for _, hand in ipairs(HANDS) do
    local bar = hand.bar
    bar:SetHeight(height)
    bar:SetStatusBarTexture(texture)
    bar.spark:SetHeight(height)
    bar.border:SetShown(not db.swingBorderOff)
    for _, fs in ipairs({ bar.name, bar.time }) do
      fs:SetFont(FONT, db.swingTextSize, "OUTLINE")
      fs:SetTextColor(text.r, text.g, text.b)
    end
    bar.name:SetText(hand.label) -- after SetFont: text needs a font
    bar.name:SetShown(not db.swingHideNames)
    bar.time:SetShown(not db.swingHideTime)
  end
  OFF.bar:SetShown(offHand == "bar")
  offSpark:SetShown(offHand == "spark")
  local slam = db.swingSlamColor
  for _, tex in ipairs({ offSpark, slamZone, slamLine }) do tex:SetHeight(height) end
  for _, tex in ipairs({ slamZone, slamLine }) do tex:SetColorTexture(slam.r, slam.g, slam.b) end
  alpha = WantedAlpha()
  holder:SetShown(LEM:IsInEditMode() or not db.swingOff and not db[HIDE[worn]])
  Draw(nil, 0)
end

local function RegisterEditMode()
  local T, Choices, Apply = LEM.SettingType, ns.EditModeChoices, ns.RefreshSwingTimer
  local function Off() return db.swingOff end
  local function Option(kind, name, key, extra, disabled)
    return ns.EditModeOption(kind, name, key, Apply, disabled or Off, extra)
  end
  local percent = { minValue = 0, maxValue = 100, valueStep = 5 }
  PlacePosition = ns.AddEditModeFrame(holder, "swingLayouts", DEFAULT_POS, "WU Swing Timer", {
    ns.EditModeOption(T.Checkbox, "Disable Swing Timer", "swingOff", Apply),
    Option(T.Checkbox, "Only Show in Combat", "swingCombatOnly"),
    Option(T.Dropdown, "Snap To", "swingSnap", Choices("swingSnap")),
    Option(T.Slider, "Bar Width", "swingWidth", { minValue = 100, maxValue = 500, valueStep = 1 },
      function() return db.swingOff or db.swingSnap ~= "none" end),
    Option(T.Slider, "Bar Height", "swingHeight", { minValue = 8, maxValue = 40, valueStep = 1 }),
    Option(T.Slider, "Text Size", "swingTextSize", { minValue = 6, maxValue = 24, valueStep = 1 }),
    Option(T.Checkbox, "Hide With a Two-Hander", "swingHideTwoHand"),
    Option(T.Checkbox, "Hide While Dual-Wielding", "swingHideDual"),
    Option(T.Checkbox, "Hide With One Weapon", "swingHideOne"),
    Option(T.Dropdown, "Off-Hand", "swingOffHand", Choices("swingOffHand")),
    Option(T.Dropdown, "Bars", "swingFill", Choices("swingFill")),
    Option(T.Checkbox, "Hide Weapon Names", "swingHideNames"),
    Option(T.Checkbox, "Hide Time Left", "swingHideTime"),
    Option(T.Slider, "In Combat Opacity (%)", "swingCombatAlpha", percent),
    Option(T.Slider, "Out of Combat Opacity (%)", "swingOocAlpha", percent,
      function() return db.swingOff or db.swingCombatOnly end),
  }, Apply, Snap)
end

--------------------------------------------------------------------------------
-- Building the bars
--------------------------------------------------------------------------------
-- Texture width pixels wide over bar's fill; level orders the ones on a bar.
local function Mark(bar, width, level)
  local tex = bar:CreateTexture(nil, "ARTWORK", nil, level)
  tex:SetWidth(width)
  return tex
end

-- One hand's bar along the edge ("TOP" or "BOTTOM") of the holder.
local function MakeBar(hand, edge)
  local bar = CreateFrame("StatusBar", nil, holder)
  bar:SetPoint(edge .. "LEFT")
  bar:SetPoint(edge .. "RIGHT")
  bar:SetMinMaxValues(0, 1)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.05, 0.04, 0.03, 0.8)
  bar.spark = Mark(bar, 2, 4)
  bar.spark:SetColorTexture(1, 1, 1, 0.9)
  bar.border = CreateFrame("Frame", nil, bar, "BackdropTemplate")
  bar.border:SetAllPoints()
  bar.border:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
  bar.border:SetBackdropBorderColor(0, 0, 0)
  bar.time = bar:CreateFontString(nil, "OVERLAY")
  bar.time:SetPoint("RIGHT", -4, 0)
  bar.name = bar:CreateFontString(nil, "OVERLAY")
  bar.name:SetPoint("LEFT", 4, 0)
  hand.bar = bar
end

function ns.BuildSwingTimer()
  holder = CreateFrame("Frame", nil, UIParent)
  holder:SetClampedToScreen(true)
  MakeBar(MAIN, "TOP")
  MakeBar(OFF, "BOTTOM")
  slamZone, slamLine, offSpark = Mark(MAIN.bar, 0, 1), Mark(MAIN.bar, 2, 2), Mark(MAIN.bar, 4, 3)
  holder:SetScript("OnUpdate", Draw)

  ns.On("PLAYER_SWING", Swung)
  ns.On("UNIT_ATTACK_SPEED", ReadSpeeds)
  ns.On("UNIT_COMBAT", Parried, "player", "target") -- target: keeps Alerts.lua's unit
  ns.On("UNIT_SPELLCAST_SUCCEEDED", function(_, _, spellID)
    if slamName and not issecretvalue(spellID) and C_Spell.GetSpellName(spellID) == slamName then Restart() end
  end)
  ns.On("WEAPON_SLOT_CHANGED", CheckWeapons)
  ns.On("SPELLS_CHANGED", ReadSpells)
  ns.On("TRAIT_CONFIG_UPDATED", ReadSpells)
  ns.On("PLAYER_ENTERING_WORLD", function()
    CheckWeapons() -- WEAPON_SLOT_CHANGED doesn't always fire after a loading screen
    ReadSpeeds()
    ReadSpells()
  end)

  ReadWeapons()
  RegisterEditMode()
  ns.RefreshSwingTimer()
end
