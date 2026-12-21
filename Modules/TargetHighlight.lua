local _, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Target highlight (warriors only, off until turned on, and only with Threat on)
-- Marks your target's nameplate, an idea from Threat Plates (the art is WU's
-- own). Styles: Border (a line around the health bar), Glow (a soft fade
-- around it), Arrow or Amazing Arrow (a medieval arrowhead), pointing down
-- onto the top of the health bar over the unit's name, or Curved Arrow from
-- the left or right, arcing in onto that end of the bar. Arrows are
-- targetSize pixels.
-- Border and Glow sit just outside the threat outline (see Threat.lua), so
-- both show. One frame, moved onto the target's nameplate health bar whenever
-- the target or its nameplate changes, and only parented and anchored to it,
-- so it hides with the bar when the game hides it.
-- Bar color (targetBarOff, its own switch): the target's health bar in
-- targetBarColor. The game keeps recoloring its bar (by threat, for one), so
-- WU leaves the bar's color alone and lays a texture of its own over the
-- fill instead: added to the health bar under its health text, anchored to
-- the fill so it follows the health, with the fill's own texture (desaturated)
-- in the Bar color. It hides when the plate stops being the target.
-- Set up on the Combat > Threat > Target tab of the options page.
-- Events: PLAYER_TARGET_CHANGED, NAME_PLATE_UNIT_ADDED, NAME_PLATE_UNIT_REMOVED
-- SavedVariables: targetOff, targetStyle, targetColor, targetSize, targetBarOff,
--   targetBarColor (and threatOff)
--------------------------------------------------------------------------------
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- The arrow styles' art (WU's own): a plain arrow, the Amazing Arrow (a dark
-- steel medieval arrowhead in its own shading; the style color tints it) and
-- the curved arrow, which arcs in from above and lands on the right end of
-- the bar, or, mirrored, the left end (side 1 or -1).
local ART = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\Target\\"
local ARROWS = {
  arrow = { file = ART .. "arrow.tga" },
  amazing = { file = ART .. "amazing-arrow.tga" },
  curveLeft = { file = ART .. "curved-arrow.tga", side = -1 },
  curveRight = { file = ART .. "curved-arrow.tga", side = 1 },
}
local GAP = 3 -- pixels between the health bar and the highlight, room for the threat outline
local BORDER = 2 -- Border thickness
local GLOW = { 0.7, 0.5, 0.32, 0.18, 0.08 } -- Glow: each 1-pixel ring's alpha, inner to outer
local ARROW_Y = 2 -- a straight arrow's tip sits this far above the health bar, over the unit's name
local TIP_X, TIP_Y = 0.158, 0.124 -- the curved art's tip, as a share of its size from its lower left
local CURVE_IN, CURVE_UP = 10, 3 -- the curved arrow's tip: this far in from the bar's end and above it

local frame, border, glow, arrow, onPlate -- onPlate: the nameplate the frame is on
local tints, tinted = {}, nil -- [health bar] = WU's texture over its fill; the one showing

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

-- Shows WU's Bar color texture over bar's fill (made the first time), with
-- the fill's current texture, or hides the one showing when bar is nil.
local function Tint(bar)
  if tinted and tinted ~= bar then tinted:Hide() end
  tinted = nil
  if not bar then return end
  local fill = bar:GetStatusBarTexture()
  local t = tints[bar]
  if not t then
    t = bar:CreateTexture(nil, "ARTWORK", nil, 7) -- over the fill, under the health text
    t:SetAllPoints(fill)
    t:SetDesaturated(true)
    tints[bar] = t
  end
  local atlas = fill:GetAtlas()
  if atlas then t:SetAtlas(atlas) else t:SetTexture(fill:GetTexture()) end
  local c = db.targetBarColor
  t:SetVertexColor(c.r, c.g, c.b)
  t:Show()
  tinted = t
end

-- Moves the highlight onto the target's nameplate in the chosen style and
-- shows the Bar color on its health bar, or hides them (turned off, Threat
-- off, no target or no nameplate). Used on the events above, after a change
-- on the options page (the health bar style too) and after /wu reset.
function ns.RefreshTargetHighlight()
  if not frame then return end -- not built (druids)
  local plate = not db.threatOff and C_NamePlate.GetNamePlateForUnit("target")
  local bar = plate
  if plate then
    local ok, found = pcall(ns.PlateHealthBar, plate)
    if ok then bar = found end
  end
  pcall(Tint, plate and bar ~= plate and not db.targetBarOff and bar or nil)
  if not plate or bar == plate or db.targetOff then
    frame:Hide()
    frame:SetParent(UIParent)
    onPlate = nil
    return
  end
  frame:SetParent(bar)
  onPlate = plate
  frame:SetFrameLevel(bar:GetFrameLevel() + 3) -- above the threat outline
  AnchorRing(border, bar)
  for _, ring in ipairs(glow) do AnchorRing(ring, bar) end
  local c, style = db.targetColor, db.targetStyle
  local size, art = db.targetSize, ARROWS[style]
  arrow:ClearAllPoints()
  arrow:SetSize(size, size)
  if art and art.side == 1 then
    arrow:SetTexCoord(0, 1, 0, 1)
    arrow:SetPoint("BOTTOMLEFT", bar, "TOPRIGHT", -CURVE_IN - TIP_X * size, CURVE_UP - TIP_Y * size)
  elseif art and art.side == -1 then
    arrow:SetTexCoord(1, 0, 0, 1) -- mirrored
    arrow:SetPoint("BOTTOMRIGHT", bar, "TOPLEFT", CURVE_IN + TIP_X * size, CURVE_UP - TIP_Y * size)
  else
    arrow:SetTexCoord(0, 1, 0, 1)
    arrow:SetPoint("BOTTOM", bar, "TOP", 0, ARROW_Y)
  end
  DrawRing(border, style == "border", c, 1)
  for i, ring in ipairs(glow) do DrawRing(ring, style == "glow", c, GLOW[i]) end
  arrow:SetVertexColor(c.r, c.g, c.b, c.a)
  if art then arrow:SetTexture(art.file) end
  arrow:SetShown(art ~= nil)
  frame:Show()
end

function ns.BuildTargetHighlight()
  frame = CreateFrame("Frame", nil, UIParent)
  border = Ring(GAP, BORDER)
  glow = {}
  for i = 1, #GLOW do glow[i] = Ring(GAP + i - 1, 1) end
  arrow = frame:CreateTexture(nil, "OVERLAY")
  frame:Hide()

  ns.On("PLAYER_TARGET_CHANGED", ns.RefreshTargetHighlight)
  ns.On("NAME_PLATE_UNIT_ADDED", ns.RefreshTargetHighlight)
  ns.On("NAME_PLATE_UNIT_REMOVED", function(unit)
    -- The removed plate may still answer for "target", so compare plates. Its
    -- Bar color goes before the game uses the plate for another unit.
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if plate and tinted then
      local ok, bar = pcall(ns.PlateHealthBar, plate)
      if ok and tints[bar] == tinted then Tint(nil) end
    end
    if plate == onPlate then
      frame:Hide()
      frame:SetParent(UIParent)
      onPlate = nil
    end
  end)
  ns.RefreshTargetHighlight()
end
