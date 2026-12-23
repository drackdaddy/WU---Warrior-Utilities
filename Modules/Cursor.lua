local addonName, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Cursor ring (warriors only, off until turned on)
-- Adapted from Hello Cursor by Daniel Peters (MIT, see Licenses/HelloCursor.txt),
-- without its Retail parts (player housing, the game's Settings panel entry,
-- the AddOn compartment button, /hc and its old-version setting migrations).
-- A ring follows the mouse cursor so it is easy to find in a busy fight:
--   when       only in combat (default), always, or always with combat
--              showing it even where it is hidden (cursorShow). It can be
--              hidden in the open world (cursorHideWorld), in dungeons and
--              raids or battlegrounds (cursorHideIn) and while the game menu
--              or the game's options are open (cursorHideMenus).
--   mouselook  while the right mouse button turns the camera, the ring stays
--              where the cursor was, and can show even where it is hidden
--              and shrink (cursorMouselook).
--   GCD        the Classic ring is swept by the global cooldown and the
--              Modern ring pulses through it; both pop when it ends
--              (cursorGcdOff turns this off). If the game hides the global
--              cooldown from addons, the ring simply stays still.
--   color      a picked color, the class color or the target's reaction,
--              optionally red on a hostile target or while you have threat
--              (cursorAggro). A value the game keeps secret from addons is
--              never read: it counts as no highlight.
-- The ring also shows while the Combat > Cursor sub-tab is open
-- (ns.cursorPreview), so settings can be seen as they change. The ring only
-- draws; it never clicks, casts or moves the camera.
-- Events: PLAYER_TARGET_CHANGED, PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED,
--   UNIT_THREAT_SITUATION_UPDATE (player), UNIT_TARGET (target)
-- SavedVariables: cursorOff, cursorShow, cursorHideWorld, cursorHideIn,
--   cursorHideMenus, cursorMouselook, cursorGcdOff, cursorStyle, cursorSize,
--   cursorColorMode, cursorColor, cursorAggro
--------------------------------------------------------------------------------
local ART = "Interface\\AddOns\\" .. addonName .. "\\Assets\\Cursor\\"
local CANVAS = 192 -- every ring texture is drawn on a canvas this size
local MIN_ART = 48 -- the smallest size with art of its own; smaller rings are it scaled down
local GCD = 61304 -- the game's global cooldown spell
local GCD_CHECK = 0.02 -- seconds between global cooldown checks
local TWEEN = 0.08 -- seconds the ring takes to shrink
local BOUNCE_UP, BOUNCE_DOWN = 0.04, 0.10 -- seconds of a pop or squash, out and back
local POP = { classic = { 1.30, 1.30 }, neon = { 1.40, 1.19 } } -- scale at the top of the GCD pop
local SQUASH = { 1.06, 0.90 } -- scale when the ring starts to shrink
local HIGHLIGHT = { 0.729, 0.141, 0.169 } -- red for a hostile target or threat
local LAYERS = { { "base", "BACKGROUND" }, { "core", "ARTWORK" }, { "edge", "OVERLAY" } }
local GLOW = { core = 0.74, edge = 0.42 } -- Modern ring glow alphas
local PULSE = { core = { 0.18, 0.92 }, edge = { 0.16, 0.54 } } -- glow alpha range while the GCD pulses
local PULSE_SPEED = 3.2 -- pulses per second

local driver, ring, bounce, up, down
local tex, spin = { {}, {} }, {} -- [1] the normal ring, [2] the small one
local cursorX, cursorY = 0, 0
local mix, from, target, tweenStart = 0, 0, 0, 0 -- mix: 0 = normal ring, 1 = small ring
local gcdBusy, gcdLeft, gcdWait, sweeping, pulsing = false, 0, 0, false, false

-- Returns the texture path for layer kind ("base", "core", "edge", or
-- "swipe" for the GCD sweep) of the normal or small ring at the chosen size.
local function Path(kind, small)
  local n, s = math.max(db.cursorSize, MIN_ART), small and "small_" or ""
  if kind == "swipe" or kind == "base" and db.cursorStyle == "classic" then
    return ART .. "Classic\\ring_" .. s .. n .. "_classic"
  end
  return ART .. "Modern\\ring_" .. (kind == "base" and "" or kind .. "_") .. s .. n
end

-- True for a value the game lets addons read.
local function Known(v) return v ~= nil and not issecretvalue(v) end

-- True while the right mouse button is held to turn the camera.
local function Mouselooking() return IsMouselooking() and IsMouseButtonDown("RightButton") end

local function MouselookShows() return db.cursorMouselook == "show" or db.cursorMouselook == "show_shrink" end

-- True when the ring should be the small one now.
local function Small()
  local m = db.cursorMouselook
  return (m == "shrink" or m == "show_shrink") and not ns.cursorPreview and Mouselooking()
end

-- True unless the ring is hidden where the player is.
local function PlaceAllowed()
  local inside, kind = IsInInstance()
  if not inside then return not db.cursorHideWorld end
  if db.cursorHideIn == "all" then return false end
  if kind == "pvp" or kind == "arena" then return db.cursorHideIn ~= "pvp" end
  return db.cursorHideIn ~= "pve"
end

local function ShouldShow()
  if ns.cursorPreview then return true end
  if db.cursorHideMenus and (GameMenuFrame:IsShown() or SettingsPanel and SettingsPanel:IsShown()) then return false end
  if MouselookShows() and Mouselooking() then return true end
  local fight = UnitAffectingCombat("player")
  if db.cursorShow == "override" and fight then return true end
  if db.cursorShow == "combat" and not fight then return false end
  return PlaceAllowed()
end

-- Threat level (1 to 3) you have on a live, attackable, non-player target,
-- or nil.
local function Threat()
  if not UnitExists("target") then return end
  local player, enemy, dead = UnitIsPlayer("target"), UnitCanAttack("player", "target"), UnitIsDeadOrGhost("target")
  if not (Known(player) and Known(enemy) and Known(dead)) or player or not enemy or dead then return end
  local level = UnitThreatSituation("player", "target")
  if Known(level) and level > 0 then return level end
end

-- True for a live, attackable target that is hostile or has threat on you.
local function Hostile()
  if not UnitExists("target") then return false end
  local enemy, dead = UnitCanAttack("player", "target"), UnitIsDeadOrGhost("target")
  if not (Known(enemy) and Known(dead)) or not enemy or dead then return false end
  local reaction = UnitReaction("player", "target")
  return Known(reaction) and reaction <= 3 or Threat() ~= nil
end

-- The ring's color now (r, g, b).
local function Color()
  if db.cursorAggro == "threat" and Threat() or db.cursorAggro == "hostile" and Hostile() then
    return unpack(HIGHLIGHT)
  end
  if db.cursorColorMode == "class" then
    local _, class = UnitClass("player")
    return C_ClassColor.GetClassColor(class):GetRGB()
  end
  if db.cursorColorMode == "target" and UnitExists("target") then
    local reaction = UnitReaction("target", "player")
    local c = Known(reaction) and FACTION_BAR_COLORS[reaction]
    if c then return c.r, c.g, c.b end
  end
  local c = db.cursorColor
  return c.r, c.g, c.b
end

local function Tint()
  if not ring then return end
  local r, g, b = Color()
  for i = 1, 2 do
    tex[i].base:SetVertexColor(r, g, b)
    spin[i]:SetSwipeColor(r, g, b, 1)
  end
end

-- Plays the pop (scale x, y and back), stopping one already playing.
local function Bounce(scale)
  bounce:Stop()
  up:SetScaleTo(scale[1], scale[2])
  down:SetScaleFrom(scale[1], scale[2])
  bounce:Play()
end

-- Reads the global cooldown: pops the ring when it ends (or restarts in its
-- last moment, a queued cast), sweeps the Classic ring and pulses the Modern
-- one while it runs. Secret values count as no global cooldown.
local function CheckGCD()
  local busy, left, start, duration = false, 0, 0, 0
  if not db.cursorGcdOff then
    local cd = C_Spell.GetSpellCooldown(GCD)
    if cd and Known(cd.startTime) and Known(cd.duration) and cd.startTime > 0 and cd.duration > 0 then
      start, duration = cd.startTime, cd.duration
      left = start + duration - GetTime()
      busy = left > 0
    end
  end
  if gcdBusy and (not busy or left > gcdLeft + 0.02 and gcdLeft > 0 and gcdLeft < 0.08) then
    Bounce(POP[db.cursorStyle])
  end
  gcdBusy, gcdLeft = busy, left
  pulsing = busy and db.cursorStyle == "neon"
  sweeping = busy and db.cursorStyle == "classic" and not bounce:IsPlaying()
  for i = 1, 2 do
    if sweeping then spin[i]:SetCooldown(start, duration) end
    spin[i]:SetShown(sweeping)
  end
end

-- Sets every layer's alpha from the mix between the normal and small ring,
-- the GCD sweep (which replaces the ring) and the Modern ring's pulse.
local function Draw()
  local m = Small() and mix or 0
  local neon = db.cursorStyle == "neon"
  local wave = pulsing and 0.5 + 0.5 * math.sin(GetTime() * PULSE_SPEED * 2 * math.pi)
  for i = 1, 2 do
    local w = i == 1 and 1 - m or m
    spin[i]:SetAlpha(w)
    tex[i].base:SetAlpha(sweeping and 0 or w)
    for kind, alpha in pairs(GLOW) do
      if wave then alpha = PULSE[kind][1] + (PULSE[kind][2] - PULSE[kind][1]) * wave end
      tex[i][kind]:SetAlpha(neon and not sweeping and w * alpha or 0)
    end
  end
end

-- Runs every frame while the ring is on: follows the cursor (it stays put
-- while the camera turns), shows or hides the ring, shrinks it while
-- mouselooking and checks the global cooldown.
local function Update(_, elapsed)
  if not IsMouselooking() then
    local scale, x, y = UIParent:GetEffectiveScale(), GetCursorPosition()
    cursorX, cursorY = x / scale, y / scale
  end
  local show = ShouldShow()
  if show ~= ring:IsShown() then
    ring:SetShown(show)
    if not show then bounce:Stop() return end
    mix, target, gcdWait = 0, 0, 0
    Tint()
    CheckGCD()
  end
  if not show then return end
  ring:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cursorX, cursorY)
  local want = Small() and 1 or 0
  if want ~= target then
    if want == 1 then Bounce(SQUASH) end
    from, target, tweenStart = mix, want, GetTime()
  end
  local t = math.min(1, (GetTime() - tweenStart) / TWEEN)
  mix = from + (target - from) * t * t * (3 - 2 * t)
  gcdWait = gcdWait + elapsed
  if gcdWait >= GCD_CHECK then
    gcdWait = 0
    CheckGCD()
  end
  Draw()
end

-- Applies the settings: textures and scale for the style and size, the color,
-- and the ring on or off. Used by the options and /wu reset.
function ns.RefreshCursor()
  if not ring then return end
  local size = CANVAS * math.min(1, db.cursorSize / MIN_ART)
  ring:SetSize(size, size)
  for i = 1, 2 do
    for _, layer in ipairs(LAYERS) do tex[i][layer[1]]:SetTexture(Path(layer[1], i == 2)) end
    spin[i]:SetSwipeTexture(Path("swipe", i == 2))
  end
  Tint()
  driver:SetShown(not db.cursorOff)
  if db.cursorOff then ring:Hide() end
end

function ns.BuildCursor()
  ring = CreateFrame("Frame", nil, UIParent)
  ring:SetFrameStrata("TOOLTIP")
  ring:Hide()
  for i = 1, 2 do
    for _, layer in ipairs(LAYERS) do
      local t = ring:CreateTexture(nil, layer[2])
      t:SetAllPoints()
      if layer[1] ~= "base" then t:SetBlendMode("ADD") end
      tex[i][layer[1]] = t
    end
    local s = CreateFrame("Cooldown", nil, ring, "CooldownFrameTemplate")
    s:SetAllPoints()
    s:SetFrameLevel(ring:GetFrameLevel() + 5)
    s:SetHideCountdownNumbers(true)
    s:SetDrawBling(false)
    s:SetDrawEdge(false)
    s:Hide()
    spin[i] = s
  end
  bounce = ring:CreateAnimationGroup()
  up = bounce:CreateAnimation("Scale")
  up:SetOrder(1)
  up:SetScaleFrom(1, 1)
  up:SetDuration(BOUNCE_UP)
  up:SetSmoothing("OUT")
  down = bounce:CreateAnimation("Scale")
  down:SetOrder(2)
  down:SetDuration(BOUNCE_DOWN)
  down:SetSmoothing("IN")
  down:SetScaleTo(1, 1)
  -- The sweep gives way to the pop, and comes back at the next check.
  bounce:SetScript("OnPlay", function()
    sweeping = false
    for i = 1, 2 do spin[i]:Hide() end
  end)
  driver = CreateFrame("Frame")
  driver:Hide()
  driver:SetScript("OnUpdate", Update)
  ns.On("PLAYER_TARGET_CHANGED", Tint)
  ns.On("PLAYER_REGEN_DISABLED", Tint)
  ns.On("PLAYER_REGEN_ENABLED", Tint)
  ns.On("UNIT_THREAT_SITUATION_UPDATE", Tint)
  ns.On("UNIT_TARGET", Tint, "target")
  ns.RefreshCursor()
end
