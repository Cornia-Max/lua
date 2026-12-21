-- The next predictor: keeps its distance in a rally. Pure logic, no Roblox. Not used by BladeBallAI.lua.
-- Measure it with: SRC=bladeball/core_next.lua WHO=ai bladeball/run.sh
--@@CORE_BEGIN
local Core = {}
Core.__index = Core
Core.VERSION = "1.2.0"

local sqrt, max, min, abs, exp = math.sqrt, math.max, math.min, math.abs, math.exp
local HUGE = math.huge

local function fin(x) return type(x) == "number" and x == x and x > -HUGE and x < HUGE end
local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end

Core.DEFAULTS = {
  margin = 0.17,        -- seconds the hit should come after the press reaches the server
  hitRadius = 4.5,      -- studs from the middle of you at which the ball touches
  turn = 3.0,           -- how hard a ball turns toward its target (learned per ball)
  horizon = 1.6,        -- seconds of flight looked at
  repress = 0.16,       -- a press that should have had an answer by now is tried again after this
  mash = 0.4,           -- a rally with less than this between two visits is blocked by pressing all the time
  mashEvery = 0.003,    -- every frame, however fast the frames are
  space = true,         -- in a rally: say which way to go to keep enough distance
  spaceFrames = 4,      -- enough = the ball needs this many frames out and back,
  spaceAhead = 2.5,     -- at this many times its speed now (it only gets faster)
  spaceMax = 70,
  early0 = 0.05, startShare = 1,
  earlyMax = 0.2,       -- people return early by at most this much
  predictReturn = true,
  guessAlive = 2,       -- with this many players left, a return too fast to see is taken to be for you
  guessShare = 2,       -- or when this one has sent it to you more often than chance by this factor
}

function Core.new(cfg)
  local self = setmetatable({}, Core)
  self.cfg = {}
  for k, v in pairs(Core.DEFAULTS) do self.cfg[k] = v end
  for k, v in pairs(cfg or {}) do self.cfg[k] = v end
  self.balls = {}
  self.now = 0
  self.lastSent = -100
  self.pingAvg, self.pingDev = nil, 0
  self.sent = {}          -- per player: returns seen, and how many came to us
  self.stats = { presses = 0, blocks = 0, returns = 0, fastest = 0 }
  return self
end

-- Seconds until a ball at p with velocity v touches a target at q moving with
-- w. turn = how hard it homes, accel = studs per second per second.
function Core:flight(px, py, pz, vx, vy, vz, qx, qy, qz, wx, wy, wz, turn, accel, limit)
  local speed = sqrt(vx * vx + vy * vy + vz * vz)
  if speed < 1 then return HUGE end
  local R = self.cfg.hitRadius
  local dx, dy, dz = vx / speed, vy / speed, vz / speed
  local t, best = 0, HUGE
  for _ = 1, 160 do
    local rx, ry, rz = qx - px, qy - py, qz - pz
    local d = sqrt(rx * rx + ry * ry + rz * rz)
    if d <= R then return t end
    if d < 1e-6 then return t end
    rx, ry, rz = rx / d, ry / d, rz / d
    local along = dx * rx + dy * ry + dz * rz
    if along > 0.995 then
      -- heading straight at them: the rest is plain arithmetic
      local close = speed - (wx * rx + wy * ry + wz * rz)
      if close < 1 then return HUGE end
      local rest = d - R
      if abs(accel) > 1 then
        local disc = close * close + 2 * accel * rest
        if disc > 0 then return t + 2 * rest / (close + sqrt(disc)) end
      end
      return t + rest / close
    end
    if t > limit then return HUGE end
    -- a step is a small share of the way left, so a fast ball isn't stepped over
    local dt = clamp(0.06 * d / speed, 0.0004, 0.02)
    local k = 1 - exp(-turn * speed / max(d, R) * dt)
    dx, dy, dz = dx + (rx - dx) * k, dy + (ry - dy) * k, dz + (rz - dz) * k
    local n = sqrt(dx * dx + dy * dy + dz * dz)
    if n < 1e-6 then dx, dy, dz = rx, ry, rz else dx, dy, dz = dx / n, dy / n, dz / n end
    speed = max(speed + accel * dt, 1)
    px, py, pz = px + dx * speed * dt, py + dy * speed * dt, pz + dz * speed * dt
    qx, qy, qz = qx + wx * dt, qy + wy * dt, qz + wz * dt
    t = t + dt
  end
  return best
end

-- Points along the way a ball is about to take, for drawing it.
function Core:path(b, me, count)
  local m = self.balls[b.id]
  local speed = sqrt(b.vx * b.vx + b.vy * b.vy + b.vz * b.vz)
  local pts = {}
  if not m or speed < 1 then return pts end
  local px, py, pz, dx, dy, dz = b.x, b.y, b.z, b.vx / speed, b.vy / speed, b.vz / speed
  local d0 = sqrt((me.x - px) ^ 2 + (me.y - py) ^ 2 + (me.z - pz) ^ 2)
  local every, gone = max(d0, 1) * 1.15 / count, 0
  for _ = 1, count * 8 do
    local rx, ry, rz = me.x - px, me.y - py, me.z - pz
    local d = sqrt(rx * rx + ry * ry + rz * rz)
    if d < self.cfg.hitRadius or #pts >= count then break end
    local h = every / 8
    local k = 1 - exp(-m.turn / max(d, self.cfg.hitRadius) * h)
    dx, dy, dz = dx + (rx / d - dx) * k, dy + (ry / d - dy) * k, dz + (rz / d - dz) * k
    local n = max(sqrt(dx * dx + dy * dy + dz * dz), 1e-6)
    dx, dy, dz = dx / n, dy / n, dz / n
    px, py, pz, gone = px + dx * h, py + dy * h, pz + dz * h, gone + h
    if gone >= every then gone = 0; pts[#pts + 1] = { px, py, pz } end
  end
  return pts
end

-- What a ball has been doing: its acceleration and how hard it turns.
function Core:_track(b, tx, ty, tz, now)
  local m = self.balls[b.id]
  local speed = sqrt(b.vx * b.vx + b.vy * b.vy + b.vz * b.vz)
  -- Is the speed it reports the speed it has? Compared with how far it has
  -- really moved; when most looks disagree by a quarter or more, what it
  -- really does is used.
  if m and m.x and m.target == b.target and speed > 5 then
    local dt = now - m.t
    if dt > 0.004 and dt < 0.12 then
      local moved = sqrt((b.x - m.x) ^ 2 + (b.y - m.y) ^ 2 + (b.z - m.z) ^ 2) / dt / speed
      if moved > 0.1 and moved < 5 then
        local q = m.ratios
        q[#q + 1] = moved
        if #q > 9 then table.remove(q, 1) end
        if #q >= 5 then
          local z = {}
          for i = 1, #q do z[i] = q[i] end
          table.sort(z)
          local mid = z[math.ceil(#z / 2)]
          m.scale = (mid < 0.75 or mid > 1.33) and mid or 1
        end
      end
    end
  end
  if m and m.scale ~= 1 then
    b.vx, b.vy, b.vz, speed = b.vx * m.scale, b.vy * m.scale, b.vz * m.scale, speed * m.scale
  end
  if not m then
    m = { t = now, speed = speed, accel = 0, turn = self.cfg.turn, turnN = 0, target = b.target, since = now, visit = b.target == "me" and 1 or 0, done = {}, early = self.cfg.early0, ratios = {}, scale = 1 }
    self.balls[b.id] = m
  end
  if m.target ~= b.target then
    -- they sent it back this much before it would have reached them: people
    -- press early, and some more than others
    if m.target ~= "me" and m.eta and now - m.t < 0.15 then
      local early = clamp(m.eta - (now - m.t) * 0.5, 0, 0.3)
      m.early = m.early + (early - m.early) * 0.3
    end
    -- it was on us, we had pressed, and now it is on someone else: a block
    if m.target == "me" and b.target and now - self.lastSent < 1 then self:blocked() end
    m.prev, m.target, m.since, m.eta = m.target, b.target, now, nil
    if m.prev and m.prev ~= "me" then
      local s = self.sent[m.prev] or { n = 0, me = 0 }
      self.sent[m.prev] = s
      s.n = s.n * 0.9 + 1
      s.me = s.me * 0.9 + (b.target == "me" and 1 or 0)
    end
    if b.target == "me" then m.visit = m.visit + 1 end
    m.accel, m.dx = 0, nil
  end
  local dt = now - m.t
  if dt > 0.0005 and speed > 1 then
    local dx, dy, dz = b.vx / speed, b.vy / speed, b.vz / speed
    if m.dx and dt < 0.2 then
      local a = (speed - m.speed) / dt
      -- a jump in speed is a hit or an ability, not something that goes on
      if abs(speed - m.speed) > 0.35 * m.speed + 5 then a = 0 end
      m.accel = m.accel + (clamp(a, -3 * speed, 3 * speed) - m.accel) * min(dt * 12, 0.6)
      if tx then
        local rx, ry, rz = tx - b.x, ty - b.y, tz - b.z
        local d = sqrt(rx * rx + ry * ry + rz * rz)
        if d > 6 then
          rx, ry, rz = rx / d, ry / d, rz / d
          -- the angle to the target before and after: the share closed is the turn
          local a0 = sqrt((rx - m.dx) ^ 2 + (ry - m.dy) ^ 2 + (rz - m.dz) ^ 2)
          local a1 = sqrt((rx - dx) ^ 2 + (ry - dy) ^ 2 + (rz - dz) ^ 2)
          if a0 > 0.12 and a1 > 0.01 and a0 < 1.95 then
            local k = clamp(-math.log(clamp(a1 / a0, 0.05, 1.2)) / dt * d / speed, 0, 14)
            m.turnN = m.turnN + 1
            m.turn = m.turn + (k - m.turn) * max(1 / (m.turnN + 1), 0.25)
          end
        end
      end
    end
    m.dx, m.dy, m.dz = dx, dy, dz
    m.speed = speed
  end
  m.t = max(m.t, now)
  m.x, m.y, m.z = b.x, b.y, b.z
  m.seen = now
  return m, speed
end

-- Our block landed.
function Core:blocked()
  self.stats.blocks = self.stats.blocks + 1
  if (self.lastSpeed or 0) > self.stats.fastest then self.stats.fastest = self.lastSpeed end
end

-- A new round (or we were hit): nothing seen before counts any more.
function Core:reset()
  self.balls, self.lastSent = {}, -100
end

-- snap: t, dt, ping (seconds, there and back), me {x,y,z,vx,vy,vz}, alive
-- (players left, us included), balls
-- { id, x,y,z, vx,vy,vz, target = "me" / a name / nil, tx,ty,tz, tvx,tvy,tvz }.
-- Returns press (true / false), and what it sees for the panel.
function Core:update(snap)
  local cfg, now, me = self.cfg, snap.t, snap.me
  self.now = now
  local out = { tti = HUGE, speed = 0, why = "no ball on you" }
  local dt = clamp(fin(snap.dt) and snap.dt or 0.016, 0.002, 0.1)
  self.dt = self.dt and self.dt + (dt - self.dt) * 0.1 or dt
  local ping = fin(snap.ping) and clamp(snap.ping, 0, 0.6) or 0.08
  if self.pingAvg then
    self.pingDev = self.pingDev + (abs(ping - self.pingAvg) - self.pingDev) * 0.05
    self.pingAvg = self.pingAvg + (ping - self.pingAvg) * 0.08
  else self.pingAvg = ping end
  if not me or not fin(me.x) or not fin(me.y) or not fin(me.z) then return false, out end
  local net = self.pingAvg + self.pingDev
  local lead = net + cfg.margin + self.dt * 0.5
  local press = false

  for i = 1, #snap.balls do
    local b = snap.balls[i]
    if fin(b.x) and fin(b.y) and fin(b.z) and fin(b.vx) and fin(b.vy) and fin(b.vz) then
      local mine = b.target == "me"
      local tx, ty, tz = b.tx, b.ty, b.tz
      if mine then tx, ty, tz = me.x, me.y, me.z end
      local m, speed = self:_track(b, tx, ty, tz, now)
      -- The ball comes to us in visits. Visit m.visit is the one now (or the
      -- last one); the ones after it are its returns in a rally. Each visit
      -- gets one press: a second press for a ball already blocked would open
      -- on nothing and start the cooldown.
      local rival = mine and m.prev or b.target
      local alive = snap.alive or 9
      local rally = alive <= cfg.guessAlive
      if not rally and rival and rival ~= "me" then
        local sent = self.sent[rival]
        if sent and sent.n >= 1.8 then rally = sent.me / sent.n >= min(cfg.guessShare / (alive - 1), 0.6) end
      end
      local function visit(n, tti, soon, early, why)
        if tti < out.tti then out.tti, out.speed, out.why = tti, speed, why end
        if press or not (tti - early <= lead or soon <= lead - cfg.margin * 0.65) then return end
        local d = m.done[n]
        -- pressed for this one already: again only when that press must have failed
        if d and now < max(d.at + cfg.repress, d.due + net + 0.05) then return end
        if d and not mine then return end
        press = true
        m.done[n] = { at = now, due = now + max(tti, 0) }
        m.done[n - 8] = nil
        self.lastSpeed, self.lastReturn = speed, n > m.visit
        if n > m.visit then self.stats.returns = self.stats.returns + 1 end
        out.why = n > m.visit and "BLOCK (return)" or "BLOCK"
      end
      local base = nil                -- when the ball next leaves us, if we block it
      if mine then
        local ax, ay, az = me.x - b.x, me.y - b.y, me.z - b.z
        local straight = max(sqrt(ax * ax + ay * ay + az * az) - cfg.hitRadius, 0) / max(speed + abs(m.accel) * 0.2, 1)
        local tti, soon = straight, straight
        if straight < lead + 0.08 then
          tti = self:flight(b.x, b.y, b.z, b.vx, b.vy, b.vz, me.x, me.y, me.z, me.vx or 0, me.vy or 0, me.vz or 0,
            m.turn, m.accel, cfg.horizon)
          -- the worse case: it turns in harder than it has so far
          local hard = m.turn * (m.turnN >= 4 and 1.35 or 2) + 0.6
          soon = self:flight(b.x, b.y, b.z, b.vx, b.vy, b.vz, me.x, me.y, me.z, me.vx or 0, me.vy or 0, me.vz or 0,
            hard, m.accel, cfg.horizon)
        end
        visit(m.visit, tti, soon, 0, "ball on you")
        base = tti
        if m.prev and m.rx then tx, ty, tz = m.rx, m.ry, m.rz end
      elseif b.target and fin(tx) then
        m.rx, m.ry, m.rz = tx, ty, tz
        m.eta = self:flight(b.x, b.y, b.z, b.vx, b.vy, b.vz, tx, ty, tz, b.tvx or 0, b.tvy or 0, b.tvz or 0,
          m.turn, m.accel, cfg.horizon)
      end
      if cfg.predictReturn and rally and fin(tx) and speed > 20 and (mine or fin(m.eta)) then
        local ox, oy, oz = me.x - tx, me.y - ty, me.z - tz
        -- KEEPING DISTANCE. How long the ball is away between two visits is
        -- the one thing that decides a fast rally, and it is distance over
        -- speed. So the room is made early, while there is still time to.
        if cfg.space then
          local flat = sqrt(ox * ox + oz * oz)
          local want = min(2 * cfg.hitRadius + speed * cfg.spaceAhead * cfg.spaceFrames * self.dt * 0.5, cfg.spaceMax)
          if flat < want and flat > 0.1 then out.away, out.want = { ox / flat, oz / flat }, want end
        end
        local leg = max(sqrt(ox * ox + oy * oy + oz * oz) - 2 * cfg.hitRadius, 1) / (speed * 1.03)
        -- too fast to wait until it is seen coming back
        if leg < net + self.dt * 2 + 0.05 then
          -- sent back early, the ball has turned round nearer to us: it saves
          -- that time twice, on the way there and on the way back
          local early = min(m.early, cfg.earlyMax)
          local short = 2 * leg - 2 * max(leg - early, 0.02)
          if not mine then short = m.eta + leg - max(m.eta - early, 0) - max(leg - early, 0.02) end
          -- out and back in less time than a block stays open: whole visits
          -- can pass between two frames, so they can't be counted. Block is
          -- pressed all the time; each block that lands frees the next.
          if 2 * leg < cfg.mash then
            -- out and back in under two frames: some returns will fit between
            -- two presses whatever is done. Distance is the only cure.
            if 2 * leg < 2 * self.dt then out.backUp = max(speed * (2 * self.dt - 2 * leg) * 0.5, 1) end
            local first = mine and base or m.eta + leg
            if first < out.tti then out.tti, out.speed, out.why = first, speed, "rally: too fast to count" end
            if first - (mine and 0 or short * cfg.startShare) <= lead and now - self.lastSent >= cfg.mashEvery then
              press = true
              self.lastSpeed, self.lastReturn = speed, true
              self.stats.mashed = (self.stats.mashed or 0) + 1
              out.why = "BLOCK (rally)"
            end
          end
          if 2 * leg >= cfg.mash then
            local n, at = m.visit + 1, mine and base + 2 * leg or m.eta + leg
            if at - short <= lead then visit(n, at, HUGE, short, "rally: reading the return") end
          end
        end
      end
    end
  end
  for id, m in pairs(self.balls) do
    if now - (m.seen or now) > 1 then self.balls[id] = nil end
  end
  if press then
    self.lastSent = now
    self.stats.presses = self.stats.presses + 1
  end
  out.lead, out.margin = lead, cfg.margin
  return press, out
end
--@@CORE_END
return Core
