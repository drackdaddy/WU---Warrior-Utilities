local _, ns = ...

--------------------------------------------------------------------------------
-- Language
-- Every text WU shows goes through ns.L[text], with the English text as the
-- key. Core\Locales has one file per other language, each a table of English
-- text to translation in ns.LOCALES; a text missing there shows in English.
-- In the options texts {name} marks a name to draw in white (see Options.lua),
-- so a translation keeps the braces. The language is picked on the General
-- tab (Options window > Language) and read once, when the settings load, so a
-- change needs a reload. Change log entries, /wu range output and the voice
-- clips are English only.
-- To add a text: wrap it in ns.L where it is shown and add it to each file in
-- Core\Locales. To add a language: a file there, its TOC line and its entry in
-- ns.LISTS.language (Core.lua).
-- Events: none (Core.lua calls ns.SetLanguage on ADDON_LOADED)
-- SavedVariables: language
--------------------------------------------------------------------------------
ns.LOCALES = {}

local strings = {}
ns.L = setmetatable({}, { __index = function(_, text) return strings[text] or text end })

-- Switches ns.L to language key ("en", "fr", "es" or "ru") and frees the others.
function ns.SetLanguage(key)
  ns.language = key
  strings = ns.LOCALES[key] or strings
  ns.LOCALES = nil
end

-- The font file to draw translated text in: file, or for Russian the game's
-- Cyrillic font, as font files outside the game's font objects lack its letters.
function ns.TextFont(file)
  return ns.language == "ru" and "Fonts\\FRIZQT___CYR.TTF" or file
end
