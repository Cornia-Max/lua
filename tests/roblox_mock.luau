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
UDim2 = { fromOffset = function(x, y) return { x = x, y = y } end, fromScale = function(x, y) return { sx = x, sy = y } end }
UDim = { new = function(s, o) return { s = s, o = o } end }
RaycastParams = { new = function() return {} end }

local function makeEnumType(name)
  return setmetatable({}, { __index = function(t, k)
    local item = { Name = k, EnumType = name, Value = 2000 }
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
Instance_.__index = Instance_
function NewInstance(className, name)
  local o = setmetatable({ ClassName = className, Name = name or className, _children = {}, _attrs = {} }, Instance_)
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
function Instance_:IsA(cls)
  if cls == "BasePart" then return self.ClassName == "Part" end
  if cls == "ValueBase" then return self.ClassName == "BoolValue" end
  return self.ClassName == cls
end
function Instance_:GetAttribute(n) return self._attrs[n] end
function Instance_:SetAttribute(n, v) self._attrs[n] = v end
function Instance_:Destroy() self.Destroyed = true end
function Instance_:Add(child) table.insert(self._children, child); rawset(child, "Parent", self); return child end

Instance = { new = function(cls) return NewInstance(cls) end }

-- A part whose Position follows its CFrame.
function NewPart(name, pos)
  local p = NewInstance("Part", name)
  local cf = CFrame.new(pos)
  local vel = Vector3.new(0, 0, 0)
  local mt = getmetatable(p)
  local inst = setmetatable({}, {
    __index = function(_, k)
      if k == "Position" then return cf.Position end
      if k == "CFrame" then return cf end
      if k == "AssemblyLinearVelocity" then return vel end
      if k == "Size" then return Vector3.new(2, 2, 1) end
      local v = rawget(p, k)
      if v ~= nil then return v end
      return mt[k]
    end,
    __newindex = function(_, k, v)
      if k == "CFrame" then cf = v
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
function RunService_:BindToRenderStep(name, prio, fn) RenderBinds[name] = fn end
function RunService_:UnbindFromRenderStep(name) RenderBinds[name] = nil end
MockRunService = RunService_
MockRenderBinds = RenderBinds

local UIS = { InputBegan = Signal() }
function UIS:GetFocusedTextBox() return nil end

VIMLog = {}
local VIM_ = {}
function VIM_:SendKeyEvent(down, key) table.insert(VIMLog, { t = MockTime, kind = "key", down = down, key = key.Name }) end
function VIM_:SendMouseButtonEvent(x, y, b, down) table.insert(VIMLog, { t = MockTime, kind = "mouse", down = down }) end

local Http = {}
function Http:JSONEncode(t) return "{json}" end
local Stats_ = { Network = { ServerStatsItem = { ["Data Ping"] = { GetValue = function() return 80 end } } } }
local StarterGui_ = {}
function StarterGui_:SetCore() end

local Services = { Players = Players_, RunService = RunService_, UserInputService = UIS, HttpService = Http,
  StarterGui = StarterGui_, VirtualInputManager = VIM_, Stats = Stats_, Workspace = Workspace_ }
game = {}
function game:GetService(n) return Services[n] or error("no service " .. n) end
function game:HttpGet(url) return "WINDUI_MOCK:" .. url end

-------------------------------------------------------------------- WindUI mock
MockWindUI = { elements = {}, tabs = {}, notifications = {}, window = nil }
local function element(kind, cfg)
  local e = { Kind = kind, Config = cfg, Value = cfg.Value, Callback = cfg.Callback, Desc = cfg.Desc }
  function e:Set(v) self.Value = v; if self.Callback then self.Callback(v) end end
  function e:SetDesc(d) self.Desc = d end
  function e:SetTitle(t) self.Config.Title = t end
  function e:Refresh(vals) self.Config.Values = vals end
  function e:Select(v) self.Value = v end
  MockWindUI.elements[cfg.Title or kind] = e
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
  function w:Destroy() self.Destroyed = true end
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
  if type(x) == "table" and x.__module then return x.__module end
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
    for _, fn in pairs(RenderBinds) do fn(1 / 60) end
    RunScheduled()
  end
end

-- Everything below this line is UndyingHeroAI.lua, then the test steps.
