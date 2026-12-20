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
check("loading box removed after start", MockPlayerGui:FindFirstChild("UndyingHeroAI_Boot") == nil)
check("on-screen panel built", api.Panel ~= nil and MockPlayerGui:FindFirstChild("UndyingHeroAI_Panel") ~= nil)
check("panel shown on PC too (always something on screen)", api.Panel ~= nil and api.Panel.visible == true)
check("panel has a menu button", api.Panel ~= nil and api.Panel.buttons.Menu ~= nil)
check("WindUI downloaded once", #MockHttpLog == 1, #MockHttpLog)
check("diagnostics", string.find(api.Diagnostics(), "menu: WindUI", 1, true) ~= nil, api.Diagnostics())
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
check("movement bound right after the controls", MockRenderBinds["UndyingHeroAI_Move"] ~= nil
  and MockRenderBinds["UndyingHeroAI_Move"].prio == 101)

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

-- M1 clicks never land on the open menu (a click there would press a menu button)
MockWindUI.window.Closed = false
MockWindUI.window.UIElements = { Main = { Visible = true, AbsolutePosition = Vector2.new(340, 120),
  AbsoluteSize = Vector2.new(600, 480) } }
RunFrames(40, world)
local m0 = #VIMLog
RunFrames(300, world)
local menuClicks, onMenu = 0, 0
for i = m0 + 1, #VIMLog do
  local e = VIMLog[i]
  if e.kind == "mouse" and e.down then
    menuClicks = menuClicks + 1
    if e.x >= 330 and e.x <= 950 and e.y >= 110 and e.y <= 646 then onMenu = onMenu + 1 end
  end
end
check("still clicks with the menu open", menuClicks > 0, menuClicks)
check("no click lands on the open menu", onMenu == 0, onMenu)
-- a game button under the free spot is avoided too
MockGuiAt = function(x, y)
  if x < 250 then return { { Visible = true, IsA = function(_, c) return c == "GuiButton" end } } end
  return {}
end
RunFrames(40, world)
local m1 = #VIMLog
RunFrames(300, world)
local onButton = 0
for i = m1 + 1, #VIMLog do
  local e = VIMLog[i]
  if e.kind == "mouse" and e.down and e.x < 250 then onButton = onButton + 1 end
end
check("no click lands on a game button", onButton == 0, onButton)
MockGuiAt = nil
-- the on-screen panel (shown on PC too now) is avoided as well
api.Panel.frame.AbsolutePosition = Vector2.new(0, 0)
api.Panel.frame.AbsoluteSize = Vector2.new(400, 720)
RunFrames(40, world)
local m2 = #VIMLog
RunFrames(300, world)
local clicks2, onPanel = 0, 0
for i = m2 + 1, #VIMLog do
  local e = VIMLog[i]
  if e.kind == "mouse" and e.down then
    clicks2 = clicks2 + 1
    if e.x <= 410 then onPanel = onPanel + 1 end
  end
end
check("still clicks with the panel and the menu on screen", clicks2 > 0, clicks2)
check("no click lands on the on-screen panel", onPanel == 0, onPanel)
MockWindUI.window.Closed = true

-- the target despawns (died, new body): no errors, the highlight moves to the new body
local errs0 = api.State.errors
enemyChar.Parent = nil
rival.Character = nil
RunFrames(30, world)
check("despawned body dropped", api.State.targetModel ~= enemyChar)
check("no highlight left on the old body", api.State.highlight == nil or api.State.highlight.Adornee ~= enemyChar)
local char2 = NewCharacter("Rival", Vector3.new(0, 3, -12))
Live:Add(char2)
rival.Character = char2
RunFrames(60)
check("new body targeted", api.State.targetModel == char2)
check("new body highlighted", api.State.highlight ~= nil and api.State.highlight.Adornee == char2)
check("no errors through the respawn", api.State.errors == errs0, api.State.lastError)

-- every other code path, with no runtime errors allowed
do
  local errs = api.State.errors
  local function pressed(from, names)
    for i = from + 1, #VIMLog do
      local e = VIMLog[i]
      if e.kind == "key" and e.down and names[e.key] then return true end
    end
    return false
  end

  -- WASD movement
  E["Movement method"]:Set("WASD Keys")
  local w0 = #VIMLog
  RunFrames(90, world)
  check("WASD mode presses movement keys", pressed(w0, { W = true, A = true, S = true, D = true }))
  check("WASD mode gives the controls back", ControlsState.enabled == true)
  E["Movement method"]:Set("Humanoid:Move")
  check("Humanoid:Move pauses them again", ControlsState.enabled == false)

  -- director camera on and off
  E["Director camera"]:Set(true)
  RunFrames(30, world)
  check("director camera takes the camera", workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable)
  E["Director camera"]:Set(false)
  RunFrames(5, world)
  check("director camera gives it back", workspace.CurrentCamera.CameraType == Enum.CameraType.Custom)

  -- a projectile flying at us
  local thrown = NewInstance("Folder", "Thrown")
  workspace:Add(thrown)
  local bullet = NewPart("Bullet", MyRoot.Position + Vector3.new(0, 0, -25))
  bullet.AssemblyLinearVelocity = Vector3.new(0, 0, 70)
  thrown:Add(bullet)
  RunFrames(30, function()
    world()
    bullet.Position = bullet.Position + Vector3.new(0, 0, 70 / 60)
  end)
  thrown.Parent = nil

  -- NPC-only target mode
  local npc = NewCharacter("Weakest Dummy", MyRoot.Position + Vector3.new(6, 0, 6))
  Live:Add(npc)
  E["Target Mode"]:Set("NPCs / Dummies Only")
  RunFrames(30, world)
  check("NPC mode targets the dummy", api.State.targetModel == npc)
  E["Target Mode"]:Set("Nearest Player")
  npc.Parent = nil
  RunFrames(30, world)

  -- animation logger and the Debug buttons
  E["Animation logger"]:Set(true)
  local a = char2:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
  a.AnimationPlayed:Fire(NewTrack("rbxassetid://987654", 1.2))
  check("logger records an unknown animation", api.State.unknownAnims["rbxassetid://987654"] ~= nil)
  Clipboard = nil
  E["Copy logged animation ids"].Callback()
  check("copy animation ids", Clipboard ~= nil)
  Clipboard = nil
  E["Copy fight telemetry (JSON)"].Callback()
  check("copy telemetry", Clipboard ~= nil)
  Clipboard = nil
  E["Copy diagnostics"].Callback()
  check("copy diagnostics", type(Clipboard) == "string" and string.find(Clipboard, "executor:", 1, true) ~= nil)
  E["Animation logger"]:Set(false)

  -- sliders, toggles and buttons
  E["Aggression %"]:Set(80)
  check("aggression slider", math.abs(api.brain.cfg.aggression - 0.8) < 1e-6, api.brain.cfg.aggression)
  E["Brain rate (Hz)"]:Set(20)
  check("brain rate slider", api.Settings.BrainHz == 20)
  E["Highlight target"]:Set(false)
  check("highlight off removes it", api.State.highlight == nil)
  E["Highlight target"]:Set(true)
  E["Forget learned data"].Callback()
  rival.UserId = 42
  E["My Roblox friends count as friends"]:Set(true)
  RunFrames(30, world)
  E["My Roblox friends count as friends"]:Set(false)
  api.SetFriend("Somebody", true)
  E["Clear all friends"].Callback()
  check("clear all friends", next(api.Settings.Friends) == nil)

  -- on-screen panel on PC: switch it on, open and close the menu from it
  E["On-screen buttons"]:Set(false)
  check("panel hidden from the Main tab", api.Panel.visible == false)
  E["On-screen buttons"]:Set(true)
  check("panel shown from the Main tab", api.Panel.visible == true)
  local closed0 = MockWindUI.window.Closed
  api.Panel.buttons.Menu.Activated:Fire()
  check("panel menu button toggles the window", MockWindUI.window.Closed ~= closed0)
  api.Panel.buttons.Menu.Activated:Fire()
  E["On-screen buttons"]:Set(false)

  -- our own character respawns: it keeps driving the new one
  local oldChar = MyChar
  MyChar, MyRoot, MyHum = NewCharacter("Me", Vector3.new(0, 3, 0))
  Live:Add(MyChar)
  oldChar.Parent = nil
  LocalPlayer.Character = MyChar
  LocalPlayer.CharacterAdded:Fire(MyChar)
  RunFrames(60, world)
  check("keeps driving after a respawn", MyHum.LastMove ~= nil and #MyHum.MoveLog > 0)
  check("old body not treated as an enemy", api.State.targetModel ~= oldChar)

  check("no runtime errors on any path", api.State.errors == errs, api.State.lastError)
end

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

-- our own key listener; WindUI's keybind seeing the same press doesn't double-toggle
local keyP = { UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.P }
RunFrames(30)
MockUIS.InputBegan:Fire(keyP, false)
E["AI on/off key"].Callback("P")
check("one press = one toggle", api.State.enabled == false)
RunFrames(30)
MockUIS.InputBegan:Fire(keyP, false)
check("key listener toggles it back", api.State.enabled == true)
RunFrames(30)
MockUIS.InputBegan:Fire(keyP, true)
check("keys typed into chat are ignored", api.State.enabled == true)

-- clean teardown
api.Destroy()
check("unregistered", MockGenv.UndyingHeroAI == nil)
check("heartbeat disconnected", MockRunService.Heartbeat:Count() == 0, MockRunService.Heartbeat:Count())
check("camera unbound", MockRenderBinds["UndyingHeroAI_Camera"] == nil)
check("movement step unbound", MockRenderBinds["UndyingHeroAI_Move"] == nil)
check("panel removed", MockPlayerGui:FindFirstChild("UndyingHeroAI_Panel") == nil)
check("window destroyed", MockWindUI.window.Destroyed == true)
check("no runtime errors", api.State.errors == 0, api.State.lastError)

local k2 = {}
for k, n in pairs(keys) do k2[#k2 + 1] = k .. "=" .. n end
table.sort(k2)
print(string.format("runtime smoke: %d passed, %d failed   (M1 clicks %d, keys %s)", passed, failed, clicks, table.concat(k2, " ")))
if failed > 0 then error("runtime smoke test failed") end
