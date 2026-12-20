-- Brain spec: runs on the real Luau VM. tests/run_luau.sh prepends the
-- BRAIN section extracted from UndyingHeroAI.lua as `local Brain = ...`.

local passed, failed = 0, 0
local function check(name, cond, extra)
  if cond then
    passed = passed + 1
  else
    failed = failed + 1
    print("FAIL  " .. name .. (extra and ("  -> " .. tostring(extra)) or ""))
  end
end

local function v(x, y, z) return { x = x, y = y or 3, z = z } end

local function me(t)
  t = t or {}
  return {
    id = 0, pos = t.pos or v(0, 3, 0), vel = t.vel or v(0, 0, 0), look = { x = 0, z = -1 },
    hp = t.hp or 100, maxHp = 100, ult = t.ult or 0, awakened = t.awakened or false,
    stunned = false, ragdolled = t.ragdolled or false, busy = false, blocking = false,
  }
end

local function foe(id, x, z, extra)
  local o = { id = id, name = "Bot" .. id, class = "bot", targetable = true,
    pos = v(x, 3, z), vel = v(0, 0, 0), look = { x = 0, z = 1 }, hp = 100, maxHp = 100 }
  if extra then for k, val in pairs(extra) do o[k] = val end end
  -- by default face the AI at the origin
  if not (extra and extra.look) then
    local l = math.sqrt(x * x + z * z)
    if l > 0 then o.look = { x = -x / l, z = -z / l } end
  end
  return o
end

local function snap(t, self, others, extra)
  local s = { t = t, ping = 0, self = self, others = others or {}, projectiles = {} }
  if extra then for k, val in pairs(extra) do s[k] = val end end
  return s
end

-- 1. idle
do
  local b = Brain.new({ seed = 1 })
  local it = b:update(snap(0, me(), {}), 0.05)
  check("idle state", it.state == "IDLE", it.state)
  check("idle no input", not it.m1 and not it.block and it.dash == nil and it.skill == nil)
end

-- 2. approach a far target
do
  local b = Brain.new({ seed = 2, expBandit = false, autoDash = false, useSkills = false })
  local it = b:update(snap(0, me(), { foe(1, 0, -40) }), 0.05)
  check("approach state", it.state == "APPROACH", it.state)
  check("approach moves toward target", it.move.z < -0.5, it.move.z)
  check("approach looks at target", it.lookAt and math.abs(it.lookAt.z + 40) < 1, it.lookAt and it.lookAt.z)
  check("target id", it.targetId == 1)
end

-- 3. counter, then block once the counter is on cooldown
do
  local b = Brain.new({ seed = 3, reactChance = 1, reactionTime = 0.1 })
  local o = foe(1, 0, -3, { attacking = true, attackKind = "melee", attackRange = 6, action = "m1" })
  b:update(snap(0.0, me(), { o }), 0.05)
  local it = b:update(snap(0.15, me(), { foe(1, 0, -3, { attacking = true, attackKind = "melee", attackRange = 6, action = "m1" }) }), 0.05)
  check("counter first", it.skill == 4 and it.state == "COUNTER", it.state)
  -- later attack while counter is on cooldown
  local t = 3
  b:update(snap(t, me(), { foe(1, 0, -3, { attacking = true, attackKind = "melee", attackRange = 6, action = "skill" }) }), 0.05)
  local it2 = b:update(snap(t + 0.15, me(), { foe(1, 0, -3, { attacking = true, attackKind = "melee", attackRange = 6, action = "skill" }) }), 0.05)
  check("block when counter down", it2.block == true and it2.state == "BLOCK", it2.state)
end

-- 4. reaction time is respected
do
  local b = Brain.new({ seed = 4, reactChance = 1, reactionTime = 0.3 })
  local it = b:update(snap(0, me(), { foe(1, 0, -3, { attacking = true, attackRange = 6 }) }), 0.05)
  check("no instant reaction", it.skill ~= 4 and not it.block, it.state)
end

-- 5. guard break vs a blocker
do
  local b = Brain.new({ seed = 5, expBandit = false })
  local it = b:update(snap(0, me(), { foe(1, 0, -3, { blocking = true, action = "block" }) }), 0.05)
  check("guard break with unblockable", it.skill == 1, it.state .. " " .. tostring(it.skill))
end

-- 6. ping-compensated aim leads a moving target
do
  local b = Brain.new({ seed = 6, autoDash = false, useSkills = false })
  local o1 = foe(1, 0, -20, { vel = v(20, 0, 0) })
  b:update(snap(0, me(), { o1 }, { ping = 0.2 }), 0.05)
  local o2 = foe(1, 1, -20, { vel = v(20, 0, 0) })
  local it = b:update(snap(0.05, me(), { o2 }, { ping = 0.2 }), 0.05)
  check("prediction leads", it.lookAt.x > 4.5, it.lookAt.x)
  local b2 = Brain.new({ seed = 6, autoDash = false, useSkills = false, expPrediction = false })
  b2:update(snap(0, me(), { o1 }, { ping = 0.2 }), 0.05)
  local it2 = b2:update(snap(0.05, me(), { foe(1, 1, -20, { vel = v(20, 0, 0) }) }, { ping = 0.2 }), 0.05)
  check("prediction off aims at body", math.abs(it2.lookAt.x - 1) < 0.01, it2.lookAt.x)
end

-- 7. enemy model: once their evasive is burned, dump the full combo
do
  local b = Brain.new({ seed = 7, expBandit = false })
  b:update(snap(0, me(), { foe(1, 0, -3, { action = "evasive" }) }), 0.05)
  local it = b:update(snap(0.6, me(), { foe(1, 0, -3) }), 0.05)
  check("dump when evasive down", b.route and b.route.name == "dump", b.route and b.route.name)
  check("dump starts with m1", it.m1 == true)
  local b2 = Brain.new({ seed = 7, expBandit = false })
  b2:update(snap(0, me(), { foe(1, 0, -3) }), 0.05)
  check("twisted when evasive up", b2.route and b2.route.name == "twisted", b2.route and b2.route.name)
end

-- 8. dodge a projectile
do
  local b = Brain.new({ seed = 8, reactChance = 1, reactionTime = 0.0 })
  local p = { id = 9, pos = v(-20, 3, 0.5), vel = v(60, 0, 0), radius = 1 }
  local it = b:update(snap(0, me(), { foe(1, -30, 0) }, { projectiles = { p } }), 0.05)
  check("side dash vs projectile", it.dash == "left" or it.dash == "right", tostring(it.dash) .. " " .. it.state)
end

-- 9. evasive out of ragdoll
do
  local b = Brain.new({ seed = 9 })
  local it = b:update(snap(0, me({ ragdolled = true }), { foe(1, 0, -5) }), 0.05)
  check("evasive when ragdolled", it.evasive == true and it.state == "RECOVER", it.state)
  local it2 = b:update(snap(1, me({ ragdolled = true }), { foe(1, 0, -5) }), 0.05)
  check("evasive has cooldown", it2.evasive == false)
end

-- 10. low HP kites
do
  local b = Brain.new({ seed = 10 })
  local it = b:update(snap(0, me({ hp = 10 }), { foe(1, 0, -8) }), 0.05)
  check("kite at low hp", it.state == "KITE", it.state)
  check("kite moves away", it.move.z > 0, it.move.z)
end

-- 11. awakening when the bar is full
do
  local b = Brain.new({ seed = 11, expUndyingInsurance = false })
  local it = b:update(snap(0, me({ ult = 100 }), { foe(1, 0, -10) }), 0.05)
  check("awaken at 100", it.ult == true and it.state == "AWAKEN", it.state)
  -- Undying insurance: hold the bar at high HP, spend it when HP gets low
  local b2 = Brain.new({ seed = 11, useSkills = false, autoDash = false })
  local held = b2:update(snap(0, me({ ult = 100 }), { foe(1, 0, -10) }), 0.05)
  check("insurance holds ult at full hp", held.ult ~= true, held.state)
  local spent = b2:update(snap(0.5, me({ ult = 100, hp = 35 }), { foe(1, 0, -10) }), 0.05)
  check("insurance spends ult at low hp", spent.ult == true, spent.state)
end

-- 12. anticipation pre-blocks a rhythmic attacker
do
  local b = Brain.new({ seed = 12, reactChance = 1, autoCounter = false, expBandit = false })
  local t = 0
  local hits = 0
  -- five m1 beats every 0.5s, each 0.2s long, then idle until the next beat
  for beat = 0, 5 do
    for step = 0, 9 do
      t = beat * 0.5 + step * 0.05
      local attacking = step < 4
      local o = foe(1, 0, -4, { attacking = attacking, attackRange = 6, action = attacking and "m1" or nil })
      local it = b:update(snap(t, me(), { o }), 0.05)
      if not attacking and it.block and it.state == "BLOCK" and it.reason == "pre-blocking their rhythm" then hits = hits + 1 end
    end
  end
  check("anticipation fires", b.stats.anticipations > 0, b.stats.anticipations)
end

-- 13. bandit explores different tactics across episodes
do
  local b = Brain.new({ seed = 13, episodeLength = 1 })
  local seen = {}
  for i = 0, 60 do
    local it = b:update(snap(i * 0.1, me(), { foe(1, 0, -12) }), 0.1)
    seen[it.tactic] = true
  end
  local n = 0
  for _ in pairs(seen) do n = n + 1 end
  check("bandit explores", n >= 3, n)
end

-- 14. determinism
do
  local function run()
    local b = Brain.new({ seed = 99 })
    local out = {}
    for i = 0, 40 do
      local o = foe(1, math.sin(i * 0.3) * 6, -6 + math.cos(i * 0.2) * 3, { attacking = (i % 7 == 0), attackRange = 6 })
      local it = b:update(snap(i * 0.05, me(), { o }), 0.05)
      out[#out + 1] = it.state .. (it.skill or 0) .. tostring(it.m1) .. tostring(it.block) .. string.format("%.3f", it.move.x)
    end
    return table.concat(out, "|")
  end
  check("deterministic", run() == run())
end

-- 15. fight mode off -> guard only
do
  local b = Brain.new({ seed = 15, fightMode = false })
  local it = b:update(snap(0, me(), { foe(1, 0, -3) }), 0.05)
  check("guard mode", it.state == "GUARD" and not it.m1 and it.skill == nil, it.state)
end

-- 16. bait a known counter user
do
  local b = Brain.new({ seed = 16, expBandit = false })
  b:update(snap(0, me(), { foe(1, 0, -9, { action = "counter", countering = true }) }), 0.05)
  b:update(snap(0.8, me(), { foe(1, 0, -9) }), 0.05)
  -- counter is now on their (estimated) cooldown -> not baiting
  local it = b:update(snap(1.0, me(), { foe(1, 0, -9) }), 0.05)
  check("no bait while their counter is down", it.state ~= "BAIT", it.state)
  local it2 = b:update(snap(40, me(), { foe(1, 0, -9) }), 0.05)
  check("bait once their counter is back", it2.state == "BAIT", it2.state)
end

-- 17. hit gate refuses a hopeless long shot
do
  local b = Brain.new({ seed = 17, hitGate = 0.99, expBandit = false, expEnemyModel = false, autoDash = false, aggression = 1 })
  local o = foe(1, 0, -40)
  b:update(snap(0, me(), { o }, { ping = 0.4 }), 0.05)
  local it = b:update(snap(0.05, me(), { foe(1, 6, -15, { vel = v(120, 0, 0) }) }, { ping = 0.4 }), 0.05)
  check("gate skips", b.stats.gatedSkips > 0, b.stats.gatedSkips)
end

-- 18. telemetry
do
  local b = Brain.new({ seed = 18 })
  b:update(snap(0, me(), { foe(1, 0, -3) }), 0.05)
  local tl = b:telemetry()
  check("telemetry", tl.stats and tl.version == Brain.VERSION)
  check("enemy report", b:enemyReport(1) ~= nil)
end

-- 19. trade check: their M1 windup is already showing, ours would land late -> guard
do
  local b = Brain.new({ seed = 19, expBandit = false, autoCounter = false, reactionTime = 0.5 })
  b:update(snap(0, me(), { foe(1, 0, -3, { action = "m1", attacking = true, attackKind = "melee", attackRange = 5 }) }, { ping = 0.1 }), 0.05)
  local it = b:update(snap(0.03, me(), { foe(1, 0, -3, { action = "m1", attacking = true, attackKind = "melee", attackRange = 5 }) }, { ping = 0.1 }), 0.05)
  check("trade check blocks instead of swinging", it.block and not it.m1, it.state .. " " .. tostring(it.reason))
end

-- 20. move confirmation: a press that never became a move is refunded
do
  local b = Brain.new({ seed = 20, expBandit = false, autoDash = false, aggression = 1, expHitGate = false })
  local function self2(t) local m = me(t); m.busyKnown = true; m.actionAt = -10; return m end
  local fired = nil
  for i = 0, 10 do
    local it = b:update(snap(i * 0.05, self2(), { foe(1, 0, -14) }), 0.05)
    if it.skill then fired = it.skill; break end
  end
  check("skill pressed", fired ~= nil)
  local key = fired and b.kit.moves[fired].key
  local before = key and b.ready[key] or 0
  b:update(snap(1.0, self2(), { foe(1, 0, -14) }), 0.05)
  check("dropped press refunded", key ~= nil and (b.ready[key] or 0) < before and (b.stats.dropped or 0) >= 1, b.stats.dropped)
end

-- 21. wake-up guard: hold block while stunned next to an enemy
do
  local b = Brain.new({ seed = 21 })
  local m = me(); m.stunned = true
  local it = b:update(snap(0, m, { foe(1, 0, -3) }), 0.05)
  check("wake-up guard holds block while stunned", it.block == true and it.state == "RECOVER", it.state)
end

-- 22. routes degrade to a full string when the extenders are on cooldown
do
  local b = Brain.new({ seed = 22 })
  for _, mv in ipairs(b.kit.moves) do b.ready[mv.key] = 999 end
  check("route falls back to short", b:_routeFor(me(), true) == "short")
  b.ready = {}
  check("dump when their evasive is down", b:_routeFor(me(), false) == "dump")
end

-- 23. friends: never targeted, never a threat, never hit
do
  local b = Brain.new({ seed = 23, expBandit = false, autoDash = false, aggression = 1, expHitGate = false })
  local pal = foe(7, 0, -3, { friendly = true, action = "m1", attacking = true, attackKind = "melee", attackRange = 5 })
  local it = b:update(snap(0, me(), { pal }), 0.05)
  check("friend is not targeted", it.targetId == nil, it.targetId)
  check("friend is not attacked", not it.m1 and it.skill == nil and not it.ult, it.state)
  check("friend's swing is not treated as a threat", not it.block, it.state)

  -- an enemy with a friend standing right next to it: no swing, no skill
  local b2 = Brain.new({ seed = 24, expBandit = false, autoDash = false, aggression = 1, expHitGate = false, reactionTime = 0 })
  local hits = 0
  for i = 0, 40 do
    local it2 = b2:update(snap(i * 0.05, me(), { foe(1, 0, -4), foe(8, 1.5, -4.5, { friendly = true }) }), 0.05)
    check("enemy still targeted next to a friend", it2.targetId == 1, it2.targetId)
    if it2.m1 or it2.skill or it2.ult then hits = hits + 1 end
  end
  check("no hits while a friend is in the way", hits == 0, hits)

  -- the same enemy alone: it fights
  local b3 = Brain.new({ seed = 24, expBandit = false, autoDash = false, aggression = 1, expHitGate = false, reactionTime = 0 })
  local acts = 0
  for i = 0, 40 do
    local it3 = b3:update(snap(i * 0.05, me(), { foe(1, 0, -4) }), 0.05)
    if it3.m1 or it3.skill then acts = acts + 1 end
  end
  check("fights the enemy once the friend is gone", acts > 0, acts)
end

print(string.format("brain spec: %d passed, %d failed", passed, failed))
if failed > 0 then error("brain spec failed") end
