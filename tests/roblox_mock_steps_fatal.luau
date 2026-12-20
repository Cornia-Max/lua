-- Fatal run: start-up fails half way (Heartbeat can't be connected). The
-- script must say so on screen, offer the error for copying, and undo what it
-- had already built.

local passed, failed = 0, 0
local function check(name, cond, extra)
  if cond then
    passed = passed + 1
  else
    failed = failed + 1
    print("FAIL  " .. name .. (extra ~= nil and ("  -> " .. tostring(extra)) or ""))
  end
end

check("not registered after a failed start", MockGenv.UndyingHeroAI == nil)
local boot = MockPlayerGui:FindFirstChild("UndyingHeroAI_Boot")
check("error box shown", boot ~= nil)
local box = boot and boot:FindFirstChild("Box")
local label = box and box:FindFirstChild("Text")
local text = label and label.Text or ""
check("error box says it could not start", string.find(text, "could not start", 1, true) ~= nil, text)
check("error box shows the error", string.find(text, "Heartbeat unavailable", 1, true) ~= nil, text)
check("error box names the step", string.find(text, "Step: connecting", 1, true) ~= nil, text)

local copy = box and box:FindFirstChild("Copy")
check("copy button", copy ~= nil)
if copy then copy.Activated:Fire() end
check("copy puts the report on the clipboard", type(Clipboard) == "string"
  and string.find(Clipboard, "Heartbeat unavailable", 1, true) ~= nil
  and string.find(Clipboard, "executor:", 1, true) ~= nil, Clipboard)

check("half-built WindUI window removed", MockWindUI.window ~= nil and MockWindUI.window.Destroyed == true)
check("half-built panel removed", MockPlayerGui:FindFirstChild("UndyingHeroAI_Panel") == nil)
check("no heartbeat left", MockRunService.Heartbeat:Count() == 0, MockRunService.Heartbeat:Count())
check("no render steps left", next(MockRenderBinds) == nil)
check("no input listeners left", MockUIS.InputBegan:Count() == 0, MockUIS.InputBegan:Count())

local close = box and box:FindFirstChild("Close")
if close then close.Activated:Fire() end
check("close removes the box", MockPlayerGui:FindFirstChild("UndyingHeroAI_Boot") == nil)

print(string.format("fatal start-up smoke: %d passed, %d failed", passed, failed))
if failed > 0 then error("fatal start-up smoke test failed") end
