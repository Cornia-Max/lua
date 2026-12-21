-- Real-game fight scenarios in the Roblox mock (MockTSB = true: inputs are
-- answered the way the game answers them). One scenario per run, chosen with
-- MockScenario. The enemy is a player whose animations the script has never
-- seen: everything it reads is a guess, as in the real game.
--   still    stands there and flinches when hit
--   spam     walks in and M1s in 4-hit strings, like most players
--   nonstop  swings forever with no pause (stress)
--   strafe   runs rings around us and swings when close
--   watcher  spam, plus someone standing next to the fight watching
--   blocker  stands there blocking: punches do no damage
--   effects  effects on the ground: which are dangers, which are not
--   known    animations and markers known by id: counter stance, block, their M1
--   messages simulated clicks and keys never reach the game: fights through the game's own input messages

local passed, failed = 0, 0
local SCEN = MockScenario or "spam"
local function check(name, cond, extra)
  if cond then
    passed = passed + 1
  else
    failed = failed + 1
    print("FAIL  [" .. SCEN .. "] " .. name .. (extra ~= nil and ("  -> " .. tostring(extra)) or ""))
  end
end

local api = MockGenv.UndyingHeroAI
local E = MockWindUI.elements

local function addPlayer(name, pos)
  local c, r, h, an = NewCharacter(name, pos)
  Live:Add(c)
  local pl = NewInstance("Player", name)
  pl.Character = c
  table.insert(PlayerList, pl)
  return c, r, h, an
end

if SCEN == "effects" then
  ----------------------------------------------------------------------------
  local enemyChar, enemyRoot = addPlayer("Rival", Vector3.new(0, 3, -60))
  api.SetFriend("Rival", true)            -- nobody to fight: only the effects matter
  E["AI Enabled"]:Set(true)
  RunFrames(10)
  local thrown = NewInstance("Folder", "Thrown")
  workspace:Add(thrown)
  local function names()
    local out = {}
    for _, h in ipairs(api.State.hazards or {}) do out[h.name] = h end
    return out
  end
  -- a crater and a plain slab: scenery, not dangers
  local crater = NewPart("Crater", MyRoot.Position + Vector3.new(30, 0, 0))
  crater.Size = Vector3.new(14, 1, 14)
  thrown:Add(crater)
  local slab = NewPart("Part", MyRoot.Position + Vector3.new(-30, 0, 0))
  slab.Size = Vector3.new(12, 3, 12)
  thrown:Add(slab)
  RunFrames(30)
  check("a crater is not a danger", names()["Crater"] == nil)
  check("a still, low, plain slab is not a danger", names()["Part"] == nil)
  crater.Parent = nil
  slab.Parent = nil
  -- a tornado built as a model with no telling name: tall, moving, throwing particles
  local model = NewInstance("Model", "Effect")
  local core = NewPart("Core", MyRoot.Position + Vector3.new(25, 0, 0))
  core.Size = Vector3.new(2, 2, 2)
  model:Add(core)
  core:Add(NewInstance("ParticleEmitter", "Wind"))
  rawset(model, "GetBoundingBox", function() return CFrame.new(core.Position), Vector3.new(10, 18, 10) end)
  thrown:Add(model)
  RunFrames(40, function() core.Position = core.Position + Vector3.new(-0.05, 0, 0) end)
  local hz = names()["Effect"]
  check("a model-built tornado is seen", hz ~= nil)
  check("its size comes from the whole model", hz ~= nil and hz.radius >= 4.5, hz and hz.radius)
  check("the brain got it", #api.brain.hazards >= 1, #api.brain.hazards)
  model.Parent = nil
  RunFrames(15)
  check("gone when the effect is removed", names()["Effect"] == nil)
  -- an effect parented straight under workspace, added after the script started
  local vortex = NewPart("WindVortex", MyRoot.Position + Vector3.new(0, 0, 25))
  vortex.Size = Vector3.new(8, 14, 8)
  workspace:Add(vortex)
  RunFrames(60)    -- (new things under workspace are looked for 4 times a second, and an effect has to last 0.35 s)
  check("an effect added under workspace is seen", names()["WindVortex"] ~= nil)
  vortex.Parent = nil
  RunFrames(20)
  -- one of our own (it appears right after our move, next to us): not a danger to us
  api.State.lastSkillT = os.clock() - api.State.t0
  local ours = NewPart("Tornado", MyRoot.Position + Vector3.new(0, 0, -3))
  ours.Size = Vector3.new(10, 16, 10)
  thrown:Add(ours)
  RunFrames(40)
  local oh = names()["Tornado"]
  check("our own effect is marked as ours", oh ~= nil and oh.mine == true)
  check("our own effect doesn't make us run", #api.brain.hazards == 0, #api.brain.hazards)
  ours.Parent = nil
  RunFrames(120)
  -- an enemy's tornado dropped on us: walk (or dash) out of it
  local theirs = NewPart("Tornado", MyRoot.Position + Vector3.new(1, 0, 0))
  theirs.Size = Vector3.new(12, 20, 12)
  thrown:Add(theirs)
  local sawEvade = false
  RunFrames(120, function()
    local mv = MyHum.LastMove
    if mv and mv.Magnitude > 0.01 then MyRoot.Position = MyRoot.Position + mv.Unit * (16 / 60) end
    local it = api.State.intent
    if it and it.state == "EVADE" then sawEvade = true end
  end)
  local out = (MyRoot.Position - theirs.Position)
  out = math.sqrt(out.X * out.X + out.Z * out.Z)
  check("inside an enemy's tornado: gets out", sawEvade)
  check("ends up clear of it", out > 6, out)
elseif SCEN == "messages" then
  ----------------------------------------------------------------------------
  -- A device where simulated clicks and keys never reach the game (they are
  -- sent, nothing happens). The game still takes its own input messages on
  -- the character's "Communicate" remote: the AI has to fight through those.
  local msgs = {}
  local remote = NewInstance("RemoteEvent", "Communicate")
  rawset(remote, "FireServer", function(_, msg) msgs[#msgs + 1] = msg end)
  MyChar:Add(remote)
  local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
  if not bp then
    bp = NewInstance("Backpack", "Backpack")
    LocalPlayer:Add(bp)
  end
  local toolNames = {}
  for _, mv in ipairs(api.brain.kit.moves) do
    bp:Add(NewInstance("Tool", mv.name))
    toolNames[mv.name] = true
  end
  local enemyChar, enemyRoot, enemyHum, enemyAnimator = addPlayer("Rival", Vector3.new(0, 3, -30))
  local seen, landed, releases, blocks, blockUps, moves, dashMsgs = 0, 0, 0, 0, 0, 0, 0
  local lastPunch, thrownAway, aimed = -10, 0, 0
  local lastHit = -10
  local function flat()
    local d = enemyRoot.Position - MyRoot.Position
    return math.sqrt(d.X * d.X + d.Z * d.Z)
  end
  local function world()
    for i = seen + 1, #msgs do
      local m = msgs[i]
      if (m.Goal == "LeftClick" or m.Goal == "Console Move") and m.MousePos ~= nil then aimed = aimed + 1 end
      if m.Goal == "LeftClick" and m.Mobile == true then
        lastPunch = MockTime
        -- the game punches: our own M1 animation plays, and it lands if they're in reach
        -- (SilentPunches: we're being comboed, the game ignores the press)
        if not SilentPunches then pcall(function()
          MyHum:FindFirstChildOfClass("Animator").AnimationPlayed:Fire(NewTrack("rbxassetid://10469493270", 0.9))
        end) end
        if flat() < 5.5 and not SilentPunches then
          landed = landed + 1
          enemyHum.Health = math.max(1, enemyHum.Health - 3)
          enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://7770001", 0.4))
          lastHit = MockTime
        end
      elseif m.Goal == "LeftClickRelease" then releases = releases + 1
      elseif m.Goal == "KeyPress" and m.Dash ~= nil then dashMsgs = dashMsgs + 1
      elseif m.Goal == "KeyPress" and m.Key == Enum.KeyCode.F then
        blocks = blocks + 1
        -- like the game: a block press during a punch's end lag is thrown away
        if MockTime - lastPunch < 0.2 then
          thrownAway = thrownAway + 1
        else
          MyChar:SetAttribute("Blocking", true)
        end
      elseif m.Goal == "KeyRelease" and m.Key == Enum.KeyCode.F then
        blockUps = blockUps + 1
        MyChar:SetAttribute("Blocking", false)
      elseif m.Goal == "Console Move" and m.Tool ~= nil and toolNames[m.Tool.Name] then
        moves = moves + 1
        -- the game performs the move: its animation plays on us
        pcall(function()
          MyHum:FindFirstChildOfClass("Animator").AnimationPlayed:Fire(NewTrack("rbxassetid://5550002", 1.0))
        end)
      end
    end
    seen = #msgs
    -- the enemy walks in and swings a real M1 every 1.6 s when close
    local to = MyRoot.Position - enemyRoot.Position
    local d = flat()
    local stunned = MockTime - lastHit < 0.5
    if d > 3 and not stunned then
      enemyRoot.CFrame = CFrame.lookAt(enemyRoot.Position + to.Unit * (10 / 60), MyRoot.Position)
      enemyRoot.AssemblyLinearVelocity = to.Unit * 10
    else
      enemyRoot.CFrame = CFrame.lookAt(enemyRoot.Position, MyRoot.Position)
      enemyRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    end
    if d < 5.5 and not stunned and MockTime >= (NextSwing or 0) then
      NextSwing = MockTime + 1.6
      enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10469493270", 0.5))
    end
    -- we only move by Humanoid:Move (and by the dash push on our velocity)
    local mv = MyHum.LastMove
    if mv and mv.Magnitude > 0.01 then MyRoot.Position = MyRoot.Position + mv.Unit * (16 / 60) end
  end
  E["AI Enabled"]:Set(true)
  local mouse0 = 0
  for _, e in ipairs(VIMLog) do if e.kind == "mouse" then mouse0 = mouse0 + 1 end end
  local pushed = false
  for _ = 1, 60 * 14 do
    RunFrames(1, world)
    local v = MyRoot.AssemblyLinearVelocity
    if math.sqrt(v.X * v.X + v.Z * v.Z) > 30 then pushed = true end
  end
  -- they get away to 16 studs a few times: it has to dash after them, and by
  -- now it knows the simulated dash key does nothing
  for _ = 1, 10 do
    if dashMsgs >= 1 then break end
    enemyRoot.CFrame = CFrame.lookAt(MyRoot.Position + Vector3.new(0, 0, -16), MyRoot.Position)
    lastHit = MockTime
    for _ = 1, 60 * 3 do
      RunFrames(1, world)
      local v = MyRoot.AssemblyLinearVelocity
      if math.sqrt(v.X * v.X + v.Z * v.Z) > 30 then pushed = true end
    end
  end
  local mouse1 = 0
  for _, e in ipairs(VIMLog) do if e.kind == "mouse" then mouse1 = mouse1 + 1 end end
  print(string.format("[messages] punches landed %d, releases %d, blocks %d / %d released, moves %d, dash messages %d, dash method %s, screen clicks %d",
    landed, releases, blocks, blockUps, moves, dashMsgs, tostring(api.Settings.DashMethod), mouse1 - mouse0))
  check("punches go out as the game's own punch message and land", landed >= 8, landed)
  check("every punch is released", releases >= landed, releases)
  check("punches and moves carry an aim point", aimed >= landed, aimed)
  check("no screen click is used for punching", mouse1 - mouse0 == 0, mouse1 - mouse0)
  check("guards with the block message", blocks >= 1, blocks)
  check("the guard really comes up (the game says so)", (api.State.blocksConfirmed or 0) >= 1, api.State.blocksConfirmed)
  check("a block press the game threw away is sent again", thrownAway == 0 or (api.State.blockResends or 0) >= 1,
    thrownAway .. " thrown away, " .. tostring(api.State.blockResends) .. " re-sent")
  check("lets the guard go again", blockUps >= 1, blockUps)
  check("moves are fired by their tool", moves >= 3, moves)
  check("move messages kept (they start animations)", api.State.moveViaKeys ~= true)
  check("dashes that don't happen switch to the message route", api.Settings.DashMethod == "Message", api.Settings.DashMethod)
  check("a dash message was sent", dashMsgs >= 1, dashMsgs)
  check("the dash pushes the character", pushed)
  check("diagnostics show the input route", string.find(api.Diagnostics(), "game remote (Communicate): true", 1, true) ~= nil)
  -- Being comboed: its punches start nothing for a while (it is held and losing
  -- health). That must not make it give up the punch message that works.
  check("still punching by message after the fight", api.Settings.M1Method == "Game message", api.Settings.M1Method)
  local hp = MyHum.Health
  SilentPunches = true
  for i = 1, 60 * 6 do
    if i % 20 == 0 then hp = math.max(5, hp - 2); MyHum.Health = hp end
    RunFrames(1, world)
  end
  SilentPunches = false
  check("a combo on us doesn't switch the punch method", api.Settings.M1Method == "Game message", api.Settings.M1Method)
elseif SCEN == "known" then
  ----------------------------------------------------------------------------
  -- animations and markers the script knows by id / name: read exactly, no guessing
  local enemyChar, enemyRoot, enemyHum, enemyAnimator = addPlayer("Rival", Vector3.new(0, 3, -4))
  local lastVim = 0
  local function clicksSince()
    local n = 0
    for i = lastVim + 1, #VIMLog do
      local e = VIMLog[i]
      if e.down and e.kind == "mouse" then n = n + 1 end
    end
    lastVim = #VIMLog
    return n
  end
  local function keyDown(from, name)
    for i = from + 1, #VIMLog do
      local e = VIMLog[i]
      if e.kind == "key" and e.down and e.key == name then return true end
    end
    return false
  end
  local function hold()
    enemyRoot.CFrame = CFrame.lookAt(Vector3.new(0, 3, -4), MyRoot.Position)
    MyRoot.Position = Vector3.new(0, 3, 0)
  end
  api.brain:configure({ useSkills = false, autoDash = false })
  E["AI Enabled"]:Set(true)
  RunFrames(90, hold)
  check("punches a player standing in reach", clicksSince() >= 2)
  -- Prey's Peril stance (a counter): hands off for as long as it lasts
  RunFrames(30, hold)
  clicksSince()
  local sawBait = false
  enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://12351854556", 1.0))
  RunFrames(3, hold)
  clicksSince()                 -- (a click already on its way when the stance began)
  RunFrames(48, function()
    hold()
    local it = api.State.intent
    if it and it.state == "HOLD" then sawBait = true end
  end)
  check("counter stance known by its id: no punch thrown into it", clicksSince() == 0)
  check("counter stance: waits it out", sawBait)
  RunFrames(120, hold)
  check("punches again once the stance is over", clicksSince() >= 1)
  -- a counter marker on the character (seen absent first, then present)
  local mk = NewInstance("Folder", "HunterCounter")
  enemyChar:Add(mk)
  RunFrames(4, hold)
  clicksSince()
  RunFrames(40, hold)
  check("counter marker on the character: no punch thrown into it", clicksSince() == 0)
  mk.Parent = nil
  RunFrames(120, hold)
  check("marker gone: punches again", clicksSince() >= 1)
  -- their real M1 (Saitama's first punch) in reach: guard or counter at once
  -- (defend only for this check: mid-punch it can't guard, in the game either)
  api.SetFightMode(false)
  RunFrames(60, hold)
  local from = #VIMLog
  enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10469493270", 0.9))
  local held = false
  RunFrames(16, function()
    hold()
    if api.Input.held["F"] then held = true end     -- (already guarding counts: the guard is up for it)
  end)
  check("their M1 known by its id: guard goes up within a few frames", held or keyDown(from, "F") or keyDown(from, "Four"))
  api.SetFightMode(true)
  -- the block animation: read as a guard
  RunFrames(90, hold)
  local sawGuardRead = false
  enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10470389827", 2.0))
  RunFrames(60, function()
    hold()
    local it = api.State.intent
    if it and it.state == "GUARDBREAK" then sawGuardRead = true end
  end)
  check("their block known by its id: goes for a guard break", sawGuardRead)
  check("known ids are in the table", api.AnimDB["10469493270"] ~= nil and api.AnimDB["12351854556"].action == "counter")
  -- Shove, known by its id: a guard doesn't stop it, so no guard goes up for it
  RunFrames(150, hold)
  api.Input.up("F")
  local fromS = #VIMLog
  local sawUnblock = false
  enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10471336737", 0.7))
  RunFrames(12, function()
    hold()
    local it = api.State.intent
    if it and it.threat == "unblock" then sawUnblock = true end
  end)
  check("Shove is recognised as a move that can't be blocked", sawUnblock)
  check("no guard raised for it", not keyDown(fromS, "F"))
  check("the attacker is marked on screen", api.State.threatHl ~= nil)
  -- a punch with no animation we know, only the game's "M1ing" marker on them
  RunFrames(150, hold)
  local fromM = #VIMLog
  local mm = NewInstance("Folder", "M1ing")
  enemyChar:Add(mm)
  local guardUp = false
  RunFrames(10, function()
    hold()
    if api.Input.held["F"] then guardUp = true end      -- (it may already be guarding: then it stays up)
  end)
  check("a punch seen only by the M1ing marker: guard or counter goes up", guardUp or keyDown(fromM, "F") or keyDown(fromM, "Four"))
  local it = api.State.intent
  check("the label says it sees a punch", it ~= nil and it.debug ~= nil and string.find(tostring(it.debug.sees), "punch", 1, true) ~= nil,
    it and it.debug and it.debug.sees)
  mm.Parent = nil
else
  ----------------------------------------------------------------------------
  local enemyChar, enemyRoot, enemyHum, enemyAnimator = addPlayer("Rival", Vector3.new(0, 3, -30))
  local watcherRoot = nil
  if SCEN == "watcher" then
    local _, r = addPlayer("Watcher", Vector3.new(5, 3, -4))
    watcherRoot = r
  end
  local function flatDist()
    local d = enemyRoot.Position - MyRoot.Position
    return math.sqrt(d.X * d.X + d.Z * d.Z)
  end
  local nextSwing, lastHit, strN, lastVim = 0, -10, 0, 0
  local dashKey, dashDir, dashEnd, dashFront, dashes, dashHits = nil, nil, 0, false, 0, 0
  local landed, clicks, jumps = 0, 0, 0
  local function world()
    for i = lastVim + 1, #VIMLog do
      local e = VIMLog[i]
      if e.down and e.kind == "key" and e.key == "Space" then jumps = jumps + 1 end
      if e.down and e.kind == "key" and (e.key == "W" or e.key == "A" or e.key == "S" or e.key == "D") then dashKey = e.key end
      if e.down and e.kind == "key" and e.key == "Q" and dashKey and MockTime >= (dashEnd or 0) then
        -- a dash moves us: 60 studs a second for a quarter of a second,
        -- forward at them, back, or across (the mock's walking doesn't)
        local to = enemyRoot.Position - MyRoot.Position
        to = Vector3.new(to.X, 0, to.Z)
        if to.Magnitude > 0.01 then
          local f = to.Unit
          local dir = f
          if dashKey == "S" then dir = -f elseif dashKey == "A" then dir = Vector3.new(f.Z, 0, -f.X) elseif dashKey == "D" then dir = Vector3.new(-f.Z, 0, f.X) end
          dashDir, dashEnd, dashFront = dir, MockTime + 0.25, dashKey == "W"
          dashes = (dashes or 0) + 1
        end
      end
      if e.down and e.kind == "mouse" then
        clicks = clicks + 1
        if flatDist() < 5.5 and SCEN ~= "blocker" then
          -- the punch lands: they lose health and flinch (an animation the script can't name)
          enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://7770001", 0.4))
          enemyHum.Health = math.max(1, enemyHum.Health - 3)
          lastHit = MockTime
          landed = landed + 1
        end
      end
    end
    lastVim = #VIMLog
    local p = enemyRoot.Position
    local to = MyRoot.Position - p
    local d = flatDist()
    local stunned = MockTime - lastHit < 0.5
    local speed = 0
    if SCEN == "spam" or SCEN == "watcher" or SCEN == "nonstop" then
      if d > 3 and not stunned then speed = 16 end
      if stunned then strN = 0 end
      if d < 7 and MockTime >= nextSwing and not stunned then
        enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://7770002", 0.6))
        strN = strN + 1
        nextSwing = MockTime + 0.36
        if strN >= 4 and SCEN ~= "nonstop" then strN = 0; nextSwing = MockTime + 1.3 end
      end
    elseif SCEN == "strafe" then
      local side = Vector3.new(-to.Z, 0, to.X).Unit
      local radial = 0
      if d > 8 then radial = 1 elseif d < 6 then radial = -1 end
      if not stunned then
        local dir = (side + to.Unit * radial).Unit
        enemyRoot.Position = p + dir * (12 / 60)
        enemyRoot.AssemblyLinearVelocity = dir * 12
      else
        enemyRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
      end
      if d < 6 and MockTime >= nextSwing and not stunned then
        enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://7770002", 0.6))
        nextSwing = MockTime + 0.6
      end
    end
    if speed > 0 and to.Magnitude > 0.1 then
      enemyRoot.CFrame = CFrame.lookAt(p + to.Unit * (speed / 60), MyRoot.Position)
      enemyRoot.AssemblyLinearVelocity = to.Unit * speed
    else
      enemyRoot.CFrame = CFrame.lookAt(enemyRoot.Position, MyRoot.Position)
      if SCEN ~= "strafe" then enemyRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end
    end
    if watcherRoot then watcherRoot.CFrame = CFrame.lookAt(watcherRoot.Position, MyRoot.Position) end
    local mv = MyHum.LastMove
    if dashDir and MockTime < dashEnd then
      -- mid-dash: carried along; a forward dash that reaches them lands its hit and stops
      if dashFront and flatDist() < 4 then
        if SCEN ~= "blocker" then
          enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://7770001", 0.4))
          enemyHum.Health = math.max(1, enemyHum.Health - 3)
          lastHit = MockTime
          dashHits = (dashHits or 0) + 1
        end
        dashDir = nil
      else
        MyRoot.Position = MyRoot.Position + dashDir * 1.0
        MyRoot.AssemblyLinearVelocity = dashDir * 60
      end
    elseif mv and mv.Magnitude > 0.01 then
      MyRoot.Position = MyRoot.Position + mv.Unit * (MyHum.WalkSpeed / 60)
      MyRoot.AssemblyLinearVelocity = mv.Unit * MyHum.WalkSpeed
    else
      MyRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    end
  end

  E["AI Enabled"]:Set(true)
  local t0 = MockTime
  local frames, inReach, firstHit, sideways, moved = 0, 0, nil, 0, 0
  local reposition, wrongTarget = 0, 0
  local reached = false
  for _ = 1, 60 * 12 do
    local before = MyRoot.Position
    RunFrames(1, world)
    frames = frames + 1
    local d = flatDist()
    if d <= 5.5 then reached = true end
    if reached then
      if d <= 5.5 then inReach = inReach + 1 end
    end
    if landed > 0 and not firstHit then firstHit = MockTime - t0 end
    -- how much of our walking is sideways to the target (circling) rather than at it
    local step = MyRoot.Position - before
    local to = enemyRoot.Position - before
    to = Vector3.new(to.X, 0, to.Z)
    if step.Magnitude > 0.01 and to.Magnitude > 6 then
      local along = math.abs(step:Dot(to.Unit))
      moved = moved + step.Magnitude
      sideways = sideways + math.sqrt(math.max(step.Magnitude ^ 2 - along ^ 2, 0))
    end
    local it = api.State.intent
    if it and it.state == "REPOSITION" then reposition = reposition + 1 end
    if api.State.targetModel ~= nil and api.State.targetModel ~= enemyChar then wrongTarget = wrongTarget + 1 end
  end
  local st = api.brain.stats
  local sidePct = moved > 0 and (sideways / moved * 100) or 0
  print(string.format("[%s] landed %d of %d punches, first hit %.1f s, in reach %.0f%% of the time, sideways walking %.0f%%, reactions read %d, moves %d",
    SCEN, landed, clicks, firstHit or -1, inReach / frames * 100, sidePct, st.reactsRead or 0, st.skill or 0))

  if SCEN == "still" then
    check("first hit within 3 s", firstHit ~= nil and firstHit <= 3, firstHit)
    check("lands at least 12 punches in 12 s", landed >= 12, landed)
    check("stays in reach", inReach / frames >= 0.8, inReach / frames)
    check("walks at them, not round them", sidePct < 15, sidePct)
    check("their flinches are read as hit reactions", (st.reactsRead or 0) >= 10, st.reactsRead)
  elseif SCEN == "spam" or SCEN == "watcher" then
    check("first hit within 4 s", firstHit ~= nil and firstHit <= 4, firstHit)
    check("lands at least 8 punches in 12 s", landed >= 8, landed)
    check("stays in reach", inReach / frames >= 0.75, inReach / frames)
    check("walks at them, not round them", sidePct < 15, sidePct)
    if SCEN == "watcher" then
      check("the watcher never becomes the target", wrongTarget == 0, wrongTarget)
      check("the watcher doesn't make it back off", reposition == 0, reposition)
    end
  elseif SCEN == "nonstop" then
    check("still gets punches in against nonstop swinging", landed >= 6, landed)
  elseif SCEN == "strafe" then
    check("catches a target that runs rings round it", landed >= 3, landed)
    check("gets into reach", inReach / frames >= 0.3, inReach / frames)
  elseif SCEN == "blocker" then
    check("keeps testing a blocker with punches", clicks >= 4, clicks)
    -- (at full pace 12 s is 25 punches or more)
    check("but doesn't mash at a guard: every punch waits for the verdict on the last", clicks <= 16, clicks)
    check("reads the guard from punches that do no damage, and answers with a move that goes through it",
      (st.guardMoves or 0) + (st.skill or 0) >= 1, tostring(st.guardMoves) .. " / " .. tostring(st.skill))
    check("no jump strings by default", jumps == 0, jumps)
  end
end

print(string.format("fight scenario %s: %d passed, %d failed", SCEN, passed, failed))
if failed > 0 then error("fight scenario " .. SCEN .. " failed") end
