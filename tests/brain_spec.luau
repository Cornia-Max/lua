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

-- 20. robustness: kinds, deaths, broken numbers (bugs found in review)
do
  -- an AnimDB entry written as kind = "projectile" (or any unknown word)
  local b = Brain.new({ seed = 31, reactionTime = 0, reactChance = 1 })
  local ok, err = true, nil
  for i = 0, 20 do
    local s = snap(i * 0.05, me(), { foe(1, 0, -6, { attacking = true, attackKind = "projectile", attackRange = 30 }) })
    local good, res = pcall(b.update, b, s, 0.05)
    if not good then ok, err = false, res; break end
  end
  check("an attack kind of 'projectile' doesn't crash", ok, err)
  local b2 = Brain.new({ seed = 32, reactionTime = 0, reactChance = 1 })
  local ok2, err2 = true, nil
  for i, k in ipairs({ "bullet", "laser", "weird", 42 }) do
    local good, res = pcall(b2.update, b2, snap(i * 0.05, me(), { foe(1, 0, -5, { attacking = true, attackKind = k }) }), 0.05)
    if not good then ok2, err2 = false, res end
  end
  check("unknown attack kinds don't crash", ok2, err2)
  -- a projectile threat without its offset still gets a dodge direction
  local b3 = Brain.new({ seed = 33, reactionTime = 0 })
  local o = foe(1, 0, -6)
  b3:update(snap(0, me(), { o }), 0.05)
  local it3 = { move = { x = 0, z = 0 } }
  local good3, res3 = pcall(b3._defend, b3, it3, me(), { o }, { kind = "projectile", src = o }, true, 0.1, 0)
  check("a projectile threat with no offset doesn't crash", good3, res3)
end

do
  -- dying in a fight is a loss for the tactic, not a win
  local b = Brain.new({ seed = 34, reactionTime = 0 })
  for i = 0, 10 do b:update(snap(i * 0.05, me({ hp = 100 - i * 5 }), { foe(1, 0, -4) }), 0.05) end
  local ep = b.episode
  check("a tactic episode is running", ep ~= nil)
  if ep then
    local key, idx = ep.key, ep.i
    local d = me({ hp = 0 })
    d.dead = true
    b:update(snap(0.6, d, { foe(1, 0, -4) }), 0.05)
    local s = b.bandit[key] and b.bandit[key][idx]
    check("dying closes the episode", b.episode == nil and s ~= nil and s.n == 1, s and s.n)
    check("dying scores as a loss", s ~= nil and s.r < 0, s and s.r)
    -- after the respawn the old episode must not be scored again
    b:update(snap(5, me({ hp = 100 }), { foe(1, 0, -4) }), 0.05)
    check("the respawn doesn't score it again", s ~= nil and s.n == 1, s and s.n)
  end

  -- a kill during the episode scores well; a death from earlier doesn't count
  local b2 = Brain.new({ seed = 35, reactionTime = 0 })
  for i = 0, 10 do b2:update(snap(i * 0.05, me(), { foe(1, 0, -4, { hp = 100 - i * 9 }) }), 0.05) end
  local ep2 = b2.episode
  if ep2 then
    local key2, idx2 = ep2.key, ep2.i
    b2:update(snap(0.6, me(), { foe(1, 0, -4, { hp = 0, dead = true }) }), 0.05)
    local s2 = b2.bandit[key2][idx2]
    check("a kill during the episode scores well", s2.n == 1 and s2.r > 0.5, s2.r)
  else
    check("a kill during the episode scores well", false, "no episode")
  end
  local b3 = Brain.new({ seed = 36, reactionTime = 0 })
  b3:update(snap(0, me(), { foe(1, 0, -4, { dead = true }) }), 0.05)
  for i = 1, 10 do b3:update(snap(1 + i * 0.05, me(), { foe(1, 0, -4) }), 0.05) end
  local ep3 = b3.episode
  if ep3 then
    local key3, idx3 = ep3.key, ep3.i
    b3:update(snap(2, me(), {}), 0.05)
    local s3 = b3.bandit[key3][idx3]
    check("an older death doesn't count as a kill", s3.n == 1 and math.abs(s3.r) < 0.01, s3.r)
  else
    check("an older death doesn't count as a kill", false, "no episode")
  end
  -- deaths are forgotten after a minute
  b3:update(snap(70, me(), {}), 0.05)
  check("old deaths are forgotten", b3.dead[1] == nil)
end

do
  -- infinite / NaN numbers from the game
  local b = Brain.new({ seed = 37, expBandit = false })
  local it = b:update(snap(0, me(), { foe(1, 0, -10, { hp = math.huge, maxHp = math.huge }) }), 0.05)
  check("a target with infinite health is still picked", it.targetId == 1, it.targetId)
  local b2 = Brain.new({ seed = 38, expBandit = false })
  local it2 = b2:update(snap(0, me(), { foe(1, 0, -10, { hp = 0 / 0 }) }), 0.05)
  check("a target with NaN health is still picked", it2.targetId == 1, it2.targetId)
  local b3 = Brain.new({ seed = 39 })
  local good, it3 = pcall(b3.update, b3, snap(0, me({ pos = v(0 / 0, 3, 0) }), { foe(1, 0, -10) }), 0.05)
  check("a broken own position doesn't crash", good, it3)
  check("and it stands still", good and it3.move.x == 0 and it3.move.z == 0)
  local good4, it4 = pcall(b3.update, b3, snap(0.1, me({ hp = math.huge }),
    { foe(1, 0, -10, { vel = v(0 / 0, 0, 0), look = { x = 0 / 0, z = 1 }, attackRange = 0 / 0 }) }), 0.05)
  check("broken velocity / facing numbers don't crash", good4, it4)
  check("and the foe is still targeted", good4 and it4.targetId == 1, good4 and it4.targetId)
  check("the aim is a real number", good4 and it4.lookAt ~= nil and it4.lookAt.x == it4.lookAt.x
    and it4.lookAt.z == it4.lookAt.z, good4 and it4.lookAt and it4.lookAt.x)
  local good5, it5 = pcall(b3.update, b3, snap(0.2, me(), { foe(2, 0, -6) },
    { projectiles = { false, { pos = v(0, 3, -30), vel = v(0, 0, 60), radius = 1, id = "p" }, {} } }), 0.05)
  check("odd entries in the projectile list are skipped", good5, it5)
  local good6, it6 = pcall(b3.update, b3, snap(0.3, me(), { { id = 9, pos = v(0 / 0, 3, 1) } }), 0.05)
  check("a player at a NaN position is ignored", good6 and it6.targetId == nil, good6 and it6.targetId or it6)
end

do
  -- settings the brain divides by can't be set to 0
  local b = Brain.new({ seed = 40, estDps = 0, dashDecay = 0 })
  check("estDps can't be 0", b.cfg.estDps >= 0.5, b.cfg.estDps)
  check("dashDecay can't be 0", b.cfg.dashDecay >= 0.05, b.cfg.dashDecay)
  b:configure({ estDps = 0 / 0 })
  check("a NaN setting falls back to the default", b.cfg.estDps == Brain.DEFAULTS.estDps, b.cfg.estDps)
  local it = b:update(snap(0, me(), { foe(1, 0, -10) }), 0.05)
  check("still picks a target after odd settings", it.targetId == 1, it.targetId)
  -- turning the AI off drops the running episode without scoring it
  local b2 = Brain.new({ seed = 41 })
  for i = 0, 5 do b2:update(snap(i * 0.05, me(), { foe(1, 0, -4) }), 0.05) end
  local key = b2.episode and b2.episode.key
  b2:configure({ enabled = false })
  b2:update(snap(0.5, me(), { foe(1, 0, -4) }), 0.05)
  check("turning it off drops the episode", b2.episode == nil and (key == nil or (b2.bandit[key].N or 0) == 0))
end

print(string.format("brain spec: %d passed, %d failed", passed, failed))
if failed > 0 then error("brain spec failed") end
