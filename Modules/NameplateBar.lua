local _, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Nameplate health bar style (warriors only, with Threat turned on)
-- Modern (flat) or Classic (glossy, the rage bar's Classic fill) on every
-- nameplate health bar the game lets addons change. The game still colors
-- the bar; only the texture under the color changes. Game default leaves the
-- bars alone. WU keeps none of the game's own textures, so going back to
-- Game default shows after /reload.
-- This is the only thing WU sets on a Blizzard nameplate: the health bar's
-- texture, through its own SetStatusBarTexture. Nothing about what the bar
-- shows is read or changed. A plate the game keeps from addons (forbidden)
-- is skipped.
-- Set on the Combat > Threat sub-tab of the options page.
-- Events: NAME_PLATE_UNIT_ADDED
-- SavedVariables: plateBar (and threatOff)
--------------------------------------------------------------------------------
local built
local TEXTURES = {
  modern = "Interface\\Buttons\\WHITE8X8",
  classic = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\RageBar\\classic-tint.tga",
}

-- Puts texture on plate's health bar.
local function Style(plate, texture)
  if plate:IsForbidden() then return end
  local bar = ns.PlateHealthBar(plate)
  if bar ~= plate then bar:SetStatusBarTexture(texture) end
end

-- The chosen texture, or nil for Game default or while Threat is off.
local function Chosen()
  return not db.threatOff and TEXTURES[db.plateBar]
end

-- Restyles every nameplate on screen. Used when built, after a change on the
-- options page and after /wu reset.
function ns.RefreshNameplateBar()
  if not built then return end -- not built (druids)
  local texture = Chosen()
  if not texture then return end
  for _, plate in ipairs(C_NamePlate.GetNamePlates()) do pcall(Style, plate, texture) end
end

function ns.BuildNameplateBar()
  built = true
  ns.On("NAME_PLATE_UNIT_ADDED", function(unit)
    local texture, plate = Chosen(), C_NamePlate.GetNamePlateForUnit(unit)
    if texture and plate then pcall(Style, plate, texture) end
  end)
  ns.RefreshNameplateBar()
end
