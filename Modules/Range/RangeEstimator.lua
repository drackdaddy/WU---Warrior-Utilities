local _, ns = ...

--------------------------------------------------------------------------------
-- Range estimator (warriors only; part of the range display, see Range.lua)
-- Adapted from Good Range by Andrii Zolotarenko (MIT, see
-- Licenses/GoodRange.txt). Pure math with no game calls: turns the range
-- brackets the range checks give (out past lo, in by hi) into a distance in
-- yards that moves smoothly between them.
-- Every time the bracket changes, the target has just crossed a known
-- distance. From the last crossings it takes the closing rate and carries the
-- estimate on at that rate, scaled by how fast the player and target move
-- now. Where the game gives the player's position and the target stands still,
-- it instead places the target's spot from the last few crossings and
-- measures to it.
-- Every crossing is an exact distance, so the estimate's error is measured
-- there and kept in stats (for /wu range stats).
-- Events: none
-- SavedVariables: none
--------------------------------------------------------------------------------
local Estimator = {}
Estimator.__index = Estimator
ns.Estimator = Estimator

Estimator.WINDOW = 15 -- s; an older crossing is too stale to give a rate
Estimator.DECAY = 2 -- 1/s; how fast the rate fades while pressed against a bound
Estimator.MAX_SCALE = 3 -- the rate is never scaled by more than this
Estimator.PIN = 0.15 -- yd; an estimate this close to a bracket edge counts as pressed on it
Estimator.REACH = 1.5 -- yd; range checks measure edge to edge, positions centre to centre
Estimator.SMOOTH = 0.15 -- s; smoothing of the player's velocity
Estimator.SOFT = 2 -- yd; a guessed rate slows down this close to the bracket edge ahead
Estimator.CREEP = 0.25 -- the slowest it gets there, as a part of the rate
Estimator.RUN = 7 -- yd/s; run speed, the guess when the game hides every speed
Estimator.FIXES = 6 -- crossings kept to place a standing target (see solve)
Estimator.DAMP = 0.1 -- how firmly solve keeps the target point where it was

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if hi and v > hi then return hi end
  return v
end

function Estimator.new()
  local e = setmetatable({}, Estimator)
  e:clearStats()
  return e
end

-- Forgets everything but the stats (a new target).
function Estimator:reset()
  local stats = self.stats
  wipe(self)
  self.stats = stats
end

-- Clears the stats: n crossings timed, err / worst the estimate's total and
-- largest error there, mid / midn the bracket middle's total error and count.
function Estimator:clearStats()
  self.stats = { n = 0, err = 0, worst = 0, mid = 0, midn = 0 }
end

-- The estimate for the bracket [lo, hi]: the middle of it until the first
-- crossing.
function Estimator:value(lo, hi)
  if self.b then return self.b end
  return hi and (lo + hi) / 2 or nil
end

-- One tick. lo: largest range known to be out (0 if none), hi: smallest range
-- known to be in (nil if none). sp: combined speed of player and target in
-- yd/s, or nil where the game hides it (dungeons): then the estimate stands
-- until a crossing shows something moves, and from there keeps the rate of the
-- last crossings, easing into the next edge. px, py: the player's world
-- position, or nil where the game hides it. still: the target is not moving.
-- mine: the player's own part of sp, or nil if unknown.
-- Returns true when a bracket edge was crossed this tick.
function Estimator:update(now, dt, lo, hi, sp, px, py, still, mine)
  local known = sp ~= nil
  -- Inside the smallest step, a target that has stopped is next to you (in
  -- melee): when it moves again it mostly steps around you, not away, so from
  -- then on only your own movement moves the estimate, until it leaves that step.
  if known and mine and sp - mine >= 0.1 then self.targetMovedAt = now end
  if known and mine and lo == 0 and hi then
    if not self.parked and sp - mine < 0.1 then
      self.parked = true
      -- One that ran up to you stops wherever it can hit you from, and its run in
      -- is too short to time: nothing says where in the step it stands, so take
      -- the middle.
      if self.b and not self.tx and self.targetMovedAt and now - self.targetMovedAt < 1 then
        self.b = (lo + hi) / 2
      end
    end
    if self.parked then sp = mine end
  else
    self.parked = nil
  end
  sp = sp or 0
  if known then
    self.evidence = nil
  elseif self.evidence == nil then
    self.evidence = false -- speed just went unknown: nothing has shown movement yet
  end
  self:track(dt, px, py)
  if self.tx and (not px or not still) then self.tx, self.ty, self.fixes = nil, nil, nil end

  if self.tx then
    -- Position mode: the target stands at (tx, ty); the range is the distance to it.
    self.b = math.max(0, math.sqrt((px - self.tx) ^ 2 + (py - self.ty) ^ 2) - Estimator.REACH)
  elseif self.b then
    local moving = known and sp > 0.05 or not known and self.evidence
    if known and moving and not self.moving then
      -- Starting from rest: if the estimate sits on an edge of the bracket, the
      -- only way it can change is back into the bracket, so start moving that way.
      if self.b <= lo + Estimator.PIN then
        self.bRate, self.refSpeed, self.guessed = sp, sp, true
      elseif hi and self.b >= hi - Estimator.PIN then
        self.bRate, self.refSpeed, self.guessed = -sp, sp, true
      end
    end
    local rate = 0
    if moving then
      rate = self.bRate
      if known and self.refSpeed and self.refSpeed > 0.5 then
        rate = rate * math.min(sp / self.refSpeed, Estimator.MAX_SCALE)
      end
      -- A guessed rate (straight at the target at full speed) is often too fast:
      -- rather than run into the next edge and stop dead there until the game
      -- confirms the crossing, ease in over the last SOFT yards.
      local edge = rate > 0 and hi or rate < 0 and lo or nil
      if (self.guessed or not known) and edge then
        local gap = math.abs(edge - self.b)
        if gap < Estimator.SOFT then rate = rate * math.max(Estimator.CREEP, gap / Estimator.SOFT) end
      end
    end
    self.b = self.b + rate * dt
  end
  self.moving = known and sp > 0.05 or not known and self.evidence
  if known then
    self.spSum = (self.spSum or 0) + sp * dt
    self.spT = (self.spT or 0) + dt
  end

  local oldLo, oldHi = self.lo, self.hi
  local at, dir
  if oldLo then
    if hi and oldLo > 0 and hi <= oldLo then
      at, dir = hi, -1
    elseif oldHi and lo >= oldHi then
      at, dir = lo, 1
    end
  end

  if at then
    local s = self.stats
    if oldHi then
      s.mid, s.midn = s.mid + math.abs((oldLo + oldHi) / 2 - at), s.midn + 1
    end
    if self.b then
      local e = math.abs(clamp(self.b, oldLo, oldHi) - at)
      s.n, s.err, s.worst = s.n + 1, s.err + e, math.max(s.worst, e)
    end
    -- It happened between the last check and this one: on average half a tick ago.
    local t = now - dt / 2
    local last = self.last
    local fresh = last and t - last.t < Estimator.WINDOW and t > last.t
    -- The measured rate when it agrees with this crossing's direction, otherwise
    -- assume we are moving straight along the line at the current combined speed.
    local measured = fresh and (at - last.at) / (t - last.t)
    if measured and measured * dir > 0 then
      self.bRate = measured
      self.refSpeed = (self.spT or 0) > 0 and self.spSum / self.spT or nil
      self.guessed = false
      self.pace = math.abs(measured)
    else
      -- with no speed to go by, the pace measured last time (or a run)
      local guess = known and math.max(sp, 1) or self.pace or Estimator.RUN
      self.bRate = dir * guess
      self.refSpeed = known and guess or nil
      self.guessed = true
    end
    -- and it has moved on since: by half a tick at the rate it moves now
    self.b = at + ((known and sp > 0.05 or not known and self.evidence) and self.bRate * dt / 2 or 0)
    if not known then self.evidence = true end
    self.spSum, self.spT = 0, 0
    self.last = { t = t, at = at }

    if px and still then
      -- where you stood at the crossing, half a tick back
      local cx, cy = px - (self.vx or 0) * dt / 2, py - (self.vy or 0) * dt / 2
      self.fixes = self.fixes or {}
      table.insert(self.fixes, { cx, cy, at + Estimator.REACH })
      if #self.fixes > Estimator.FIXES then table.remove(self.fixes, 1) end
      if self.tx then
        if #self.fixes > 1 then self:solve() else self:pin(px, py, at) end
      elseif self.vx then
        -- First fix: we cross the boundary moving straight along the line, so the
        -- target is ahead of us when we close in and behind us when we back off.
        local v = math.sqrt(self.vx ^ 2 + self.vy ^ 2)
        if v > 0.5 then
          local r = (at + Estimator.REACH) * -dir / v
          self.tx, self.ty = px + self.vx * r, py + self.vy * r
        end
      end
    end
  end

  if self.b then
    if self.b < lo then
      self.b = lo
      if self.tx then self:pin(px, py, lo) end
      if self.bRate < 0 then self.bRate = self.bRate * math.max(0, 1 - Estimator.DECAY * dt) end
    elseif hi and self.b > hi then
      self.b = hi
      if self.tx then self:pin(px, py, hi) end
      if self.bRate > 0 then self.bRate = self.bRate * math.max(0, 1 - Estimator.DECAY * dt) end
    end
  end

  self.lo, self.hi = lo, hi
  return at ~= nil
end

-- Smoothed player velocity from position deltas.
function Estimator:track(dt, px, py)
  if not px then
    self.px, self.vx, self.vy = nil, nil, nil
    return
  end
  if self.px and dt > 0 then
    local ivx, ivy = (px - self.px) / dt, (py - self.py) / dt
    local k = math.min(1, dt / Estimator.SMOOTH)
    self.vx = (self.vx or ivx) + (ivx - (self.vx or ivx)) * k
    self.vy = (self.vy or ivy) + (ivy - (self.vy or ivy)) * k
  end
  self.px, self.py = px, py
end

-- Places the target point to fit the kept crossings best: each says the target
-- is on a circle (its range plus REACH) around where you stood. A few damped
-- Gauss-Newton steps from the current point, so a straight run, which says
-- nothing about left or right, keeps the point's side. Returns the point and
-- its squared error.
local function fit(fixes, tx, ty)
  local err
  for step = 1, 6 do
    local a, b, c, gx, gy = Estimator.DAMP, 0, Estimator.DAMP, 0, 0
    err = 0
    for _, f in ipairs(fixes) do
      local dx, dy = tx - f[1], ty - f[2]
      local len = math.sqrt(dx * dx + dy * dy)
      if len > 1e-6 then
        local ux, uy, r = dx / len, dy / len, len - f[3]
        a, b, c = a + ux * ux, b + ux * uy, c + uy * uy
        gx, gy = gx + ux * r, gy + uy * r
        err = err + r * r
      end
    end
    local det = a * c - b * b
    if step == 6 or det < 1e-9 then break end
    tx, ty = tx - (c * gx - b * gy) / det, ty - (a * gy - b * gx) / det
  end
  return tx, ty, err
end

-- Refits the target point. A point on the line you ran along can't move off
-- it, so the fit also starts from its mirror image across that line and a
-- nudge to each side, and keeps the best.
function Estimator:solve()
  local tx, ty = self.tx, self.ty
  local bx, by, best = fit(self.fixes, tx, ty)
  local v = self.vx and math.sqrt(self.vx ^ 2 + self.vy ^ 2) or 0
  if v > 0.5 and self.px then
    local ux, uy = self.vx / v, self.vy / v
    local side = (tx - self.px) * -uy + (ty - self.py) * ux
    for _, off in ipairs({ -2 * side, 2, -2 }) do
      local x, y, err = fit(self.fixes, tx - uy * off, ty + ux * off)
      if err < best - 1e-6 then bx, by, best = x, y, err end
    end
  end
  self.tx, self.ty = bx, by
end

-- Moves the target point along its bearing so that its range is exactly d.
function Estimator:pin(px, py, d)
  local dx, dy = self.tx - px, self.ty - py
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1e-6 then return end
  local r = (d + Estimator.REACH) / len
  self.tx, self.ty = px + dx * r, py + dy * r
end
