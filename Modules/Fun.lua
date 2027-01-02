local addonName, ns = ...
local db, L = ns.db, ns.L

--------------------------------------------------------------------------------
-- Fun: lightsaber sounds, RP emotes and a proc counter on extra attacks (warriors
-- only, off until turned on)
-- When you get an extra attack, from the Weaponmaster talent, Hand of Justice,
-- Ironfoe, Thrash Blade, Flurry Axe or Windfury Totem, it plays a lightsaber
-- sound, shows one of that source's RP emotes in your chat
-- and counts the proc. Sound and emote can each be switched off per source.
-- Forever keeps the combat log from addons, so the proc is found as a spell
-- you cast (UNIT_SPELLCAST_SUCCEEDED) whose ID gives the source, so it works
-- in every language. Ironfoe gives two attacks, so anything within SAME
-- seconds of the last proc is that proc and does nothing more.
-- Forever blocks chat an addon sends without a key press (a sent /emote fails
-- with "Interface action failed because of an AddOn", tested twice), so emotes
-- only show in your own chat frame, in the emote color, at most one every
-- funEmoteSec seconds (procs in between still sound and count).
-- The sounds (Assets\Fun) are from LightsaberCrit by 4rgs, MIT license
-- (Licenses/LightsaberCrit.txt).
-- They play on the game sound channel picked (funChannel), so that channel's
-- volume slider sets how loud. Nothing is ever cast or used for the player.
-- Set up on the Fun tab (Extra Attack sub-tab).
-- Events: UNIT_SPELLCAST_SUCCEEDED
-- SavedVariables: funOff, funSound, funChannel, funQuiet, funEmoteOff,
--   funEmoteSec, funCounts, fun<source>SoundOff and fun<source>EmoteOff for
--   each source in ns.FUN_SOURCES
--------------------------------------------------------------------------------
local SAME = 0.6 -- seconds within which a second proc spell is the same proc

local FILES = "Interface\\AddOns\\" .. addonName .. "\\Assets\\Fun\\"

-- Sound choices (ns.LISTS.funSound): key (Assets\Fun\<key>.ogg) and
-- name. Random picks any of the sounds after the first.
local SOUNDS = {
  { "random", "Random" }, { "proc", "Saber proc" }, { "crit", "Saber crit" },
  { "swing1", "Saber swing 1" }, { "swing2", "Saber swing 2" },
}
ns.LISTS.funSound = SOUNDS

-- Sources, in the order the Sources sub-tab lists them: key (settings
-- fun<key>SoundOff, fun<key>EmoteOff and funCounts[key]), label, its RP
-- emotes (one picked at random; each follows the player's name) and its icon
-- on the Sources sub-tab (an item ID, or a texture path for a talent or totem).
ns.FUN_SOURCES = {
  { "Sword", "Weaponmaster Talent", {
    "finds an opening and strikes again before the blade has settled.",
    "reverses the grip mid-swing and lands a second cut.",
    "lets the sword's momentum carry straight into another strike.",
    "flashes steel twice in a single breath.",
  }, "Interface\\Icons\\INV_Sword_27" },
  { "Justice", "Hand of Justice", {
    "feels the Hand of Justice tighten and strikes again.",
    "is driven by an unseen hand to swing once more.",
    "strikes with the swiftness of justice itself.",
    "answers with a second blow that justice demanded.",
    "shouts, \"I'M HoJ'in babby!!\"",
  }, 11815 },
  { "Ironfoe", "Ironfoe", {
    "roars as Ironfoe's dwarven fury bursts into a flurry of blows!",
    "feels the forge-fire of Ironfoe surge and hammers twice more!",
    "lets Ironfoe ring out once, twice, three times!",
    "channels the stubborn wrath of the dwarves into a rain of strikes.",
  }, 11684 },
  { "Thrash", "Thrash Blade", {
    "thrashes wildly, the blade biting twice.",
    "whips the Thrash Blade around for another savage cut.",
    "slashes in a frenzy as the Thrash Blade hungers for more.",
    "carves a second wound before the first has bled.",
  }, 17705 },
  { "Flurry", "Flurry Axe", {
    "spins the Flurry Axe into a blur of steel.",
    "chops again as the Flurry Axe sings through the air.",
    "unleashes a whirling flurry of axe blows.",
    "brings the axe around for a second bite.",
  }, 871 },
  { "Windfury", "Windfury Totem", {
    "is carried by the wind into a sudden flurry of blows!",
    "strikes as fast as the storm itself.",
    "feels the spirits of the wind guide another strike.",
    "attacks again on a howling gust of Windfury!",
  }, "Interface\\Icons\\Spell_Nature_Windfury" },
}
local EMOTES = {}
for _, s in ipairs(ns.FUN_SOURCES) do EMOTES[s[1]] = s[3] end

-- The spells that give the extra attacks, by spell ID, and their source.
local PROCS = {
  [1257049] = "Sword", -- Sword Specialization, from the Weaponmaster talent
  [15601] = "Justice", -- Hand of Justice
  [15494] = "Ironfoe", -- Fury of Forgewright
  [21919] = "Thrash", -- Thrash
  [18797] = "Flurry", -- Flurry Axe
  [8516] = "Windfury", [10608] = "Windfury", [10610] = "Windfury", -- Windfury Totem, ranks 1 to 3
}

local lastProc, lastSound, lastEmote = 0, 0, -math.huge

-- Plays the chosen sound on the chosen game sound channel; also the Test
-- button.
function ns.PlayFun()
  local key = db.funSound
  if key == "random" then
    key = SOUNDS[math.random(2, #SOUNDS)][1]
  end
  PlaySoundFile(FILES .. key .. ".ogg", db.funChannel)
end

-- Shows one of source's emotes in the chat frame, as an emote looks there,
-- unless emotes are off (all, or this source's) or one showed less than
-- funEmoteSec seconds ago.
local function Emote(source, now)
  if db.funEmoteOff or db["fun" .. source .. "EmoteOff"] or now - lastEmote < db.funEmoteSec then return end
  lastEmote = now
  local list, color = EMOTES[source], ChatTypeInfo.EMOTE
  DEFAULT_CHAT_FRAME:AddMessage(UnitName("player") .. " " .. L[list[math.random(#list)]], color.r, color.g, color.b)
end

-- An extra attack from source, unless it is part of the last proc: counts it,
-- plays a sound (unless off for the source or within the quiet time) and
-- shows an emote (see Emote).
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

-- A sound picked before 3.13.1 no longer exists; such a pick goes back to
-- Random.
function ns.BuildFun()
  local known
  for _, s in ipairs(SOUNDS) do known = known or s[1] == db.funSound end
  if not known then db.funSound = "random" end
  ns.On("UNIT_SPELLCAST_SUCCEEDED", function(_, _, spellID)
    if db.funOff or issecretvalue(spellID) then return end
    local source = PROCS[spellID]
    if source then Proc(source) end
  end)
end
