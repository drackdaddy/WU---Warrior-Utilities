local addonName, ns = ...
local db, LEM = ns.db, ns.LibEditMode

--------------------------------------------------------------------------------
-- Execute alert (warriors only, off until turned on)
-- Effects on the screen while your target is in Execute range (20% health or
-- less), and a "Finish Him!" clip when it gets there. Three effects, each with
-- its own switch: crossed axes over spinning rays, blade slashes on both sides
-- of them, and blood around the edges of the screen. They beat like a heart,
-- and the axes swing in with a shockwave when Execute is ready. The idea comes
-- from the Execute Range addon by Akira GTX; the code, art and clip are WU's own.
--   showing  the target's health is secret in combat, so Lua never reads it.
--            The game turns it into an opacity through a curve (1 up to 20%,
--            0 above) and that goes straight to SetAlpha, so the effects show
--            at 20% in any stance and at any rage.
--   sound    a sound can't be hidden by an opacity, so the clip and the swing
--            need a real answer: the health when the game doesn't hide it,
--            otherwise whether Execute can be used (which also takes the right
--            stance and enough rage). Once per enemy each fight.
-- The sound is the player's own file (OWN_CLIP below, which WU doesn't come
-- with) if they added one, otherwise WU's clip.
-- Set up on the Execute tab under CDM on the options page, where Test plays it
-- all. The axes and slashes move in Edit Mode as "WU Execute". It only draws
-- and plays a sound; nothing is cast.
-- Events: PLAYER_TARGET_CHANGED, SPELLS_CHANGED, PLAYER_REGEN_ENABLED
-- SavedVariables: execOff, execAxesOff, execSlashOff, execEdgeOff, execColor,
--   execStrength, execSize, execSoundOff, execLayouts (and alertChannel)
--------------------------------------------------------------------------------
local EXECUTE = 5308 -- rank 1
local THRESHOLD = 0.2 -- share of the target's health
local TICK = 0.1 -- s between checks
local BEAT = 1.1 -- s per heartbeat
local BURST = 0.45 -- s the axes take to swing in
local TEST = 4 -- s the Test button shows the effects
local SIZE = 170 -- the axes' width and height at 100%
local ANGLE = math.rad(38) -- how far each axe leans
local SLASH_X = 0.78 * SIZE -- from the middle to each slash
local ART = "Interface\\AddOns\\" .. addonName .. "\\Assets\\Execute\\"
local VOICES = "Interface\\AddOns\\" .. addonName .. "\\Assets\\Voices\\"
local CLIP, OWN_CLIP = VOICES .. "finish_him.ogg", VOICES .. "my_finish_him.mp3"
local DEFAULT_POS = { point = "CENTER", x = 0, y = 215 }

local holder, art, edges, watcher, curve, PlacePosition
local axes, slashes = {}, {} -- textures: { left, right }; a slash also has its hot core
local rays, ring
local execute -- spell ID of the player's rank, nil if not learned
local burst = 0 -- when the axes last swung in
local testEnds -- when the running test ends, nil without one
local called -- true once the clip played for the current target
local calledFor = {} -- [GUID] = true: enemies it played for this fight

-- Plays the player's own clip, or WU's without one (PlaySoundFile returns
-- nothing for a missing file). Also used by the options page's Test button.
local function PlayClip()
  if not PlaySoundFile(OWN_CLIP, db.alertChannel) then PlaySoundFile(CLIP, db.alertChannel) end
end

--------------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------------
-- How strong the heartbeat is (0 to 1) at time t: two thumps, then a rest.
local function Beat(t)
  local p = t / BEAT % 1
  return math.exp(-((p - 0.12) / 0.07) ^ 2) + 0.7 * math.exp(-((p - 0.36) / 0.09) ^ 2)
end

-- One frame of the effects at time t. b runs from 1 to 0 while the axes swing in.
local function Draw(t)
  local beat = Beat(t)
  local b = math.max(0, 1 - (t - burst) / BURST) ^ 2
  art:SetScale(db.execSize / 100 * (1 + 0.05 * beat + 0.5 * b))
  axes[1]:SetRotation(ANGLE + 1.6 * b)
  axes[2]:SetRotation(-ANGLE - 1.6 * b)
  rays:SetRotation(t * 0.35)
  rays:SetAlpha(math.min(1, 0.45 + 0.4 * beat + 0.4 * b))
  ring:SetSize(SIZE * (2.4 - 1.4 * b), SIZE * (2.4 - 1.4 * b))
  ring:SetAlpha(b)
  for i, slash in ipairs(slashes) do
    slash:SetPoint("CENTER", (i == 1 and -1 or 1) * SLASH_X * (1 - 0.6 * b), 0)
    slash:SetAlpha(0.65 + 0.35 * beat)
    slash.core:SetAlpha(math.min(1, 0.35 + 0.65 * beat + b))
  end
  edges.tex:SetAlpha(math.min(1, 0.6 + 0.3 * beat + 0.4 * b))
end

--------------------------------------------------------------------------------
-- Watching the target
--------------------------------------------------------------------------------
-- True while the alert has an enemy to watch.
local function Watching()
  return not db.execOff and execute ~= nil and UnitExists("target") and not UnitIsDeadOrGhost("target")
    and UnitCanAttack("player", "target")
end

-- Swings the axes in and plays the clip, the first time for this enemy.
local function Call()
  if called then return end
  called = true
  local guid = UnitGUID("target")
  if not issecretvalue(guid) then
    if calledFor[guid] then return end
    calledFor[guid] = true
  end
  burst = GetTime()
  if not db.execSoundOff then PlayClip() end
end

-- Sets the effects' opacity from the target's health and calls it when
-- Execute is ready. The opacity may be secret, so it is only handed on,
-- unless issecretvalue says it can be read.
local function Check()
  local alpha = UnitHealthPercent("target", true, curve)
  holder:SetAlpha(alpha)
  edges:SetAlpha(alpha)
  local ready
  if issecretvalue(alpha) then
    ready = C_Spell.IsSpellUsable(execute)
    if issecretvalue(ready) then return end
  else
    ready = alpha > 0.5
  end
  if ready then Call() end
end

-- Shows the effects while there is something to watch, during a test and (the
-- movable ones) in Edit Mode, and sets their opacity.
local function Update()
  if testEnds and GetTime() >= testEnds then
    testEnds = nil
    if not InCombatLockdown() then ns.ShowOptions() end
  end
  local edit, watching = LEM:IsInEditMode(), Watching()
  watcher:SetShown(edit or testEnds ~= nil or watching)
  holder:SetShown(edit or testEnds ~= nil or watching)
  edges:SetShown(not db.execEdgeOff and not edit and (testEnds ~= nil or watching))
  if edit or testEnds then
    holder:SetAlpha(edit and db.execOff and 0.4 or 1)
    edges:SetAlpha(1)
  elseif watching then
    Check()
  end
end

-- Shows every switched-on effect for a few seconds, with the sound, in place
-- of the options window (which would cover it). Used by its Test button.
function ns.TestExecute()
  burst = GetTime()
  testEnds = burst + TEST
  ns.ShowOptions(false)
  if not db.execSoundOff then PlayClip() end
  Update()
end

-- Finds the rank of Execute the player has.
local function ReadSpells()
  local name = C_Spell.GetSpellName(EXECUTE)
  execute = nil
  ns.EachSpell(function(id, spell) if spell == name then execute = id end end)
  Update()
end

--------------------------------------------------------------------------------
-- Settings and building
--------------------------------------------------------------------------------
-- Applies every setting; used when built, after a change on the options page
-- or in Edit Mode and after /wu reset.
function ns.RefreshExecute()
  local c, size = db.execColor, db.execSize / 100
  for _, tex in ipairs({ rays, ring, slashes[1], slashes[2], edges.tex }) do tex:SetVertexColor(c.r, c.g, c.b) end
  for _, tex in ipairs({ axes[1], axes[2], rays, ring }) do tex:SetShown(not db.execAxesOff) end
  for _, slash in ipairs(slashes) do
    slash:SetShown(not db.execSlashOff)
    slash.core:SetShown(not db.execSlashOff)
  end
  art:SetAlpha(db.execStrength / 100)
  edges.art:SetAlpha(db.execStrength / 100)
  holder:SetSize(SIZE * 2.2 * size, SIZE * 1.2 * size)
  PlacePosition()
  Update()
end

-- Texture file on parent, w x h pixels around its middle.
local function Picture(parent, file, layer, level, w, h)
  local tex = parent:CreateTexture(nil, layer, nil, level)
  tex:SetTexture(ART .. file)
  tex:SetSize(w, h)
  tex:SetPoint("CENTER")
  return tex
end

function ns.BuildExecute()
  curve = C_CurveUtil.CreateCurve()
  curve:AddPoint(0, 1)
  curve:AddPoint(THRESHOLD, 1)
  curve:AddPoint(THRESHOLD + 0.0001, 0)
  curve:AddPoint(1, 0)

  -- Each effect's frame takes the opacity from the target's health; art,
  -- inside it, takes the Strength setting.
  holder = CreateFrame("Frame", nil, UIParent)
  holder:SetClampedToScreen(true)
  art = CreateFrame("Frame", nil, holder)
  art:SetSize(SIZE, SIZE)
  art:SetPoint("CENTER")
  rays = Picture(art, "rays.tga", "BACKGROUND", 1, SIZE * 1.7, SIZE * 1.7)
  ring = Picture(art, "ring.tga", "BACKGROUND", 2, SIZE, SIZE)
  rays:SetBlendMode("ADD")
  ring:SetBlendMode("ADD")
  local h = SIZE * 1.15
  for i = 1, 2 do
    local slash = Picture(art, "slash.tga", "ARTWORK", 1, h / 2, h)
    slash.core = Picture(art, "slash-core.tga", "ARTWORK", 2, h / 2, h)
    slash.core:SetVertexColor(1, 0.9, 0.75)
    slash.core:ClearAllPoints()
    slash.core:SetPoint("CENTER", slash)
    if i == 2 then -- mirrored
      slash:SetTexCoord(1, 0, 0, 1)
      slash.core:SetTexCoord(1, 0, 0, 1)
    end
    slashes[i] = slash
    axes[i] = Picture(art, "axe.tga", "OVERLAY", i, SIZE, SIZE)
  end

  edges = CreateFrame("Frame", nil, UIParent)
  edges:SetAllPoints()
  edges:SetFrameStrata("BACKGROUND") -- behind the rest of the UI
  edges.art = CreateFrame("Frame", nil, edges)
  edges.art:SetAllPoints()
  edges.tex = edges.art:CreateTexture(nil, "BACKGROUND")
  edges.tex:SetTexture(ART .. "edges.tga")
  edges.tex:SetAllPoints()

  watcher = CreateFrame("Frame", nil, UIParent)
  local since = 0
  watcher:SetScript("OnUpdate", function(_, elapsed)
    Draw(GetTime())
    since = since + elapsed
    if since < TICK then return end
    since = 0
    Update()
  end)

  PlacePosition = ns.AddEditModeFrame(holder, "execLayouts", DEFAULT_POS, "WU Execute", {
    ns.EditModeOption(LEM.SettingType.Checkbox, "Disable Execute Alert", "execOff", ns.RefreshExecute),
  }, Update)
  ns.On("PLAYER_TARGET_CHANGED", function()
    called = nil
    Update()
  end)
  ns.On("SPELLS_CHANGED", ReadSpells)
  ns.On("PLAYER_REGEN_ENABLED", function() wipe(calledFor) end)
  ReadSpells()
  ns.RefreshExecute()
end
