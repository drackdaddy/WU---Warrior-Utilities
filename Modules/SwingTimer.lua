-- Copyright (C) LeftHandGlove, WatchYourSixx, Skad (WeaponSwingTimer)
-- Changed for WU - Warrior Utilities by Drackus, 2026-12-15: reduced to the
-- warrior's own swings on WoW: Forever and rewritten to fit WU.
--
-- This file is free software: you can redistribute it and/or modify it under
-- the terms of the GNU General Public License version 3 as published by the
-- Free Software Foundation. It is distributed in the hope that it will be
-- useful, but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See
-- Licenses/WeaponSwingTimer.txt for the license.
local _, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Swing timer (warriors only, off until turned on)
-- Adapted from WeaponSwingTimer 3.1.0 by LeftHandGlove, WatchYourSixx and Skad
-- (GPL v3), without its other classes, ranged, target and cast bars, profiles,
-- translations and own windows.
-- A bar for the main hand and one for the off hand, each showing how far that
-- hand's swing is:
--   swings     the game reports each swing and its length (PLAYER_SWING), so
--              nothing is guessed from the combat log. The main hand's length
--              also gives the off hand's, as haste speeds up both alike.
--   haste      a change of attack speed rescales the running swing. The game
--              hides attack speed from addons in combat, so in a fight a
--              change shows from the next swing.
--   parry      a parry of yours brings the main hand's swing forward.
--   casts      a finished cast (Slam without Improved Slam) and some potions
--              restart both swings.
--   swaps      a weapon swap restarts both swings.
--   off hand   waits at 45% of its swing while you aren't attacking.
-- The bars turn another color while Heroic Strike or Cleave is queued, and the
-- main hand bar can mark the moment to start Slam (a fixed time before the
-- swing) and one global cooldown before the swing. They only show what is
-- happening: nothing is cast, queued or suggested.
-- The bars are anchored to the rage bar's top or bottom edge, as wide as it is
-- (swingSnap), or to their own spot in Edit Mode ("WU Swing Timer"). They use
-- the rage bar style's texture.
-- Times are kept as moments (GetTime), so the bars stay right while hidden.
-- Events: PLAYER_SWING, UNIT_ATTACK_SPEED, WEAPON_SLOT_CHANGED,
--   UNIT_INVENTORY_CHANGED, PLAYER_ENTERING_WORLD, PLAYER_TARGET_CHANGED,
--   UNIT_COMBAT (player), UNIT_SPELLCAST_START, UNIT_SPELLCAST_SUCCEEDED,
--   UNIT_SPELLCAST_INTERRUPTED, UI_ERROR_MESSAGE, SPELLS_CHANGED,
--   PLAYER_TALENT_UPDATE
-- SavedVariables: swingOff, swingSnap, swingLayouts, swingOneHandOff,
--   swingDualOff, swingTwoHandOff, swingOffhand, swingFill, swingNameOff,
--   swingTimeOff, swingSparkOff, swingBorderOff, swingFadeOff, swingPushOff,
--   swingWidth, swingHeight, swingFont, swingAlpha, swingOocAlpha,
--   swingMainColor, swingOffColor, swingTextColor, swingQueue,
--   swingHeroicColor, swingCleaveColor, swingSlam, swingSlamMs,
--   swingSlamGcdOff, swingSlamColor
--------------------------------------------------------------------------------
local FONT = "Fonts\\FRIZQT__.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
local EDGE = { 0.32, 0.28, 0.22, 1 } -- border, as on the Modern rage bar
local GAP = 2 -- pixels between the two bars, and between them and the rage bar
local DEFAULT_POS = { point = "CENTER", x = 0, y = -215 }

local ATTACK = 6603 -- auto attack
local SLAM, IMPROVED_SLAM = 1464, 12862 -- rank 1; the talent
local GCD = 1.5 -- seconds
local QUEUED = { -- every rank of the attacks that wait for the next swing
  swingHeroicColor = { 78, 284, 285, 1608, 11564, 11565, 11566, 11567 },
  swingCleaveColor = { 845, 7369, 11608, 11609, 20569 },
}
local QUEUE_CHECK = 0.05 -- seconds between checks for a queued attack

local IDLE_OFF = 0.45 -- share of its swing the off hand waits at while not attacking
local SWAP_OFF = { dual = 0.5, two = 0.55 } -- the off hand's head start after a swap, by what was worn before
local PARRY_DELAY = 0.5 -- seconds the game's parry message can trail the parry
local PUSH_AFTER, PUSH_LEFT = 0.1, 0.4 -- a failed swing this late is tried again this much later
local IDLE_WAIT, FADE = 1, 1 -- seconds idle before the bars fade, and the fade's length

-- Instant item spells that restart the swing: Oil of Immolation and potions.
local RESETS = {
  [11350] = true, [439] = true, [440] = true, [441] = true, [2024] = true, [2370] = true, [4042] = true,
  [11387] = true, [17534] = true, [21393] = true, [21394] = true, [22729] = true,
}
-- Casts that leave the swing alone: Slam with Improved Slam, and explosives.
local NO_RESET = {}
for _, id in ipairs({
  1310196, 1310197, 1310198, 1310199, 1310200,
  4054, 4061, 4062, 4064, 4065, 4066, 4067, 4068, 4069, 8331, 12419, 12421, 12543, 12562, 13241, 19769, 19784,
  19821, 23000, 23063,
}) do NO_RESET[id] = true end

local mover, holder, PlacePosition
-- Each hand: start (when its swing began), speed (the swing's length), base
-- (the weapon's own speed, nil when unknown) and its frames.
local main, off = { key = "main", start = 0, speed = 2 }, { key = "off", start = 0, speed = 2 }
local slam = {}
local worn -- item IDs in the weapon slots, nil until first read
local twoHand, dual = false, false
local haste = 1 -- swing length / the weapon's own speed
local attacking, lastAttack = false, 0
local cast, castStart -- the spell being cast and when it began
local failed = false -- the last swing failed (out of range or facing away)
local queued, queueWait = nil, 0 -- the queued attack's color key; when to check next
local slamKnown = false

--------------------------------------------------------------------------------
-- Weapons and swings
--------------------------------------------------------------------------------
local speeds = {} -- [item ID] = the weapon's own speed, from its tooltip

-- The weapon's own speed (2 bare-handed), or nil when its tooltip has none.
-- It is the line's right text, such as "Speed 2.60", in any language.
local function BaseSpeed(id)
  if not id then return 2 end
  if not speeds[id] then
    local tip = C_TooltipInfo.GetItemByID(id)
    for _, line in ipairs(tip and tip.lines or {}) do
      local whole, part = (line.rightText or ""):match("(%d+)[%.,](%d%d)$")
      if whole then speeds[id] = tonumber(whole .. "." .. part) end
    end
  end
  return speeds[id]
end

-- Gives a hand a new swing length, keeping the share of the swing done.
local function Rescale(hand, speed)
  local now = GetTime()
  hand.start = now - (now - hand.start) * speed / hand.speed
  hand.speed = speed
end

-- Takes both swing lengths from the game, unless it hides them (in combat).
local function ReadSpeeds()
  local m, o = UnitAttackSpeed("player")
  if issecretvalue(m) or m <= 0 then return end
  Rescale(main, m)
  if dual and o and o > 0 then Rescale(off, o) end
  if main.base then haste = m / main.base end
end

-- Keeps the off hand's swing from being further along than IDLE_OFF.
local function HoldOffHand()
  off.start = math.max(off.start, GetTime() - IDLE_OFF * off.speed)
end

-- Reads the weapons worn. If one changed, both swings restart; Forever gives
-- the off hand a head start that depends on what was worn before, and without
-- a weapon to take over from it waits for the main hand.
local function ReadWeapons()
  local ids = { GetInventoryItemID("player", 16) or 0, GetInventoryItemID("player", 17) or 0,
    GetInventoryItemID("player", 18) or 0 }
  if worn and worn[1] == ids[1] and worn[2] == ids[2] and worn[3] == ids[3] then return end
  local first, hadTwo, hadDual = not worn, twoHand, dual
  worn = ids
  local T = Enum.InventoryType
  local offType = ids[2] > 0 and C_Item.GetItemInventoryTypeByID(ids[2])
  twoHand = ids[1] > 0 and C_Item.GetItemInventoryTypeByID(ids[1]) == T.Index2HweaponType
  dual = offType == T.IndexWeaponType or offType == T.IndexWeaponoffhandType
  main.base = BaseSpeed(ids[1] > 0 and ids[1])
  off.base = dual and BaseSpeed(ids[2])
  if main.base then main.speed = main.base * haste end
  if off.base then off.speed = off.base * haste end
  if not first then
    local now = GetTime()
    main.start = now
    local done = hadDual and SWAP_OFF.dual or hadTwo and SWAP_OFF.two
    off.start = now - (done and done * off.speed or off.speed / 2 - main.speed)
  end
  ns.PlaceSwing()
end

-- A hand swung and its next swing takes duration seconds. Haste is the same
-- for both hands, so the other hand's length follows from it.
local function Swing(hand, duration)
  local other = hand == main and off or main
  hand.start, hand.speed = GetTime(), duration
  failed = false
  if hand.base then
    haste = duration / hand.base
    if dual and other.base then Rescale(other, other.base * haste) end
  end
end

-- A parry takes 40% of the swing off the main hand's wait, down to 20% left.
-- The game tells addons late, so the limit allows for PARRY_DELAY, and a parry
-- heard sooner than that after a swing belongs to the swing before.
local function Parry()
  local now = GetTime()
  local done, limit = now - main.start, 0.8 * main.speed + PARRY_DELAY
  if done >= PARRY_DELAY and done < limit then
    main.start = now - math.min(done + 0.4 * main.speed, limit)
  end
end

-- A finished cast restarts both swings. An instant spell only does when it is
-- one of RESETS.
local function CastDone(spellID)
  if issecretvalue(spellID) then return end
  if RESETS[spellID] or spellID == cast and not NO_RESET[spellID] then
    main.start = GetTime()
    off.start = main.start
  end
  if spellID == cast then cast = nil end
end

-- A cast that is stopped after the main hand was due lost that swing: the next
-- one counts from when it was due.
local function CastStopped(spellID)
  if issecretvalue(spellID) or spellID ~= cast then return end
  local due = math.max(main.start + main.speed, castStart)
  if attacking and due < GetTime() and not NO_RESET[spellID] then main.start = due end
  cast = nil
end

-- Puts a hand whose swing failed and is overdue PUSH_LEFT seconds from ready.
local function PushBack(hand, now)
  if now - hand.start - hand.speed > PUSH_AFTER then hand.start = now - hand.speed + PUSH_LEFT end
end

--------------------------------------------------------------------------------
-- Slam
--------------------------------------------------------------------------------
-- True with a point in Improved Slam: Slam then doesn't restart the swing, so
-- there is no moment to mark.
local function HasImprovedSlam()
  local config = C_ClassTalents.GetActiveConfigID()
  local info = config and C_Traits.GetConfigInfo(config)
  for _, tree in ipairs(info and info.treeIDs or {}) do
    for _, node in ipairs(C_Traits.GetTreeNodes(tree)) do
      local n = C_Traits.GetNodeInfo(config, node)
      if n and n.activeRank > 0 then
        for _, id in ipairs(n.entryIDs) do
          local entry = C_Traits.GetEntryInfo(config, id)
          local def = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
          if def and def.spellID == IMPROVED_SLAM then return true end
        end
      end
    end
  end
  return false
end

-- Checks whether Slam is known and worth marking.
local function ReadSlam()
  local name = C_Spell.GetSpellName(SLAM)
  slamKnown = false
  ns.EachSpell(function(_, spell) slamKnown = slamKnown or spell == name end)
  slamKnown = slamKnown and not HasImprovedSlam()
  ns.PlaceSwing()
end

--------------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------------
-- Colors both bars, with the queued attack's color where that is on.
local function Paint()
  for _, hand in ipairs({ main, off }) do
    local on = queued and (db.swingQueue == "both" or db.swingQueue == hand.key)
    local c = db[on and queued or hand == main and "swingMainColor" or "swingOffColor"]
    if hand == off and db.swingOffhand == "spark" then
      hand.bar:SetStatusBarColor(0, 0, 0, 0)
      hand.spark:SetVertexColor(c.r, c.g, c.b)
    else
      hand.bar:SetStatusBarColor(c.r, c.g, c.b, c.a)
      hand.spark:SetVertexColor(1, 1, 1)
    end
  end
end

-- Repaints the bars when an attack is queued or no longer is.
local function CheckQueue()
  local now
  for key, ids in pairs(QUEUED) do
    for _, id in ipairs(ids) do
      if C_Spell.IsCurrentSpell(id) then now = key end
    end
  end
  if now ~= queued then
    queued = now
    Paint()
  end
end

-- Draws one hand's swing. The off hand can be less than 0 done after a swap,
-- while it waits for the main hand.
local function DrawHand(hand, now)
  local done = math.min(now - hand.start, hand.speed)
  local share = math.max(0, done / hand.speed)
  hand.bar:SetValue(db.swingFill == "fill" and share or 1 - share)
  hand.time:SetFormattedText("%.1f", hand.speed - done)
  local spark = not db.swingSparkOff and share < 1 or hand == off and db.swingOffhand == "spark"
  hand.spark:SetShown(spark and done > 0)
end

-- Runs every frame while the bars show.
local function Update()
  local now = GetTime()
  attacking = C_Spell.IsCurrentSpell(ATTACK)
  if attacking then
    lastAttack = now
    if failed then
      PushBack(main, now)
      PushBack(off, now)
    end
  else
    HoldOffHand()
  end
  if now >= queueWait then
    queueWait = now + QUEUE_CHECK
    CheckQueue()
  end
  DrawHand(main, now)
  DrawHand(off, now)
  slam.zone:SetValue(db.swingSlamMs / 1000 / main.speed)
  slam.gcd:SetValue(math.min(1, GCD / main.speed))

  local alpha = 1
  if not LEM:IsInEditMode() then
    alpha = (UnitAffectingCombat("player") and db.swingAlpha or db.swingOocAlpha) / 100
    if not db.swingFadeOff then
      local idle = now - math.max(lastAttack, main.start + main.speed) - IDLE_WAIT
      alpha = alpha * (1 - math.min(1, math.max(0, idle / FADE)))
    end
  end
  holder:SetAlpha(alpha)
end

-- Places and styles the bars and shows or hides them. Also called by the rage
-- bar when its size, style or marks change (see ApplyMarks in RageBar.lua).
function ns.PlaceSwing()
  if not holder then return end -- not built (druids)
  local rage, above, below, texture = ns.RageBarInfo()
  local h, row = db.swingHeight, dual and db.swingOffhand == "bar"
  local total = row and 2 * h + GAP or h

  mover:SetSize(db.swingWidth, total)
  mover:SetShown(LEM:IsInEditMode() and not db.swingOff and db.swingSnap == "none")
  holder:ClearAllPoints()
  if db.swingSnap == "top" then
    holder:SetPoint("BOTTOMLEFT", rage, "TOPLEFT", 0, above + GAP)
    holder:SetPoint("BOTTOMRIGHT", rage, "TOPRIGHT", 0, above + GAP)
  elseif db.swingSnap == "bottom" then
    holder:SetPoint("TOPLEFT", rage, "BOTTOMLEFT", 0, -below - GAP)
    holder:SetPoint("TOPRIGHT", rage, "BOTTOMRIGHT", 0, -below - GAP)
  else
    holder:SetPoint("TOPLEFT", mover)
    holder:SetPoint("TOPRIGHT", mover)
  end
  holder:SetHeight(total)

  -- Each bar sits 1 px inside its row, which leaves room for the border.
  for _, hand in ipairs({ main, off }) do
    local own = hand == main or row -- drawn as a bar, not only a spark
    local y = hand == off and row and -h - GAP or 0
    hand.bar:ClearAllPoints()
    hand.bar:SetPoint("TOPLEFT", 1, y - 1)
    hand.bar:SetPoint("TOPRIGHT", -1, y - 1)
    hand.bar:SetHeight(h - 2)
    hand.bar:SetStatusBarTexture(texture)
    hand.spark:SetPoint("CENTER", hand.bar:GetStatusBarTexture(), "RIGHT")
    hand.spark:SetSize(14, h * 2)
    hand.edge:SetShown(own and not db.swingBorderOff)
    hand.bg:SetShown(own)
    for _, text in ipairs({ hand.name, hand.time }) do
      text:SetFont(FONT, db.swingFont, "OUTLINE")
      text:SetTextColor(db.swingTextColor.r, db.swingTextColor.g, db.swingTextColor.b)
    end
    hand.name:SetShown(own and not db.swingNameOff)
    hand.time:SetShown(own and not db.swingTimeOff)
  end
  off.bar:SetShown(dual and db.swingOffhand ~= "hide")
  Paint()

  -- Slam's marks are measured back from the end of the bar the swing lands on.
  local marks = slamKnown and (db.swingSlam == "any" or db.swingSlam == "two" and twoHand)
  local toRight, c = db.swingFill == "fill", db.swingSlamColor
  slam.zone:SetShown(marks and db.swingSlamMs > 0)
  slam.zone:SetReverseFill(toRight)
  slam.zone:SetStatusBarColor(c.r, c.g, c.b, c.a)
  slam.gcd:SetShown(marks and not db.swingSlamGcdOff)
  slam.gcd:SetReverseFill(toRight)
  slam.line:ClearAllPoints()
  slam.line:SetPoint("CENTER", slam.gcd:GetStatusBarTexture(), toRight and "LEFT" or "RIGHT")
  slam.line:SetSize(2, h - 2)
  slam.line:SetVertexColor(c.r, c.g, c.b, c.a)

  holder:SetShown(not db.swingOff
    and not db[twoHand and "swingTwoHandOff" or dual and "swingDualOff" or "swingOneHandOff"])
end

-- Applies every swing timer setting; used when built and after /wu reset.
function ns.RefreshSwing()
  PlacePosition()
  ns.PlaceSwing()
end

-- Status bar from 0 to 1 on the main hand's bar, at level above it.
local function Overlay(level)
  local bar = CreateFrame("StatusBar", nil, holder)
  bar:SetAllPoints(main.bar)
  bar:SetFrameLevel(holder:GetFrameLevel() + level)
  bar:SetMinMaxValues(0, 1)
  bar:SetStatusBarTexture(WHITE)
  return bar
end

function ns.BuildSwing()
  mover = CreateFrame("Frame", nil, UIParent)
  mover:SetClampedToScreen(true)
  holder = CreateFrame("Frame", nil, UIParent)
  local front = CreateFrame("Frame", nil, holder) -- sparks and text, above the bars and Slam's marks
  front:SetFrameLevel(holder:GetFrameLevel() + 6)
  for hand, name in pairs({ [main] = "Main-Hand", [off] = "Off-Hand" }) do
    local bar = CreateFrame("StatusBar", nil, holder)
    bar:SetMinMaxValues(0, 1)
    hand.bar = bar
    hand.edge = bar:CreateTexture(nil, "BACKGROUND", nil, 0)
    hand.edge:SetPoint("TOPLEFT", -1, 1)
    hand.edge:SetPoint("BOTTOMRIGHT", 1, -1)
    hand.edge:SetColorTexture(unpack(EDGE))
    hand.bg = bar:CreateTexture(nil, "BACKGROUND", nil, 1)
    hand.bg:SetAllPoints()
    hand.bg:SetColorTexture(0.05, 0.04, 0.03, 1)
    hand.spark = front:CreateTexture(nil, "ARTWORK")
    hand.spark:SetTexture(SPARK)
    hand.spark:SetBlendMode("ADD")
    hand.name = front:CreateFontString(nil, "OVERLAY")
    hand.name:SetFont(FONT, db.swingFont, "OUTLINE")
    hand.name:SetPoint("LEFT", bar, "LEFT", 4, 0)
    hand.name:SetText(name)
    hand.time = front:CreateFontString(nil, "OVERLAY")
    hand.time:SetFont(FONT, db.swingFont, "OUTLINE")
    hand.time:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
  end
  slam.zone = Overlay(3)
  slam.gcd = Overlay(4) -- its fill is invisible; the line follows its edge
  slam.gcd:SetStatusBarColor(0, 0, 0, 0)
  slam.line = slam.gcd:CreateTexture(nil, "OVERLAY")
  slam.line:SetTexture(WHITE)

  local T, Option = LEM.SettingType, ns.EditModeOption
  PlacePosition = ns.AddEditModeFrame(mover, "swingLayouts", DEFAULT_POS, "WU Swing Timer", {
    Option(T.Slider, "Bar Width", "swingWidth", ns.PlaceSwing, nil, { minValue = 100, maxValue = 500, valueStep = 2 }),
    Option(T.Slider, "Bar Height", "swingHeight", ns.PlaceSwing, nil, { minValue = 8, maxValue = 40, valueStep = 1 }),
  }, ns.PlaceSwing)

  ReadWeapons()
  ReadSpeeds()
  ReadSlam()
  ns.RefreshSwing()
  holder:SetScript("OnUpdate", Update)

  ns.On("PLAYER_SWING", function(duration, kind)
    if kind == Enum.PlayerSwingType.MainHand then
      Swing(main, duration)
    elseif kind == Enum.PlayerSwingType.OffHand then
      Swing(off, duration)
    end
  end)
  ns.On("UNIT_ATTACK_SPEED", ReadSpeeds)
  -- The game's own swing timer uses both: the first doesn't always come after
  -- a loading screen.
  ns.On("WEAPON_SLOT_CHANGED", ReadWeapons)
  ns.On("UNIT_INVENTORY_CHANGED", ReadWeapons)
  ns.On("PLAYER_ENTERING_WORLD", function()
    ReadWeapons()
    ReadSpeeds()
  end)
  ns.On("PLAYER_TARGET_CHANGED", HoldOffHand)
  -- Alerts.lua watches the target's, and an event has one list of units.
  ns.On("UNIT_COMBAT", function(unit, action)
    if unit == "player" and action == "PARRY" then Parry() end
  end, "target", "player")
  ns.On("UNIT_SPELLCAST_START", function(_, _, spellID)
    cast, castStart = not issecretvalue(spellID) and spellID or nil, GetTime()
  end)
  ns.On("UNIT_SPELLCAST_SUCCEEDED", function(_, _, spellID) CastDone(spellID) end)
  ns.On("UNIT_SPELLCAST_INTERRUPTED", function(_, _, spellID) CastStopped(spellID) end)
  ns.On("UI_ERROR_MESSAGE", function(_, message)
    if not db.swingPushOff and (message == ERR_BADATTACKFACING or message == ERR_BADATTACKPOS) then failed = true end
  end)
  ns.On("SPELLS_CHANGED", ReadSlam)
  ns.On("PLAYER_TALENT_UPDATE", ReadSlam)
end
