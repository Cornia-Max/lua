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

-- Blocks 1-51 were written when jump strings, counter-before-dodge, stance
-- guessing and the random dash-in were the defaults. They are options now
-- (3.5): those blocks keep testing them by switching them on here. Blocks
-- from 52 on use RealNew and run on the defaults the script ships with.
local RealNew = Brain.new
local CLASSIC = { useDownslam = true, dodgeFirst = false, readCounters = true, dashFirst = false, freeChoice = false, readKit = false,
                  freePunches = 2, probeWait = true, probeGap = 0.5, watchBack = false, wakePunch = false,
                  idleGuard = true, counterMath = false, counterRead = false, comboBreak = false, readLeaps = false }
Brain.new = function(cfg)
  local c = {}
  for k, val in pairs(CLASSIC) do c[k] = val end
  for k, val in pairs(cfg or {}) do c[k] = val end
  return RealNew(c)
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
  local b2 = Brain.new({ seed = 7, expBandit = false, useStyle = false })     -- (the generic route choice, without the character styles)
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
  check("evasive holds a side direction", it.evasiveDir == "left" or it.evasiveDir == "right", tostring(it.evasiveDir))
  -- still down a second later: the press didn't take, so it's tried once more
  local it2 = b:update(snap(1, me({ ragdolled = true }), { foe(1, 0, -5) }), 0.05)
  check("evasive retried once when it didn't take", it2.evasive == true)
  local it3 = b:update(snap(2, me({ ragdolled = true }), { foe(1, 0, -5) }), 0.05)
  check("evasive has cooldown after the retry", it3.evasive == false)
  -- one that worked (seen standing right after) costs the full cooldown
  local b2 = Brain.new({ seed = 9 })
  b2:update(snap(0, me({ ragdolled = true }), { foe(1, 0, -5) }), 0.05)
  b2:update(snap(0.3, me(), { foe(1, 0, -5) }), 0.05)
  local it4 = b2:update(snap(5, me({ ragdolled = true }), { foe(1, 0, -5) }), 0.05)
  check("evasive has cooldown", it4.evasive == false)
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
  local b = Brain.new({ seed = 16, expBandit = false, baitCounters = true })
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
  -- (inside the distances the style gives the move: 7 to 14 studs for Point Blank)
  local it = b:update(snap(0.05, me(), { foe(1, 6, -11, { vel = v(120, 0, 0) }) }, { ping = 0.4 }), 0.05)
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
  -- (the target has moved out of the move's distances, so it isn't simply pressed again)
  b:update(snap(1.0, self2(), { foe(1, 0, -24) }), 0.05)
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

-- 21. an awakened enemy: keep away, or awaken too
do
  local b = Brain.new({ seed = 50, reactionTime = 0 })
  local away, states = 0, {}
  for i = 0, 30 do
    local it = b:update(snap(i * 0.05, me({ ult = 0 }), { foe(1, 0, -12, { awakened = true }) }), 0.05)
    states[it.state] = true
    if it.move.z > 0.3 or it.dash == "back" then away = away + 1 end
    check("never swings at an awakened enemy from safety", not it.m1)
  end
  check("respect state shown", states.RESPECT == true)
  check("moves away from the awakened enemy", away > 10, away)

  -- our bar is full and it's close: awaken now
  local b2 = Brain.new({ seed = 51, reactionTime = 0 })
  local ulted = false
  for i = 0, 10 do
    local it = b2:update(snap(i * 0.05, me({ ult = 100 }), { foe(1, 0, -8, { awakened = true }) }), 0.05)
    if it.ult then ulted = true end
  end
  check("awakens when an awakened enemy gets close", ulted)

  -- a nearly dead awakened enemy is fair game
  local b3 = Brain.new({ seed = 52, reactionTime = 0, expBandit = false })
  local it3 = b3:update(snap(0, me({ ult = 0 }), { foe(1, 0, -12, { awakened = true, hp = 10 }) }), 0.05)
  check("finishes a nearly dead awakened enemy", it3.state ~= "RESPECT" and it3.targetId == 1, it3.state)

  -- switched off: fights as normal
  local b4 = Brain.new({ seed = 53, reactionTime = 0, respectAwakened = false })
  local it4 = b4:update(snap(0, me({ ult = 0 }), { foe(1, 0, -12, { awakened = true }) }), 0.05)
  check("respect can be switched off", it4.state ~= "RESPECT", it4.state)

  -- prefers a normal enemy over an awakened one
  local b5 = Brain.new({ seed = 54, reactionTime = 0 })
  local it5 = b5:update(snap(0, me({ ult = 0 }), { foe(1, 0, -10, { awakened = true }), foe(2, 20, 20) }), 0.05)
  check("targets the normal enemy, not the awakened one", it5.targetId == 2, it5.targetId)
end

-- 22. every kit plays without errors and uses its moves by role
do
  local keys = Brain.kitList()
  check("kit list", #keys >= 1, #keys)
  for _, key in ipairs(keys) do
    local kit = Brain.prepareKit(Brain.KITS[key])
    check(key .. ": four moves", #kit.moves == 4, #kit.moves)
    check(key .. ": route short", kit.routes.short ~= nil)
    for slot, mv in ipairs(kit.moves) do
      check(key .. " move " .. slot .. " has numbers", type(mv.cd) == "number" and type(mv.range) == "number"
        and type(mv.lock) == "number" and type(mv.key) == "string", mv.name)
    end
    local b = Brain.new({ seed = 60, kit = key, reactionTime = 0, reactChance = 1 })
    check(key .. ": kit chosen", b.kit == kit, b.kit and b.kit.name)
    local ok, err, skills, counters = true, nil, 0, 0
    local t = 0
    for i = 0, 400 do
      t = i * 0.05
      local d = 3 + (i % 80) * 0.4
      local attacking = (i % 23) < 3
      local f = foe(1, 0, -d, { attacking = attacking, attackKind = (i % 46 < 23) and "melee" or "ranged",
        attackRange = 6, blocking = (i % 57) > 50, ragdolled = (i % 97) > 92, stunned = (i % 31) == 5,
        hp = 100 - (i % 90) })
      local good, it = pcall(b.update, b, snap(t, me({ ult = (i > 200) and 100 or 0, awakened = i > 250 }), { f }), 0.05)
      if not good then ok, err = false, it; break end
      if it.skill then
        skills = skills + 1
        if it.state == "COUNTER" then counters = counters + 1 end
      end
    end
    check(key .. ": 20 s of mixed fighting without errors", ok, err)
    check(key .. ": uses its moves", skills > 0, skills)
    local hasCounter = #kit._rn.counter > 0
    if hasCounter then check(key .. ": counters melee", counters > 0, counters) end
  end
  -- picking a kit by its display name or the character it's based on
  local k1 = Brain.findKit("undying hero")
  check("find kit by display name", k1 == "UndyingHero", k1)
  local b = Brain.new({ seed = 61 })
  b:configure({ kit = "Undying Hero" })
  check("configure by display name", b.cfg.kit == "UndyingHero", b.cfg.kit)
  b:configure({ kit = "no such character" })
  check("unknown character keeps the current kit", b.kit == Brain.KITS.UndyingHero)
end

-- 24. every TSB character, by the in-game move names
do
  check("13 playable characters", #Brain.kitList() == 13, #Brain.kitList())
  local names = {}
  for _, key in ipairs(Brain.kitList()) do
    local kit = Brain.prepareKit(Brain.KITS[key])
    local seen = {}
    for _, mv in ipairs(kit.moves) do
      check(key .. ": move names unique (" .. mv.name .. ")", not seen[mv.name])
      seen[mv.name] = true
      names[mv.name] = key
    end
  end
  check("Hero Hunter's slot 1 is Flowing Water", Brain.KITS.HeroHunter.moves[1].name == "Flowing Water")
  check("Blade Master's counter is slot 4", Brain.KITS.BladeMaster.moves[4].counter == true)
  check("Wild Psychic's tornado", names["Windstorm Fury"] == "WildPsychic")
  check("find by the character it's based on", Brain.findKit("Saitama") == "StrongestHero")
  check("find by its old name", Brain.findKit("Bald Hero") == "StrongestHero")
  check("find Monster Form", Brain.findKit("Monster Form") == "MonsterForm")
end

-- 25. a forward dash coming from range: side dash out of its line
do
  local b = Brain.new({ seed = 71, reactChance = 1, reactionTime = 0 })
  local f = foe(1, 0, -15, { vel = v(0, 0, 60), action = "dash" })
  local it = b:update(snap(0, me(), { f }), 0.05)
  check("side dash out of an incoming forward dash", it.dash == "left" or it.dash == "right",
    tostring(it.dash) .. " " .. it.state .. " " .. it.reason)
  -- side dash spent: guard instead, and no counter thrown from that far
  local b2 = Brain.new({ seed = 72, reactChance = 1, reactionTime = 0 })
  b2.ready.side = 99
  local it2 = b2:update(snap(0, me(), { foe(1, 0, -15, { vel = v(0, 0, 60), action = "dash" }) }), 0.05)
  check("no side dash: block the forward dash", it2.block == true and it2.skill == nil, it2.state .. " " .. tostring(it2.skill))
  -- a plain run at us is not a dash
  local b3 = Brain.new({ seed = 73, reactChance = 1, reactionTime = 0 })
  local it3 = b3:update(snap(0, me(), { foe(1, 0, -15, { vel = v(0, 0, 20) }) }), 0.05)
  check("a run is not read as a dash", it3.dash ~= "left" and it3.dash ~= "right" and it3.block ~= true, it3.state)
end

-- 26. punch first: two steps away it walks in instead of a slow move
do
  local b = Brain.new({ seed = 74, aggression = 1, reactChance = 1 })
  local used = false
  for i = 0, 10 do
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -6.5, { look = { x = 1, z = 0 } }) }), 0.05)
    if it.skill then used = true end
  end
  check("no gap-closer from two steps away", not used)
end

-- 27. downslam: 3 M1s, jump, M1 in the air; and through a block
do
  local b = Brain.new({ seed = 75, kit = "StrongestHero", reactChance = 1, useStyle = false })
  local jumped, slammed, route = false, false, nil
  for i = 0, 80 do
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -3, { look = { x = 1, z = 0 }, stunned = i > 2 }) }), 0.05)
    if b.route then route = route or b.route.name end
    if it.jump then jumped = true end
    if it.slam then slammed = true end
  end
  check("slam route for a character without Twisted", route == "slam" or route == "dump", route)
  local b2 = Brain.new({ seed = 76, kit = "StrongestHero", useSkills = false, reactChance = 1 })
  local j2, s2 = false, false
  for i = 0, 80 do
    local it = b2:update(snap(i * 0.05, me(), { foe(1, 0, -3, { blocking = true, look = { x = 0, z = 1 } }) }), 0.05)
    if it.jump then j2 = true end
    if it.slam then s2 = true end
  end
  check("downslam through a block: jumps", j2)
  check("downslam through a block: M1 in the air", s2)
  -- Brutal Demon's 4th M1 is its slam already
  check("Brutal Demon has no separate slam", Brain.prepareKit(Brain.KITS.BrutalDemon).routes.slam == nil)
end

-- 28. lingering effects
do
  local hz = { { pos = v(0, 3, 0), radius = 6, name = "Tornado" } }
  local b = Brain.new({ seed = 77 })
  local it = b:update(snap(0, me({ ragdolled = true }), {}, { hazards = hz }), 0.05)
  check("ragdoll cancel out of an effect with nobody near", it.evasive == true, it.state)
  local b2 = Brain.new({ seed = 78, reactChance = 1 })
  b2.prevMoveX = 1
  local it2 = b2:update(snap(0, me(), { foe(1, 0, -30) }, { hazards = hz }), 0.05)
  check("held inside an effect: dash out", it2.dash == "left" or it2.dash == "right", it2.state .. " " .. it2.reason)
  local b3 = Brain.new({ seed = 79 })
  local it3 = b3:update(snap(0, me({ pos = v(-9, 3, 0) }), { foe(1, 9, 0) }, { hazards = hz }), 0.05)
  local mx = it3.move.x
  check("walks around an effect instead of through it", math.abs(it3.move.z) > 0.3 or mx < 0.9, mx .. "," .. it3.move.z)
  local bad = Brain.new({ seed = 80 })
  local ok = pcall(bad.update, bad, snap(0, me(), {}, { hazards = { { pos = { x = 0 / 0, z = 1 } }, "junk", { radius = 3 } } }), 0.05)
  check("broken hazard entries are ignored", ok)
end

-- 29. knowing the enemy's character
do
  -- The Strongest Hero in Serious Mode may hide a Death Counter: never hit them
  local b = Brain.new({ seed = 81, reactChance = 1 })
  local hits = 0
  for i = 0, 60 do
    local it = b:update(snap(i * 0.05, me({ awakened = true }), { foe(1, 0, -4, { kit = "StrongestHero", awakened = true }) }), 0.05)
    if it.m1 or it.skill then hits = hits + 1 end
  end
  check("never hits into Serious Mode, even awakened", hits == 0, hits)
  check("says why", b.state == "RESPECT")
  -- Hero Hunter's counter reflects projectiles: no Blast Breaker into it
  local b2 = Brain.new({ seed = 82, reactChance = 1, aggression = 1 })
  local shots = 0
  for i = 0, 40 do
    local it = b2:update(snap(i * 0.05, me(), { foe(1, 0, -12, { kit = "HeroHunter", countering = true }) }), 0.05)
    if it.skill == 2 then shots = shots + 1 end
  end
  check("no projectiles into a reflecting counter", shots == 0, shots)
  check("their counter known from the character", b2.mem[1] and b2.mem[1].hasCounter == true)
  -- faster M1s known from the character: Wild Psychic (9 frames)
  check("kit M1 startup", Brain.KITS.WildPsychic.m1Windup < Brain.KITS.DeadlyNinja.m1Windup)
end

-- 30. kit specials
do
  local b = Brain.new({ seed = 83, kit = "Sorcerer" })
  local ults, infinity = 0, 0
  for i = 0, 40 do
    local it = b:update(snap(i * 0.05, me({ ult = 100 }), { foe(1, 0, -40) }), 0.05)
    if it.ult then ults = ults + 1 end
    if it.skill == 1 then infinity = infinity + 1 end
  end
  check("Sorcerer has no awakening", ults == 0, ults)
  check("Infinity switched on once", infinity == 1, infinity)
  local dead = me()
  dead.dead = true
  b:update(snap(3, dead, {}), 0.05)
  local again = 0
  for i = 0, 20 do
    local it = b:update(snap(4 + i * 0.05, me(), { foe(1, 0, -40) }), 0.05)
    if it.skill == 1 then again = again + 1 end
  end
  check("and again after a respawn", again == 1, again)
  -- two-press moves and Serious Mode ending
  local b2 = Brain.new({ seed = 84, kit = "MonsterForm" })
  b2.now = 1
  local it = {}
  b2:_useSkill(it, me(), 1, b2.kit.moves, nil, nil, "test", true)
  check("Doom Dive pressed twice", it.repress == 0.45, it.repress)
  local b3 = Brain.new({ seed = 85, kit = "StrongestHero" })
  local it3 = {}
  b3:_useSkill(it3, me({ awakened = true }), 2, b3.kit.awakened, nil, nil, "test", true)
  check("a Serious Mode move ends the awakening", it3.awakeEnds == true)
end

-- 31. block faces the danger: block only covers the front, so a thrown object
-- or a swing from someone other than the target turns the AI toward it
do
  local b = Brain.new({ seed = 91, reactChance = 1, reactionTime = 0, sideDashCooldown = 2 })
  b.ready.side = 99     -- side dash spent: it has to block
  -- target straight ahead (north); a projectile flies in from the east
  local p = { id = 7, pos = v(20, 3, 0.3), vel = v(-55, 0, 0), radius = 2 }
  local it = b:update(snap(0, me(), { foe(1, 0, -6, { look = { x = 0, z = -1 } }) }, { projectiles = { p } }), 0.05)
  check("blocks the throw", it.block == true, it.state)
  check("turned toward the throw", it.lookAt and it.lookAt.x > 10 and math.abs(it.lookAt.z) < 2,
    it.lookAt and (it.lookAt.x .. "," .. it.lookAt.z))
  -- a swing from a second enemy on the west side while locked on the first
  local b2 = Brain.new({ seed = 92, reactChance = 1, reactionTime = 0, autoCounter = false })
  b2.ready.side = 99
  local tgt = foe(1, 0, -12, { look = { x = 0, z = -1 } })
  local hitter = foe(2, -3, 0, { attacking = true, attackKind = "melee", attackRange = 5 })
  local it2 = b2:update(snap(0, me(), { tgt, hitter }), 0.05)
  check("blocks the side swing", it2.block == true, it2.state)
  check("faces the one swinging", it2.lookAt and it2.lookAt.x < -2, it2.lookAt and (it2.lookAt.x .. "," .. it2.lookAt.z))
end

-- 32. two on one: someone walking up behind us -> back out, don't start a string
do
  local b = Brain.new({ seed = 93, reactChance = 1, reactionTime = 0 })
  local tgt = foe(1, 0, -4)
  local behind = foe(2, 0, 6, { vel = v(0, 0, -12) })
  local it = b:update(snap(0, me(), { tgt, behind }), 0.05)
  check("flanked: repositions", it.state == "REPOSITION", it.state)
  check("flanked: no M1 into it", not it.m1)
  local away = it.move and (it.move.x * it.move.x + it.move.z * it.move.z) > 0.1
  check("flanked: moving", away)
  -- both in front: fights as normal
  local b2 = Brain.new({ seed = 94, reactChance = 1, reactionTime = 0 })
  local it2 = b2:update(snap(0, me(), { foe(1, 0, -4), foe(2, 3, -7) }), 0.05)
  check("both in front: no repositioning", it2.state ~= "REPOSITION", it2.state)
  local b3 = Brain.new({ seed = 95, reactChance = 1, reactionTime = 0, flankGuard = false })
  local it3 = b3:update(snap(0, me(), { foe(1, 0, -4), foe(2, 0, 6, { vel = v(0, 0, -12) }) }), 0.05)
  check("switch off: no repositioning", it3.state ~= "REPOSITION", it3.state)
  -- someone just standing behind us watching is not a flanker
  local b4 = Brain.new({ seed = 96, reactChance = 1, reactionTime = 0 })
  local it4 = b4:update(snap(0, me(), { foe(1, 0, -4), foe(2, 0, 6) }), 0.05)
  check("a bystander behind us: no repositioning", it4.state ~= "REPOSITION", it4.state)
  check("a bystander behind us: still punches", it4.m1 == true, it4.state)
end

-- a tiny walker: moves "me" by the intent so approach logic can close in
local function walk(b, foes, steps, cfg)
  local pos = v(0, 3, 0)
  local log = { m1 = 0, attack = false, jump = 0, slam = 0, dash = {}, states = {} }
  for i = 0, steps do
    local fs = foes(i)
    local it = b:update(snap(i * 0.05, me({ pos = pos }), fs), 0.05)
    if it.m1 then log.m1 = log.m1 + 1 end
    if it.m1 or it.skill then log.attack = log.attack or i end
    if it.jump then log.jump = log.jump + 1 end
    if it.slam then log.slam = log.slam + 1 end
    if it.dash then log.dash[#log.dash + 1] = { i = i, dir = it.dash } end
    log.states[it.state] = (log.states[it.state] or 0) + 1
    if it.move then pos = v(pos.x + it.move.x * 16 * 0.05, 3, pos.z + it.move.z * 16 * 0.05) end
  end
  return log, pos
end

-- 33. never stands next to someone doing nothing
do
  -- a passive enemy with a counter (they never throw it): bait for a bit, then go in
  for seed = 1, 6 do
    local b = Brain.new({ seed = 200 + seed, reactChance = 1, reactionTime = 0 })
    local log = walk(b, function() return { foe(1, 0, -8, { kit = "HeroHunter", look = { x = 0, z = 1 } }) } end, 120)
    check("passive enemy with a counter: attacks within 6 s (seed " .. seed .. ")", log.attack ~= false, log.attack)
  end
  -- a passive enemy without one, every tactic: attacks within 4 s
  for seed = 1, 8 do
    local b = Brain.new({ seed = 300 + seed, reactChance = 1, reactionTime = 0 })
    local log = walk(b, function() return { foe(1, 0, -9, { look = { x = 0, z = 1 } }) } end, 80)
    check("passive enemy: attacks within 4 s (seed " .. seed .. ")", log.attack ~= false, log.attack)
  end
end

-- 34. punch trap
do
  local b = Brain.new({ seed = 400, reactChance = 1, reactionTime = 0, punchTrap = true, useSkills = false })
  local log = walk(b, function(i) return { foe(1, 0, -3, { look = { x = 0, z = 1 }, stunned = i > 4 }) } end, 60)
  check("trap: TRAP state", (log.states.TRAP or 0) > 0, log.states.TRAP)
  check("trap: punches", log.m1 >= 3, log.m1)
  check("trap: downslam instead of the 4th M1", log.slam >= 1 and log.jump >= 1, log.slam .. "/" .. log.jump)
  -- they get up: forward dash into the wake-up (beats the stun immunity)
  local b2 = Brain.new({ seed = 401, reactChance = 1, reactionTime = 0, punchTrap = true, useSkills = false })
  local log2 = walk(b2, function(i) return { foe(1, 0, -3, { look = { x = 0, z = 1 }, ragdolled = i < 20 }) } end, 30)
  local wake = nil
  for _, d in ipairs(log2.dash) do if d.i >= 20 and d.dir == "front" then wake = wake or d.i end end
  check("trap: stands over them while down", (log2.states.TRAP or 0) >= 18, log2.states.TRAP)
  check("trap: forward dash as they stand up", wake ~= nil and wake <= 23, wake)
  -- out of reach: dash straight back in
  local b3 = Brain.new({ seed = 402, reactChance = 1, reactionTime = 0, punchTrap = true, useSkills = false })
  local it3 = b3:update(snap(0, me(), { foe(1, 0, -14, { look = { x = 0, z = 1 } }) }), 0.05)
  check("trap: dashes back in", it3.dash == "front", tostring(it3.dash) .. " " .. it3.state)
  -- no kiting at low HP in trap mode
  local b4 = Brain.new({ seed = 403, reactChance = 1, reactionTime = 0, punchTrap = true })
  local it4 = b4:update(snap(0, me({ hp = 10 }), { foe(1, 0, -3, { look = { x = 0, z = 1 } }) }), 0.05)
  check("trap: no kiting at low HP", it4.state ~= "KITE", it4.state)
end

-- 35. punch trap techs
do
  -- true downslam: the jump goes with the 3rd M1; M1 first on low ping, jump first on high
  local r = Brain.prepareKit(Brain.KITS.StrongestHero).routes.slambreak
  check("true downslam route: M1, M1, M1+jump, slam", r[3][1] == "m1jump" and r[4][1] == "slam", r[3][1])
  local function order(ping)
    local b = Brain.new({ seed = 500, reactChance = 1, reactionTime = 0, punchTrap = true, useSkills = false })
    for i = 0, 40 do
      local s = snap(i * 0.05, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, stunned = i > 2 }) })
      s.ping = ping
      local it = b:update(s, 0.05)
      if it.jump and it.m1 then return it.jumpOrder end
    end
    return nil
  end
  check("true downslam on low ping: M1 then jump", order(0.04) == "m1first", order(0.04))
  check("true downslam on high ping: jump then M1", order(0.2) == "jumpfirst", order(0.2))
  -- they come up guarding: go round it (C-dash, or side dash with the front dash spent)
  local function wake(extra, setup)
    local b = Brain.new({ seed = 501, reactChance = 1, reactionTime = 0, punchTrap = true, useSkills = false })
    if setup then setup(b) end
    local out = nil
    for i = 0, 30 do
      local up = i >= 10
      local f = foe(1, 0, -3, { look = { x = 0, z = 1 }, ragdolled = not up, blocking = up and extra.blocking })
      local it = b:update(snap(i * 0.05, me(), { f }), 0.05)
      if up and it.dash then out = it; break end
    end
    return out
  end
  local c = wake({ blocking = true })
  check("guarding on the get-up: C-dash round it", c and c.dash == "front" and math.abs(c.dashCurve or 0) >= 2,
    c and (tostring(c.dash) .. " " .. tostring(c.dashCurve)))
  local sd = wake({ blocking = true }, function(b) b.ready.front = 99 end)
  check("front dash spent: side dash behind the guard", sd and (sd.dash == "left" or sd.dash == "right"), sd and sd.dash)
  local fd = wake({ blocking = false })
  check("open on the get-up: forward dash through the immunity", fd and fd.dash == "front", fd and fd.dash)
  -- our string still at 3 as they stand: jump + M1 = downslam on the get-up frame
  local b = Brain.new({ seed = 502, reactChance = 1, reactionTime = 0, punchTrap = true, useSkills = false })
  local jumped, slammed = false, false
  for i = 0, 20 do
    local up = i >= 6
    if i == 5 then b.combo, b.lastM1 = 3, b.now end
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, ragdolled = not up }) }), 0.05)
    if up and it.jump then jumped = true end
    if up and it.slam then slammed = true end
  end
  check("get-up downslam: jumps", jumped)
  check("get-up downslam: M1 in the air", slammed)
  -- an extender ready: two strings bridged with it
  local k = Brain.prepareKit(Brain.KITS.StrongestHero)
  check("bridge route for a character with extenders", k.routes.trapext ~= nil)
  local b2 = Brain.new({ seed = 503, kit = "StrongestHero", reactChance = 1, reactionTime = 0, punchTrap = true })
  b2:update(snap(0, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 } }) }), 0.05)
  check("trap picks the bridge when an extender is ready", b2.route and b2.route.name == "trapext", b2.route and b2.route.name)
end


-- 36. real-game reading: the host can't name the animations it sees
-- (actionSure = false, actionT = when it started)
do
  local function guess(id, x, z, t0, act, extra)
    local e = { action = act or "m1", attacking = true, attackKind = "melee", attackRange = 6,
                actionT = t0, actionSure = false, look = { x = 0, z = 1 } }
    if extra then for k, val in pairs(extra) do e[k] = val end end
    return foe(id, x, z, e)
  end
  -- (a) our punch lands and they flinch: the flinch is not an attack
  local b = Brain.new({ seed = 601, reactChance = 1, reactionTime = 0, useSkills = false })
  local it = b:update(snap(0, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 } }) }), 0.05)
  check("opens with an M1 in reach", it.m1 == true, it.state)
  local blocked, m1s = 0, 1
  local hp, counted = 100, -1
  for i = 1, 30 do
    local t = i * 0.05
    -- each punch that lands takes health and starts a flinch 0.15 s later
    local last = b.lastM1
    if t - last >= 0.15 and counted ~= last then hp = hp - 3; counted = last end
    local f = foe(1, 0, -3, { look = { x = 0, z = 1 }, hp = hp })
    if t - last >= 0.15 and t - last < 0.5 then
      f = guess(1, 0, -3, last + 0.15, "m1", { hp = hp })
    end
    local r = b:update(snap(t, me(), { f }, { guessing = true }), 0.05)
    if r.block then blocked = blocked + 1 end
    if r.m1 then m1s = m1s + 1 end
  end
  check("their hit reaction is not guarded", blocked <= 12, blocked)
  check("keeps the string going through their flinches", m1s >= 4, m1s)
  check("flinches counted as reactions", (b.stats.reactsRead or 0) >= 3, b.stats.reactsRead)
  check("hits confirmed by their health", (b.stats.hitsSeen or 0) >= 3, b.stats.hitsSeen)
  -- the same animation with no health lost is a real swing: guarded
  local bq = Brain.new({ seed = 611, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  bq:update(snap(0, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
  local guarded = false
  for i = 3, 8 do
    local r = bq:update(snap(i * 0.05, me(), { guess(1, 0, -3, 0.15) }, { guessing = true }), 0.05)
    if r.block then guarded = true end
  end
  check("they swing back and lose no health: guarded", guarded)
  -- punches into someone who loses no health: they're blocking -> break the guard
  local bg = Brain.new({ seed = 612, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local sawGuess, broke = false, false
  for i = 0, 50 do
    local r = bg:update(snap(i * 0.05, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
    if r.state == "GUARDBREAK" then sawGuess = true end
    if r.slam or r.jump then broke = true end
  end
  check("no damage from punches in reach: reads a guard", sawGuess)
  check("answers the guard with a downslam", broke)

  -- (b) a swing that starts out of reach is a whiff: no guard, wait just outside, then go in
  local b2 = Brain.new({ seed = 602, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local r1 = b2:update(snap(0, me(), { guess(1, 0, -9, 0) }), 0.05)
  check("whiff: not guarded", r1.block ~= true, r1.state .. " " .. r1.reason)
  check("whiff: read as one", (b2.stats.whiffsRead or 0) == 1, b2.stats.whiffsRead)
  -- while the swing is live it stops just outside their reach, not inside it
  local wpos, closest = v(0, 3, 0), 99
  for i = 1, 5 do
    local r = b2:update(snap(i * 0.05, me({ pos = wpos }), { guess(1, 0, -9, 0) }), 0.05)
    wpos = v(wpos.x + r.move.x * 16 * 0.05, 3, wpos.z + r.move.z * 16 * 0.05)
    closest = math.min(closest, 9 + wpos.z)
  end
  check("whiff: doesn't walk into it", closest >= 6.4, closest)
  local r2 = b2:update(snap(0.45, me({ pos = wpos }), { guess(1, 0, -9, 0) }), 0.05)
  check("whiff over: walks in on the recovery", r2.move.z < -0.5 and r2.block ~= true, r2.move.z)

  -- (c) a swing in reach is guarded, but only for the hit; then they are open
  local b3 = Brain.new({ seed = 603, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  local g1 = b3:update(snap(0, me(), { guess(1, 0, -4, 0) }), 0.05)
  check("swing in reach: guarded", g1.block == true, g1.state)
  local g2 = b3:update(snap(0.2, me(), { guess(1, 0, -4, 0) }), 0.05)
  check("still guarded at the hit", g2.block == true, g2.state)
  -- mid-string the next swing is due: the guard stays
  local g3 = b3:update(snap(0.40, me(), { guess(1, 0, -4, 0) }), 0.05)
  check("mid-string: guard stays for the next swing", g3.block == true, g3.state .. " " .. g3.reason)
  -- they stop after one swing: 0.6 s in, the animation still plays but it's recovery
  local g4 = b3:update(snap(0.62, me(), { guess(1, 0, -4, 0) }), 0.05)
  check("recovery is not guarded", g4.block ~= true, g4.state .. " " .. g4.reason)
  local punished = g4.m1 == true
  for i = 1, 4 do
    local r = b3:update(snap(0.62 + i * 0.05, me(), { guess(1, 0, -4, 0) }), 0.05)
    if r.m1 then punished = true end
  end
  check("recovery is punished", punished)

  -- (d) the 4th swing of a string is the finisher: punished right after its hit
  local b4 = Brain.new({ seed = 604, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  local hit4 = false
  for i = 0, 34 do
    local t = i * 0.05
    local n = math.min(math.floor(t / 0.35), 3)        -- swings start at 0, 0.35, 0.7, 1.05
    local r = b4:update(snap(t, me(), { guess(1, 0, -4, n * 0.35) }), 0.05)
    if t < 1.3 and r.m1 then hit4 = "early at " .. t end
    if t >= 1.4 and r.m1 and hit4 == false then hit4 = true end
  end
  check("blocks the string, punishes the finisher", hit4 == true, hit4)

  -- (e) a long guessed animation (a move) is only a threat early on
  local b5 = Brain.new({ seed = 605, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  local s1 = b5:update(snap(0.1, me(), { guess(1, 0, -4, 0, "skill", { attackRange = 9 }) }), 0.05)
  check("a move starting in reach: guarded", s1.block == true, s1.state)
  local s2 = b5:update(snap(1.0, me(), { guess(1, 0, -4, 0, "skill", { attackRange = 9 }) }), 0.05)
  check("the same animation a second later: not guarded", s2.block ~= true, s2.state .. " " .. s2.reason)

  -- (f) a known animation (actionSure = true) is trusted as before
  local b6 = Brain.new({ seed = 606, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  local k1 = b6:update(snap(1.0, me(), { guess(1, 0, -4, 0, "skill", { attackRange = 9, actionSure = true }) }), 0.05)
  check("a known move is guarded for as long as it plays", k1.block == true, k1.state)
end

-- 37. no circling: every tactic walks straight in and punches
do
  for ti = 1, #Brain.TACTICS do
    local b = Brain.new({ seed = 700 + ti, reactChance = 1, reactionTime = 0, expBandit = false, useSkills = false, autoDash = false })
    b._forceTactic = ti
    local pos = v(0, 3, 0)
    local swept, lastA, firstM1, m1s = 0, nil, nil, 0
    for i = 0, 100 do
      -- force the tactic: the bandit would rotate through them over time
      if b.episode then b.episode.i = ti end
      local it = b:update(snap(i * 0.05, me({ pos = pos }), { foe(1, 0, -20, { look = { x = 0, z = 1 } }) }), 0.05)
      if it.m1 then m1s = m1s + 1; firstM1 = firstM1 or i * 0.05 end
      pos = v(pos.x + it.move.x * 16 * 0.05, 3, pos.z + it.move.z * 16 * 0.05)
      local a = math.atan2(pos.z + 20, pos.x)
      if lastA then
        local da = math.abs(a - lastA)
        if da > math.pi then da = 2 * math.pi - da end
        swept = swept + da
      end
      lastA = a
    end
    local name = Brain.TACTICS[ti].name
    check(name .. ": first punch within 2.5 s", firstM1 ~= nil and firstM1 <= 2.5, firstM1)
    check(name .. ": keeps punching", m1s >= 6, m1s)
    check(name .. ": doesn't circle", math.deg(swept) < 25, math.deg(swept))
  end
  -- a target that walks around us is chased down, not orbited at range
  local b = Brain.new({ seed = 720, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local pos, inReach, m1s = v(0, 3, 0), 0, 0
  for i = 0, 160 do
    local a = i * 0.05 * 0.8
    local ex, ez = math.cos(a) * 12, math.sin(a) * 12
    local evx, evz = -math.sin(a) * 9.6, math.cos(a) * 9.6
    local it = b:update(snap(i * 0.05, me({ pos = pos }), { foe(1, ex, ez, { vel = v(evx, 0, evz) }) }), 0.05)
    pos = v(pos.x + it.move.x * 16 * 0.05, 3, pos.z + it.move.z * 16 * 0.05)
    local d = math.sqrt((pos.x - ex) ^ 2 + (pos.z - ez) ^ 2)
    if d <= 5.5 then inReach = inReach + 1 end
    if it.m1 then m1s = m1s + 1 end
  end
  check("a circling target is caught", inReach >= 80, inReach)
  check("a circling target gets punched", m1s >= 8, m1s)
  -- a move isn't thrown at someone about to arrive in punching range
  local casts = 0
  for seed = 1, 10 do
    local bb = Brain.new({ seed = 730 + seed, reactChance = 1, reactionTime = 0 })
    local it = bb:update(snap(0, me(), { foe(1, 0, -13, { vel = v(0, 0, 16) }) }), 0.05)
    it = bb:update(snap(0.05, me(), { foe(1, 0, -12.2, { vel = v(0, 0, 16) }) }), 0.05)
    if it.skill and it.state == "APPROACH" then casts = casts + 1 end
  end
  check("no slow move thrown at someone running in", casts == 0, casts)
end

-- 38. effects on the ground, a downslam onto our guard, being slowed
do
  -- standing in someone's tornado: leave at once
  local b = Brain.new({ seed = 801, reactChance = 1, reactionTime = 0 })
  local hz = { { pos = v(1, 3, 0), radius = 6, name = "Tornado" } }
  local it = b:update(snap(0, me(), { foe(1, 0, -4) }, { hazards = hz }), 0.05)
  check("inside an effect: gets out", it.state == "EVADE", it.state .. " " .. it.reason)
  check("inside an effect: dashes or walks away from its centre", it.dash ~= nil or it.move.x < -0.5, tostring(it.dash) .. " " .. it.move.x)
  check("inside an effect: no punch", it.m1 ~= true)
  -- our own effect is not a danger
  local b2 = Brain.new({ seed = 802, reactChance = 1, reactionTime = 0 })
  local mine = { { pos = v(1, 3, 0), radius = 6, name = "Tornado", mine = true } }
  local it2 = b2:update(snap(0, me(), { foe(1, 0, -4) }, { hazards = mine }), 0.05)
  check("our own effect: fights on", it2.state ~= "EVADE" and it2.m1 == true, it2.state)
  -- an effect between us and the target: walk round it, not through it
  local b3 = Brain.new({ seed = 803, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local pos, entered = v(0, 3, 0), false
  for i = 0, 80 do
    local it3 = b3:update(snap(i * 0.05, me({ pos = pos }), { foe(1, 0, -24) }, { hazards = { { pos = v(0, 3, -12), radius = 5, name = "Tornado" } } }), 0.05)
    pos = v(pos.x + it3.move.x * 16 * 0.05, 3, pos.z + it3.move.z * 16 * 0.05)
    if math.sqrt(pos.x ^ 2 + (pos.z + 12) ^ 2) < 5 then entered = true end
  end
  check("an effect in the way: walked round", not entered)
  check("an effect in the way: still reaches the target", math.sqrt(pos.x ^ 2 + (pos.z + 24) ^ 2) < 6, math.sqrt(pos.x ^ 2 + (pos.z + 24) ^ 2))

  -- they jump at our guard mid-string: that's a downslam, block won't hold
  local b4 = Brain.new({ seed = 804, reactChance = 1, reactionTime = 0, autoCounter = false, useSkills = false })
  local sw = { action = "m1", attacking = true, attackKind = "melee", attackRange = 6, actionT = 0, actionSure = false, look = { x = 0, z = 1 } }
  local g = b4:update(snap(0.05, me(), { foe(1, 0, -4, sw) }), 0.05)
  check("guarding their string", g.block == true, g.state)
  -- their second punch (a downslam comes after punches, not out of nothing)
  local sw2 = { action = "m1", attacking = true, attackKind = "melee", attackRange = 6, actionT = 0.35, actionSure = false, look = { x = 0, z = 1 } }
  b4:update(snap(0.4, me(), { foe(1, 0, -4, sw2) }), 0.05)
  local up = { look = { x = 0, z = 1 }, vel = v(0, 30, 0) }
  local j = b4:update(snap(0.8, me(), { foe(1, 0, -4, up) }), 0.05)
  check("downslam read: guard dropped", j.block ~= true, j.state .. " " .. j.reason)
  check("downslam read: side dash out", j.dash == "left" or j.dash == "right", tostring(j.dash) .. " " .. j.state)
  check("downslam counted", (b4.stats.slamsRead or 0) >= 1)

  -- the game slows us during a string: that is not "stuck", no jump out of it
  local b5 = Brain.new({ seed = 805, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local jumps = 0
  for i = 0, 60 do
    local m = me({ pos = v(0, 3, 0) })
    m.walkSpeed = 4
    local it5 = b5:update(snap(i * 0.05, m, { foe(1, 0, -7, { look = { x = 0, z = 1 } }) }), 0.05)
    if it5.jump then jumps = jumps + 1 end
  end
  check("slowed by the game: no stuck-jump", jumps == 0, jumps)
end


-- 39. sticky targets, counter stances, counter timing, dash combo, a swing from behind
do
  local function guess(id, x, z, t0, act, extra)
    local e = { action = act or "m1", attacking = true, attackKind = "melee", attackRange = 6,
                actionT = t0, actionSure = false, look = { x = 0, z = 1 } }
    if extra then for k, val in pairs(extra) do e[k] = val end end
    return foe(id, x, z, e)
  end
  -- (a) stays on the one it is fighting while someone else wanders closer
  local b = Brain.new({ seed = 901, reactChance = 1, reactionTime = 0, useSkills = false })
  local first = nil
  for i = 0, 100 do
    local t = i * 0.05
    -- foe 2 drifts from 9 studs to 2.5 studs; foe 1 stays at 4
    local it = b:update(snap(t, me(), { foe(1, 0, -4), foe(2, 9 - t * 1.3, 1, { look = { x = 1, z = 0 } }) }), 0.05)
    first = first or it.targetId
    if it.targetId ~= first then first = "switched at " .. t; break end
  end
  check("stays on its target when someone else comes closer", first == 1, first)
  check("no target switches counted", (b.stats.switches or 0) == 0, b.stats.switches)
  -- its target runs off and someone else is hitting it: now it switches
  local b2 = Brain.new({ seed = 902, reactChance = 1, reactionTime = 0, useSkills = false })
  b2:update(snap(0, me(), { foe(1, 0, -4), foe(2, 20, 0) }), 0.05)
  local hp, sw = 100, nil
  for i = 1, 40 do
    local t = i * 0.05
    hp = hp - 1
    local m = me({ hp = hp })
    local it = b2:update(snap(t, m, { foe(1, 0, -4 - t * 16), foe(2, 4, 0, { attacking = true, attackKind = "melee", attackRange = 6 }) }), 0.05)
    if it.targetId == 2 then sw = t; break end
  end
  check("switches when its target has left and someone else is hitting it", sw ~= nil and sw <= 1.5, sw)

  -- (b) a ready counter + a stand-still animation = a counter stance: hands off
  local b3 = Brain.new({ seed = 903, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false, autoCounter = false })
  local hits, sawBait = 0, false
  for i = 0, 22 do
    local t = i * 0.05
    local it = b3:update(snap(t, me(), { guess(1, 0, -4, 0, "skill", { kit = "HeroHunter", attackRange = 9 }) }, { guessing = true }), 0.05)
    if it.m1 or it.skill then hits = hits + 1 end
    if it.state == "HOLD" then sawBait = true end
  end
  check("no hit thrown into a possible counter stance", hits == 0, hits)
  check("waits the stance out", sawBait)
  check("stance counted", (b3.stats.stancesRead or 0) == 1, b3.stats.stancesRead)
  local resumed = false
  for i = 27, 60 do
    local it = b3:update(snap(i * 0.05, me(), { foe(1, 0, -4, { kit = "HeroHunter", look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
    if it.m1 then resumed = true end
  end
  check("attacks again once the stance is over", resumed)
  -- a string in progress stops when they go into counter stance
  local b4 = Brain.new({ seed = 904, reactChance = 1, reactionTime = 0, useSkills = false })
  b4:update(snap(0, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, stunned = true }) }), 0.05)
  check("string started", b4.route ~= nil)
  local c1 = b4:update(snap(0.4, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, countering = true }) }), 0.05)
  check("string dropped on a counter stance", c1.m1 ~= true and b4.route == nil and c1.state == "HOLD", c1.state)

  -- (c) our own counter: thrown at a fresh swing in reach, not at a stale one
  local b5 = Brain.new({ seed = 905, kit = "HeroHunter", reactChance = 1, reactionTime = 0 })
  local f1 = b5:update(snap(0.05, me(), { guess(1, 0, -4, 0) }), 0.05)
  check("fresh swing in reach: counter", f1.state == "COUNTER", f1.state .. " " .. f1.reason)
  local b6 = Brain.new({ seed = 906, kit = "HeroHunter", reactChance = 1, reactionTime = 0 })
  local f2 = b6:update(snap(0.28, me(), { guess(1, 0, -4, 0) }), 0.05)
  check("swing already landing: guard, keep the counter", f2.state ~= "COUNTER" and f2.block == true, f2.state)
  check("counter still ready", b6:_isReady(Brain.KITS.HeroHunter.moves[4].key, me()))

  -- (d) a forward dash that lands is followed by punches and then a move
  local b7 = Brain.new({ seed = 907, reactChance = 1, reactionTime = 0, juke = false, useSkills = false })
  local pos, dashed, combo, m1s, skill = v(0, 3, 0), false, false, 0, false
  for i = 0, 70 do
    local t = i * 0.05
    local stunned = dashed and true or false
    local it = b7:update(snap(t, me({ pos = pos }), { foe(1, 0, -14, { look = { x = 0, z = 1 }, stunned = stunned }) }), 0.05)
    if it.dash == "front" and not dashed then
      dashed = true
      pos = v(0, 3, -11)          -- the dash carries us to them
      b7:configure({ useSkills = true })
    else
      pos = v(pos.x + it.move.x * 16 * 0.05, 3, pos.z + it.move.z * 16 * 0.05)
    end
    if b7.route and b7.route.name == "dashcombo" then combo = true end
    if combo and it.m1 then m1s = m1s + 1 end
    if combo and it.skill then skill = true end
  end
  check("opens with a forward dash from range", dashed)
  check("dash landed: dash combo route", combo)
  check("dash combo: three punches", m1s >= 3, m1s)
  check("dash combo: ends with a move", skill)

  -- (e) a swing from behind by someone else: side dash out instead of turning away from the target
  local b8 = Brain.new({ seed = 908, reactChance = 1, reactionTime = 0, autoCounter = false, useSkills = false })
  for i = 0, 3 do b8:update(snap(i * 0.05, me(), { foe(1, 0, -4), foe(2, 0, 9, { look = { x = 1, z = 0 } }) }), 0.05) end
  b8.lockUntil = 0
  local r = b8:update(snap(0.2, me(), { foe(1, 0, -4), foe(2, 0, 4, { attacking = true, attackKind = "melee", attackRange = 6 }) }), 0.05)
  check("swing from behind: side dash", r.dash == "left" or r.dash == "right", tostring(r.dash) .. " " .. r.state)
  check("awareness: counts who is behind", r.debug and r.debug.around == 2 and r.debug.behind == 1,
    r.debug and (tostring(r.debug.around) .. "/" .. tostring(r.debug.behind)))
end


-- 40. found by the code review of 2.3
do
  local function guess(id, x, y, z, t0, extra)
    local e = { action = "m1", attacking = true, attackKind = "melee", attackRange = 6,
                actionT = t0, actionSure = false, look = { x = 0, z = 1 } }
    if extra then for k, val in pairs(extra) do e[k] = val end end
    local o = foe(id, x, z, e)
    o.pos = v(x, y, z)
    return o
  end
  -- an effect far overhead is not something we're standing in
  local b = Brain.new({ seed = 1001, reactChance = 1, reactionTime = 0, useSkills = false })
  local it = b:update(snap(0, me(), { foe(1, 0, -4) }, { hazards = { { pos = v(0, 43, 0), radius = 6, height = 10, name = "Tornado" } } }), 0.05)
  check("an effect 40 studs overhead: fights on", it.state ~= "EVADE" and it.m1 == true, it.state)
  -- an effect that stays on us wherever we go: stop running after a moment and fight
  local b2 = Brain.new({ seed = 1002, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local pos, evades, m1s = v(0, 3, 0), 0, 0
  for i = 0, 120 do
    local r = b2:update(snap(i * 0.05, me({ pos = pos }), { foe(1, pos.x, pos.z - 3) },
      { hazards = { { pos = v(pos.x, 3, pos.z), radius = 5, height = 8, name = "Aura" } } }), 0.05)
    if r.state == "EVADE" then evades = evades + 1 end
    if r.m1 then m1s = m1s + 1 end
    pos = v(pos.x + r.move.x * 0.8, 3, pos.z + r.move.z * 0.8)
  end
  check("an effect that follows us: gives up running", evades <= 40, evades)
  check("an effect that follows us: goes back to punching", m1s >= 5, m1s)

  -- the target knocked 12 studs away for a long time, an idle player standing next to us: no switch
  local b3 = Brain.new({ seed = 1003, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local switched = false
  for i = 0, 200 do
    local fs = { foe(1, 0, -12, { ragdolled = true }), foe(2, 5, 0, { look = { x = 1, z = 0 } }) }
    if i <= 5 then fs = { foe(1, 0, -4), foe(2, 20, 0, { look = { x = 1, z = 0 } }) } end   -- the fight starts with foe 1
    local r = b3:update(snap(i * 0.05, me(), fs), 0.05)
    if i > 2 and r.targetId ~= 1 then switched = i * 0.05; break end
  end
  check("stays on a knocked-away target past the hold time", switched == false, switched)

  -- an enemy standing 3 studs higher (stairs) stringing M1s: that's a string to guard, not a downslam
  local b4 = Brain.new({ seed = 1004, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  local blocks, slams = 0, 0
  for i = 0, 20 do
    local t = i * 0.05
    local n = math.floor(t / 0.35)
    local r = b4:update(snap(t, me(), { guess(1, 0, 6, -4, n * 0.35) }), 0.05)
    if r.block then blocks = blocks + 1 end
    if string.find(r.reason, "downslam", 1, true) then slams = slams + 1 end
  end
  check("enemy on higher ground: guarded as a string", blocks >= 10, blocks)
  check("enemy on higher ground: not read as a downslam", slams == 0, slams)

  -- a real downslam from point-blank, their air swing showing as an attack: still read as a slam
  local b5 = Brain.new({ seed = 1005, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false })
  b5:update(snap(0.05, me(), { guess(1, 0, 3, -2.2, 0) }), 0.05)
  local up = guess(1, 0, 6, -2.2, 0.4)
  up.vel = v(0, 30, 0)
  local r5 = b5:update(snap(0.45, me(), { up }), 0.05)
  check("point-blank downslam: read as a slam, not guarded", r5.block ~= true and (b5.stats.slamsRead or 0) >= 1,
    r5.state .. " " .. r5.reason)

  -- a slow reaction time doesn't lock the counter away
  local b6 = Brain.new({ seed = 1006, kit = "HeroHunter", reactChance = 1, reactionTime = 0.3 })
  local thrown = false
  for i = 0, 8 do
    local r = b6:update(snap(i * 0.05, me(), { guess(1, 0, 3, -4, 0) }), 0.05)
    if r.state == "COUNTER" then thrown = true end
  end
  check("counter still thrown with a 300 ms reaction time", thrown)
end


-- 41. every character fights in its own style
do
  local names = { "UndyingHero", "StrongestHero", "HeroHunter", "MonsterForm", "DestructiveCyborg", "DeadlyNinja",
                  "BrutalDemon", "BladeMaster", "WildPsychic", "MartialArtist", "TechProdigy", "KJ", "Sorcerer" }
  local okAll, why = true, ""
  for _, key in ipairs(names) do
    local k = Brain.prepareKit(Brain.KITS[key])
    local st = Brain.STYLES[key]
    if not (st and type(st.desc) == "string" and k.style == st and k.routes.bnb and k.routes.dashcombo and k.routes.dump) then
      okAll, why = false, key .. " has no style"
    end
    for _, rn in ipairs({ "bnb", "dashcombo", "dump" }) do
      for _, step in ipairs(k.routes[rn] or {}) do
        if step[1] == "skill" then
          for j = 2, #step do
            if not k.moves[step[j]] then okAll, why = false, key .. "." .. rn .. " names a move it doesn't have" end
          end
        end
        if k.noSlam and (step[1] == "m1jump" or step[1] == "slam") then okAll, why = false, key .. " can't downslam" end
      end
    end
  end
  check("all 13 characters have a style with valid combos", okAll, why)
  check("styles differ: Hero Hunter's main string is built on Flowing Water", Brain.KITS.HeroHunter.routeLabels.bnb ~= nil
    and string.find(Brain.KITS.HeroHunter.routeLabels.bnb, "Flowing Water", 1, true) ~= nil)
  check("zoner opens from range: Wild Psychic tries Crushing Pull first", Brain.KITS.WildPsychic.approach[1] == 1)
  check("brawler walks in: The Strongest Hero has no ranged opener", #Brain.KITS.StrongestHero.approach == 0)

  -- Hero Hunter on an open target: 3 M1, mini uppercut, Flowing Water, side dash, Lethal Whirlwind Stream
  local b = Brain.new({ seed = 1101, kit = "HeroHunter", reactChance = 1, reactionTime = 0 })
  local seq = {}
  for i = 0, 90 do
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, stunned = true }) }), 0.05)
    if it.upper then seq[#seq + 1] = "U"
    elseif it.m1 then seq[#seq + 1] = "m" end
    if it.skill then seq[#seq + 1] = "s" .. it.skill end
    if it.dash == "left" or it.dash == "right" then seq[#seq + 1] = "ds" end
    if #seq >= 7 then break end
  end
  local got = table.concat(seq, " ")
  check("Hero Hunter plays its string: three punches, Flowing Water, Hunter's Grasp", string.find(got, "m m m s1 s3", 1, true) == 1, got)
  check("the state text names the technique", b.kit.routeLabels.bnb ~= nil)

  -- The Strongest Hero, their evasive is down: the full combo, by name
  local b2 = Brain.new({ seed = 1102, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  b2:update(snap(0, me(), { foe(1, 0, -8, { look = { x = 0, z = 1 } }) }), 0.05)
  b2.mem[1].cd.evasive = 99
  b2.lockUntil = 0
  local r2 = b2:update(snap(0.05, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, stunned = true }) }), 0.05)
  check("evasive down: the full combo", b2.route ~= nil and b2.route.name == "dump", b2.route and b2.route.name)
  check("the full combo is the wiki one", string.find(r2.reason, "Consecutive Punches", 1, true) ~= nil, r2.reason)

  -- two of them in reach: Martial Artist uses Whirlwind Drop
  local b3 = Brain.new({ seed = 1103, kit = "MartialArtist", reactChance = 1, reactionTime = 0, flankGuard = false })
  local r3 = b3:update(snap(0, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }), foe(2, 3, -4, { attacking = true, attackKind = "ranged", attackRange = 1, look = { x = 0, z = -1 } }) }), 0.05)
  check("a crowd in reach: the crowd move", r3.state == "CROWD" and r3.skill == 3, r3.state .. " " .. tostring(r3.skill) .. " " .. r3.reason)
  -- one of them: no crowd move wasted
  local b4 = Brain.new({ seed = 1104, kit = "MartialArtist", reactChance = 1, reactionTime = 0 })
  local r4 = b4:update(snap(0, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
  check("one enemy: no crowd move", r4.state ~= "CROWD", r4.state)

  -- their counter is ready: open with a shot or a grab, not a punch
  local b5 = Brain.new({ seed = 1105, kit = "TechProdigy", reactChance = 1, reactionTime = 0 })
  local opener, punchedFirst = nil, false
  for i = 0, 10 do
    local it = b5:update(snap(i * 0.05, me(), { foe(1, 0, -5, { kit = "HeroHunter", look = { x = 0, z = 1 } }) }), 0.05)
    if it.state == "OPENER" then opener = it.skillName; break end
    if it.m1 then punchedFirst = true; break end
  end
  check("counter ready: opens with something a counter can't catch", opener ~= nil and not punchedFirst, tostring(opener))
  -- the styles can be switched off
  local b6 = Brain.new({ seed = 1106, kit = "HeroHunter", reactChance = 1, reactionTime = 0, useStyle = false })
  b6:update(snap(0, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, stunned = true }) }), 0.05)
  check("styles off: generic routes", b6.route ~= nil and b6.route.name ~= "bnb", b6.route and b6.route.name)
end


-- 42. blocking punches: a counter on cooldown is no excuse
do
  local function punch(t0, extra)
    local e = { action = "m1", attacking = true, attackKind = "melee", attackRange = 6,
                actionT = t0, actionSure = true, look = { x = 0, z = 1 } }
    if extra then for k, val in pairs(extra) do e[k] = val end end
    return foe(1, 0, -4, e)
  end
  -- counter thrown once; on the next punch it is cooling down: block
  local b = Brain.new({ seed = 1201, kit = "HeroHunter", reactChance = 1, reactionTime = 0 })
  local r1 = b:update(snap(0.02, me(), { punch(0) }), 0.05)
  check("first punch: counter", r1.state == "COUNTER", r1.state)
  b.lockUntil = 0
  local r2 = b:update(snap(2.02, me(), { punch(2.0) }), 0.05)
  check("counter cooling down: the next punch is blocked", r2.block == true, r2.state .. " " .. r2.reason)
  -- a known 4-punch string: guard up for all of it, then punish
  local b2 = Brain.new({ seed = 1202, kit = "HeroHunter", reactChance = 1, reactionTime = 0, autoCounter = false, autoDash = false, useSkills = false })
  local guard, open, punished = 0, 0, false
  for i = 0, 40 do
    local t = i * 0.05
    local n = math.min(math.floor(t / 0.34), 3)
    local f = punch(n * 0.34)
    if t > 3 * 0.34 + 0.9 then f = foe(1, 0, -4, { look = { x = 0, z = 1 } }) end     -- the string is over
    local r = b2:update(snap(t, me(), { f }), 0.05)
    if t <= 3 * 0.34 + 0.3 then
      if r.block then guard = guard + 1 else open = open + 1 end
    elseif r.m1 then punished = true end
  end
  check("guard stays up through their whole string", guard >= 24 and open <= 3, guard .. " up / " .. open .. " down")
  check("punishes when the string is over", punished)
  check("the label says what it reads", b2:update(snap(9, me(), { punch(9) }), 0.05).debug.sees == "punch 1")
end


-- 43. a move a guard doesn't stop is dodged, not blocked
do
  local function shove(extra)
    local e = { action = "skill", attacking = true, attackKind = "melee", attackRange = 6, actionT = 0, actionSure = true,
                attackUnblockable = true, moveName = "Shove", look = { x = 0, z = 1 } }
    if extra then for k, val in pairs(extra) do e[k] = val end end
    return foe(1, 0, -4, e)
  end
  local b = Brain.new({ seed = 1301, reactChance = 1, reactionTime = 0, autoCounter = false })
  local r = b:update(snap(0.05, me(), { shove() }), 0.05)
  check("unblockable move: not blocked", r.block ~= true, r.state)
  check("unblockable move: side dash out", r.dash == "left" or r.dash == "right", tostring(r.dash) .. " " .. r.reason)
  check("it names the move", string.find(r.reason, "Shove", 1, true) ~= nil, r.reason)
  check("the label says it can't be blocked", r.debug and string.find(tostring(r.debug.sees), "can't be blocked", 1, true) ~= nil,
    r.debug and r.debug.sees)
  -- side dash spent: back dash; both spent: walk out of reach, still no guard
  local b2 = Brain.new({ seed = 1302, reactChance = 1, reactionTime = 0, autoCounter = false })
  b2.ready.side = 99
  local r2 = b2:update(snap(0.05, me(), { shove() }), 0.05)
  check("side dash spent: back dash", r2.dash == "back" and r2.block ~= true, tostring(r2.dash))
  local b3 = Brain.new({ seed = 1303, reactChance = 1, reactionTime = 0, autoCounter = false })
  b3.ready.side, b3.ready.front = 99, 99
  local r3 = b3:update(snap(0.05, me(), { shove() }), 0.05)
  check("no dash left: backs out, no guard", r3.block ~= true and r3.move.z > 0.5, r3.state .. " " .. r3.move.z)
  -- the host knows who the danger is (for the on-screen marks)
  check("intent names the attacker", r.threat == "unblock" and r.threatId == 1)
  -- a blockable move from the same spot is still blocked
  local b4 = Brain.new({ seed = 1304, reactChance = 1, reactionTime = 0, autoCounter = false, autoDash = false })
  local r4 = b4:update(snap(0.05, me(), { shove({ attackUnblockable = false, moveName = "Consecutive Punches" }) }), 0.05)
  check("a blockable move is blocked", r4.block == true, r4.state)
end


-- 44. things that made it hover and hop instead of punching
do
  -- someone jumping near us who hasn't been punching: not a downslam, keep fighting
  local b = Brain.new({ seed = 1401, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local evades, m1s = 0, 0
  for i = 0, 40 do
    local t = i * 0.05
    local hop = { look = { x = 0, z = 1 }, vel = v(0, (i % 10 < 5) and 30 or -30, 0) }
    local f = foe(1, 0, -3, hop)
    f.pos = v(0, 3 + ((i % 10 < 5) and (i % 10) or (10 - i % 10)), -3)
    local r = b:update(snap(t, me(), { f }, { guessing = true }), 0.05)
    if r.state == "EVADE" then evades = evades + 1 end
    if r.m1 then m1s = m1s + 1 end
  end
  check("a hopping enemy is not read as a downslam", evades == 0, evades)
  check("keeps punching a hopping enemy", m1s >= 4, m1s)
  -- one swing then a hop: still not a downslam (it takes a string)
  local b2 = Brain.new({ seed = 1402, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false })
  local one = { action = "m1", attacking = true, attackKind = "melee", attackRange = 6, actionT = 0, actionSure = true, look = { x = 0, z = 1 } }
  b2:update(snap(0.05, me(), { foe(1, 0, -4, one) }), 0.05)
  local r2 = b2:update(snap(0.6, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 }, vel = v(0, 30, 0) }) }), 0.05)
  check("one punch then a hop: no downslam scare", (b2.stats.slamsRead or 0) == 0, r2.state .. " " .. r2.reason)
  -- leaving an unblockable move on foot: no hop
  local b3 = Brain.new({ seed = 1403, reactChance = 1, reactionTime = 0, autoCounter = false })
  b3.ready.side, b3.ready.front = 99, 99
  local sh = { action = "skill", attacking = true, attackKind = "melee", attackRange = 6, actionT = 0, actionSure = true,
               attackUnblockable = true, moveName = "Shove", look = { x = 0, z = 1 } }
  local r3 = b3:update(snap(0.05, me(), { foe(1, 0, -4, sh) }), 0.05)
  check("walks out of an unblockable move without hopping", r3.jump ~= true and r3.move.z > 0.5, tostring(r3.jump))
end


-- 45. thinking before a move, learning the opponent, knowing what they are
do
  -- a move's chance to land: high on someone who can't move, low on someone running across at its edge
  local b = Brain.new({ seed = 1501, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  local function seen(extra, x, z)
    local f = foe(1, x or 0, z or -5, extra)
    for i = 0, 6 do
      local fx = (x or 0) + ((extra and extra.vel and extra.vel.x) or 0) * i * 0.05
      local g = foe(1, fx, z or -5, extra)
      b:update(snap(i * 0.05, me(), { g }), 0.05)
      f = g
    end
    return b._tgt
  end
  local np = b.kit.moves[1]                 -- Normal Punch: 0.55 s windup, range 7
  local still = seen({ stunned = true, look = { x = 0, z = 1 } })
  local pStill = b:_weigh(me(), still, np, 0.1)
  local b2 = Brain.new({ seed = 1502, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  b = b2
  local runner = seen({ vel = v(18, 0, 0), look = { x = 1, z = 0 } }, 0, -6)
  local pRun = b2:_weigh(me(), runner, np, 0.1)
  check("a stunned target: the move will land", pStill > 0.9, pStill)
  check("someone running across at its edge: it probably won't", pRun < 0.35, pRun)
  -- thinking: of two moves, the likelier one; none when even the best won't land
  local pick = b2:_think(me(), runner, b2.kit.moves, { 1, 2 }, 0.1, false)
  check("holds its moves on a target they won't reach", pick == nil and b2.thought ~= nil
    and string.find(b2.thought.text, "punching instead", 1, true) ~= nil, b2.thought and b2.thought.text)
  local b3 = Brain.new({ seed = 1503, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  b = b3
  local near = seen({ stunned = true, look = { x = 0, z = 1 } }, 0, -4)
  local pick3, ax, az = b3:_think(me(), near, b3.kit.moves, { 1, 2 }, 0.1, true)
  check("picks a move into an opening, with an aim point", pick3 ~= nil and ax ~= nil and az ~= nil)
  check("says what it weighed", string.find(b3.thought.text, "Normal Punch", 1, true) ~= nil
    and string.find(b3.thought.text, "%%", 1) ~= nil, b3.thought.text)
  -- in a real update: an aimed move goes where they will be, not where they are
  local b4 = Brain.new({ seed = 1504, kit = "StrongestHero", reactChance = 1, reactionTime = 0, useStyle = false })
  local aimX = nil
  for i = 0, 60 do
    local x = -3 + i * 0.05 * 4          -- drifting right at 4 studs/s, stunned (in a combo)
    local it = b4:update(snap(i * 0.05, me(), { foe(1, x, -3, { vel = v(4, 0, 0), stunned = true, look = { x = 0, z = 1 } }) }), 0.05)
    if it.skill and it.lookAt then aimX = it.lookAt.x - x; break end
  end
  check("a move is aimed ahead of a moving target", aimX ~= nil and aimX > 0.1, aimX)

  -- learning: the combo that has hurt this opponent is chosen over the one that hasn't
  local b5 = Brain.new({ seed = 1505, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  b5:update(snap(0, me(), { foe(1, 0, -9) }), 0.05)
  local first = b5:_routeFor(me(), true)
  check("untried on them: starts with the character's main string", first == "bnb", first)
  b5.routeBook["bot"] = { bnb = { n = 4, dmg = 1 }, slam = { n = 4, dmg = 14 } }
  local learned = b5:_routeFor(me(), true)
  check("after scoring: the one that takes health off them", learned == "slam", learned)
  -- a combo is scored by the health it took
  local b6 = Brain.new({ seed = 1506, kit = "StrongestHero", reactChance = 1, reactionTime = 0, useSkills = false })
  local hp = 100
  for i = 0, 80 do
    if i > 4 and i % 8 == 0 then hp = hp - 3 end
    b6:update(snap(i * 0.05, me(), { foe(1, 0, -3, { hp = hp, look = { x = 0, z = 1 } }) }), 0.05)
  end
  local book = b6.routeBook["bot"]
  local any = false
  for _, e in pairs(book or {}) do if e.n >= 1 and e.dmg > 0 then any = true end end
  check("combos are scored by the damage they did", any)

  -- knowing what they are
  local b7 = Brain.new({ seed = 1507, reactChance = 1, reactionTime = 0 })
  local r7 = b7:update(snap(0, me(), { foe(1, 0, -20, { kit = "WildPsychic" }) }), 0.05)
  check("Wild Psychic is read as a zoner", r7.debug.matchup ~= nil and string.find(r7.debug.matchup, "zoner", 1, true) ~= nil, r7.debug.matchup)
  local b8 = Brain.new({ seed = 1508, reactChance = 1, reactionTime = 0 })
  local r8 = b8:update(snap(0, me(), { foe(1, 0, -20, { kit = "KJ" }) }), 0.05)
  check("KJ is read as having a counter", string.find(tostring(r8.debug.matchup), "counter", 1, true) ~= nil, r8.debug.matchup)
  check("thinking can be switched off", Brain.new({ think = false }).cfg.think == false)
end


-- 46. training: profiles, the simulated-exchange planner, the thinking space, saving
do
  -- watching someone: what they do is counted in their profile, by name
  local b = Brain.new({ seed = 1601, reactChance = 1, reactionTime = 0, fightMode = false })
  for i = 0, 40 do
    local t = i * 0.05
    local n = math.floor(t / 0.4)
    b:update(snap(t, me(), { foe(1, 0, -30, { name = "Alice", action = "m1", attacking = true, attackKind = "melee",
      attackRange = 6, actionT = n * 0.4, actionSure = true }) }), 0.05)
  end
  local pa = b.profiles["Alice"]
  check("a profile per player name", pa ~= nil and pa.seen > 1.5, pa and pa.seen)
  check("their swings are counted", pa ~= nil and pa.swings >= 4, pa and pa.swings)
  -- watching the field: Bob hits Carol (neither is our target)
  local b2 = Brain.new({ seed = 1602, reactChance = 1, reactionTime = 0, fightMode = false })
  for i = 0, 10 do
    local hp = (i >= 6) and 90 or 100
    b2:update(snap(i * 0.05, me(), {
      foe(1, 20, -20, { name = "Bob", action = "m1", attacking = true, attackKind = "melee", attackRange = 6, look = { x = 1, z = 0 } }),
      foe(2, 24, -20, { name = "Carol", hp = hp }) }), 0.05)
  end
  check("a hit between two other players is learned from", b2.profiles["Bob"].landed >= 1 and b2.profiles["Carol"].tookHits >= 1,
    b2.profiles["Bob"].landed)
  -- losing to someone makes it more careful with them
  local b3 = Brain.new({ seed = 1603, reactChance = 1, reactionTime = 0 })
  b3:update(snap(0, me({ hp = 100 }), { foe(1, 0, -4, { name = "Dave", attacking = true, attackKind = "melee", attackRange = 6 }) }), 0.05)
  b3:update(snap(0.05, me({ hp = 60 }), { foe(1, 0, -4, { name = "Dave", attacking = true, attackKind = "melee", attackRange = 6 }) }), 0.05)
  local dead = me({ hp = 0 })
  dead.dead = true
  b3:update(snap(0.1, dead, { foe(1, 0, -4, { name = "Dave" }) }), 0.05)
  check("a loss is learned from", b3.profiles["Dave"].beatMe == 1 and b3.profiles["Dave"].caution > 0, b3.profiles["Dave"].caution)

  -- the planner: someone who guards everything -> open with a guard break
  local b4 = Brain.new({ seed = 1604, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  b4:update(snap(0, me(), { foe(1, 0, -9, { name = "Turtle" }) }), 0.05)
  local pt = b4.profiles["Turtle"]
  pt.seen, pt.blocks, pt.myBlocked, pt.myHit, pt.swings = 60, 30, 25, 2, 3
  local plan = b4:_simulate(me(), b4._tgt, 0.1)
  check("someone who blocks everything: the plan is to break the guard", plan.name == "break", plan.name)
  check("it really ran the simulations", plan.sims >= 900 and (b4.stats.sims or 0) >= 900, plan.sims)
  -- someone who always swings first, and we have a counter -> let them swing
  local b5 = Brain.new({ seed = 1605, kit = "HeroHunter", reactChance = 1, reactionTime = 0 })
  b5:update(snap(0, me(), { foe(1, 0, -9, { name = "Masher" }) }), 0.05)
  local pm = b5.profiles["Masher"]
  pm.seen, pm.swings, pm.blocks, pm.myHit, pm.myBlocked = 60, 150, 0, 3, 12
  local plan5 = b5:_simulate(me(), b5._tgt, 0.1)
  check("someone who always swings first: the plan is to let them and punish", plan5.name == "wait", plan5.name)
  -- nothing known about them: punch first
  local b6 = Brain.new({ seed = 1606, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  b6:update(snap(0, me(), { foe(1, 0, -9, { name = "Stranger" }) }), 0.05)
  b6.profiles["Stranger"].myHit = 6
  check("someone our punches land on: punch first", b6:_simulate(me(), b6._tgt, 0.1).name == "rush")
  -- the plan is used: against the turtle it opens with a guard break, not a punch
  local b7 = Brain.new({ seed = 1607, kit = "StrongestHero", reactChance = 1, reactionTime = 0, simAct = true })
  b7:update(snap(0, me(), { foe(1, 0, -9, { name = "Turtle2" }) }), 0.05)
  local p7 = b7.profiles["Turtle2"]
  p7.seen, p7.blocks, p7.myBlocked, p7.myHit, p7.swings = 60, 30, 25, 2, 3
  b7.lockUntil = 0
  local r7 = b7:update(snap(0.4, me(), { foe(1, 0, -3, { name = "Turtle2", look = { x = 0, z = 1 } }) }), 0.05)
  check("with simAct the plan is acted on: guard break first", r7.state == "GUARDBREAK", r7.state .. " " .. r7.reason)
  -- by default the plan is only shown: it punches as usual
  local b7b = Brain.new({ seed = 1607, kit = "StrongestHero", reactChance = 1, reactionTime = 0 })
  b7b:update(snap(0, me(), { foe(1, 0, -9, { name = "Turtle3" }) }), 0.05)
  local p7b = b7b.profiles["Turtle3"]
  p7b.seen, p7b.blocks, p7b.myBlocked, p7b.myHit, p7b.swings = 60, 30, 25, 2, 3
  b7b.lockUntil = 0
  local r7b = b7b:update(snap(0.4, me(), { foe(1, 0, -3, { name = "Turtle3", look = { x = 0, z = 1 } }) }), 0.05)
  check("by default the plan is shown, not acted on", r7b.state ~= "GUARDBREAK" and r7b.debug.plan ~= nil, r7b.state)
  check("the label shows the simulated plan", r7.debug and r7.debug.plan ~= nil and string.find(r7.debug.plan, "simulated", 1, true) ~= nil,
    r7.debug and r7.debug.plan)

  -- the thinking space: everyone, with where they are expected next
  local b8 = Brain.new({ seed = 1608, reactChance = 1, reactionTime = 0 })
  for i = 0, 5 do
    b8:update(snap(i * 0.05, me(), { foe(1, i * 0.5, -10, { name = "Runner", vel = v(10, 0, 0) }), foe(2, -8, 6, { name = "Other" }) }), 0.05)
  end
  local ts = b8:thinkingSpace()
  local runner = nil
  for _, e in ipairs(ts.ents) do if e.name == "Runner" then runner = e end end
  check("thinking space holds everyone", #ts.ents == 2 and runner ~= nil)
  check("with where they will be in half a second", runner ~= nil and runner.px > runner.x + 2, runner and (runner.px - runner.x))
  -- saving and loading
  local saved = b4:exportTraining()
  local fresh = Brain.new({ seed = 1609 })
  local okImp, n = fresh:importTraining(saved)
  check("training loads into a new brain", okImp and n >= 1 and fresh.profiles["Turtle"] ~= nil and fresh.profiles["Turtle"].blocks == 30)
  check("bad training data is refused, not crashed on", fresh:importTraining("junk") == false and (fresh:importTraining({ profiles = { x = 5 } })) == true)
end


-- 47. the neural network is real and learns; guesses are not guarded when switched off
do
  -- backpropagation works: it learns a rule it was never told (attack when close AND facing)
  local r = 12345
  local function rnd() r = (r * 16807) % 2147483647; return r / 2147483647 end
  local net = Brain.NN.new({ 2, 8, 1 }, rnd)
  local function sample()
    local a, b2 = rnd(), rnd()
    return { a, b2 }, ((a > 0.5 and b2 > 0.5) and 1 or 0)
  end
  local function errorRate()
    local wrong = 0
    for _ = 1, 400 do
      local x, y = sample()
      if ((net:forward(x) >= 0.5) and 1 or 0) ~= y then wrong = wrong + 1 end
    end
    return wrong / 400
  end
  local before = errorRate()
  for _ = 1, 6000 do
    local x, y = sample()
    net:train(x, y, 0.05)
  end
  local after = errorRate()
  check("the network learns by backpropagation", after < 0.08 and after < before, before .. " -> " .. after)
  check("it counts its weights", net:count() == 2 * 8 + 8 + 8 + 1, net:count())

  -- live: someone who punches every time they are close; the predictor learns it while watching
  local b = Brain.new({ seed = 1701, reactChance = 1, reactionTime = 0, fightMode = false })
  for i = 0, 2400 do
    local t = i * 0.05
    local phase = t % 4
    local close = phase < 2                       -- 2 s close and punching, 2 s away and idle
    local e = { name = "Puncher" }
    if close then
      local n = math.floor(t / 0.4)
      e.action, e.attacking, e.attackKind, e.attackRange, e.actionT, e.actionSure = "m1", true, "melee", 6, n * 0.4, true
    end
    b:update(snap(t, me(), { foe(1, 0, close and -4 or -13, e) }), 0.05)
  end
  local lg = b:learned()
  check("it learns live: samples logged", lg.samples >= 400 and lg.steps >= 400, lg.samples)
  check("and gets better than a coin flip at predicting their attacks", lg.acc >= 0.7, lg.acc)
  check("the default (small) network has 828 weights", lg.weights == 828, lg.weights)
  check("looks at players are counted", lg.observed >= 2000, lg.observed)
  -- switched off: it stops learning
  local b2 = Brain.new({ seed = 1702, learnLive = false })
  for i = 0, 100 do b2:update(snap(i * 0.05, me(), { foe(1, 0, -4, { name = "X" }) }), 0.05) end
  check("live learning can be switched off", b2:learned().samples == 0)
  -- the network is saved and loaded with the training
  local fresh = Brain.new({ seed = 1703 })
  fresh:importTraining(b:exportTraining())
  check("the trained network is loaded back", fresh.net.steps == b.net.steps
    and math.abs(fresh.net.w[1][1][1] - b.net.w[1][1][1]) < 1e-4)
  local bad = Brain.new({ seed = 1704 })
  local w0 = bad.net.w[1][1][1]
  bad:importTraining({ net = { sizes = { 3, 3, 1 }, w = {}, b = {} } })
  check("a network of another shape is not loaded", bad.net.w[1][1][1] == w0)

  -- guesses not guarded (the real-game default): it punches the one in reach instead of standing behind its guard
  local b3 = Brain.new({ seed = 1705, reactChance = 1, reactionTime = 0, blockGuesses = false, expAnticipation = false, simWait = false,
                         useSkills = false })
  local blocks, m1s = 0, 0
  local hp3, counted3 = 100, -1
  for i = 0, 60 do
    local t = i * 0.05
    local n = math.floor(t / 0.5)
    -- (its punches do land: each takes 3 off them a moment later)
    if t - b3.lastM1 >= 0.15 and counted3 ~= b3.lastM1 and b3.lastM1 > -50 then hp3 = hp3 - 3; counted3 = b3.lastM1 end
    local it = b3:update(snap(t, me(), { foe(1, 0, -3, { action = "skill", attacking = true, attackKind = "melee", attackRange = 9,
      actionT = n * 0.5, actionSure = false, hp = hp3, look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
    -- (a guard while its own string is on cooldown is a different rule: not counted here)
    if it.block and t >= (b3.ready.m1string or 0) then blocks = blocks + 1 end
    if it.m1 then m1s = m1s + 1 end
  end
  check("guessed animations: no guard, it punches", blocks <= 6 and m1s >= 6, blocks .. " blocks, " .. m1s .. " punches")
  -- a punch it knows is still guarded with that setting
  local b4 = Brain.new({ seed = 1706, reactChance = 1, reactionTime = 0, blockGuesses = false, autoCounter = false, autoDash = false, useSkills = false })
  local r4 = b4:update(snap(0.05, me(), { foe(1, 0, -4, { action = "m1", attacking = true, attackKind = "melee", attackRange = 6,
    actionT = 0, actionSure = true, look = { x = 0, z = 1 } }) }), 0.05)
  check("a punch it recognises is still guarded", r4.block == true, r4.state)
end


-- 48. what beats our techniques: armor
do
  local function armored(extra)
    local e = { action = "skill", attacking = true, attackKind = "melee", attackRange = 7, actionT = 0, actionSure = true,
                attackArmor = true, moveName = "Beatdown", look = { x = 0, z = 1 } }
    if extra then for k, val in pairs(extra) do e[k] = val end end
    return e
  end
  -- mid-string, they start an armored move: stop punching, guard it
  local b = Brain.new({ seed = 1801, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  b:update(snap(0, me(), { foe(1, 0, -3, { look = { x = 0, z = 1 }, stunned = true }) }), 0.05)
  check("a string is running", b.route ~= nil)
  local m1s, blocks = 0, 0
  for i = 1, 12 do
    local r = b:update(snap(0.3 + i * 0.05, me(), { foe(1, 0, -3, armored({ actionT = 0.3 })) }), 0.05)
    if r.m1 then m1s = m1s + 1 end
    if r.block then blocks = blocks + 1 end
  end
  check("no punch thrown into an armored move", m1s == 0, m1s)
  check("it guards the armored move instead", blocks >= 8, blocks)
  check("the string is dropped", b.route == nil)
  -- armored and out of its reach: keep out, don't walk into it
  local b2 = Brain.new({ seed = 1802, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local wpos, closest = v(0, 3, 0), 99
  for i = 1, 6 do
    local r2 = b2:update(snap(i * 0.05, me({ pos = wpos }), { foe(1, 0, -11, armored()) }), 0.05)
    wpos = v(wpos.x + r2.move.x * 0.8, 3, wpos.z + r2.move.z * 0.8)
    closest = math.min(closest, 11 + wpos.z)
  end
  check("stays out of an armored move's reach while it is live", closest >= 7.4, closest)
  local b2b = Brain.new({ seed = 1804, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false })
  local r2b = b2b:update(snap(0.05, me(), { foe(1, 0, -3, armored()) }), 0.05)
  check("the label says armored", string.find(tostring(r2b.debug.sees), "armored", 1, true) ~= nil, r2b.debug.sees)
  -- switched off: it punches as before
  local b3 = Brain.new({ seed = 1803, reactChance = 1, reactionTime = 0, useSkills = false, autoCounter = false, autoDash = false,
                         respectArmor = false, autoBlock = false })
  local punched = false
  for i = 0, 10 do
    local r = b3:update(snap(i * 0.05, me(), { foe(1, 0, -3, armored({ attacking = false, attackArmor = true })) }), 0.05)
    if r.m1 then punched = true end
  end
  check("an armored character that isn't using the move is punched as normal", punched)
end


-- 49. the phone-sized network: memory, a fingerprint per player, the crowd, four predictions
do
  local big = { seed = 1901, reactChance = 1, reactionTime = 0, fightMode = false,
                netHidden = { 128, 64 }, netHistory = 8, netEmbed = 8 }
  local b = Brain.new(big)
  check("the phone network has 20,420 weights", b:learned().weights == 20420, b:learned().weights)
  check("its input is 8 looks x 10 numbers + an 8-number fingerprint + 4 about the crowd", b.net.sizes[1] == 92 and b.net.sizes[#b.net.sizes] == 4)
  -- "Feinter" guards right after every punch they throw; "Masher" just keeps punching. Same looks, different people.
  local t0 = os.clock()
  local updates = 0
  for i = 0, 3600 do
    local t = i * 0.05
    local ph = t % 1.2
    local fe = { name = "Feinter", look = { x = 0, z = 1 } }
    if ph < 0.4 then fe.action, fe.attacking, fe.attackKind, fe.attackRange, fe.actionT, fe.actionSure = "m1", true, "melee", 6, t - ph, true
    elseif ph < 0.9 then fe.action, fe.blocking = "block", true end
    b:update(snap(t, me(), { foe(1, 0, -4, fe) }), 0.05)
    updates = updates + 1
  end
  local perUpdate = (os.clock() - t0) / updates * 1000
  print(string.format("   phone network: %.3f ms per update here, %d samples, attack guesses right %d%%",
    perUpdate, b:learned().samples, math.floor(b:learned().acc * 100 + 0.5)))
  local lg = b:learned()
  check("it learns live with the big network", lg.samples >= 500 and lg.acc >= 0.7, lg.acc)
  local pf = b.profiles["Feinter"]
  local moved = 0
  for i = 1, #(pf.emb or {}) do moved = moved + math.abs(pf.emb[i]) end
  check("each player gets a learned fingerprint", pf.emb ~= nil and #pf.emb == 8 and moved > 0.01, moved)
  -- right after the Feinter's punch, the network expects the guard
  local m = b.mem[1]
  check("it predicts guard, attack, dash and counter", m.pAtk ~= nil and m.pBlk ~= nil and m.pDash ~= nil and m.pCtr ~= nil)
  local sawGuardCall = false
  for i = 3601, 3700 do
    local t = i * 0.05
    local ph = t % 1.2
    local fe = { name = "Feinter", look = { x = 0, z = 1 } }
    if ph < 0.4 then fe.action, fe.attacking, fe.attackKind, fe.attackRange, fe.actionT, fe.actionSure = "m1", true, "melee", 6, t - ph, true
    elseif ph < 0.9 then fe.action, fe.blocking = "block", true end
    b:update(snap(t, me(), { foe(1, 0, -4, fe) }), 0.05)
    if ph > 0.25 and ph < 0.4 and (b.mem[1].pBlk or 0) > 0.5 then sawGuardCall = true end
  end
  check("it has learned their habit: a guard follows their punch", sawGuardCall)
  -- learning never takes more than its budget per update
  local b2 = Brain.new(big)
  local list = {}
  for k = 1, 6 do list[k] = foe(k, k * 2 - 7, -5, { name = "P" .. k }) end
  for i = 0, 60 do b2:update(snap(i * 0.05, me(), list), 0.05) end
  local s0 = b2.net.steps
  b2:update(snap(61 * 0.05, me(), list), 0.05)
  check("at most 2 learning steps per update, however many players", b2.net.steps - s0 <= 2, b2.net.steps - s0)
  -- saved and loaded, fingerprints included
  local fresh = Brain.new(big)
  fresh:importTraining(b:exportTraining())
  check("the big network and the fingerprints load back", fresh.net.steps == b.net.steps
    and fresh.profiles["Feinter"].emb ~= nil and #fresh.profiles["Feinter"].emb == 8)
  local small = Brain.new({ seed = 1902 })
  local w0 = small.net.w[1][1][1]
  small:importTraining(b:exportTraining())
  check("a saved network of another size is not forced into this one", small.net.w[1][1][1] == w0)
end


-- 50. answers to what beats its techniques (from the wiki research)
do
  -- a 4th punch that would miss is not thrown
  local b = Brain.new({ seed = 2001, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false, useStyle = false })
  for i = 0, 3 do b:update(snap(i * 0.05, me(), { foe(1, 0, -5 - i * 0.05, { vel = v(0, 0, -16), look = { x = 0, z = 1 } }) }), 0.05) end
  b.combo, b.lastM1, b.lockUntil = 3, -0.2, 0      -- three thrown (and landed), the 4th is due
  b.mem[1].hitByMeT, b.mem[1].dry = 0.1, 0
  b.route = nil
  local threw = false
  for i = 5, 10 do
    local r = b:update(snap(i * 0.05, me(), { foe(1, 0, -5.4 - (i - 5) * 0.8, { vel = v(0, 0, -16), look = { x = 0, z = 1 } }) }), 0.05)
    if r.m1 then threw = true end
  end
  check("the 4th punch isn't thrown at someone slipping out of reach", not threw and (b.stats.fourthsHeld or 0) >= 1, tostring(b.stats.fourthsHeld))
  -- no forward dash into a raised guard; a dash at an open target still happens
  local function dashes(extra)
    local bb = Brain.new({ seed = 2002, reactChance = 1, reactionTime = 0, useSkills = false })
    for i = 0, 30 do
      local r = bb:update(snap(i * 0.05, me(), { foe(1, 0, -14, extra) }), 0.05)
      if r.dash == "front" then return true end
    end
    return false
  end
  check("no forward dash into a raised guard", dashes({ blocking = true, look = { x = 0, z = 1 } }) == false)
  check("no forward dash into a ready counter", dashes({ kit = "HeroHunter", look = { x = 0, z = 1 } }) == false)
  check("it still dashes at an open target", dashes({ look = { x = 0, z = 1 } }) == true)
  -- a move a counter can't catch: the counter is kept
  local b3 = Brain.new({ seed = 2003, kit = "HeroHunter", reactChance = 1, reactionTime = 0 })
  local r3 = b3:update(snap(0.05, me(), { foe(1, 0, -4, { action = "skill", attacking = true, attackKind = "melee", attackRange = 8,
    actionT = 0, actionSure = true, attackUncounterable = true, moveName = "Weboom", look = { x = 0, z = 1 } }) }), 0.05)
  check("no counter thrown at a move it can't catch", r3.state ~= "COUNTER", r3.state)
end


-- 51. hit-confirmed combos: it checks that its hits land before going on
do
  -- punches that do nothing (their health never drops, they aren't stunned): no jump, slam, dash or move follows
  local b = Brain.new({ seed = 2101, reactChance = 1, reactionTime = 0 })
  local m1s, commits = 0, 0
  for i = 0, 80 do
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
    if it.m1 and not it.jump and not it.slam then m1s = m1s + 1 end
    if it.jump or it.slam or it.skill or it.dash then commits = commits + 1 end
  end
  check("hits not landing: the combo is dropped", (b.stats.combosDropped or 0) >= 1, b.stats.combosDropped)
  check("hits not landing: no jump, slam, dash or move thrown at air", commits == 0, commits)
  check("it keeps probing with punches", m1s >= 4, m1s)
  -- (a string at full pace would be 10 or more punches in these 4 seconds)
  check("but it slows down: each probe waits for the verdict on the last", m1s <= 7, m1s)
  check("the dry run is counted", (b.mem[1].dry or 0) >= 3, b.mem[1].dry)
  -- punches that land (health drops after each): the combo goes on to its downslam
  local b2 = Brain.new({ seed = 2102, reactChance = 1, reactionTime = 0, autoDash = false })
  local hp, counted, slams = 100, -1, 0
  for i = 0, 80 do
    local t = i * 0.05
    if t - b2.lastM1 >= 0.15 and counted ~= b2.lastM1 and b2.lastM1 > -50 then hp = hp - 3; counted = b2.lastM1 end
    local it = b2:update(snap(t, me(), { foe(1, 0, -4, { hp = hp, look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
    if it.skill then slams = slams + 1 end
  end
  -- (one drop is fine: after a long move the last confirmed hit is stale, and it starts a fresh string)
  check("hits landing: the combo carries on to its move", slams >= 1 and (b2.stats.combosDropped or 0) <= 2,
    slams .. " moves, " .. tostring(b2.stats.combosDropped) .. " dropped")
  -- a punch that hit air is a miss, not a guard: no guard break at nobody
  local b3 = Brain.new({ seed = 2103, reactChance = 1, reactionTime = 0, useSkills = false, autoDash = false })
  local guardBreaks = 0
  for i = 0, 80 do
    local t = i * 0.05
    -- in reach when the punch goes out, out of reach by the time it would land
    local since = t - b3.lastM1
    local z = (since < 0.1 or since > 0.6 or b3.lastM1 < -50) and -4.5 or -7.5
    local it = b3:update(snap(t, me(), { foe(1, 0, z, { look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
    if it.state == "GUARDBREAK" or it.slam then guardBreaks = guardBreaks + 1 end
  end
  local mm = b3.mem[1]
  check("punches that hit air are counted as misses", (mm.missed or 0) >= 2, mm.missed)
  check("misses are not read as a guard: no guard break at nobody", guardBreaks == 0, guardBreaks)
  check("the label says what the last punch did", (function()
    local r = b3:update(snap(4.1, me(), { foe(1, 0, -7.5, { look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
    return r.debug.lastHit == "missed" or r.debug.lastHit == nil
  end)())
  -- switched off: it runs the whole combo as before
  local b4 = Brain.new({ seed = 2104, reactChance = 1, reactionTime = 0, confirmHits = false, useStyle = false })
  local threw = 0
  for i = 0, 80 do
    local it = b4:update(snap(i * 0.05, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
    if it.jump or it.slam or it.dash then threw = threw + 1 end
  end
  check("the check can be switched off", threw >= 1 and (b4.stats.combosDropped or 0) == 0, threw)
end


--------------------------------------------------------------------------------
-- From here on: the defaults the script ships with (RealNew), 3.5.
--------------------------------------------------------------------------------
local function quick(extra)
  local c = { seed = 5200, reactChance = 1, reactionTime = 0 }
  for k, val in pairs(extra or {}) do c[k] = val end
  return RealNew(c)
end
local sure = { action = "m1", attacking = true, attackKind = "melee", attackRange = 6, actionSure = true }
local function swing(at, extra)
  local e = { look = { x = 0, z = 1 } }
  for k, val in pairs(sure) do e[k] = val end
  e.actionT = at
  for k, val in pairs(extra or {}) do e[k] = val end
  return e
end

-- 52. it knows who it is fighting: the game's own names for the characters
do
  local codes = { Bald = "StrongestHero", Hunter = "HeroHunter", Zombie = "UndyingHero", Batter = "BrutalDemon",
                  Blade = "BladeMaster", Esper = "WildPsychic", Purple = "MartialArtist", Tech = "TechProdigy",
                  Monster = "MonsterForm", Cyborg = "DestructiveCyborg", Ninja = "DeadlyNinja", KJ = "KJ" }
  local bad = {}
  for code, key in pairs(codes) do
    if Brain.findKit(code) ~= key then bad[#bad + 1] = code .. "=" .. tostring(Brain.findKit(code)) end
  end
  check("every character code the game uses is known", #bad == 0, table.concat(bad, " "))
  check("first names work too", Brain.findKit("Garou") == "HeroHunter" and Brain.findKit("Genos") == "DestructiveCyborg")
  check("a name it doesn't know is nobody", Brain.findKit("Banana") == nil)
  local b = quick()
  local it = b:update(snap(0, me(), { foe(1, 0, -6, { kit = "HeroHunter" }) }), 0.05)
  check("the label says who it is up against", it.debug.vs == "Hero Hunter", it.debug.vs)
  check("and it knows that character has a counter", b.mem[1].hasCounter == true)
  -- a counter that only exists while awakened is forgotten when the awakening ends
  local b2 = quick()
  b2:update(snap(0, me(), { foe(1, 0, -6, { kit = "StrongestHero", awakened = true }) }), 0.05)
  local had = b2.mem[1].hasCounter
  b2:update(snap(0.05, me(), { foe(1, 0, -6, { kit = "StrongestHero", awakened = false }) }), 0.05)
  check("an awakening-only counter is not remembered after it", had == true and b2.mem[1].hasCounter == false)
end

-- 53. free choice: punches that land, then the move worth most; nothing at air
do
  local b = quick({ autoDash = false })
  local hp, counted, firstMoveAt, moveName, punchesBefore, jumps = 100, -1, nil, nil, 0, 0
  for i = 0, 60 do
    local t = i * 0.05
    if t - b.lastM1 >= 0.15 and counted ~= b.lastM1 and b.lastM1 > -50 then hp = hp - 3; counted = b.lastM1 end
    local it = b:update(snap(t, me(), { foe(1, 0, -4, { hp = hp, look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
    if it.jump then jumps = jumps + 1 end
    if it.skill and not firstMoveAt then firstMoveAt, moveName = t, it.skillName end
    if it.m1 and not firstMoveAt then punchesBefore = punchesBefore + 1 end
  end
  check("hits landing: a move is chosen after two punches have landed", firstMoveAt ~= nil and punchesBefore >= 2 and punchesBefore <= 3,
    tostring(firstMoveAt) .. " after " .. punchesBefore)
  check("for Undying Hero that move is Grave Maker", moveName == "Grave Maker", moveName)
  check("no jump anywhere in it", jumps == 0, jumps)
  check("the stun it works with comes from the timing data", b.mem[1].stunEnd ~= nil)
  check("the delay from press to damage is measured", b.hitDelay ~= nil and b.hitDelay > 0.1 and b.hitDelay < 0.4, b.hitDelay)
  -- hits not landing: no move, no dash, and never a 4th punch at nothing
  local b2 = quick()
  local commits, m1s, most = 0, 0, 0
  for i = 0, 80 do
    local it = b2:update(snap(i * 0.05, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
    if it.skill or it.jump or it.dash then commits = commits + 1 end
    if it.m1 then m1s = m1s + 1 end
    if b2.combo > most then most = b2.combo end
  end
  check("hits not landing: no move, jump or dash thrown at air", commits == 0, commits)
  check("it still probes, slower", m1s >= 3 and m1s <= 9, m1s)
  check("the 4th punch is never thrown unconfirmed", most <= 3, most)
  -- a move that missed on this player counts for less next time
  local o = { class = "player:X", name = "X", id = 9 }
  check("a move never thrown is trusted", b2:_trust(o, "Grave Maker") == 1)
  b2:_noteMove(o, "Grave Maker", false)
  check("one miss halves it", math.abs(b2:_trust(o, "Grave Maker") - 0.5) < 1e-6, b2:_trust(o, "Grave Maker"))
  b2:_noteMove(o, "Grave Maker", true)
  b2:_noteMove(o, "Grave Maker", true)
  check("landing it again wins it back", b2:_trust(o, "Grave Maker") > 0.7)
  local saved = b2:exportTraining()
  local fresh = quick()
  fresh:importTraining(saved)
  check("what it learned about each move is saved and loaded", fresh:_trust(o, "Grave Maker") == b2:_trust(o, "Grave Maker"))
  -- every move knows its damage
  local missing = {}
  for _, key in ipairs(Brain.kitList()) do
    local kit = Brain.prepareKit(Brain.KITS[key])
    for _, mv in ipairs(kit.moves) do
      if type(mv.dmg) ~= "number" or type(mv.stunT) ~= "number" or mv.leaves == nil then missing[#missing + 1] = key .. ":" .. mv.name end
    end
  end
  check("every move has a damage figure, a result and a stun time", #missing == 0, table.concat(missing, ", "))
end

-- 54. the way in is a forward dash at the right distance
do
  local b = quick()
  local it = b:update(snap(0, me(), { foe(1, 0, -12, { look = { x = 0, z = 1 } }) }), 0.05)
  check("at dash distance it dashes in, first thing", it.dash == "front", tostring(it.dash) .. " " .. tostring(it.state))
  local b2 = quick()
  local it2 = b2:update(snap(0, me(), { foe(1, 0, -12, { blocking = true, look = { x = 0, z = 1 } }) }), 0.05)
  check("not into a raised guard", it2.dash ~= "front", it2.dash)
  local b3 = quick()
  local it3 = b3:update(snap(0, me(), { foe(1, 0, -30, { look = { x = 0, z = 1 } }) }), 0.05)
  check("too far for the dash: it walks in", it3.dash == nil and it3.move.z < -0.5, it3.dash)
  -- a ranged move is only thrown inside the distances its style gives it
  local kit = Brain.prepareKit(Brain.KITS.UndyingHero)
  local far = false
  local b4 = quick({ autoDash = false })
  for i = 0, 40 do
    local r = b4:update(snap(i * 0.05, me(), { foe(1, 0, -24, { look = { x = 0, z = 1 }, vel = v(12, 0, 0) }) }), 0.05)
    if r.skillName == "Blast Breaker" then far = true end
  end
  check("Blast Breaker is not thrown from across the map", far == false)
  check("the kit has no jump string by default", (function()
    for name, steps in pairs(kit.routes) do
      if name == "bnb" or name == "dashcombo" or name == "dump" then
        for _, st in ipairs(steps) do
          if st[1] == "m1jump" or st[1] == "slam" or st[1] == "upper" or st[1] == "jump" then return false end
        end
      end
    end
    return true
  end)())
end

-- 55. dodge first: the first swing is side-dashed, the rest (and no dash) guarded
do
  local b = quick({ autoCounter = false })
  local it = b:update(snap(0.05, me(), { foe(1, 0, -4, swing(0)) }), 0.05)
  check("their first swing: side dash out of it", it.state == "EVADE" and (it.dash == "left" or it.dash == "right"), tostring(it.state) .. " " .. tostring(it.dash))
  local b2 = quick({ autoCounter = false })
  b2.ready.side = 99
  local it2 = b2:update(snap(0.05, me(), { foe(1, 0, -4, swing(0)) }), 0.05)
  check("no side dash ready: guard", it2.block == true, it2.state)
end

-- 56. rating a player from what they have done
do
  local b = quick()
  local p = b:_profile("Turtle")
  check("nothing seen yet: unknown", b:_rate(p).kind == "unknown")
  p.myHit, p.myBlocked, p.myMiss, p.swings, p.landed = 2, 7, 3, 10, 6
  local r = b:_rate(p)
  check("guards and slips most of our punches, lands most of theirs: strong", r.kind == "strong", r.kind)
  local q = b:_profile("Dummy")
  q.myHit, q.myBlocked, q.myMiss, q.swings, q.landed, q.whiffs = 14, 0, 1, 10, 1, 8
  check("takes everything, lands nothing: weak", b:_rate(q).kind == "weak", b:_rate(q).kind)
  local fresh = quick()
  fresh:importTraining(b:exportTraining())
  check("the rating survives a save and load", fresh:_rate(fresh:_profile("Turtle")).kind == "strong")
end

-- 57. knocked down: up again and straight back at them, or out
do
  local b = quick({ autoEvasive = false })
  for i = 0, 10 do b:update(snap(i * 0.05, me({ ragdolled = true }), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05) end
  local punched, blocked = false, false
  for i = 11, 18 do
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -4, swing(0.5)) }), 0.05)
    if it.m1 then punched = true end
    if it.block then blocked = true end
  end
  check("just up, their punches coming: it punches through them (get-up immunity)", punched and not blocked,
    tostring(punched) .. " " .. tostring(blocked))
  -- put down twice in a row: out with a side dash
  local b2 = quick({ autoEvasive = false })
  for i = 0, 5 do b2:update(snap(i * 0.05, me({ ragdolled = true }), { foe(1, 0, -4) }), 0.05) end
  for i = 6, 30 do b2:update(snap(i * 0.05, me(), { foe(1, 0, -4, { stunned = true }) }), 0.05) end
  for i = 31, 36 do b2:update(snap(i * 0.05, me({ ragdolled = true }), { foe(1, 0, -4) }), 0.05) end
  b2.ready.side = 0
  local it2 = b2:update(snap(37 * 0.05, me(), { foe(1, 0, -4) }), 0.05)
  check("down twice in ten seconds: up and out with a side dash", it2.state == "ESCAPE" and it2.dash ~= nil, tostring(it2.state))
end

-- 58. the field: someone coming up behind while it fights
do
  local b = quick({ autoDash = false })
  local st = nil
  for i = 0, 6 do
    local z = 9 - i * 0.5
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -4, { stunned = true }),
      foe(2, 0, z, { vel = v(0, 0, -10), look = { x = 0, z = -1 } }) }), 0.05)
    if it.state == "REPOSITION" or it.state == "EVADE" then st = it.reason end
  end
  check("someone closing in behind is seen and stepped out of", st ~= nil and string.find(st, "behind", 1, true) ~= nil, st)
  check("and is an enemy from then on", b:_hostile({ _m = b.mem[2] }, 0.3) == true)
  local b2 = quick({ autoDash = false })
  local moved = false
  for i = 0, 20 do
    local it = b2:update(snap(i * 0.05, me(), { foe(1, 0, -4, { stunned = true }),
      foe(2, 0, 9, { look = { x = 0, z = -1 } }) }), 0.05)
    if it.state == "REPOSITION" or it.state == "EVADE" then moved = true end
  end
  check("someone only standing behind is left alone", moved == false)
end

-- 59. pinned to a wall
do
  local function pinned(hp, t)
    local m0 = me({ hp = hp })
    m0.wallDir, m0.wallDist = { x = 0, z = 1 }, 3
    return snap(t, m0, { foe(1, 0, -4, { look = { x = 0, z = 1 } }) })
  end
  local b = quick()
  b:update(pinned(100, 0), 0.05)
  b.lockUntil = 0
  local it = b:update(pinned(90, 0.05), 0.05)
  check("wall behind, them in front, taking hits: out along the wall", it.state == "ESCAPE", it.state .. " " .. tostring(it.reason))
  check("the dash goes sideways, not into the wall", it.dash == "left" or it.dash == "right", it.dash)
  local b2 = quick()
  b2:update(pinned(100, 0), 0.05)
  local it2 = b2:update(pinned(100, 0.05), 0.05)
  check("a wall behind us is nothing while we aren't being hit", it2.state ~= "ESCAPE", it2.state)
  -- a wall to one side: every side dash goes the other way
  local b3 = quick()
  local m3 = me()
  m3.wallDir, m3.wallDist = { x = 1, z = 0 }, 3
  local tg = foe(1, 0, -4)
  tg._ux, tg._uz = 0, -1
  local dA = b3:_sideFor({}, m3, tg)
  m3.wallDir = { x = -1, z = 0 }
  local dB = b3:_sideFor({}, m3, tg)
  check("side dashes go away from a wall beside us", dA ~= dB and (dA == "left" or dA == "right"), tostring(dA) .. "/" .. tostring(dB))
end

-- 60. what the code review found
do
  -- an animation it only guesses at, from someone standing by, doesn't make them an attacker
  local b = quick({ blockGuesses = false })
  local repos = 0
  for i = 0, 40 do
    local t = i * 0.05
    local by = { look = { x = -1, z = 0 } }
    if t > 0.5 and t < 1.2 then by.action, by.attacking, by.attackKind, by.attackRange, by.actionT, by.actionSure = "skill", true, "melee", 8, 0.5, false end
    local it = b:update(snap(t, me(), { foe(1, 0, -4, { stunned = true }), foe(2, 6, 0, by) }, { guessing = true }), 0.05)
    if it.state == "REPOSITION" then repos = repos + 1 end
  end
  check("an onlooker's unknown animation doesn't make it back off", repos == 0, repos)
  check("and isn't booked as a swing of theirs", (b.profiles["Bot2"] and b.profiles["Bot2"].swings or 0) == 0)
  -- jump strings switched off: a route written with them has no jump in it
  local c = Brain.new({ seed = 6001, reactChance = 1, reactionTime = 0, useDownslam = false, kit = "MartialArtist", autoDash = false })
  local jumps = 0
  for i = 0, 60 do
    local it = c:update(snap(i * 0.05, me(), { foe(1, 0, -4, { stunned = true }) }), 0.05)
    if it.jump or it.slam then jumps = jumps + 1 end
  end
  check("jump strings off means no jump, whatever the route says", jumps == 0, jumps)
  -- a route isn't timed out by its own move's animation
  local d = Brain.new({ seed = 6002, reactChance = 1, reactionTime = 0, kit = "HeroHunter", confirmHits = false })
  d:_startRoute("bnb", foe(1, 0, -4), 0)
  d.route.stepT = 0
  d.lockUntil = 1.9
  local tg = foe(1, 0, -4, { stunned = true })
  tg._d, tg._m = 4, {}
  check("a move with a long animation doesn't end its own string", d:_runRoute({ move = {} }, me(), tg, d.kit.moves, false, 1.8, 0) == "busy")
  -- awakened, against a guard: something a guard doesn't stop
  local e = quick({ autoDash = false })
  local used = nil
  for i = 0, 30 do
    local it = e:update(snap(i * 0.05, me({ awakened = true }), { foe(1, 0, -4, { blocking = true, look = { x = 0, z = 1 } }) }), 0.05)
    if it.skillName and not used then used = it.skillName end
  end
  check("awakened, facing a guard: a move that goes through it", used == "Stay Put" or used == "Phantom Frenzy" or used == "Sky High", used)
  -- a press the game never took is not a punch they guarded
  local f = quick()
  local mm = me()
  mm.busyKnown = true
  local dry = 0
  for i = 0, 40 do
    local it = f:update(snap(i * 0.05, mm, { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
  end
  dry = f.mem[1].noDmg or 0
  check("presses the game ate aren't read as a guard", dry == 0 and (f.stats.dropped or 0) >= 2, dry .. " / " .. tostring(f.stats.dropped))
  -- a new awakening, a new life: cooldowns from before are gone
  local g = quick()
  g:update(snap(0, me(), {}), 0.05)
  g.ready.a1, g.ready.b1 = 500, 500
  g:update(snap(0.05, me({ awakened = true }), {}), 0.05)
  check("a new awakening starts with its moves fresh", g.ready.a1 == nil and g.ready.b1 == 500)
  local dead = me()
  dead.dead = true
  g:update(snap(0.1, dead, {}), 0.05)
  g:update(snap(0.15, me(), {}), 0.05)
  check("a new life starts with every cooldown fresh", g.ready.b1 == nil)
end

-- 61. the awakening: only the moves the game is actually showing
do
  local b = quick({ autoDash = false })
  local function awake(tools)
    local m0 = me({ awakened = true })
    m0.tools = tools
    return m0
  end
  -- the axe set is out: Sky High, Stay Put, Devastation (Phantom Frenzy belongs to the pistols)
  local axe = { skyhigh = true, stayput = true, devastation = true }
  local used = {}
  for i = 0, 120 do
    local it = b:update(snap(i * 0.05, awake(axe), { foe(1, 0, -4, { stunned = true }) }), 0.05)
    if it.skillName then used[it.skillName] = true end
  end
  check("awakened: it uses the moves on the bar", used["Stay Put"] or used["Sky High"] or used["Devastation"])
  check("and never presses one that isn't there", used["Phantom Frenzy"] == nil)
  -- tools it can't match to this character at all: nothing is held back
  local c = quick({ autoDash = false })
  local any = false
  for i = 0, 60 do
    local it = c:update(snap(i * 0.05, awake({ somethingelse = true }), { foe(1, 0, -4, { stunned = true }) }), 0.05)
    if it.skillName then any = true end
  end
  check("an unrecognised bar doesn't freeze its moves", any)
  -- a shot is not thrown from range when the style gives it no distances
  local d = quick({ autoDash = false })
  local shot = false
  for i = 0, 40 do
    local it = d:update(snap(i * 0.05, me(), { foe(1, 0, -9, { countering = true, action = "counter", actionT = 0, actionSure = true }) }), 0.05)
    if it.skillName == "Blast Breaker" then shot = true end
  end
  check("Undying Hero doesn't shoot Blast Breaker from range, even at a counter stance", shot == false)
end

-- 62. their forward dash (3.5.1): read sooner, remembered, and walked into behind the guard
do
  -- a dash straight at us from 22 studs: read as one, and side-dashed
  local b = quick()
  b:update(snap(0, me(), { foe(1, 0, -24, { look = { x = 0, z = 1 } }) }), 0.05)
  b.ready.front = 99          -- (our own dash isn't there to go first with)
  local it = b:update(snap(0.05, me(), { foe(1, 0, -22, { vel = v(0, 0, 60), action = "dash", actionT = 0, actionSure = true,
    look = { x = 0, z = 1 } }) }), 0.05)
  check("a forward dash from 22 studs is seen coming", it.threat == "rush", tostring(it.threat) .. " " .. tostring(it.state))
  check("and stepped out of with a side dash", it.dash == "left" or it.dash == "right", it.dash)
  check("that player is remembered as someone who dashes in", (b.mem[1].rushN or 0) == 1 and b.profiles["Bot1"].rushes == 1)
  -- 32 studs a second with no dash marker is still a dash (a run is 16 to 25)
  local b2 = quick()
  b2.ready.front = 99
  b2:update(snap(0, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  local it2 = b2:update(snap(0.05, me(), { foe(1, 0, -15, { vel = v(0, 0, 32), look = { x = 0, z = 1 } }) }), 0.05)
  check("32 studs a second straight at us is read as a dash", it2.threat == "rush", it2.threat)
  -- no side dash left: the guard
  local b3 = quick({ autoCounter = false })
  b3.ready.side, b3.ready.front = 99, 99
  b3:update(snap(0, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  local it3 = b3:update(snap(0.05, me(), { foe(1, 0, -14, { vel = v(0, 0, 60), action = "dash", actionT = 0, actionSure = true,
    look = { x = 0, z = 1 } }) }), 0.05)
  check("no side dash ready: the guard goes up against the dash", it3.block == true, it3.state)
  -- next time, with their dash up and ours down: walk in behind the guard
  local b4 = quick({ guardWalk = true })
  b4.ready.front = 99
  -- (16 studs: outside the distances Point Blank is thrown from on the way in)
  b4:update(snap(0, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  b4.mem[1].rushN = 1
  local it4 = b4:update(snap(0.05, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  check("with the guarded walk-in switched on: a known dasher is walked up to behind the guard", it4.block == true and it4.blockMove == true, it4.state .. " " .. tostring(it4.reason))
  check("and it keeps walking at them", it4.move.z < -0.5, it4.move.z)
  -- someone who has never dashed in is walked up to normally
  local b5 = quick()
  b5.ready.front = 99
  b5:update(snap(0, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  local it5 = b5:update(snap(0.05, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  check("someone who hasn't dashed in: no guard on the way in", it5.block ~= true, it5.state)
  -- in punching range the guard comes down
  local b6 = quick()
  b6:update(snap(0, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
  b6.mem[1].rushN = 1
  b6.ready.front = 99
  b6.lockUntil = 0
  local it6 = b6:update(snap(0.4, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
  check("in reach it punches, it doesn't stand behind the guard", it6.block ~= true, it6.state)
  -- our own dash in arcs from further out
  local b7 = quick()
  local it7 = b7:update(snap(0, me(), { foe(1, 0, -14, { look = { x = 0, z = 1 } }) }), 0.05)
  check("its own dash in from 14 studs is curved", it7.dash == "front" and it7.dashCurve ~= nil, tostring(it7.dash) .. " " .. tostring(it7.dashCurve))
end

-- 63. leaping moves (3.5.2): someone in the air and coming at us
do
  local function leaper(kit, z, vz, vy)
    return foe(1, 0, z, { kit = kit, pos = v(0, 9, z), vel = v(0, vy or 10, vz), look = { x = 0, z = 1 } })
  end
  -- Brutal Demon's Grand Slam: a guard doesn't stop it
  local b = quick()
  b.ready.front = 99
  b:update(snap(0, me(), { foe(1, 0, -17, { kit = "BrutalDemon", look = { x = 0, z = 1 } }) }), 0.05)
  b.ready.front = 0
  local it = b:update(snap(0.05, me(), { leaper("BrutalDemon", -16, 14) }), 0.05)
  check("Brutal Demon in the air and coming: read as Grand Slam", it.threat == "leap" and string.find(tostring(it.reason), "Grand Slam", 1, true) ~= nil,
    tostring(it.threat) .. " " .. tostring(it.reason))
  check("side dash out from under it", it.dash == "left" or it.dash == "right", it.dash)
  local b2 = quick()
  b2.ready.front = 99
  b2:update(snap(0, me(), { foe(1, 0, -17, { kit = "BrutalDemon", look = { x = 0, z = 1 } }) }), 0.05)
  b2.ready.front, b2.ready.side = 0, 99
  local it2 = b2:update(snap(0.05, me(), { leaper("BrutalDemon", -16, 14) }), 0.05)
  check("no side dash: not the guard (it can't be blocked), a back dash", it2.block ~= true and it2.dash == "back", tostring(it2.dash) .. " " .. tostring(it2.state))
  -- Martial Artist's Head First (Whirlwind Drop already used): a guard stops its grab
  local b3 = quick()
  b3.ready.front, b3.ready.side = 99, 99
  -- (far away on the first look, so nothing of ours is in progress when the leap comes)
  b3:update(snap(0, me(), { foe(1, 0, -40, { kit = "MartialArtist", look = { x = 0, z = 1 } }) }), 0.05)
  b3.mem[1].moveCd = { ["Whirlwind Drop"] = 99 }
  local it3 = b3:update(snap(0.05, me(), { leaper("MartialArtist", -8, 12) }), 0.05)
  check("Martial Artist's Head First coming with no side dash left: guard up", it3.threat == "leap" and it3.block == true,
    tostring(it3.threat) .. " " .. tostring(it3.state) .. " " .. tostring(it3.reason))
  -- someone it can't name: a running jump is nothing, faster than a run is a leap
  local b4 = quick()
  b4.ready.front = 99
  b4:update(snap(0, me(), { foe(1, 0, -17, { look = { x = 0, z = 1 } }) }), 0.05)
  local it4 = b4:update(snap(0.05, me(), { foe(1, 0, -16, { pos = v(0, 9, -16), vel = v(0, 10, 16), look = { x = 0, z = 1 } }) }), 0.05)
  check("a plain running jump from an unknown character is left alone", it4.threat ~= "leap", it4.threat)
  local b5 = quick()
  b5.ready.front = 99
  b5:update(snap(0, me(), { foe(1, 0, -17, { look = { x = 0, z = 1 } }) }), 0.05)
  local it5 = b5:update(snap(0.05, me(), { foe(1, 0, -16, { pos = v(0, 9, -16), vel = v(0, 10, 28), look = { x = 0, z = 1 } }) }), 0.05)
  check("in the air and faster than any run: a leap, whoever it is", it5.threat == "leap" and it5.dash ~= nil, tostring(it5.threat))
  -- a body we launched is not leaping at us
  local b6 = quick()
  b6.ready.front = 99
  local it6 = b6:update(snap(0, me(), { foe(1, 0, -6, { kit = "BrutalDemon", pos = v(0, 9, -6), vel = v(0, 10, 14), ragdolled = true }) }), 0.05)
  check("someone knocked into the air isn't read as leaping", it6.threat ~= "leap", it6.threat)
end

-- 64. 3.5.3: dodge rather than guard, counters that can work, a way out of combos
do
  -- nothing thrown at it: no guard, even with its own string on cooldown and them in reach
  local b = quick({ useSkills = false, autoDash = false })
  b:update(snap(0, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
  b.ready.m1string = 99
  local blocks = 0
  for i = 1, 20 do
    local it = b:update(snap(i * 0.05, me(), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }), 0.05)
    if it.block then blocks = blocks + 1 end
  end
  check("nothing thrown at it: it doesn't stand behind its guard", blocks == 0, blocks)
  -- a known dasher is not walked up to behind the guard any more (off by default)
  local g = quick()
  g.ready.front = 99
  g:update(snap(0, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  g.mem[1].rushN = 3
  local itg = g:update(snap(0.05, me(), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  check("no guard on the way in by default", itg.block ~= true, itg.state)
  -- a forward dash seen from close: the side dash when there is one
  local r = quick()
  r.ready.front = 99
  r:update(snap(0, me(), { foe(1, 0, -40, { look = { x = 0, z = 1 } }) }), 0.05)
  local itr = r:update(snap(0.05, me(), { foe(1, 0, -6, { vel = v(0, 0, 60), action = "dash", actionT = 0, actionSure = true, look = { x = 0, z = 1 } }) }), 0.05)
  check("a dash seen from 6 studs: side dash, not the guard", (itr.dash == "left" or itr.dash == "right") and itr.block ~= true, tostring(itr.dash) .. " " .. tostring(itr.state))
  -- the counter: only when the stance can be up in time
  local function counterAt(age, ping)
    local c = quick({ dodgeFirst = false, kit = "HeroHunter" })
    c.ready.front, c.ready.side = 99, 99
    c:update(snap(0, me(), { foe(1, 0, -40) }, { ping = ping }), 0.05)
    local it = c:update(snap(1.0, me(), { foe(1, 0, -4, swing(1.0 - age)) }, { ping = ping }), 0.05)
    return it, c
  end
  local i1 = counterAt(0.02, 0.02)
  check("a punch seen at once on a good connection: counter", i1.state == "COUNTER", i1.state)
  local i2, c2 = counterAt(0.02, 0.3)
  check("the same punch at 300 ms ping: the stance would be late, so the guard", i2.state ~= "COUNTER" and i2.block == true and (c2.stats.countersHeld or 0) >= 1, i2.state)
  local i3 = counterAt(0.18, 0.02)
  check("a punch that has already run most of its startup: the guard", i3.state ~= "COUNTER" and i3.block == true, i3.state)
  -- punished for a counter: that player isn't countered for a while
  local d = quick({ dodgeFirst = false, kit = "HeroHunter" })
  d.ready.front, d.ready.side = 99, 99
  d:update(snap(0, me(), { foe(1, 0, -40) }, { ping = 0.02 }), 0.05)
  local dit = d:update(snap(1.0, me(), { foe(1, 0, -4, swing(0.98)) }, { ping = 0.02 }), 0.05)
  check("first time: it counters", dit.state == "COUNTER", dit.state)
  for i = 1, 30 do d:update(snap(1.0 + i * 0.05, me({ hp = 80 }), { foe(1, 0, -4, { look = { x = 0, z = 1 } }) }, { ping = 0.02 }), 0.05) end
  check("the counter was punished: remembered", (d.stats.countersPunished or 0) == 1 and (d.mem[1].noCounterUntil or 0) > 10)
  d.ready.b4, d.lockUntil = 0, 0
  for k in pairs(d.ready) do if string.sub(tostring(k), 1, 1) == "b" then d.ready[k] = 0 end end
  local dit2 = d:update(snap(6.0, me({ hp = 80 }), { foe(1, 0, -4, swing(5.98)) }, { ping = 0.02 }), 0.05)
  check("next punch from that player: the guard, not the counter", dit2.state ~= "COUNTER" and dit2.block == true, dit2.state)
  -- the read: guarding their string, the counter goes out just before their next punch
  local e = quick({ dodgeFirst = false, kit = "HeroHunter", counterMath = true })
  e.ready.front, e.ready.side = 99, 99
  e:update(snap(0, me(), { foe(1, 0, -40) }, { ping = 0.02 }), 0.05)
  local sawRead = false
  for i = 0, 12 do
    local t = 1.0 + i * 0.02
    -- (their punch began 0.2 s before we first see it here: too late to react to, so it is guarded)
    local it = e:update(snap(t, me(), { foe(1, 0, -4, swing(0.8, { kit = "HeroHunter" })) }, { ping = 0.02 }), 0.02)
    if it.state == "COUNTER" then sawRead = true end
  end
  check("guarding a string: the counter is thrown for their next punch", sawRead and (e.stats.counterReads or 0) == 1, tostring(e.stats.counterReads))
  -- comboed, and they leave the ground: the way out
  local f = quick({ kit = "HeroHunter" })
  f:update(snap(0, me(), { foe(1, 0, -4, swing(0)) }), 0.05)
  f:update(snap(0.05, me({ hp = 95 }), { foe(1, 0, -4, swing(0)) }), 0.05)          -- they hit us
  local stun = me({ hp = 90 })
  stun.stunned = true
  local itf = f:update(snap(0.4, stun, { foe(1, 0, -4, { pos = v(0, 8, -4), vel = v(0, 30, 0), look = { x = 0, z = 1 } }) }), 0.05)
  check("stunned in their combo and they jump: it takes the opening", itf.state == "BREAK" and (itf.skill ~= nil or itf.dash ~= nil), itf.state .. " " .. tostring(itf.reason))
  local stun2 = me({ hp = 90 })
  stun2.stunned = true
  local f2 = quick({ kit = "HeroHunter" })
  f2:update(snap(0, me(), { foe(1, 0, -4, swing(0)) }), 0.05)
  f2:update(snap(0.05, me({ hp = 95 }), { foe(1, 0, -4, swing(0)) }), 0.05)
  local itf2 = f2:update(snap(0.3, stun2, { foe(1, 0, -4, swing(0.25)) }), 0.05)
  check("stunned with their string still coming and no opening: no wasted press", itf2.state == "RECOVER" and itf2.skill == nil and itf2.dash == nil, itf2.state)
  -- a tree between us and them: walked round, not into
  local h = quick({ autoDash = false, useSkills = false })
  local s0 = snap(0, me(), { foe(1, 0, -30, { look = { x = 0, z = 1 } }) })
  s0.obstacles = { { x = 0, z = -3 } }
  local ith = h:update(s0, 0.05)
  check("an obstacle straight ahead: it steers round it", math.abs(ith.move.x) > 0.5 and (h.stats.obstacleSteers or 0) >= 1, ith.move.x)
  local ts = h:thinkingSpace()
  check("the thinking space holds what stands around", ts.obstacles ~= nil and #ts.obstacles == 1)
  -- their ping reaches the brain and the label
  local p = quick()
  local itp = p:update(snap(0, me(), { foe(1, 0, -6, { ping = 0.18, kit = "HeroHunter" }) }), 0.05)
  check("their ping is shown", itp.debug.theirPing == 180, itp.debug.theirPing)
end

-- 65. 3.5.5: it learns the attacks that hit it
do
  local function unknown(id, at, extra)
    local e = { action = "skill", attacking = true, attackKind = "melee", attackRange = 9, actionT = at, actionSure = false,
                animId = id, look = { x = 0, z = 1 } }
    for k, val in pairs(extra or {}) do e[k] = val end
    return e
  end
  -- (blockGuesses = false is how the script runs in the game: an animation it can't name is not guarded)
  local b = quick({ autoCounter = false, blockGuesses = false })
  b.ready.front = 99
  -- an animation it can't name: ignored the first time
  b:update(snap(0, me(), { foe(1, 0, -7) }), 0.05)
  local it1 = b:update(snap(1.0, me(), { foe(1, 0, -7, unknown("rbxassetid://555", 1.0)) }), 0.05)
  check("an animation it can't name is nothing the first time", it1.threat ~= "melee" and it1.threat ~= "unblock" and it1.block ~= true, tostring(it1.threat))
  -- ... and 0.4 s later it has taken 12 off us
  b:update(snap(1.2, me(), { foe(1, 0, -7, unknown("rbxassetid://555", 1.0)) }), 0.05)
  local it2 = b:update(snap(1.4, me({ hp = 88 }), { foe(1, 0, -7, unknown("rbxassetid://555", 1.0)) }), 0.05)
  local e = b.atkBook["rbxassetid://555"]
  check("the animation that hit it is written down", e ~= nil and e.hits == 1, e and e.hits)
  check("with how far away they were", e ~= nil and e.reach >= 7.5 and e.reach <= 9, e and e.reach)
  check("how long it took to land", e ~= nil and e.delay > 0.3 and e.delay < 0.5, e and e.delay)
  check("and what it took off", e ~= nil and math.abs(e.dmg - 12) < 0.01, e and e.dmg)
  check("the label says what hit it and how", it2.debug.hitBy ~= nil and string.find(it2.debug.hitBy, "-12", 1, true) ~= nil
    and string.find(it2.debug.hitBy, "in the open", 1, true) ~= nil, it2.debug.hitBy)
  -- the next time anyone starts that animation it is an attack
  b.ready.side = 0
  for i = 1, 30 do b:update(snap(1.4 + i * 0.05, me({ hp = 88 }), { foe(1, 0, -7) }), 0.05) end
  local it3 = b:update(snap(5.0, me({ hp = 88 }), { foe(1, 0, -7, unknown("rbxassetid://555", 5.0)) }), 0.05)
  check("next time that animation is an attack: stepped out of", it3.threat == "melee" and (it3.dash == "left" or it3.dash == "right"),
    tostring(it3.threat) .. " " .. tostring(it3.state))
  check("the label says it learned it", string.find(tostring(it3.debug.sees), "learned", 1, true) ~= nil, it3.debug.sees)
  -- another unknown animation is still nothing
  local b2 = quick({ autoCounter = false, blockGuesses = false })
  b2.ready.front = 99
  b2:importTraining(b:exportTraining())
  check("what it learned is saved and loaded", b2.atkBook["rbxassetid://555"] ~= nil and b2.atkBook["rbxassetid://555"].hits == 1)
  b2:update(snap(0, me(), { foe(1, 0, -7) }), 0.05)
  local it4 = b2:update(snap(1.0, me(), { foe(1, 0, -7, unknown("rbxassetid://777", 1.0)) }), 0.05)
  check("a different animation it can't name is still left alone", it4.threat ~= "melee" and it4.threat ~= "unblock", tostring(it4.threat))
  local it5 = b2:update(snap(3.0, me(), { foe(1, 0, -7, unknown("rbxassetid://555", 3.0)) }), 0.05)
  check("the learned one is recognised on the next run too", it5.threat == "melee", tostring(it5.threat))
  -- it got through the guard: next time it isn't guarded
  local c = quick({ autoCounter = false, dodgeFirst = false, blockGuesses = false })
  c.ready.front, c.ready.side = 99, 99
  c:update(snap(0, me(), { foe(1, 0, -5) }), 0.05)
  c:update(snap(1.0, me(), { foe(1, 0, -5, unknown("rbxassetid://888", 1.0)) }), 0.05)
  c.blocking = true
  c:update(snap(1.3, me({ hp = 80 }), { foe(1, 0, -5, unknown("rbxassetid://888", 1.0)) }), 0.05)
  check("a hit that came through the guard is remembered as one", c.atkBook["rbxassetid://888"] ~= nil and c.atkBook["rbxassetid://888"].thru == 1)
  c.blocking = false
  for i = 1, 30 do c:update(snap(1.3 + i * 0.05, me({ hp = 80 }), { foe(1, 0, -5) }), 0.05) end
  local it6 = c:update(snap(5.0, me({ hp = 80 }), { foe(1, 0, -5, unknown("rbxassetid://888", 5.0)) }), 0.05)
  check("next time it isn't guarded: it gets out", it6.threat == "unblock" and it6.block ~= true, tostring(it6.threat) .. " " .. tostring(it6.state))
  -- seen many times and it only ever hit once: not an attack
  local d = quick({ autoCounter = false, blockGuesses = false })
  d.atkBook["rbxassetid://999"] = { n = 12, hits = 1, dmg = 5, reach = 8, delay = 0.3, thru = 0, air = 0 }
  d.ready.front = 99
  d:update(snap(0, me(), { foe(1, 0, -7) }), 0.05)
  local it7 = d:update(snap(1.0, me(), { foe(1, 0, -7, unknown("rbxassetid://999", 1.0)) }), 0.05)
  check("an animation seen a dozen times that hit once is not treated as an attack", it7.threat ~= "melee" and it7.threat ~= "unblock", tostring(it7.threat))
  check("the count of learned attacks is reported", b:learned().attacks == 1 and b:learned().hitsTaken == 1)
end

-- 66. 3.5.6: rewards. Damage dealt adds, health lost takes away
do
  local b = quick({ autoDash = false, useSkills = false })
  local hp, counted = 100, -1
  for i = 0, 40 do
    local t = i * 0.05
    if t - b.lastM1 >= 0.15 and counted ~= b.lastM1 and b.lastM1 > -50 then hp = hp - 3; counted = b.lastM1 end
    b:update(snap(t, me(), { foe(1, 0, -4, { hp = hp, look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
  end
  local R = b.rewards
  check("damage it deals is its reward, point for point", R.dealt > 0 and math.abs(R.got - R.dealt) < 0.01 and R.hit >= 2,
    tostring(R.got) .. " / " .. tostring(R.dealt))
  local before = R.got
  b:update(snap(2.1, me({ hp = 88 }), { foe(1, 0, -4, { hp = hp, look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
  check("health it loses comes off the reward", math.abs((before - b.rewards.got) - 12) < 0.01 and b.rewards.lost == 12, b.rewards.got - before)
  local it = b:update(snap(2.15, me({ hp = 88 }), { foe(1, 0, -4, { hp = hp, look = { x = 0, z = 1 } }) }, { guessing = true }), 0.05)
  check("the label shows the reward", it.debug.reward ~= nil and string.find(it.debug.reward, "lost 12", 1, true) ~= nil, it.debug.reward)
  -- a win adds, a loss takes
  local w = quick()
  w:update(snap(0, me(), { foe(1, 0, -4) }), 0.05)
  w:update(snap(0.05, me(), { foe(1, 0, -4, { dead = true, hp = 0 }) }), 0.05)
  check("a win adds 25", w.rewards.win == 1 and w.rewards.got == 25, w.rewards.got)
  local dead = me()
  dead.dead = true
  w:update(snap(0.1, dead, {}), 0.05)
  check("a loss takes 25", w.rewards.loss == 1 and w.rewards.got == 0, w.rewards.got)
  -- the answer that keeps costing health gives way to the other one
  local d = quick({ autoCounter = false })
  local who = foe(1, 0, -4, { name = "Bully", class = "player:Bully" })   -- (records are kept per player)
  check("an answer never tried is worth 1", d:_defWorth(who, "dodge") == 1)
  for i = 1, 3 do
    d:_defOpen(who, "dodge", i, me({ hp = 100 }))
    d:_defClose(i + 0.8, me({ hp = 86 }))           -- each dodge cost 14 health
  end
  check("a dodge that keeps costing health is worth little", d:_defWorth(who, "dodge") < 0.2, d:_defWorth(who, "dodge"))
  d.ready.front = 99
  d:update(snap(10, me(), { foe(1, 0, -40, { name = "Bully", class = "player:Bully" }) }), 0.05)
  local itd = d:update(snap(10.05, me(), { foe(1, 0, -4, swing(10.04, { name = "Bully", class = "player:Bully" })) }), 0.05)
  check("so against that player it guards instead of dodging", itd.block == true and itd.dash == nil, itd.state .. " " .. tostring(itd.dash))
  -- someone else is still dodged
  local d2 = quick({ autoCounter = false })
  d2:importTraining(d:exportTraining())
  d2.ready.front = 99
  d2:update(snap(0, me(), { foe(2, 0, -40, { name = "Other", class = "player:Other" }) }), 0.05)
  local ito = d2:update(snap(0.05, me(), { foe(2, 0, -4, swing(0.04, { name = "Other", class = "player:Other" })) }), 0.05)
  check("and still dodges a player it has no bad record against", ito.dash == "left" or ito.dash == "right", tostring(ito.dash) .. " " .. ito.state)
  -- three dashes in that cost health: it walks in for a while
  local e = quick()
  e:update(snap(0, me(), { foe(1, 0, -40) }), 0.05)
  for i = 1, 3 do
    local t0 = i * 6
    e.ready.front, e.lockUntil = 0, 0
    local r = e:update(snap(t0, me({ hp = 100 - (i - 1) * 10 }), { foe(1, 0, -12, { look = { x = 0, z = 1 } }) }), 0.05)
    e:update(snap(t0 + 0.5, me({ hp = 100 - i * 10 }), { foe(1, 0, -12, { look = { x = 0, z = 1 } }) }), 0.05)
    e:update(snap(t0 + 1.2, me({ hp = 100 - i * 10 }), { foe(1, 0, -12, { look = { x = 0, z = 1 } }) }), 0.05)
  end
  check("three dashes in that cost health are remembered", (e.stats.dashInsDropped or 0) == 1 and (e.mem[1].noDashInUntil or 0) > 20,
    tostring(e.stats.dashInsDropped))
  e.ready.front, e.lockUntil = 0, 0
  local r4 = e:update(snap(22, me({ hp = 70 }), { foe(1, 0, -16, { look = { x = 0, z = 1 } }) }), 0.05)
  check("it walks in instead of dashing for a while", r4.dash ~= "front", tostring(r4.dash))
  -- saved and loaded
  local f = quick()
  f:importTraining(b:exportTraining())
  check("the reward is saved and loaded", math.abs(f.rewards.got - b.rewards.got) < 0.01 and f.rewards.lost == 12)
  local g = quick()
  g:importTraining(d:exportTraining())
  check("the record of each answer is saved and loaded", g:_defWorth(who, "dodge") < 0.2)
end

print(string.format("brain spec: %d passed, %d failed", passed, failed))
if failed > 0 then error("brain spec failed") end
