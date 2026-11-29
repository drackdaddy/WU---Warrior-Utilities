local addonName, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Fun: sword sounds, RP emotes and a proc counter on extra attacks (warriors
-- only, off until turned on)
-- When you get an extra attack, from your sword talent, Hand of Justice,
-- Ironfoe, Thrash Blade, Flurry Axe or Windfury Totem, it plays one of WU's
-- own sword sounds, sends one of that source's RP emotes (/emote) and counts
-- the proc. Sound and emote can each be switched off per source. Forever keeps
-- the combat log from addons, so two other things are watched:
--   named procs   the proc shows up as a spell you cast
--                 (UNIT_SPELLCAST_SUCCEEDED), and its name gives the source.
--                 Names are matched in English.
--   extra swings  the game's swing timer (PLAYER_SWING) fires for each swing.
--                 A main-hand swing less than half a swing after the last
--                 one can only be an extra attack (source "Other"). Parry
--                 haste never brings a swing closer than 60% of a swing.
-- One proc can show up both ways, and Ironfoe gives two attacks, so anything
-- within SAME seconds of the last proc is that proc and does nothing more.
-- Emotes are chat everyone nearby sees, so at most one goes out every
-- funEmoteSec seconds (procs in between still sound and count), and none
-- while the game locks addon chat (boss fights and the like).
-- The sounds (Assets\Fun) are synthesized by Tools\make_sword_sounds.py, so
-- they are original and under WU's license. The game can't set one sound's
-- volume, so each is there at every Volume level. Nothing is ever cast or
-- used for the player.
-- Set up on the Fun tab (Sword Sounds, Emotes and Sources sub-tabs).
-- Events: UNIT_SPELLCAST_SUCCEEDED, PLAYER_SWING
-- SavedVariables: funOff, funSound, funVolume, funQuiet, funEmoteOff,
--   funEmoteSec, funCounts, fun<source>SoundOff and fun<source>EmoteOff for
--   each source in ns.FUN_SOURCES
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

-- Sources, in the order the Sources sub-tab lists them: key (settings
-- fun<key>SoundOff, fun<key>EmoteOff and funCounts[key]), label and its RP
-- emotes, one picked at random. Each emote follows the player's name.
ns.FUN_SOURCES = {
  { "Sword", "Sword Specialization", {
    "finds an opening and strikes again before the blade has settled.",
    "reverses the grip mid-swing and lands a second cut.",
    "lets the sword's momentum carry straight into another strike.",
    "flashes steel twice in a single breath.",
  } },
  { "Justice", "Hand of Justice", {
    "feels the Hand of Justice tighten and strikes again.",
    "is driven by an unseen hand to swing once more.",
    "strikes with the swiftness of justice itself.",
    "answers with a second blow that justice demanded.",
  } },
  { "Ironfoe", "Ironfoe", {
    "roars as Ironfoe's dwarven fury bursts into a flurry of blows!",
    "feels the forge-fire of Ironfoe surge and hammers twice more!",
    "lets Ironfoe ring out once, twice, three times!",
    "channels the stubborn wrath of the dwarves into a rain of strikes.",
  } },
  { "Thrash", "Thrash Blade", {
    "thrashes wildly, the blade biting twice.",
    "whips the Thrash Blade around for another savage cut.",
    "slashes in a frenzy as the Thrash Blade hungers for more.",
    "carves a second wound before the first has bled.",
  } },
  { "Flurry", "Flurry Axe", {
    "spins the Flurry Axe into a blur of steel.",
    "chops again as the Flurry Axe sings through the air.",
    "unleashes a whirling flurry of axe blows.",
    "brings the axe around for a second bite.",
  } },
  { "Windfury", "Windfury Totem", {
    "is carried by the wind into a sudden flurry of blows!",
    "strikes as fast as the storm itself.",
    "feels the spirits of the wind guide another strike.",
    "attacks again on a howling gust of Windfury!",
  } },
  { "Other", "Other extra attacks", {
    "lands an extra blow out of nowhere.",
    "strikes again, faster than the eye can follow.",
    "seizes the moment for one more attack.",
    "presses the assault with a surprise strike.",
  } },
}
local EMOTES = {}
for _, s in ipairs(ns.FUN_SOURCES) do EMOTES[s[1]] = s[3] end

-- Proc spell names and their source.
local PROCS = {
  ["Sword Specialization"] = "Sword", ["Weaponmaster"] = "Sword", ["Hand of Justice"] = "Justice",
  ["Ironfoe"] = "Ironfoe", ["Thrash"] = "Thrash", ["Flurry Axe"] = "Flurry", ["Windfury Attack"] = "Windfury",
}

local lastProc, lastSound, lastEmote = 0, 0, -math.huge

-- Plays the chosen sound at the chosen volume on the sound effects channel;
-- also the Test button.
function ns.PlayFun()
  local key = db.funSound
  if key == "random" then key = SOUNDS[math.random(2, #SOUNDS)][1] end
  PlaySoundFile(FILES .. key .. "-" .. db.funVolume .. ".ogg", "SFX")
end

-- Sends one of source's emotes unless emotes are off (all, or this source's),
-- one went out less than funEmoteSec seconds ago or the game locks addon chat.
local function Emote(source, now)
  if db.funEmoteOff or db["fun" .. source .. "EmoteOff"] or now - lastEmote < db.funEmoteSec
    or C_ChatInfo.InChatMessagingLockdown() then return end
  lastEmote = now
  local list = EMOTES[source]
  C_ChatInfo.SendChatMessage(list[math.random(#list)], "EMOTE")
end

-- An extra attack from source, unless it is part of the last proc: counts it,
-- plays a sound (unless off for the source or within the quiet time) and
-- sends an emote (see Emote).
local function Proc(source)
  local now = GetTime()
  if now - lastProc < SAME then return end
  lastProc = now
  db.funCounts[source] = (db.funCounts[source] or 0) + 1
  if ns.RefreshFunCounts then ns.RefreshFunCounts() end
  if not db["fun" .. source .. "SoundOff"] and now - lastSound >= db.funQuiet then
    lastSound = now
    ns.PlayFun()
  end
  Emote(source, now)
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
