-- The Roblox half in the mock: does it read the game's names and press block?
local passed, failed = 0, 0
local function check(n, c, x) if c then passed = passed + 1 else failed = failed + 1; print("FAIL " .. n .. (x ~= nil and ("  -> " .. tostring(x)) or "")) end end
local api = MockGenv.BladeBallAI
local E = MockWindUI.elements
check("it starts switched off", api ~= nil and api.State.on == false)
check("the WindUI menu is there", MockWindUI.window ~= nil and E["Auto block"] ~= nil and E["Status"] ~= nil and E["Press with"] ~= nil)
local function presses(from) local n = 0 for i = from + 1, #VIMLog do local e = VIMLog[i] if e.down and e.kind == "key" and e.key == "F" then n = n + 1 end end return n end
local Balls, Alive = NewInstance("Folder", "Balls"), NewInstance("Folder", "Alive")
workspace:Add(Balls); workspace:Add(Alive)
local foe, foeRoot = NewCharacter("Rival", Vector3.new(0, 3, -80))
Alive:Add(MyChar); Alive:Add(foe)
Alive:Add((NewCharacter("Third", Vector3.new(90, 3, 0))))
local function newBall(name, real, target, pos, vel)
  local b = NewPart(name, pos)
  b:SetAttribute("realBall", real)
  b:SetAttribute("target", target)
  local z = NewInstance("LinearVelocity", "zoomies")
  z.VectorVelocity = vel
  b:Add(z); Balls:Add(b)
  return b, z
end
local me = LocalPlayer.Name
MyRoot.Position = Vector3.new(0, 3, 0)
local b, z = newBall("Ball", true, me, Vector3.new(0, 3, -200), Vector3.new(0, 0, 150))
-- a decoy right on top of us: not a real ball
newBall("Fake", false, me, Vector3.new(0, 3, -8), Vector3.new(0, 0, 150))
local from, at = #VIMLog, nil
RunFrames(20)
check("off: it presses nothing", presses(from) == 0)
E["Auto block"]:Set(true)
check("the menu switches it on", api.State.on == true)
for f = 1, 120 do
  RunFrames(1, function() b.Position = b.Position + Vector3.new(0, 0, 150 / 60) end)
  if presses(from) > 0 then at = (0 - b.Position.Z - 4.5) / 150 break end
end
check("it presses F for the real ball, not the decoy", at ~= nil)
check("in time: ping (80 ms) and the margin before the touch", at and at > 0.2 and at < 0.32, at)
RunFrames(4, function() b.Position = b.Position + Vector3.new(0, 0, 2.5) end)
check("one press for one ball", presses(from) == 1, presses(from))
-- the block landed: the ball goes to someone else
b:SetAttribute("target", "Rival"); z.VectorVelocity = Vector3.new(0, 0, -160)
from = #VIMLog
RunFrames(40, function() if b.Position.Z > -80 then b.Position = b.Position + Vector3.new(0, 0, -160 / 60) end end)
check("nothing pressed while it is on someone else", presses(from) == 0, presses(from))
check("the ball left us after a press: counted as a block", api.core.stats.blocks == 1, api.core.stats.blocks)
-- off: hands off
api.SetOn(false)
check("the menu's switch follows", E["Auto block"].Value == false)
b:SetAttribute("target", me); b.Position = Vector3.new(0, 3, -60); z.VectorVelocity = Vector3.new(0, 0, 150)
from = #VIMLog
RunFrames(24, function() b.Position = b.Position + Vector3.new(0, 0, 2.5) end)
check("switched off it presses nothing", presses(from) == 0, presses(from))
api.SetOn(true)
-- broken objects in the folder don't blind it
Balls:Add(NewInstance("Folder", "Junk")); Balls:Add(NewInstance("Model", "Junk2"))
b.Position = Vector3.new(0, 3, -120)
from = #VIMLog
RunFrames(50, function() b.Position = b.Position + Vector3.new(0, 0, 2.5) end)
check("junk among the balls doesn't stop it", presses(from) >= 1, presses(from))
-- no target name on the ball: the glow decides
b:SetAttribute("target", nil); b.Position = Vector3.new(0, 3, -120)
MyChar:Add(NewInstance("Highlight", "Highlight"))
api.core:reset(); from = #VIMLog
RunFrames(50, function() b.Position = b.Position + Vector3.new(0, 0, 2.5) end)
check("no name on the ball: goes by the glow on our character", presses(from) >= 1, presses(from))
local m0 = api.Core.DEFAULTS.margin
E["Timing (ms)"]:Set(20)
check("the timing slider moves the press", math.abs(api.core.cfg.margin - m0 - 0.02) < 1e-9)
E["Timing (ms)"]:Set(0)
-- the other way to press: a tap on the game's own block button
local bar, btn = NewInstance("ScreenGui", "Hotbar"), NewInstance("Frame", "Block")
btn.AbsolutePosition, btn.AbsoluteSize = Vector2.new(600, 300), Vector2.new(60, 60)
bar:Add(btn); LocalPlayer:FindFirstChildOfClass("PlayerGui"):Add(bar)
E["Press with"]:Select("Tap the block button")
from = #VIMLog
E["Test: press block once"].Callback()
local tap = VIMLog[from + 1]
check("it can tap the block button instead", tap ~= nil and tap.kind == "touch" and tap.x == 630 and tap.y == 366, tap and (tostring(tap.kind) .. " " .. tostring(tap.x) .. "," .. tostring(tap.y)))
btn.Parent = nil; bar.Parent = nil
E["Press with"]:Select("F key")
-- the X hides the menu, it doesn't remove it
MockWindUI.window:PressTopbarClose()
check("the menu's X only hides it", MockWindUI.window.Destroyed == false and MockWindUI.window.Closed == true)
check("it never fired the game's events or remotes", ButtonFires == 0 and RemoteUses == 0, ButtonFires .. "/" .. RemoteUses)
-- nothing odd in the numbers may ever throw
local core = api.Core.new()
local odd = { 0, 1e9, -1e9, 0/0, math.huge, 5 }
local ok, okErr = pcall(function() for i = 1, 4000 do local function o() return odd[(i * 7 + math.random(1, 6)) % 6 + 1] end
  core:update({ t = i / 60, dt = o(), ping = o(), alive = i % 5, me = { x = o(), y = 3, z = 0, vx = o() }, balls = { { id = i % 3, x = o(), y = o(), z = o(), vx = o(), vy = o(), vz = o(), target = ({ "me", "A" })[i % 3 + 1], tx = o(), ty = 3, tz = 3 } } }) end end)
check("odd numbers never throw", ok, okErr)
api.Destroy()
from = #VIMLog
RunFrames(50)
check("destroyed: gone and silent", MockGenv.BladeBallAI == nil and presses(from) == 0 and MockWindUI.window.Destroyed == true)
print(string.format("roblox half: %d passed, %d failed", passed, failed))
if failed > 0 then error("failed") end
