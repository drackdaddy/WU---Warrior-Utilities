local addonName, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Rage bar
-- The bar: rage fill and number, up to three marks with a glow past each
-- (a mark set to 0 is off; the highest mark gets the brightest glow), three
-- styles (Rage has a choice of borders), four colors, size, "only show in
-- combat", and switches to turn off the marks or the whole bar. It is moved
-- and set up in Blizzard's Edit Mode (see Edit Mode below).
-- Marks are a percent of max rage (100 for warriors). The glow alpha comes
-- from UnitPowerPercent curves, so it works even when rage is secret.
-- Rage changes only redraw the fill, number and glow; showing or hiding the
-- bar is checked on combat, form, Edit Mode and setting changes.
-- On druids the bar only shows while the player's power type is rage (Bear
-- and Dire Bear Form); UNIT_DISPLAYPOWER fires when a form change swaps it.
-- Events: UNIT_POWER_UPDATE, UNIT_MAXPOWER, UNIT_DISPLAYPOWER (player),
--   PLAYER_ENTERING_WORLD, PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED
-- SavedVariables: barOff, marksOff, mark1, mark2, mark3, hideTicks, layouts,
--   combatOnly, scale, style, color, border
--------------------------------------------------------------------------------
local RAGE = Enum.PowerType.Rage
local ASSET = "Interface\\AddOns\\" .. addonName .. "\\Assets\\RageBar\\"
local FONT = "Fonts\\FRIZQT__.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BASE_W, BASE_H = 268, 38 -- bar size at 100%
local BORDER = { 0.32, 0.28, 0.22, 1 } -- Modern panel edge
local holder, bar, label, plate, trough
local ticks = {}
local glows = {} -- glow layers, dimmest first
local curves = {} -- curves[i] gates glows[i]; nil when fewer marks are on
local artTop, artBottom = 0, 0 -- px the border art sticks out past the holder, set by ApplyStyle

--------------------------------------------------------------------------------
-- Marks, glow and value
--------------------------------------------------------------------------------
-- Curve that returns 0 below at (0..1 of max rage) and 1 from at upward.
local function GateCurve(at)
  at = math.min(0.99, math.max(0.01, at))
  local c = C_CurveUtil.CreateCurve()
  c:AddPoint(0, 0)
  c:AddPoint(at - 0.002, 0)
  c:AddPoint(at, 1)
  c:AddPoint(1, 1)
  return c
end

-- Builds one curve per mark that is on (not 0), lowest mark first, so the
-- brightest glow layer goes with the highest mark whichever slot it is in.
local function BuildCurves()
  local at = {}
  for i = 1, #glows do
    local mark = db["mark" .. i]
    if mark > 0 then at[#at + 1] = mark end
  end
  table.sort(at)
  for i = 1, #glows do curves[i] = at[i] and GateCurve(at[i] / 100) end
end

-- Places the marks and shows or hides them, their values and the glow
-- ("Disable Marks" turns off all marks and the glow; a mark at 0 is off).
-- Every size, style and mark change ends here, so this also tells the swing
-- timer, which may be snapped to the bar.
local function ApplyMarks()
  local w, h = bar:GetWidth(), bar:GetHeight()
  for i, tick in ipairs(ticks) do
    local mark = db["mark" .. i]
    tick:ClearAllPoints()
    tick:SetPoint("CENTER", bar, "LEFT", w * mark / 100, 0)
    tick:SetHeight(h + 6)
    tick:SetShown(not db.marksOff and mark > 0)
    tick.text:SetText(mark)
    tick.text:SetShown(not db.hideTicks)
  end
  for i, g in ipairs(glows) do g:SetShown(not db.marksOff and curves[i] ~= nil) end
  ns.RefreshSwingTimer()
end

-- Draws the current rage: fill, number and glow. UnitPower may be secret in
-- combat; it is only displayed, and the glow comes from curves.
local function UpdateRage()
  local rage = UnitPower("player", RAGE)
  bar:SetValue(rage)
  label:SetText(rage)
  for i, g in ipairs(glows) do
    if curves[i] then g:SetAlpha(UnitPowerPercent("player", RAGE, false, curves[i])) end
  end
end

local function UpdateMax()
  bar:SetMinMaxValues(0, UnitPowerMax("player", RAGE))
  UpdateRage()
end

-- Shows or hides the bar, and redraws it when shown. The bar always shows in
-- Edit Mode so it can be selected even when "only show in combat",
-- "Disable Rage Bar" or a druid's non-rage form would hide it; a disabled bar
-- is shown faded there. Warriors always use rage, so only druids are asked
-- for their power type.
local function UpdateShown()
  local hasRage = ns.isWarrior or UnitPowerType("player") == RAGE
  local show = LEM:IsInEditMode()
    or not db.barOff and hasRage and (not db.combatOnly or UnitAffectingCombat("player"))
  holder:SetShown(show)
  holder:SetAlpha(db.barOff and 0.4 or 1)
  if show then UpdateMax() end
end

ns.On("UNIT_POWER_UPDATE", function() if holder:IsShown() then UpdateRage() end end)
ns.On("UNIT_MAXPOWER", function() if holder:IsShown() then UpdateMax() end end)
ns.On("UNIT_DISPLAYPOWER", UpdateShown)
ns.On("PLAYER_ENTERING_WORLD", UpdateShown)
ns.On("PLAYER_REGEN_DISABLED", UpdateShown)
ns.On("PLAYER_REGEN_ENABLED", UpdateShown)

-- Nearest whole number to n (number or text), limited to 0..99 (0 = off).
local function MarkValue(n)
  return math.min(99, math.max(0, math.floor((tonumber(n) or 0) + 0.5)))
end

-- Sets the marks from numbers or text and redraws the bar. c is optional:
-- when nil, Mark III keeps its value.
function ns.SetMarks(a, b, c)
  db.mark1, db.mark2, db.mark3 = MarkValue(a), MarkValue(b), MarkValue(c or db.mark3)
  BuildCurves()
  ApplyMarks()
  UpdateShown()
end

--------------------------------------------------------------------------------
-- Styles and colors
--------------------------------------------------------------------------------
-- inset: bar inset in the holder (left, top, right, bottom)
-- fill / tint: bar texture for red / other colors
-- frame: overlay art (Rage uses the chosen border instead, see BORDERS)
-- trough: background art (Classic also uses full-size glow)
-- label: anchor point, x offset, width; font: size bonus
local STYLES = {
  modern = {
    inset = { 8, 10, 36, 8 }, fill = WHITE, tint = WHITE, bg = { 0.05, 0.04, 0.03, 0.9 },
    label = { "RIGHT", -8, 28 }, font = 0, outline = "", text = { 1, 1, 1 }, tick = { 0.93, 0.88, 0.78, 3 },
  },
  classic = {
    inset = { 3, 3, 3, 3 }, fill = ASSET .. "classic-rage", tint = ASSET .. "classic-tint", bg = { 0, 0, 0, 0 },
    frame = ASSET .. "classic-frame", trough = ASSET .. "classic-bg",
    label = { "CENTER", 0, 72 }, font = 0, outline = "OUTLINE", text = { 1, 0.82, 0 }, tick = { 1, 0.82, 0.2, 2 },
  },
  rage = {
    inset = { 6, 6, 6, 6 }, fill = ASSET .. "fury-fill", tint = ASSET .. "fury-tint", bg = { 0.05, 0.02, 0.01, 0.9 },
    label = { "RIGHT", -10, 40 }, font = 1, outline = "OUTLINE", text = { 1, 0.9, 0.72 }, tick = { 1, 0.42, 0.18, 2 },
  },
}

-- Rage style borders ("none" has no entry). out: how far the art sticks out
-- past the holder (left, top, right, bottom) in px at 100% size, for spikes,
-- chains and blade tips. Every border leaves the bar's 6 px inset clear.
local NO_OUT = { 0, 0, 0, 0 }
local BORDERS = {
  iron = { file = "border-iron", out = NO_OUT },
  riveted = { file = "border-riveted", out = { 2, 2, 2, 2 } },
  spiked = { file = "border-spiked", out = { 1, 8, 1, 8 } },
  bronze = { file = "border-bronze", out = { 1, 1, 1, 1 } },
  chain = { file = "border-chain", out = { 2, 5, 2, 5 } },
  molten = { file = "border-molten", out = NO_OUT },
  lava = { file = "border-lava", out = { 4, 4, 4, 4 } },
  blade = { file = "border-blade", out = { 12, 4, 12, 4 } },
}

-- glow: one color per glow layer, dimmest first; the third is hotter so the
-- highest mark stands out.
local COLORS = {
  red = { bar = { 0.86, 0.18, 0.14 }, glow = { { 0.95, 0.16, 0.08 }, { 0.70, 0.28, 0.08 }, { 1.0, 0.55, 0.20 } } },
  blue = { bar = { 0.25, 0.55, 1.0 }, glow = { { 0.15, 0.40, 1.0 }, { 0.30, 0.50, 0.70 }, { 0.50, 0.75, 1.0 } } },
  yellow = { bar = { 1.0, 0.78, 0.12 }, glow = { { 1.0, 0.72, 0.08 }, { 0.70, 0.58, 0.22 }, { 1.0, 0.92, 0.45 } } },
  green = { bar = { 0.20, 0.85, 0.28 }, glow = { { 0.10, 0.70, 0.18 }, { 0.28, 0.62, 0.24 }, { 0.50, 0.95, 0.50 } } },
}

local function ApplyStyle()
  local s, c = STYLES[db.style], COLORS[db.color]
  local red = db.color == "red"
  local tex = red and s.fill or s.tint

  -- Background: Modern draws the holder panel; the others use their art.
  local panel = db.style == "modern"
  holder:SetBackdropColor(0.07, 0.07, 0.08, panel and 0.82 or 0)
  holder:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], panel and 1 or 0)
  local b = db.style == "rage" and BORDERS[db.border]
  local frame, out, p = b and ASSET .. b.file or s.frame, b and b.out or NO_OUT, db.scale / 100
  artTop, artBottom = out[2] * p, out[4] * p
  plate:ClearAllPoints()
  plate:SetPoint("TOPLEFT", -out[1] * p, artTop)
  plate:SetPoint("BOTTOMRIGHT", out[3] * p, -artBottom)
  plate:SetTexture(frame)
  plate:SetShown(frame ~= nil)
  trough:SetTexture(s.trough)
  trough:SetShown(s.trough ~= nil)

  -- Fill: red art keeps its own colors, everything else is tinted.
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", s.inset[1], -s.inset[2])
  bar:SetPoint("BOTTOMRIGHT", -s.inset[3], s.inset[4])
  bar:SetStatusBarTexture(tex)
  if red and tex ~= WHITE then bar:SetStatusBarColor(1, 1, 1) else bar:SetStatusBarColor(unpack(c.bar)) end
  bar.bg:SetColorTexture(unpack(s.bg))

  -- Glow: Classic glows in the bar's art shape, the others are a flat inset fill.
  local inset = s.trough and 0 or 1
  for i, g in ipairs(glows) do
    g.tex:SetTexture(s.trough and tex or WHITE)
    g.tex:SetVertexColor(unpack(c.glow[i]))
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", inset, -inset)
    g:SetPoint("BOTTOMRIGHT", -inset, inset)
  end

  -- Rage number, scaled with bar size.
  label:ClearAllPoints()
  label:SetPoint(s.label[1], holder, s.label[1], s.label[2], 0)
  label:SetWidth(s.label[3])
  label:SetJustifyH(s.label[1])
  label:SetFont(FONT, math.max(10, math.floor(12 * db.scale / 100)) + s.font, s.outline)
  label:SetTextColor(unpack(s.text))

  for _, tick in ipairs(ticks) do
    tick:SetWidth(s.tick[4])
    tick.tex:SetVertexColor(s.tick[1], s.tick[2], s.tick[3])
    tick.text:SetTextColor(s.tick[1], s.tick[2], s.tick[3])
  end
  ApplyMarks()
end

-- What the swing timer needs to snap to the bar and match it: the bar's
-- frame, its style's tintable fill texture, and how many pixels its border art
-- and shown mark values reach above and below the frame.
function ns.RageBarEdges()
  local s, above = STYLES[db.style], artTop
  for _, tick in ipairs(ticks) do
    if tick:IsShown() and tick.text:IsShown() then
      -- A mark ends 3 px above the fill (ApplyMarks), its value 2 px above that (MakeTick).
      above = math.max(above, tick.text:GetStringHeight() + 5 - s.inset[2])
    end
  end
  return holder, s.tint, above, artBottom
end

local function ApplySize()
  local p = db.scale / 100
  holder:SetSize(BASE_W * p, BASE_H * p)
  ApplyStyle()
end

--------------------------------------------------------------------------------
-- Edit Mode: position and settings
-- Registered through ns.AddEditModeFrame (see Core.lua); positions are kept
-- per Edit Mode layout in db.layouts. Outside Edit Mode the bar takes no
-- mouse input, so clicks pass through to the world.
--------------------------------------------------------------------------------
local DEFAULT_POS = { point = "CENTER", x = 0, y = -170 }
local ApplyPosition -- set by RegisterEditMode

local function BarOff() return db.barOff end
local function NotRage() return db.style ~= "rage" end
local function MarksOff() return db.barOff or db.marksOff end

local function ApplyMarkValues()
  ns.SetMarks(db.mark1, db.mark2, db.mark3)
end

local function RegisterEditMode()
  local T, Option, Choices = LEM.SettingType, ns.EditModeOption, ns.EditModeChoices
  local mark = { minValue = 0, maxValue = 99, valueStep = 1 } -- 0 = off
  local borders = Choices("border")
  borders.hidden = NotRage -- the Style dropdown refreshes the panel, so this follows it
  ApplyPosition = ns.AddEditModeFrame(holder, "layouts", DEFAULT_POS, "WU Rage Bar", {
    Option(T.Checkbox, "Disable Rage Bar", "barOff", UpdateShown),
    Option(T.Checkbox, "Only Show in Combat", "combatOnly", UpdateShown, BarOff),
    Option(T.Slider, "Bar Size (%)", "scale", ApplySize, BarOff, { minValue = 50, maxValue = 200, valueStep = 5 }),
    Option(T.Dropdown, "Style", "style", ApplyStyle, BarOff, Choices("style")),
    Option(T.Dropdown, "Border", "border", ApplyStyle, BarOff, borders),
    Option(T.Dropdown, "Color", "color", ApplyStyle, BarOff, Choices("color")),
    Option(T.Checkbox, "Disable Marks", "marksOff", ApplyMarks, BarOff),
    Option(T.Slider, "Mark I", "mark1", ApplyMarkValues, MarksOff, mark),
    Option(T.Slider, "Mark II", "mark2", ApplyMarkValues, MarksOff, mark),
    Option(T.Slider, "Mark III", "mark3", ApplyMarkValues, MarksOff, mark),
    Option(T.Checkbox, "Hide Mark Values", "hideTicks", ApplyMarks, MarksOff),
  }, UpdateShown)
end

--------------------------------------------------------------------------------
-- Building the bar
--------------------------------------------------------------------------------
-- Plain frame over the holder at a fixed level above it.
local function Layer(level)
  local f = CreateFrame("Frame", nil, holder)
  f:SetAllPoints()
  f:SetFrameLevel(holder:GetFrameLevel() + level)
  return f
end

-- Glow layer over the fill. UpdateRage gates its alpha by rage; the pulse
-- (from -> to alpha over dur seconds) loops forever.
local function FlashLayer(from, to, dur)
  local gate = CreateFrame("Frame", nil, bar)
  gate:SetAlpha(0)
  local flash = CreateFrame("Frame", nil, gate)
  flash:SetAllPoints()
  gate.tex = flash:CreateTexture(nil, "ARTWORK")
  gate.tex:SetAllPoints()
  gate.tex:SetBlendMode("ADD")
  local ag = flash:CreateAnimationGroup()
  ag:SetLooping("BOUNCE")
  local a = ag:CreateAnimation("Alpha")
  a:SetFromAlpha(from)
  a:SetToAlpha(to)
  a:SetDuration(dur)
  ag:Play()
  return gate
end

local function MakeTick()
  local f = CreateFrame("Frame", nil, holder)
  f:SetFrameLevel(holder:GetFrameLevel() + 8)
  f.tex = f:CreateTexture(nil, "OVERLAY")
  f.tex:SetAllPoints()
  f.tex:SetColorTexture(1, 1, 1, 1)
  f.tex:SetBlendMode("ADD")
  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  f.text:SetPoint("BOTTOM", f, "TOP", 0, 2)
  return f
end

-- Applies every bar setting: marks, position, size, style and visibility.
-- Used when the bar is built and after /wu reset.
function ns.RefreshBar()
  BuildCurves()
  ApplyPosition()
  ApplySize()
  UpdateShown()
end

function ns.BuildBar()
  -- Flat panel with a 1px edge; ApplyStyle sets its colors per style.
  holder = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  holder:SetClampedToScreen(true)
  holder:SetBackdrop({
    bgFile = WHITE, edgeFile = WHITE, tile = true, tileSize = 8, edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
  })

  trough = holder:CreateTexture(nil, "BACKGROUND")
  trough:SetAllPoints()

  bar = CreateFrame("StatusBar", nil, holder)
  bar.bg = bar:CreateTexture(nil, "BACKGROUND")
  bar.bg:SetAllPoints()
  bar:SetScript("OnSizeChanged", ApplyMarks)
  -- Glow layers stack (ADD blend), so each mark passed adds light; the third
  -- pulses hardest and fastest.
  glows[1] = FlashLayer(0.22, 0.55, 0.70)
  glows[2] = FlashLayer(0.16, 0.38, 0.36)
  glows[3] = FlashLayer(0.25, 0.70, 0.22)

  plate = Layer(12):CreateTexture(nil, "ARTWORK") -- anchored by ApplyStyle
  label = Layer(14):CreateFontString(nil, "OVERLAY")
  ticks[1], ticks[2], ticks[3] = MakeTick(), MakeTick(), MakeTick()

  RegisterEditMode()
  ns.RefreshBar()
end
