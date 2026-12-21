local _, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Nameplate health bar style (warriors only, with Threat turned on)
--   Classic       the glossy fill of the Classic rage bar
--   Modern        a flat fill; the game's border art around the bar (gold on
--                 your target) hidden, with a thin dark outline instead; and
--                 the level written inside the right end of the bar, its box
--                 beside the bar hidden
--   Game default  leaves the bars alone
-- The game still colors the bar (or the target highlight does, see
-- TargetHighlight.lua).
-- What WU sets on Blizzard's nameplates: the health bar's texture (with its
-- own SetStatusBarTexture) and, for Modern, the alpha of the bar's border art
-- and of the level box (SetAlpha(0), put back when Modern is left). The
-- border art is found by its atlas name ("border" or "select" in it) on the
-- health bar, its container and their child frames. Nothing about what the
-- bar shows is read or changed. A plate the game keeps from addons
-- (forbidden) is skipped. WU keeps none of the game's textures, so going back
-- from Modern or Classic to Game default shows after /reload.
-- Set on the Combat > Threat sub-tab of the options page.
-- Events: NAME_PLATE_UNIT_ADDED, PLAYER_TARGET_CHANGED
-- SavedVariables: plateBar (and threatOff)
--------------------------------------------------------------------------------
local TEXTURES = {
  modern = "Interface\\Buttons\\WHITE8X8",
  classic = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\RageBar\\classic-tint.tga",
}
local FONT = "Fonts\\FRIZQT__.TTF"

local built
local hidden = {} -- [region] = true for the game's art WU hid for Modern
local looks = {} -- [nameplate] = WU's Modern pieces: a frame with .edges and .level

-- The chosen style ("modern" or "classic"), or nil for Game default or while
-- Threat is off.
local function Chosen()
  if db.threatOff or db.plateBar == "default" then return end
  return db.plateBar
end

-- Adds holder's border art (textures whose atlas has "border" or "select" in
-- it) to out, from holder and, when deep, its child frames too.
local function BorderArt(holder, out, deep)
  for _, region in ipairs({ holder:GetRegions() }) do
    local atlas = region:IsObjectType("Texture") and region:GetAtlas()
    if type(atlas) == "string" then
      atlas = atlas:lower()
      if atlas:find("border") or atlas:find("select") then out[#out + 1] = region end
    end
  end
  if deep then
    for _, child in ipairs({ holder:GetChildren() }) do BorderArt(child, out) end
  end
end

-- Hides region for Modern, or shows it again if WU hid it.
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
-- level text inside its right end.
local function NewLook(plate, bar)
  local f = CreateFrame("Frame", nil, plate)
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

-- Styles plate (shown for unit) in the chosen style, or puts back what WU
-- hid on it when the style is not Modern.
local function Style(plate, unit)
  if plate:IsForbidden() then return end
  local bar = ns.PlateHealthBar(plate)
  if bar == plate then return end
  local style = Chosen()
  if style then bar:SetStatusBarTexture(TEXTURES[style]) end
  local modern = style == "modern"
  local uf, art = plate.UnitFrame, {}
  local container = uf.HealthBarsContainer
  if container then BorderArt(container, art, true) end
  BorderArt(bar, art, true)
  for _, region in ipairs(art) do Hide(region, modern) end
  if uf.PlayerLevelDiffFrame then Hide(uf.PlayerLevelDiffFrame, modern) end
  local look = looks[plate] or (modern and NewLook(plate, bar))
  if look then
    look:SetShown(modern)
    if modern then DrawLevel(look.level, unit) end
  end
end

-- Restyles every nameplate on screen, and puts back all WU hid when Modern is
-- left. Used when built, after a change on the options page and after /wu
-- reset.
function ns.RefreshNameplateBar()
  if not built then return end -- not built (druids)
  if Chosen() ~= "modern" then
    for region in pairs(hidden) do Hide(region, false) end
    for _, look in pairs(looks) do look:Hide() end
  end
  if not Chosen() then return end
  for _, plate in ipairs(C_NamePlate.GetNamePlates()) do pcall(Style, plate, plate.namePlateUnitToken) end
end

function ns.BuildNameplateBar()
  built = true
  ns.On("NAME_PLATE_UNIT_ADDED", function(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if plate and Chosen() then pcall(Style, plate, unit) end
  end)
  -- The game shows the gold border when a plate becomes the target.
  ns.On("PLAYER_TARGET_CHANGED", function()
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if plate and Chosen() == "modern" then pcall(Style, plate, "target") end
  end)
  ns.RefreshNameplateBar()
end
