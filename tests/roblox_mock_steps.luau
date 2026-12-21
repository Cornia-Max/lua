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

RunFrames(30, world)     -- (still out of dash range: a curved forward dash turns the character on purpose)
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
RunFrames(10, world)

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
-- (one of the game's own punch animations, known by its id: in the real game
-- an animation it can only guess at is not guarded)
local defended = false
for _ = 1, 4 do
  local mark = #VIMLog
  enemyAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10469493270", 0.5))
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
-- game buttons everywhere (a phone's touch controls): it still punches
MockGuiAt = function(x, y)
  return { { Visible = true, AbsoluteSize = Vector2.new(60, 60), IsA = function(_, c) return c == "GuiButton" end } }
end
RunFrames(40, world)
local mAll = #VIMLog
RunFrames(200, world)
local clicksAll = 0
for i = mAll + 1, #VIMLog do
  local e = VIMLog[i]
  if e.kind == "mouse" and e.down then clicksAll = clicksAll + 1 end
end
check("still punches when game buttons cover the screen", clicksAll > 0, clicksAll)
-- a full-screen invisible button doesn't count as a button: same spot as with none
local function clickSpot()
  RunFrames(40, world)
  local from = #VIMLog
  RunFrames(200, world)
  for i = from + 1, #VIMLog do
    local e = VIMLog[i]
    if e.kind == "mouse" and e.down then return e.x, e.y end
  end
  return nil, nil
end
MockGuiAt = nil
local bx, by = clickSpot()
MockGuiAt = function(x, y)
  return { { Visible = true, AbsoluteSize = Vector2.new(1280, 720), IsA = function(_, c) return c == "GuiButton" end } }
end
local ox, oy = clickSpot()
check("a full-screen overlay is not a button", bx ~= nil and ox == bx and oy == by, tostring(bx) .. "," .. tostring(by) .. " vs " .. tostring(ox) .. "," .. tostring(oy))
MockGuiAt = nil
-- M1 watchdog: clicks that never start an animation -> next M1 method
MockM1Animates = false
api.Settings.M1Method = "Mouse click"
RunFrames(400, world)
check("M1 not landing: switched method", api.Settings.M1Method ~= "Mouse click", api.Settings.M1Method)
MockM1Animates = true
api.Settings.M1Method = "Mouse click"
api.State.m1Probe.tries = 0
RunFrames(400, world)
check("M1 landing: method kept", api.Settings.M1Method == "Mouse click", api.Settings.M1Method)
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
  E["Forget this fight's enemy models"].Callback()
  E["Forget this fight's enemy models"].Callback()      -- (two taps)
  rival.UserId = 42
  E["My Roblox friends count as friends"]:Set(true)
  RunFrames(30, world)
  E["My Roblox friends count as friends"]:Set(false)
  api.SetFriend("Somebody", true)
  E["Clear all friends"].Callback()
  check("one tap doesn't clear the friends list", next(api.Settings.Friends) ~= nil)
  E["Clear all friends"].Callback()
  check("clear all friends (second tap)", next(api.Settings.Friends) == nil)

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

-- taking over: the player presses W themselves -> the AI lets go at once
RunFrames(30, world)
local keyW = { UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.W }
api.Input.sentAt.W = os.clock()            -- a W the AI itself just pressed: not a take-over
MockUIS.InputBegan:Fire(keyW, false)
check("the AI's own W press doesn't stop it", api.State.enabled == true)
api.Input.sentAt.W = nil
MockUIS.InputBegan:Fire(keyW, false)
check("pressing W yourself takes control", api.State.enabled == false)
check("controls handed back on take-over", ControlsState.enabled == true)
local held2 = {}
for _, e in ipairs(VIMLog) do if e.kind == "key" then held2[e.key] = e.down end end
local stuck2 = {}
for k, v in pairs(held2) do if v then stuck2[#stuck2 + 1] = k end end
check("no AI keys left held after take-over", #stuck2 == 0, table.concat(stuck2, ","))
RunFrames(15)        -- (a change within a fifth of a second of the last one is dropped as a double-fire)
MockUIS.InputBegan:Fire(keyP, false)
check("P hands control back to the AI", api.State.enabled == true)
api.Settings.TakeOverOnMove = false
RunFrames(30, world)
MockUIS.InputBegan:Fire(keyW, false)
check("take-over can be switched off", api.State.enabled == true)
api.Settings.TakeOverOnMove = true
-- a gamepad stick push takes over too
MockUIS.InputChanged:Fire({ UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.Thumbstick1,
  Position = Vector3.new(0.9, 0, 0) }, false)
check("moving a gamepad stick takes control", api.State.enabled == false)
RunFrames(15)
MockUIS.InputBegan:Fire(keyP, false)
check("and P hands it back again", api.State.enabled == true)

-- which character: TSB gives every move as a Tool named after it
do
  local errs = api.State.errors
  local bp = NewInstance("Backpack", "Backpack")
  LocalPlayer:Add(bp)
  local function setTools(holder, names)
    for _, c in ipairs(holder:GetChildren()) do c.Parent = nil end
    for _, n in ipairs(names) do holder:Add(NewInstance("Tool", n)) end
  end
  setTools(bp, { "Normal Punch", "Consecutive Punches", "Shove", "Uppercut" })
  api.Settings.Character = "Auto"
  api.State.nextDetect = 0
  RunFrames(30, world)
  check("character detected from the move tools", api.brain.cfg.kit == "StrongestHero", api.brain.cfg.kit)
  check("detected kit knows its moves", api.brain.kit.moves[2].name == "Consecutive Punches")
  -- the awakened moves replace the tools: that's our own awakening
  setTools(bp, { "Death Counter", "Table Flip", "Serious Punch", "Omni-Directional Punch" })
  RunFrames(80, world)
  check("own awakening seen from the tools", api.State.myAwakeFromTools == true and api.brain._meAwakened == true)
  setTools(bp, { "Grave Maker", "Blast Breaker", "Point Blank", "Crossfire" })
  api.State.nextDetect = 0
  RunFrames(80, world)
  check("switching character is picked up", api.brain.cfg.kit == "UndyingHero", api.brain.cfg.kit)
  check("not awakened after the switch", api.brain._meAwakened ~= true)

  -- the CHARACTER button cycles Auto -> every character
  local before = api.Settings.Character
  api.Panel.buttons.Char.Activated:Fire()
  check("Char button picks a character", api.Settings.Character ~= before and api.Brain.KITS[api.Settings.Character] ~= nil,
    api.Settings.Character)
  local seenKits = { [api.Settings.Character] = true }
  for _ = 1, 14 do
    RunFrames(10)      -- taps a person can make: one press per tap
    api.Panel.buttons.Char.Activated:Fire()
    if api.Settings.Character ~= "Auto" then seenKits[api.Settings.Character] = true end
    if api.Settings.Character == "Auto" then break end
  end
  local nk = 0
  for _ in pairs(seenKits) do nk = nk + 1 end
  check("Char button goes through every character and back to Auto", api.Settings.Character == "Auto" and nk == #api.Brain.kitList(), nk)

  -- the enemy's character from their tools: their counter is known before they use it
  local rbp = NewInstance("Backpack", "Backpack")
  rival:Add(rbp)
  setTools(rbp, { "Flowing Water", "Lethal Whirlwind Stream", "Hunter's Grasp", "Prey's Peril" })
  RunFrames(80, world)
  local rm = nil
  for _, m in pairs(api.brain.mem) do if m.kit == "HeroHunter" then rm = m end end
  check("enemy character read from their tools", rm ~= nil)
  check("their counter known before they use it", rm ~= nil and rm.hasCounter == true)
  check("their counter reflects projectiles", rm ~= nil and rm.reflects == true)
  -- their awakened moves show up: keep away from them
  setTools(rbp, { "Water Stream Cutting Fist", "The Final Hunt", "Rock Splitting Fist", "Crushed Rock" })
  local respected = false
  RunFrames(120, function()
    world()
    local it = api.State.intent
    if it and it.state == "RESPECT" then respected = true end
  end)
  check("an enemy awakening seen from their tools: keeps away", respected)
  setTools(rbp, { "Flowing Water", "Lethal Whirlwind Stream", "Hunter's Grasp", "Prey's Peril" })
  RunFrames(80, world)

  -- a thrown trash can (a loose part, in no folder) flying at us gets dodged
  api.SetFriend("Rival", true)     -- nobody else around: only the can matters
  RunFrames(130)                   -- side dash ready again
  local can = NewPart("TrashCan", MyRoot.Position + Vector3.new(30, 0, 0))
  can.AssemblyLinearVelocity = Vector3.new(-70, 0, 0)
  workspace:Add(can)
  MockLooseParts = { can }
  local dodged, sawCan = false, false
  local mark = #VIMLog
  RunFrames(24, function()
    can.Position = can.Position + can.AssemblyLinearVelocity * (1 / 60)
    local it = api.State.intent
    if it and it.threat == "projectile" then sawCan = true end
  end)
  for i = mark + 1, #VIMLog do
    local e = VIMLog[i]
    if e.kind == "key" and e.down and (e.key == "Q" or e.key == "F") then dodged = true end
  end
  check("sees a thrown trash can coming", sawCan)
  check("dodges or blocks the trash can", dodged)
  MockLooseParts = {}
  can.Parent = nil

  -- a lingering effect (tornado) in the Thrown folder: knocked down inside it,
  -- it ragdoll-cancels out with a side + Q
  local thrown = NewInstance("Folder", "Thrown")
  workspace:Add(thrown)
  local tornado = NewPart("Tornado", MyRoot.Position)
  tornado.Size = Vector3.new(12, 20, 12)
  thrown:Add(tornado)
  RunFrames(40)                    -- (an effect has to last a third of a second to count)
  check("effect seen as a hazard", api.State.hazards ~= nil and #api.State.hazards == 1 and api.brain.hazards[1] ~= nil)
  api.brain.ready.evasive = nil
  MyHum.PlatformStand = true
  local m2 = #VIMLog
  local evasiveSeen = false
  RunFrames(20, function()
    local it = api.State.intent
    if it and it.evasive then evasiveSeen = true end
  end)
  MyHum.PlatformStand = false
  local side, q = false, false
  for i = m2 + 1, #VIMLog do
    local e = VIMLog[i]
    if e.kind == "key" and e.down and (e.key == "A" or e.key == "D") then side = true end
    if e.kind == "key" and e.down and e.key == "Q" and side then q = true end
  end
  check("ragdoll cancel out of an effect, with no enemy near", evasiveSeen)
  check("evasive = side direction + Q", side and q)
  tornado.Parent = nil
  thrown.Parent = nil
  RunFrames(20)
  api.SetFriend("Rival", false)

  -- move cooldowns read off TSB's hotbar
  local function gui(cls, name, parent)
    local g = NewInstance(cls, name)
    parent:Add(g)
    return g
  end
  local hb = gui("ScreenGui", "Hotbar", MockPlayerGui)
  local slots = gui("Frame", "Hotbar", gui("Frame", "Backpack", hb))
  local over = gui("GuiObject", "Cooldown", gui("Frame", "Base", gui("Frame", "1", slots)))
  over.Visible = true
  over.Size = UDim2.new(1, 0, 1, 0)
  RunFrames(10, world)
  check("hotbar overlay ignored until seen empty once", api.State.hotbarCds == nil)
  over.Size = UDim2.new(1, 0, 0, 0)
  RunFrames(10, world)
  over.Size = UDim2.new(1, 0, 0.6, 0)
  RunFrames(10, world)
  check("a cooling hotbar slot holds that move back", api.State.hotbarCds ~= nil and api.State.hotbarCds.b1 == 1)
  hb.Parent = nil
  check("no runtime errors in the character / danger checks", api.State.errors == errs, api.State.lastError)
end

-- clean teardown

-- IT MUST NOT SWITCH ITSELF OFF
do
  api.SetEnabled(true)
  local aiBtn = api.Panel.buttons.AI
  -- its own punch click landing on the AI button is ignored...
  rawset(aiBtn, "AbsolutePosition", Vector2.new(20, 200))
  rawset(aiBtn, "AbsoluteSize", Vector2.new(200, 34))
  api.State.selfClickAt, api.State.selfClickX, api.State.selfClickY = os.clock(), 100, 215
  aiBtn.Activated:Fire()
  check("its own click on the AI button doesn't switch it off", api.State.enabled == true)
  -- ...but your tap counts, even right after one of its punches somewhere else
  api.State.selfClickAt, api.State.selfClickX, api.State.selfClickY = os.clock(), 640, 360
  aiBtn.Activated:Fire()
  check("your own tap on the AI button still works", api.State.enabled == false)
  check("it says what switched it off", type(api.State.offWhy) == "string" and string.find(api.State.offWhy, "AI button", 1, true) ~= nil,
    api.State.offWhy)
  check("diagnostics show what switched it off", string.find(api.Diagnostics(), "last switched off by: AI OFF: AI button", 1, true) ~= nil)
  api.SetEnabled(true)
  -- a key the AI is holding itself is never "you took control"
  api.Input.down("W")
  api.Input.sentAt["W"] = os.clock() - 5         -- (as if the press arrived very late)
  MockUIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.W }, false)
  check("a key it holds itself doesn't switch it off", api.State.enabled == true)
  api.Input.up("W")
  -- menu open but nowhere to be found on screen: hidden before the punch, never clicked blind
  MockWindUI.window.Closed = false
  MockWindUI.window.UIElements = nil
  api.State.clickPt = nil
  api.Input.click()
  check("a menu it can't locate is hidden before it punches", MockWindUI.window.Closed == true)
  check("not a blind click", api.State.selfClickBlind == false)
end

-- HOTKEYS can never be the AI's own keys, and a double-fired tap flips once
do
  RunFrames(15)
  api.SetEnabled(true)
  RunFrames(15)
  -- the menu's key bind fires for the block key (as if the bind had ended up on F)
  E["AI on/off key"].Callback("F")
  check("a hotkey callback for one of the AI's own keys is ignored", api.State.enabled == true)
  local fm = api.brain.cfg.fightMode
  E["Fight mode key"].Callback("Q")
  check("same for fight mode", api.brain.cfg.fightMode == fm)
  -- a bind sitting on an AI key falls back to the default in our own listener
  local saved = E["AI on/off key"].Value
  E["AI on/off key"].Value = "F"
  MockUIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.F }, false)
  check("pressing the block key never switches the AI", api.State.enabled == true)
  E["AI on/off key"].Value = saved
  -- one tap that fires twice: one change, not on-then-off
  local aiBtn = api.Panel.buttons.AI
  api.State.selfClickAt = -10
  aiBtn.Activated:Fire()
  aiBtn.Activated:Fire()
  check("a tap that fires twice flips it once", api.State.enabled == false)
  RunFrames(15)
  E["AI Enabled"].Callback(true)
  E["AI Enabled"].Callback(false)
  check("on-then-off within a moment is dropped", api.State.enabled == true and (api.State.flapsDropped or 0) >= 1)
  check("on/off history kept for diagnostics", string.find(api.Diagnostics(), "on/off history: ", 1, true) ~= nil)
  local opts = E["AI on/off key"].Config
  check("the AI's keys can't be picked as hotkeys", type(opts.Blacklist) == "table" and #opts.Blacklist >= 8,
    opts.Blacklist and #opts.Blacklist)
  check("hotkeys can be re-bound on a PC", opts.CanChange == true)
  RunFrames(15)
end

-- NATURAL CAMERA and HUMANIZE
do
  api.SetEnabled(true)
  api.SetFriend("Rival", false)
  MyRoot.Position = Vector3.new(0, 3, 0)
  local cam = workspace.CurrentCamera
  E["Humanize"]:Set(true)
  check("humanize: natural camera", api.Settings.CameraMode == "Natural")
  check("humanize: human reaction time", api.brain.cfg.reactionTime >= 0.1 and api.brain.cfg.reactChance < 1)
  check("humanize: the character turns at a limited speed", api.Settings.TurnSpeed > 0)
  -- the enemy stands off to the side: the view swings round over time, not in one frame
  api.Settings.TargetMode = "Nearest Player"
  local liveRoot = enemyRoot
  for _, pl in ipairs(PlayerList) do
    if pl.Name == "Rival" and pl.Character then liveRoot = pl.Character:FindFirstChild("HumanoidRootPart") or liveRoot end
  end
  local function side() liveRoot.CFrame = CFrame.lookAt(Vector3.new(30, 3, 0), MyRoot.Position) end
  cam.CFrame = CFrame.lookAt(Vector3.new(0, 8, 12), Vector3.new(0, 3, -20))
  local function facing()
    local to = liveRoot.Position - MyRoot.Position
    to = Vector3.new(to.X, 0, to.Z).Unit
    local lk = cam.CFrame.LookVector
    local l = math.sqrt(lk.X * lk.X + lk.Z * lk.Z)
    return (lk.X * to.X + lk.Z * to.Z) / l
  end
  side()
  RunFrames(3, side)
  local early = facing()
  RunFrames(150, side)
  local late = facing()
  check("natural camera: no snap", early < 0.5, early)
  check("natural camera: ends up facing the enemy", late > 0.9, late)
  E["Humanize"]:Set(false)
  check("humanize off: back to camera lock", api.Settings.CameraMode == "Lock" and api.Settings.TurnSpeed == 0
    and api.brain.cfg.reactionTime == 0)
  check("camera mode dropdown", E["Camera mode"] ~= nil)
end

-- TRAINING FILE and THINKING VIEW
do
  local files = {}
  writefile = function(name, data) files[name] = data end
  readfile = function(name) return files[name] end
  isfile = function(name) return files[name] ~= nil end
  local Http = game:GetService("HttpService")
  local stored = nil
  Http.JSONEncode = function(_, t) stored = t; return "ENCODED" end
  Http.JSONDecode = function(_, _) return stored end
  api.brain:_profile("Rival").swings = 7
  check("training is written to its file", api.SaveTraining() == true and files["UndyingHeroAI_training.json"] == "ENCODED")
  check("what is written holds the players", stored ~= nil and stored.profiles ~= nil and stored.profiles["Rival"] ~= nil)
  api.brain.profiles = {}
  api.LoadTraining()
  check("training is read back on the next run", api.brain.profiles["Rival"] ~= nil and api.brain.profiles["Rival"].swings == 7)
  check("the menu has the training controls", E["Save training now"] ~= nil and E["Forget all training"] == nil and E["Thinking view"] ~= nil)
  -- the thinking view
  api.SetEnabled(true)
  api.Settings.TargetMode = "Nearest Player"
  RunFrames(15)
  api.Panel.buttons.Think.Activated:Fire()
  check("the thinking view opens from its button", api.Think.on == true and api.Think.gui ~= nil)
  RunFrames(30)
  check("it draws the players it tracks", #api.Think.dots >= 1 and api.Think.dots[1].dot.Visible == true, #api.Think.dots)
  check("it reports both simulations", string.find(api.Think.text.Text, "Simulation 1", 1, true) ~= nil
    and string.find(api.Think.text.Text, "Simulation 2", 1, true) ~= nil, api.Think.text.Text)
  RunFrames(15)
  api.Panel.buttons.Think.Activated:Fire()
  check("and closes again", api.Think.on == false)
  -- what it has logged
  check("in the real game guesses are not guarded and it doesn't wait behind its guard",
    api.brain.cfg.blockGuesses == false and api.brain.cfg.simWait == false and api.brain.cfg.expAnticipation == false)
  check("the panel has the logged counter", api.Panel.buttons.Logged ~= nil and string.find(api.Panel.buttons.Logged.Text, "LOGGED", 1, true) ~= nil,
    api.Panel.buttons.Logged and api.Panel.buttons.Logged.Text)
  check("the counter text lists the phone-sized network", string.find(api.LoggedText(), "Neural network: 20420 weights", 1, true) ~= nil, api.LoggedText())
  -- the speed governor: a struggling phone gets a lighter load, a smooth one gets it back
  check("a PC starts on full speed", api.Perf.level == 0, api.Perf.level)
  api.PerfGovern(24, 6)                       -- 24 fps, the script taking 6 ms a frame
  check("low frame rate: it lightens its load", api.Perf.level == 1 and api.Settings.BrainHz == 45 and api.brain.cfg.netBudget == 1,
    api.Perf.level)
  RunFrames(200)
  api.PerfGovern(22, 7)
  RunFrames(200)
  api.PerfGovern(20, 8)
  check("still struggling: lighter again, step by step", api.Perf.level == 3 and api.Settings.BrainHz == 20, api.Perf.level)
  check("at the minimum it stops learning but keeps what it knows", api.brain.cfg.learnLive == false and api.brain.net ~= nil)
  for _ = 1, 4 do
    api.PerfGovern(60, 0.3)
    RunFrames(800)
  end
  api.PerfGovern(60, 0.3)
  check("smooth again: it takes the load back", api.Perf.level < 3 and api.brain.cfg.learnLive == true, api.Perf.level)
  api.Settings.AutoPerf = false
  local lv = api.Perf.level
  api.PerfGovern(10, 20)
  check("automatic speed can be switched off", api.Perf.level == lv)
  api.Settings.AutoPerf = true
  check("the menu shows the speed mode", E["Speed mode"] ~= nil and E["Automatic speed"] ~= nil and string.find(api.PerfText(), "decisions a second", 1, true) ~= nil)
  check("diagnostics show the speed", string.find(api.Diagnostics(), "speed: Mode:", 1, true) ~= nil)
  RunFrames(15)
  E["Live learning (neural network)"]:Set(false)
  check("live learning switches off from the menu", api.brain.cfg.learnLive == false)
  E["Live learning (neural network)"]:Set(true)
end

-- TARGET LOCK: pick one player and it fights only them, even with someone else closer
do
  api.SetFriend("Rival", false)
  MyRoot.Position = Vector3.new(0, 3, 0)
  enemyRoot.CFrame = CFrame.lookAt(Vector3.new(0, 3, -25), MyRoot.Position)
  local oc, oroot = NewCharacter("Other", Vector3.new(6, 3, 0))
  Live:Add(oc)
  local other = NewInstance("Player", "Other")
  other.Character = oc
  table.insert(PlayerList, other)
  check("panel has a lock button", api.Panel.buttons.Lock ~= nil)
  api.SetEnabled(true)
  api.SetFightMode(true)
  E["Lock onto player"].Callback("Rival")
  check("picking a player locks onto them", api.Settings.TargetMode == "Selected Player" and api.Settings.SelectedPlayer == "Rival",
    api.Settings.TargetMode)
  RunFrames(40, function()
    enemyRoot.CFrame = CFrame.lookAt(Vector3.new(0, 3, -25), MyRoot.Position)
  end)
  check("locked: targets the chosen player, not the closer one",
    api.State.targetModel ~= nil and api.State.targetModel.Name == "Rival", api.State.targetModel and api.State.targetModel.Name)
  check("lock button shows who", string.find(api.Panel.buttons.Lock.Text, "Rival", 1, true) ~= nil, api.Panel.buttons.Lock.Text)
  api.Panel.buttons.Lock.Activated:Fire()       -- tap = unlock
  check("unlock: back to nearest player", api.Settings.TargetMode == "Nearest Player" and api.Settings.SelectedPlayer == nil,
    api.Settings.TargetMode)
  RunFrames(30)
  api.Panel.buttons.Lock.Activated:Fire()       -- tap = lock onto the current target
  check("lock button locks onto the current target", api.Settings.TargetMode == "Selected Player"
    and api.Settings.SelectedPlayer ~= nil, tostring(api.Settings.SelectedPlayer))
  check("lock key bound", E["Lock key"] ~= nil and E["Lock onto player"] ~= nil)
  api.Panel.buttons.Lock.Activated:Fire()
  oc.Parent = nil
end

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
