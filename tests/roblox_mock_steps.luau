-- Runtime smoke test: drives UndyingHeroAI.lua inside the Roblox mock.

local passed, failed = 0, 0
local function check(name, cond, extra)
  if cond then
    passed = passed + 1
  else
    failed = failed + 1
    print("FAIL  " .. name .. (extra ~= nil and ("  -> " .. tostring(extra)) or ""))
  end
end

local api = MockGenv.UndyingHeroAI
check("script registered in getgenv", api ~= nil)
check("WindUI window built", MockWindUI.window ~= nil)
local names = {}
for _, t in ipairs(MockWindUI.tabs) do names[#names + 1] = t.Title end
check("seven tabs", #MockWindUI.tabs == 7, table.concat(names, ", "))
local E = MockWindUI.elements
check("AI Enabled toggle", E["AI Enabled"] ~= nil)
check("Fight Mode toggle", E["Fight Mode"] ~= nil)
check("experimental toggles", E["Ping-compensated prediction"] ~= nil and E["Enemy model"] ~= nil
  and E["Anticipation"] ~= nil and E["Tactic learner"] ~= nil and E["Director camera"] ~= nil)
check("friends controls", E["Never attack friends"] ~= nil and E["Add as friend"] ~= nil
  and E["Remove from friends"] ~= nil and E["Friend my current target"] ~= nil and E["Friend-target key"] ~= nil)
check("toggle key is RightShift", MockWindUI.window.ToggleKey and MockWindUI.window.ToggleKey.Name == "RightShift")

-- an enemy player 40 studs away
local enemyChar, enemyRoot, enemyHum, enemyAnimator = NewCharacter("Rival", Vector3.new(0, 3, -40))
Live:Add(enemyChar)
local rival = NewInstance("Player", "Rival")
rival.Character = enemyChar
table.insert(PlayerList, rival)
api.brain:configure({ reactChance = 1 })

RunFrames(30)
check("no input while off", #VIMLog == 0, #VIMLog)

E["AI Enabled"]:Set(true)
check("AI on", api.State.enabled == true)
check("default controls paused", ControlsState.enabled == false)

-- simple physics: enemy walks in, our humanoid follows Humanoid:Move
local function world()
  local p = enemyRoot.Position
  local to = MyRoot.Position - p
  if to.Magnitude > 3.2 then
    enemyRoot.CFrame = CFrame.lookAt(p + to.Unit * (16 / 60), MyRoot.Position)
    enemyRoot.AssemblyLinearVelocity = to.Unit * 16
  else
    enemyRoot.CFrame = CFrame.lookAt(p, MyRoot.Position)
    enemyRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
  end
  local mv = MyHum.LastMove
  if mv and mv.Magnitude > 0.01 then
    MyRoot.Position = MyRoot.Position + mv.Unit * (16 / 60)
    MyRoot.AssemblyLinearVelocity = mv.Unit * 16
  else
    MyRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
  end
end

RunFrames(40, world)
local mv = MyHum.LastMove
check("walks toward the enemy", mv ~= nil and mv.Z < -0.3, mv and mv.Z)
local cam = workspace.CurrentCamera
local toEnemy = (enemyRoot.Position - cam.CFrame.Position).Unit
check("camera locked on enemy", cam.CFrame.LookVector:Dot(toEnemy) > 0.9, cam.CFrame.LookVector:Dot(toEnemy))
check("auto-rotate taken over", MyHum.AutoRotate == false)
local flat = enemyRoot.Position - MyRoot.Position
flat = Vector3.new(flat.X, 0, flat.Z).Unit
check("character faces enemy", MyRoot.CFrame.LookVector:Dot(flat) > 0.9, MyRoot.CFrame.LookVector:Dot(flat))
check("target highlighted", api.State.highlight ~= nil and api.State.highlight.Adornee == enemyChar)
check("overlay shows state", api.State.overlayLabel ~= nil and string.find(api.State.overlayLabel.Text, "AI:") ~= nil)

RunFrames(180, world)
local function tally(from)
  local clicks, keys = 0, {}
  for i = from or 1, #VIMLog do
    local e = VIMLog[i]
    if e.down and e.kind == "mouse" then clicks = clicks + 1 end
    if e.down and e.kind == "key" then keys[e.key] = (keys[e.key] or 0) + 1 end
  end
  return clicks, keys
end
local clicks, keys = tally()
check("fights: M1s or moves", clicks > 0 or keys.One or keys.Two or keys.Three, clicks)
check("status paragraph live", E["Status"].Desc ~= nil and string.find(E["Status"].Desc, "State:") ~= nil, E["Status"].Desc)
check("enemy model readout", E["Enemy model (current target)"].Desc ~= nil and E["Enemy model (current target)"].Desc ~= "-")

-- the enemy starts attacking next to us: it must block, counter or dodge
local defended = false
for _ = 1, 4 do
  local mark = #VIMLog
  enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://111", 0.5))
  RunFrames(30, world)
  for i = mark + 1, #VIMLog do
    local e = VIMLog[i]
    if e.kind == "key" and e.down and (e.key == "F" or e.key == "Four" or e.key == "Q") then defended = true end
  end
  RunFrames(40, world)
end
check("reacts to an attack animation (F / 4 / Q)", defended)

-- friends: friend whoever it is locked onto; it must stop attacking them at once
check("locked onto the rival", api.State.targetModel == enemyChar)
E["Friend my current target"].Callback()
check("rival marked as friend", api.Settings.Friends["Rival"] == true)
RunFrames(5, world)
local f0 = #VIMLog
RunFrames(240, world)
local friendHits = 0
for i = f0 + 1, #VIMLog do
  local e = VIMLog[i]
  if e.down and (e.kind == "mouse" or (e.kind == "key" and (e.key == "One" or e.key == "Two" or e.key == "Three" or e.key == "G"))) then
    friendHits = friendHits + 1
  end
end
check("no attacks on a friend", friendHits == 0, friendHits)
check("friend not targeted", api.State.targetModel ~= enemyChar)
check("friend not highlighted", api.State.highlight == nil or api.State.highlight.Adornee ~= enemyChar)
check("friends list shows the rival", E["Friends"].Desc ~= nil and string.find(E["Friends"].Desc, "Rival") ~= nil, E["Friends"].Desc)
-- un-friend through the dropdown: it fights again
E["Player"]:Set("Rival")
E["Remove from friends"].Callback()
check("rival removed", api.Settings.Friends["Rival"] == nil)
RunFrames(60, world)
check("rival targeted again", api.State.targetModel == enemyChar)

-- fight mode off through its keybind: no more M1s
E["Fight mode key"].Callback("K")
check("fight mode off", api.brain.cfg.fightMode == false)
check("fight toggle synced", E["Fight Mode"].Value == false)
RunFrames(20, world)
local c1 = tally()
RunFrames(120, world)
local c2 = tally()
check("no M1s in guard mode", c2 == c1, c2 - c1)

-- AI off: every key released, controls and rotation restored
E["AI Enabled"]:Set(false)
RunFrames(20)
local held = {}
for _, e in ipairs(VIMLog) do if e.kind == "key" then held[e.key] = e.down end end
local stuck = {}
for k, v in pairs(held) do if v then stuck[#stuck + 1] = k end end
check("no keys left held", #stuck == 0, table.concat(stuck, ","))
check("auto-rotate restored", MyHum.AutoRotate == true)
check("default controls restored", ControlsState.enabled == true)

-- hotkey
E["AI on/off key"].Callback("P")
check("hotkey turns AI on", api.State.enabled == true)

-- clean teardown
api.Destroy()
check("unregistered", MockGenv.UndyingHeroAI == nil)
check("heartbeat disconnected", MockRunService.Heartbeat:Count() == 0, MockRunService.Heartbeat:Count())
check("camera unbound", MockRenderBinds["UndyingHeroAI_Camera"] == nil)
check("window destroyed", MockWindUI.window.Destroyed == true)
check("no runtime errors", api.State.errors == 0, api.State.lastError)

local k2 = {}
for k, n in pairs(keys) do k2[#k2 + 1] = k .. "=" .. n end
table.sort(k2)
print(string.format("runtime smoke: %d passed, %d failed   (M1 clicks %d, keys %s)", passed, failed, clicks, table.concat(k2, " ")))
if failed > 0 then error("runtime smoke test failed") end
