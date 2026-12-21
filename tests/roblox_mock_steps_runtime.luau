-- Runtime bugs, one case per run in the Roblox mock (chosen with MockCase;
-- tests/run_luau.sh runs them all). Every case starts from a freshly loaded
-- script, and every case fails on the build that had its bug.
--   lock      someone joins or leaves while a target lock is on: the lock holds
--   perf      the speed governor answers to the script's own cost, not to a slow game
--   stun      the AI is told when it is stunned
--   watchdog  only a punch counts as proof that a punch method works
--   lag       press-to-punch time is measured and handed to the brain
--   ult       an awakening press the game threw away is not believed
--   rate      it decides as often as the speed mode says
--   jump      one jump is one jump message
--   badmodel  a malformed character doesn't stop the frame; a step that keeps failing lets go
--   menu      punches held back by the open menu are not counted as thrown
--   training  Training.forget() forgets the network too; a failed save waits before it is tried again
--   backup    the training is copied to a backup at start, and comes back from it after a wipe or a bad file
--   sees      their character by the game's name for it; awakened only by the game's flag; the wall beside us
--   close     the X on the WindUI window hides the menu instead of removing it for good
--   blast     a blast moved by script is seen flying at us, from behind too; a new effect in front of a facing player is their shot
--   weights   a readable copy of the weights is written next to the training file

local passed, failed = 0, 0
local CASE = MockCase or "lock"
local function check(name, cond, extra)
  if cond then
    passed = passed + 1
  else
    failed = failed + 1
    print("FAIL  [" .. CASE .. "] " .. name .. (extra ~= nil and ("  -> " .. tostring(extra)) or ""))
  end
end

local api = MockGenv.UndyingHeroAI
local E = MockWindUI.elements
local PlayersService = game:GetService("Players")

local function now() return os.clock() - api.State.t0 end

local function addPlayer(name, pos)
  local c, r, h, an = NewCharacter(name, pos)
  Live:Add(c)
  local pl = NewInstance("Player", name)
  pl.Character = c
  table.insert(PlayerList, pl)
  return c, r, h, an, pl
end

local function removePlayer(pl)
  for i, p in ipairs(PlayerList) do
    if p == pl then table.remove(PlayerList, i) break end
  end
  if pl.Character then pl.Character.Parent = nil end
  PlayersService.PlayerRemoving:Fire(pl)
end

-- frames of any length (RunFrames is fixed at 1/60 s), with optional jitter
local seed = 12345
local function rnd()
  seed = (seed * 1103515245 + 12345) % 2147483648
  return seed / 2147483648
end
local function frames(count, fdt, perFrame, jitter)
  for _ = 1, count do
    local d = fdt + (rnd() - 0.5) * 2 * (jitter or 0)
    MockTime = MockTime + d
    if perFrame then perFrame() end
    MockRunService.Heartbeat:Fire(d)
    local binds = {}
    for _, b in pairs(MockRenderBinds) do binds[#binds + 1] = b end
    table.sort(binds, function(a, b) return a.prio < b.prio end)
    for _, b in ipairs(binds) do b.fn(d) end
    RunScheduled()
  end
end

-- every decision as the runtime made it: taps see the snapshot and the intent
-- (and may change the intent before the runtime acts on it)
local taps = {}
local tapped = function(self, snap, dt)
  local it = api.Brain.update(self, snap, dt)
  for _, fn in ipairs(taps) do fn(snap, it) end
  return it
end
api.brain.update = tapped

local function vimCount(from, pred)
  local n = 0
  for i = from + 1, #VIMLog do
    if pred(VIMLog[i]) then n = n + 1 end
  end
  return n
end
local function isClick(e) return e.down and (e.kind == "mouse" or e.kind == "touch") end

-- the test throws the punches itself, through what the AI's own punches go
-- through (Input.punch), so the brain's pace doesn't decide what is tested
local function punchFor(seconds, gap, perPunch, perFrame)
  local nextAt, sent = MockTime, 0
  RunFrames(math.floor(seconds * 60 + 0.5), function()
    if perFrame then perFrame() end
    if MockTime >= nextAt then
      nextAt = MockTime + gap
      if api.Input.punch() then sent = sent + 1 end
      if perPunch then perPunch() end
    end
  end)
  return sent
end

if CASE == "lock" then
  ----------------------------------------------------------------------------
  -- WindUI calls a dropdown's Callback at the end of every Refresh and Select
  -- with the value the dropdown holds (the mock does the same). A player
  -- joining refreshes the player lists: that must never count as a pick.
  local function has(list, name)
    for _, n in ipairs(list or {}) do if n == name then return true end end
    return false
  end
  addPlayer("Alice", Vector3.new(0, 3, -6))
  local _, _, _, _, bob = addPlayer("Bob", Vector3.new(14, 3, 10))
  local function hold() MyRoot.Position = Vector3.new(0, 3, 0) end
  local function locked() return api.Settings.TargetMode == "Selected Player" and api.Settings.SelectedPlayer or nil end
  -- earlier in the session someone was picked in Targets -> Selected player
  E["Selected player"].Value = "Bob"
  E["Selected player"].Callback("Bob")
  check("a pick in the Selected player list is taken", api.Settings.SelectedPlayer == "Bob", api.Settings.SelectedPlayer)
  E["AI Enabled"]:Set(true)
  E["Lock onto player"].Value = "Alice"
  E["Lock onto player"].Callback("Alice")
  RunFrames(60, hold)
  check("locked onto Alice", locked() == "Alice" and api.State.targetModel ~= nil and api.State.targetModel.Name == "Alice",
    tostring(locked()))
  -- someone joins the server
  local _, _, _, _, carol = addPlayer("Carol", Vector3.new(300, 3, 300))
  PlayersService.PlayerAdded:Fire(carol)
  RunFrames(60, hold)
  check("someone joining doesn't move or wipe the lock", locked() == "Alice",
    tostring(api.Settings.TargetMode) .. " / " .. tostring(api.Settings.SelectedPlayer))
  check("still fighting the locked player", api.State.targetModel ~= nil and api.State.targetModel.Name == "Alice",
    api.State.targetModel and api.State.targetModel.Name)
  check("the lock button still shows who", string.find(api.Panel.buttons.Lock.Text, "Alice", 1, true) ~= nil, api.Panel.buttons.Lock.Text)
  check("the player lists show the newcomer", has(E["Selected player"].Config.Values, "Carol")
    and has(E["Lock onto player"].Config.Values, "Carol") and has(E["Player"].Config.Values, "Carol"))
  -- someone else leaves
  removePlayer(bob)
  RunFrames(10, hold)
  check("someone else leaving doesn't move the lock", locked() == "Alice", tostring(api.Settings.SelectedPlayer))
  check("the lists drop who left", not has(E["Selected player"].Config.Values, "Bob"))
  -- the refresh buttons
  E["Refresh player list"].Callback()
  E["Refresh the player list"].Callback()
  check("the refresh buttons don't move the lock", locked() == "Alice", tostring(api.Settings.SelectedPlayer))
  -- the LOCK button: unlock, lock onto the current target, then someone joins
  api.Panel.buttons.Lock.Activated:Fire()
  check("unlocked from the panel", locked() == nil and api.Settings.SelectedPlayer == nil)
  RunFrames(30, hold)
  api.Panel.buttons.Lock.Activated:Fire()
  RunFrames(10, hold)
  local who = locked()
  check("LOCK button locks onto the current target", who == "Alice", tostring(who))
  local _, _, _, _, dave = addPlayer("Dave", Vector3.new(-300, 3, 300))
  PlayersService.PlayerAdded:Fire(dave)
  RunFrames(60, hold)
  check("LOCK button, then someone joins: the lock holds", locked() == "Alice", tostring(api.Settings.SelectedPlayer))
  -- a friend pick who left the server is not put back by the list refresh
  E["Player"].Value = "Carol"
  E["Player"].Callback("Carol")
  check("a pick in the friends list is taken", api.Settings.FriendPick == "Carol")
  removePlayer(carol)
  RunFrames(10, hold)
  check("a friend pick who left isn't put back by the refresh", api.Settings.FriendPick == nil, api.Settings.FriendPick)
  -- a real pick still counts after all that
  E["Selected player"].Value = "Dave"
  E["Selected player"].Callback("Dave")
  check("a real pick in the list still counts", api.Settings.SelectedPlayer == "Dave", api.Settings.SelectedPlayer)
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "perf" then
  ----------------------------------------------------------------------------
  local live = E["Live learning (neural network)"]
  -- (the AI is off for this part: the governor is only called by hand)
  check("a PC starts on full speed", api.Perf.level == 0, api.Perf.level)
  -- a device that runs the game at 30 fps; the script takes 0.5 ms of a 33 ms frame
  for _ = 1, 20 do
    api.PerfGovern(30, 0.5)
    RunFrames(60)
  end
  check("a slow game and a cheap script: nothing is lowered", api.Perf.level == 0 and api.Settings.BrainHz == 60, api.Perf.level)
  -- now the script itself is heavy: 5 ms of every 33 ms frame
  api.PerfGovern(30, 5)
  check("a heavy script: lowered", api.Perf.level == 1, api.Perf.level)
  RunFrames(240)
  api.PerfGovern(30, 5)
  RunFrames(240)
  api.PerfGovern(30, 5)
  check("still heavy: down to the minimum, learning paused", api.Perf.level == 3 and api.brain.cfg.learnLive == false, api.Perf.level)
  check("the Live learning switch still shows your choice", live.Value == true, live.Value)
  check("the counter says learning is paused", string.find(api.LoggedText(), "PAUSED", 1, true) ~= nil, api.LoggedText())
  -- switched off by hand while it is paused: that has to stick
  live:Set(false)
  check("switched off while paused: shown as off", live.Value == false and string.find(api.LoggedText(), "Live learning is OFF", 1, true) ~= nil)
  -- cheap again, at the same 30 fps: the load is taken back (it used to take more than 52 fps)
  for _ = 1, 30 do
    api.PerfGovern(30, 0.5)
    RunFrames(120)
  end
  check("cheap again at the same 30 fps: back to full", api.Perf.level == 0 and api.Settings.BrainHz == 60, api.Perf.level)
  check("learning you switched off stays off", api.brain.cfg.learnLive == false and live.Value == false)
  live:Set(true)
  check("and comes back when you switch it on", api.brain.cfg.learnLive == true and live.Value == true)
  -- in between (not cheap, not heavy) it stays where it is: 2 ms of a 33 ms frame
  api.Perf.apply(2, true)
  for _ = 1, 20 do
    api.PerfGovern(30, 2)
    RunFrames(120)
  end
  check("neither cheap nor heavy: the level is left alone", api.Perf.level == 2, api.Perf.level)
  -- at a good frame rate the script may take more before it counts as heavy
  api.Perf.apply(0, true)
  RunFrames(300)
  api.PerfGovern(60, 2)             -- 12% of a 16.7 ms frame
  check("12% of a frame at 60 fps: not lowered", api.Perf.level == 0, api.Perf.level)
  api.PerfGovern(60, 4)             -- 24%
  check("a quarter of a frame at 60 fps: lowered", api.Perf.level == 1, api.Perf.level)
  api.Perf.apply(0, true)
  -- the real thing: the AI running on a phone-speed game (30 fps), costing nothing
  E["AI Enabled"]:Set(true)
  frames(30 * 16, 1 / 30)
  check("16 s at a steady 30 fps: still on full", api.Perf.level == 0, api.Perf.level)
  check("it measured the frame rate", math.abs((api.State.fpsEma or 0) - 30) < 2, api.State.fpsEma)
  -- and when every decision takes 9 ms of those frames, it is lowered
  taps[#taps + 1] = function() MockTime = MockTime + 0.009 end
  frames(30 * 8, 1 / 30)
  check("a script that takes a quarter of every frame: lowered", api.Perf.level >= 1, api.Perf.level)
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "stun" then
  ----------------------------------------------------------------------------
  local _, enemyRoot = addPlayer("Rival", Vector3.new(0, 3, -4))
  api.Settings.AutoPerf = false
  api.brain:configure({ useSkills = false, autoDash = false })
  MyChar:SetAttribute("Blocking", false)      -- the game's own guard flag is on the character, as in TSB
  local log = {}
  taps[#taps + 1] = function(snap, it)
    log[#log + 1] = { stunned = snap.self.stunned == true, blocking = snap.self.blocking == true, state = it.state, m1 = it.m1 }
  end
  local function hold()
    enemyRoot.CFrame = CFrame.lookAt(Vector3.new(0, 3, -4), MyRoot.Position)
    MyRoot.Position = Vector3.new(0, 3, 0)
  end
  local function stunnedSince(from)
    local n = 0
    for i = from + 1, #log do if log[i].stunned then n = n + 1 end end
    return n, #log - from
  end
  E["AI Enabled"]:Set(true)
  RunFrames(120, hold)
  check("it is punching", vimCount(0, isClick) >= 2, vimCount(0, isClick))
  check("not stunned while free", stunnedSince(0) == 0, stunnedSince(0))
  -- hit in the middle of its string: health drops and the game roots it for 1.5 s
  MyHum.Health = MyHum.Health - 6
  MyHum.WalkSpeed = 0
  local from, vim = #log, #VIMLog
  RunFrames(90, hold)
  local s, n = stunnedSince(from)
  check("hit in the middle of its string: told it is stunned from the first moment", s >= n - 2, s .. " of " .. n)
  check("no punches thrown into the stun", vimCount(vim, isClick) == 0, vimCount(vim, isClick))
  check("its own guard key doesn't hide the stun", api.Input.held["F"] == true and log[#log].stunned and not log[#log].blocking)
  MyHum.WalkSpeed = 16
  RunFrames(30, hold)
  check("free again when the game lets go", log[#log].stunned == false)
  -- rooted with no damage (a blocked 4th punch, a hold): told within a moment
  RunFrames(150, hold)
  MyHum.WalkSpeed = 0
  from = #log
  RunFrames(90, hold)
  s, n = stunnedSince(from)
  check("rooted without damage while it was punching: told within a moment", s >= n * 0.7, s .. " of " .. n)
  MyHum.WalkSpeed = 16
  RunFrames(60, hold)
  -- guarding for real (the game says so) is not a stun, whatever the walk speed
  MyChar:SetAttribute("Blocking", true)
  MyHum.WalkSpeed = 0
  from = #log
  RunFrames(30, hold)
  s = stunnedSince(from)
  check("guarding for real is not a stun", s == 0 and log[#log].blocking == true, s)
  MyChar:SetAttribute("Blocking", false)
  MyHum.WalkSpeed = 16
  -- one of its own moves roots it while the move plays: not a stun, until it is hit out of it
  api.SetFightMode(false)
  RunFrames(120, hold)
  api.State.lastActionT, api.State.lastActionKind = now(), "skill"
  MyHum:FindFirstChildOfClass("Animator").AnimationPlayed:Fire(NewTrack("rbxassetid://10468665991", 1.0))    -- Normal Punch, by its id
  MyHum.WalkSpeed = 0
  from = #log
  RunFrames(45, hold)
  s = stunnedSince(from)
  check("rooted by its own move: not a stun", s == 0, s)
  MyHum.Health = MyHum.Health - 5
  RunFrames(4, hold)
  check("hit out of its own move: stunned at once", log[#log].stunned == true)
  MyHum.WalkSpeed = 16
  RunFrames(120, hold)
  -- a move whose animation has no length yet when it starts (not loaded): the
  -- track itself says whether it is still playing
  local track = NewTrack("rbxassetid://10468665991", 0)
  track.IsPlaying = true
  api.State.lastActionT, api.State.lastActionKind = now(), "skill"
  MyHum:FindFirstChildOfClass("Animator").AnimationPlayed:Fire(track)
  MyHum.WalkSpeed = 0
  from = #log
  RunFrames(80, hold)
  s = stunnedSince(from)
  check("a move of its own with no length known: not a stun while its track plays", s == 0, s)
  track.IsPlaying = false
  RunFrames(4, hold)
  check("rooted after the track has stopped: stunned", log[#log].stunned == true)
  MyHum.WalkSpeed = 16
  RunFrames(10, hold)
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "watchdog" then
  ----------------------------------------------------------------------------
  api.Settings.AutoPerf = false
  local myAnimator = MyHum:FindFirstChildOfClass("Animator")
  local p = api.State.m1Probe
  local function credits()
    local n = 0
    for _, v in pairs(p.ok or {}) do n = n + v end
    return n
  end
  -- 0. The AI's own punches at someone in reach. The game ignores every click
  -- and plays a hit reaction on us every 1.2 s (we are being comboed).
  local _, enemyRoot, _, _, rival = addPlayer("Rival", Vector3.new(0, 3, -4))
  api.brain:configure({ useSkills = false, autoBlock = false, autoCounter = false, autoDash = false })
  MockM1Animates = false
  E["AI Enabled"]:Set(true)
  local hitAt = 0
  RunFrames(60 * 15, function()
    enemyRoot.CFrame = CFrame.lookAt(Vector3.new(0, 3, -4), MyRoot.Position)
    MyRoot.Position = Vector3.new(0, 3, 0)
    if MockTime >= hitAt then
      hitAt = MockTime + 1.2
      MyHum.Health = MyHum.Health - 2
      myAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://8880001", 0.4))
    end
  end)
  check("the AI threw punches", vimCount(0, isClick) >= 4, vimCount(0, isClick))
  check("hit reactions on us are not taken for its punches", credits() == 0, credits())
  check("being comboed doesn't switch the method", api.Settings.M1Method == "Game message" and p.tries == 0, api.Settings.M1Method)
  -- From here on nobody is around and the punches come from the test (see punchFor).
  removePlayer(rival)
  MyHum.Health = 100
  RunFrames(120)
  p.tries, p.first, p.n, p.ok, p.q = 0, nil, 0, {}, {}
  -- what else plays on our character: a flinch the script can't name, and our own dash
  local function other()
    myAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://8880001", 0.4))
    myAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10479335397", 0.4))
  end
  -- 1. the game ignores every press; other animations start on us after each one
  MockM1Animates = false
  local sent = punchFor(6, 0.45, other)
  check("presses went out", sent >= 12, sent)
  check("an animation that isn't a punch is no proof of one", credits() == 0, credits())
  check("a method that shows no punch is switched away from", p.tries >= 1 and api.Settings.M1Method ~= "Game message",
    p.tries .. " / " .. api.Settings.M1Method)
  -- 2. it stays dry: every method gets its turn, then back to the first
  punchFor(20, 0.45, other)
  check("every method tried and none showed a punch: back to the first", api.Settings.M1Method == "Game message" and p.tries == 4,
    p.tries .. " / " .. api.Settings.M1Method)
  punchFor(8, 0.45, other)
  check("and it stays there", api.Settings.M1Method == "Game message", api.Settings.M1Method)
  -- 3. presses made while we are being hit say nothing about the method
  p.tries, p.first, p.n, p.ok = 0, nil, 0, {}
  local nextHit = 0
  punchFor(12, 0.45, nil, function()
    if MockTime >= nextHit then
      nextHit = MockTime + 1.2
      MyHum.Health = MyHum.Health - 2
      myAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://8880001", 0.4))     -- the hit reaction
    end
  end)
  check("a hit reaction on us is not a punch", credits() == 0, credits())
  check("presses made while being hit don't count against the method", p.tries == 0 and p.n <= 1 and api.Settings.M1Method == "Game message",
    p.tries .. " / " .. p.n)
  -- 4. the game shows our punches (its M1ing marker): credited, and nothing counted against the method
  MockM1Animates = true
  RunFrames(120)
  punchFor(6, 0.45)
  check("a punch the game shows is credited", (p.ok["Game message"] or 0) >= 10, p.ok["Game message"])
  check("nothing counted against a method that works", p.n == 0 and api.Settings.M1Method == "Game message", p.n)
  -- 5. the game's own punch animation, known by its id, is proof too
  MockM1Animates = false
  local before = p.ok["Game message"] or 0
  punchFor(4, 0.45, function() myAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10469493270", 0.5)) end)
  check("a punch animation known by its id is credited", (p.ok["Game message"] or 0) >= before + 6, (p.ok["Game message"] or 0) - before)
  -- 6. a method you picked yourself is never switched
  E["M1 method"].Callback("Touch tap")
  p.ok = {}
  punchFor(10, 0.45)
  check("a method you picked yourself is never switched", api.Settings.M1Method == "Touch tap", api.Settings.M1Method)
  check("the menu text gives the real number of presses",
    string.find(E["Switch M1 method when M1 isn't landing"].Desc, "8 presses", 1, true) ~= nil, E["Switch M1 method when M1 isn't landing"].Desc)
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "lag" then
  ----------------------------------------------------------------------------
  api.Settings.AutoPerf = false
  local snap = nil
  taps[#taps + 1] = function(s) snap = s end
  E["AI Enabled"]:Set(true)
  RunFrames(30)
  check("the snapshot carries the frame rate", snap ~= nil and type(snap.fps) == "number" and math.abs(snap.fps - 60) < 5, snap and snap.fps)
  check("no press-to-punch time before any punch", snap ~= nil and snap.inputLag == nil, snap and snap.inputLag)
  -- the game shows each punch 0.12 s after the press
  MockM1Delay = 0.12
  punchFor(0.9, 0.5)
  check("not given out on two measurements", snap.inputLag == nil, snap.inputLag)
  punchFor(3, 0.5)
  check("measured: about 0.12 s from press to punch", type(snap.inputLag) == "number" and snap.inputLag >= 0.10 and snap.inputLag <= 0.17,
    snap.inputLag)
  check("the ping is still read the same way", snap.ping == 0.08, snap.ping)
  check("diagnostics show it", string.find(api.Diagnostics(), "press to punch: %d+ ms") ~= nil, api.Diagnostics())
  -- lag goes up to 0.3 s: the average follows
  MockM1Delay = 0.3
  punchFor(7, 0.5)
  check("it follows a change (a running average)", snap.inputLag > 0.26 and snap.inputLag < 0.36, snap.inputLag)
  -- punches faster than the lag (every 0.2 s, shown 0.3 s later, by the game's
  -- own M1 animation): each punch still answers the right press, so the figure
  -- doesn't drop to the gap between a press and the punch before it
  MockM1Delay = 0
  MockM1Animates = false
  local myAnimator = MyHum:FindFirstChildOfClass("Animator")
  local p = api.State.m1Probe
  local before = p.ok["Game message"] or 0
  local sent = punchFor(4, 0.2, function()
    task.delay(0.3, function() myAnimator.AnimationPlayed:Fire(NewTrack("rbxassetid://10469493270", 0.3)) end)
  end)
  RunFrames(60)
  check("punches faster than the lag: every one still credited", (p.ok["Game message"] or 0) - before >= sent - 1 and p.n == 0,
    ((p.ok["Game message"] or 0) - before) .. " of " .. sent .. ", missed " .. p.n)
  check("and the figure stays right", snap.inputLag > 0.26 and snap.inputLag < 0.36, snap.inputLag)
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "ult" then
  ----------------------------------------------------------------------------
  -- The awakening bar is full and we are hurt: it presses G. The game throws
  -- the press away (we were held): the bar stays full.
  local _, enemyRoot = addPlayer("Rival", Vector3.new(0, 3, -5))
  api.Settings.AutoPerf = false
  LocalPlayer:SetAttribute("Ultimate", 100)
  MyHum.Health = 30
  local log = {}
  taps[#taps + 1] = function(snap, it) log[#log + 1] = { t = snap.t, awakened = snap.self.awakened == true, ult = it.ult } end
  local draining, drainFrom = false, nil
  local gSeen = 0
  local function hold()
    enemyRoot.CFrame = CFrame.lookAt(Vector3.new(0, 3, -5), MyRoot.Position)
    MyRoot.Position = Vector3.new(0, 3, 0)
    if draining then
      -- the game takes the next press: from then on the bar runs down
      for i = gSeen + 1, #VIMLog do
        local e = VIMLog[i]
        if e.kind == "key" and e.down and e.key == "G" and not drainFrom then drainFrom = MockTime end
      end
      gSeen = #VIMLog
      if drainFrom then LocalPlayer:SetAttribute("Ultimate", math.max(1, 99 - (MockTime - drainFrom) * 2)) end
    end
  end
  E["AI Enabled"]:Set(true)
  RunFrames(60 * 10, hold)
  local presses, awake, firstPress = 0, 0, nil
  for _, e in ipairs(log) do
    if e.ult then presses = presses + 1; firstPress = firstPress or e.t end
    if e.awakened then awake = awake + 1 end
  end
  check("it pressed the awakening", presses >= 1, presses)
  check("a press the game threw away is believed for a moment only", awake > 0 and awake <= 100, awake .. " of " .. #log .. " decisions")
  check("not believed once the bar still reads full", log[#log].awakened == false and api.State.awakenedUntil <= now())
  check("it tries again", presses >= 2, presses)
  -- the game takes the next press
  draining = true
  gSeen = #VIMLog
  local from = #log
  RunFrames(60 * 14, hold)
  check("the next press went out", drainFrom ~= nil)
  local after, awakeAfter = 0, 0
  for i = from + 1, #log do
    if drainFrom and log[i].t >= (drainFrom - api.State.t0) + 0.1 then
      after = after + 1
      if log[i].awakened then awakeAfter = awakeAfter + 1 end
    end
  end
  -- (the brain now waits longer after each ignored press, so the one the game takes comes later in these 14 s)
  check("a press the game took: awakened from then on", after > 100 and awakeAfter == after, awakeAfter .. " of " .. after)
  check("and it is kept for the length of the awakening", api.State.awakenedUntil > now() + 20, api.State.awakenedUntil - now())
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "rate" then
  ----------------------------------------------------------------------------
  addPlayer("Rival", Vector3.new(0, 3, -60))
  api.SetFriend("Rival", true)
  api.Settings.AutoPerf = false
  local n = 0
  taps[#taps + 1] = function() n = n + 1 end
  E["AI Enabled"]:Set(true)
  local function measure(fps, seconds, jitter, perFrame)
    frames(30, 1 / fps, perFrame, jitter)
    n = 0
    local t0 = MockTime
    frames(fps * seconds, 1 / fps, perFrame, jitter)
    return n / (MockTime - t0)
  end
  for _, fps in ipairs({ 60, 30 }) do
    for lv = 0, 3 do
      api.Perf.apply(lv, true)
      local L = api.Perf.LEVELS[lv]
      local want = math.min(L.hz, fps)
      local got = measure(fps, 5, 0)
      check(string.format("game at %d fps, %s mode: %d decisions a second", fps, L.name, want), math.abs(got - want) <= 1.5, got)
    end
  end
  -- frame times that wobble by a millisecond
  api.Perf.apply(0, true)
  local got = measure(60, 5, 0.001)
  check("60 fps with uneven frames, full mode: still about 60", got >= 57, got)
  api.Perf.apply(1, true)
  got = measure(60, 5, 0.001)
  check("60 fps with uneven frames, phone mode: about 45", math.abs(got - 45) <= 2, got)
  -- a crowd nearby keeps starting animations (each asks for a look on the next
  -- frame): one extra decision each at most, and the minimum mode stays cheap
  local crowd = {}
  for i = 1, 6 do
    local _, _, _, an = addPlayer("P" .. i, Vector3.new(10 + i * 2, 3, 12))
    crowd[i] = an
    api.SetFriend("P" .. i, true)
  end
  api.Perf.apply(3, true)
  local f, fired = 0, 0
  local t0 = MockTime
  got = measure(60, 10, 0, function()
    f = f + 1
    for i = 1, 6 do
      if (f + i * 3) % 21 == 0 then
        crowd[i].AnimationPlayed:Fire(NewTrack("rbxassetid://99" .. i, 0.5))
        fired = fired + 1
      end
    end
  end)
  local perSecond = fired / (MockTime - t0)
  check("minimum mode with a busy crowd: an early look takes the place of the next one", got >= 19 and got <= 25,
    string.format("%.1f decisions a second with %.1f animations a second", got, perSecond))
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "jump" then
  ----------------------------------------------------------------------------
  -- The game's "Communicate" remote is there: a jump goes out as the Space key
  -- and as a KeyPress message. The intent is applied every frame, twice (after
  -- the decision and again right after the game's controls): one jump has to
  -- stay one jump.
  local msgs = {}
  local remote = NewInstance("RemoteEvent", "Communicate")
  rawset(remote, "FireServer", function(_, msg) msgs[#msgs + 1] = msg end)
  MyChar:Add(remote)
  addPlayer("Rival", Vector3.new(0, 3, -60))
  api.SetFriend("Rival", true)
  api.Settings.AutoPerf = false
  local inject = 0
  taps[#taps + 1] = function(_, it)
    if inject > 0 then
      inject = inject - 1
      it.jump = true
    end
  end
  local function spaceMsgs(goal)
    local n = 0
    for _, m in ipairs(msgs) do
      if m.Goal == goal and m.Key == Enum.KeyCode.Space then n = n + 1 end
    end
    return n
  end
  local function spaceDowns(from)
    return vimCount(from, function(e) return e.kind == "key" and e.down and e.key == "Space" end)
  end
  E["AI Enabled"]:Set(true)
  RunFrames(30)
  for _, lv in ipairs({ 0, 3 }) do
    api.Perf.apply(lv, true)
    RunFrames(30)
    local p0, r0, v0 = spaceMsgs("KeyPress"), spaceMsgs("KeyRelease"), #VIMLog
    MyHum.Jump = false
    inject = 1
    RunFrames(40)
    local name = api.Perf.LEVELS[lv].name
    check(name .. " mode: one jump is one jump message", spaceMsgs("KeyPress") - p0 == 1, spaceMsgs("KeyPress") - p0)
    check(name .. " mode: released once", spaceMsgs("KeyRelease") - r0 == 1, spaceMsgs("KeyRelease") - r0)
    check(name .. " mode: one press of the Space key", spaceDowns(v0) == 1, spaceDowns(v0))
    check(name .. " mode: the humanoid is told to jump", MyHum.Jump == true)
  end
  -- the brain asks for a jump on twelve decisions in a row (getting away from a
  -- grab): not twelve presses in a fifth of a second
  api.Perf.apply(0, true)
  RunFrames(30)
  local p0 = spaceMsgs("KeyPress")
  inject = 12
  RunFrames(40)
  local sent = spaceMsgs("KeyPress") - p0
  check("a jump asked for on twelve decisions in a row: a few presses, not twelve", sent >= 1 and sent <= 3, sent)
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "badmodel" then
  ----------------------------------------------------------------------------
  local _, r = addPlayer("Rival", Vector3.new(0, 3, -30))
  api.Settings.AutoPerf = false
  local n = 0
  taps[#taps + 1] = function() n = n + 1 end
  E["AI Enabled"]:Set(true)
  RunFrames(60, function() r.CFrame = CFrame.lookAt(r.Position, MyRoot.Position) end)
  check("deciding", n >= 55, n)
  -- a malformed character appears in workspace.Live: its "HumanoidRootPart" is not a part
  local bad = NewInstance("Model", "BrokenNPC")
  bad:Add(NewInstance("Humanoid", "Humanoid"))
  bad:Add(NewInstance("Folder", "HumanoidRootPart"))
  Live:Add(bad)
  n = 0
  local e0 = api.State.errors
  RunFrames(120, function()
    local to = MyRoot.Position - r.Position
    if to.Magnitude > 3 then r.Position = r.Position + to.Unit * (16 / 60) end
  end)
  check("a malformed character doesn't stop the decisions", n >= 110, n)
  check("and is no runtime error", api.State.errors == e0, api.State.lastError)
  check("the rival is still seen and targeted", api.State.targetModel ~= nil and api.State.targetModel.Name == "Rival")
  check("diagnostics say one character was skipped", api.State.badModels == 1
    and string.find(api.Diagnostics(), "malformed characters skipped: 1", 1, true) ~= nil, api.State.badModels)
  bad.Parent = nil
  -- the brain itself fails for a while: the last decision must not go on driving the character
  local function hold() r.CFrame = CFrame.lookAt(Vector3.new(0, 3, -20), MyRoot.Position); MyRoot.Position = Vector3.new(0, 3, 0) end
  RunFrames(30, hold)
  check("walking at the rival", MyHum.LastMove ~= nil and MyHum.LastMove.Magnitude > 0.1 and api.State.intent ~= nil)
  api.Input.down("W")                         -- (a key it is holding)
  api.brain.update = function() error("mock: the brain fails") end
  RunFrames(12, hold)
  check("decisions keep failing: the last one is dropped", api.State.intent == nil)
  check("it stops walking", MyHum.LastMove ~= nil and MyHum.LastMove.Magnitude < 0.01, MyHum.LastMove and MyHum.LastMove.Magnitude)
  check("every key is let go", next(api.Input.held) == nil)
  check("the AI stays on", api.State.enabled == true)
  api.brain.update = tapped
  RunFrames(12, hold)
  check("it goes on as soon as a decision can be made", api.State.intent ~= nil and MyHum.LastMove.Magnitude > 0.1)
  -- the same when the step itself throws (our own character can't be read)
  local maxHealth = MyHum.MaxHealth
  MyHum.MaxHealth = nil
  RunFrames(12, hold)
  check("the step keeps throwing: the last decision is dropped too", api.State.intent == nil and MyHum.LastMove.Magnitude < 0.01)
  MyHum.MaxHealth = maxHealth
  RunFrames(12, hold)
  check("and it goes on afterwards", api.State.intent ~= nil)
elseif CASE == "menu" then
  ----------------------------------------------------------------------------
  -- The click route is in use and the menu is open over every spot it could
  -- click (a phone): punches are held back. They were never thrown, so they
  -- must not count against the M1 method.
  local _, r = addPlayer("Rival", Vector3.new(0, 3, -4))
  api.Settings.AutoPerf = false
  api.brain:configure({ useSkills = false, autoDash = false, autoBlock = false, autoCounter = false, useDownslam = false })
  E["M1 method"].Callback("Mouse click")
  local p = api.State.m1Probe
  p.tries = 0                                   -- (as if the watchdog, not you, had chosen it)
  local function hold()
    r.CFrame = CFrame.lookAt(Vector3.new(0, 3, -4), MyRoot.Position)
    MyRoot.Position = Vector3.new(0, 3, 0)
  end
  E["AI Enabled"]:Set(true)
  RunFrames(60 * 5, hold)
  check("punching with the menu closed", vimCount(0, isClick) >= 2, vimCount(0, isClick))
  check("a click that went out says so", api.Input.click(true) == true)
  RunFrames(60, hold)
  -- the menu is opened again and covers every click spot
  api.State.menuAutoHidden = true
  api.Panel.frame.AbsolutePosition = Vector2.new(0, 0)
  api.Panel.frame.AbsoluteSize = Vector2.new(1280, 720)
  api.State.clickPt = nil
  p.ok, p.n = {}, 0                             -- (few punches had landed yet)
  local v0, m1s, lastClick = #VIMLog, api.brain.stats.m1, api.State.lastClickT
  local notes0 = #MockWindUI.notifications
  RunFrames(60 * 12, hold)
  check("no click goes out under the menu", vimCount(v0, isClick) == 0, vimCount(v0, isClick))
  check("the brain kept asking for punches", api.brain.stats.m1 - m1s >= 3, api.brain.stats.m1 - m1s)
  check("a held-back press says so", api.Input.click() == false)
  check("held-back punches are not counted as thrown", p.n <= 1 and p.tries == 0, p.n .. " / " .. p.tries)
  check("the M1 method is not switched over them", api.Settings.M1Method == "Mouse click", api.Settings.M1Method)
  check("no time of a punch is recorded for them", api.State.lastClickT == lastClick, api.State.lastClickT - lastClick)
  local switched = 0
  for i = notes0 + 1, #MockWindUI.notifications do
    if string.find(tostring(MockWindUI.notifications[i].Title), "M1 wasn't landing", 1, true) then switched = switched + 1 end
  end
  check("no \"M1 wasn't landing\" notice", switched == 0, switched)
  check("no runtime errors", api.State.errors == 0, api.State.lastError)
elseif CASE == "training" then
  ----------------------------------------------------------------------------
  local files = {}
  local exports = 0
  local export = api.Brain.exportTraining
  api.brain.exportTraining = function(self)
    exports = exports + 1
    return export(self)
  end
  local _, r, _, an = addPlayer("Rival", Vector3.new(0, 3, -4))
  api.Settings.AutoPerf = false
  -- a save that fails (the disk is full) is not tried again every frame
  writefile = function() error("mock: disk full") end
  E["AI Enabled"]:Set(true)
  local f = 0
  local function world()
    f = f + 1
    r.CFrame = CFrame.lookAt(Vector3.new(0, 3, -4), MyRoot.Position)
    MyRoot.Position = Vector3.new(0, 3, 0)
    if f % 40 == 0 then an.AnimationPlayed:Fire(NewTrack("rbxassetid://10469493270", 0.5)) end
  end
  RunFrames(10, world)
  exports = 0
  api.brain.trainingDirty = true
  api.brain.trainingUrgent = true         -- (as after a win or a loss: saved at once)
  RunFrames(120, world)
  check("a save that fails is tried once, not every frame", exports == 1, exports)
  RunFrames(60 * 20, world)
  check("still waiting 20 s later", exports == 1, exports)
  -- the disk works again: the next try, half a minute after the failed one, saves
  writefile = function(name, data) files[name] = data end
  RunFrames(60 * 12, world)
  -- (the dirty flag is not checked: from 3.5.6 every hit and every answer to an attack teaches it
  -- something, so there is new learning to save again a moment after any save)
  check("tried again half a minute later, and saved", exports == 2 and files["UndyingHeroAI_training.json"] ~= nil, exports)
  -- by now the network has learned from this player
  local before = api.brain:learned()
  check("the network has learned something", before.samples >= 20 and before.steps >= 20 and before.players >= 1,
    before.samples .. " samples, " .. before.players .. " players")
  local w0, wN = api.brain.net.w[1][1][1], api.brain.net.w[2][3][5]
  check("no button in the menu deletes the training", E["Forget all training"] == nil)
  api.Training.forget()                   -- (console only, on purpose)
  local after = api.brain:learned()
  check("Forget all training: the players are forgotten", after.players == 0, after.players)
  check("and the network starts from nothing again", after.samples == 0 and after.steps == 0,
    after.samples .. " samples, " .. after.steps .. " steps")
  check("its weights are new", api.brain.net.w[1][1][1] ~= w0 and api.brain.net.w[2][3][5] ~= wN)
  check("it is the same size", after.weights == before.weights and after.weights == 20420, after.weights)
  RunFrames(60 * 3, world)
  check("and it learns again afterwards", api.brain:learned().samples > 0 and api.State.errors == 0, api.State.lastError)
elseif CASE == "sees" then
  ----------------------------------------------------------------------------
  -- who it is fighting, whether they are awakened, the wall behind it, its own bar
  api.Settings.AutoPerf = false
  local snap = nil
  taps[#taps + 1] = function(s) snap = s end
  local c, r = addPlayer("Rival", MyRoot.Position + Vector3.new(0, 0, -8))
  c:SetAttribute("Character", "Hunter")
  E["AI Enabled"]:Set(true)
  RunFrames(60 * 4)
  -- a character in a fight picks up plenty of effects (sparks, trails) and
  -- keeps them for seconds: that is not an awakening
  for i = 1, 12 do c:Add(NewInstance("ParticleEmitter", "Spark" .. i)) end
  RunFrames(60 * 7)
  local o = nil
  for _, x in ipairs(snap.others) do if x.name == "Rival" then o = x end end
  check("the game's name for their character is understood", o ~= nil and o.kit == "HeroHunter", o and o.kit)
  check("a pile of particle effects is not an awakening", o ~= nil and o.awakened ~= true, o and tostring(o.awakened))
  local it = api.State.intent
  check("the label's data says who it is up against", it and it.debug and it.debug.vs == "Hero Hunter", it and it.debug and it.debug.vs)
  c:SetAttribute("Ulted", true)
  RunFrames(30)
  for _, x in ipairs(snap.others) do if x.name == "Rival" then o = x end end
  check("the game's own flag is: they are awakened", o.awakened == true, tostring(o.awakened))
  c:SetAttribute("Ulted", false)
  RunFrames(30)
  for _, x in ipairs(snap.others) do if x.name == "Rival" then o = x end end
  check("and over when the flag goes", o.awakened ~= true, tostring(o.awakened))
  -- a wall two studs away on the +X side
  check("no wall seen where there is none", snap.self.wallDir == nil)
  local realRay = workspace.Raycast
  workspace.Raycast = function(_, origin, dir)
    if dir.X > 0.9 * dir.Magnitude then return { Position = origin + Vector3.new(2, 0, 0) } end
    return nil
  end
  RunFrames(40)
  check("the wall beside it reaches the brain", snap.self.wallDir ~= nil and snap.self.wallDir.x > 0.9 and math.abs(snap.self.wallDist - 2) < 0.5,
    snap.self.wallDist)
  workspace.Raycast = realRay
  -- the id of whatever animation a player starts reaches the brain (it is how an attack that hits us is learned)
  local _, _, _, an2 = addPlayer("Other", MyRoot.Position + Vector3.new(6, 0, -6))
  RunFrames(40)
  an2.AnimationPlayed:Fire(NewTrack("rbxassetid://424242", 1.0))
  RunFrames(3)
  local seenId = nil
  for _, x in ipairs(snap.others) do if x.name == "Other" then seenId = x.animId end end
  check("an unknown animation's id reaches the brain", seenId ~= nil and string.find(tostring(seenId), "424242", 1, true) ~= nil, tostring(seenId))
elseif CASE == "close" then
  ----------------------------------------------------------------------------
  -- the X on the WindUI window hides the menu; it doesn't remove it
  local W = api.Window
  check("the menu window is there", W ~= nil and W.Destroyed == false)
  check("the window was told not to ask about closing for good", W.Config.IgnoreAlerts == true)
  W:PressTopbarClose()
  check("pressing its X does not destroy the menu", W.Destroyed == false)
  check("it is hidden", W.Closed == true)
  W:Toggle()
  check("and comes back", W.Closed ~= true and W.Destroyed == false)
  W:PressTopbarClose()
  W:PressTopbarClose()
  check("pressed again and again: still not destroyed", W.Destroyed == false and W.Closed == true)
  check("the button panel is still on screen", api.Panel ~= nil and api.Panel.visible == true)
  -- the script's own unload does remove it
  api.Destroy()
  check("unloading the script does destroy the window", W.Destroyed == true)
elseif CASE == "blast" then
  ----------------------------------------------------------------------------
  -- a blast moved by script (anchored, no physics velocity), coming from behind
  api.Settings.AutoPerf = false
  local snaps, dodged, sawBlast = {}, false, false
  taps[#taps + 1] = function(s, it)
    for _, p in ipairs(s.projectiles or {}) do
      if p.name == "Blast" then
        sawBlast = p
        if it and (it.dash ~= nil or it.block == true) then dodged = true end
      end
    end
  end
  local c = addPlayer("Rival", MyRoot.Position + Vector3.new(0, 0, -60))
  api.SetFriend("Rival", true)            -- nobody to fight: only the blast matters
  E["AI Enabled"]:Set(true)
  RunFrames(20)
  local thrown = NewInstance("Folder", "Thrown")
  workspace:Add(thrown)
  local blast = NewPart("Blast", MyRoot.Position + Vector3.new(0, 0, 45))
  blast.Size = Vector3.new(3, 3, 3)
  blast.Anchored = true
  thrown:Add(blast)
  -- 90 studs a second straight at our back, moved by setting its position
  RunFrames(24, function() blast.Position = blast.Position + Vector3.new(0, 0, -1.5) end)
  check("a script-moved blast is seen as something flying at us", sawBlast ~= false and sawBlast.scripted == true, tostring(sawBlast))
  check("its speed is worked out from how far it moved", sawBlast and sawBlast.vel.z < -50 and sawBlast.vel.z > -140, sawBlast and sawBlast.vel.z)
  check("it gets out of the way (or guards) though it comes from behind", dodged)
  blast.Parent = nil
  -- something that appears in front of a player facing us from range: taken for their shot at once
  local guessed = false
  taps[#taps + 1] = function(s)
    for _, p in ipairs(s.projectiles or {}) do
      if p.name == "Orb" then guessed = p end
    end
  end
  local c2, r2 = addPlayer("Shooter", MyRoot.Position + Vector3.new(25, 0, 0))
  api.SetFriend("Shooter", true)
  r2.CFrame = CFrame.lookAt(r2.Position, MyRoot.Position)
  RunFrames(20)
  local orb = NewPart("Orb", r2.Position + Vector3.new(-3, 0, 0))
  orb.Size = Vector3.new(2, 2, 2)
  orb.Anchored = true
  thrown:Add(orb)
  RunFrames(8)
  check("it is read as their shot the moment it appears", guessed ~= false and guessed.vel.x < -40, tostring(guessed and guessed.vel.x))
  guessed = false
  RunFrames(40)
  guessed = false
  RunFrames(10)
  check("and dropped once it turns out not to move", guessed == false)
elseif CASE == "weights" then
  ----------------------------------------------------------------------------
  -- a copy of the weights that can be read, written next to the training file
  local files = {}
  writefile = function(name, text) files[name] = text end
  local _, r = addPlayer("Rival", Vector3.new(0, 3, -6))
  E["AI Enabled"]:Set(true)
  RunFrames(60 * 3)
  api.SaveTraining()
  local txt = files["UndyingHeroAI_weights.txt"]
  check("the training file is still written", type(files["UndyingHeroAI_training.json"]) == "string")
  check("a readable copy is written next to it", type(txt) == "string" and #txt > 2000, txt and #txt)
  txt = txt or ""
  check("it says what the network looks like", string.find(txt, "shape: 92 -> 128 -> 64 -> 4", 1, true) ~= nil)
  check("it lists every layer's weights", string.find(txt, "EVERY WEIGHT", 1, true) ~= nil and string.find(txt, "\nlayer 3\n", 1, true) ~= nil)
  local _, rows = string.gsub(txt, "\n  %d+: bias ", "")
  check("one line per neuron (128 + 64 + 4)", rows == 196, rows)
  check("it lists the players it knows", string.find(txt, "PLAYERS (", 1, true) ~= nil and string.find(txt, "Rival", 1, true) ~= nil)
  -- not rewritten on every save, but at once when asked for
  files["UndyingHeroAI_weights.txt"] = nil
  api.SaveTraining()
  check("it isn't rewritten on every save (once a minute)", files["UndyingHeroAI_weights.txt"] == nil)
  local okBtn = pcall(function() E["Show what it has logged"]:Press() end)
  if not okBtn then api.Training.saveText(true) end
  check("asked for, it is written at once", type(files["UndyingHeroAI_weights.txt"]) == "string")
elseif CASE == "backup" then
  ----------------------------------------------------------------------------
  local Http = game:GetService("HttpService")
  local MAIN, BACK = "UndyingHeroAI_training.json", "UndyingHeroAI_training_backup.json"
  local files = {}
  writefile = function(n, d) files[n] = d end
  readfile = function(n) return files[n] end
  isfile = function(n) return files[n] ~= nil end
  -- it knows a few players and has learned a while
  for _, name in ipairs({ "Rival", "Bully", "Turtle" }) do
    local p = api.brain:_profile(name)
    p.swings, p.landed, p.myHit = 30, 12, 20
  end
  api.brain.net.steps = 900
  api.SaveTraining()
  check("the training file is written", type(files[MAIN]) == "string")
  -- the next run starts: the file is loaded and copied to the backup
  api.LoadTraining()
  check("a backup copy is made at the start", files[BACK] == files[MAIN] and api.State.trainingFrom == "file", api.State.trainingFrom)
  local good = files[BACK]
  -- the accident: the training file is overwritten with nothing in it
  files[MAIN] = Http:JSONEncode(api.Brain.new(api.brain.cfg):exportTraining())
  api.brain.profiles = {}
  api.brain.net.steps = 0
  api.LoadTraining()
  check("a wiped training file: what it knew comes back from the backup", api.brain.profiles["Rival"] ~= nil
    and api.brain.profiles["Turtle"] ~= nil and api.State.trainingFrom == "backup", api.State.trainingFrom)
  check("the players' numbers are back", api.brain.profiles["Rival"].swings == 30 and api.brain.net.steps == 900,
    api.brain.net.steps)
  check("the empty file didn't replace the backup", files[BACK] == good)
  -- a file cut short by the game closing mid-write
  files[MAIN] = string.sub(good, 1, 200)
  api.brain.profiles = {}
  api.LoadTraining()
  check("an unreadable training file: loaded from the backup", api.brain.profiles["Bully"] ~= nil and api.State.trainingFrom == "backup")
  check("and the backup is still whole", files[BACK] == good)
  -- no training file at all
  files[MAIN] = nil
  api.brain.profiles = {}
  api.LoadTraining()
  check("no training file: loaded from the backup", api.brain.profiles["Rival"] ~= nil)
  -- once it has learned more, the bigger file becomes the backup
  api.brain:_profile("Newcomer").swings = 5
  api.brain.net.steps = 1500
  api.SaveTraining()
  api.LoadTraining()
  check("a fuller training file becomes the new backup", files[BACK] == files[MAIN] and files[BACK] ~= good)
else
  error("unknown MockCase " .. tostring(CASE))
end

print(string.format("runtime case %s: %d passed, %d failed", CASE, passed, failed))
if failed > 0 then error("runtime case " .. CASE .. " failed") end
