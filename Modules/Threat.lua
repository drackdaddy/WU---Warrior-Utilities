local _, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Threat (warriors only, off until turned on)
-- Who has each enemy, and who is about to take it. Ideas from Threat Plates
-- (the colors), Threat Box (the number on the nameplate) and ThreatClassic2
-- (the list); the code is WU's own.
--   nameplates  each enemy nameplate's health bar, and an outline around it,
--               in your threat color, and a number left of the bar: your
--               threat until you take the enemy or, while you hold it, the
--               next highest unit's. Your target's nameplate also names who
--               holds it, or who is next while you do. The game keeps
--               recoloring its bar, so WU lays a texture of its own over the
--               fill (see NewBarTint); the target's own Bar color, when on,
--               goes over it (see TargetHighlight.lua).
--   colors      by role (threatRole; Automatic is Tank with the tank role,
--               Damage otherwise). Tank: Safe while you hold it
--               securely, Warning while someone is above you or you are
--               about to take it back, Danger once you have lost it, Other
--               tank while a group member with the tank role or the main tank
--               assignment holds it. Damage: Safe below 100%, Warning at or
--               above it, Danger once it is on you.
--   list        a window with everyone on your target's threat list, the
--               holder first, then highest first, as bars to 100% (where a
--               unit takes the enemy). Each climber's pace is averaged; under
--               10 seconds, the time until they take it at that pace shows. A
--               row at threatWarnPct or more, or within threatWarnSec of
--               taking it, flashes in the Danger color.
-- Threat is read five times a second in combat, for the player and each group
-- member and pet, on each enemy with a nameplate (the target by its own token,
-- which the game answers more fully): who holds it and the colors with
-- UnitThreatSituation, the percentages with UnitDetailedThreatSituation. The
-- game can hide the percentages (on enemies other than your target, for one)
-- and still answer the first, so the colors don't depend on them.
-- Percentages are the game's scaled ones: 100% is where a unit takes the
-- enemy, in melee or at range. A value the game hides (secret) is skipped,
-- never read: that number, color or row doesn't show. Nothing on Blizzard's
-- nameplates is changed; WU's frames and textures are only added and anchored
-- to them.
-- It only draws.
-- The list is moved and set up in Edit Mode as "WU Threat List" (always shown
-- there, with sample rows); the rest is on the Combat > Threat sub-tab
-- (its General and Nameplates tabs).
-- Events: NAME_PLATE_UNIT_ADDED, NAME_PLATE_UNIT_REMOVED, PLAYER_TARGET_CHANGED,
--   GROUP_ROSTER_UPDATE, PLAYER_ROLES_ASSIGNED, PLAYER_ENTERING_WORLD,
--   PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED
-- SavedVariables: threatOff, threatRole, threatPlateOff, threatNumberOff,
--   threatNameOff, threatColorSafe, threatColorWarn, threatColorDanger,
--   threatColorOther, threatListOff, threatSolo, threatWidth, threatRows,
--   threatLayouts, threatWarnPct, threatWarnSec
--------------------------------------------------------------------------------
local TICK = 0.2 -- seconds between reads
local PACE = 2 -- seconds a climb's pace is averaged over
local SHOW_ETA = 10 -- a time until a unit takes the enemy shows under this many seconds
local MAX_ROWS = 10
local EDGE = 2 -- outline thickness in pixels
local ROW_H, HEAD_H = 16, 18
local WHITE = "Interface\\Buttons\\WHITE8X8"
local FONT = "Fonts\\FRIZQT__.TTF"
local DEFAULT_POS = { point = "CENTER", x = 320, y = -140 }
-- Nameplate color setting by the player's threat status (0 to 3), per role.
local TANK = { [0] = "threatColorDanger", "threatColorWarn", "threatColorWarn", "threatColorSafe" }
local DAMAGE = { [0] = "threatColorSafe", "threatColorWarn", "threatColorWarn", "threatColorDanger" }
-- Edit Mode sample rows: name, class, percent, seconds until it takes the enemy.
local SAMPLE = { { "Tank", "WARRIOR", 100 }, { "Rogue", "ROGUE", 92, 3 }, { "Mage", "MAGE", 74, 8 }, { "Hunter", "HUNTER", 41 } }

local others, tanks = {}, {} -- group unit tokens but the player's, pets included; [token] = true for tanks
local overlays, active = {}, {} -- [nameplate] = overlay; [nameplate unit] = overlay
local pace = {} -- [unit] = { pct, time, rate } on the current target
local rows = { n = 0 } -- the target's threat list this tick (see Scan)
local list, PlacePosition, ticker, tankRole
local fighting = false

--------------------------------------------------------------------------------
-- Reading threat
--------------------------------------------------------------------------------

-- Lists the group's units other than the player, with every pet, and which of
-- them are tanks (tank role or main tank assignment).
local function ReadRoster()
  wipe(others)
  wipe(tanks)
  local raid = IsInRaid()
  local prefix, n = raid and "raid" or "party", raid and GetNumGroupMembers() or GetNumSubgroupMembers()
  if not raid then others[1] = "pet" end -- in a raid the player's pet is one of the raidpet units
  for i = 1, n do
    local unit = prefix .. i
    local me = UnitIsUnit(unit, "player")
    if issecretvalue(me) or not me then
      others[#others + 1] = unit
      local role, main = UnitGroupRolesAssigned(unit), GetPartyAssignment("MAINTANK", unit)
      tanks[unit] = (not issecretvalue(main) and main) or (not issecretvalue(role) and role == "TANK") or nil
    end
    others[#others + 1] = prefix .. "pet" .. i
  end
end

-- True when the player counts as a tank: the Role setting or, with Automatic,
-- with the tank role.
local function IsTankRole()
  if db.threatRole ~= "auto" then return db.threatRole == "tank" end
  local role = UnitGroupRolesAssigned("player")
  return not issecretvalue(role) and role == "TANK"
end

-- unit's threat on enemy: its status (0 to 3), whether it holds the enemy (2
-- and 3) and its percent (100 while it holds it, nil when the game hides it).
-- Nothing when it isn't on the enemy's list or the game hides the status.
local function Read(unit, enemy)
  local status = UnitThreatSituation(unit, enemy)
  if issecretvalue(status) or status == nil then return end
  if status >= 2 then return status, true, 100 end
  local _, _, pct = UnitDetailedThreatSituation(unit, enemy)
  if issecretvalue(pct) then pct = nil end
  return status, false, pct
end

-- Puts unit on out (when given) as its next entry: { unit, pct, tanking }.
local function Add(out, unit, pct, tanking)
  if not out then return end
  out.n = out.n + 1
  local e = out[out.n] or {}
  out[out.n] = e
  e.unit, e.pct, e.tanking = unit, pct, tanking
end

-- Reads enemy's threat list. Returns the player's status, whether the player
-- holds it and the player's percent (see Read), the other unit holding it (nil
-- when the player or nobody does), and the highest other unit not holding it
-- with its percent. With out, each unit with a percent is also put on out,
-- out.n of them.
local function Scan(enemy, out)
  if out then out.n = 0 end
  local myStatus, myTanking, myPct = Read("player", enemy)
  if myPct then Add(out, "player", myPct, myTanking) end
  local holder, nextUnit, nextPct = nil, nil, -1
  for _, unit in ipairs(others) do
    if UnitExists(unit) then
      local _, tanking, pct = Read(unit, enemy)
      if pct then Add(out, unit, pct, tanking) end
      if tanking then
        holder = unit
      elseif pct and pct > nextPct then
        nextUnit, nextPct = unit, pct
      end
    end
  end
  return myStatus, myTanking, myPct, holder, nextUnit, nextPct
end

-- unit's class color (r, g, b), grey when unknown.
local function ClassColor(unit)
  local _, class = UnitClass(unit)
  local c = class and not issecretvalue(class) and RAID_CLASS_COLORS[class]
  if c then return c.r, c.g, c.b end
  return 0.6, 0.6, 0.6
end

--------------------------------------------------------------------------------
-- Nameplates
--------------------------------------------------------------------------------

-- The nameplate's health bar, or the nameplate when it has none. Also used
-- by the target highlight (see TargetHighlight.lua).
local function HealthBar(plate)
  local uf = plate.UnitFrame
  local bar = uf and (uf.healthBar or uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar)
  return bar or plate
end
ns.PlateHealthBar = HealthBar

-- New hidden texture over bar's fill and under its health text, anchored to
-- the fill so it follows the health. Of two on one bar, the higher level (up
-- to 7) shows. Also used by the target highlight, as is DrawBarTint.
function ns.NewBarTint(bar, level)
  local t = bar:CreateTexture(nil, "ARTWORK", nil, level)
  t:SetAllPoints(bar:GetStatusBarTexture())
  t:SetDesaturated(true)
  t:Hide()
  return t
end

-- Shows tint t on bar in color c, with the fill's current texture.
function ns.DrawBarTint(t, bar, c)
  local fill = bar:GetStatusBarTexture()
  local atlas = fill:GetAtlas()
  if atlas then t:SetAtlas(atlas) else t:SetTexture(fill:GetTexture()) end
  t:SetVertexColor(c.r, c.g, c.b)
  t:Show()
end

-- New overlay on a nameplate: a tint over the health bar's fill (none on a
-- nameplate without a health bar), an outline around the bar (four edges), the
-- number left of it and the name under the number.
local function NewOverlay(plate)
  local o = CreateFrame("Frame", nil, plate)
  o.edges = {}
  for i = 1, 4 do
    o.edges[i] = o:CreateTexture(nil, "OVERLAY")
    o.edges[i]:SetTexture(WHITE)
  end
  o.num = o:CreateFontString(nil, "OVERLAY")
  o.num:SetFont(FONT, 11, "OUTLINE")
  o.name = o:CreateFontString(nil, "OVERLAY")
  o.name:SetFont((GameFontHighlightSmall:GetFont()), 9, "OUTLINE") -- the game's font, which has the letters for its language
  local ok, bar = pcall(HealthBar, plate)
  bar = ok and bar or plate
  if bar ~= plate then
    o.bar = bar
    o.tint = ns.NewBarTint(bar, 6) -- under the target's Bar color
  end
  local top, bottom, left, right = unpack(o.edges)
  top:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", -EDGE, 0)
  top:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", EDGE, 0)
  top:SetHeight(EDGE)
  bottom:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", -EDGE, 0)
  bottom:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", EDGE, 0)
  bottom:SetHeight(EDGE)
  left:SetPoint("TOPRIGHT", bar, "TOPLEFT")
  left:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT")
  left:SetWidth(EDGE)
  right:SetPoint("TOPLEFT", bar, "TOPRIGHT")
  right:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT")
  right:SetWidth(EDGE)
  o.num:SetPoint("RIGHT", bar, "LEFT", -EDGE - 3, 0)
  o.name:SetPoint("TOPRIGHT", o.num, "BOTTOMRIGHT", 0, -1)
  o:SetFrameLevel(bar:GetFrameLevel() + 2) -- above the nameplate's art
  o:Hide()
  overlays[plate] = o
  return o
end

-- Hides an overlay. Its tint is on the health bar, so it hides on its own.
local function HideOverlay(o)
  o:Hide()
  if o.tint then o.tint:Hide() end
end

-- Draws one enemy's overlay from its threat list. isTarget adds the name.
local function DrawPlate(o, enemy, isTarget)
  local status, tanking, pct, holder, nextUnit, nextPct = Scan(enemy)
  if holder and not status then status = 0 end -- your group's fight, and you have no threat on it yet
  local key
  if tankRole and not tanking and holder and tanks[holder] then
    key = "threatColorOther"
  elseif status then
    key = (tankRole and TANK or DAMAGE)[status]
  end
  if not key then
    HideOverlay(o)
    return
  end
  local c = db[key]
  for _, e in ipairs(o.edges) do
    e:SetVertexColor(c.r, c.g, c.b, c.a)
    e:SetShown(not db.threatPlateOff)
  end
  if o.tint then
    if db.threatPlateOff then o.tint:Hide() else pcall(ns.DrawBarTint, o.tint, o.bar, c) end
  end
  -- While the player holds it, the number is the next unit's: how close they are.
  local value
  if tanking then value = nextUnit and nextPct else value = pct end
  o.num:SetShown(not db.threatNumberOff and value ~= nil)
  if value then
    o.num:SetFormattedText("%d%%", value)
    local d = value >= db.threatWarnPct and db.threatColorDanger
    o.num:SetTextColor(d and d.r or 1, d and d.g or 1, d and d.b or 1)
  end
  local who
  if tanking then who = nextUnit else who = holder end
  local named = isTarget and not db.threatNameOff and who ~= nil
  o.name:SetShown(named)
  if named then
    o.name:SetText(UnitName(who))
    o.name:SetTextColor(ClassColor(who))
  end
  o:Show()
end

--------------------------------------------------------------------------------
-- Threat list
--------------------------------------------------------------------------------

-- unit's climb in percent per second, averaged over PACE seconds, given its
-- percent now (time now).
local function Pace(unit, pct, now)
  local p = pace[unit]
  if not p then
    pace[unit] = { pct = pct, time = now, rate = 0 }
    return 0
  end
  local dt = now - p.time
  if dt > 0 then
    p.rate = p.rate + ((pct - p.pct) / dt - p.rate) * math.min(1, dt / PACE)
    p.pct, p.time = pct, now
  end
  return p.rate
end

-- Draws row i: name in a class color (r, g, b), a bar to pct, pct and, when
-- given, the seconds until the unit takes the enemy (eta). warn flashes it in
-- the Danger color.
local function DrawRow(i, name, r, g, b, pct, eta, warn)
  local bar = list.rows[i]
  bar:SetStatusBarColor(r, g, b, 0.85)
  bar:SetValue(math.min(pct, 100))
  bar.name:SetText(name)
  bar.pct:SetFormattedText("%d%%", pct)
  bar.eta:SetText(eta and string.format("%ds", math.ceil(eta)) or "")
  local d = db.threatColorDanger
  local tr, tg, tb = 1, 1, 1
  if warn then tr, tg, tb = d.r, d.g, d.b end
  bar.pct:SetTextColor(tr, tg, tb)
  bar.eta:SetTextColor(d.r, d.g, d.b)
  if warn and not bar.flash:IsPlaying() then
    bar.flash:Play()
  elseif not warn then
    bar.flash:Stop()
  end
  bar:Show()
end

-- Shows the first n rows (at most the Rows setting) and sizes the window.
local function ShowRows(n)
  n = math.min(n, db.threatRows)
  for i = n + 1, MAX_ROWS do
    list.rows[i]:Hide()
    list.rows[i].flash:Stop()
  end
  list:SetSize(db.threatWidth, HEAD_H + n * (ROW_H + 1) + 1)
  list:Show()
end

-- Highest first, with the holder on top.
local function Higher(a, b)
  if a.tanking ~= b.tanking then return a.tanking end
  return a.pct > b.pct
end

-- Draws the target's threat list, or hides the window when there is none to
-- show (no target, nobody on its list, or alone unless Show When Solo).
local function DrawList(now)
  if db.threatListOff or not UnitExists("target") or not (db.threatSolo or IsInGroup()) then
    list:Hide()
    return
  end
  Scan("target", rows)
  local n = rows.n
  if n == 0 then
    list:Hide()
    return
  end
  for i = n + 1, #rows do rows[i] = nil end
  table.sort(rows, Higher)
  for i, e in ipairs(rows) do
    local eta
    if not e.tanking then
      local rate = Pace(e.unit, e.pct, now)
      if rate > 0 and e.pct < 100 then
        eta = (100 - e.pct) / rate
        if eta > SHOW_ETA then eta = nil end
      end
    end
    if i <= db.threatRows then
      local warn = not e.tanking and (e.pct >= db.threatWarnPct or eta ~= nil and eta <= db.threatWarnSec)
      local r, g, b = ClassColor(e.unit)
      DrawRow(i, UnitName(e.unit), r, g, b, e.pct, eta, warn)
    end
  end
  list.title:SetText(UnitName("target"))
  ShowRows(n)
end

-- Edit Mode: sample rows, faded while the list is off.
local function DrawSample()
  for i, s in ipairs(SAMPLE) do
    local c = RAID_CLASS_COLORS[s[2]]
    DrawRow(i, ns.L[s[1]], c.r, c.g, c.b, s[3], s[4], s[3] < 100 and (s[3] >= db.threatWarnPct or s[4] and s[4] <= db.threatWarnSec))
  end
  list.title:SetText(ns.L["Threat list"])
  ShowRows(#SAMPLE)
  list:SetAlpha((db.threatOff or db.threatListOff) and 0.5 or 1)
end

--------------------------------------------------------------------------------
-- Updates
--------------------------------------------------------------------------------

-- Reads threat on every enemy nameplate and the target, and draws them.
local function Tick()
  tankRole = IsTankRole()
  local plates = not (db.threatPlateOff and db.threatNumberOff and db.threatNameOff)
  local targetPlate = C_NamePlate.GetNamePlateForUnit("target")
  for unit, o in pairs(active) do
    local enemy = UnitCanAttack("player", unit)
    if plates and not issecretvalue(enemy) and enemy then
      local isTarget = o:GetParent() == targetPlate
      DrawPlate(o, isTarget and "target" or unit, isTarget)
    else
      HideOverlay(o)
    end
  end
  if not LEM:IsInEditMode() then DrawList(GetTime()) end
end

-- Applies the settings: reads five times a second while turned on and in
-- combat, and hides everything otherwise (the list shows its sample in Edit
-- Mode). Used when built, on entering and leaving combat and Edit Mode, after
-- a change on the options page or in Edit Mode, and after /wu reset.
function ns.RefreshThreat()
  if not PlacePosition then return end -- not built (druids)
  PlacePosition()
  local on = not db.threatOff and fighting
  if on and not ticker then
    ticker = C_Timer.NewTicker(TICK, Tick)
  elseif not on and ticker then
    ticker:Cancel()
    ticker = nil
  end
  list:SetAlpha(1)
  if on then
    Tick()
  else
    for _, o in pairs(overlays) do HideOverlay(o) end
    list:Hide()
    wipe(pace)
  end
  if LEM:IsInEditMode() then DrawSample() end
end

--------------------------------------------------------------------------------
-- Building
--------------------------------------------------------------------------------

-- One row of the list, i-th from the top: a bar with the name on the left,
-- the percent on the right and the time until it takes the enemy before it.
local function NewRow(i)
  local bar = CreateFrame("StatusBar", nil, list)
  bar:SetStatusBarTexture(WHITE)
  bar:SetMinMaxValues(0, 100)
  bar:SetHeight(ROW_H)
  bar:SetPoint("TOPLEFT", 1, -HEAD_H - (i - 1) * (ROW_H + 1))
  bar:SetPoint("RIGHT", -1, 0)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.1, 0.1, 0.1, 0.6)
  bar.pct = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.pct:SetPoint("RIGHT", -4, 0)
  bar.eta = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.eta:SetPoint("RIGHT", -40, 0)
  bar.name = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.name:SetPoint("LEFT", 4, 0)
  bar.name:SetPoint("RIGHT", bar.eta, "LEFT", -4, 0)
  bar.name:SetJustifyH("LEFT")
  bar.name:SetWordWrap(false)
  bar.flash = bar:CreateAnimationGroup()
  bar.flash:SetLooping("BOUNCE")
  local fade = bar.flash:CreateAnimation("Alpha")
  fade:SetFromAlpha(1)
  fade:SetToAlpha(0.35)
  fade:SetDuration(0.4)
  bar:Hide()
  return bar
end

local function RegisterEditMode()
  local T, Option, Apply = LEM.SettingType, ns.EditModeOption, ns.RefreshThreat
  local function Off() return db.threatOff or db.threatListOff end
  PlacePosition = ns.AddEditModeFrame(list, "threatLayouts", DEFAULT_POS, "WU Threat List", {
    Option(T.Checkbox, "Disable Threat List", "threatListOff", Apply, function() return db.threatOff end),
    Option(T.Checkbox, "Show When Solo", "threatSolo", Apply, Off),
    Option(T.Slider, "Width", "threatWidth", Apply, Off, { minValue = 140, maxValue = 400, valueStep = 1 }),
    Option(T.Slider, "Rows", "threatRows", Apply, Off, { minValue = 2, maxValue = MAX_ROWS, valueStep = 1 }),
  }, Apply)
end

function ns.BuildThreat()
  list = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  list:SetClampedToScreen(true)
  list:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
  list:SetBackdropColor(0, 0, 0, 0.55)
  list:SetBackdropBorderColor(0, 0, 0, 1)
  list.title = list:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  list.title:SetPoint("TOPLEFT", 5, -4)
  list.title:SetPoint("TOPRIGHT", -5, -4)
  list.title:SetJustifyH("LEFT")
  list.title:SetWordWrap(false)
  list.rows = {}
  for i = 1, MAX_ROWS do list.rows[i] = NewRow(i) end
  list:Hide()

  ns.On("NAME_PLATE_UNIT_ADDED", function(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if plate then active[unit] = overlays[plate] or NewOverlay(plate) end
  end)
  ns.On("NAME_PLATE_UNIT_REMOVED", function(unit)
    if active[unit] then HideOverlay(active[unit]) end
    active[unit] = nil
  end)
  ns.On("PLAYER_TARGET_CHANGED", function()
    wipe(pace)
    if ticker then Tick() end
  end)
  local function Roster()
    ReadRoster()
    wipe(pace)
  end
  ns.On("GROUP_ROSTER_UPDATE", Roster)
  ns.On("PLAYER_ROLES_ASSIGNED", Roster)
  ns.On("PLAYER_ENTERING_WORLD", Roster)
  ns.On("PLAYER_REGEN_DISABLED", function()
    fighting = true
    ns.RefreshThreat()
  end)
  ns.On("PLAYER_REGEN_ENABLED", function()
    fighting = false
    ns.RefreshThreat()
  end)

  fighting = UnitAffectingCombat("player")
  ReadRoster()
  RegisterEditMode()
  ns.RefreshThreat()
end
