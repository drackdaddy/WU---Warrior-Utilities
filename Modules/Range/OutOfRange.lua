local _, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Out of range alert (warriors only, off until turned on)
-- Flashes on the screen while your auto attack is on but your target is too
-- far away to hit. Two styles: Text ("OUT OF RANGE") or Curved bars on the
-- left, the right or both sides of your character. The flash type, speed and
-- colors are picked on the Range > Out of Range tab of the options page,
-- which shows a preview.
-- Range is the game's own in-range answer at melee range (ns.InMelee in
-- Range.lua), so this works with the range display off. When the game gives
-- no answer, nothing shows. It only draws; nothing is cast or targeted.
-- Each style has its own Edit Mode spot, "WU Out of Range Text" and "WU Out of
-- Range Bars"; Edit Mode shows the picked one (faded while the alert is off).
-- Addons can't read where the character is on the screen, so the bars sit
-- around the middle of it, where the camera keeps the character.
-- Events: PLAYER_TARGET_CHANGED
-- SavedVariables: oorOff, oorStyle, oorSide, oorFlash, oorSpeed, oorTextSize,
--   oorTextColor, oorBarHeight, oorBarGap, oorBarColor, oorTextLayouts,
--   oorBarLayouts
--------------------------------------------------------------------------------
local ATTACK = 6603 -- Auto Attack
local TICK = 0.1 -- s between range checks
local FONT = "Fonts\\FRIZQT__.TTF"
local ART = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\Range\\curved-bar.tga"
local ART_RATIO = 0.25 -- the art's width over its height
local TEXT_POS = { point = "CENTER", x = 0, y = -70 }
local BAR_POS = { point = "CENTER", x = 0, y = 0 }

-- Seconds one flash cycle takes. Double blink flashes twice a cycle, so even
-- at Fast it stays under three flashes a second (the photosensitivity limit).
local CYCLE = { slow = 1.6, medium = 1.1, fast = 0.7 }
-- Flash types: from how far through the cycle it is (0 to 1), the opacity and,
-- for Swell, the scale.
local FLASH = {
  pulse = function(p) return 0.55 + 0.45 * math.cos(2 * math.pi * p) end,
  blink = function(p) return p < 0.6 and 1 or 0 end,
  double = function(p) return (p < 0.2 or p >= 0.35 and p < 0.55) and 1 or 0 end,
  swell = function(p) return 1 - 0.8 * p, 1 + 0.2 * p end,
}

local alerts -- [style] = its frame on the screen
local places = {} -- [style] = function moving it to its Edit Mode spot
local watcher

-- One frame of the flash. art, inside the frame, is what fades and grows, so
-- the frame keeps its own opacity and place.
local function Animate(frame)
  local alpha, scale = FLASH[db.oorFlash]((GetTime() - frame.start) / CYCLE[db.oorSpeed] % 1)
  frame.art:SetAlpha(alpha)
  frame.art:SetScale(scale or 1)
end

-- New alert in style ("text" or "bars") on parent, flashing while shown. Also
-- used for the preview on the options page.
function ns.NewOutOfRange(parent, style)
  local frame = CreateFrame("Frame", nil, parent)
  frame:Hide()
  frame.start = 0
  frame.art = CreateFrame("Frame", nil, frame)
  frame.art:SetPoint("CENTER")
  if style == "text" then
    frame.text = frame.art:CreateFontString(nil, "OVERLAY")
    frame.text:SetPoint("CENTER")
  else
    frame.left = frame.art:CreateTexture(nil, "ARTWORK")
    frame.left:SetTexture(ART)
    frame.left:SetPoint("LEFT")
    frame.right = frame.art:CreateTexture(nil, "ARTWORK")
    frame.right:SetTexture(ART)
    frame.right:SetTexCoord(1, 0, 0, 1) -- mirrored
    frame.right:SetPoint("RIGHT")
  end
  frame:SetScript("OnShow", function(self) self.start = GetTime() end)
  frame:SetScript("OnUpdate", Animate)
  return frame
end

-- Applies the size, color and side settings to an alert from ns.NewOutOfRange.
function ns.StyleOutOfRange(frame)
  local w, h
  if frame.text then
    local c = db.oorTextColor
    frame.text:SetFont(FONT, db.oorTextSize, "OUTLINE")
    frame.text:SetText("OUT OF RANGE") -- after SetFont: text needs a font
    frame.text:SetTextColor(c.r, c.g, c.b, c.a)
    w, h = frame.text:GetStringWidth(), frame.text:GetStringHeight()
  else
    local c, side = db.oorBarColor, db.oorSide
    h = db.oorBarHeight
    w = 2 * (db.oorBarGap + h * ART_RATIO)
    for _, bar in ipairs({ frame.left, frame.right }) do
      bar:SetSize(h * ART_RATIO, h)
      bar:SetVertexColor(c.r, c.g, c.b, c.a)
    end
    frame.left:SetShown(side ~= "right")
    frame.right:SetShown(side ~= "left")
  end
  frame:SetSize(w, h)
  frame.art:SetSize(w, h)
end

-- True while auto attack is on and the target is alive and out of melee range.
local function OutOfRange()
  return C_Spell.IsCurrentSpell(ATTACK) and UnitExists("target") and not UnitIsDeadOrGhost("target")
    and ns.InMelee("target") == false
end

-- Shows the picked style while out of range (always in Edit Mode, so it can be
-- placed) and hides the other.
local function Update()
  local shown = LEM:IsInEditMode() or not db.oorOff and OutOfRange()
  for style, frame in pairs(alerts) do frame:SetShown(shown and style == db.oorStyle) end
end

-- Runs the range checks only while the alert is on and there is a target.
local function Watch()
  watcher:SetShown(not db.oorOff and UnitExists("target"))
  Update()
end

-- Applies every setting; used when built, after a setting changes on the
-- options page or in Edit Mode, and after /wu reset.
function ns.RefreshOutOfRange()
  for style, frame in pairs(alerts) do
    ns.StyleOutOfRange(frame)
    frame:SetAlpha(db.oorOff and 0.4 or 1) -- only seen in Edit Mode while off
    places[style]()
  end
  Watch()
end

function ns.BuildOutOfRange()
  alerts = { text = ns.NewOutOfRange(UIParent, "text"), bars = ns.NewOutOfRange(UIParent, "bars") }
  watcher = CreateFrame("Frame", nil, UIParent)
  local since = 0
  watcher:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < TICK then return end
    since = 0
    Update()
  end)

  local function EditModeFrame(style, key, pos, name)
    places[style] = ns.AddEditModeFrame(alerts[style], key, pos, name, {
      ns.EditModeOption(LEM.SettingType.Checkbox, "Disable Out of Range Alert", "oorOff", ns.RefreshOutOfRange),
    }, Update)
  end
  EditModeFrame("text", "oorTextLayouts", TEXT_POS, "WU Out of Range Text")
  EditModeFrame("bars", "oorBarLayouts", BAR_POS, "WU Out of Range Bars")
  ns.On("PLAYER_TARGET_CHANGED", Watch)
  ns.RefreshOutOfRange()
end
