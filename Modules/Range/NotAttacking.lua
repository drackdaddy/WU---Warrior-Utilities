local _, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Not attacking alert (warriors only, off until turned on)
-- Flashes NOT ATTACKING!! on the screen while your auto attack is on but you
-- aren't hitting your target. The flash type, speed, size and color are picked
-- on the Range > Not Attacking tab of the options page, which shows a preview.
-- Two signs of not attacking, either is enough:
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
-- Moved in Edit Mode as "WU Not Attacking" (faded there while the alert is off).
-- Events: PLAYER_TARGET_CHANGED
-- SavedVariables: oorOff, oorFlash, oorSpeed, oorTextSize, oorTextColor,
--   oorTextLayouts (named after the alert's first name, Out of Range)
--------------------------------------------------------------------------------
local ATTACK = 6603 -- Auto Attack
local TICK = 0.1 -- s between range checks
local GRACE = 0.5 -- s a ready swing may take to come, for lag and small errors in its timing
local FONT = "Fonts\\FRIZQT__.TTF"
local DEFAULT_POS = { point = "CENTER", x = 0, y = -70 }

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

local alert, watcher, PlacePosition
local readySince -- when the main hand became ready to swing at this target, nil while it isn't

-- One frame of the flash. art, inside the frame, is what fades and grows, so
-- the frame keeps its own opacity and place.
local function Animate(frame)
  local alpha, scale = FLASH[db.oorFlash]((GetTime() - frame.start) / CYCLE[db.oorSpeed] % 1)
  frame.art:SetAlpha(alpha)
  frame.art:SetScale(scale or 1)
end

-- New alert on parent, flashing while shown. Also used for the preview on the
-- options page.
function ns.NewNotAttacking(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame:Hide()
  frame.start = 0
  frame.art = CreateFrame("Frame", nil, frame)
  frame.art:SetPoint("CENTER")
  frame.text = frame.art:CreateFontString(nil, "OVERLAY")
  frame.text:SetPoint("CENTER")
  frame:SetScript("OnShow", function(self) self.start = GetTime() end)
  frame:SetScript("OnUpdate", Animate)
  return frame
end

-- Applies the size and color settings to an alert from ns.NewNotAttacking.
function ns.StyleNotAttacking(frame)
  local c = db.oorTextColor
  frame.text:SetFont(ns.TextFont(FONT), db.oorTextSize, "OUTLINE")
  frame.text:SetText(ns.L["NOT ATTACKING!!"]) -- after SetFont: text needs a font
  frame.text:SetTextColor(c.r, c.g, c.b, c.a)
  local w, h = frame.text:GetStringWidth(), frame.text:GetStringHeight()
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
local function NotAttacking()
  if not C_Spell.IsCurrentSpell(ATTACK) or not UnitExists("target") or UnitIsDeadOrGhost("target") then
    readySince = nil
    return false
  end
  return SwingOverdue() or ns.InMelee("target") == false
end

-- Shows the alert while not attacking, and always in Edit Mode, so it can be placed.
local function Update()
  alert:SetShown(LEM:IsInEditMode() or not db.oorOff and NotAttacking())
end

-- Runs the checks only while the alert is on and there is a target.
local function Watch()
  watcher:SetShown(not db.oorOff and UnitExists("target"))
  Update()
end

-- Applies every setting; used when built, after a setting changes on the
-- options page or in Edit Mode, and after /wu reset.
function ns.RefreshNotAttacking()
  ns.StyleNotAttacking(alert)
  alert:SetAlpha(db.oorOff and 0.4 or 1) -- only seen in Edit Mode while off
  PlacePosition()
  Watch()
end

function ns.BuildNotAttacking()
  alert = ns.NewNotAttacking(UIParent)
  watcher = CreateFrame("Frame", nil, UIParent)
  local since = 0
  watcher:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < TICK then return end
    since = 0
    Update()
  end)

  PlacePosition = ns.AddEditModeFrame(alert, "oorTextLayouts", DEFAULT_POS, "WU Not Attacking", {
    ns.EditModeOption(LEM.SettingType.Checkbox, "Disable Not Attacking Alert", "oorOff", ns.RefreshNotAttacking),
  }, Update)
  ns.On("PLAYER_TARGET_CHANGED", function()
    readySince = nil
    Watch()
  end)
  ns.RefreshNotAttacking()
end
