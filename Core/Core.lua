--[[
  WU - Warrior Utilities (WoW Forever)
  Rage bar with up to three marks, a range display (distance to the target,
  adapted from Good Range), a Battle Shout timer on the player frame, a
  tracker for Sunder Armor, Demoralizing Shout and Rend on the target with
  audio alerts, a cooldown bar for each stance, a custom cooldown bar and trinket
  and usable gear bars with swapping (adapted from Forever Trinket Menu),
  moving the game's combat text (adapted from SCT Mover) and, off until turned
  on, a not attacking alert, an Execute alert, a swing timer, a ring around the cursor (adapted from Hello Cursor),
  threat colors and numbers on nameplates with a threat list, a target
  highlight and a Modern or Classic nameplate health bar (Threat) and
  lightsaber sounds, RP emotes and a proc counter on extra attacks (Fun). Loads on warriors and
  druids; druids get the rage bar (shown while in a form that uses rage) and
  the item and spell IDs on tooltips (off until turned on), not the warrior
  features.

  Forever runs the Midnight (12.x) UI engine and its addon restrictions: in
  combat some values are "secret" (they can be shown, but not compared, indexed
  or used in math). The rage bar only displays rage and turns it into glow
  through curves; the Battle Shout timer and the debuff tracker are drawn by
  Blizzard's aura containers, so the addon never reads the auras; the cooldown bar hands cooldowns to
  Blizzard's Cooldown widget and curves, so it never reads their times.

  Files (TOC load order): Libs\LibEditMode (embedded on the namespace as
  ns.LibEditMode, no LibStub), Locale, Locales\ (frFR, esES, ruRU), Core, RageBar, TooltipIDs, RangeEstimator, RangeTape, Range, NotAttacking,
  ShoutTimer, Debuffs, Alerts, Execute, SwingTimer, CooldownLook, CooldownBar, CustomBar,
  Trinkets, TrinketAuto, CombatText, Cursor, Threat, TargetHighlight, NameplateBar, Fun, Minimap, Changelog, Options.
  Code and state shared between files live on the addon namespace (ns); code
  used by one file stays local to it.
]]
local addonName, ns = ...
local LEM, L = ns.LibEditMode, ns.L

--------------------------------------------------------------------------------
-- Saved settings
-- SavedVariables (per character): WUDB.
-- Defaults are applied once on ADDON_LOADED. Keys from older versions are
-- dropped and invalid choices are reset. ns.db is the table the game saves
-- (WUDB points to it), so every file can keep its own reference to ns.db.
--------------------------------------------------------------------------------
local defaults = {
  minimapOff = false, minimapAngle = 225, -- minimap icon; angle in degrees, counterclockwise from the right
  optTheme = "std", optScale = 1, -- options window colors and scale (see Options.lua)
  language = "en", -- language of WU's texts (see Locale.lua)
  tooltipIds = false, -- item and spell IDs on tooltips, off by default (see TooltipIDs.lua)
  barOff = false, marksOff = false, mark1 = 30, mark2 = 60, mark3 = 0, hideTicks = false, -- mark 0 = off
  layouts = {}, -- rage bar position per Edit Mode layout name: { point, x, y }
  combatOnly = false, scale = 100,
  style = "rage", color = "red", border = "molten",
  rangeOff = false, rangeOocOff = false, -- range display on; shown out of combat
  rangeLook = "tape", rangeTextFont = "changa", rangeSize = 32, -- rangeSize: number font size
  rangeWidth = 130, rangeHeight = 31, rangeScale = 20, -- tape size; rangeScale: pixels per yard
  rangeUnitOff = false, rangeOpacity = 100, rangeFriendlyOff = true,
  rangeLayouts = {}, -- range display position per Edit Mode layout name
  rangePlace = "screen", rangePlateY = 4, rangePlateScale = 100, -- nameplate display
  rangeFocusOff = true, rangeMouseOff = true, rangeLabelScale = 100, -- focus and mouseover labels
  rangeFocusLayouts = {}, -- focus label position per Edit Mode layout name
  rangeAutoOff = false, rangeZone1 = 5, rangeZone2 = 8, rangeZone3 = 25, -- zones set by hand: where each ends
  rangeColorPrimary = { r = 0.373, g = 0.878, b = 0.416, a = 1 },
  rangeColorSecondary = { r = 0.302, g = 0.659, b = 1, a = 1 },
  rangeColorDead = { r = 0.95, g = 0.33, b = 0.31, a = 1 },
  rangeColorFar = { r = 0.545, g = 0.565, b = 0.6, a = 1 },
  oorOff = true, -- not attacking alert, off by default (see NotAttacking.lua)
  oorFlash = "pulse", oorSpeed = "medium", oorTextSize = 48,
  oorTextColor = { r = 1, g = 0, b = 0, a = 1 }, oorTextLayouts = {}, -- position per Edit Mode layout name
  shoutOff = false, shoutTextOff = false, shoutFlashOff = false, shoutWarnOff = false,
  shoutWarnSize = 14, -- "Battle Shout Missing" font size
  shoutColor = { r = 0.85, g = 0.32, b = 0.08, a = 0.75 }, -- Battle Shout bar
  debuffOff = false, sunderOff = false, demoOff = false, rendOff = true, -- Rend off by default
  debuffLayouts = {}, -- debuff tracker position per Edit Mode layout name
  debuffSize = 36, debuffCombatOnly = false, -- debuff icon size in pixels
  debuffFont = "friz", debuffTextColor = { r = 1, g = 1, b = 1, a = 1 }, -- debuff countdown
  debuffTextPos = "middle",
  sunderAlertOff = false, demoAlertOff = false, shoutAlertOff = false, -- audio alerts
  sunderAlertSec = 5, demoAlertSec = 5, shoutAlertSec = 5, -- seconds left when each alert plays
  rendAlertOff = true, rendAlertSec = 5, rendBleedOff = true, -- Rend alert and its "Do You Bleed?" sound, off by default
  alertVoice = "orion", alertChannel = "Dialog", -- voice, and the channel it plays on (see Alerts.lua)
  execOff = true, execLayouts = {}, -- Execute alert, off by default (see Execute.lua); position per Edit Mode layout name
  execSlashOff = false, execEdgeOff = false, -- its effects
  execSlashAlpha = 100, execEdgeAlpha = 100, -- and their opacity (%)
  execColor = { r = 1, g = 0.1, b = 0.04, a = 1 }, execSize = 100, -- size in %
  swingOff = true, swingLayouts = {}, -- swing timer, off by default; position per Edit Mode layout name
  swingSnap = "none", swingWidth = 268, swingHeight = 14, swingTextSize = 10, -- size in pixels, of one bar
  swingHideTwoHand = false, swingHideDual = false, swingHideOne = false, -- hidden with these weapons
  swingOffHand = "bar", swingFill = "fill", swingHideNames = false, swingHideTime = false,
  swingCombatOnly = false, swingCombatAlpha = 100, swingOocAlpha = 30, -- opacity in and out of combat (%)
  swingMainColor = { r = 0.85, g = 0.62, b = 0.22, a = 1 }, swingOffColor = { r = 0.42, g = 0.6, b = 0.78, a = 1 },
  swingTextColor = { r = 1, g = 1, b = 1, a = 1 },
  swingQueueOn = "both", -- bars that change color while Heroic Strike or Cleave is queued
  swingHeroicColor = { r = 1, g = 0.36, b = 0.1, a = 1 }, swingCleaveColor = { r = 0.35, g = 0.8, b = 0.3, a = 1 },
  swingSlam = "twohand", swingSlamMs = 100, swingSlamLineOff = false, -- Slam mark on the main-hand bar
  swingSlamColor = { r = 0.9, g = 0.1, b = 0.1, a = 1 },
  swingSparkOff = false, swingBorderOff = false, swingFade = false, -- swingFade: hidden while not attacking
  cdLayouts = {}, -- cooldown bar position per Edit Mode layout name
  cdSize = 36, -- cooldown icon size in pixels
  cdCombatOnly = false,
  battleCdOff = false, defensiveCdOff = false, berserkerCdOff = false,
  battleAlertOff = false, defensiveAlertOff = false, berserkerAlertOff = false,
  cdHide = { battle = {}, defensive = {}, berserker = {} }, -- [spell ID] = true: default ability taken off that stance's bar
  cdAdd = { battle = {}, defensive = {}, berserker = {} }, -- [spell ID] = true: ability added to that stance's bar
  cdOrder = { battle = {}, defensive = {}, berserker = {} }, -- spell IDs in bar order; empty = default order
  cdNoGlow = { battle = {}, defensive = {}, berserker = {} }, -- [spell ID] = true: that ability never glows
  cdGlowStyle = { battle = {}, defensive = {}, berserker = {} }, -- [spell ID] = that ability's own glow type
  customOff = false, customList = {}, -- custom bar entries in bar order (see CustomBar.lua)
  customLayouts = {}, customSize = 36, customCombatOnly = false, -- custom bar position, icon size
  glowStyle = "pulse", glowSpeed = "medium", glowSize = 2, glowOocOff = false, -- cooldown icon look
  glowColor = { r = 1, g = 0.82, b = 0.2, a = 1 }, cdLook = "normal",
  trinketOff = false, trinketMenuOff = false, trinketTipOff = false, trinketLayouts = {}, trinketSize = 36, trinketCombatOnly = false, trinketVertical = false,
  trinketBorder = "none", -- border around the trinket and gear bars
  trinketMenuSide = "up", -- side of the slot the swap list opens on
  gearOff = true, gearLayouts = {}, gearSize = 32, gearCombatOnly = false, gearVertical = false, -- usable gear bar, off by default
  trinketQueue = { [13] = {}, [14] = {} }, rotate13Off = true, rotate14Off = true, -- rotation (item IDs by slot)
  mountSwapOff = true, mountSlot = 14, mountPrev = 0, -- mount swap; mountPrev: trinket that belongs in the mount slot
  swimSwapOff = true, -- swim swap: Hyjal Postal Clasp in the mount slot while swimming
  dawnSwapOff = true, dawnSlot = 13, dawnPrev = 0, -- Argent Dawn swap; dawnPrev: trinket that belongs in its slot
  ctRaised = false, ctX = 0, ctY = 0, -- self text: above other UI, offset in Blizzard's reference units
  cursorOff = true, cursorShow = "combat", cursorHideMenus = true, -- cursor ring, off by default (see Cursor.lua)
  cursorHideWorld = false, cursorHideIn = "none", cursorMouselook = "show_shrink", cursorGcdOff = false,
  cursorStyle = "neon", cursorSize = 80, cursorColorMode = "custom", cursorAggro = "none",
  cursorColor = { r = 0.988, g = 0.039, b = 0.643, a = 1 }, -- Hello Cursor's pink
  threatOff = true, threatRole = "auto", -- threat, off by default (see Threat.lua)
  threatPlateOff = false, threatNumberOff = false, threatNameOff = false, -- nameplate color, number, name
  threatColorSafe = { r = 0.2, g = 0.85, b = 0.25, a = 1 }, threatColorWarn = { r = 1, g = 0.75, b = 0.1, a = 1 },
  threatColorDanger = { r = 0.95, g = 0.15, b = 0.1, a = 1 }, threatColorOther = { r = 0.3, g = 0.55, b = 1, a = 1 },
  threatListOff = false, threatSolo = false, threatWidth = 200, threatRows = 6, threatLayouts = {}, -- threat list
  threatWarnPct = 90, threatWarnSec = 5, -- a list row flashes from this percent, or this many seconds before it takes the enemy
  targetOff = true, targetStyle = "border", targetColor = { r = 1, g = 1, b = 1, a = 1 }, targetSize = 32, -- target highlight, off by default
  targetBarOff = true, targetBarColor = { r = 1, g = 0, b = 1, a = 1 }, -- target's health bar color, off by default
  plateBar = "default", plateLevelOff = false, -- nameplate health bar style and level (see NameplateBar.lua)
  funOff = true, funSound = "random", funChannel = "SFX", funQuiet = 0, -- Fun on extra attacks, off by default
  funEmoteOff = true, funEmoteSec = 10, funCounts = {}, -- RP emotes in your chat (off by default), procs counted by source
  -- Sound and emote per source (see ns.FUN_SOURCES in Fun.lua)
  funSwordSoundOff = false, funJusticeSoundOff = false, funIronfoeSoundOff = false, funThrashSoundOff = false,
  funFlurrySoundOff = false, funWindfurySoundOff = false,
  funSwordEmoteOff = false, funJusticeEmoteOff = false, funIronfoeEmoteOff = false, funThrashEmoteOff = false,
  funFlurryEmoteOff = false, funWindfuryEmoteOff = false,
}

-- Choice lists: saved value and display name (translated where it is shown).
-- Used by validation and dropdowns.
ns.LISTS = {
  style = { { "modern", "Modern" }, { "classic", "Classic" }, { "rage", "Rage" } },
  color = { { "red", "Red" }, { "blue", "Blue" }, { "yellow", "Yellow" }, { "green", "Green" } },
  border = {
    { "iron", "Iron" }, { "riveted", "Riveted Plate" }, { "spiked", "Spiked" },
    { "bronze", "Bloodied Bronze" }, { "chain", "Chain Link" }, { "molten", "Molten Cracks" },
    { "lava", "Lava Rock" }, { "blade", "Blade Ends" }, { "none", "None" },
  },
  rangeLook = {
    { "tape", "Tape" }, { "label", "Label + Number" }, { "badge", "Label Only" }, { "number", "Number Only" },
  },
  alertVoice = { { "orion", "Orion" }, { "ara", "Ara" }, { "iris", "Iris" } },
  rangePlace = { { "screen", "Screen" }, { "plate", "Nameplate" }, { "both", "Screen and Nameplate" } },
  rangeTextFont = {
    { "changa", "Changa Bold" }, { "skurri", "Skurri" }, { "arial", "Arial Narrow" }, { "2002", "2002 Bold" },
    { "friz", "Friz Quadrata" }, { "nimrod", "Nimrod" }, { "morpheus", "Morpheus" },
  },
}
ns.LISTS.debuffFont = ns.LISTS.rangeTextFont
ns.LISTS.glowStyle = { { "pulse", "Pulsing border" }, { "sparks", "Marching sparks" }, { "static", "Static border" } }
-- An ability's own glow type: the Appearance one, or one of the above.
ns.GLOW_TYPES = { { "default", "Appearance setting" } }
for _, o in ipairs(ns.LISTS.glowStyle) do ns.GLOW_TYPES[#ns.GLOW_TYPES + 1] = o end
ns.LISTS.glowSpeed = { { "slow", "Slow" }, { "medium", "Medium" }, { "fast", "Fast" } }
ns.LISTS.oorFlash = { { "pulse", "Pulse" }, { "blink", "Blink" }, { "double", "Double blink" }, { "swell", "Swell" } }
ns.LISTS.oorSpeed = ns.LISTS.glowSpeed
ns.LISTS.trinketBorder = {
  { "none", "None" }, { "thin", "Thin line" }, { "panel", "Dark panel" }, { "tooltip", "Tooltip" }, { "gold", "Gold" },
}
ns.LISTS.trinketMenuSide = { { "up", "Above or right" }, { "down", "Below or left" } }
-- The game's sound channels, for Fun sounds and audio alerts (each has its
-- own volume slider).
ns.LISTS.funChannel = {
  { "Master", "Master" }, { "Music", "Music" }, { "SFX", "Effects" }, { "Ambience", "Ambience" },
  { "Dialog", "Dialog" },
}
ns.LISTS.alertChannel = ns.LISTS.funChannel
ns.LISTS.mountSlot = { { 13, "Trinket 1" }, { 14, "Trinket 2" } }
ns.LISTS.dawnSlot = ns.LISTS.mountSlot
ns.LISTS.cursorShow = { { "combat", "In combat" }, { "always", "Always" }, { "override", "Always, force in combat" } }
ns.LISTS.cursorHideIn = { { "none", "None" }, { "pve", "Dungeons and raids" }, { "pvp", "Battlegrounds" }, { "all", "All instances" } }
ns.LISTS.cursorMouselook = {
  { "show_shrink", "Show and shrink" }, { "show", "Show" }, { "shrink", "Shrink" }, { "none", "Nothing" },
}
ns.LISTS.cursorStyle = { { "neon", "Modern" }, { "classic", "Classic" } }
ns.LISTS.cursorSize = {
  { 24, "Smallest" }, { 36, "Small" }, { 48, "Compact" }, { 64, "Standard" }, { 80, "Medium" }, { 96, "Large" },
}
ns.LISTS.cursorColorMode = { { "custom", "Picked color" }, { "class", "Class color" }, { "target", "Target's reaction" } }
ns.LISTS.cursorAggro = { { "none", "None" }, { "hostile", "Hostile target" }, { "threat", "Threat on you" } }
ns.LISTS.optTheme = { { "std", "Standard" }, { "arms", "Arms" }, { "fury", "Fury" }, { "prot", "Protection" } }
ns.LISTS.language = { { "en", "English" }, { "fr", "Français" }, { "es", "Español" }, { "ru", "Русский" } }
ns.LISTS.cdLook = { { "normal", "Normal" }, { "grey", "Greyed out" }, { "faded", "Faded" }, { "hidden", "Hidden" } }
ns.LISTS.swingSnap = { { "none", "Edit Mode spot" }, { "top", "Rage bar top" }, { "bottom", "Rage bar bottom" } }
ns.LISTS.swingOffHand = { { "bar", "Its own bar" }, { "spark", "Spark on main hand" }, { "hidden", "Hidden" } }
ns.LISTS.swingFill = { { "fill", "Fill up" }, { "empty", "Empty" } }
ns.LISTS.swingQueueOn = {
  { "both", "Both bars" }, { "main", "Main-hand bar" }, { "off", "Off-hand bar" }, { "none", "Neither" },
}
ns.LISTS.swingSlam = { { "twohand", "With a two-hander" }, { "any", "With any weapon" }, { "never", "Never" } }
ns.LISTS.debuffTextPos = { { "middle", "Middle" }, { "above", "Above the icon" }, { "below", "Below the icon" } }
ns.LISTS.threatRole = { { "auto", "Automatic" }, { "tank", "Tank" }, { "dps", "Damage" } }
ns.LISTS.targetStyle = { { "border", "Border" }, { "glow", "Glow" }, { "arrow", "Arrow" }, { "amazing", "Amazing Arrow" },
  { "curveLeft", "Curved Arrow (from left)" }, { "curveRight", "Curved Arrow (from right)" } }
ns.LISTS.plateBar = { { "default", "Game default" }, { "modern", "Modern" }, { "classic", "Classic" } }

-- Spell IDs of every rank, shared by the files that watch these auras.
ns.RANKS = {
  sunder = { 7386, 7405, 8380, 11596, 11597 }, -- Sunder Armor
  demo = { 1160, 6190, 11554, 11555, 11556 }, -- Demoralizing Shout
  shout = { 6673, 5242, 6192, 11549, 11550, 11551, 25289, 27578 }, -- Battle Shout
  rend = { 772, 6546, 6547, 6548, 11572, 11573, 11574 }, -- Rend
}

local db = {}
ns.db = db

-- Copies known keys from saved (the loaded WUDB, or nil after /wu reset) into
-- db, fills defaults, fixes invalid choices and makes WUDB point at db.
-- Table defaults are copied so a reset never hands out the defaults table.
function ns.LoadDB(saved)
  for k, v in pairs(saved or {}) do
    if defaults[k] ~= nil then db[k] = v end
  end
  -- Up to 3.13.6 the voices were saved as "male" (Orion) and "female" (Ara).
  db.alertVoice = ({ male = "orion", female = "ara" })[db.alertVoice] or db.alertVoice
  for k, v in pairs(defaults) do
    if db[k] == nil then db[k] = type(v) == "table" and CopyTable(v) or v end
  end
  for key, list in pairs(ns.LISTS) do
    local valid
    for _, o in ipairs(list) do valid = valid or o[1] == db[key] end
    if not valid then db[key] = defaults[key] end
  end
  WUDB = db
end

-- Returns the default value for key (a copy for tables).
function ns.Default(key)
  local v = defaults[key]
  return type(v) == "table" and CopyTable(v) or v
end

--------------------------------------------------------------------------------
-- Aura containers
-- Shared by the Battle Shout timer and the debuff tracker. Blizzard's aura
-- containers (Blizzard_AuraContainer) watch a unit's auras themselves, in and
-- out of combat, and draw what the addon hands them, so Lua never reads the
-- auras. Spell ID filters only work on helpful auras of friendly units and
-- harmful auras of enemies.
--------------------------------------------------------------------------------

-- New aura container at the top left of parent, watching unit's auras that
-- match filter ("HELPFUL" or "HARMFUL") and whose spell ID is in ids (a
-- list), from any caster, with room for one w x h frame. init(frame), if
-- given, sets up that frame once when the game creates it. Returns the
-- container.
function ns.AuraContainer(parent, unit, filter, ids, w, h, init)
  local set = {}
  for _, id in ipairs(ids) do set[id] = true end
  local c = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
  c:SetPoint("TOPLEFT")
  c:AddAuraGroup("aura", filter, {
    candidateFilters = { includeSpellIDs = set },
    maxFrameCount = 1,
    layout = { elementWidth = w, elementHeight = h },
    initializeFrame = function(frame)
      frame:SetSize(w, h)
      frame:SetMouseClickEnabled(false)
      frame:EnableMouseMotion(false)
      if init then init(frame) end
    end,
  })
  c:SetUnit(unit)
  return c
end

--------------------------------------------------------------------------------
-- Spellbook helper
-- Shared by the range display, the swing timer, the Execute alert and the
-- cooldown bar. Training a new rank of a warrior ability replaces the old one,
-- so a rank 1 spell ID stops counting as known. Ranks are looked up by ID, as
-- an ability's ranks don't share one name in every language (Slam in Russian).
-- Events: SPELLS_CHANGED, PLAYER_ENTERING_WORLD
--------------------------------------------------------------------------------

-- The spell IDs of every rank, lowest first, of the abilities with more than
-- one, under the ID the rest of the addon and the settings use for them.
local ABILITY_RANKS = {
  [72] = { 72, 1671, 1672 }, -- Shield Bash
  [78] = { 78, 284, 285, 1608, 11564, 11565, 11566, 11567, 25286 }, -- Heroic Strike
  [100] = { 100, 6178, 11578 }, -- Charge
  [694] = { 694, 7400, 7402, 20559, 20560 }, -- Mocking Blow
  [845] = { 845, 7369, 11608, 11609, 20569 }, -- Cleave
  [1464] = { 1240193, 1464, 8820, 11604, 11605 }, -- Slam (Forever added a new rank 1)
  [5308] = { 5308, 20658, 20660, 20661, 20662 }, -- Execute
  [6343] = { 6343, 8198, 8204, 8205, 11580, 11581 }, -- Thunder Clap
  [6552] = { 6552, 6554 }, -- Pummel
  [6572] = { 6572, 6574, 7379, 11600, 11601, 25288 }, -- Revenge
  [7384] = { 7384, 7887, 11584, 11585 }, -- Overpower
  [12294] = { 12294, 21551, 21552, 21553 }, -- Mortal Strike
  [20252] = { 20252, 20616, 20617 }, -- Intercept
  [23881] = { 23881, 23892, 23893, 23894 }, -- Bloodthirst
  [23922] = { 23922, 23923, 23924, 23925 }, -- Shield Slam
}
local byName = {} -- spell name -> spell ID in the player's spellbook

-- The spell ID of the highest rank the player knows of ability id, or nil if
-- it isn't learned. A rank missing from ABILITY_RANKS (added in a later patch)
-- is still found by name, where the names match.
function ns.KnownRank(id)
  local ranks = ABILITY_RANKS[id] or { id }
  for i = #ranks, 1, -1 do
    if C_SpellBook.IsSpellKnown(ranks[i]) then return ranks[i] end
  end
  return byName[C_Spell.GetSpellName(id)]
end

-- Calls fn(spellID, name) for each active spell the player has learned, at its
-- highest known rank.
function ns.EachSpell(fn)
  local bank = Enum.SpellBookSpellBank.Player
  for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
    local lineInfo = C_SpellBook.GetSpellBookSkillLineInfo(line)
    if lineInfo and not lineInfo.shouldHide then
      for i = lineInfo.itemIndexOffset + 1, lineInfo.itemIndexOffset + lineInfo.numSpellBookItems do
        local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
        if item and item.itemType == Enum.SpellBookItemType.Spell and not item.isPassive
          and item.spellID and not C_SpellBook.IsSpellBookItemLowRank(i, bank) then
          fn(item.spellID, item.name)
        end
      end
    end
  end
end

--------------------------------------------------------------------------------
-- Edit Mode helpers
-- Shared by every frame the player can move. LibEditMode registers a frame
-- with Blizzard's Edit Mode: it draws the selection highlight, handles
-- dragging, arrow-key nudges and "Reset To Default Position", shows the
-- settings panel when the frame is selected, and reports the active Edit Mode
-- layout. Positions are saved per layout name in db[key], so each layout
-- keeps its own spot; layouts created as copies, renamed or deleted are kept
-- in step. Panel settings are per character (the same in every layout).
-- LibEditMode does not snap custom frames to the grid or to other frames.
--------------------------------------------------------------------------------

-- One panel setting bound to db[key]: apply runs after a change, disabled
-- greys it out, extra holds the kind's own fields. The layout name LibEditMode
-- passes is ignored because these settings are per character.
function ns.EditModeOption(kind, name, key, apply, disabled, extra)
  local s = {
    kind = kind, name = L[name], default = defaults[key], disabled = disabled,
    get = function() return db[key] end,
    set = function(_, value)
      db[key] = value
      apply()
    end,
  }
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end

-- Dropdown fields for a ns.LISTS choice list.
function ns.EditModeChoices(key)
  local values = {}
  for _, o in ipairs(ns.LISTS[key]) do values[#values + 1] = { text = L[o[2]], value = o[1] } end
  return { values = values }
end

-- Registers frame in Edit Mode under name with the given panel settings, its
-- position saved per layout in db[key] (default: { point, x, y }). onToggle
-- runs on entering and leaving Edit Mode. Returns a function that moves the
-- frame to its saved spot in the active layout (used again after /wu reset).
-- snap, for a frame that can follow another one, puts it there and returns
-- true while it does: dragging it, resetting its position or changing layout
-- then only snaps it back, and its saved spot is left alone.
function ns.AddEditModeFrame(frame, key, default, name, settings, onToggle, snap)
  local layoutName -- nil until the game reports the active layout
  local function Place()
    if snap and snap() then return end
    local p = layoutName and db[key][layoutName] or default
    frame:ClearAllPoints()
    frame:SetPoint(p.point, UIParent, p.point, p.x, p.y)
  end
  LEM:AddFrame(frame, function(_, layout, point, x, y)
    if snap and snap() then return end
    db[key][layout] = { point = point, x = x, y = y }
  end, default, L[name])
  LEM:AddFrameSettings(frame, settings)
  LEM:RegisterCallback("layout", function(layout)
    layoutName = layout
    Place()
  end)
  LEM:RegisterCallback("create", function(layout, _, source)
    if source and db[key][source] then db[key][layout] = CopyTable(db[key][source]) end
  end)
  LEM:RegisterCallback("rename", function(old, new)
    db[key][new], db[key][old] = db[key][old], nil
  end)
  LEM:RegisterCallback("delete", function(layout) db[key][layout] = nil end)
  LEM:RegisterCallback("enter", onToggle)
  LEM:RegisterCallback("exit", onToggle)
  return Place
end

--------------------------------------------------------------------------------
-- Event dispatch
-- One event frame for the addon. Each feature file adds its handlers with
-- ns.On when it loads; they are registered on PLAYER_LOGIN, for warriors and
-- druids only. ns.isWarrior tells the other files which class loaded.
-- UNIT_ events are registered for the player only, unless a handler names
-- the units (at most two, as RegisterUnitEvent allows).
-- Events: ADDON_LOADED (settings; other addons' go to the handlers),
--   PLAYER_LOGIN (build frames, register events)
--------------------------------------------------------------------------------
local handlers, units = {}, {}

-- Adds fn as a handler for event; for a UNIT_ event, unit1 and unit2 (if
-- given) replace "player" as the units it is registered for.
function ns.On(event, fn, unit1, unit2)
  if unit1 then units[event] = { unit1, unit2 } end
  handlers[event] = handlers[event] or {}
  table.insert(handlers[event], fn)
end

-- Registered before any feature's handlers, so they find the new names.
local function ReadNames()
  wipe(byName)
  ns.EachSpell(function(id, name) byName[name] = id end)
end
ns.On("PLAYER_ENTERING_WORLD", ReadNames)
ns.On("SPELLS_CHANGED", ReadNames)

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, ...)
  if event == "ADDON_LOADED" and ... == addonName then
    self:UnregisterEvent(event) -- registered again at login if a feature waits for another addon
    ns.LoadDB(WUDB)
    ns.SetLanguage(db.language)
  elseif event == "PLAYER_LOGIN" then
    self:UnregisterEvent(event)
    local class = select(2, UnitClass("player"))
    if class ~= "WARRIOR" and class ~= "DRUID" then return end
    ns.isWarrior = class == "WARRIOR"
    ns.BuildBar()
    ns.BuildTooltipIDs()
    if ns.isWarrior then
      ns.BuildRange()
      ns.BuildNotAttacking()
      ns.BuildShoutTimer()
      ns.BuildDebuffs()
      ns.BuildAlerts()
      ns.BuildExecute()
      ns.BuildSwingTimer()
      ns.BuildCooldownLook()
      ns.BuildCooldownBar()
      ns.BuildCustomBar()
      ns.BuildTrinkets()
      ns.BuildTrinketAuto()
      ns.BuildCombatText()
      ns.BuildCursor()
      ns.BuildThreat()
      ns.BuildTargetHighlight()
      ns.BuildNameplateBar()
      ns.BuildFun()
    end
    ns.BuildOptions()
    ns.BuildMinimap()
    for name in pairs(handlers) do
      if name:find("^UNIT_") then
        self:RegisterUnitEvent(name, unpack(units[name] or { "player" }))
      else
        self:RegisterEvent(name)
      end
    end
    ns.built = true
  elseif handlers[event] then
    for _, fn in ipairs(handlers[event]) do fn(...) end
  end
end)
