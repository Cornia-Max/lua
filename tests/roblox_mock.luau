--[[ Minimal Roblox mock for running UndyingHeroAI.lua on the Luau CLI.
     tests/run_luau.sh concatenates: this file + UndyingHeroAI.lua + roblox_mock_steps.luau
     Only what the script touches is mocked. ]]

MockTime = 1000
local realOs = os
os = setmetatable({ clock = function() return MockTime end }, { __index = realOs })

-------------------------------------------------------------------- signals
local function Signal()
  local s = { handlers = {} }
  function s:Connect(fn)
    local c = { Connected = true }
    local entry = { fn = fn, conn = c }
    table.insert(self.handlers, entry)
    function c:Disconnect() c.Connected = false end
    return c
  end
  function s:Fire(...)
    for _, e in ipairs(self.handlers) do
      if e.conn.Connected then e.fn(...) end
    end
  end
  function s:Count()
    local n = 0
    for _, e in ipairs(self.handlers) do if e.conn.Connected then n = n + 1 end end
    return n
  end
  return s
end

-------------------------------------------------------------------- Vector3
Vector3 = {}
local V3 = {}
V3.__index = function(v, k)
  if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
  if k == "Unit" then
    local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
    if m == 0 then return Vector3.new(0, 0, 0) end
    return Vector3.new(v.X / m, v.Y / m, v.Z / m)
  end
  if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
  return nil
end
V3.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b)
  if type(a) == "number" then return Vector3.new(b.X * a, b.Y * a, b.Z * a) end
  if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
  return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
V3.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function Vector3.new(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3) end

-------------------------------------------------------------------- CFrame
CFrame = {}
local CF = {}
CF.__index = function(c, k)
  if k == "LookVector" then return c._look end
  if k == "RightVector" then return Vector3.new(-c._look.Z, 0, c._look.X) end
  if k == "Lerp" then
    return function(a, b, t)
      local p = a.Position + (b.Position - a.Position) * t
      local l = a._look + (b._look - a._look) * t
      if l.Magnitude < 1e-6 then l = b._look end
      return CFrame.fromLook(p, l.Unit)
    end
  end
  return nil
end
function CFrame.fromLook(p, look) return setmetatable({ Position = p, _look = look }, CF) end
function CFrame.new(p) return CFrame.fromLook(p or Vector3.new(), Vector3.new(0, 0, -1)) end
function CFrame.lookAt(a, b)
  local d = b - a
  if d.Magnitude < 1e-6 then return CFrame.new(a) end
  return CFrame.fromLook(a, d.Unit)
end

-------------------------------------------------------------------- misc types
Color3 = { fromRGB = function(r, g, b) return { R = r, G = g, B = b } end }
UDim2 = {}
function UDim2.new(xs, xo, ys, yo) return { X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } } end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end
Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
UDim = { new = function(s, o) return { s = s, o = o } end }
RaycastParams = { new = function() return {} end }
OverlapParams = { new = function() return {} end }

local ENUM_VALUES = { RenderPriority = { First = 0, Input = 100, Camera = 200, Character = 300, Last = 2000 } }
local function makeEnumType(name)
  return setmetatable({}, { __index = function(t, k)
    local item = { Name = k, EnumType = name, Value = (ENUM_VALUES[name] and ENUM_VALUES[name][k]) or 2000 }
    rawset(t, k, item)
    return item
  end })
end
Enum = setmetatable({}, { __index = function(t, k)
  local e = makeEnumType(k)
  rawset(t, k, e)
  return e
end })

-------------------------------------------------------------------- task scheduler
local Scheduled = {}
task = {
  delay = function(t, fn, ...)
    local args = { ... }
    table.insert(Scheduled, { at = MockTime + (t or 0), fn = fn, args = args })
  end,
  spawn = function(fn, ...) fn(...) end,
  defer = function(fn, ...)
    local args = { ... }
    table.insert(Scheduled, { at = MockTime, fn = fn, args = args })
  end,
  wait = function(t) return t or 0 end,
}
function RunScheduled()
  local again = true
  while again do
    again = false
    for i = #Scheduled, 1, -1 do
      local s = Scheduled[i]
      if s.at <= MockTime then
        table.remove(Scheduled, i)
        s.fn(table.unpack(s.args))
        again = true
      end
    end
  end
end

-------------------------------------------------------------------- instances
local Instance_ = {}
local EVENT_NAMES = { Activated = true, MouseButton1Click = true, InputBegan = true, InputChanged = true,
  InputEnded = true, AncestryChanged = true, Changed = true, Destroying = true }
local InstanceMeta = {}
InstanceMeta.__index = function(self, k)
  if k == "Parent" then return rawget(self, "_parent") end
  local m = Instance_[k]
  if m ~= nil then return m end
  if EVENT_NAMES[k] then
    local sig = Signal()
    rawset(self, k, sig)
    return sig
  end
  return nil
end
InstanceMeta.__newindex = function(self, k, v)
  if k == "Parent" then
    local old = rawget(self, "_parent")
    if old == v then return end
    if old and rawget(old, "_children") then
      for i, c in ipairs(old._children) do if c == self then table.remove(old._children, i) break end end
    end
    rawset(self, "_parent", v)
    if v and rawget(v, "_children") then table.insert(v._children, self) end
    return
  end
  rawset(self, k, v)
end
function NewInstance(className, name)
  local o = setmetatable({ ClassName = className, Name = name or className, _children = {}, _attrs = {} }, InstanceMeta)
  return o
end
function Instance_:FindFirstChild(n)
  for _, c in ipairs(self._children) do if c.Name == n then return c end end
  return nil
end
function Instance_:FindFirstChildOfClass(cls)
  for _, c in ipairs(self._children) do if c.ClassName == cls then return c end end
  return nil
end
function Instance_:GetChildren() return { table.unpack(self._children) } end
function Instance_:GetDescendants()
  local out = {}
  local function walk(o) for _, c in ipairs(o._children) do out[#out + 1] = c; walk(c) end end
  walk(self)
  return out
end
function Instance_:WaitForChild(n) return self:FindFirstChild(n) end
function Instance_:FindFirstChildWhichIsA(cls, recursive)
  for _, c in ipairs(recursive and self:GetDescendants() or self._children) do if c:IsA(cls) then return c end end
  return nil
end
function Instance_:GetPropertyChangedSignal() return Signal() end
function Instance_:IsA(cls)
  if cls == "BasePart" then return self.ClassName == "Part" end
  if cls == "GuiButton" then return self.ClassName == "TextButton" or self.ClassName == "ImageButton" end
  if cls == "ValueBase" then return self.ClassName == "BoolValue" end
  return self.ClassName == cls
end
function Instance_:GetAttribute(n) return self._attrs[n] end
function Instance_:SetAttribute(n, v) self._attrs[n] = v end
function Instance_:Destroy()
  rawset(self, "Destroyed", true)
  if rawget(self, "_parent") ~= nil then self.Parent = nil end
end
function Instance_:Add(child) table.insert(self._children, child); rawset(child, "_parent", self); return child end

Instance = { new = function(cls) return NewInstance(cls) end }

-- A part whose Position follows its CFrame.
function NewPart(name, pos)
  local p = NewInstance("Part", name)
  local cf = CFrame.new(pos)
  local vel = Vector3.new(0, 0, 0)
  local inst = setmetatable({}, {
    __index = function(self, k)
      if k == "Parent" then return rawget(self, "_parent") end
      if k == "Position" then return cf.Position end
      if k == "CFrame" then return cf end
      if k == "AssemblyLinearVelocity" then return vel end
      if k == "Size" then return rawget(p, "Size") or Vector3.new(2, 2, 1) end
      local v = rawget(p, k)
      if v ~= nil then return v end
      return Instance_[k]
    end,
    __newindex = function(self, k, v)
      if k == "Parent" then
        -- re-parent for real, so a removed effect is gone from its folder
        local old = rawget(self, "_parent")
        if old and rawget(old, "_children") then
          for i, c in ipairs(old._children) do if c == self then table.remove(old._children, i) break end end
        end
        rawset(self, "_parent", v)
        if v and rawget(v, "_children") then table.insert(v._children, self) end
      elseif k == "CFrame" then cf = v
      elseif k == "Position" then cf = CFrame.fromLook(v, cf.LookVector)
      elseif k == "AssemblyLinearVelocity" then vel = v
      else rawset(p, k, v) end
    end,
  })
  return inst
end

function NewCharacter(name, pos)
  local model = NewInstance("Model", name)
  local root = NewPart("HumanoidRootPart", pos)
  model:Add(root)
  local head = NewPart("Head", pos + Vector3.new(0, 1.5, 0))
  model:Add(head)
  local hum = NewInstance("Humanoid", "Humanoid")
  hum.Health, hum.MaxHealth, hum.WalkSpeed, hum.AutoRotate, hum.PlatformStand, hum.Jump = 100, 100, 16, true, false, false
  hum.MoveLog = {}
  function hum:Move(dir) self.LastMove = dir; table.insert(self.MoveLog, dir) end
  function hum:GetState() return Enum.HumanoidStateType.Running end
  local animator = NewInstance("Animator", "Animator")
  animator.AnimationPlayed = Signal()
  hum:Add(animator)
  model:Add(hum)
  return model, root, hum, animator
end

function NewTrack(id, length, priority, looped)
  return { Animation = { AnimationId = id }, Length = length, Priority = priority or Enum.AnimationPriority.Action,
           Looped = looped or false, Stopped = Signal() }
end

-------------------------------------------------------------------- world + services
Live = NewInstance("Folder", "Live")
local Workspace_ = NewInstance("Workspace", "Workspace")
Workspace_:Add(Live)
Workspace_.CurrentCamera = { CFrame = CFrame.lookAt(Vector3.new(0, 8, 12), Vector3.new(0, 3, 0)),
                             ViewportSize = { X = 1280, Y = 720 }, CameraType = Enum.CameraType.Custom }
function Workspace_:Raycast() return nil end
MockLooseParts = {}   -- what GetPartBoundsInRadius finds (tests put thrown props here)
function Workspace_:GetPartBoundsInRadius() return { table.unpack(MockLooseParts) } end
workspace = Workspace_

MyChar, MyRoot, MyHum = NewCharacter("Me", Vector3.new(0, 3, 0))
Live:Add(MyChar)

local PlayerModule = NewInstance("ModuleScript", "PlayerModule")
ControlsState = { enabled = true }
PlayerModule.__module = { GetControls = function()
  return { Enable = function() ControlsState.enabled = true end, Disable = function() ControlsState.enabled = false end }
end }
local PlayerScripts = NewInstance("Folder", "PlayerScripts")
PlayerScripts:Add(PlayerModule)

LocalPlayer = NewInstance("Player", "Me")
LocalPlayer.Character = MyChar
LocalPlayer.CharacterAdded = Signal()
LocalPlayer:Add(PlayerScripts)
MockPlayerGui = NewInstance("PlayerGui", "PlayerGui")
MockGuiAt = nil   -- tests can set function(x, y) -> { gui objects }
function MockPlayerGui:GetGuiObjectsAtPosition(x, y)
  if MockGuiAt then return MockGuiAt(x, y) end
  return {}
end
LocalPlayer:Add(MockPlayerGui)
function LocalPlayer:GetNetworkPing() return 0.08 end

PlayerList = { LocalPlayer }
local Players_ = { LocalPlayer = LocalPlayer, PlayerAdded = Signal(), PlayerRemoving = Signal() }
function Players_:GetPlayers() return { table.unpack(PlayerList) } end
function Players_:FindFirstChild(n)
  for _, p in ipairs(PlayerList) do if p.Name == n then return p end end
  return nil
end
function Players_:GetPlayerFromCharacter(m)
  for _, p in ipairs(PlayerList) do if p.Character == m then return p end end
  return nil
end

local RenderBinds = {}
local RunService_ = { Heartbeat = Signal(), RenderStepped = Signal() }
local heartbeatConnect = RunService_.Heartbeat.Connect
RunService_.Heartbeat.Connect = function(self, fn)
  if MockFailHeartbeat then error("mock: Heartbeat unavailable") end
  return heartbeatConnect(self, fn)
end
function RunService_:BindToRenderStep(name, prio, fn) RenderBinds[name] = { prio = prio, fn = fn } end
function RunService_:UnbindFromRenderStep(name) RenderBinds[name] = nil end
MockRunService = RunService_
MockRenderBinds = RenderBinds

local UIS = { InputBegan = Signal(), InputChanged = Signal(), InputEnded = Signal(),
  TouchEnabled = MockTouch == true, KeyboardEnabled = MockTouch ~= true }
MockUIS = UIS
function UIS:GetFocusedTextBox() return nil end

VIMLog = {}
local VIM_ = {}
-- MockTSB = true: answer inputs the way the real game does. An M1 plays a long
-- Action-priority animation (longer than the gap between swings), a move key
-- plays a longer one.
MockTSB = MockTSB or false
local MOVE_KEYS = { One = true, Two = true, Three = true, Four = true, G = true }
function VIM_:SendKeyEvent(down, key)
  table.insert(VIMLog, { t = MockTime, kind = "key", down = down, key = key.Name })
  if down and MockTSB and MOVE_KEYS[key.Name] and MyChar then
    pcall(function()
      local hum = MyChar:FindFirstChildOfClass("Humanoid")
      local an = hum and hum:FindFirstChildOfClass("Animator")
      if an then an.AnimationPlayed:Fire(NewTrack("rbxassetid://5550002", 1.2)) end
    end)
  end
end
-- the game answers a click with a punch on our character: an animation (one
-- the script can't name) and, like TSB, an "M1ing" marker on the character for
-- a moment (what the M1 watchdog looks for). MockM1Animates = false plays a
-- game that ignores clicks; MockM1Delay = seconds before the punch shows (lag).
MockM1Animates = true
MockM1Delay = MockM1Delay or 0
local function punchAnim()
  if not (MockM1Animates and MyChar) then return end
  local char = MyChar
  local function show()
    pcall(function()
      local hum = char:FindFirstChildOfClass("Humanoid")
      local an = hum and hum:FindFirstChildOfClass("Animator")
      if an and MockTSB then an.AnimationPlayed:Fire(NewTrack("rbxassetid://5550001", 0.9))
      elseif an then an.AnimationPlayed:Fire(NewTrack("rbxassetid://5550001", 0.3, Enum.AnimationPriority.Movement)) end
      local mk = NewInstance("Folder", "M1ing")
      char:Add(mk)
      task.delay(0.25, function() mk.Parent = nil end)
    end)
  end
  if MockM1Delay > 0 then task.delay(MockM1Delay, show) else show() end
end
function VIM_:SendMouseButtonEvent(x, y, b, down)
  table.insert(VIMLog, { t = MockTime, kind = "mouse", down = down, x = x, y = y })
  if down then punchAnim() end
end
function VIM_:SendTouchEvent(id, state, x, y)
  table.insert(VIMLog, { t = MockTime, kind = "touch", down = state == 0, x = x, y = y })
  if state == 0 then punchAnim() end
end

-- JSON as a round trip: encoding gives a text that decodes back to a copy of
-- what went in (the text itself isn't real JSON). A text that was cut short,
-- or that this mock never produced, fails to decode, as broken JSON would.
local Http = {}
local jsonStore, jsonN = {}, 0
local function jsonCopy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = jsonCopy(x) end
  return out
end
function Http:JSONEncode(t)
  jsonN = jsonN + 1
  local text = "{json#" .. jsonN .. string.rep(" ", 300) .. "}"
  jsonStore[text] = jsonCopy(t)
  return text
end
function Http:JSONDecode(text)
  local v = jsonStore[text]
  if v == nil then error("mock: can't parse JSON") end
  return jsonCopy(v)
end
local Stats_ = { Network = { ServerStatsItem = { ["Data Ping"] = { GetValue = function() return 80 end } } } }
local StarterGui_ = {}
function StarterGui_:SetCore() end

local GuiService_ = {}
function GuiService_:GetGuiInset() return Vector2.new(0, 36), Vector2.new(0, 0) end
local Services = { Players = Players_, RunService = RunService_, UserInputService = UIS, HttpService = Http,
  StarterGui = StarterGui_, VirtualInputManager = VIM_, Stats = Stats_, Workspace = Workspace_, GuiService = GuiService_ }
game = { Loaded = Signal() }
function game:GetService(n) return Services[n] or error("no service " .. n) end
function game:IsLoaded() return true end
MockHttpLog = {}
function game:HttpGet(url)
  table.insert(MockHttpLog, url)
  if MockWindUIFail then return "404: Not Found" end
  return "WINDUI_MOCK:" .. url .. string.rep(" ", 2000)
end

-------------------------------------------------------------------- WindUI mock
MockWindUI = { elements = {}, tabs = {}, notifications = {}, window = nil }
local function element(kind, cfg)
  local e = { Kind = kind, Config = cfg, Value = cfg.Value, Callback = cfg.Callback, Desc = cfg.Desc }
  function e:Set(v) self.Value = v; if self.Callback then self.Callback(v) end end
  function e:SetDesc(d) self.Desc = d end
  function e:SetTitle(t) self.Config.Title = t end
  -- A dropdown like the real WindUI's (1.6.66): Refresh ends by calling the
  -- Callback with the value the dropdown holds, Select sets the value and
  -- refreshes, and building it refreshes once.
  function e:Refresh(vals)
    self.Config.Values = vals
    if kind == "Dropdown" and self.Callback then self.Callback(self.Value) end
  end
  function e:Select(v) self.Value = v; self:Refresh(self.Config.Values) end
  MockWindUI.elements[cfg.Title or kind] = e
  if kind == "Dropdown" and e.Callback then e.Callback(e.Value) end
  return e
end
local function makeTab(cfg)
  local tab = { Title = cfg.Title }
  for _, k in ipairs({ "Toggle", "Slider", "Dropdown", "Button", "Keybind", "Paragraph", "Section", "Input" }) do
    tab[k] = function(_, c) return element(k, c or {}) end
  end
  table.insert(MockWindUI.tabs, tab)
  return tab
end
function MockWindUI:CreateWindow(cfg)
  local w = { Config = cfg, Destroyed = false }
  function w:Tab(c) return makeTab(c) end
  function w:SetToggleKey(k) self.ToggleKey = k end
  function w:EditOpenButton() end
  function w:SelectTab() end
  function w:Toggle() self.Closed = not self.Closed end
  function w:Close() self.Closed = true; return self end
  function w:Open() if not self.Destroyed then self.Closed = false end end
  function w:Destroy() self.Destroyed = true end
  -- the X on WindUI's top bar: it calls the window's Destroy (looked up when
  -- pressed), which in the real library removes the whole menu for good
  function w:PressTopbarClose() self:Destroy() end
  MockWindUI.window = w
  return w
end
function MockWindUI:Notify(n) table.insert(self.notifications, n) end

local realLoadstring = loadstring
loadstring = function(src, ...)
  if type(src) == "string" and string.sub(src, 1, 12) == "WINDUI_MOCK:" then
    return function() return MockWindUI end
  end
  return realLoadstring(src, ...)
end

local realRequire = require
require = function(x)
  if type(x) == "table" and x.__module then
    if MockRequireFails then error("mock: cannot require this module") end
    return x.__module
  end
  return realRequire(x)
end

MockGenv = {}
getgenv = function() return MockGenv end
Clipboard = nil
setclipboard = function(s) Clipboard = s end
warn = function(...) print("WARN", ...) end

-- advance the mock world by n frames of 1/60 s
function RunFrames(n, perFrame)
  for _ = 1, n do
    MockTime = MockTime + 1 / 60
    if perFrame then perFrame() end
    RunService_.Heartbeat:Fire(1 / 60)
    local binds = {}
    for _, b in pairs(RenderBinds) do binds[#binds + 1] = b end
    table.sort(binds, function(a, b) return a.prio < b.prio end)
    for _, b in ipairs(binds) do b.fn(1 / 60) end
    RunScheduled()
  end
end

-- A default control script that can't be paused: it zeroes the movement every
-- frame at Input priority, before the AI's own movement step.
if MockControlsFight then
  RunService_:BindToRenderStep("MockControlScript", 100, function() MyHum:Move(Vector3.new(0, 0, 0)) end)
end

-- Everything below this line is UndyingHeroAI.lua, then the test steps.
