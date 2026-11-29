local addonName, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Fun: sword sounds on extra attacks (warriors only, off until turned on)
-- Plays one of WU's own sword sounds when you get an extra attack: from
-- your sword talent, Hand of Justice, Ironfoe, Thrash Blade, Flurry Axe or
-- Windfury Totem. Forever keeps the combat log from addons, so two other
-- things are watched:
--   named procs   the proc shows up as a spell you cast
--                 (UNIT_SPELLCAST_SUCCEEDED), and its name gives the source.
--                 Names are matched in English.
--   extra swings  the game's swing timer (PLAYER_SWING) fires for each swing.
--                 A main-hand swing less than half a swing after the last
--                 one can only be an extra attack (source "Other"). Parry
--                 haste never brings a swing closer than 60% of a swing.
-- One proc can show up both ways, and Ironfoe gives two attacks, so anything
-- within SAME seconds of the last proc is that proc and plays nothing more.
-- The sounds (Assets\Fun) are synthesized by Tools\make_sword_sounds.py, so
-- they are original and under WU's license. The game can't set one sound's
-- volume, so each is there at every Volume level. It only plays a sound:
-- nothing is ever cast or used.
-- Set up on the Fun tab (Sword Sounds and Sources sub-tabs).
-- Events: UNIT_SPELLCAST_SUCCEEDED, PLAYER_SWING
-- SavedVariables: funOff, funSound, funVolume, funQuiet, funSwordOff,
--   funJusticeOff, funIronfoeOff, funThrashOff, funFlurryOff, funWindfuryOff,
--   funOtherOff
--------------------------------------------------------------------------------
local SAME = 0.6 -- seconds within which a second sign is the same proc

local FILES = "Interface\\AddOns\\" .. addonName .. "\\Assets\\Fun\\"

-- Sound choices (ns.LISTS.funSound): key (Assets\Fun\<key>-<volume>.ogg) and
-- name. Random picks any of the others.
local SOUNDS = {
  { "random", "Random" }, { "swing", "Swing and hit" }, { "heavy", "Heavy swing and hit" },
  { "double", "Double swing" }, { "slash", "Quick slash" }, { "hit", "Sword hit" }, { "crit", "Critical hit" },
  { "clash", "Steel clash" }, { "plate", "Sword on plate" },
}
ns.LISTS.funSound = SOUNDS

-- Sources, in the order the Sources sub-tab lists them: key (setting
-- "fun<key>Off") and label.
ns.FUN_SOURCES = {
  { "Sword", "Sword Specialization (talent)" }, { "Justice", "Hand of Justice" }, { "Ironfoe", "Ironfoe" },
  { "Thrash", "Thrash Blade" }, { "Flurry", "Flurry Axe" }, { "Windfury", "Windfury Totem" },
  { "Other", "Other extra attacks" },
}

-- Proc spell names and their source.
local PROCS = {
  ["Sword Specialization"] = "Sword", ["Weaponmaster"] = "Sword", ["Hand of Justice"] = "Justice",
  ["Ironfoe"] = "Ironfoe", ["Thrash"] = "Thrash", ["Flurry Axe"] = "Flurry", ["Windfury Attack"] = "Windfury",
}

local lastProc, lastSound = 0, 0

-- Plays the chosen sound at the chosen volume on the sound effects channel;
-- also the Test button.
function ns.PlayFun()
  local key = db.funSound
  if key == "random" then key = SOUNDS[math.random(2, #SOUNDS)][1] end
  PlaySoundFile(FILES .. key .. "-" .. db.funVolume .. ".ogg", "SFX")
end

-- An extra attack from source: plays unless it is part of the last proc, the
-- source is switched off or the quiet time since the last sound hasn't passed.
local function Proc(source)
  local now = GetTime()
  if now - lastProc < SAME then return end
  lastProc = now
  if db["fun" .. source .. "Off"] or now - lastSound < db.funQuiet then return end
  lastSound = now
  ns.PlayFun()
end

function ns.BuildFun()
  ns.On("UNIT_SPELLCAST_SUCCEEDED", function(_, _, spellID)
    if db.funOff or issecretvalue(spellID) then return end
    local source = PROCS[C_Spell.GetSpellName(spellID)]
    if source then Proc(source) end
  end)
  -- Registering an event the client doesn't have is an error that would stop
  -- every event after it, and Forever's swing timer is its own addition, so
  -- extra swings are only watched where the client has it.
  if not (C_EventUtils.IsEventValid("PLAYER_SWING") and Enum.PlayerSwingType) then return end
  local lastSwing = 0
  ns.On("PLAYER_SWING", function(duration, swingType)
    if db.funOff or issecretvalue(duration) or issecretvalue(swingType)
      or swingType ~= Enum.PlayerSwingType.MainHand then return end
    local now = GetTime()
    if now - lastSwing < duration / 2 then Proc("Other") end
    lastSwing = now
  end)
end
