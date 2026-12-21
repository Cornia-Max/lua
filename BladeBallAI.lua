--[[
================================================================================
  BLADE BALL AUTO BLOCK
  Version 1.2.0
================================================================================
  It does one thing: it blocks. You walk, aim, jump and use abilities yourself.

  HOW IT DECIDES
    Every frame, for every real ball:
    * It flies the ball forward in its head (speed, acceleration, how hard it
      is turning toward its target) and gets the time until it touches you.
    * It presses block when that time equals your ping, plus half a frame, plus
      a margin that puts the hit inside the block window.
    * A curving ball is flown twice, once as it turns now and once turning as
      hard as it might, and it presses in time for the worse one.
    * When the ball is too fast to react to (it would cross from the other
      player to you in less than your ping), it doesn't wait to see it come
      back. It works out when they will return it and presses for that. That
      is only done in a one on one or a rally with them, where it is coming
      to you; otherwise a wrong guess would waste the block.
    * In a rally that goes out and back within a frame or two it presses every
      frame. When even that can't fit, the menu says how far to back up:
      distance is the only thing that helps then.
    * It compares the speed the ball reports with how far it really moves,
      and believes what it does.
    * It learns how early each player sends the ball back, and who keeps
      sending it to you.

  WHAT IT TOUCHES
    It reads the balls and the characters, and presses block: the F key, or a
    tap on the game's own block button. Nothing else. It doesn't fire the
    game's events, call its remotes or change any of its objects. It doesn't
    hide either: if the game notices it and kicks you, that is the game's
    decision, and pushing on can get the account banned.
    It starts switched OFF. Turn it on in the menu, or with P.

  Use it in a private server with people who agreed to it. Running scripts
  breaks Roblox's Terms of Use and can get an account banned.

  FILE LAYOUT
    --@@CORE_BEGIN .. --@@CORE_END   the predictor: plain Lua, no Roblox. The
                                     tests in bladeball/ run exactly this part.
    below it                         reading the game, pressing block, the menu
]]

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
    m = { t = now, speed = speed, accel = 0, turn = self.cfg.turn, turnN = 0, target = b.target, since = now, visit = b.target == "me" and 1 or 0, done = {}, early = 0.05, ratios = {}, scale = 1 }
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
            if first - (mine and 0 or short) <= lead and now - self.lastSent >= cfg.mashEvery then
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

local function main()
  local env = (type(getgenv) == "function" and getgenv()) or _G
  if type(env.BladeBallAI) == "table" and env.BladeBallAI.Destroy then pcall(env.BladeBallAI.Destroy) end

  local Players = game:GetService("Players")
  local RunService = game:GetService("RunService")
  local UserInput = game:GetService("UserInputService")
  local okV, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
  local okS, Stats = pcall(function() return game:GetService("Stats") end)
  local Me = Players.LocalPlayer
  while not Me do task.wait(0.1); Me = Players.LocalPlayer end

  local core = Core.new()
  local State = { on = false, showPath = false, method = "F key", conns = {}, ids = setmetatable({}, { __mode = "k" }), nextId = 0, last = {},
                  pings = 0.08, pingAt = -10, balls = 0, inRound = false }
  local METHODS = { "F key", "Tap the block button" }
  local function track(c) State.conns[#State.conns + 1] = c; return c end

  ------------------------------------------------------------------------------
  -- READING THE GAME (names as public Blade Ball scripts use them):
  --   workspace.Balls, workspace.TrainingBalls   the balls; the one that counts
  --       has the attribute realBall, and its attribute target is a player name
  --   ball.zoomies.VectorVelocity                its true velocity
  --   workspace.Alive                            the characters still in the round
  --   character.Highlight                        whoever is the target glows
  ------------------------------------------------------------------------------
  local function rootOf(char)
    if not char then return nil end
    local r = char:FindFirstChild("HumanoidRootPart")
    return r
  end
  local function idOf(ball)
    local id = State.ids[ball]
    if not id then
      State.nextId = State.nextId + 1
      id = State.nextId
      State.ids[ball] = id
    end
    return id
  end
  local function readPing(t)
    if t - State.pingAt < 0.25 then return State.pings end
    State.pingAt = t
    local ok, ms = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    if okS and ok and fin(ms) and ms > 0 then State.pings = ms / 1000
    else
      local ok2, p = pcall(function() return Me:GetNetworkPing() end)
      if ok2 and fin(p) and p > 0 then State.pings = p * 2 end
    end
    return State.pings
  end
  local function charOf(name)
    local alive = workspace:FindFirstChild("Alive")
    local c = alive and alive:FindFirstChild(name)
    if c then return c end
    local p = Players:FindFirstChild(name)
    return p and p.Character
  end
  local function readBall(ball, char, list)
    if ball:GetAttribute("realBall") ~= true then return end
    local p, v = ball.Position, nil
    local z = ball:FindFirstChild("zoomies")
    if z then
      local ok, zv = pcall(function() return z.VectorVelocity end)
      if ok then v = zv end
    end
    if not v or v.Magnitude < 1 then v = ball.AssemblyLinearVelocity end
    local b = { id = idOf(ball), x = p.X, y = p.Y, z = p.Z, vx = v.X, vy = v.Y, vz = v.Z }
    local name = ball:GetAttribute("target")
    if type(name) == "string" and name ~= "" then
      if name == Me.Name then b.target = "me"
      else
        b.target = name
        local r = rootOf(charOf(name))
        if r then
          local rp, rv = r.Position, r.AssemblyLinearVelocity
          b.tx, b.ty, b.tz, b.tvx, b.tvy, b.tvz = rp.X, rp.Y, rp.Z, rv.X, rv.Y, rv.Z
        end
      end
    elseif char:FindFirstChild("Highlight") then
      b.target = "me"                       -- no name on the ball: the glow says it is us
    end
    list[#list + 1] = b
  end

  ------------------------------------------------------------------------------
  -- PRESSING BLOCK, the way a player does: the F key, or a tap on the game's
  -- block button (Hotbar.Block). One press a frame at most.
  ------------------------------------------------------------------------------
  local function blockButton()
    local at = nil
    pcall(function()
      local bar = Me:FindFirstChildOfClass("PlayerGui"):FindFirstChild("Hotbar")
      local b = bar and bar:FindFirstChild("Block")
      if not b or b.AbsoluteSize.X < 4 then return end
      local inset = game:GetService("GuiService"):GetGuiInset()
      at = { b.AbsolutePosition.X + b.AbsoluteSize.X / 2 + inset.X, b.AbsolutePosition.Y + b.AbsoluteSize.Y / 2 + inset.Y }
    end)
    return at
  end
  -- Returns how it pressed, or nil when it couldn't.
  local function pressBlock()
    if not okV then return nil end
    if State.method ~= "F key" then
      local at = blockButton()
      if at and pcall(function()
        VIM:SendTouchEvent(9, 0, at[1], at[2])
        VIM:SendTouchEvent(9, 2, at[1], at[2])
      end) then return "tapped the block button" end
    end
    local ok = pcall(function()
      VIM:SendKeyEvent(true, Enum.KeyCode.F, false, game)
      VIM:SendKeyEvent(false, Enum.KeyCode.F, false, game)
    end)
    return ok and "pressed F" or nil
  end

  ------------------------------------------------------------------------------
  -- EVERY FRAME
  ------------------------------------------------------------------------------
  local function step(dt)
    if not State.on then return end
    local char = Me.Character
    local root = rootOf(char)
    if not root then return end
    local t = os.clock()
    local list = {}
    for _, folderName in ipairs({ "Balls", "TrainingBalls" }) do
      local folder = workspace:FindFirstChild(folderName)
      if folder then
        -- (one odd object must not blind it to the others)
        for _, ball in ipairs(folder:GetChildren()) do pcall(readBall, ball, char, list) end
      end
    end
    local alive, inRound = 9, false
    local folder = workspace:FindFirstChild("Alive")
    if folder then
      alive = #folder:GetChildren()
      inRound = char.Parent == folder
    end
    if inRound ~= State.inRound then State.inRound = inRound; core:reset() end
    State.balls = #list
    local p, v = root.Position, root.AssemblyLinearVelocity
    local press, info = core:update({ t = t, dt = dt, ping = readPing(t), alive = alive, balls = list,
      me = { x = p.X, y = p.Y, z = p.Z, vx = v.X, vy = v.Y, vz = v.Z } })
    State.last = info
    if State.showPath then pcall(State.draw, list, p) end
    if press then pressBlock() end
  end

  ------------------------------------------------------------------------------
  -- THE PATH: where the ball is about to fly, as dots. Red when it is yours.
  ------------------------------------------------------------------------------
  local dots, drawnAt = {}, 0
  local function clearPath()
    for _, d in ipairs(dots) do pcall(function() d:Destroy() end) end
    dots = {}
  end
  State.draw = function(list, p)
    local t = os.clock()
    if t - drawnAt < 0.04 then return end
    drawnAt = t
    local pts, mine = {}, false
    for _, b in ipairs(list) do
      if b.target == "me" or (#pts == 0 and b.tx) then
        mine = b.target == "me"
        pts = core:path(b, mine and { x = p.X, y = p.Y, z = p.Z } or { x = b.tx, y = b.ty, z = b.tz }, 12)
        if mine then break end
      end
    end
    for i = 1, 12 do
      local d, q = dots[i], pts[i]
      if q and not d then
        d = Instance.new("Part")
        d.Name, d.Shape, d.Size = "BladeBallAI_Path", Enum.PartType.Ball, Vector3.new(0.7, 0.7, 0.7)
        d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow = true, false, false, false, false
        d.Material = Enum.Material.Neon
        d.Parent = workspace.CurrentCamera
        dots[i] = d
      end
      if d then
        d.Transparency = q and 0.25 or 1
        if q then
          d.Position = Vector3.new(q[1], q[2], q[3])
          d.Color = mine and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(120, 200, 255)
        end
      end
    end
  end

  ------------------------------------------------------------------------------
  -- THE MENU (WindUI), and a small box with the same switch if it can't load
  ------------------------------------------------------------------------------
  local WINDUI_URLS = {
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
  }
  local WindUI, Window, gui, ui = nil, nil, nil, {}
  local function notify(text)
    local ok = WindUI ~= nil and pcall(function() WindUI:Notify({ Title = "Blade Ball Auto Block", Content = text, Duration = 4 }) end)
    if not ok then print("[BladeBallAI] " .. text) end
  end
  local function statusText()
    local i = State.last
    local line = "Off. You block yourself."
    if State.on then
      if i.backUp then
        line = string.format("BACK UP %d studs: too close for your %d fps", math.ceil(i.backUp), math.floor(1 / max(core.dt or 0.016, 0.001) + 0.5))
      elseif State.balls == 0 then line = "No ball. Waiting."
      elseif i.tti and i.tti < 5 then line = string.format("%s: %d studs/s, %.2f s away", i.why or "", i.speed or 0, i.tti)
      else line = "Ball is on someone else" end
    end
    return string.format("%s\nping %d ms   fps %d   presses %d   blocks %d   fastest blocked %d", line,
      math.floor(State.pings * 1000 + 0.5), math.floor(1 / max(core.dt or 0.016, 0.001) + 0.5),
      core.stats.presses, core.stats.blocks, core.stats.fastest)
  end
  local function refresh()
    local text = statusText()
    if text == ui.shown then return end
    ui.shown = text
    if ui.status then pcall(function() ui.status:SetDesc(text) end) end
    if ui.box then ui.box.Text = (State.on and "AUTO BLOCK: ON\n" or "AUTO BLOCK: OFF\n") .. text end
  end
  local setting = false
  local function setOn(v)
    v = v and true or false
    if v ~= State.on then
      State.on = v
      core:reset()
      if not v then clearPath() end
    end
    if ui.toggle and not setting then
      setting = true                      -- (Set calls the toggle's callback again)
      pcall(function() ui.toggle:Set(v) end)
      setting = false
    end
    refresh()
  end
  local function setTiming(ms)
    core.cfg.margin = clamp(Core.DEFAULTS.margin + (tonumber(ms) or 0) / 1000, 0.05, 0.35)
  end

  local function loadWindUI()
    if type(loadstring) ~= "function" then return nil, "this executor has no loadstring" end
    local why = "unknown"
    for _, url in ipairs(WINDUI_URLS) do
      local ok, lib = pcall(function()
        local src = game:HttpGet(url)
        if type(src) ~= "string" or #src < 1000 then error("the download is empty", 0) end
        local fn, err = loadstring(src)
        if type(fn) ~= "function" then error(tostring(err), 0) end
        return fn()
      end)
      if ok and type(lib) == "table" and type(lib.CreateWindow) == "function" then return lib end
      why = tostring(lib)
    end
    return nil, why
  end

  local function buildMenu()
    local cam = workspace.CurrentCamera
    local vw, vh = 800, 500
    if cam then vw, vh = cam.ViewportSize.X, cam.ViewportSize.Y end
    Window = WindUI:CreateWindow({ Title = "Blade Ball Auto Block", Icon = "shield", Author = "v" .. Core.VERSION, Folder = "BladeBallAI",
      Size = UDim2.fromOffset(math.floor(min(520, vw - 40)), math.floor(min(400, vh - 40))), Theme = "Dark", Transparent = true,
      SideBarWidth = 130, IgnoreAlerts = true })
    -- the window's X removes the whole menu for good in WindUI: here it hides it
    pcall(function()
      local real = Window.Destroy
      Window.Destroy = function(self, ...)
        if State.unloading then return real(self, ...) end
        pcall(function() if self.Closed ~= true then self:Close() end end)
        return { Destroy = function() end }
      end
    end)
    pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
    pcall(function() Window:EditOpenButton({ Title = "Auto Block", Icon = "shield", Draggable = true, Enabled = true }) end)
    local Main = Window:Tab({ Title = "Block", Icon = "shield" })
    ui.toggle = Main:Toggle({ Title = "Auto block", Desc = "Blocks every ball that comes to you. Nothing else. (P on a keyboard)", Value = false,
      Callback = function(v) if not setting then setting = true; setOn(v); setting = false end end })
    ui.status = Main:Paragraph({ Title = "Status", Desc = statusText() })
    Main:Slider({ Title = "Timing (ms)", Desc = "Blocks too late: move right. Blocks too soon: move left", Step = 5,
      Value = { Min = -100, Max = 100, Default = 0 }, Callback = setTiming })
    Main:Dropdown({ Title = "Press with", Desc = "Change it if the test below doesn't block", Values = METHODS, Value = State.method,
      Callback = function(v) if type(v) == "string" then State.method = v end end })
    Main:Button({ Title = "Test: press block once", Desc = "Your character should block. If it doesn't, change Press with",
      Callback = function() notify(pressBlock() or "This executor can't press keys") end })
    Main:Toggle({ Title = "Show the ball's path", Desc = "Dots where it is about to fly. Red when it is yours", Value = false,
      Callback = function(v) State.showPath = v and true or false; if not v then clearPath() end end })
    pcall(function() Window:SelectTab(1) end)
  end

  -- WindUI couldn't load: one button that switches it and says what it sees
  local function buildBox()
    local host = nil
    pcall(function() if type(gethui) == "function" then host = gethui() end end)
    gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn = "BladeBallAI", false
    gui.Parent = host or Me:WaitForChild("PlayerGui")
    local b = Instance.new("TextButton")
    b.Size, b.Position = UDim2.fromOffset(230, 74), UDim2.new(0, 12, 0, 90)
    b.BackgroundColor3, b.TextColor3 = Color3.fromRGB(18, 20, 28), Color3.fromRGB(235, 237, 245)
    b.Font, b.TextSize, b.TextWrapped = Enum.Font.GothamBold, 11, true
    b.Parent = gui
    track(b.Activated:Connect(function() setOn(not State.on) end))
    ui.box = b
  end

  local why = nil
  WindUI, why = loadWindUI()
  if WindUI then
    local ok, err = pcall(buildMenu)
    if not ok or not ui.toggle then
      why, WindUI, ui.toggle, ui.status = tostring(err), nil, nil, nil
      if Window then State.unloading = true; pcall(function() Window:Destroy() end); State.unloading = false end
      Window = nil
    end
  end
  if not WindUI then
    warn("[BladeBallAI] WindUI could not load (" .. tostring(why) .. "): using a small box")
    pcall(buildBox)
  end

  track(UserInput.InputBegan:Connect(function(i, typing)
    if not typing and i.KeyCode == Enum.KeyCode.P then setOn(not State.on) end
  end))
  local drawn, warned = 0, false
  track(RunService.Heartbeat:Connect(function(dt)
    local ok, err = pcall(step, dt)
    if not ok and not warned then warned = true; warn("[BladeBallAI] " .. tostring(err)) end
    drawn = drawn + (dt or 0)
    if drawn > 0.25 then drawn = 0; pcall(refresh) end
  end))
  pcall(refresh)
  print("[BladeBallAI] v" .. Core.VERSION .. " ready and switched OFF. Turn it on in the menu, or with P.")

  env.BladeBallAI = { Core = Core, Window = Window, Press = pressBlock, core = core, State = State, SetOn = setOn, SetTiming = setTiming, ui = ui,
    Destroy = function()
      State.on, State.unloading = false, true
      for _, c in ipairs(State.conns) do pcall(function() c:Disconnect() end) end
      clearPath()
      if gui then pcall(function() gui:Destroy() end) end
      if Window then pcall(function() Window:Destroy() end) end
      env.BladeBallAI = nil
    end }
end

local okMain, errMain = pcall(main)
if not okMain then warn("[BladeBallAI] could not start: " .. tostring(errMain)) end
-- END OF BladeBallAI.lua  (if your copy doesn't end with this line, it was cut off)
