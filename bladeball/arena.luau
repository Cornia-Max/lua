-- Headless arena for the auto block. A server with its own clock moves the
-- ball; the AI sees it late (ping, jitter, its frame rate) and its presses
-- arrive late. The real game's numbers aren't published, so every fight draws
-- its rules at random from wide ranges: block window, cooldown, touch radius,
-- how a ball curves. An AI tuned to one guess fails here.
-- (the runner puts `local Core = ...` above this file)
local SEED, MODE, N, WHO = ARENA_SEED or 1, ARENA_MODE or "shots", ARENA_N or 200, ARENA_WHO or "ai"
local rs = SEED * 7919 + 13
local function rnd() rs = (rs * 16807) % 2147483647; return rs / 2147483647 end
for _ = 1, 5 do rnd() end
local function R(a, b) return a + (b - a) * rnd() end
local STEP = 1 / 480

local function unit(x, y, z) local n = math.sqrt(x*x + y*y + z*z); if n < 1e-9 then return 0, 0, 1, 0 end return x/n, y/n, z/n, n end

-- the rule most public scripts use, for comparison: press inside a distance
local Baseline = {}
Baseline.__index = Baseline
function Baseline.new() return setmetatable({ last = -9, stats = {} }, Baseline) end
function Baseline:blocked() self.last = -9 end
function Baseline:hit() end
function Baseline:update(s)
  for _, b in ipairs(s.balls) do
    if b.target == "me" then
      local v = math.sqrt(b.vx^2 + b.vy^2 + b.vz^2)
      local d = math.sqrt((b.x-s.me.x)^2 + (b.y-s.me.y)^2 + (b.z-s.me.z)^2)
      local pingT = math.clamp(s.ping * 1000 / 100, 5, 17)
      local div = 2.5 + math.min(math.max(v - 9.5, 0), 650) * 0.002
      if d <= pingT + math.max(v / div, 9.5) and s.t - self.last > 0.12 then self.last = s.t; return true, {} end
    end
  end
  return false, {}
end

-- presses every single frame, all the time: what mashing alone can do up close
local Masher = {}
Masher.__index = Masher
function Masher.new() return setmetatable({ stats = {} }, Masher) end
function Masher:blocked() end
function Masher:update() return true, {} end

local function rules()
  local r = { window = R(0.28, 0.6), cooldown = R(0.8, 3), touch = R(3, 6), early = rnd() < 0.5, instant = rnd() < 0.35,
              curve = R(1.6, 5), curveGrow = R(0, 3), fps = ({ 30, 45, 60, 60 })[math.floor(R(1, 4.99))],
              owd = R(0.015, 0.09), jitter = R(0, 0.012), pingErr = R(-0.015, 0.02) }
  if ARENA_LIE then r.lie = ARENA_LIE end      -- the ball reports this share of its real speed
  r.follow = rnd() < 0.5
  if ARENA_FOLLOW ~= nil then r.follow = ARENA_FOLLOW end
  if ARENA_FPS then r.fps = ARENA_FPS end
  if ARENA_PING then r.owd = ARENA_PING / 2 end
  return r
end

-- One match. players[1] is the AI; the others return the ball with chance
-- `skill`. opt: speed (start), grow (per return), cap, dist (from the AI),
-- n (players), stop (AI blocks to survive), aim (chance the ball is sent at the AI)
local function match(opt)
  local ru = rules()
  local ai = WHO == "ai" and Core.new(ARENA_CFG) or WHO == "mash" and Masher.new() or Baseline.new()
  local P = {}
  for i = 1, opt.n do
    local a = R(0, 6.283)
    local d = R(opt.dist[1], opt.dist[2])
    P[i] = i == 1 and { x = 0, y = 3, z = 0, vx = 0, vz = 0, alive = true }
      or { x = math.cos(a) * d, y = 3, z = math.sin(a) * d, vx = 0, vz = 0, alive = true, home = d, follow = ru.follow }
  end
  -- the first ball comes from far enough out to be seen for 0.6 s or more
  local far = math.max(opt.speed * 0.7, 40)
  local ball = { x = P[2].x + far, y = 6, z = P[2].z + 10, speed = opt.speed, dx = 0, dy = 0, dz = 1, target = 2, age = 0, D0 = 40 }
  local function aim(from, to, curve)
    ball.target, ball.age = to, 0
    local ux, uy, uz, d = unit(P[to].x - ball.x, P[to].y - ball.y, P[to].z - ball.z)
    ball.D0 = math.max(d, 8)
    if curve > 0 then
      local rx, ry, rz = unit(R(-1, 1), R(-0.2, 0.8), R(-1, 1))
      local c = math.tan(math.min(curve, 1.35))
      -- sideways part of a random direction
      local dot = rx*ux + ry*uy + rz*uz
      rx, ry, rz = unit(rx - ux*dot, ry - uy*dot, rz - uz*dot)
      ux, uy, uz = unit(ux + rx*c, uy + ry*c, uz + rz*c)
    end
    ball.dx, ball.dy, ball.dz = ux, uy, uz
  end
  aim(1, 2, 0)
  local hist, arrivals = {}, {}
  local t, frameAt, viewAt = 0, 0, 0
  local win, cd = -9, -9                     -- block open until / cooling down until
  local res = { blocks = 0, maxSpeed = 0, wasted = 0, faced = 0 }
  local ballN, lastFrame, notes = 1, 0, {}
  local walkAt = 0
  local function nextTarget(from)
    local list = {}
    for i, p in ipairs(P) do if p.alive and i ~= from then list[#list + 1] = i end end
    if #list == 0 then return nil end
    if from ~= 1 and P[1].alive and opt.aim and rnd() < opt.aim then return 1 end
    return list[math.floor(R(1, #list + 0.999))]
  end
  local function bounce(from)
    ball.speed = math.min(ball.speed * (1 + opt.grow * R(0.6, 1.4)), opt.cap)
    local to = nextTarget(from)
    if not to then return false end
    aim(from, to, rnd() < 0.55 and R(0.1, 1.3) or 0)
    if to == 1 then res.faced = res.faced + 1 end
    return true
  end
  while t < 400 do
    t = t + STEP
    if t >= walkAt then
      walkAt = t + R(0.3, 1.2)
      for _, p in ipairs(P) do if not p.led then local a, s = R(0, 6.283), rnd() < 0.7 and 16 or 0; p.vx, p.vz = math.cos(a) * s, math.sin(a) * s end end
    end
    for i, p in ipairs(P) do
      p.x, p.z = p.x + p.vx * STEP, p.z + p.vz * STEP
      if i > 1 then      -- others keep roughly their distance, so a duel up close stays one
        -- (half of them come after you when you back off, as fast as you walk;
        -- the others only keep from coming closer than they were)
        local ux, _, uz, d = unit(p.x - P[1].x, 0, p.z - P[1].z)
        local go = math.clamp(p.home - d, p.follow and -16 or 0, 16) * STEP
        p.x, p.z = p.x + ux * go, p.z + uz * go
      end
    end
    -- presses reaching the server
    while arrivals[1] and arrivals[1] <= t do
      table.remove(arrivals, 1); res.arr = t
      if t > win and t >= cd then
        win, cd = t + ru.window, t + ru.window + ru.cooldown
        ball.pressOpen = true
      end
    end
    if ball.pressOpen and t > win then ball.pressOpen = false; res.wasted = res.wasted + 1 end
    -- the ball, in steps short enough never to jump over anyone
    local T = P[ball.target]
    local sub = math.max(1, math.ceil(ball.speed * STEP / 1.5))
    local h = STEP / sub
    for _ = 1, sub do
      local ux, uy, uz, d = unit(T.x - ball.x, T.y - ball.y, T.z - ball.z)
      ball.age = ball.age + h
      local k = 1 - math.exp(-(ru.curve + ru.curveGrow * ball.age * ball.speed / ball.D0) * ball.speed / math.max(d, ru.touch) * h)
      ball.dx, ball.dy, ball.dz = unit(ball.dx + (ux - ball.dx) * k, ball.dy + (uy - ball.dy) * k, ball.dz + (uz - ball.dz) * k)
      ball.x, ball.y, ball.z = ball.x + ball.dx * ball.speed * h, ball.y + ball.dy * ball.speed * h, ball.z + ball.dz * ball.speed * h
      local eta = (d - ru.touch) / ball.speed
      local touch = d <= ru.touch
      if ball.target == 1 then
        -- blocked on touch, or (the other possible rule) at once when close
        if t <= win and (touch or (ru.instant and eta < 0.2)) then
          res.blocks = res.blocks + 1; res.blockAt = t
          res.maxSpeed = math.max(res.maxSpeed, ball.speed)
          win, cd, ball.pressOpen = -9, -9, false
          notes[#notes + 1] = t + ru.owd
          if res.blocks >= opt.stop or not bounce(1) then res.win = true; res.t = t; res.ru = ru; return res end
          break
        elseif touch then
          res.dead, res.speed, res.ru, res.t = true, ball.speed, ru, t
          -- why: nothing pressed / still on its way / pressed too soon / cooling down from an older press
          local since = t - (res.pressAt or -9)
          res.why = since > 4 and "never pressed" or (arrivals[1] and "press still on its way")
            or (t < cd and (t - (cd - ru.cooldown) < 0.25 and "too soon" or "cooling down")) or "other"
          -- the whole flight was over before a press could answer it, and it
          -- came from someone who could as well have sent it to others
          local left = 0
          for _, p in ipairs(P) do if p.alive then left = left + 1 end end
          if left > 2 and ball.age < 2 * ru.owd + 1 / ru.fps + 0.01 then res.why = "gone before it could be seen (3+ players)" end
          local trip = t - (res.blockAt or -9)
          if trip < 1 / ru.fps then res.why = "out and back within one frame (no press fits)" end
          res.trip = trip
          WHY = WHY or {}
          WHY[res.why] = (WHY[res.why] or 0) + 1
          if ARENA_TRACE and res.why:sub(1,7) ~= "out and" and (TRACED or 0) < ARENA_TRACE then TRACED = (TRACED or 0) + 1
            print(string.format("# %s speed %d ping %d fps %d win %.2f cd %.1f touch %.1f trip %.3f lastArr %.3f early %s inst %s curve %.1f+%.1f age %.3f D0 %d press %.3f ago margin %.3f", res.why, ball.speed, ru.owd*2000, ru.fps, ru.window, ru.cooldown, ru.touch, res.trip, t - (res.arr or -9), tostring(ru.early), tostring(ru.instant), ru.curve, ru.curveGrow, ball.age, ball.D0, since, ai.margin or 0)) end
          return res
        end
      else
        if touch or (ru.early and ball.age > 0.05 and eta < (T.when or 0)) then
          T.when = R(0, 0.25)
          if rnd() < opt.skill then bounce(ball.target)
          else
            T.alive = false
            res.kills = (res.kills or 0) + 1
            local left = 0
            for i, p in ipairs(P) do if p.alive then left = left + 1 end end
            if left == 1 then res.win = true; res.t = t; res.ru = ru; return res end
            ball.x, ball.y, ball.z, ball.speed = 0, 20, 40, math.max(opt.speed, ball.speed * 0.5)
            aim(1, nextTarget(ball.target) or 1, 0)
          end
          break
        end
      end
    end
    hist[#hist + 1] = { t, ball.x, ball.y, ball.z, ball.dx * ball.speed, ball.dy * ball.speed, ball.dz * ball.speed, ball.target,
      P[ball.target].x, P[ball.target].z, P[ball.target].vx, P[ball.target].vz }
    if #hist > 200 then table.move(hist, 81, #hist, 1); for i = #hist, #hist - 79, -1 do hist[i] = nil end end
    -- the AI's frame: what it sees is one trip old, and its press takes one more
    if t >= frameAt then
      frameAt = t + (1 / ru.fps) * R(0.85, 1.2) + (rnd() < 0.6 / ru.fps and R(0.02, 0.06) or 0)
      while notes[1] and notes[1] <= t do table.remove(notes, 1); ai:blocked(t) end
      viewAt = math.max(viewAt, t - ru.owd - rnd() * ru.jitter)
      local s = nil
      for i = #hist, 1, -1 do if hist[i][1] <= viewAt then s = hist[i]; break end end
      if s then
        local mine = s[8] == 1
        local n = 0
        for _, p in ipairs(P) do if p.alive then n = n + 1 end end
        local press, info = ai:update({ t = t, dt = t - lastFrame, ping = math.max(2 * ru.owd + ru.pingErr + R(-0.004, 0.004), 0.005), alive = n,
          me = { x = P[1].x, y = 3, z = P[1].z, vx = P[1].vx, vy = 0, vz = P[1].vz },
          balls = { { id = 1, x = s[2], y = s[3], z = s[4], vx = s[5] * (ru.lie or 1), vy = s[6] * (ru.lie or 1), vz = s[7] * (ru.lie or 1),
            target = mine and "me" or ("p" .. s[8]), tx = s[9], ty = 3, tz = s[10], tvx = s[11], tvy = 0, tvz = s[12] } } })
        lastFrame = t
        -- walking away when it says so (it takes the walk over while it does)
        if info and info.away and ARENA_WALK ~= false then
          P[1].vx, P[1].vz, P[1].led = info.away[1] * 16, info.away[2] * 16, true
        elseif P[1].led then P[1].vx, P[1].vz, P[1].led = 0, 0, nil end
        if press then res.pressAt = t; arrivals[#arrivals + 1] = t + ru.owd + rnd() * ru.jitter; table.sort(arrivals) end
      end
    end
  end
  res.ru, res.t = ru, t
  return res
end

if MODE == "shots" then
  -- single returns at a fixed speed: what share gets blocked
  for _, sp in ipairs({ 100, 200, 400, 700, 1000 }) do
    local ok, faced, waste = 0, 0, 0
    for _ = 1, N do
      local r = match({ n = 2, speed = sp, grow = 0, cap = sp, dist = { 25, 110 }, skill = 1, stop = 4 })
      ok = ok + r.blocks; faced = faced + r.blocks + (r.dead and 1 or 0); waste = waste + r.wasted
    end
    print(string.format("shots %d %d %d %d", sp, ok, faced, waste))
  end
elseif MODE == "rally" then
  -- one on one, the other never misses and the ball only gets faster
  local won, blocks, top = 0, 0, 0
  for _ = 1, N do
    local r = match({ n = 2, speed = 60, grow = 0.07, cap = 900, dist = { 14, 70 }, skill = 1, stop = 60 })
    if r.win then won = won + 1 end
    blocks = blocks + r.blocks; top = top + r.maxSpeed
  end
  print(string.format("rally 0 %d %d %d %d", won, N, blocks, math.floor(top)))
elseif MODE:sub(1, 5) == "close" then
  -- point blank: 10 to 25 studs apart at a fixed very high speed, 40 blocks in a row
  for _, sp in ipairs({ 300, 600, 900, 1300, 2000 }) do
    local won, ok, faced, cant = 0, 0, 0, 0
    for _ = 1, N do
      local r = match({ n = 2, speed = sp, grow = 0, cap = sp, dist = { 10, 25 }, skill = 1, stop = 40 })
      if r.win then won = won + 1 end
      if r.dead and r.why:sub(1, 7) == "out and" then cant = cant + 1 elseif r.dead then faced = faced + 1 end
      ok = ok + r.blocks
    end
    print(string.format("close %d %d %d %d %d", sp, won, N, ok, cant))
  end
elseif MODE == "climb" then
  -- up close (10 to 25 studs) and the ball gets faster with every return, to
  -- 2000: how many blocks, and how fast a ball it still blocked
  local ok, tops, w = 0, {}, 0
  for _ = 1, N do
    local r = match({ n = 2, speed = 100, grow = 0.05, cap = 2000, dist = { 10, 25 }, skill = 1, stop = 100 })
    ok = ok + r.blocks; tops[#tops + 1] = r.maxSpeed; if r.win then w = w + 1 end
  end
  table.sort(tops)
  print(string.format("climb 0 %d %d %d %d", w, N, ok, math.floor(tops[math.ceil(#tops / 2)])))
elseif MODE == "round" then
  -- eight players who miss sometimes, last one standing
  local won, dead, faced, blocks = 0, 0, 0, 0
  for _ = 1, N do
    local r = match({ n = 8, speed = 45, grow = 0.05, cap = 900, dist = { 25, 110 }, skill = 0.93, stop = 1e9 })
    if r.win then won = won + 1 end
    blocks = blocks + r.blocks
  end
  print(string.format("round 0 %d %d %d", won, N, blocks))
end

for k, v in pairs(WHY or {}) do print("why", MODE, v, k) end
