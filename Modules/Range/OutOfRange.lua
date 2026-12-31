local _, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Out of range alert (warriors only, off until turned on)
-- Flashes on the screen while your auto attack is on but your target is too
-- far away to hit. Two styles: Text ("OUT OF RANGE") or Curved bars on the
-- left, the right or both sides of your character. The flash type, speed and
-- colors are picked on the Range > Out of Range tab of the options page,
-- which shows a preview.
-- Two signs of being too far away, either is enough:
--   range     the game's in-range answer at melee range (ns.InMelee in
--             Range.lua), at once but up to a yard or so too generous
--   swing     the main hand's swing is ready (see SwingTimer.lua, which times
--             it also while its bar is off) but hasn't come for GRACE seconds.
--             The game doesn't say why, so this also shows while you face the
--             wrong way. Casting and lost control (a stun) don't count.
-- The game gives addons no better sign: C_SwingTimer.IsTargetWithinSwingRange
-- answers nil, and no error is sent for an auto attack that can't reach.
-- It works with the range display off, and only draws; nothing is cast or
-- targeted.
-- Each style has its own Edit Mode spot, "WU Out of Range Text" and "WU Out of
-- Range Bars"; Edit Mode shows the picked one (faded while the alert is off).
-- Addons can't read where the character is on the screen, so the bars sit
-- around the middle of it, where the camera keeps the character.
-- Events: PLAYER_TARGET_CHANGED
-- SavedVariables: oorOff, oorStyle, oorSide, oorFlash, oorSpeed, oorTextSize,
--   oorTextColor, oorBarSize, oorBarColor, oorTextLayouts,
--   oorBarLayouts
--------------------------------------------------------------------------------
local ATTACK = 6603 -- Auto Attack
local TICK = 0.1 -- s between range checks
local GRACE = 0.5 -- s a ready swing may take to come, for lag and small errors in its timing
local FONT = "Fonts\\FRIZQT__.TTF"
-- The bar, tinted in the picked color (its outline stays black), and the
-- white-hot line down its middle.
local ART = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\Range\\curved-bar.tga"
local ART_CORE = "Interface\\AddOns\\WU - Warrior Utilities\\Assets\\Range\\curved-bar-core.tga"
-- Pixels at 100% size, matching the Execute alert's slashes (see Execute.lua),
-- so both are the same size at the same percentage: the box around the bars,
-- a bar's height (its art is half as wide) and how far its middle is from the
-- box's.
local BOX_W, BOX_H, BAR_H, BAR_X = 374, 204, 216, 133
local TEXT_POS = { point = "CENTER", x = 0, y = -70 }
local BAR_POS = { point = "CENTER", x = 0, y = 0 }

-- Seconds one flash cycle takes. Double blink flashes twice a cycle, so even
-- at Fast it stays under three flashes a second (the photosensitivity limit).
local CYCLE = { slow = 1.6, medium = 1.1, fast = 0.7 }
-- Flash types: from how far through the cycle it is (0 to 1), the opacity and,
-- for Swell, the scale.
local FLASH = {
  pulse = function(p) return 0.65 + 0.35 * math.cos(2 * math.pi * p) end,
  blink = function(p) return p < 0.6 and 1 or 0 end,
  double = function(p) return (p < 0.2 or p >= 0.35 and p < 0.55) and 1 or 0 end,
  swell = function(p) return 1 - 0.8 * p, 1 + 0.2 * p end,
}

local alerts -- [style] = its frame on the screen
local places = {} -- [style] = function moving it to its Edit Mode spot
local watcher
local readySince -- when the main hand became ready to swing at this target, nil while it isn't

-- One frame of the flash. art, inside the frame, is what fades and grows, so
-- the frame keeps its own opacity and place.
local function Animate(frame)
  local alpha, scale = FLASH[db.oorFlash]((GetTime() - frame.start) / CYCLE[db.oorSpeed] % 1)
  frame.art:SetAlpha(alpha)
  frame.art:SetScale(scale or 1)
end

-- New curved bar on art, mirrored for the right side. Placed by ns.StyleOutOfRange.
local function NewBar(art, mirrored)
  local bar = art:CreateTexture(nil, "ARTWORK", nil, 1)
  bar:SetTexture(ART)
  bar.core = art:CreateTexture(nil, "ARTWORK", nil, 2)
  bar.core:SetTexture(ART_CORE)
  bar.core:SetAllPoints(bar)
  if mirrored then
    bar:SetTexCoord(1, 0, 0, 1)
    bar.core:SetTexCoord(1, 0, 0, 1)
  end
  return bar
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
    frame.left, frame.right = NewBar(frame.art), NewBar(frame.art, true)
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
    local c, side, size = db.oorBarColor, db.oorSide, db.oorBarSize / 100
    w, h = BOX_W * size, BOX_H * size
    for _, bar in ipairs({ frame.left, frame.right }) do
      local shown = side == "both" or bar == frame[side]
      bar:SetSize(BAR_H / 2 * size, BAR_H * size)
      bar:SetPoint("CENTER", (bar == frame.left and -1 or 1) * BAR_X * size, 0)
      bar:SetVertexColor(c.r, c.g, c.b, c.a)
      bar:SetShown(shown)
      bar.core:SetVertexColor(1, 1, 1, c.a)
      bar.core:SetShown(shown)
    end
  end
  frame:SetSize(w, h)
  frame.art:SetSize(w, h)
end

-- True once the main hand has been ready for GRACE seconds without swinging.
local function SwingOverdue()
  local casting = select(6, UnitCastingInfo("player")) ~= nil -- the one return that is never secret
  if ns.MainSwingLeft() ~= 0 or casting or not HasFullControl() then
    readySince = nil
    return false
  end
  readySince = readySince or GetTime()
  return GetTime() - readySince >= GRACE
end

-- True while auto attack is on and the target is alive and not being hit.
local function OutOfRange()
  if not C_Spell.IsCurrentSpell(ATTACK) or not UnitExists("target") or UnitIsDeadOrGhost("target") then
    readySince = nil
    return false
  end
  return SwingOverdue() or ns.InMelee("target") == false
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
  ns.On("PLAYER_TARGET_CHANGED", function()
    readySince = nil
    Watch()
  end)
  ns.RefreshOutOfRange()
end
