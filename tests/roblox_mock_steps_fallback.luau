-- Fallback run: WindUI can't be downloaded, the device is a phone (no keyboard),
-- and the default controls module can't be paused (require fails and a fake
-- control script zeroes the movement every frame).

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
check("script registered without WindUI", api ~= nil)
check("no WindUI window", MockWindUI.window == nil)
check("tried both WindUI sources", #MockHttpLog == 2, #MockHttpLog)
check("loading box removed", MockPlayerGui:FindFirstChild("UndyingHeroAI_Boot") == nil)
local P = api.Panel
check("panel built", P ~= nil)
check("panel visible", P.visible == true)
check("full panel (it is the whole menu now)", P.full == true)
for _, k in ipairs({ "AI", "Fight", "Friend", "Target", "CamLock", "Player", "AddFriend", "RemoveFriend" }) do
  check("button " .. k, P.buttons[k] ~= nil)
end
check("no menu button without WindUI", P.buttons.Menu == nil)
check("diagnostics explain the menu", string.find(api.Diagnostics(), "on-screen buttons", 1, true) ~= nil, api.Diagnostics())
check("AI button starts OFF", string.find(P.buttons.AI.Text, "AI: OFF", 1, true) == 1, P.buttons.AI.Text)

local enemyChar, enemyRoot = NewCharacter("Rival", Vector3.new(0, 3, -30))
Live:Add(enemyChar)
local rival = NewInstance("Player", "Rival")
rival.Character = enemyChar
table.insert(PlayerList, rival)
api.brain:configure({ reactChance = 1 })

local function world()
  local mv = MyHum.LastMove
  if mv and mv.Magnitude > 0.01 then
    MyRoot.Position = MyRoot.Position + mv.Unit * (16 / 60)
  end
end

P.buttons.AI.Activated:Fire()
check("AI button turns it on", api.State.enabled == true)
check("AI button shows ON", string.find(P.buttons.AI.Text, "AI: ON", 1, true) == 1, P.buttons.AI.Text)
check("controls module unavailable", ControlsState.enabled == true)

local z0 = MyRoot.Position.Z
RunFrames(90, world)
check("walks to the enemy although the controls couldn't be paused", MyRoot.Position.Z < z0 - 3, MyRoot.Position.Z - z0)
check("enemy targeted", api.State.targetModel == enemyChar)

P.buttons.Player.Activated:Fire()
check("player picker", api.Settings.FriendPick == "Rival", api.Settings.FriendPick)
check("player button shows the name", P.buttons.Player.Text == "PLAYER: Rival", P.buttons.Player.Text)
P.buttons.AddFriend.Activated:Fire()
check("friend added from the panel", api.Settings.Friends.Rival == true)
RunFrames(30, world)
check("friend no longer targeted", api.State.targetModel ~= enemyChar)
check("status lists the friend", string.find(P.status.Text, "Rival", 1, true) ~= nil, P.status.Text)
P.buttons.RemoveFriend.Activated:Fire()
check("friend removed from the panel", api.Settings.Friends.Rival == nil)

local fight0, cam0 = api.brain.cfg.fightMode, api.brain.cfg.cameraLock
P.buttons.Target.Activated:Fire()
check("target button cycles the mode", api.Settings.TargetMode == "Selected Player", api.Settings.TargetMode)
P.buttons.Fight.Activated:Fire()
check("fight button", api.brain.cfg.fightMode == not fight0)
-- the camera button cycles Lock -> Natural -> Off -> Lock
P.buttons.CamLock.Activated:Fire()
check("camera button: natural mode keeps the camera under AI control", api.Settings.CameraMode == "Natural" and api.brain.cfg.cameraLock == true,
  api.Settings.CameraMode)
check("camera button shows the mode", string.find(P.buttons.CamLock.Text, "NATURAL", 1, true) ~= nil, P.buttons.CamLock.Text)
RunFrames(10)
P.buttons.CamLock.Activated:Fire()
check("camera button: off", api.Settings.CameraMode == "Off" and api.brain.cfg.cameraLock == false, api.Settings.CameraMode)
RunFrames(10)
P.buttons.CamLock.Activated:Fire()
check("camera button: back to lock", api.Settings.CameraMode == "Lock" and api.brain.cfg.cameraLock == cam0, api.Settings.CameraMode)

-- keys still work when a keyboard is plugged in
MockUIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.RightShift }, false)
check("RightShift hides the panel", P.visible == false)
MockUIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.RightShift }, false)
check("RightShift shows it again", P.visible == true)
RunFrames(30)
-- on a phone there's no keyboard, so a movement key can only be the AI's own
-- press: it must never be read as "you took control" (that switched it off)
check("AI is on", api.State.enabled == true)
for _, kc in ipairs({ "W", "A", "S", "D", "Space" }) do
  MockUIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode[kc] }, false)
end
check("phone: movement keys never switch the AI off", api.State.enabled == true)
MockUIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.P }, false)
check("P turns the AI off without WindUI", api.State.enabled == false)
check("AI button shows OFF", string.find(P.buttons.AI.Text, "AI: OFF", 1, true) == 1, P.buttons.AI.Text)

-- fold to one line and back
local fold = P.frame:FindFirstChild("Fold")
fold.Activated:Fire()
check("panel folds", P.collapsed == true and P.body.Visible == false)
fold.Activated:Fire()
check("panel unfolds", P.collapsed == false and P.body.Visible == true)

check("a phone starts on the phone speed level", api.Perf.level >= 1 and api.Settings.BrainHz <= 45, api.Perf.level)
check("no runtime errors", api.State.errors == 0, api.State.lastError)
api.Destroy()
check("panel removed", MockPlayerGui:FindFirstChild("UndyingHeroAI_Panel") == nil)
check("unregistered", MockGenv.UndyingHeroAI == nil)
check("heartbeat disconnected", MockRunService.Heartbeat:Count() == 0, MockRunService.Heartbeat:Count())
check("our render steps unbound", MockRenderBinds["UndyingHeroAI_Move"] == nil and MockRenderBinds["UndyingHeroAI_Camera"] == nil)

print(string.format("fallback smoke (no WindUI, phone): %d passed, %d failed", passed, failed))
if failed > 0 then error("fallback smoke test failed") end
