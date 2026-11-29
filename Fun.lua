local addonName, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Fun: sword sounds, RP emotes and a proc counter on extra attacks (warriors
-- only, off until turned on)
-- When you get an extra attack, from the Weaponmaster talent, Hand of Justice,
-- Ironfoe, Thrash Blade, Flurry Axe or Windfury Totem, it plays one of WU's
-- own sword or swing sounds, sends one of that source's RP emotes (/emote)
-- and counts the proc. Sound and emote can each be switched off per source.
-- Forever keeps the combat log from addons, so the proc is found as a spell
-- you cast (UNIT_SPELLCAST_SUCCEEDED) whose name gives the source; names are
-- matched in English. Ironfoe gives two attacks, so anything within SAME
-- seconds of the last proc is that proc and does nothing more.
-- Emotes are chat everyone nearby sees, so at most one goes out every
-- funEmoteSec seconds (never less than MIN_EMOTE; procs in between still sound
-- and count), and none while the game locks addon chat. The game may refuse
-- chat an addon sends without a key press; then the emote just doesn't go out.
-- The sword and swing sounds (Assets\Fun) are synthesized by
-- Tools\make_sword_sounds.py, so they are original and under WU's license.
-- They play on the game sound channel picked (funChannel), so that channel's
-- volume slider sets how loud. Nothing is ever cast or used for the player.
-- Set up on the Fun tab (Extra Attack sub-tab).
-- Events: UNIT_SPELLCAST_SUCCEEDED
-- SavedVariables: funOff, funSound, funChannel, funQuiet, funEmoteOff,
--   funEmoteSec, funCounts, fun<source>SoundOff and fun<source>EmoteOff for
--   each source in ns.FUN_SOURCES
--------------------------------------------------------------------------------
local SAME = 0.6 -- seconds within which a second proc spell is the same proc
local MIN_EMOTE = 10 -- fewest seconds between emotes, whatever the setting

local FILES = "Interface\\AddOns\\" .. addonName .. "\\Assets\\Fun\\"
local SWINGS = 5 -- humming energy-blade swings, Assets\Fun\swing<n>.ogg

-- Sound choices (ns.LISTS.funSound): key (Assets\Fun\<key>.ogg) and
-- name. Random sword picks any of the sword sounds after the first two;
-- Random swing picks one of the SWINGS swing sounds.
local SOUNDS = {
  { "random", "Random sword" }, { "swings", "Random swing" },
  { "swinghit", "Swing and hit" }, { "heavy", "Heavy swing and hit" },
  { "double", "Double swing" }, { "slash", "Quick slash" }, { "hit", "Sword hit" }, { "crit", "Critical hit" },
  { "clash", "Steel clash" }, { "plate", "Sword on plate" },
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

-- Proc spell names and their source.
local PROCS = {
  ["Sword Specialization"] = "Sword", ["Weaponmaster"] = "Sword", ["Hand of Justice"] = "Justice",
  ["Ironfoe"] = "Ironfoe", ["Thrash"] = "Thrash", ["Flurry Axe"] = "Flurry", ["Windfury Attack"] = "Windfury",
}

local lastProc, lastSound, lastEmote = 0, 0, -math.huge

-- Plays the chosen sound on the chosen game sound channel; also the Test
-- button.
function ns.PlayFun()
  local key = db.funSound
  if key == "random" then
    key = SOUNDS[math.random(3, #SOUNDS)][1]
  elseif key == "swings" then
    key = "swing" .. math.random(SWINGS)
  end
  PlaySoundFile(FILES .. key .. ".ogg", db.funChannel)
end

-- Sends one of source's emotes unless emotes are off (all, or this source's),
-- one went out less than funEmoteSec seconds ago or the game locks addon chat.
local function Emote(source, now)
  if db.funEmoteOff or db["fun" .. source .. "EmoteOff"] or now - lastEmote < math.max(db.funEmoteSec, MIN_EMOTE)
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
end
