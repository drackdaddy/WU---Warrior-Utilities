local _, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Target highlight (warriors only, off until turned on, and only with Threat on)
-- Marks your target's nameplate, an idea from Threat Plates (the art is WU's
-- own). Styles: Border (a line around the health bar), Glow (a soft fade
-- around it) or Arrow (pointing down onto the top of the health bar, over the unit's
-- name, targetSize pixels).
-- Border and Glow sit just outside the threat outline (see Threat.lua), so
-- both show. One frame, moved onto the target's nameplate whenever the target
-- or its nameplate changes, and only parented and anchored to it.
-- Bar color (targetBarOff, its own switch): the target's health bar in
-- targetBarColor in place of the game's color. This one is set on Blizzard's
-- health bar (SetStatusBarColor): again on each threat update in combat, as
-- the game may color it over, and put back to the game's color when the
-- plate stops being the target (the color the game keeps on the bar, or the
-- unit's selection color).
-- Set up on the Combat > Threat sub-tab of the options page.
-- Events: PLAYER_TARGET_CHANGED, NAME_PLATE_UNIT_ADDED, NAME_PLATE_UNIT_REMOVED
-- SavedVariables: targetOff, targetStyle, targetColor, targetSize, targetBarOff,
--   targetBarColor (and threatOff)
--------------------------------------------------------------------------------
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ARROW = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\Target\\arrow.tga"
local GAP = 3 -- pixels between the health bar and the highlight, room for the threat outline
local BORDER = 2 -- Border thickness
local GLOW = { 0.7, 0.5, 0.32, 0.18, 0.08 } -- Glow: each 1-pixel ring's alpha, inner to outer
local ARROW_Y = 2 -- the arrow's tip sits this far above the health bar, over the unit's name

local frame, border, glow, arrow
local colored, coloredUnit -- the health bar WU colored and its plate's unit token

-- Four textures forming a ring thickness pixels wide, offset pixels outside
-- the frame's health bar (anchored later by Anchor).
local function Ring(offset, thickness)
  local ring = { offset = offset, thickness = thickness }
  for i = 1, 4 do
    ring[i] = frame:CreateTexture(nil, "OVERLAY")
    ring[i]:SetTexture(WHITE)
  end
  return ring
end

-- Anchors ring around bar.
local function AnchorRing(ring, bar)
  local o, t = ring.offset, ring.thickness
  local top, bottom, left, right = ring[1], ring[2], ring[3], ring[4]
  for i = 1, 4 do ring[i]:ClearAllPoints() end
  top:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", -o - t, o)
  top:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", o + t, o)
  top:SetHeight(t)
  bottom:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", -o - t, -o)
  bottom:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", o + t, -o)
  bottom:SetHeight(t)
  left:SetPoint("TOPRIGHT", bar, "TOPLEFT", -o, o)
  left:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT", -o, -o)
  left:SetWidth(t)
  right:SetPoint("TOPLEFT", bar, "TOPRIGHT", o, o)
  right:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT", o, -o)
  right:SetWidth(t)
end

-- Colors ring (alpha times the color's own) and shows or hides it.
local function DrawRing(ring, shown, c, alpha)
  for i = 1, 4 do
    ring[i]:SetVertexColor(c.r, c.g, c.b, c.a * alpha)
    ring[i]:SetShown(shown)
  end
end

-- Puts the game's color back on the bar WU colored: the color the game keeps
-- on it, or the unit's selection color.
local function Uncolor()
  if not colored then return end
  local bar, unit = colored, coloredUnit
  colored, coloredUnit = nil, nil
  local r, g, b = rawget(bar, "r"), rawget(bar, "g"), rawget(bar, "b")
  if type(r) == "number" and not issecretvalue(r) and not issecretvalue(g) and not issecretvalue(b) then
    pcall(bar.SetStatusBarColor, bar, r, g, b)
  elseif unit then
    pcall(function() bar:SetStatusBarColor(UnitSelectionColor(unit)) end)
  end
end

-- Colors the target's health bar in the Bar color again. Used by the threat
-- update in combat (see Threat.lua), as the game may color it over.
function ns.ColorTargetBar()
  if colored then
    local c = db.targetBarColor
    pcall(colored.SetStatusBarColor, colored, c.r, c.g, c.b)
  end
end

-- Moves the highlight onto the target's nameplate in the chosen style and
-- colors its health bar, or hides and puts back the color (turned off, Threat
-- off, no target or no nameplate). Used on the events above, after a change
-- on the options page and after /wu reset.
function ns.RefreshTargetHighlight()
  if not frame then return end -- not built (druids)
  local plate = not db.threatOff and C_NamePlate.GetNamePlateForUnit("target")
  local bar = plate
  if plate then
    local ok, found = pcall(ns.PlateHealthBar, plate)
    if ok then bar = found end
  end
  if colored and (colored ~= bar or db.targetBarOff) then Uncolor() end
  if plate and bar ~= plate and not db.targetBarOff then
    colored, coloredUnit = bar, plate.namePlateUnitToken
    ns.ColorTargetBar()
  end
  if not plate or db.targetOff then
    frame:Hide()
    frame:SetParent(UIParent)
    return
  end
  frame:SetParent(plate)
  frame:SetFrameLevel(bar:GetFrameLevel() + 3) -- above the threat outline
  AnchorRing(border, bar)
  for _, ring in ipairs(glow) do AnchorRing(ring, bar) end
  arrow:ClearAllPoints()
  arrow:SetPoint("BOTTOM", bar, "TOP", 0, ARROW_Y)
  arrow:SetSize(db.targetSize, db.targetSize)
  local c, style = db.targetColor, db.targetStyle
  DrawRing(border, style == "border", c, 1)
  for i, ring in ipairs(glow) do DrawRing(ring, style == "glow", c, GLOW[i]) end
  arrow:SetVertexColor(c.r, c.g, c.b, c.a)
  arrow:SetShown(style == "arrow")
  frame:Show()
end

function ns.BuildTargetHighlight()
  frame = CreateFrame("Frame", nil, UIParent)
  border = Ring(GAP, BORDER)
  glow = {}
  for i = 1, #GLOW do glow[i] = Ring(GAP + i - 1, 1) end
  arrow = frame:CreateTexture(nil, "OVERLAY")
  arrow:SetTexture(ARROW)
  frame:Hide()

  ns.On("PLAYER_TARGET_CHANGED", ns.RefreshTargetHighlight)
  ns.On("NAME_PLATE_UNIT_ADDED", ns.RefreshTargetHighlight)
  ns.On("NAME_PLATE_UNIT_REMOVED", function(unit)
    -- The removed plate may still answer for "target", so compare plates. Its
    -- bar gets the game's color back before the plate is used for another unit.
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if colored and plate and colored == select(2, pcall(ns.PlateHealthBar, plate)) then Uncolor() end
    if plate == frame:GetParent() then
      frame:Hide()
      frame:SetParent(UIParent)
    end
  end)
  ns.RefreshTargetHighlight()
end
