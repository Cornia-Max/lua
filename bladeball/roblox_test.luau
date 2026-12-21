-- The Roblox half in the mock: does it read the game's names and press block?
local passed, failed = 0, 0
local function check(n, c, x) if c then passed = passed + 1 else failed = failed + 1; print("FAIL " .. n .. (x ~= nil and ("  -> " .. tostring(x)) or "")) end end
local api = MockGenv.BladeBallAI
check("it started", api ~= nil and api.State.on == true)
check("the panel is there", api.ui.on ~= nil and api.ui.on.Text == "AUTO BLOCK: ON", api.ui.on and api.ui.on.Text)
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
for f = 1, 120 do
  RunFrames(1, function() b.Position = b.Position + Vector3.new(0, 0, 150 / 60) end)
  if presses(from) > 0 then at = (0 - b.Position.Z - 4.5) / 150 break end
end
check("it presses F for the real ball, not the decoy", at ~= nil)
check("in time: ping (80 ms) and the margin before the touch", at and at > 0.2 and at < 0.32, at)
RunFrames(4, function() b.Position = b.Position + Vector3.new(0, 0, 2.5) end)
check("one press for one ball", presses(from) == 1, presses(from))
check("the block button's own event is fired with it", ButtonFires == 1, ButtonFires)
MockParrySuccess:Fire()
check("the game's ParrySuccess is counted as a block", api.core.stats.blocks == 1, api.core.stats.blocks)
-- the block landed: the ball goes to someone else
b:SetAttribute("target", "Rival"); z.VectorVelocity = Vector3.new(0, 0, -160)
from = #VIMLog
RunFrames(40, function() if b.Position.Z > -80 then b.Position = b.Position + Vector3.new(0, 0, -160 / 60) end end)
check("nothing pressed while it is on someone else", presses(from) == 0, presses(from))
-- off: hands off
api.SetOn(false)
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
local m0 = api.core.cfg.margin
api.SetTiming(0.02)
check("EARLIER moves the press 20 ms", math.abs(api.core.cfg.margin - m0 - 0.02) < 1e-9)
-- nothing odd in the numbers may ever throw
local core = api.Core.new()
local odd = { 0, 1e9, -1e9, 0/0, math.huge, 5 }
local ok, okErr = pcall(function() for i = 1, 4000 do local function o() return odd[(i * 7 + math.random(1, 6)) % 6 + 1] end
  core:update({ t = i / 60, dt = o(), ping = o(), alive = i % 5, me = { x = o(), y = 3, z = 0, vx = o() }, balls = { { id = i % 3, x = o(), y = o(), z = o(), vx = o(), vy = o(), vz = o(), target = ({ "me", "A" })[i % 3 + 1], tx = o(), ty = 3, tz = 3 } } }) end end)
check("odd numbers never throw", ok, okErr)
api.Destroy()
from = #VIMLog
RunFrames(50)
check("destroyed: gone and silent", MockGenv.BladeBallAI == nil and presses(from) == 0)
print(string.format("roblox half: %d passed, %d failed", passed, failed))
if failed > 0 then error("failed") end
