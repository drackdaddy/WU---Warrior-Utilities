local _, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Nameplate health bar style and size (warriors only)
-- Style (with Threat turned on):
--   Modern        like Threat Plates' bars: a shaded fill (WU's own art), the
--                 game's gold target border hidden, a thin dark outline
--                 instead, and the level written inside the right end of the
--                 bar, its box beside the bar hidden
--   Classic       the glossy fill of the Classic rage bar
--   Game default  leaves the bars alone
-- Show level (plateLevelOff): off hides the level on every nameplate, the
-- level box with any style and the level WU writes inside Modern bars.
-- The game still colors the bar (or WU's threat color or target Bar color
-- covers it, see Threat.lua and TargetHighlight.lua) and still draws its
-- health text.
-- What WU sets on Blizzard's nameplates: the health bar's texture (with its
-- own SetStatusBarTexture) and, for Modern (or with the level off), the
-- alpha of the bar's selectedBorder and of the PlayerLevelDiffFrame
-- (SetAlpha(0); the game only shows and hides these, so they stay hidden, and
-- WU puts them back when they are wanted again). Nothing about what the bar shows is read or changed. A
-- plate the game keeps from addons (forbidden) is skipped. WU keeps none of
-- the game's textures, so going back from Modern or Classic to Game default
-- shows after /reload.
-- Size: the game's own Nameplate Size setting (the nameplateSize CVar: Small,
-- Medium or Large here), not a WU setting, so it works with Threat off and stays with WU
-- off. The game resizes every plate when it changes. Changed only out of
-- combat: a pick made in combat is set when combat ends.
-- Set on the Combat > Threat > Nameplates tab of the options page.
-- Events: NAME_PLATE_UNIT_ADDED, PLAYER_TARGET_CHANGED, PLAYER_REGEN_ENABLED
-- SavedVariables: plateBar, plateLevelOff (and threatOff)
--------------------------------------------------------------------------------
local ASSETS = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\"
local TEXTURES = {
  modern = ASSETS .. "Nameplates\\modern-bar.tga",
  classic = ASSETS .. "RageBar\\classic-tint.tga",
}
local SIZE_CVAR = "nameplateSize"
local FONT = "Fonts\\FRIZQT__.TTF"

local built, pendingSize
local hidden = {} -- [region] = true for the game's art WU hid for Modern
local looks = {} -- [nameplate] = WU's Modern pieces: a frame with .edges and .level

-- The chosen style ("modern" or "classic"), or nil for Game default or while
-- Threat is off.
local function Chosen()
  if db.threatOff or db.plateBar == "default" then return end
  return db.plateBar
end

-- True while the level is turned off (with Threat on).
local function NoLevel()
  return not db.threatOff and db.plateLevelOff
end

-- True while WU changes anything on the nameplates.
local function Active()
  return Chosen() or NoLevel()
end

-- Hides region, or shows it again if WU hid it.
local function Hide(region, hide)
  if hide then
    hidden[region] = true
    region:SetAlpha(0)
  elseif hidden[region] then
    hidden[region] = nil
    region:SetAlpha(1)
  end
end

-- WU's Modern pieces for a plate: a 1-pixel dark outline around bar and the
-- level text inside its right end. Parented to the bar, so they hide with it
-- (the game hides it on plates for objects such as mailboxes and nodes).
local function NewLook(plate, bar)
  local f = CreateFrame("Frame", nil, bar)
  f:SetFrameLevel(bar:GetFrameLevel() + 1)
  f.edges = {}
  for i = 1, 4 do
    f.edges[i] = f:CreateTexture(nil, "OVERLAY")
    f.edges[i]:SetColorTexture(0, 0, 0, 0.9)
  end
  local top, bottom, left, right = unpack(f.edges)
  top:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", -1, 0)
  top:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 1, 0)
  top:SetHeight(1)
  bottom:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", -1, 0)
  bottom:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 1, 0)
  bottom:SetHeight(1)
  left:SetPoint("TOPRIGHT", bar, "TOPLEFT")
  left:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT")
  left:SetWidth(1)
  right:SetPoint("TOPLEFT", bar, "TOPRIGHT")
  right:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT")
  right:SetWidth(1)
  f.level = f:CreateFontString(nil, "OVERLAY")
  f.level:SetFont(FONT, 9, "OUTLINE")
  f.level:SetPoint("RIGHT", bar, "RIGHT", -3, 0)
  looks[plate] = f
  return f
end

-- Writes unit's level into fs in the game's difficulty color: "??" for a
-- unit too high to tell, white when the game hides the level.
local function DrawLevel(fs, unit)
  local level = unit and UnitLevel(unit)
  if level == nil then
    fs:SetText("")
  elseif issecretvalue(level) then
    fs:SetText(level)
    fs:SetTextColor(1, 1, 1)
  elseif level < 0 then
    fs:SetText("??")
    fs:SetTextColor(1, 0.1, 0.1)
  else
    fs:SetText(level)
    local c = GetCreatureDifficultyColor(level)
    fs:SetTextColor(c.r, c.g, c.b)
  end
end

-- Styles plate (shown for unit) in the chosen style, with or without the
-- level, and puts back what WU hid on it that is wanted again.
local function Style(plate, unit)
  if plate:IsForbidden() then return end
  local bar = ns.PlateHealthBar(plate)
  if bar == plate then return end
  local style = Chosen()
  if style then bar:SetStatusBarTexture(TEXTURES[style]) end
  local modern = style == "modern"
  if bar.selectedBorder then Hide(bar.selectedBorder, modern) end
  local levelBox = plate.UnitFrame.PlayerLevelDiffFrame
  if levelBox then Hide(levelBox, modern or NoLevel()) end
  local look = looks[plate] or (modern and NewLook(plate, bar))
  if look then
    look:SetShown(modern)
    look.level:SetShown(not NoLevel())
    if modern then DrawLevel(look.level, unit) end
  end
end

-- Restyles every nameplate on screen: puts back all WU hid, then styles each
-- plate again. Used when built, after a change on the options page and after
-- /wu reset.
function ns.RefreshNameplateBar()
  if not built then return end -- not built (druids)
  for region in pairs(hidden) do Hide(region, false) end
  for _, look in pairs(looks) do look:Hide() end
  if not Active() then return end
  for _, plate in ipairs(C_NamePlate.GetNamePlates()) do pcall(Style, plate, plate.namePlateUnitToken) end
end

-- The game's Nameplate Size: 1 (Small), 2 (Medium, the game's default) or 3
-- (Large) from the options page.
-- A pick made in combat waits for it to end.
function ns.GetNameplateSize()
  return pendingSize or tonumber(C_CVar.GetCVar(SIZE_CVAR)) or 2
end

function ns.SetNameplateSize(size)
  if InCombatLockdown() then
    pendingSize = size
  else
    pendingSize = nil
    C_CVar.SetCVar(SIZE_CVAR, size)
  end
end

function ns.BuildNameplateBar()
  built = true
  ns.On("NAME_PLATE_UNIT_ADDED", function(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if plate and Active() then pcall(Style, plate, unit) end
  end)
  -- Keeps the level right on the plate that becomes the target.
  ns.On("PLAYER_TARGET_CHANGED", function()
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if plate and Active() then pcall(Style, plate, "target") end
  end)
  ns.On("PLAYER_REGEN_ENABLED", function()
    if pendingSize then ns.SetNameplateSize(pendingSize) end
  end)
  ns.RefreshNameplateBar()
end
