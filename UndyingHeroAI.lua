--[[
================================================================================
  UNDYING HERO AI  ::  an AI that plays The Strongest Battlegrounds
  Version 2.0.0-exp   (single-file build)
================================================================================

  WHAT THIS IS
    A client-side AI pilot for the "Undying Hero" character. It controls the
    camera, movement and key presses (M1, Q dash, F block, 1-4 moves, G
    awakening), detects nearby players/NPCs, and has a FIGHT MODE that locks
    onto a target and fights it. Everything is switchable from a WindUI panel.

  HOW TO RUN IT
    Paste the WHOLE file into your executor (Delta, etc.) and execute it, in
    The Strongest Battlegrounds. The last line of the file is a comment that
    starts with "-- END OF UndyingHeroAI.lua": if your copy doesn't end with
    it, the copy was cut off and nothing will run.
    Or use the one-line loader from the README.

  WHAT YOU SEE WHEN IT STARTS
    * A small box at the top says what it is doing ("starting...", "downloading
      the WindUI menu", ...) and disappears when it is ready.
    * A small button panel on the left: AI, FIGHT MODE, FRIEND MY TARGET,
      TARGET and MENU (opens the WindUI window). It is there on phones and PCs,
      so there is always something on screen. Drag it by its title, fold it
      with "-", hide it from the Main tab.
    * The WindUI window (RightShift on PC, MENU button on phones). WindUI is
      downloaded from two places in turn; if both fail, the panel grows extra
      buttons (cam lock, pick player, add / remove friend) and is the menu.
      To skip WindUI completely, run  getgenv().UndyingHeroAI_NoWindUI = true
      before the script.
    * If something breaks while starting, a red box says which step failed and
      why, with a "Copy error" button. Once it is running, Debug tab ->
      "Copy diagnostics" copies a report of what worked and what didn't.

  FILE LAYOUT
    SECTION 1  BRAIN    pure Lua, no Roblox APIs. Decides what to do.
                        (The web test arena extracts this section between the
                        @@BRAIN markers and runs it unchanged, so the arena
                        tests exactly the code that runs in-game.)
    SECTION 2  RUNTIME  Roblox side: menus, perception, camera, movement,
                        key presses. Turns the brain's "intent" into input.
                        Runs inside a protected main() with the error box.

  HOTKEYS (defaults, rebindable in the UI; keyboard only)
    RightShift  show / hide the WindUI window (the panel when WindUI is off)
    P           AI on / off
    K           fight mode on / off
    L           mark whoever the AI is locked onto as a friend

  FRIENDS (Friends tab)
    Mark players as friends and the AI never targets them, never locks the
    camera on them, and holds any M1, move or Awakening that would hit one
    standing near its real target. The list is saved between runs when your
    executor supports writefile. Optionally, your Roblox friends count too.

  EXPERIMENTAL SYSTEMS (each one can be switched off in the Experimental tab)
    * Ping-compensated hit prediction (live ping + velocity + accel + dash model)
    * Hit-probability gate (uncertainty-aware commit for long cooldowns)
    * Enemy model: reads actions/animations, tracks their dash / evasive /
      counter cooldowns locally, learns real cooldowns from observed reuse
    * Anticipation engine (order-2 n-gram of their actions + attack rhythm)
    * Tactic bandit (UCB1 learns which tactic works on each opponent)
    * Danger-field navigation (sampling planner over predicted hit zones)
    * Wall-combo routing (positions so knockback pins them into a wall)
    * Time-to-kill focus targeting, weighted by who is actually threatening it
    * Meat-shield positioning (free-for-all: keeps its target between itself
      and the other attackers so their shots hit the target instead)
    * Undying insurance (holds Awakening while healthy so the death-awakening
      revive is live when HP gets low; spends it if held too long)
    * Trade check (never starts an M1 into an enemy swing that lands first)
    * Move confirmation (reads its own animations; a press the game ate is
      refunded instead of leaving the AI waiting on a move that never came)
    * Director camera (cinematic framing for recording videos)

  Use it in a private server with people who agreed to fight it. Running
  third-party scripts is against Roblox's Terms of Use and can get an account
  banned; that risk is yours.
================================================================================
]]

--==============================================================================
--  SECTION 1 :: BRAIN  (pure Lua: Luau, Lua 5.1 and Lua 5.3 compatible)
--  Rules for this section: no Roblox globals, no `//`, no `goto`, no
--  `continue`, no compound assignment, no bit ops, no math.clamp.
--==============================================================================
local Brain = (function()
--@@BRAIN_BEGIN
local Brain = {}
Brain.__index = Brain
Brain.VERSION = "2.0.0-exp"

local sqrt, abs, floor, exp, log = math.sqrt, math.abs, math.floor, math.exp, math.log
local cos, sin = math.cos, math.sin
local HUGE = math.huge

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function hyp(x, z) return sqrt(x * x + z * z) end

local function unit(x, z)
  local l = sqrt(x * x + z * z)
  if l < 1e-6 then return 0, 0, 0 end
  return x / l, z / l, l
end

local function lerp(a, b, t) return a + (b - a) * t end

-- true for an ordinary number (not nil, NaN or +-infinity)
local function fin(x) return type(x) == "number" and x == x and x > -HUGE and x < HUGE end

-- Attack kinds the brain knows. Anything else (a typo in AnimDB, "projectile",
-- "bullet", ...) is mapped onto one of these so no branch meets a kind it can't handle.
local KIND_ALIASES = { projectile = "ranged", bullet = "ranged", shot = "ranged", laser = "beam" }
local function normKind(k)
  k = KIND_ALIASES[k] or k
  if k == "melee" or k == "ranged" or k == "beam" or k == "grab" or k == "ult" then return k end
  return "melee"
end

-- Standard normal CDF (Abramowitz & Stegun 7.1.26, |error| < 1.5e-7).
local function phi(x)
  local sign = 1
  if x < 0 then sign = -1; x = -x end
  local t = 1 / (1 + 0.3275911 * x / 1.4142135623730951)
  local poly = ((((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t
  return 0.5 * (1 + sign * (1 - poly * exp(-(x * x) / 2)))
end

-- Deterministic Park-Miller RNG on doubles (identical in Luau and Lua 5.3).
local function makeRng(seed)
  local s = (floor(abs(tonumber(seed) or 1)) % 2147483646) + 1.0
  return function()
    s = (s * 16807.0) % 2147483647.0
    return s / 2147483647.0
  end
end

-- 16 compass directions for the navigation sampler (index 0 = stand still).
local DIRS = {}
for i = 1, 16 do
  local a = (i - 1) / 16 * 6.283185307179586
  DIRS[i] = { cos(a), sin(a) }
end

--------------------------------------------------------------------------------
-- Character data. Numbers come from the community wiki (Oct 2026): damage is
-- % of 100 HP, cooldowns in seconds. Windup/range/lock are tuning estimates.
--------------------------------------------------------------------------------
Brain.KITS = {
  UndyingHero = {
    name = "Undying Hero",
    m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.34, comboLength = 4, comboReset = 1.1,
    stringCooldown = 1.0,  -- M1s lock out for about a second after the 4th hit
    finisherTime = 0.45,   -- the 4th M1's animation (the lockout starts after it)
    moves = {
      { key = "b1", slot = 1, name = "Grave Maker",   cd = 16,   windup = 0.38, range = 7.5, lock = 1.3,
        unblockable = true, hitsRagdoll = true, melee = true, aoe = true },
      { key = "b2", slot = 2, name = "Blast Breaker", cd = 22,   windup = 0.20, range = 26,  lock = 1.3,
        projectileSpeed = 110, ranged = true, hitsRagdoll = true },
      { key = "b3", slot = 3, name = "Point Blank",   cd = 18.5, windup = 0.05, range = 18,  lock = 1.0,
        chargeSpeed = 55, breaksGuard = true, hitsRagdoll = true, melee = true },
      { key = "b4", slot = 4, name = "Crossfire",     cd = 22,   windup = 0.0,  range = 8,   lock = 1.0,
        counter = true },
    },
    -- Awakening ("Unkillable"). Slot order is a best guess: verify in-game.
    awakened = {
      { key = "a1", slot = 1, name = "Sky High",       cd = 16, windup = 0.30, range = 7,  lock = 1.2, melee = true },
      { key = "a2", slot = 2, name = "Stay Put",       cd = 18, windup = 0.35, range = 10, lock = 1.2,
        melee = true, aoe = true, unblockable = true },
      { key = "a3", slot = 3, name = "Devastation",    cd = 27, windup = 0.45, range = 40, lock = 1.8,
        closeRange = 8, projectileSpeed = 140 },
      { key = "a4", slot = 4, name = "Phantom Frenzy", cd = 17, windup = 0.20, range = 14, lock = 1.5,
        chargeSpeed = 60, unblockable = true, melee = true, iframes = true },
    },
    awakenDuration = 50,
  },
}

-- Default cooldowns assumed for opponents' resources until we learn better.
Brain.ENEMY_CD = { dash = 4.5, side = 2.0, evasive = 20, counter = 15, skill = 8, ranged = 6, grab = 12, beam = 14, ult = 600 }

-- Actions that hurt.
local ATTACK = { m1 = true, skill = true, ranged = true, ult = true, grab = true, beam = true }

-- Tactics the bandit chooses between (per opponent class).
Brain.TACTICS = {
  { name = "rush",        dist = 2.5,  aggr = 1.0,  poke = 0.25 },
  { name = "bait",        dist = 8.5,  aggr = 0.55, poke = 0.55 },
  { name = "zone",        dist = 14,   aggr = 0.75, poke = 1.0  },
  { name = "counterfish", dist = 6.0,  aggr = 0.5,  poke = 0.2  },
}

-- Combo routes. Steps: {"m1"} | {"wait", s} | {"dash", dir} | {"skill", slot, fallbackSlot}
-- M1 steps that can't happen (ragdolled target, string cooldown) are skipped,
-- so every route ends on a skill instead of dead inputs.
Brain.ROUTES = {
  short    = { {"m1"}, {"m1"}, {"m1"}, {"m1"} },
  -- "Twisted" tech: after the 4th M1, wait a beat and front dash to catch them
  -- from below, then extend with a skill while they're still stunned.
  twisted  = { {"m1"}, {"m1"}, {"m1"}, {"m1"}, {"wait", 0.18}, {"dash", "front"}, {"skill", 1, 3} },
  -- Full dump: only when their evasive is down (nothing can break it).
  -- 3 M1s -> Grave Maker loop -> dash catch -> 3 M1s -> Point Blank / Blast Breaker.
  dump     = { {"m1"}, {"m1"}, {"m1"}, {"skill", 1}, {"wait", 0.3}, {"dash", "front"},
               {"m1"}, {"m1"}, {"m1"}, {"skill", 3, 2} },
  -- Guard break: unblockable Grave Maker, dash catch, string, finisher.
  breaker  = { {"skill", 1}, {"wait", 0.3}, {"dash", "front"}, {"m1"}, {"m1"}, {"m1"}, {"skill", 3, 2} },
  awakened = { {"m1"}, {"m1"}, {"m1"}, {"skill", 1, 2}, {"wait", 0.2}, {"skill", 4}, {"skill", 3} },
}

Brain.DEFAULTS = {
  enabled = true, fightMode = true, kit = "UndyingHero", seed = 1337,
  detectRadius = 160, engageRadius = 140,
  aggression = 0.85,       -- 0..1
  reactionTime = 0.07,     -- seconds before reacting to a seen attack (raise to humanize)
  reactChance = 0.96,      -- chance to notice any single attack (humanizer)
  autoBlock = true, autoCounter = true, autoDash = true, autoEvasive = true,
  useSkills = true, useUltimate = true, useTechs = true,
  ultBlind = false,        -- host can't read the ult bar: probe G periodically
  faceTarget = true, cameraLock = true, strafe = true,
  retreatHp = 0.22, targetStickiness = 10, lockFallback = true,
  frontDashCooldown = 4.5, sideDashCooldown = 2.0, evasiveCooldown = 20, ultRetryInterval = 12,
  assumedEnemyReach = 7.0, enemyWalkSpeed = 16, selfWalkSpeed = 16, dashDecay = 6,
  extraLead = 0.0,         -- extra prediction lead (s): Roblox interpolation buffer etc.
  estDps = 9, hitGate = 0.45, banditC = 0.8, episodeLength = 8, minRagdollTime = 0.45,
  enemyWindup = 0.2,       -- typical M1 windup of opponents (trade check)
  tradeCheck = true,       -- never swing into a swing that lands first
  emergencyUlt = true,     -- awaken defensively when hurt or pressured
  safeWindup = false,      -- also refuse slow moves on free targets in reach (too passive)
  -- experimental systems
  expPrediction = true, expHitGate = true, expEnemyModel = true, expAnticipation = true,
  expBandit = true, expDangerField = true, expWallRouting = true, expTTKTargeting = true,
  expMeatShield = true,    -- FFA positioning: the target screens the others' shots
  expUndyingInsurance = true, insuranceHp = 0.45,  -- hold the ult so the revive is live at low HP
}

--------------------------------------------------------------------------------
-- Construction / configuration
--------------------------------------------------------------------------------
function Brain.new(cfg)
  local self = setmetatable({}, Brain)
  self.cfg = {}
  for k, v in pairs(Brain.DEFAULTS) do self.cfg[k] = v end
  if type(cfg) == "table" then
    for k, v in pairs(cfg) do self.cfg[k] = v end
  end
  self.kit = Brain.KITS[self.cfg.kit] or Brain.KITS.UndyingHero
  self.rand = makeRng(self.cfg.seed)
  self:_fixCfg()
  self:reset()
  return self
end

function Brain:reset()
  self.now = 0
  self.ready = {}          -- cooldown key -> time it is ready again
  self.lockUntil = 0       -- our own move animation lock
  self.combo = 0
  self.lastM1 = -100
  self.mem = {}            -- enemy id -> memory (kinematics, cooldowns, habits)
  self.bandit = {}         -- opponent class -> tactic stats
  self.seen = {}           -- threat key -> first-seen record (reaction timer)
  self.gen = 0
  self.dead = {}
  self.targetId = nil
  self.lockedId = nil
  self.blocking = false
  self.blockUntil = 0
  self.blockStart = 0
  self.state = "IDLE"
  self.stateSince = 0
  self.reason = ""
  self.route = nil
  self.baitState = nil
  self.strafeSign = 1
  self.nextStrafeFlip = 0
  self.stuckT = 0
  self.unstickUntil = 0
  self.prevMoveX, self.prevMoveZ = 0, 0
  self.lastSkill = nil
  self.pending = nil
  self.episode = nil
  self.ultTryAt = 0
  self.myLastHp = nil
  self.stats = { m1 = 0, dash = 0, block = 0, counter = 0, skill = 0, ult = 0, evasive = 0,
                 predictedShots = 0, gatedSkips = 0, baits = 0, dumps = 0, anticipations = 0,
                 punishes = 0, routes = 0 }
  self.log = {}
end

-- Clears learned data (enemy models + bandit) but keeps settings.
function Brain:forget()
  self.mem = {}
  self.bandit = {}
  self.episode = nil
end

-- Settings the brain divides by: never let them reach 0 (or NaN).
local CFG_MIN = { dashDecay = 0.05, estDps = 0.5, episodeLength = 0.5 }
function Brain:_fixCfg()
  local c = self.cfg
  for k, lo in pairs(CFG_MIN) do
    local v = tonumber(c[k])
    if not fin(v) then v = Brain.DEFAULTS[k] end
    if v < lo then v = lo end
    c[k] = v
  end
end

function Brain:configure(t)
  if type(t) ~= "table" then return end
  for k, v in pairs(t) do self.cfg[k] = v end
  if t.kit then self.kit = Brain.KITS[t.kit] or self.kit end
  if t.seed then self.rand = makeRng(t.seed) end
  self:_fixCfg()
end

function Brain:lock(id) self.lockedId = id end
function Brain:unlock() self.lockedId = nil end

function Brain:_log(ev, detail)
  local l = self.log
  l[#l + 1] = { t = self.now, ev = ev, detail = detail }
  if #l > 300 then table.remove(l, 1) end
end

function Brain:_setState(it, s, reason)
  if s ~= self.state then
    self.state = s
    self.stateSince = self.now
    self:_log("state", s)
  end
  it.state = s
  it.reason = reason or ""
  self.reason = it.reason
end

--------------------------------------------------------------------------------
-- Our own cooldowns. The host may supply real values in self.cooldowns
-- (remaining seconds by key); otherwise we track them locally.
--------------------------------------------------------------------------------
function Brain:_isReady(key, me)
  local cds = me and me.cooldowns
  if cds and cds[key] ~= nil then return cds[key] <= 0 end
  return self.now >= (self.ready[key] or -HUGE)
end

function Brain:_spend(key, cd) self.ready[key] = self.now + cd end

--------------------------------------------------------------------------------
-- ENEMY MODEL: kinematics, action stream, cooldown inference, habits.
--------------------------------------------------------------------------------
function Brain:_memFor(o, now)
  local m = self.mem[o.id]
  if not m then
    m = {
      id = o.id, class = o.class or o.name or "enemy", firstSeen = now, lastSeen = now,
      px = o.pos.x, pz = o.pos.z, vx = 0, vz = 0, ax = 0, az = 0, var = 1.0, lastT = now,
      dash = nil, cd = {}, uses = {}, act = nil, actT = now, prev1 = "none", prev2 = "none",
      ngram = {}, beats = {}, lastActionEnd = -100, lastEndedAct = nil,
      wasRagdolled = false, ragStart = -100, hasCounter = false,
      dmgToMe = 0, lastHitMeT = -100, blockTime = 0, blockStart = nil,
    }
    self.mem[o.id] = m
  end
  return m
end

function Brain:_onEnemyAction(m, a, now)
  -- order-2 n-gram over their action stream
  local ctx = m.prev2 .. ">" .. m.prev1
  local row = m.ngram[ctx]
  if not row then
    row = { _n = 0 }
    m.ngram[ctx] = row
  end
  row[a] = (row[a] or 0) + 1
  row._n = row._n + 1
  m.prev2 = m.prev1
  m.prev1 = a
  -- attack rhythm
  if ATTACK[a] then
    local b = m.beats
    b[#b + 1] = now
    if #b > 6 then table.remove(b, 1) end
  end
  -- cooldown inference: assume a default, learn from the fastest observed reuse
  local u = m.uses[a]
  if not u then
    u = { n = 0, last = -HUGE, minGap = HUGE }
    m.uses[a] = u
  end
  if u.n > 0 then
    local gap = now - u.last
    if gap > 0.3 and gap < u.minGap then u.minGap = gap end
  end
  u.n = u.n + 1
  u.last = now
  local base = Brain.ENEMY_CD[a]
  if base then
    local est = base
    if u.minGap < est then est = u.minGap end
    m.cd[a] = now + est
  end
  if a == "counter" then m.hasCounter = true end
  if a == "evasive" then self:_log("enemy_evasive", tostring(m.class)) end
end

function Brain:_observe(o, m, now)
  local dt = now - m.lastT
  local vx, vz
  if o.vel then
    vx, vz = o.vel.x, o.vel.z
  elseif dt > 1e-3 then
    vx, vz = (o.pos.x - m.px) / dt, (o.pos.z - m.pz) / dt
  else
    vx, vz = m.vx, m.vz
  end
  if dt > 1e-3 and dt < 0.5 then
    local ax, az = (vx - m.vx) / dt, (vz - m.vz) / dt
    local al = hyp(ax, az)
    if al > 400 then ax, az = ax / al * 400, az / al * 400 end
    local k = clamp(dt * 8, 0, 1)
    m.ax = lerp(m.ax, ax, k)
    m.az = lerp(m.az, az, k)
    -- how wrong was constant-velocity extrapolation? -> uncertainty
    local ex = o.pos.x - (m.px + m.vx * dt)
    local ez = o.pos.z - (m.pz + m.vz * dt)
    m.var = lerp(m.var, hyp(ex, ez) / dt, clamp(dt * 4, 0, 1))
  end
  -- dash detection from a speed spike
  local speed = hyp(vx, vz)
  local newDash = false
  if speed > self.cfg.enemyWalkSpeed * 1.9 and not o.ragdolled then
    if not m.dash or now - m.dash.t0 > 0.5 then
      m.dash = { t0 = now, v0 = speed }
      newDash = true
    end
  elseif m.dash and now - m.dash.t0 > 0.45 then
    m.dash = nil
  end
  m.px, m.pz, m.vx, m.vz = o.pos.x, o.pos.z, vx, vz
  m.lastT, m.lastSeen = now, now

  -- action stream ("animation reading")
  local a = o.action
  if a == nil and o.countering then a = "counter" end
  if a == nil and o.blocking then a = "block" end
  if o.ragdolled and not m.wasRagdolled then m.ragStart = now end
  if a == nil and m.wasRagdolled and not o.ragdolled and now - m.ragStart < self.cfg.minRagdollTime then
    a = "evasive"   -- got up far too fast: they used their evasive
  end
  if a == nil and newDash then a = "dash" end
  m.wasRagdolled = o.ragdolled and true or false
  if a ~= m.act then
    if m.act ~= nil then
      m.lastActionEnd = now
      m.lastEndedAct = m.act
      if m.act == "block" and m.blockStart then m.blockTime = m.blockTime + (now - m.blockStart) end
    end
    if a ~= nil then
      self:_onEnemyAction(m, a, now)
      if a == "block" then m.blockStart = now end
    end
    m.act = a
    m.actT = now
  end
end

-- Is the enemy's resource `a` (dash / evasive / counter ...) probably available?
function Brain:_up(m, a)
  if not self.cfg.expEnemyModel then return true end
  local t = m.cd[a]
  return t == nil or self.now >= t
end

--------------------------------------------------------------------------------
-- PING-COMPENSATED PREDICTION
-- lead = ping (we see them RTT/2 late and our input lands RTT/2 later)
--        + move windup + travel time. Returns predicted x, z and sigma.
--------------------------------------------------------------------------------
function Brain:_predict(o, m, lead)
  local x, z = o.pos.x, o.pos.z
  if not self.cfg.expPrediction or not m or lead <= 0 then return x, z, 0.8 end
  lead = clamp(lead, 0, 0.9)
  local vx, vz = m.vx, m.vz
  local sigma = 0.5 + m.var * lead * 0.5
  if o.ragdolled or o.stunned then
    local k = 10
    if o.ragdolled then k = 3 end
    local f = (1 - exp(-k * lead)) / k
    return x + vx * f, z + vz * f, sigma * 0.6
  end
  if m.dash then
    -- dashes decay roughly exponentially: integrate v0 * e^(-kt)
    local k = self.cfg.dashDecay
    local f = (1 - exp(-k * lead)) / k
    return x + vx * f, z + vz * f, sigma + 0.8
  end
  local dx = vx * lead + 0.5 * m.ax * lead * lead
  local dz = vz * lead + 0.5 * m.az * lead * lead
  local cap = math.max(hyp(vx, vz), self.cfg.enemyWalkSpeed * 1.15) * lead
  local dl = hyp(dx, dz)
  if dl > cap and dl > 0 then
    dx, dz = dx / dl * cap, dz / dl * cap
  end
  return x + dx, z + dz, sigma
end

-- Projectile / charge intercept: iterate t = base + distance(t) / speed.
function Brain:_intercept(o, m, me, base, speed, offset)
  local t = base
  local px, pz, s = o.pos.x, o.pos.z, 0.8
  for _ = 1, 4 do
    px, pz, s = self:_predict(o, m, t)
    local d = hyp(px - me.pos.x, pz - me.pos.z) - (offset or 0)
    if d < 0 then d = 0 end
    t = base + d / speed
  end
  return px, pz, s, t
end

-- P(hit) for a move with reach `range` aimed at the predicted point.
function Brain:_pHit(me, px, pz, sigma, range)
  local d = hyp(px - me.pos.x, pz - me.pos.z)
  return phi((range + 1.0 - d) / math.max(sigma, 0.2))
end

-- Trade check: returns the foe whose visible melee windup will connect before
-- an M1 we press now could (their start was ~half a ping before we saw it).
function Brain:_fasterSwing(foes, now, lat)
  local ours = lat * 0.5 + self.kit.m1Windup
  for i = 1, #foes do
    local o = foes[i]
    if o.attacking and not o.ragdolled and not o.stunned and o._facing > 0.25 then
      local kind = normKind(o.attackKind)
      if (kind == "melee" or kind == "ult") and o._d <= (o.attackRange or self.cfg.assumedEnemyReach) + 1.5 then
        local seen = now - (o._m.actT or now)
        local theirs = self.cfg.enemyWindup - seen - lat * 0.5
        if theirs > -0.05 and ours >= theirs - 0.02 then return o end
      end
    end
  end
  return nil
end

-- Wake-up guard: hold block while stunned/ragdolled so the guard is already up
-- on the first frame we can act again (the follow-up string hits a block).
function Brain:_wakeGuard(it, foes, now)
  if not self.cfg.autoBlock then self.blocking = false; return end
  local close = false
  for i = 1, #foes do
    if foes[i]._d < 10 and not foes[i].ragdolled then close = true; break end
  end
  if not close then self.blocking = false; return end
  it.block = true
  if not self.blocking then
    self.blocking = true
    self.blockStart = now
  end
  self.blockUntil = now + 0.3
end

-- Move confirmation: a key press only counts once our own character is seen
-- moving. If the press was eaten (stunned when it arrived, lag, server-side
-- cooldown) we refund the cooldown and drop the animation lock instead of
-- standing still for a whole move's worth of time. Needs a host that reports
-- me.busy (busyKnown = true).
function Brain:_confirmPending(me, now, lat)
  local p = self.pending
  if not p then return end
  if not me.busyKnown then self.pending = nil; return end
  local started
  if me.actionAt then started = me.actionAt >= p.t - 0.02 else started = me.busy end
  if started then
    self.pending = nil
    return
  end
  local disabled = (me.stunned or me.ragdolled) and now - p.t > 0.02
  if disabled or now - p.t > lat + 0.22 then
    if p.kind == "m1" then
      -- the swing never happened: rewind the string and the route step
      self.combo = p.combo
      self.ready.m1string = p.prevString
      self.lastM1 = p.prevLast
      if self.route and self.route == p.route and p.routeI then self.route.i = p.routeI end
    else
      self.ready[p.key] = p.prevReady
    end
    if self.lockUntil > now then self.lockUntil = now end
    self.pending = nil
    self.stats.dropped = (self.stats.dropped or 0) + 1
    self:_log("dropped", p.name)
  end
end

function Brain:_latency(snap)
  local p = tonumber(snap.ping) or 0
  if p > 2 then p = p / 1000 end      -- tolerate milliseconds
  return clamp(p, 0, 1)
end

--------------------------------------------------------------------------------
-- ANTICIPATION: P(next action is an attack) from the n-gram, and when the
-- next beat of their attack rhythm is due.
--------------------------------------------------------------------------------
function Brain:_anticipate(m)
  local pAtk, beat = 0.5, nil
  local row = m.ngram[m.prev2 .. ">" .. m.prev1]
  if row and row._n >= 3 then
    local atk = 0
    for k, c in pairs(row) do
      if k ~= "_n" and ATTACK[k] then atk = atk + c end
    end
    pAtk = (atk + 1) / (row._n + 2)
  end
  local b = m.beats
  if #b >= 3 then
    local sum, n = 0, 0
    for i = 2, #b do
      local g = b[i] - b[i - 1]
      if g < 1.2 then
        sum = sum + g
        n = n + 1
      end
    end
    if n >= 2 then beat = b[#b] + sum / n end
  end
  return pAtk, beat
end

--------------------------------------------------------------------------------
-- PERCEPTION
--------------------------------------------------------------------------------
function Brain:_perceive(snap, me, now)
  local list = snap.others or {}
  local foes, friends = {}, {}
  local mx, mz = me.pos.x, me.pos.z
  for i = 1, #list do
    local o = list[i]
    if o and o.pos and o.id ~= nil and fin(o.pos.x) and fin(o.pos.z) then
      -- odd numbers from the game (NaN / infinite health, a broken velocity)
      -- would poison every score they touch: replace them with sane values
      if type(o.pos.y) ~= "number" or not fin(o.pos.y) then o.pos.y = me.pos.y or 0 end
      if o.hp ~= nil and not fin(o.hp) then o.hp = 100 end
      if o.maxHp ~= nil and not fin(o.maxHp) then o.maxHp = 100 end
      if o.vel and not (fin(o.vel.x) and fin(o.vel.z)) then o.vel = nil end
      if o.look and not (fin(o.look.x) and fin(o.look.z)) then o.look = nil end
      if o.attackRange ~= nil and not fin(o.attackRange) then o.attackRange = nil end
      if o.friendly then
        -- marked as a friend: never a target, never a threat, never in the way of a hit
        if not o.dead then friends[#friends + 1] = o end
      elseif o.dead then
        self.dead[o.id] = now
      else
        local ux, uz, d = unit(o.pos.x - mx, o.pos.z - mz)
        o._d, o._ux, o._uz = d, ux, uz
        local f = 0
        if o.look then f = -(o.look.x * ux + o.look.z * uz) end
        o._facing = f
        if d <= self.cfg.detectRadius then
          local m = self:_memFor(o, now)
          self:_observe(o, m, now)
          o._m = m
          foes[#foes + 1] = o
        end
      end
    end
  end
  table.sort(foes, function(a, b) return a._d < b._d end)
  self.friends = friends
  -- forget enemies not seen for a minute, and old deaths
  for id, m in pairs(self.mem) do
    if now - m.lastSeen > 60 then self.mem[id] = nil end
  end
  for id, t in pairs(self.dead) do
    if now - t > 60 then self.dead[id] = nil end
  end
  return foes
end

function Brain:_trackDamage(me, foes, now)
  for i = 1, #foes do
    local m = foes[i]._m
    m.dmgToMe = m.dmgToMe * 0.995
  end
  if self.myLastHp and me.hp and me.hp < self.myLastHp then
    local loss = self.myLastHp - me.hp
    local culprit = nil
    for i = 1, #foes do
      local o = foes[i]
      if o._d < 14 and o.attacking and o._facing > 0.2 then culprit = o; break end
    end
    if not culprit then culprit = foes[1] end
    if culprit then
      culprit._m.dmgToMe = culprit._m.dmgToMe + loss
      culprit._m.lastHitMeT = now
    end
  end
  self.myLastHp = me.hp
end

--------------------------------------------------------------------------------
-- THREATS (with human-like reaction time)
--------------------------------------------------------------------------------
function Brain:_noticed(key, now)
  local s = self.seen[key]
  if not s then
    s = { t = now, notice = self.rand() < self.cfg.reactChance }
    self.seen[key] = s
  end
  s.gen = self.gen
  return s.notice and (now - s.t) >= self.cfg.reactionTime
end

function Brain:_threat(foes, projectiles, me, now)
  local cfg = self.cfg
  self.gen = self.gen + 1
  local best, bestScore = nil, -HUGE
  for i = 1, #foes do
    local o = foes[i]
    if o.attacking and not o.ragdolled and not o.stunned then
      local reach = tonumber(o.attackRange) or cfg.assumedEnemyReach
      local kind = normKind(o.attackKind)
      local ranged = (kind == "ranged" or kind == "beam")
      local inZone
      if ranged then
        inZone = o._d <= reach and o._facing > 0.8
      else
        inZone = o._d <= reach + 2.0 and o._facing > 0.25
      end
      if inZone and self:_noticed("a" .. tostring(o.id), now) then
        local score = (reach + 3 - o._d) + o._facing * 2
        if kind == "ult" or kind == "beam" then score = score + 6 end
        if kind == "grab" then score = score + 3 end
        if score > bestScore then
          bestScore = score
          local k = kind
          if ranged then k = "ranged" end
          best = { kind = k, src = o, d = o._d }
        end
      end
    end
  end
  local plist = projectiles or {}
  for i = 1, #plist do
    local p = plist[i]
    if p and p.pos and p.vel then
      local rx, rz = me.pos.x - p.pos.x, me.pos.z - p.pos.z
      local vx, vz = p.vel.x, p.vel.z
      local vv = vx * vx + vz * vz
      if vv > 4 then
        local tca = (rx * vx + rz * vz) / vv
        if tca > 0 and tca < 0.9 then
          local cx, cz = rx - vx * tca, rz - vz * tca
          if hyp(cx, cz) < (p.radius or 1) + 2.2 and self:_noticed("p" .. tostring(p.id or i), now) then
            local score = 9 - tca * 5
            if score > bestScore then
              bestScore = score
              best = { kind = "projectile", src = p, eta = tca, ox = cx, oz = cz }
            end
          end
        end
      end
    end
  end
  for k, s in pairs(self.seen) do
    if s.gen ~= self.gen then self.seen[k] = nil end
  end
  return best
end

--------------------------------------------------------------------------------
-- TARGETING
--------------------------------------------------------------------------------
function Brain:_pickTarget(foes)
  local cfg = self.cfg
  local best, bestScore = nil, HUGE
  for i = 1, #foes do
    local o = foes[i]
    if o.targetable ~= false and o._d <= cfg.engageRadius then
      if self.lockedId ~= nil and o.id == self.lockedId then return o end
      local s
      if cfg.expTTKTargeting then
        local hp = o.hp or 100
        local ttk = hp / cfg.estDps + o._d / 22
        local threat = 1 + clamp(o._m.dmgToMe / 20, 0, 2)
        if o.attacking and o._facing > 0.3 then threat = threat + 1.5 end
        if o._d < 10 then threat = threat + 0.5 end
        if o._d < 6 then threat = threat + 1.0 end
        -- engagement: who is actually fighting me right now
        if self.now - (o._m.lastHitMeT or -100) < 2.5 then threat = threat + 1.5 end
        local closing = -(o._m.vx * o._ux + o._m.vz * o._uz)   -- + = coming at me
        if closing > 4 then threat = threat + 0.8 elseif closing < -4 and o._d > 8 then threat = threat * 0.7 end
        s = ttk / threat
        if o.id == self.targetId then s = s * 0.6 end
        if o.ragdolled then s = s * 1.15 end
      else
        s = o._d
        if o.hp and o.maxHp and o.maxHp > 0 then s = s - (1 - o.hp / o.maxHp) * 12 end
        if o.id == self.targetId then s = s - cfg.targetStickiness end
      end
      if s < bestScore then
        bestScore = s
        best = o
      end
    end
  end
  if self.lockedId ~= nil and not cfg.lockFallback then return nil end
  return best
end

--------------------------------------------------------------------------------
-- TACTIC BANDIT (UCB1 per opponent class)
--------------------------------------------------------------------------------
function Brain:_chooseTactic(o)
  local key = tostring(o.class or o.name or o.id)
  local b = self.bandit[key]
  if not b then
    b = { N = 0 }
    for i = 1, #Brain.TACTICS do b[i] = { n = 0, r = 0 } end
    self.bandit[key] = b
  end
  if not self.cfg.expBandit then return key, 1 end
  local bestI, bestV = 1, -HUGE
  for i = 1, #Brain.TACTICS do
    local s = b[i]
    local v
    if s.n == 0 then
      v = 1e9 - i
    else
      v = s.r / s.n + self.cfg.banditC * sqrt(log(b.N + 1) / s.n)
    end
    if v > bestV then
      bestV = v
      bestI = i
    end
  end
  return key, bestI
end

-- Scores the running tactic episode and feeds the result to the bandit.
-- died = we were killed during it: the worst result, whatever we dealt.
function Brain:_closeEpisode(myHpNow, died)
  local ep = self.episode
  if not ep then return nil end
  self.episode = nil
  local themLost = ep.hp0 - ep.lastHp
  local meLost = ep.myHp0 - (myHpNow or ep.myHp0)
  if died and meLost < ep.myHp0 then meLost = ep.myHp0 end
  local r = (themLost - meLost * 1.2) / 25
  local diedAt = self.dead[ep.id]
  if (diedAt and diedAt >= ep.t0) or ep.lastHp <= 0.5 then r = r + 0.5 end
  if died then r = r - 0.5 end
  if not fin(r) then r = 0 end
  r = clamp(r, -1, 1)
  local b = self.bandit[ep.key]
  if b and b[ep.i] then
    local s = b[ep.i]
    s.n = s.n + 1
    s.r = s.r + r
    b.N = b.N + 1
  end
  self:_log("tactic", ep.key .. ":" .. Brain.TACTICS[ep.i].name .. string.format(" r=%.2f", r))
  return r
end

function Brain:_episode(tgt, me, now)
  local ep = self.episode
  if ep and ((not tgt) or tgt.id ~= ep.id or now - ep.t0 > self.cfg.episodeLength) then
    self:_closeEpisode(me.hp, false)
    ep = nil
  end
  if not ep and tgt then
    local key, i = self:_chooseTactic(tgt)
    ep = { id = tgt.id, key = key, i = i, t0 = now, hp0 = tgt.hp or 100, lastHp = tgt.hp or 100, myHp0 = me.hp or 100 }
    self.episode = ep
  end
  if ep and tgt then ep.lastHp = tgt.hp or ep.lastHp end
  if ep then return Brain.TACTICS[ep.i] end
  return Brain.TACTICS[1]
end

--------------------------------------------------------------------------------
-- Helpers for actions
--------------------------------------------------------------------------------
local function newIntent()
  return {
    move = { x = 0, z = 0 }, sprint = false, jump = false,
    face = false, camLock = false,
    m1 = false, block = false, ult = false, evasive = false,
    state = "IDLE", reason = "", tactic = "", threat = "",
  }
end

-- World direction -> "front" | "back" | "left" | "right" relative to facing.
-- Right vector convention (Roblox & three.js): right = (-fz, fx).
local function relDir(fx, fz, wx, wz)
  local fwd = fx * wx + fz * wz
  local right = -fz * wx + fx * wz
  if abs(fwd) >= abs(right) then
    if fwd >= 0 then return "front" end
    return "back"
  end
  if right >= 0 then return "right" end
  return "left"
end

function Brain:_facing(it, me)
  if it.lookAt then
    local fx, fz = unit(it.lookAt.x - me.pos.x, it.lookAt.z - me.pos.z)
    if fx ~= 0 or fz ~= 0 then return fx, fz end
  end
  if me.look then return me.look.x, me.look.z end
  return 0, -1
end

function Brain:_canM1(now)
  if self._friendM1 then return false end   -- a friend is in the swing
  return now - self.lastM1 >= self.kit.m1Interval and now >= (self.ready.m1string or 0)
end

--------------------------------------------------------------------------------
-- FRIENDS: never hit someone the user marked as a friend
--------------------------------------------------------------------------------
function Brain:_friendNear(me, r)
  local fr = self.friends
  if not fr or not me or not me.pos then return false end
  for i = 1, #fr do
    if hyp(fr[i].pos.x - me.pos.x, fr[i].pos.z - me.pos.z) < r then return true end
  end
  return false
end

-- True when a friend stands where a move would land: in the lane toward the
-- aim point (reach plus a margin, `width` to either side) or within `splash`
-- of the aim point (area moves, knockback into them).
function Brain:_friendInWay(me, reach, ax, az, width, splash)
  local fr = self.friends
  if not fr or #fr == 0 or not me or not me.pos then return false end
  local mx, mz = me.pos.x, me.pos.z
  if ax == nil then
    local t = self._tgt
    if t and t.pos then ax, az = t.pos.x, t.pos.z
    elseif me.look then ax, az = mx + me.look.x * reach, mz + me.look.z * reach
    else return self:_friendNear(me, reach + 1.5) end
  end
  local dx, dz, dl = unit(ax - mx, az - mz)
  if dl < 0.1 then return self:_friendNear(me, reach + 1.5) end
  width = width or 4
  splash = splash or 6
  for i = 1, #fr do
    local p = fr[i].pos
    local rx, rz = p.x - mx, p.z - mz
    local along = rx * dx + rz * dz
    local perp = abs(rz * dx - rx * dz)
    if along > -1.5 and along < reach + 1.5 and perp < width then return true end
    if hyp(p.x - ax, p.z - az) < splash then return true end
  end
  return false
end

function Brain:_m1(it, now)
  if now - self.lastM1 > self.kit.comboReset then self.combo = 0 end
  local p = { kind = "m1", t = now, name = "M1", combo = self.combo, prevString = self.ready.m1string or 0,
              prevLast = self.lastM1, route = self.route, routeI = self.route and self.route.i }
  self.pending = p
  it.m1 = true
  self.lastM1 = now
  self.combo = self.combo + 1
  if self.combo >= (self.kit.comboLength or 4) then
    -- the string is done: M1 is on cooldown until the lockout ends
    self.combo = 0
    self.ready.m1string = now + (self.lat or 0) * 0.5 + (self.kit.finisherTime or 0.45)
                          + (self.kit.stringCooldown or 1.0) + 0.03
  end
  -- stay "busy" until a snapshot can show whether the swing started
  self.lockUntil = now + math.max(0.08, (self.lat or 0) + 0.05)
  self.stats.m1 = self.stats.m1 + 1
end

function Brain:_dash(it, dir, key, cd)
  it.dash = dir
  self:_spend(key, cd)
  self.lockUntil = self.now + math.max(0.22, (self.lat or 0) + 0.05)
  self.stats.dash = self.stats.dash + 1
end

-- Commit safety: a slow move is only thrown when it can't be beaten by a
-- quick swing during its windup, and a blockable one never into a raised guard.
function Brain:_safeCommit(mv, tgt)
  if not self.cfg.tradeCheck or not tgt or mv.counter or mv.iframes then return true end
  if tgt.stunned or tgt.ragdolled then return true end
  if tgt.blocking and not (mv.unblockable or mv.breaksGuard) then return false end
  if self.cfg.safeWindup and (mv.windup or 0) >= 0.15 and tgt._d ~= nil and tgt._d <= 7.5 and not tgt.recovering then return false end
  return true
end

function Brain:_useSkill(it, me, slot, moves, aimX, aimZ, why, force)
  local mv = moves[slot]
  if not force and not self:_safeCommit(mv, self._tgt) then
    self.stats.unsafeSkips = (self.stats.unsafeSkips or 0) + 1
    return false
  end
  if self:_friendInWay(me, mv.range or 8, aimX, aimZ) then
    self.stats.friendHolds = (self.stats.friendHolds or 0) + 1
    return false
  end
  it.skill = slot
  self.pending = { kind = "skill", key = mv.key, t = self.now, prevReady = self.ready[mv.key] or 0, name = mv.name }
  self:_spend(mv.key, mv.cd)
  self.lockUntil = self.now + mv.lock
  self.lastSkill = { slot = slot, key = mv.key, t = self.now }
  self.stats.skill = self.stats.skill + 1
  if aimX then
    it.lookAt = { x = aimX, y = (it.lookAt and it.lookAt.y) or me.pos.y, z = aimZ }
    self.stats.predictedShots = self.stats.predictedShots + 1
  end
  self:_log("skill", mv.name .. (why and (" (" .. why .. ")") or ""))
  return true
end

-- Gate a committal move on hit probability (experimental). Returns ok, x, z, p.
function Brain:_gate(me, tgt, mv, lat)
  local m = tgt._m
  local base = lat + self.cfg.extraLead + (mv.windup or 0)
  local px, pz, s
  if mv.projectileSpeed then
    px, pz, s = self:_intercept(tgt, m, me, base, mv.projectileSpeed, 0)
  elseif mv.chargeSpeed then
    px, pz, s = self:_intercept(tgt, m, me, base, mv.chargeSpeed, 3)
  else
    px, pz, s = self:_predict(tgt, m, base)
  end
  local p
  if mv.projectileSpeed then
    p = phi(2.2 / math.max(s, 0.2)) * phi((mv.range - hyp(px - me.pos.x, pz - me.pos.z)) / math.max(s, 0.2))
  else
    p = self:_pHit(me, px, pz, s, mv.range)
  end
  self.lastPHit = p
  if not self.cfg.expHitGate then return true, px, pz, p end
  if p < self.cfg.hitGate then
    self.stats.gatedSkips = self.stats.gatedSkips + 1
    return false, px, pz, p
  end
  return true, px, pz, p
end

function Brain:_ultReady(me, now)
  if not self:_isReady("ult", me) then return false end
  if me.ult ~= nil then return me.ult >= 100 end
  if self.cfg.ultBlind then return now >= self.ultTryAt end
  return false
end

--------------------------------------------------------------------------------
-- COMBO ROUTES
--------------------------------------------------------------------------------
-- Picks the combo route that its cooldowns can actually finish. A route whose
-- extenders are all on cooldown degrades to a full 4-hit string (knockback)
-- instead of 3 M1s and a pause the enemy can punish.
function Brain:_routeFor(me, evasiveUp)
  local cfg, kit = self.cfg, self.kit
  local function rdy(list, i)
    local mv = list[i]
    return mv ~= nil and cfg.useSkills and self:_isReady(mv.key, me)
  end
  if me.awakened then
    if rdy(kit.awakened, 1) or rdy(kit.awakened, 2) then return "awakened" end
    return "short"
  end
  if cfg.expEnemyModel and not evasiveUp and rdy(kit.moves, 1) then return "dump" end
  if cfg.useTechs and self:_isReady("front", me) and (rdy(kit.moves, 1) or rdy(kit.moves, 3)) then return "twisted" end
  return "short"
end

function Brain:_startRoute(name, tgt, now)
  self.route = { name = name, steps = Brain.ROUTES[name], i = 1, t = now, id = tgt.id, stepT = now }
  self.stats.routes = self.stats.routes + 1
  if name == "dump" then self.stats.dumps = self.stats.dumps + 1 end
  self:_log("route", name)
end

-- returns "abort" when the route can't continue, else "busy"
function Brain:_runRoute(it, me, tgt, moves, free, now, lat)
  local r = self.route
  local cfg, kit = self.cfg, self.kit
  if not r then return "abort" end
  if tgt.id ~= r.id or now - r.t > 9 or (tgt._d > 14 and not tgt.ragdolled) or r.i > #r.steps
     or now - r.stepT > 1.6 then
    self.route = nil
    return "abort"
  end
  it._desired = 2.2
  self:_setState(it, "COMBO", r.name .. " " .. r.i .. "/" .. #r.steps)
  if not free then return "busy" end
  local st = r.steps[r.i]
  local kind = st[1]
  if kind == "wait" then
    if now - r.stepT >= st[2] then
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "m1" then
    if tgt.blocking and not tgt.stunned and not tgt.ragdolled then
      -- they got their guard up mid-route: stop feeding the block
      self.route = nil
      return "abort"
    end
    if tgt.ragdolled then
      -- M1s can't touch a ragdolled body: skip to the next extender
      while r.steps[r.i] and r.steps[r.i][1] == "m1" do r.i = r.i + 1 end
      r.stepT = now
    elseif now < (self.ready.m1string or 0) then
      -- string cooldown: jump to the next extender
      while r.steps[r.i] and r.steps[r.i][1] == "m1" do r.i = r.i + 1 end
      r.stepT = now
    elseif tgt._d <= kit.m1Range + 0.8 and self:_canM1(now) then
      self:_m1(it, now)
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "dash" then
    if cfg.autoDash and self:_isReady("front", me) then
      local px, pz = self:_predict(tgt, tgt._m, lat + 0.1)
      it.lookAt = { x = px, y = tgt.pos.y, z = pz }
      self:_dash(it, st[2], "front", cfg.frontDashCooldown)
    end
    r.i = r.i + 1
    r.stepT = now
  elseif kind == "skill" then
    -- a route skill is an extender: only throw it into a combo (stunned / downed /
    -- in endlag), an unblockable into a guard, or a move with its own i-frames
    local open = tgt.stunned or tgt.ragdolled or tgt.recovering
    local slot = nil
    for j = 2, #st do
      local mv = moves[st[j]]
      if not slot and mv and cfg.useSkills and self:_isReady(mv.key, me) and tgt._d <= mv.range + 1
         and (open or mv.iframes or (tgt.blocking and (mv.unblockable or mv.breaksGuard)) or not cfg.tradeCheck) then
        slot = st[j]
      end
    end
    if slot then
      local mv = moves[slot]
      local px, pz = self:_predict(tgt, tgt._m, lat + (mv.windup or 0))
      self:_useSkill(it, me, slot, moves, px, pz, r.name)
    end
    r.i = r.i + 1
    r.stepT = now
  end
  return "busy"
end

--------------------------------------------------------------------------------
-- DEFENSE: counter / block / evade / anticipation
--------------------------------------------------------------------------------
function Brain:_defend(it, me, foes, threat, free, now, lat)
  local cfg, kit = self.cfg, self.kit
  -- anticipation: pre-block the next beat of an attack rhythm
  if not threat and cfg.expAnticipation and cfg.autoBlock and (free or self.blocking) then
    for i = 1, #foes do
      local o = foes[i]
      if o._d < 9 and not o.attacking and not o.ragdolled and not o.stunned and o._facing > 0.3 then
        local pAtk, beat = self:_anticipate(o._m)
        if beat and pAtk >= 0.6 then
          local dtb = beat - (now + lat * 0.5)
          if dtb > -0.08 and dtb < 0.16 then
            threat = { kind = "anticipated", src = o, d = o._d }
            self.stats.anticipations = self.stats.anticipations + 1
            break
          end
        end
      end
    end
  end
  if not threat then
    if self.blocking and now < self.blockUntil then
      it.block = true
      self:_setState(it, "BLOCK", "holding guard")
      return true
    end
    self.blocking = false
    return false
  end
  it.threat = threat.kind
  local fx, fz = self:_facing(it, me)

  -- projectiles / beams: get out of the lane
  if threat.kind == "projectile" or threat.kind == "ranged" then
    if cfg.autoDash and free and self:_isReady("side", me) then
      local wx, wz = 0, 0
      local src = threat.src
      if threat.kind == "projectile" and threat.ox and threat.oz then
        wx, wz = unit(threat.ox, threat.oz)
      elseif src and src._ux and src._uz then
        wx, wz = -src._uz * self.strafeSign, src._ux * self.strafeSign
      end
      if wx == 0 and wz == 0 then wx, wz = -fz * self.strafeSign, fx * self.strafeSign end
      local d = relDir(fx, fz, wx, wz)
      if d == "front" or d == "back" then
        if self.strafeSign > 0 then d = "right" else d = "left" end
      end
      self:_dash(it, d, "side", cfg.sideDashCooldown)
      self:_setState(it, "EVADE", "side dash out of a " .. threat.kind)
      return true
    end
    if cfg.autoBlock then
      it.block = true
      if not self.blocking then
        self.blocking = true
        self.blockStart = now
        self.stats.block = self.stats.block + 1
      end
      self.blockUntil = now + 0.2
      self:_setState(it, "BLOCK", "blocking a " .. threat.kind)
      return true
    end
    return false
  end

  -- grabs ignore block: leave
  if threat.kind == "grab" then
    if cfg.autoDash and free and self:_isReady("side", me) then
      local d = "left"
      if self.strafeSign > 0 then d = "right" end
      self:_dash(it, d, "side", cfg.sideDashCooldown)
      self:_setState(it, "EVADE", "dodging a grab")
      return true
    end
    it._flee = threat.src
    self:_setState(it, "EVADE", "backing off a grab")
    return true
  end

  -- melee / ult / anticipated: counter if we can, else hold block
  local counterMove = kit.moves[4]
  if threat.kind ~= "anticipated" and threat.kind ~= "ult" and cfg.autoCounter and cfg.useSkills
     and free and not me.awakened and counterMove and counterMove.counter
     and self:_isReady(counterMove.key, me) then
    self:_useSkill(it, me, 4, kit.moves, nil, nil, "counter")
    self.stats.counter = self.stats.counter + 1
    self.blocking = false
    self:_setState(it, "COUNTER", counterMove.name .. " vs " .. tostring(threat.src.name or "attack"))
    return true
  end
  if cfg.autoBlock and (free or self.blocking) then
    -- turtle breaker: swarmed for too long -> clear space with an AoE
    if self.blocking and now - self.blockStart > 1.6 and free then
      local near = 0
      for i = 1, #foes do if foes[i]._d < 7 then near = near + 1 end end
      local gm = kit.moves[1]
      if near >= 1 and cfg.useSkills and not me.awakened and self:_isReady(gm.key, me) then
        self.blocking = false
        self:_useSkill(it, me, 1, kit.moves, nil, nil, "breakout", true)
        self:_setState(it, "BREAKOUT", "AoE out of a long block")
        return true
      end
      if cfg.autoDash and self:_isReady("side", me) then
        self.blocking = false
        local d = "left"
        if self.strafeSign > 0 then d = "right" end
        self:_dash(it, d, "side", cfg.sideDashCooldown)
        self:_setState(it, "EVADE", "dash out of a long block")
        return true
      end
    end
    it.block = true
    if not self.blocking then
      self.blocking = true
      self.blockStart = now
      self.stats.block = self.stats.block + 1
    end
    self.blockUntil = now + 0.22
    self.route = nil
    local why = "blocking " .. threat.kind
    if threat.kind == "anticipated" then why = "pre-blocking their rhythm" end
    self:_setState(it, "BLOCK", why)
    return true
  end
  if cfg.autoDash and free and self:_isReady("side", me) then
    local d = "left"
    if self.strafeSign > 0 then d = "right" end
    self:_dash(it, d, "side", cfg.sideDashCooldown)
    self:_setState(it, "EVADE", "side dash away from " .. threat.kind)
    return true
  end
  return false
end

--------------------------------------------------------------------------------
-- OFFENSE (combat state machine)
--------------------------------------------------------------------------------
function Brain:_kite(it, me, tgt, free, now, lat)
  local cfg = self.cfg
  local d = tgt._d
  it._desired = 18
  it.sprint = d < 14
  if free and cfg.useSkills then
    local mv = self.kit.moves[2]
    if d >= 7 and d <= mv.range and not tgt.blocking and self:_isReady(mv.key, me) then
      local ok, px, pz = self:_gate(me, tgt, mv, lat)
      if ok then self:_useSkill(it, me, 2, self.kit.moves, px, pz, "kite poke") end
    end
  end
  if free and not it.skill and d < 6 and cfg.autoDash and self:_isReady("front", me) then
    self:_dash(it, "back", "front", cfg.frontDashCooldown)
  end
  self:_setState(it, "KITE", "low HP: spacing and poking")
end

function Brain:_bait(it, me, tgt, free, now, lat)
  local cfg = self.cfg
  local b = self.baitState
  if not b or b.id ~= tgt.id or now - b.t > 2.4 then
    b = { id = tgt.id, t = now }
    self.baitState = b
    self.stats.baits = self.stats.baits + 1
    self:_log("bait", tostring(tgt.name))
  end
  local el = now - b.t
  if el < 0.45 then it._desired = 5.0 else it._desired = 9.5 end
  if free and el >= 0.4 and el < 0.7 and cfg.autoDash and self:_isReady("side", me) then
    local d = "left"
    if self.strafeSign > 0 then d = "right" end
    self:_dash(it, d, "side", cfg.sideDashCooldown)
  end
  -- projectiles can't be countered: poke while they sit on it
  if free and not it.dash and cfg.useSkills and not me.awakened then
    local mv = self.kit.moves[2]
    if tgt._d >= 6 and tgt._d <= mv.range and self:_isReady(mv.key, me) then
      local ok, px, pz = self:_gate(me, tgt, mv, lat)
      if ok then self:_useSkill(it, me, 2, self.kit.moves, px, pz, "poke a counter") end
    end
  end
  self:_setState(it, "BAIT", "their counter is up: feinting")
end

function Brain:_approach(it, me, tgt, free, now, lat, moves, tactic)
  local cfg = self.cfg
  local d = tgt._d
  it._desired = tactic.dist
  it.sprint = d > 16
  local aggr = tactic.aggr * cfg.aggression
  if free and cfg.useSkills then
    if me.awakened then
      local dev, fr = moves[3], moves[4]
      if d >= 10 and d <= dev.range and self:_isReady(dev.key, me) then
        local ok, px, pz = self:_gate(me, tgt, dev, lat)
        if ok then
          self:_useSkill(it, me, 3, moves, px, pz, "long shot")
          self:_setState(it, "APPROACH", "Devastation from range")
          return
        end
      end
      if d <= fr.range and self:_isReady(fr.key, me) then
        local ok, px, pz = self:_gate(me, tgt, fr, lat)
        if ok then
          self:_useSkill(it, me, 4, moves, px, pz, "rush in")
          self:_setState(it, "APPROACH", "Phantom Frenzy rush")
          return
        end
      end
    else
      local pb, bb = moves[3], moves[2]
      local pbChance = aggr
      if cfg.expEnemyModel and self:_up(tgt._m, "side") and not tgt.stunned and not tgt.recovering then
        pbChance = aggr * 0.3   -- they'd just side dash a raw charge
      end
      if d >= 6 and d <= pb.range and self:_isReady(pb.key, me) and self.rand() < pbChance then
        local ok, px, pz = self:_gate(me, tgt, pb, lat)
        if ok then
          self:_useSkill(it, me, 3, moves, px, pz, "charge in")
          self:_setState(it, "APPROACH", "Point Blank charge")
          return
        end
      end
      if d >= 6 and d <= bb.range and not tgt.blocking and self:_isReady(bb.key, me)
         and self.rand() < tactic.poke * cfg.aggression then
        local ok, px, pz = self:_gate(me, tgt, bb, lat)
        if ok then
          self:_useSkill(it, me, 2, moves, px, pz, "volley")
          self:_setState(it, "APPROACH", "Blast Breaker volley")
          return
        end
      end
    end
  end
  if free and cfg.autoDash and tactic.name ~= "zone" and d >= 9 and d <= 22 and self:_isReady("front", me)
     and self.rand() < aggr then
    local px, pz = self:_predict(tgt, tgt._m, lat + 0.15)
    it.lookAt = { x = px, y = tgt.pos.y, z = pz }
    self:_dash(it, "front", "front", cfg.frontDashCooldown)
    self:_setState(it, "APPROACH", "front dash gap close")
    return
  end
  self:_setState(it, "APPROACH", "closing distance (" .. tactic.name .. ")")
end

function Brain:_offense(it, me, tgt, foes, free, now, lat, tactic)
  local cfg, kit = self.cfg, self.kit
  local m = tgt._m
  local d = tgt._d
  local moves = kit.moves
  if me.awakened then moves = kit.awakened end
  local hpFrac = 1
  if me.hp and me.maxHp and me.maxHp > 0 then hpFrac = me.hp / me.maxHp end
  local evasiveUp = self:_up(m, "evasive")
  local counterUp = m.hasCounter and self:_up(m, "counter")
  it._navTarget = tgt
  it._desired = tactic.dist
  it.enemy = { evasiveUp = evasiveUp, counterUp = counterUp and true or false, dashUp = self:_up(m, "dash") }

  -- awaken when the bar is full (with Undying insurance: hold it for the low-HP
  -- moment so the death-awakening revive is live when it matters, or for a boss)
  if me.ult ~= nil and me.ult < 100 then self.ultFullSince = nil
  elseif me.ult ~= nil and not self.ultFullSince then self.ultFullSince = now end
  local heldLong = self.ultFullSince ~= nil and now - self.ultFullSince > 25   -- don't sit on it forever
  local holdUlt = cfg.expUndyingInsurance and hpFrac >= cfg.insuranceHp and not heldLong
  if free and cfg.useUltimate and not me.awakened and d < 30 and not holdUlt and self:_ultReady(me, now)
     and not self:_friendNear(me, 12) then
    it.ult = true
    self:_spend("ult", 3)
    self.ultTryAt = now + cfg.ultRetryInterval
    self.lockUntil = now + 1.2
    self.stats.ult = self.stats.ult + 1
    self.route = nil
    self:_log("ult", "awakening")
    self:_setState(it, "AWAKEN", "ultimate ready: Unkillable")
    return
  end

  -- trade check: someone's swing is already coming and lands before ours would
  if cfg.tradeCheck and cfg.autoBlock and not me.busy then
    local fast = self:_fasterSwing(foes, now, lat)
    if fast then
      self.route = nil
      it.block = true
      if not self.blocking then
        self.blocking = true
        self.blockStart = now
        self.stats.block = self.stats.block + 1
      end
      self.blockUntil = now + 0.2
      self.stats.tradesAvoided = (self.stats.tradesAvoided or 0) + 1
      self:_setState(it, "BLOCK", "their swing lands first: guard, then punish")
      return
    end
  end

  if hpFrac < cfg.retreatHp and not me.awakened then
    self.route = nil
    return self:_kite(it, me, tgt, free, now, lat)
  end

  if self.route then
    if self:_runRoute(it, me, tgt, moves, free, now, lat) ~= "abort" then return end
  end

  -- sitting in counter stance: don't feed it
  if tgt.countering then
    it._desired = 10
    if free and cfg.useSkills and not me.awakened then
      local mv = kit.moves[2]
      if d >= 6 and d <= mv.range and self:_isReady(mv.key, me) then
        local ok, px, pz = self:_gate(me, tgt, mv, lat)
        if ok then self:_useSkill(it, me, 2, kit.moves, px, pz, "shoot the counter") end
      end
    end
    self:_setState(it, "BAIT", "they're in counter stance: waiting it out")
    return
  end

  -- punish recovery / whiffs
  local recent = now - m.lastActionEnd < 0.3 and m.lastEndedAct ~= nil
                 and (ATTACK[m.lastEndedAct] or m.lastEndedAct == "counter")
  if free and d < 8.5 and not tgt.ragdolled and (tgt.recovering or recent) then
    local r = self:_routeFor(me, evasiveUp)
    self:_startRoute(r, tgt, now)
    self.stats.punishes = self.stats.punishes + 1
    self:_runRoute(it, me, tgt, moves, free, now, lat)
    self:_setState(it, "PUNISH", "punishing their endlag (" .. r .. ")")
    return
  end

  -- their counter is up: bait it out instead of walking into it
  if cfg.expEnemyModel and counterUp and d < 12 and not tgt.attacking and not tgt.ragdolled and not tgt.stunned then
    return self:_bait(it, me, tgt, free, now, lat)
  end

  -- execute a low target
  if free and cfg.useSkills and tgt.hp and tgt.hp <= 18 and d <= 10 then
    if me.awakened and d <= (moves[3].closeRange or 8) and self:_isReady(moves[3].key, me) then
      local px, pz = self:_predict(tgt, m, lat + moves[3].windup)
      self:_useSkill(it, me, 3, moves, px, pz, "execute")
      self:_setState(it, "EXECUTE", "Devastation finisher")
      return
    end
  end

  if d > kit.m1Range + 0.5 then
    return self:_approach(it, me, tgt, free, now, lat, moves, tactic)
  end

  it._desired = 2.2
  if tgt.ragdolled then
    local mv = moves[1]
    if free and cfg.useSkills and mv.hitsRagdoll and self:_isReady(mv.key, me) then
      local px, pz = self:_predict(tgt, m, lat + mv.windup)
      self:_useSkill(it, me, 1, moves, px, pz, "hit them while down")
      self:_setState(it, "PRESSURE", mv.name .. " on a downed target")
      return
    end
    it._desired = 3.5
    self:_setState(it, "PRESSURE", "waiting for them to get up")
    return
  end

  if tgt.blocking then
    if free then
      if cfg.useSkills and not me.awakened and self:_isReady(kit.moves[1].key, me) then
        self:_startRoute("breaker", tgt, now)
        self:_runRoute(it, me, tgt, moves, free, now, lat)
        self:_setState(it, "GUARDBREAK", "unblockable Grave Maker")
        return
      end
      if cfg.useSkills and not me.awakened and self:_isReady(kit.moves[3].key, me) then
        local px, pz = self:_predict(tgt, m, lat + kit.moves[3].windup)
        self:_useSkill(it, me, 3, moves, px, pz, "guard break")
        self:_setState(it, "GUARDBREAK", "Point Blank ragdolls blockers")
        return
      end
      if cfg.autoDash and self:_isReady("side", me) then
        local dd = "left"
        if self.strafeSign > 0 then dd = "right" end
        self:_dash(it, dd, "side", cfg.sideDashCooldown)
        self:_setState(it, "GUARDBREAK", "side dash around their guard")
        return
      end
      if self:_canM1(now) then self:_m1(it, now) end
    end
    self:_setState(it, "GUARDBREAK", "chipping guard")
    return
  end

  if free then
    local r = self:_routeFor(me, evasiveUp)
    self:_startRoute(r, tgt, now)
    self:_runRoute(it, me, tgt, moves, free, now, lat)
    if r == "dump" then
      self:_setState(it, "COMBO", "their evasive is down: full dump")
    end
    return
  end
  self:_setState(it, "PRESSURE", "in their face")
end

--------------------------------------------------------------------------------
-- NAVIGATION: danger-field sampling planner (experimental) or simple steering
--------------------------------------------------------------------------------
function Brain:_navigate(it, me, tgt, foes, desired, projectiles, now)
  local cfg = self.cfg
  local mx, mz = me.pos.x, me.pos.z
  local tx, tz = tgt.pos.x, tgt.pos.z
  local bestX, bestZ = 0, 0

  if now >= self.nextStrafeFlip then
    self.strafeSign = -self.strafeSign
    self.nextStrafeFlip = now + 0.8 + self.rand() * 1.6
  end

  if cfg.expDangerField then
    local reach = cfg.selfWalkSpeed * 0.45
    local wantX, wantZ = nil, nil
    if cfg.expWallRouting and tgt.wallDir and (tgt.wallDist or 99) < 16 then
      -- stand opposite the wall so our knockback pins them into it
      wantX = tx - tgt.wallDir.x * math.max(desired, 2.5)
      wantZ = tz - tgt.wallDir.z * math.max(desired, 2.5)
    end
    local bestS = -HUGE
    local plist = projectiles or {}
    for i = 0, 16 do
      local dx, dz = 0, 0
      if i > 0 then dx, dz = DIRS[i][1], DIRS[i][2] end
      local px, pz = mx + dx * reach, mz + dz * reach
      local dd = hyp(px - tx, pz - tz)
      local s = -abs(dd - desired)
      if wantX then s = s - hyp(px - wantX, pz - wantZ) * 0.35 end
      for j = 1, #foes do
        local o = foes[j]
        if o._d < 25 then
          local od = hyp(px - o.pos.x, pz - o.pos.z)
          if o ~= tgt and od < 9 then s = s - (9 - od) * 0.55 end
          if o.attacking and not o.ragdolled then
            local r = (o.attackRange or cfg.assumedEnemyReach) + 1.5
            if od < r then s = s - (r - od) * 1.6 end
          end
        end
        if cfg.expMeatShield and o ~= tgt and o._d < 45 then
          -- free-for-all body blocking: keep our target between us and the
          -- others so their shots and AoE land on it, and never let anyone
          -- stand behind us
          local ax, az = unit(tx - px, tz - pz)
          local bx, bz, bd = unit(o.pos.x - px, o.pos.z - pz)
          local c = ax * bx + az * bz
          if bd > dd + 1 then s = s + clamp((c - 0.75) * 6, 0, 1.5) end
          if bd < 20 and c < 0 then s = s + c * 0.8 end
        end
      end
      for j = 1, #plist do
        local p = plist[j]
        if p and p.pos and p.vel then
          -- distance from candidate point to the projectile's next 0.8s of path
          local ax, az = p.pos.x, p.pos.z
          local bx, bz = ax + p.vel.x * 0.8, az + p.vel.z * 0.8
          local abx, abz = bx - ax, bz - az
          local ab2 = abx * abx + abz * abz
          if ab2 > 1e-6 then
            local t = clamp(((px - ax) * abx + (pz - az) * abz) / ab2, 0, 1)
            local cx, cz = ax + abx * t, az + abz * t
            if hyp(px - cx, pz - cz) < (p.radius or 1) + 2 then s = s - 6 end
          end
        end
      end
      s = s + (dx * self.prevMoveX + dz * self.prevMoveZ) * 0.6
      if cfg.strafe and tgt._d < 25 and tgt._d > 1.5 then
        s = s + (dx * -tgt._uz + dz * tgt._ux) * self.strafeSign * 0.35
      end
      if s > bestS then
        bestS = s
        bestX, bestZ = dx, dz
      end
    end
  else
    local ux, uz = tgt._ux, tgt._uz
    local radial = clamp((tgt._d - desired) / 3, -1, 1)
    local x, z = ux * radial, uz * radial
    if cfg.strafe and tgt._d < 25 and tgt._d > 1.5 then
      local s = 0.5 * self.strafeSign * (1 - abs(radial) * 0.6)
      x = x - uz * s
      z = z + ux * s
    end
    for j = 1, #foes do
      local o = foes[j]
      if o ~= tgt and o._d < 8 then
        local w = (8 - o._d) / 8 * 0.8
        x = x - o._ux * w
        z = z - o._uz * w
      end
    end
    local l
    bestX, bestZ, l = unit(x, z)
    if l < 0.15 then bestX, bestZ = 0, 0 end
  end

  -- stuck detection: trying to move but not moving -> jump and swap sides
  local moving = abs(bestX) + abs(bestZ) > 0.5
  local speed = 99
  if me.vel then speed = hyp(me.vel.x, me.vel.z) end
  if moving and speed < 1.5 and not me.blocking then
    self.stuckT = self.stuckT + 0.05
    if self.stuckT > 0.5 then
      it.jump = true
      self.strafeSign = -self.strafeSign
      self.unstickUntil = now + 0.6
      self.stuckT = 0
    end
  else
    self.stuckT = 0
  end
  if now < self.unstickUntil then
    bestX, bestZ = unit(bestX - bestZ * self.strafeSign, bestZ + bestX * self.strafeSign)
  end
  it.move.x, it.move.z = bestX, bestZ
end

--------------------------------------------------------------------------------
-- MAIN ENTRY: snapshot -> intent
--------------------------------------------------------------------------------
function Brain:update(snap, dt)
  local cfg = self.cfg
  snap = snap or {}
  local now = tonumber(snap.t) or (self.now + (dt or 0.05))
  self.now = now
  local it = newIntent()
  local me = snap.self
  if not cfg.enabled then
    self.route = nil
    self.blocking = false
    self.episode = nil          -- a paused fight teaches the bandit nothing
    self:_setState(it, "OFF", "AI disabled")
    return it
  end
  local badPos = me and me.pos and not (fin(me.pos.x) and fin(me.pos.z))
  if not me or me.dead or not me.pos or badPos then
    if me and me.dead then self:_closeEpisode(0, true) else self.episode = nil end
    self.route = nil
    self.blocking = false
    self.combo = 0
    if badPos and not me.dead then
      self:_setState(it, "IDLE", "waiting for a valid position")
    else
      self:_setState(it, "DEAD", "waiting to respawn")
    end
    return it
  end
  if me.hp ~= nil and not fin(me.hp) then me.hp = 100 end
  if me.maxHp ~= nil and not fin(me.maxHp) then me.maxHp = 100 end
  if type(me.pos.y) ~= "number" or not fin(me.pos.y) then me.pos.y = 0 end

  local lat = self:_latency(snap)
  self.lat = lat
  self:_confirmPending(me, now, lat)
  local foes = self:_perceive(snap, me, now)
  self:_trackDamage(me, foes, now)
  local threat = self:_threat(foes, snap.projectiles, me, now)
  local tgt = nil
  if cfg.fightMode then tgt = self:_pickTarget(foes) end
  self._tgt = tgt
  self._friendM1 = tgt ~= nil and self:_friendInWay(me, self.kit.m1Range, tgt.pos.x, tgt.pos.z, 3.5, 3.5)
  self.targetId = tgt and tgt.id or nil
  it.targetId = self.targetId
  local tactic = self:_episode(tgt, me, now)
  it.tactic = tactic.name
  local free = now >= self.lockUntil and not me.stunned and not me.ragdolled and not me.busy

  -- camera / facing aim, ping compensated
  local face = tgt or foes[1]
  if face then
    local px, pz, s = self:_predict(face, face._m, lat + cfg.extraLead + 0.05)
    it.lookAt = { x = px, y = face.pos.y, z = pz }
    it.face = cfg.faceTarget
    it.camLock = cfg.cameraLock
    it.lead = lat + cfg.extraLead
    it.sigma = s
  end

  if me.ragdolled then
    self.route = nil
    self.blocking = false
    local near = foes[1] and foes[1]._d < 14
    if cfg.autoEvasive and self:_isReady("evasive", me) and (threat or near) then
      it.evasive = true
      self:_spend("evasive", cfg.evasiveCooldown)
      self.stats.evasive = self.stats.evasive + 1
      self:_log("evasive", "ragdoll cancel")
      self:_setState(it, "RECOVER", "evasive out of ragdoll")
    else
      self:_wakeGuard(it, foes, now)
      self:_setState(it, "RECOVER", "ragdolled")
    end
    return self:_finish(it, me, foes, tgt, snap, now)
  end
  if me.stunned then
    self.route = nil
    self:_wakeGuard(it, foes, now)
    self:_setState(it, "RECOVER", "stunned")
    return self:_finish(it, me, foes, tgt, snap, now)
  end

  -- Emergency awakening: when hurt or under fire, the ult is a defensive tool
  -- too (its startup is protected and Undying's death awakening needs it active).
  if cfg.emergencyUlt and cfg.useUltimate and not me.awakened and not me.busy and now >= self.lockUntil and self:_ultReady(me, now)
     and not self:_friendNear(me, 12) then
    local hpFrac = 1
    if me.hp and me.maxHp and me.maxHp > 0 then hpFrac = me.hp / me.maxHp end
    local pressured = threat ~= nil or self.blocking
    local limit = 0.55
    if cfg.expUndyingInsurance then limit = cfg.insuranceHp end
    if hpFrac < limit or (pressured and foes[1] and foes[1]._d < 12 and not cfg.expUndyingInsurance) then
      it.ult = true
      it.block = false
      self.blocking = false
      self:_spend("ult", 3)
      self.ultTryAt = now + cfg.ultRetryInterval
      self.lockUntil = now + 1.2
      self.stats.ult = self.stats.ult + 1
      self.route = nil
      self:_log("ult", "emergency awakening")
      self:_setState(it, "AWAKEN", "awakening out of pressure")
      return self:_finish(it, me, foes, tgt, snap, now)
    end
  end

  if self:_defend(it, me, foes, threat, free, now, lat) then
    return self:_finish(it, me, foes, tgt, snap, now)
  end

  if tgt then
    self:_offense(it, me, tgt, foes, free, now, lat, tactic)
  elseif foes[1] then
    local nearest = foes[1]
    it._navTarget = nearest
    if cfg.fightMode then
      -- targets exist but are outside the engage radius / filtered: walk to the nearest targetable
      local seek = nil
      for i = 1, #foes do
        if foes[i].targetable ~= false then seek = foes[i]; break end
      end
      if seek then
        it._navTarget = seek
        it._desired = 4
        it.sprint = true
        self:_setState(it, "SEEK", "heading to " .. tostring(seek.name or seek.id))
      else
        it._desired = 10
        self:_setState(it, "GUARD", "no valid target nearby")
      end
    else
      it._desired = 10
      self:_setState(it, "GUARD", "fight mode off: defending only")
    end
  else
    self:_setState(it, "IDLE", "nobody nearby")
  end
  return self:_finish(it, me, foes, tgt, snap, now)
end

function Brain:_finish(it, me, foes, tgt, snap, now)
  if it._navTarget and not it.block and not it.dash then
    self:_navigate(it, me, it._navTarget, foes, it._desired or 4, snap.projectiles, now)
  elseif it._flee then
    local x, z = unit(me.pos.x - it._flee.pos.x, me.pos.z - it._flee.pos.z)
    it.move.x, it.move.z = x, z
  end
  self.prevMoveX, self.prevMoveZ = it.move.x, it.move.z
  it._navTarget = nil
  it._flee = nil
  it._desired = nil
  local dbg = { nearby = #foes, combo = self.combo, route = self.route and self.route.name or "",
                pHit = self.lastPHit or 0 }
  if tgt then
    dbg.dist = tgt._d
    local pAtk, beat = self:_anticipate(tgt._m)
    dbg.pAtk = pAtk
    dbg.beatIn = beat and (beat - now) or -1
    dbg.evasiveUp = self:_up(tgt._m, "evasive")
    dbg.counterUp = tgt._m.hasCounter and self:_up(tgt._m, "counter") or false
    dbg.dashUp = self:_up(tgt._m, "dash")
    local ep = self.episode
    if ep then dbg.tactic = Brain.TACTICS[ep.i].name end
  end
  it.debug = dbg
  it.enemy = nil
  return it
end

--------------------------------------------------------------------------------
-- Telemetry for the UI / video overlays
--------------------------------------------------------------------------------
function Brain:enemyReport(id)
  local m = self.mem[id]
  if not m then return nil end
  local pAtk, beat = self:_anticipate(m)
  local now = self.now
  local function left(a) local t = m.cd[a]; if not t then return 0 end; return math.max(0, t - now) end
  return { class = m.class, evasiveIn = left("evasive"), counterIn = left("counter"), dashIn = left("dash"),
           hasCounter = m.hasCounter, pAttack = pAtk, nextBeatIn = beat and (beat - now) or -1,
           blockTime = m.blockTime, uncertainty = m.var }
end

function Brain:telemetry()
  local tactics = {}
  for key, b in pairs(self.bandit) do
    local row = {}
    for i = 1, #Brain.TACTICS do
      local s = b[i]
      row[Brain.TACTICS[i].name] = { n = s.n, avg = (s.n > 0) and (s.r / s.n) or 0 }
    end
    tactics[key] = row
  end
  return { version = Brain.VERSION, time = self.now, state = self.state, reason = self.reason,
           stats = self.stats, tactics = tactics, log = self.log }
end

return Brain
--@@BRAIN_END
end)()

if game == nil then return Brain end   -- loaded outside Roblox (tests / test arena)

--==============================================================================
--  SECTION 2 :: ROBLOX RUNTIME
--  perception -> brain -> camera / movement / key presses, plus the menus.
--  It all runs inside a protected main(): if any step fails, a box on the
--  screen says which step and why, instead of the script dying silently.
--==============================================================================
local genv = (type(getgenv) == "function" and getgenv()) or _G

-- Running the script twice replaces the old copy cleanly.
if type(genv.UndyingHeroAI) == "table" and type(genv.UndyingHeroAI.Destroy) == "function" then
  pcall(genv.UndyingHeroAI.Destroy)
end
genv.UndyingHeroAI = nil

--------------------------------------------------------------------------------
-- BOOT: where our GUIs live, the loading line and the error box
--------------------------------------------------------------------------------
local Boot = { stage = "starting", log = {} }

-- Instance.new with properties. A property this Roblox build doesn't know is
-- skipped instead of stopping the script.
local function mk(className, props, parent)
  local o = Instance.new(className)
  if props then
    for k, v in pairs(props) do
      pcall(function() o[k] = v end)
    end
  end
  if parent then o.Parent = parent end
  return o
end

local function corner(parent, radius)
  return mk("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

-- gethui() (hidden from the game) > CoreGui > PlayerGui
local function guiHost()
  if Boot.host then return Boot.host end
  local host = nil
  if type(gethui) == "function" then
    local ok, h = pcall(gethui)
    if ok and h ~= nil then host = h end
  end
  if host == nil then
    pcall(function()
      local cg = game:GetService("CoreGui")
      local probe = Instance.new("ScreenGui")
      probe.Parent = cg
      probe:Destroy()
      host = cg
    end)
  end
  if host == nil then
    pcall(function()
      local pl = game:GetService("Players").LocalPlayer
      host = pl:FindFirstChildOfClass("PlayerGui") or pl:WaitForChild("PlayerGui", 10)
    end)
  end
  Boot.host = host
  return host
end

local function newScreenGui(name, order)
  local host = guiHost()
  if host then
    pcall(function()
      local old = host:FindFirstChild(name)
      if old then old:Destroy() end
    end)
  end
  local sg = mk("ScreenGui", { Name = name, ResetOnSpawn = false, DisplayOrder = order or 50,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
  if host then pcall(function() sg.Parent = host end) end
  return sg
end

local function bootBox(text, isError)
  pcall(function()
    if not Boot.gui then
      Boot.gui = newScreenGui("UndyingHeroAI_Boot", 1000)
      Boot.frame = mk("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
        Size = UDim2.fromOffset(380, 34), BackgroundColor3 = Color3.fromRGB(18, 20, 28), BackgroundTransparency = 0.1,
        BorderSizePixel = 0 }, Boot.gui)
      corner(Boot.frame, 8)
      Boot.label = mk("TextLabel", { Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6),
        Size = UDim2.new(1, -24, 1, -12), Font = Enum.Font.GothamMedium, TextSize = 14, TextWrapped = true,
        TextColor3 = Color3.fromRGB(235, 237, 245), TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, Boot.frame)
    end
    Boot.label.Text = text
    if isError and not Boot.errorShown then
      Boot.errorShown = true
      Boot.frame.Size = UDim2.fromOffset(460, 240)
      Boot.frame.BackgroundColor3 = Color3.fromRGB(70, 18, 24)
      Boot.label.Size = UDim2.new(1, -24, 1, -60)
      local copy = mk("TextButton", { Name = "Copy", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10),
        Size = UDim2.fromOffset(150, 36), BackgroundColor3 = Color3.fromRGB(52, 58, 80), BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(255, 255, 255), Text = "Copy error" }, Boot.frame)
      corner(copy, 8)
      local close = mk("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10),
        Size = UDim2.fromOffset(110, 36), BackgroundColor3 = Color3.fromRGB(52, 58, 80), BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(255, 255, 255), Text = "Close" }, Boot.frame)
      corner(close, 8)
      copy.Activated:Connect(function()
        if type(setclipboard) == "function" then
          pcall(setclipboard, Boot.report or text)
          copy.Text = "Copied"
        else
          print(Boot.report or text)
          copy.Text = "Printed (F9)"
        end
      end)
      close.Activated:Connect(function()
        pcall(function() Boot.gui:Destroy() end)
        Boot.gui, Boot.frame, Boot.label = nil, nil, nil
      end)
    end
  end)
end

local function bootStage(msg)
  Boot.stage = msg
  Boot.log[#Boot.log + 1] = msg
  if #Boot.log > 30 then table.remove(Boot.log, 1) end
  print("[UndyingHeroAI] " .. msg)
  if Boot.label and not Boot.errorShown then
    pcall(function() Boot.label.Text = "Undying Hero AI: " .. msg end)
  end
end

local function bootDone()
  if Boot.gui and not Boot.errorShown then
    pcall(function() Boot.gui:Destroy() end)
    Boot.gui, Boot.frame, Boot.label = nil, nil, nil
  end
end

bootBox("Undying Hero AI: starting...", false)
pcall(function()
  if not game:IsLoaded() then game.Loaded:Wait() end
end)

local function main()
  bootStage("reading game services")
  local Players          = game:GetService("Players")
  local RunService       = game:GetService("RunService")
  local UserInputService = game:GetService("UserInputService")
  local HttpService      = game:GetService("HttpService")
  local StarterGui       = game:GetService("StarterGui")
  local VIM, StatsService, GuiService = nil, nil, nil
  pcall(function() VIM = game:GetService("VirtualInputManager") end)
  pcall(function() StatsService = game:GetService("Stats") end)
  pcall(function() GuiService = game:GetService("GuiService") end)

  local LocalPlayer = Players.LocalPlayer
  local waited = 0
  while LocalPlayer == nil and waited < 30 do
    task.wait(0.25)
    waited = waited + 0.25
    LocalPlayer = Players.LocalPlayer
  end
  if LocalPlayer == nil then error("LocalPlayer not found: run this while you are in a game", 0) end

  -- phone / tablet: no keyboard, so the on-screen buttons are shown
  local IS_TOUCH = false
  pcall(function() IS_TOUCH = UserInputService.TouchEnabled == true and UserInputService.KeyboardEnabled ~= true end)

  ------------------------------------------------------------------------------
  -- Settings
  ------------------------------------------------------------------------------
  bootStage("setting up")
  local TARGET_MODES = { "Nearest Player", "Selected Player", "Players + NPCs", "NPCs / Dummies Only" }

  local Settings = {
    TargetMode = "Nearest Player",
    SelectedPlayer = nil,
    MovementMethod = "Humanoid:Move",   -- or "WASD Keys"
    CameraSmoothing = 0.35,             -- 0 = snap, 0.95 = very smooth
    CameraHeight = 1.5,                 -- aim offset on the target (studs)
    DirectorCam = false,                -- experimental cinematic camera
    WallScan = true,                    -- raycasts for wall-combo routing
    HighlightTarget = true,
    Overlay = true,
    BrainHz = 30,
    AnimLogger = false,
    ConfirmMoves = true,                -- experimental: refund presses that never became a move
    ToggleKey = "P",
    FightKey = "K",
    -- friends: players the AI never targets or hits (Friends tab)
    Friends = {},                       -- [username] = true, saved between runs
    ProtectFriends = true,
    RobloxFriendsAreFriends = false,    -- also protect your Roblox friends list
    FriendKey = "L",                    -- friend whoever the AI is locked onto
    FriendPick = nil,
    Keys = {
      Dash = "Q", Block = "F", Ult = "G", Jump = "Space",
      Skills = { "One", "Two", "Three", "Four" },
      Forward = "W", Back = "S", Left = "A", Right = "D",
    },
  }

  -- Animation database: what an animation id means. Fill it with the Animation
  -- Logger (Debug tab). action: m1 | skill | ranged | ult | grab | beam | dash |
  -- side | evasive | counter | block. kind: melee | ranged | beam | grab | ult.
  local AnimDB = {
    -- ["rbxassetid://0000000000"] = { action = "counter", kind = "melee", range = 6 },
  }

  local ATTACK_RT = { m1 = true, skill = true, ranged = true, ult = true, grab = true, beam = true }
  local BLOCK_FLAGS = { "Blocking", "Block", "IsBlocking" }
  local COUNTER_FLAGS = { "Countering", "Counter", "CounterActive" }
  local RAGDOLL_FLAGS = { "Ragdoll", "Ragdolled", "Knocked" }
  local AWAKE_FLAGS = { "Awakened", "Ultimate Active", "UltActive" }

  local brain = Brain.new({
    seed = math.floor((os.clock() * 1000) % 100000) + 1,
    extraLead = 0.05,   -- Roblox interpolates other characters ~50ms behind
    ultBlind = true,    -- if the ult bar can't be read, probe G every few seconds
  })

  local State = {
    enabled = false,
    conns = {},
    ids = setmetatable({}, { __mode = "k" }),
    nextId = 1,
    tracks = setmetatable({}, { __mode = "k" }),
    lastDecision = -1,
    lastActionT = -10,
    lastBigMove = -10,
    intent = nil,
    targetModel = nil,
    highlight = nil,
    highlightFor = nil,
    overlay = nil,
    overlayLabel = nil,
    dashHold = nil,
    controlsDisabled = false,
    savedAutoRotate = nil,
    prevCamType = nil,
    directorSide = 1,
    directorFlipAt = 0,
    awakenedUntil = 0,
    ping = 0,
    pingAt = -10,
    wallCache = { t = -10 },
    unknownAnims = {},
    selfRagdolled = false,
    clickPt = nil,
    errors = 0,
    lastError = nil,
    uiErrors = 0,
    uiMade = 0,
    windUIError = nil,
    t0 = os.clock(),
  }

  local UI = { keys = {} }
  local WindUI, Window, Panel = nil, nil, nil

  local function now() return os.clock() - State.t0 end

  local function track(conn)
    State.conns[#State.conns + 1] = conn
    return conn
  end

  local function finite(x) return type(x) == "number" and x == x and x > -1e9 and x < 1e9 end

  local function notify(title, text)
    if WindUI and Window then
      local ok = pcall(function() WindUI:Notify({ Title = title, Content = text, Duration = 3, Icon = "bot" }) end)
      if ok then return end
    end
    pcall(function() StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 3 }) end)
  end

  local function viewport()
    local cam = workspace.CurrentCamera
    if cam then return cam.ViewportSize.X, cam.ViewportSize.Y end
    return 1280, 720
  end

  local function getChar()
    local c = LocalPlayer.Character
    if not c then return nil end
    local hum = c:FindFirstChildOfClass("Humanoid")
    local root = c:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return nil end
    return c, hum, root
  end

  local function flag(model, names)
    for _, n in ipairs(names) do
      local ok, a = pcall(function() return model:GetAttribute(n) end)
      if ok and a == true then return true end
      local c = model:FindFirstChild(n)
      if c and c:IsA("BoolValue") and c.Value then return true end
    end
    return false
  end

  ------------------------------------------------------------------------------
  -- INPUT: key presses and M1 through VirtualInputManager (executor fallback)
  ------------------------------------------------------------------------------
  local Input = { held = {}, sentAt = {} }
  local VK = { Q = 0x51, F = 0x46, G = 0x47, W = 0x57, A = 0x41, S = 0x53, D = 0x44,
               One = 0x31, Two = 0x32, Three = 0x33, Four = 0x34, Space = 0x20 }

  local function sendKey(down, name)
    Input.sentAt[name] = os.clock()
    if VIM then
      local ok = pcall(function() VIM:SendKeyEvent(down, Enum.KeyCode[name], false, game) end)
      if ok then return end
    end
    local fn = keyrelease
    if down then fn = keypress end
    if type(fn) == "function" and VK[name] then pcall(fn, VK[name]) end
  end

  function Input.down(name)
    if not Input.held[name] then
      Input.held[name] = true
      sendKey(true, name)
    end
  end

  function Input.up(name)
    if Input.held[name] then
      Input.held[name] = nil
      sendKey(false, name)
    end
  end

  function Input.tap(name, hold)
    Input.down(name)
    task.delay(hold or 0.06, function() Input.up(name) end)
  end

  -- M1 clicks must never land on a menu or a button (that would press the
  -- button instead of attacking), so the click goes to a free spot on screen.
  local CLICK_SPOTS = { { 0.5, 0.5 }, { 0.5, 0.32 }, { 0.5, 0.68 }, { 0.32, 0.5 }, { 0.68, 0.5 },
                        { 0.3, 0.3 }, { 0.7, 0.3 }, { 0.5, 0.18 }, { 0.15, 0.5 }, { 0.85, 0.5 },
                        { 0.15, 0.25 }, { 0.85, 0.25 }, { 0.5, 0.85 } }

  local function rectOf(obj)
    local r = nil
    pcall(function()
      if obj and obj.Visible ~= false then
        local p, s = obj.AbsolutePosition, obj.AbsoluteSize
        if p and s and s.X > 0 and s.Y > 0 then r = { p.X, p.Y, p.X + s.X, p.Y + s.Y } end
      end
    end)
    return r
  end

  local function coveredRects()
    local rects = {}
    if Panel and Panel.visible then
      local r = rectOf(Panel.frame)
      if r then rects[#rects + 1] = r end
    end
    if Window then
      pcall(function()
        if Window.Closed ~= true then
          local r = rectOf(Window.UIElements.Main)
          if r then rects[#rects + 1] = r end
        end
      end)
    end
    if Boot.frame then
      local r = rectOf(Boot.frame)
      if r then rects[#rects + 1] = r end
    end
    return rects
  end

  -- returns nil when menus cover every spot: then no click is sent at all
  local function clickPoint()
    local t = os.clock()
    if State.clickPt and t - State.clickPt.t < 0.5 then return State.clickPt.x, State.clickPt.y end
    local vw, vh = viewport()
    local inset = 0
    pcall(function() inset = GuiService:GetGuiInset().Y end)
    local rects = coveredRects()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local bx, by = nil, nil
    for _, s in ipairs(CLICK_SPOTS) do
      local x, y = vw * s[1], vh * s[2]
      local free = true
      for _, r in ipairs(rects) do
        -- check both screen and GUI coordinates (a ScreenGui may or may not skip the top bar)
        for _, yy in ipairs({ y, y - inset }) do
          if x >= r[1] - 10 and x <= r[3] + 10 and yy >= r[2] - 10 and yy <= r[4] + 10 then free = false end
        end
      end
      if free and pg then
        pcall(function()
          for _, yy in ipairs({ y - inset, y }) do
            for _, g in ipairs(pg:GetGuiObjectsAtPosition(x, yy)) do
              if g.Visible and (g:IsA("GuiButton") or g:IsA("TextBox")) then free = false end
            end
          end
        end)
      end
      if free then
        bx, by = x, y
        break
      end
    end
    State.clickPt = { t = t, x = bx, y = by }
    return bx, by
  end

  function Input.click()
    local x, y = clickPoint()
    if not x then return end
    if VIM then
      local ok = pcall(function() VIM:SendMouseButtonEvent(x, y, 0, true, game, 1) end)
      if ok then
        task.delay(0.03, function()
          pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, game, 1) end)
        end)
        return
      end
    end
    if type(mouse1click) == "function" then pcall(mouse1click) end
  end

  function Input.releaseAll()
    local names = {}
    for name in pairs(Input.held) do names[#names + 1] = name end
    for _, name in ipairs(names) do Input.up(name) end
  end

  -- Default PlayerModule controls fight Humanoid:Move, so we pause them while
  -- the AI drives. If the executor can't require the module, movement is still
  -- applied after the controls every frame (see moveStep).
  local Controls = nil
  local function setControls(enabled)
    if Controls == nil then
      Controls = false
      pcall(function()
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        local pm = ps and ps:FindFirstChild("PlayerModule")
        if pm then Controls = require(pm):GetControls() end
      end)
    end
    if Controls then
      pcall(function()
        if enabled then Controls:Enable() else Controls:Disable() end
      end)
    end
  end

  ------------------------------------------------------------------------------
  -- PERCEPTION
  ------------------------------------------------------------------------------
  local PRIORITY_ACTION = {}
  for _, n in ipairs({ "Action", "Action2", "Action3", "Action4" }) do
    pcall(function() PRIORITY_ACTION[Enum.AnimationPriority[n]] = true end)
  end
  local RAGDOLL_STATES = {}
  for _, n in ipairs({ "Physics", "FallingDown", "Ragdoll", "PlatformStanding" }) do
    pcall(function() RAGDOLL_STATES[Enum.HumanoidStateType[n]] = true end)
  end

  local function idFor(obj)
    local id = State.ids[obj]
    if not id then
      id = State.nextId
      State.nextId = State.nextId + 1
      State.ids[obj] = id
    end
    return id
  end

  local function animIdOf(trackObj)
    local ok, id = pcall(function() return trackObj.Animation.AnimationId end)
    if ok and id then return tostring(id) end
    return "?"
  end

  -- Animation reading: known ids from AnimDB, otherwise heuristics.
  local function classify(trackObj, root)
    local id = animIdOf(trackObj)
    local known = AnimDB[id] or AnimDB[string.match(id, "%d+") or ""]
    if known then return known.action, known.kind, known.range, id end
    if trackObj.Looped then return nil, nil, nil, id end
    if not PRIORITY_ACTION[trackObj.Priority] then return nil, nil, nil, id end
    local speed = 0
    if root then speed = root.AssemblyLinearVelocity.Magnitude end
    if speed > 45 then return "dash", nil, nil, id end
    local len = trackObj.Length or 0
    if len > 0 and len < 0.75 then return "m1", "melee", 7, id end
    return "skill", "melee", 10, id
  end

  local function logAnim(model, id, guess, trackObj)
    local e = State.unknownAnims[id]
    if not e then
      e = { id = id, guess = guess, count = 0, length = trackObj.Length or 0, seenOn = model.Name }
      State.unknownAnims[id] = e
      print(string.format("[UndyingHeroAI] new animation %s on %s  guess=%s  length=%.2f", id, model.Name, tostring(guess), e.length))
    end
    e.count = e.count + 1
  end

  -- Hooks a character's Animator. A character whose Animator isn't there yet
  -- is retried every 0.5 s; the hook is dropped when the character leaves.
  local function watchCharacter(model)
    local info = State.tracks[model]
    if not info then
      info = { action = nil, kind = nil, range = nil, start = -10, endT = -10, hooked = false, nextTry = -10 }
      State.tracks[model] = info
    end
    if info.hooked then return info end
    local t0 = now()
    if t0 < info.nextTry then return info end
    info.nextTry = t0 + 0.5
    local hum = model:FindFirstChildOfClass("Humanoid")
    local animator = hum and hum:FindFirstChildOfClass("Animator")
    if not animator then return info end
    info.hooked = true
    local played = animator.AnimationPlayed:Connect(function(trackObj)
      pcall(function()
        local root = model:FindFirstChild("HumanoidRootPart")
        local action, kind, range, id = classify(trackObj, root)
        if Settings.AnimLogger and not AnimDB[id] then logAnim(model, id, action, trackObj) end
        if action then
          local t = now()
          info.action, info.kind, info.range, info.start = action, kind, range, t
          local len = trackObj.Length
          if not len or len <= 0 then len = 0.6 end
          info.endT = t + math.min(len, 2.5)
          trackObj.Stopped:Connect(function()
            if info.start == t then info.endT = math.min(info.endT, now()) end
          end)
        end
      end)
    end)
    track(played)
    pcall(function()
      local gone
      gone = model.AncestryChanged:Connect(function(_, parent)
        if parent == nil then
          info.hooked = false
          pcall(function() played:Disconnect() end)
          pcall(function() gone:Disconnect() end)
        end
      end)
      track(gone)
    end)
    return info
  end

  local function isRagdolled(model, hum)
    if hum.PlatformStand then return true end
    local ok, st = pcall(function() return hum:GetState() end)
    if ok and RAGDOLL_STATES[st] then return true end
    return flag(model, RAGDOLL_FLAGS)
  end

  local function readPing()
    if StatsService then
      local ok, ms = pcall(function() return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() end)
      if ok and type(ms) == "number" and ms > 0 then return ms / 1000 end
    end
    local ok, p = pcall(function() return LocalPlayer:GetNetworkPing() end)
    if ok and type(p) == "number" and p > 0 then return p end
    return 0
  end

  local function readUlt(char)
    for _, src in ipairs({ LocalPlayer, char }) do
      for _, n in ipairs({ "Ultimate", "UltimateBar", "Awakening", "Ult" }) do
        local ok, v = pcall(function() return src:GetAttribute(n) end)
        if ok and type(v) == "number" and v == v then return v end
      end
    end
    return nil
  end

  local rayParams = RaycastParams.new()
  pcall(function() rayParams.FilterType = Enum.RaycastFilterType.Exclude end)

  -- Nearest wall around a character (8 horizontal rays), cached at 5 Hz.
  local function wallInfo(model, root)
    local c = State.wallCache
    if c.model == model and now() - c.t < 0.2 then return c.dir, c.dist end
    local exclude = { model }
    if LocalPlayer.Character then exclude[#exclude + 1] = LocalPlayer.Character end
    local live = workspace:FindFirstChild("Live")
    if live then exclude[#exclude + 1] = live end
    rayParams.FilterDescendantsInstances = exclude
    local best, bestDir = 99, nil
    for i = 0, 7 do
      local a = i / 8 * math.pi * 2
      local dir = Vector3.new(math.cos(a), 0, math.sin(a))
      local hit = workspace:Raycast(root.Position, dir * 18, rayParams)
      if hit then
        local d = (hit.Position - root.Position).Magnitude
        if d < best then best, bestDir = d, dir end
      end
    end
    State.wallCache = { model = model, t = now(), dir = bestDir, dist = best }
    return bestDir, best
  end

  -- Projectiles: the Thrown folder is searched for moving parts 10 times a
  -- second (it can hold hundreds of effect parts); the parts found are read
  -- fresh on every brain tick.
  local projParts, projScanAt = {}, -10
  local function scanProjectiles(myPos)
    local t = now()
    if t - projScanAt >= 0.1 then
      projScanAt = t
      projParts = {}
      local folder = workspace:FindFirstChild("Thrown")
      if folder then
        local kids = folder:GetChildren()
        for i = 1, math.min(#kids, 300) do
          local d = kids[i]
          local part = nil
          if d:IsA("BasePart") then part = d else part = d:FindFirstChildWhichIsA("BasePart", true) end
          if part and part.AssemblyLinearVelocity.Magnitude > 25 and (part.Position - myPos).Magnitude < 90 then
            projParts[#projParts + 1] = part
            if #projParts >= 24 then break end
          end
        end
      end
    end
    local out = {}
    for _, d in ipairs(projParts) do
      local ok, pos, v, size = pcall(function() return d.Position, d.AssemblyLinearVelocity, d.Size end)
      if ok and d.Parent ~= nil and finite(v.X) and finite(v.Z) and v.Magnitude > 40 and (pos - myPos).Magnitude < 70 then
        out[#out + 1] = { id = idFor(d), pos = { x = pos.X, y = pos.Y, z = pos.Z },
                          vel = { x = v.X, y = v.Y, z = v.Z }, radius = math.max(size.X, size.Z) * 0.5 }
        if #out >= 12 then break end
      end
    end
    return out
  end

  local function gatherCharacters()
    local list, seen = {}, {}
    local live = workspace:FindFirstChild("Live")
    if live then
      for _, m in ipairs(live:GetChildren()) do
        if m:IsA("Model") then seen[m] = true; list[#list + 1] = m end
      end
    end
    for _, pl in ipairs(Players:GetPlayers()) do
      local c = pl.Character
      if c and not seen[c] then seen[c] = true; list[#list + 1] = c end
    end
    return list
  end

  ------------------------------------------------------------------------------
  -- FRIENDS: players the AI never targets or hits. The list is saved to
  -- UndyingHeroAI_friends.json when the executor offers writefile/readfile.
  ------------------------------------------------------------------------------
  local FRIENDS_FILE = "UndyingHeroAI_friends.json"
  local robloxFriend = {}   -- [UserId] = true / false, filled in the background

  local function isFriend(player)
    if not player or not Settings.ProtectFriends then return false end
    if Settings.Friends[player.Name] then return true end
    if Settings.RobloxFriendsAreFriends then
      local known = robloxFriend[player.UserId]
      if known == nil then
        robloxFriend[player.UserId] = false          -- until the lookup answers
        task.spawn(function()
          local ok, yes = pcall(function() return LocalPlayer:IsFriendsWith(player.UserId) end)
          robloxFriend[player.UserId] = ok and yes == true
        end)
        return false
      end
      return known
    end
    return false
  end

  local function friendNames()
    local list = {}
    for name in pairs(Settings.Friends) do list[#list + 1] = name end
    table.sort(list)
    return list
  end

  local function saveFriends()
    if type(writefile) ~= "function" then return end
    pcall(function() writefile(FRIENDS_FILE, HttpService:JSONEncode(friendNames())) end)
  end

  local function loadFriends()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return end
    pcall(function()
      if not isfile(FRIENDS_FILE) then return end
      local list = HttpService:JSONDecode(readfile(FRIENDS_FILE))
      if type(list) ~= "table" then return end
      for _, name in ipairs(list) do
        if type(name) == "string" and name ~= "" then Settings.Friends[name] = true end
      end
    end)
  end
  loadFriends()

  local function friendsText()
    local list = friendNames()
    if #list == 0 then return "No friends yet. Pick a player above and press Add as friend." end
    local rows = {}
    for _, name in ipairs(list) do
      local here = false
      pcall(function() here = Players:FindFirstChild(name) ~= nil end)
      rows[#rows + 1] = name .. (here and "  (in this server)" or "")
    end
    return (Settings.ProtectFriends and "Protected:\n" or "Protection is OFF:\n") .. table.concat(rows, "\n")
  end

  local function setFriend(name, on)
    if type(name) ~= "string" or name == "" or name == LocalPlayer.Name then return end
    Settings.Friends[name] = on and true or nil
    saveFriends()
    if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
    if Panel then Panel.refresh() end
    notify("Undying Hero AI", on and (name .. " is a friend: the AI won't attack them") or (name .. " removed from friends"))
  end

  local function friendCurrentTarget()
    local model = State.targetModel
    local player = model and Players:GetPlayerFromCharacter(model)
    if not player then
      notify("Undying Hero AI", "No player target to friend right now")
      return
    end
    setFriend(player.Name, true)
  end

  local function isTargetable(player)
    if player and isFriend(player) then return false end
    local mode = Settings.TargetMode
    if mode == "Selected Player" then return player ~= nil and player.Name == Settings.SelectedPlayer end
    if mode == "Players + NPCs" then return true end
    if mode == "NPCs / Dummies Only" then return player == nil end
    return player ~= nil
  end

  local function selfSnapshot(char, hum, root, t)
    local p, v, lk = root.Position, root.AssemblyLinearVelocity, root.CFrame.LookVector
    local rag = isRagdolled(char, hum)
    State.selfRagdolled = rag
    local blocking = Input.held[Settings.Keys.Block] == true
    local stunned = (not rag) and hum.WalkSpeed < 1 and not blocking and (t - State.lastActionT) > 1.0
    local ult = readUlt(char)
    local own = watchCharacter(char)
    local acting = own.action ~= nil and own.action ~= "dash" and t < own.endT
    if not finite(v.X) or not finite(v.Z) then v = Vector3.new(0, 0, 0) end
    return {
      id = 0, pos = { x = p.X, y = p.Y, z = p.Z }, vel = { x = v.X, y = v.Y, z = v.Z }, look = { x = lk.X, z = lk.Z },
      hp = hum.Health, maxHp = math.max(hum.MaxHealth, 1), ult = ult,
      awakened = flag(char, AWAKE_FLAGS) or State.awakenedUntil > t,
      stunned = stunned, ragdolled = rag, busy = acting, actionAt = own.start,
      busyKnown = Settings.ConfirmMoves and own.hooked == true,
      blocking = blocking, dead = hum.Health <= 0,
    }
  end

  local function othersSnapshot(myChar, myRoot, t)
    local out, byId = {}, {}
    local maxD = brain.cfg.detectRadius * 1.2
    for _, model in ipairs(gatherCharacters()) do
      if model ~= myChar then
        local hum = model:FindFirstChildOfClass("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart")
        local p = root and root.Position
        if hum and root and finite(p.X) and finite(p.Y) and finite(p.Z)
           and (p - myRoot.Position).Magnitude <= maxD then
          local player = Players:GetPlayerFromCharacter(model)
          local friendly = isFriend(player)
          local info = watchCharacter(model)
          local v, lk = root.AssemblyLinearVelocity, root.CFrame.LookVector
          if not finite(v.X) or not finite(v.Y) or not finite(v.Z) then v = Vector3.new(0, 0, 0) end
          local acting = info.action ~= nil and t < info.endT
          local action = nil
          if acting then action = info.action end
          local attacking = acting and ATTACK_RT[info.action] == true
          local o = {
            id = idFor(model), name = player and player.Name or model.Name,
            class = player and ("player:" .. player.Name) or model.Name,
            isPlayer = player ~= nil, friendly = friendly, targetable = (not friendly) and isTargetable(player),
            pos = { x = p.X, y = p.Y, z = p.Z }, vel = { x = v.X, y = v.Y, z = v.Z }, look = { x = lk.X, z = lk.Z },
            hp = hum.Health, maxHp = math.max(hum.MaxHealth, 1), dead = hum.Health <= 0,
            action = action, attacking = attacking,
            attackKind = attacking and (info.kind or "melee") or nil,
            attackRange = attacking and info.range or nil,
            blocking = action == "block" or flag(model, BLOCK_FLAGS),
            countering = action == "counter" or flag(model, COUNTER_FLAGS),
            ragdolled = isRagdolled(model, hum),
          }
          if Settings.WallScan and model == State.targetModel then
            local dir, dist = wallInfo(model, root)
            if dir then
              o.wallDir = { x = dir.X, z = dir.Z }
              o.wallDist = dist
            end
          end
          out[#out + 1] = o
          byId[o.id] = model
        end
      end
    end
    return out, byId
  end

  ------------------------------------------------------------------------------
  -- OUTPUT: movement, facing, camera, actions
  ------------------------------------------------------------------------------
  local function restoreAutoRotate(hum)
    if State.savedAutoRotate ~= nil and hum then
      pcall(function() hum.AutoRotate = State.savedAutoRotate end)
      State.savedAutoRotate = nil
    end
  end

  local function restoreCamera()
    local cam = workspace.CurrentCamera
    if cam and State.prevCamType ~= nil then
      cam.CameraType = State.prevCamType
      State.prevCamType = nil
    end
  end

  local function applyMovement(it, hum)
    local mx, mz = it.move.x, it.move.z
    if State.dashHold then mx, mz = State.dashHold.x, State.dashHold.z end
    if not finite(mx) or not finite(mz) then mx, mz = 0, 0 end
    local K = Settings.Keys
    if Settings.MovementMethod == "WASD Keys" then
      local cam = workspace.CurrentCamera
      local fwd, right = 0, 0
      if cam then
        local lv = cam.CFrame.LookVector
        local fx, fz = lv.X, lv.Z
        local l = math.sqrt(fx * fx + fz * fz)
        if l > 1e-3 then
          fx, fz = fx / l, fz / l
          fwd = mx * fx + mz * fz
          right = -fz * mx + fx * mz
        end
      end
      if fwd > 0.35 then Input.down(K.Forward) else Input.up(K.Forward) end
      if fwd < -0.35 then Input.down(K.Back) else Input.up(K.Back) end
      if right > 0.35 then Input.down(K.Right) else Input.up(K.Right) end
      if right < -0.35 then Input.down(K.Left) else Input.up(K.Left) end
    else
      hum:Move(Vector3.new(mx, 0, mz), false)
    end
    if it.jump then hum.Jump = true end
  end

  local function applyFacing(it, hum, root)
    local la = it.lookAt
    local canTurn = it.face and la and finite(la.x) and finite(la.z) and hum.Health > 0
      and not State.selfRagdolled and not hum.Sit and not hum.PlatformStand
    if canTurn then
      if State.savedAutoRotate == nil then State.savedAutoRotate = hum.AutoRotate end
      hum.AutoRotate = false
      local p = root.Position
      local goal = Vector3.new(la.x, p.Y, la.z)
      if (goal - p).Magnitude > 0.5 then root.CFrame = CFrame.lookAt(p, goal) end
    else
      restoreAutoRotate(hum)
    end
  end

  local function doDash(dir, hum, root)
    local K = Settings.Keys
    local lk = root.CFrame.LookVector
    local fx, fz = lk.X, lk.Z
    local wx, wz = fx, fz
    local key = K.Forward
    if dir == "back" then wx, wz, key = -fx, -fz, K.Back
    elseif dir == "right" then wx, wz, key = -fz, fx, K.Right
    elseif dir == "left" then wx, wz, key = fz, -fx, K.Left end
    State.dashHold = { x = wx, z = wz, untilT = now() + 0.18 }
    local heldBefore = Input.held[key]
    -- hold the direction so the game reads it, then tap Q
    Input.down(key)
    hum:Move(Vector3.new(wx, 0, wz), false)
    task.delay(0.03, function()
      Input.tap(K.Dash, 0.06)
      task.delay(0.12, function()
        if not heldBefore and Settings.MovementMethod ~= "WASD Keys" then Input.up(key) end
      end)
    end)
  end

  local function fireActions(it, char, hum, root, t)
    local K = Settings.Keys
    if it.block then Input.down(K.Block) else Input.up(K.Block) end
    if it.evasive then
      Input.tap(K.Dash, 0.06)
      State.lastActionT = t
    end
    if it.dash then
      doDash(it.dash, hum, root)
      State.lastActionT = t
    end
    if it.skill and K.Skills[it.skill] then
      Input.tap(K.Skills[it.skill], 0.06)
      State.lastActionT = t
      State.lastBigMove = t
    end
    if it.ult then
      local bar = readUlt(char)
      Input.tap(K.Ult, 0.08)
      State.lastActionT = t
      State.lastBigMove = t
      if bar and bar >= 100 then State.awakenedUntil = t + (brain.kit.awakenDuration or 50) end
    end
    if it.m1 and not it.block then
      Input.click()
      State.lastActionT = t
    end
  end

  -- Experimental: cinematic side-on framing of both fighters, cuts on big moves.
  local function directorCam(cam, root, it, dt)
    if cam.CameraType ~= Enum.CameraType.Scriptable then
      State.prevCamType = cam.CameraType
      cam.CameraType = Enum.CameraType.Scriptable
    end
    local t = now()
    if t >= State.directorFlipAt or (t - State.lastBigMove) < 0.05 then
      State.directorSide = -State.directorSide
      State.directorFlipAt = t + 7 + math.random() * 5
      State.lastBigMove = -10
    end
    local a = root.Position
    local b = Vector3.new(it.lookAt.x, it.lookAt.y or a.Y, it.lookAt.z)
    local sep = b - a
    local d = math.max(sep.Magnitude, 4)
    local side = Vector3.new(-sep.Z, 0, sep.X)
    if side.Magnitude < 1e-3 then side = Vector3.new(1, 0, 0) end
    side = side.Unit * State.directorSide
    local mid = (a + b) * 0.5
    local goal = CFrame.lookAt(mid + side * (10 + d * 0.9) + Vector3.new(0, 4 + d * 0.15, 0), mid + Vector3.new(0, 1.5, 0))
    cam.CFrame = cam.CFrame:Lerp(goal, 1 - (0.04 ^ dt))
  end

  local function cameraStep(dt)
    if not State.enabled then return end
    local it = State.intent
    local cam = workspace.CurrentCamera
    if not it or not cam then return end
    local _, _, root = getChar()
    if not root then return end
    local la = it.lookAt
    local okAim = la ~= nil and finite(la.x) and finite(la.z) and finite(la.y or 0)
    if Settings.DirectorCam and okAim then
      directorCam(cam, root, it, dt)
      return
    end
    restoreCamera()
    if it.camLock and okAim then
      local aim = Vector3.new(la.x, (la.y or root.Position.Y) + Settings.CameraHeight, la.z)
      local from = cam.CFrame.Position
      if (aim - from).Magnitude > 0.5 then
        local goal = CFrame.lookAt(from, aim)
        local keep = math.clamp(Settings.CameraSmoothing, 0, 0.95)
        cam.CFrame = cam.CFrame:Lerp(goal, 1 - keep ^ (dt * 60))
      end
    end
  end

  -- A fresh Highlight per target, kept outside the target's model, so a target
  -- that dies and despawns can't leave a destroyed Highlight behind.
  local function updateHighlight(model)
    local want = Settings.HighlightTarget and model ~= nil and model.Parent ~= nil
    if not want then
      if State.highlight then pcall(function() State.highlight:Destroy() end) end
      State.highlight, State.highlightFor = nil, nil
      return
    end
    if State.highlight and State.highlightFor == model and State.highlight.Parent ~= nil then return end
    if State.highlight then pcall(function() State.highlight:Destroy() end) end
    local h = mk("Highlight", { Name = "UndyingHeroAI_Target", FillColor = Color3.fromRGB(255, 60, 60),
      FillTransparency = 0.75, OutlineColor = Color3.fromRGB(255, 220, 80), OutlineTransparency = 0,
      DepthMode = Enum.HighlightDepthMode.AlwaysOnTop })
    h.Adornee = model
    local placed = pcall(function() h.Parent = game:GetService("CoreGui") end)
    if not placed then pcall(function() h.Parent = model end) end
    State.highlight, State.highlightFor = h, model
  end

  local function updateOverlay(char, it)
    if not Settings.Overlay or not State.enabled then
      if State.overlay then pcall(function() State.overlay.Enabled = false end) end
      return
    end
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not head then return end
    if not State.overlay or State.overlay.Parent ~= head then
      if State.overlay then pcall(function() State.overlay:Destroy() end) end
      local bb = mk("BillboardGui", { Name = "UndyingHeroAI_Overlay", Size = UDim2.fromOffset(280, 48),
        StudsOffset = Vector3.new(0, 3.4, 0), AlwaysOnTop = true })
      local tl = mk("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 235, 120), TextStrokeTransparency = 0.3, TextScaled = true,
        Font = Enum.Font.GothamBold, Text = "" }, bb)
      bb.Parent = head
      State.overlay, State.overlayLabel = bb, tl
    end
    State.overlay.Enabled = true
    if it then State.overlayLabel.Text = "AI: " .. tostring(it.state) .. "\n" .. tostring(it.reason or "") end
  end

  ------------------------------------------------------------------------------
  -- MAIN LOOP
  ------------------------------------------------------------------------------
  local function step(dt)
    if not State.enabled then return end
    local char, hum, root = getChar()
    if not char then return end
    local t = now()
    if t - State.pingAt > 1 then
      State.ping = readPing()
      State.pingAt = t
    end
    if t - State.lastDecision >= 1 / math.max(Settings.BrainHz, 5) then
      State.lastDecision = t
      local others, byId = othersSnapshot(char, root, t)
      local snap = {
        t = t, ping = State.ping,
        self = selfSnapshot(char, hum, root, t),
        others = others,
        projectiles = scanProjectiles(root.Position),
      }
      local ok, it = pcall(brain.update, brain, snap, dt)
      if ok and it then
        State.intent = it
        State.targetModel = it.targetId and byId[it.targetId] or nil
        fireActions(it, char, hum, root, t)
        pcall(updateHighlight, State.targetModel)
        pcall(updateOverlay, char, it)
      else
        State.errors = State.errors + 1
        State.lastError = tostring(it)
        if State.errors % 30 == 1 then warn("[UndyingHeroAI] brain error: " .. tostring(it)) end
      end
    end
    local it = State.intent
    if it then
      if State.dashHold and t > State.dashHold.untilT then State.dashHold = nil end
      applyMovement(it, hum)
      applyFacing(it, hum, root)
    end
  end

  -- Runs right after the default controls each frame, so the AI's movement
  -- wins even when the controls module couldn't be paused.
  local function moveStep()
    if not State.enabled then return end
    local it = State.intent
    if not it then return end
    local _, hum, root = getChar()
    if not hum then return end
    applyMovement(it, hum)
    applyFacing(it, hum, root)
  end

  local function setEnabled(on)
    on = on and true or false
    if on == State.enabled then return end
    State.enabled = on
    local _, hum = getChar()
    if on then
      brain.route = nil
      brain.blocking = false
      if Settings.MovementMethod == "Humanoid:Move" then
        setControls(false)
        State.controlsDisabled = true
      end
      notify("Undying Hero AI", "AI ON  (" .. Settings.TargetMode .. ")")
    else
      Input.releaseAll()
      if State.controlsDisabled then
        setControls(true)
        State.controlsDisabled = false
      end
      if hum then
        pcall(function() hum:Move(Vector3.new(0, 0, 0), false) end)
        restoreAutoRotate(hum)
      end
      pcall(restoreCamera)
      pcall(updateHighlight, nil)
      if State.overlay then pcall(function() State.overlay.Enabled = false end) end
      State.intent = nil
      State.dashHold = nil
      State.targetModel = nil
      notify("Undying Hero AI", "AI OFF")
    end
    if UI.enabledToggle then pcall(function() UI.enabledToggle:Set(on) end) end
    if Panel then Panel.refresh() end
  end

  local function setFightMode(on)
    on = on and true or false
    if brain.cfg.fightMode == on then return end
    brain:configure({ fightMode = on })
    notify("Undying Hero AI", on and "Fight mode ON" or "Fight mode OFF (defend only)")
    if UI.fightToggle then pcall(function() UI.fightToggle:Set(on) end) end
    if Panel then Panel.refresh() end
  end

  local function setTargetMode(mode)
    Settings.TargetMode = mode or "Nearest Player"
    if Panel then Panel.refresh() end
  end

  -- Hotkeys come from two places (WindUI keybinds and our own listener), so a
  -- second call for the same key within 0.25 s is ignored.
  local keyGate = {}
  local function gated(name, fn)
    local t = os.clock()
    if keyGate[name] and t - keyGate[name] < 0.25 then return end
    keyGate[name] = t
    fn()
  end
  local function toggleAI() gated("ai", function() setEnabled(not State.enabled) end) end
  local function toggleFight() gated("fight", function() setFightMode(not brain.cfg.fightMode) end) end
  local function friendKeyPressed() gated("friend", friendCurrentTarget) end

  local function playerNames()
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
      if p ~= LocalPlayer then names[#names + 1] = p.Name end
    end
    table.sort(names)
    return names
  end

  local function copyToClipboard(text)
    if type(setclipboard) == "function" then
      pcall(setclipboard, text)
      notify("Undying Hero AI", "Copied to clipboard")
    else
      print(text)
      notify("Undying Hero AI", "No clipboard: printed to console (F9)")
    end
  end

  local function statusText()
    local it = State.intent
    if not State.enabled then return "AI is OFF.  Press " .. Settings.ToggleKey .. " or flip the switch." end
    if not it then return "Starting..." end
    local d = it.debug or {}
    local tgtName = "none"
    if State.targetModel then tgtName = State.targetModel.Name end
    local route = d.route
    if type(route) ~= "string" or route == "" then route = "-" end
    return string.format(
      "State: %s\n%s\nTarget: %s   dist %.1f\nTactic: %s   ping %.0f ms\nP(hit) %.0f%%   route %s",
      tostring(it.state), tostring(it.reason or ""), tgtName, tonumber(d.dist) or 0, tostring(it.tactic or "-"),
      State.ping * 1000, (tonumber(d.pHit) or 0) * 100, route)
  end

  local function enemyText()
    local id = brain.targetId
    if not id then return "No target." end
    local r = brain:enemyReport(id)
    if not r then return "No data yet." end
    local beat = tonumber(r.nextBeatIn) or -1
    return string.format(
      "Evasive ready in %.1fs\nCounter %s (%.1fs)\nDash ready in %.1fs\nP(next is attack) %.0f%%   next beat %s\nAim uncertainty %.1f",
      tonumber(r.evasiveIn) or 0, r.hasCounter and "seen" or "not seen", tonumber(r.counterIn) or 0,
      tonumber(r.dashIn) or 0, (tonumber(r.pAttack) or 0) * 100,
      (beat >= 0) and string.format("%.2fs", beat) or "-", tonumber(r.uncertainty) or 0)
  end

  local function diagnosticsText()
    local ex = "unknown"
    pcall(function() if type(identifyexecutor) == "function" then ex = tostring((identifyexecutor())) end end)
    local vw, vh = viewport()
    return table.concat({
      "Undying Hero AI v" .. Brain.VERSION,
      "executor: " .. ex .. "   touch screen: " .. tostring(IS_TOUCH) .. "   screen: " .. math.floor(vw) .. "x" .. math.floor(vh),
      "menu: " .. (Window and "WindUI" or ("on-screen buttons (WindUI: " .. tostring(State.windUIError) .. ")")),
      "menu items that failed: " .. tostring(State.uiErrors),
      "VirtualInputManager: " .. tostring(VIM ~= nil) .. "   controls module: " .. tostring(Controls and true or false),
      "AI on: " .. tostring(State.enabled) .. "   runtime errors: " .. State.errors .. "   last: " .. tostring(State.lastError),
      "start-up: " .. table.concat(Boot.log, " > "),
    }, "\n")
  end

  -- Undo everything this script changed. Also used when start-up fails half way.
  local function cleanupRuntime()
    State.enabled = false
    pcall(Input.releaseAll)
    if State.controlsDisabled then
      pcall(setControls, true)
      State.controlsDisabled = false
    end
    pcall(function()
      local _, hum = getChar()
      if hum then hum:Move(Vector3.new(0, 0, 0), false); restoreAutoRotate(hum) end
    end)
    pcall(restoreCamera)
    for _, c in ipairs(State.conns) do pcall(function() c:Disconnect() end) end
    State.conns = {}
    pcall(function() RunService:UnbindFromRenderStep("UndyingHeroAI_Camera") end)
    pcall(function() RunService:UnbindFromRenderStep("UndyingHeroAI_Move") end)
    if State.highlight then pcall(function() State.highlight:Destroy() end) end
    if State.overlay then pcall(function() State.overlay:Destroy() end) end
    if Window then pcall(function() Window:Destroy() end) end
    if Panel then Panel.destroy() end
  end
  Boot.cleanup = cleanupRuntime

  ------------------------------------------------------------------------------
  -- WINDUI MENU (two download sources; if both fail, the on-screen panel
  -- below becomes the full menu)
  ------------------------------------------------------------------------------
  local WINDUI_URLS = {
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
  }

  local function httpGet(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" then return body end
    local req = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
      or (type(syn) == "table" and type(syn.request) == "function" and syn.request) or nil
    if req then
      local ok2, res = pcall(req, { Url = url, Method = "GET" })
      if ok2 and type(res) == "table" and type(res.Body) == "string" then return res.Body end
    end
    error("could not download it: " .. tostring(body), 0)
  end

  local function loadWindUI()
    if genv.UndyingHeroAI_NoWindUI == true then return nil, "turned off with UndyingHeroAI_NoWindUI" end
    if type(loadstring) ~= "function" then return nil, "this executor has no loadstring" end
    local lastErr = "unknown"
    for i, url in ipairs(WINDUI_URLS) do
      bootStage("downloading the WindUI menu (" .. i .. "/" .. #WINDUI_URLS .. ")")
      local ok, lib = pcall(function()
        local src = httpGet(url)
        if type(src) ~= "string" or #src < 1000 then
          error("download failed (" .. tostring(type(src) == "string" and #src or src) .. " bytes)", 0)
        end
        local fn, cerr = loadstring(src)
        if type(fn) ~= "function" then error("could not compile it: " .. tostring(cerr), 0) end
        return fn()
      end)
      if ok and type(lib) == "table" and type(lib.CreateWindow) == "function" then return lib end
      lastErr = ok and ("unexpected result: " .. type(lib)) or tostring(lib)
      warn("[UndyingHeroAI] WindUI from " .. url .. " failed: " .. lastErr)
    end
    return nil, lastErr
  end

  -- Every WindUI call goes through these: an element that fails is skipped
  -- (and counted) instead of stopping the rest of the menu.
  local DUMMY = setmetatable({}, { __index = function() return function() end end })

  local function safeTab(tab)
    if tab == DUMMY then return DUMMY end
    return setmetatable({}, { __index = function(_, method)
      return function(_, cfg)
        local f = tab[method]
        if type(f) ~= "function" then return DUMMY end
        local ok, el = pcall(f, tab, cfg)
        if ok then
          State.uiMade = State.uiMade + 1
          if el == nil then return DUMMY end
          return el
        end
        State.uiErrors = State.uiErrors + 1
        warn("[UndyingHeroAI] menu item failed (" .. tostring(method) .. " " .. tostring(cfg and cfg.Title) .. "): " .. tostring(el))
        return DUMMY
      end
    end })
  end

  local function newTab(cfg)
    local ok, tab = pcall(function() return Window:Tab(cfg) end)
    if not ok or tab == nil then
      -- an icon this WindUI version doesn't have can break a tab: retry without it
      ok, tab = pcall(function() return Window:Tab({ Title = cfg.Title }) end)
    end
    if not ok or tab == nil then
      State.uiErrors = State.uiErrors + 1
      warn("[UndyingHeroAI] tab failed: " .. tostring(cfg.Title))
      return safeTab(DUMMY)
    end
    return safeTab(tab)
  end

  local function brainToggle(tab, title, desc, key)
    return tab:Toggle({ Title = title, Desc = desc, Value = brain.cfg[key] and true or false,
      Callback = function(v) brain:configure({ [key] = v and true or false }); if Panel then Panel.refresh() end end })
  end

  local function brainSlider(tab, title, desc, key, lo, hi, stepSize, scale)
    scale = scale or 1
    local cur = tonumber(brain.cfg[key]) or lo
    local default = math.floor(cur * scale + 0.5)
    if default < lo then default = lo end
    if default > hi then default = hi end
    return tab:Slider({ Title = title, Desc = desc, Step = stepSize,
      Value = { Min = lo, Max = hi, Default = default },
      Callback = function(v) brain:configure({ [key] = (tonumber(v) or 0) / scale }) end })
  end

  local function buildUI()
    local vw, vh = viewport()
    local okWin, win = pcall(function()
      return WindUI:CreateWindow({
        Title = "Undying Hero AI",
        Icon = "bot",
        Author = "AI vs Players  |  v" .. Brain.VERSION,
        Folder = "UndyingHeroAI",
        Size = UDim2.fromOffset(math.floor(math.min(600, vw - 40)), math.floor(math.min(480, vh - 40))),
        Theme = "Dark",
        Transparent = true,
        SideBarWidth = IS_TOUCH and 150 or 190,
      })
    end)
    if not okWin or win == nil then
      State.windUIError = "window: " .. tostring(win)
      return
    end
    Window = win
    pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
    pcall(function()
      Window:EditOpenButton({ Title = "Undying Hero AI", Icon = "bot", CornerRadius = UDim.new(0, 12),
                              StrokeThickness = 2, Draggable = true, Enabled = true })
    end)

    -- MAIN
    local Main = newTab({ Title = "Main", Icon = "bot" })
    UI.status = Main:Paragraph({ Title = "Status", Desc = statusText() })
    UI.enabledToggle = Main:Toggle({ Title = "AI Enabled", Desc = "Master switch: camera, movement and key presses",
      Value = false, Callback = function(v) setEnabled(v) end })
    UI.keys.toggle = Main:Keybind({ Title = "AI on/off key", Desc = "Press to switch the AI on or off", Value = Settings.ToggleKey,
      Callback = function() toggleAI() end })
    UI.fightToggle = Main:Toggle({ Title = "Fight Mode", Desc = "Lock onto a target and fight it. Off = defend only",
      Value = brain.cfg.fightMode, Callback = function(v) setFightMode(v) end })
    UI.keys.fight = Main:Keybind({ Title = "Fight mode key", Desc = "Press to switch fight mode", Value = Settings.FightKey,
      Callback = function() toggleFight() end })
    UI.targetMode = Main:Dropdown({ Title = "Target Mode", Values = TARGET_MODES, Value = Settings.TargetMode,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        setTargetMode(v)
      end })
    Main:Toggle({ Title = "On-screen buttons", Desc = "The small AI / Fight / Friend / Menu panel on the left of the screen",
      Value = true, Callback = function(v) if Panel then Panel.setVisible(v and true or false) end end })
    Main:Button({ Title = "Panic: stop everything", Desc = "Releases every key and turns the AI off",
      Callback = function() setEnabled(false) end })

    -- COMBAT
    local Combat = newTab({ Title = "Combat", Icon = "swords" })
    Combat:Section({ Title = "Defense" })
    brainToggle(Combat, "Auto Block", "Hold F when an attack is coming", "autoBlock")
    brainToggle(Combat, "Auto Counter (Crossfire)", "Use move 4 to counter melee", "autoCounter")
    brainToggle(Combat, "Auto Dash / Evade", "Side dash out of projectiles and grabs", "autoDash")
    brainToggle(Combat, "Auto Evasive", "Q out of ragdoll when it matters", "autoEvasive")
    Combat:Section({ Title = "Offense" })
    brainToggle(Combat, "Use Moves (1-4)", "Grave Maker, Blast Breaker, Point Blank, Crossfire", "useSkills")
    brainToggle(Combat, "Use Awakening (G)", "Activate Unkillable when the bar is full", "useUltimate")
    brainToggle(Combat, "Combo Techs", "Twisted dash and Grave Maker loop", "useTechs")
    brainToggle(Combat, "Probe G when the bar can't be read", "Try G every few seconds in combat", "ultBlind")
    Combat:Section({ Title = "Personality" })
    brainSlider(Combat, "Aggression %", "How often it commits", "aggression", 0, 100, 1, 100)
    brainSlider(Combat, "Reaction time (ms)", "Delay before it reacts to an attack", "reactionTime", 0, 500, 10, 1000)
    brainSlider(Combat, "Notice chance %", "Chance to see each attack (lower = beatable)", "reactChance", 40, 100, 1, 100)
    brainSlider(Combat, "Retreat at HP %", "Kite and poke below this health", "retreatHp", 0, 60, 1, 100)
    brainSlider(Combat, "Engage radius", "Fight mode chases targets inside this", "engageRadius", 10, 400, 5, 1)
    brainSlider(Combat, "Detect radius", "Players inside this count as nearby", "detectRadius", 20, 500, 5, 1)

    -- EXPERIMENTAL
    local Exp = newTab({ Title = "Experimental", Icon = "flask-conical" })
    Exp:Paragraph({ Title = "Experimental systems",
      Desc = "Each one can be switched off to compare. They learn during the fight: the longer it fights you, the better it reads you." })
    brainToggle(Exp, "Ping-compensated prediction", "Aim where their hitbox will be when the move lands (ping + velocity + accel + dash model)", "expPrediction")
    brainSlider(Exp, "Extra lead (ms)", "Added to ping for Roblox interpolation", "extraLead", 0, 250, 5, 1000)
    brainToggle(Exp, "Hit-probability gate", "Only spend long cooldowns when P(hit) is high", "expHitGate")
    brainSlider(Exp, "Gate threshold %", "Minimum P(hit) to commit", "hitGate", 10, 95, 1, 100)
    brainToggle(Exp, "Enemy model", "Reads their actions, tracks their dash/evasive/counter cooldowns, baits counters, dumps combos when evasive is down", "expEnemyModel")
    brainToggle(Exp, "Anticipation", "Predicts their next action and attack rhythm, pre-blocks the beat", "expAnticipation")
    brainToggle(Exp, "Tactic learner", "UCB1 bandit learns which tactic works on each opponent", "expBandit")
    brainSlider(Exp, "Exploration", "How much the learner experiments", "banditC", 0, 200, 5, 100)
    brainToggle(Exp, "Danger-field navigation", "Samples 17 moves and avoids predicted hit zones", "expDangerField")
    brainToggle(Exp, "Wall-combo routing", "Positions so knockback pins them into walls", "expWallRouting")
    brainToggle(Exp, "Undying insurance", "Holds the awakening until HP is low (or a boss shows up) so the death-awakening revive is ready", "expUndyingInsurance")
    brainToggle(Exp, "Meat-shield positioning", "TSB is free-for-all: keeps its target between itself and the others so their shots hit each other", "expMeatShield")
    brainToggle(Exp, "Time-to-kill targeting", "Focuses the target it can kill fastest relative to its threat", "expTTKTargeting")
    Exp:Toggle({ Title = "Move confirmation", Desc = "Watches its own animations; a key press that never became a move (eaten by stun or lag) gets its cooldown refunded instead of idling",
      Value = Settings.ConfirmMoves, Callback = function(v) Settings.ConfirmMoves = v and true or false end })
    Exp:Toggle({ Title = "Director camera", Desc = "Cinematic side-on framing for recording", Value = Settings.DirectorCam,
      Callback = function(v) Settings.DirectorCam = v and true or false; if not v then pcall(restoreCamera) end end })
    Exp:Button({ Title = "Forget learned data", Desc = "Reset enemy models and tactic stats",
      Callback = function() brain:forget(); notify("Undying Hero AI", "Learned data cleared") end })

    -- CAMERA & MOVEMENT
    local Cam = newTab({ Title = "Camera & Movement", Icon = "camera" })
    brainToggle(Cam, "Camera Lock", "Keep the camera on the target", "cameraLock")
    brainToggle(Cam, "Face Target", "Turn the character to face the target", "faceTarget")
    brainToggle(Cam, "Strafe", "Circle the target instead of walking straight in", "strafe")
    Cam:Slider({ Title = "Camera smoothing %", Step = 1, Value = { Min = 0, Max = 95, Default = math.floor(Settings.CameraSmoothing * 100) },
      Callback = function(v) Settings.CameraSmoothing = (tonumber(v) or 0) / 100 end })
    Cam:Slider({ Title = "Aim height", Step = 0.5, Value = { Min = 0, Max = 6, Default = Settings.CameraHeight },
      Callback = function(v) Settings.CameraHeight = tonumber(v) or 0 end })
    Cam:Dropdown({ Title = "Movement method", Values = { "Humanoid:Move", "WASD Keys" }, Value = Settings.MovementMethod,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        Settings.MovementMethod = v or "Humanoid:Move"
        Input.releaseAll()
        if State.enabled then
          setControls(Settings.MovementMethod ~= "Humanoid:Move")
          State.controlsDisabled = Settings.MovementMethod == "Humanoid:Move"
        end
      end })
    Cam:Slider({ Title = "Brain rate (Hz)", Step = 1, Value = { Min = 10, Max = 60, Default = Settings.BrainHz },
      Callback = function(v) Settings.BrainHz = math.max(5, tonumber(v) or 30) end })

    -- TARGETS
    local Targets = newTab({ Title = "Targets", Icon = "crosshair" })
    UI.playerDropdown = Targets:Dropdown({ Title = "Selected player", Desc = "Used by the 'Selected Player' target mode",
      Values = playerNames(), AllowNone = true,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        Settings.SelectedPlayer = v
      end })
    Targets:Button({ Title = "Refresh player list",
      Callback = function() pcall(function() UI.playerDropdown:Refresh(playerNames()) end) end })
    Targets:Toggle({ Title = "Highlight target", Value = Settings.HighlightTarget,
      Callback = function(v) Settings.HighlightTarget = v and true or false; if not v then pcall(updateHighlight, nil) end end })
    UI.nearby = Targets:Paragraph({ Title = "Nearby", Desc = "-" })

    -- FRIENDS
    local Friends = newTab({ Title = "Friends", Icon = "users" })
    Friends:Paragraph({ Title = "Friends are safe",
      Desc = "The AI never targets or locks onto a friend, and holds any M1, move or Awakening that would hit a friend standing near its target." })
    Friends:Toggle({ Title = "Never attack friends", Desc = "Off = friends are treated like everyone else",
      Value = Settings.ProtectFriends, Callback = function(v)
        Settings.ProtectFriends = v and true or false
        if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
      end })
    UI.friendPick = Friends:Dropdown({ Title = "Player", Desc = "Someone in this server", Values = playerNames(), AllowNone = true,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        Settings.FriendPick = v
      end })
    Friends:Button({ Title = "Add as friend", Callback = function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, true) else notify("Undying Hero AI", "Pick a player first") end
    end })
    Friends:Button({ Title = "Remove from friends", Callback = function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, false) else notify("Undying Hero AI", "Pick a player first") end
    end })
    Friends:Button({ Title = "Friend my current target", Desc = "Whoever the AI is locked onto right now",
      Callback = friendCurrentTarget })
    UI.keys.friend = Friends:Keybind({ Title = "Friend-target key", Desc = "Press to friend whoever the AI is locked onto",
      Value = Settings.FriendKey, Callback = function() friendKeyPressed() end })
    Friends:Toggle({ Title = "My Roblox friends count as friends", Desc = "Checks each player against your Roblox friends list",
      Value = Settings.RobloxFriendsAreFriends, Callback = function(v) Settings.RobloxFriendsAreFriends = v and true or false end })
    Friends:Button({ Title = "Clear all friends", Callback = function()
      Settings.Friends = {}
      saveFriends()
      if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
      if Panel then Panel.refresh() end
      notify("Undying Hero AI", "Friends list cleared")
    end })
    UI.friends = Friends:Paragraph({ Title = "Friends", Desc = friendsText() })

    -- DEBUG
    local Debug = newTab({ Title = "Debug", Icon = "bug" })
    Debug:Toggle({ Title = "Overlay above my character", Value = Settings.Overlay,
      Callback = function(v) Settings.Overlay = v and true or false end })
    UI.enemy = Debug:Paragraph({ Title = "Enemy model (current target)", Desc = "-" })
    Debug:Toggle({ Title = "Animation logger", Desc = "Prints animation ids it doesn't know (F9)", Value = Settings.AnimLogger,
      Callback = function(v) Settings.AnimLogger = v and true or false end })
    Debug:Button({ Title = "Copy logged animation ids", Callback = function()
      local list = {}
      for _, e in pairs(State.unknownAnims) do list[#list + 1] = e end
      copyToClipboard(HttpService:JSONEncode(list))
    end })
    Debug:Button({ Title = "Copy fight telemetry (JSON)", Callback = function()
      copyToClipboard(HttpService:JSONEncode(brain:telemetry()))
    end })
    Debug:Button({ Title = "Copy diagnostics", Desc = "Executor, menu and error info, for bug reports",
      Callback = function() copyToClipboard(diagnosticsText()) end })

    pcall(function() Window:SelectTab(1) end)
  end

  ------------------------------------------------------------------------------
  -- ON-SCREEN PANEL: big tappable buttons. Shown on phones and tablets, and
  -- whenever WindUI can't load (then it also gets the camera and friend
  -- controls). Drag it by the title; "-" folds it to one line.
  ------------------------------------------------------------------------------
  local COLORS = {
    bg = Color3.fromRGB(18, 20, 28), bar = Color3.fromRGB(32, 36, 50), text = Color3.fromRGB(235, 237, 245),
    dim = Color3.fromRGB(190, 195, 210), on = Color3.fromRGB(40, 150, 84), off = Color3.fromRGB(165, 50, 56),
    btn = Color3.fromRGB(52, 58, 80), accent = Color3.fromRGB(255, 196, 70),
  }

  local function buildPanel(full)
    local P = { buttons = {}, visible = true, collapsed = false, full = full }
    local W, BTN_H, GAP, TITLE_H, STATUS_H = 220, 34, 6, 30, full and 64 or 44
    local keys = { "AI", "Fight", "Friend", "Target" }
    if Window then keys[#keys + 1] = "Menu" end
    if full then
      keys[#keys + 1] = "CamLock"
      keys[#keys + 1] = "Player"
      keys[#keys + 1] = "AddFriend"
      keys[#keys + 1] = "RemoveFriend"
    end
    local bodyH = #keys * (BTN_H + GAP) + STATUS_H + 10

    local sg = newScreenGui("UndyingHeroAI_Panel", 60)
    P.gui = sg
    local _, vh = viewport()
    local scale = vh / 620
    if scale > 1.1 then scale = 1.1 end
    if scale < 0.6 then scale = 0.6 end
    local root = mk("Frame", { Name = "Panel", Position = UDim2.new(0, 12, 0.22, 0), Size = UDim2.fromOffset(W, TITLE_H + bodyH),
      BackgroundColor3 = COLORS.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Active = true }, sg)
    corner(root, 10)
    mk("UIStroke", { Color = COLORS.accent, Thickness = 1.5, Transparency = 0.35 }, root)
    mk("UIScale", { Scale = scale }, root)
    P.frame = root

    local title = mk("TextButton", { Name = "Title", Size = UDim2.new(1, 0, 0, TITLE_H), BackgroundColor3 = COLORS.bar,
      BorderSizePixel = 0, AutoButtonColor = false, Text = "  Undying Hero AI", TextXAlignment = Enum.TextXAlignment.Left,
      Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = COLORS.accent }, root)
    corner(title, 10)
    local fold = mk("TextButton", { Name = "Fold", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 3),
      Size = UDim2.fromOffset(26, 24), BackgroundTransparency = 1, Text = "-", Font = Enum.Font.GothamBold,
      TextSize = 20, TextColor3 = COLORS.text }, root)
    local body = mk("Frame", { Name = "Body", Position = UDim2.fromOffset(0, TITLE_H), Size = UDim2.new(1, 0, 0, bodyH),
      BackgroundTransparency = 1 }, root)
    P.title, P.body = title, body

    local y = 8
    for _, key in ipairs(keys) do
      local b = mk("TextButton", { Name = key, Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, BTN_H),
        BackgroundColor3 = COLORS.btn, BorderSizePixel = 0, AutoButtonColor = true, Text = key,
        Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = COLORS.text }, body)
      corner(b, 8)
      mk("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, b)
      mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
      P.buttons[key] = b
      y = y + BTN_H + GAP
    end
    P.status = mk("TextLabel", { Name = "Status", Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, STATUS_H),
      BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = COLORS.dim,
      TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, body)

    local function statusLine()
      if not State.enabled then return "Off. Tap AI to start." end
      local it = State.intent
      local tgt = State.targetModel and State.targetModel.Name or "no target"
      local s = tostring(it and it.state or "starting") .. "  |  " .. tgt
      if full then
        local fr = friendNames()
        s = s .. "\nFriends: " .. (#fr > 0 and table.concat(fr, ", ") or "none")
      end
      return s
    end

    function P.refresh()
      pcall(function()
        local b = P.buttons
        b.AI.Text = State.enabled and "AI: ON" or "AI: OFF"
        b.AI.BackgroundColor3 = State.enabled and COLORS.on or COLORS.off
        b.Fight.Text = brain.cfg.fightMode and "FIGHT MODE: ON" or "FIGHT MODE: OFF (defend)"
        b.Fight.BackgroundColor3 = brain.cfg.fightMode and COLORS.on or COLORS.btn
        b.Friend.Text = "FRIEND MY TARGET"
        b.Target.Text = "TARGET: " .. Settings.TargetMode
        if b.Menu then b.Menu.Text = "OPEN / CLOSE MENU" end
        if b.CamLock then b.CamLock.Text = "CAMERA LOCK: " .. (brain.cfg.cameraLock and "ON" or "OFF") end
        if b.Player then b.Player.Text = "PLAYER: " .. (Settings.FriendPick or "tap to pick") end
        if b.AddFriend then b.AddFriend.Text = "ADD PLAYER AS FRIEND" end
        if b.RemoveFriend then b.RemoveFriend.Text = "REMOVE PLAYER FROM FRIENDS" end
        P.title.Text = P.collapsed and ("  AI: " .. (State.enabled and "ON" or "OFF") .. "  |  Undying Hero")
          or "  Undying Hero AI"
        P.status.Text = statusLine()
      end)
    end

    function P.setVisible(v)
      P.visible = v and true or false
      pcall(function() sg.Enabled = P.visible end)
    end

    function P.destroy()
      pcall(function() sg:Destroy() end)
    end

    local function on(key, fn)
      local b = P.buttons[key]
      if not b then return end
      local handler = function()
        local ok, err = pcall(fn)
        if not ok then warn("[UndyingHeroAI] button " .. key .. ": " .. tostring(err)) end
        P.refresh()
      end
      local ok = pcall(function() track(b.Activated:Connect(handler)) end)
      if not ok then pcall(function() track(b.MouseButton1Click:Connect(handler)) end) end
    end

    on("AI", function() setEnabled(not State.enabled) end)
    on("Fight", function() setFightMode(not brain.cfg.fightMode) end)
    on("Friend", friendCurrentTarget)
    on("Target", function()
      local i = 1
      for k, m in ipairs(TARGET_MODES) do if m == Settings.TargetMode then i = k end end
      setTargetMode(TARGET_MODES[i % #TARGET_MODES + 1])
      if UI.targetMode then pcall(function() UI.targetMode:Select(Settings.TargetMode) end) end
    end)
    on("Menu", function() if Window then Window:Toggle() end end)
    on("CamLock", function() brain:configure({ cameraLock = not brain.cfg.cameraLock }) end)
    on("Player", function()
      local names = playerNames()
      if #names == 0 then
        Settings.FriendPick = nil
        notify("Undying Hero AI", "No other players in this server")
        return
      end
      local i = 0
      for k, n in ipairs(names) do if n == Settings.FriendPick then i = k end end
      Settings.FriendPick = names[i % #names + 1]
      Settings.SelectedPlayer = Settings.FriendPick   -- also used by the "Selected Player" target mode
    end)
    on("AddFriend", function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, true)
      else notify("Undying Hero AI", "Tap PLAYER to pick someone first") end
    end)
    on("RemoveFriend", function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, false)
      else notify("Undying Hero AI", "Tap PLAYER to pick someone first") end
    end)

    pcall(function()
      track(fold.Activated:Connect(function()
        P.collapsed = not P.collapsed
        body.Visible = not P.collapsed
        root.Size = UDim2.fromOffset(W, P.collapsed and TITLE_H or (TITLE_H + bodyH))
        fold.Text = P.collapsed and "+" or "-"
        P.refresh()
      end))
    end)

    -- drag by the title bar (mouse or finger)
    pcall(function()
      local dragging, dragStart, startPos = false, nil, nil
      track(title.InputBegan:Connect(function(input)
        local ty = input.UserInputType
        if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then
          dragging, dragStart, startPos = true, input.Position, root.Position
        end
      end))
      track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local ty = input.UserInputType
        if ty == Enum.UserInputType.MouseMovement or ty == Enum.UserInputType.Touch then
          local d = input.Position - dragStart
          root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
      end))
      track(UserInputService.InputEnded:Connect(function(input)
        local ty = input.UserInputType
        if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then dragging = false end
      end))
    end)

    P.refresh()
    return P
  end

  ------------------------------------------------------------------------------
  -- Build the menus
  ------------------------------------------------------------------------------
  local lib, why = loadWindUI()
  if lib then
    WindUI = lib
    bootStage("building the WindUI menu")
    local okUI, errUI = pcall(buildUI)
    if not okUI then
      State.windUIError = "build: " .. tostring(errUI)
      warn("[UndyingHeroAI] WindUI build failed: " .. tostring(errUI))
    end
    if Window and State.uiMade < 5 then
      State.windUIError = "only " .. State.uiMade .. " menu items worked"
      pcall(function() Window:Destroy() end)
      Window = nil
    end
  else
    State.windUIError = why
  end

  bootStage("building the on-screen buttons")
  local fullPanel = Window == nil
  local okPanel, panelOrErr = pcall(buildPanel, fullPanel)
  if okPanel then
    Panel = panelOrErr
    -- shown on every device, so there is always something on screen even if
    -- the WindUI window fails to draw (it can be hidden from the Main tab)
    Panel.setVisible(true)
  else
    warn("[UndyingHeroAI] on-screen buttons failed: " .. tostring(panelOrErr))
  end
  if not Window and not Panel then
    error("neither the WindUI menu nor the on-screen buttons could be built (WindUI: "
      .. tostring(State.windUIError) .. ")", 0)
  end

  ------------------------------------------------------------------------------
  -- Wiring
  ------------------------------------------------------------------------------
  bootStage("connecting")


  -- our own hotkey listener: works with and without WindUI
  local function keyFor(which, default)
    local v = nil
    pcall(function() v = UI.keys[which] and UI.keys[which].Value end)
    if type(v) == "string" and v ~= "" then return v end
    return default
  end
  track(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    pcall(function()
      if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
      if UserInputService:GetFocusedTextBox() then return end
      local name = input.KeyCode.Name
      local sent = Input.sentAt[name]
      if sent and os.clock() - sent < 0.3 then return end   -- a key the AI itself pressed
      if name == keyFor("toggle", Settings.ToggleKey) then toggleAI()
      elseif name == keyFor("fight", Settings.FightKey) then toggleFight()
      elseif name == keyFor("friend", Settings.FriendKey) then friendKeyPressed()
      elseif name == "RightShift" and not Window and Panel then Panel.setVisible(not Panel.visible) end
    end)
  end))

  track(RunService.Heartbeat:Connect(function(dt)
    local ok, err = pcall(step, dt)
    if not ok then
      State.errors = State.errors + 1
      State.lastError = tostring(err)
      if State.errors % 60 == 1 then warn("[UndyingHeroAI] step error: " .. tostring(err)) end
    end
  end))

  RunService:BindToRenderStep("UndyingHeroAI_Camera", Enum.RenderPriority.Camera.Value + 1, function(dt)
    pcall(cameraStep, dt)
  end)
  RunService:BindToRenderStep("UndyingHeroAI_Move", Enum.RenderPriority.Input.Value + 1, function()
    pcall(moveStep)
  end)

  track(LocalPlayer.CharacterAdded:Connect(function()
    State.savedAutoRotate = nil
    State.overlay = nil
    State.awakenedUntil = 0
    State.selfRagdolled = false
    brain.myLastHp = nil
    brain.route = nil
    Input.releaseAll()
    if State.enabled and Settings.MovementMethod == "Humanoid:Move" then
      task.delay(0.5, function() if State.enabled then setControls(false) end end)
    end
  end))

  local function refreshPlayers()
    if UI.playerDropdown then pcall(function() UI.playerDropdown:Refresh(playerNames()) end) end
    if UI.friendPick then pcall(function() UI.friendPick:Refresh(playerNames()) end) end
    if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
    if Panel then Panel.refresh() end
  end
  track(Players.PlayerAdded:Connect(refreshPlayers))
  track(Players.PlayerRemoving:Connect(function(p)
    if p.Name == Settings.SelectedPlayer then Settings.SelectedPlayer = nil end
    if p.Name == Settings.FriendPick then Settings.FriendPick = nil end
    task.defer(refreshPlayers)
  end))

  -- UI readouts at 4 Hz
  local uiAcc = 0
  track(RunService.Heartbeat:Connect(function(dt)
    uiAcc = uiAcc + dt
    if uiAcc < 0.25 then return end
    uiAcc = 0
    if UI.status then pcall(function() UI.status:SetDesc(statusText()) end) end
    if UI.enemy then pcall(function() UI.enemy:SetDesc(enemyText()) end) end
    if Panel and Panel.visible then Panel.refresh() end
    if UI.nearby then
      pcall(function()
        local _, _, root = getChar()
        if not root then return end
        local rows = {}
        for _, p in ipairs(Players:GetPlayers()) do
          local c = p.Character
          local r = c and c:FindFirstChild("HumanoidRootPart")
          if p ~= LocalPlayer and r then
            local d = (r.Position - root.Position).Magnitude
            if d <= brain.cfg.detectRadius then
              rows[#rows + 1] = string.format("%s  %.0f studs%s", p.Name, d, isFriend(p) and "  (friend)" or "")
            end
          end
        end
        UI.nearby:SetDesc(#rows > 0 and table.concat(rows, "\n") or ("Nobody within " .. tostring(brain.cfg.detectRadius) .. " studs"))
      end)
    end
  end))

  local function destroy()
    pcall(setEnabled, false)
    cleanupRuntime()
    pcall(function() if Boot.gui then Boot.gui:Destroy() end end)
    Boot.gui, Boot.frame, Boot.label = nil, nil, nil
    genv.UndyingHeroAI = nil
  end

  genv.UndyingHeroAI = {
    Brain = Brain, brain = brain, Settings = Settings, State = State, AnimDB = AnimDB, Input = Input,
    Panel = Panel, Boot = Boot, Window = Window,
    SetEnabled = setEnabled, SetFightMode = setFightMode, SetFriend = setFriend, Destroy = destroy,
    Diagnostics = diagnosticsText,
  }

  bootDone()
  bootStage("ready")
  if Window then
    notify("Undying Hero AI", "Loaded v" .. Brain.VERSION .. "  |  buttons on the left" .. (IS_TOUCH and "" or ", RightShift = menu"))
  else
    notify("Undying Hero AI", "Menu couldn't load, so the on-screen buttons are the menu. (" .. tostring(State.windUIError) .. ")")
  end
end

local mainOk, mainErr = pcall(main)
if not mainOk then
  local ex = "unknown executor"
  pcall(function() if type(identifyexecutor) == "function" then ex = tostring((identifyexecutor())) end end)
  Boot.report = "Undying Hero AI v" .. Brain.VERSION .. " could not start\nexecutor: " .. ex
    .. "\nstep: " .. tostring(Boot.stage) .. "\nerror: " .. tostring(mainErr)
    .. "\nsteps: " .. table.concat(Boot.log, " > ")
  warn("[UndyingHeroAI] " .. Boot.report)
  if type(Boot.cleanup) == "function" then pcall(Boot.cleanup) end
  bootBox("Undying Hero AI could not start.\nStep: " .. tostring(Boot.stage) .. "\nError: " .. tostring(mainErr)
    .. "\n\nTap Copy error and send it to whoever gave you the script.", true)
end

-- END OF UndyingHeroAI.lua  (if your copy doesn't end with this line, it was cut off: copy it again)
