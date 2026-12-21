--[[
================================================================================
  UNDYING HERO AI  ::  an AI that plays The Strongest Battlegrounds
  Version 3.4.0-exp   (single-file build)
================================================================================

  WHAT THIS IS
    A client-side AI pilot for The Strongest Battlegrounds. It started as an
    "Undying Hero" bot (hence the name) and now plays every character. It
    controls the camera, movement and key presses (M1, Q dash, F block, Space
    jump, 1-4 moves, G awakening), detects nearby players/NPCs, and has a
    FIGHT MODE that locks onto a target and fights it. Everything is
    switchable from a WindUI panel.

  CHARACTERS
    It knows all 13 playable characters: The Strongest Hero, Hero Hunter (and
    Monster Form), Destructive Cyborg, Deadly Ninja, Brutal Demon, Blade
    Master, Wild Psychic, Martial Artist, Tech Prodigy, Undying Hero, KJ and
    Sorcerer: each move's cooldown, range, what it's for (counter, gap closer,
    extender, guard break, ...) and the awakened moves.
    * Auto-detect (default): TSB gives you one Tool per move, named after it,
      so the AI reads your tools and knows who you play, and whether you're
      awakened. Switch character and it follows within a few seconds.
    * Or pick it yourself: CHAR button on the panel, or Main tab -> Character.
    * It reads the enemy's tools the same way: it knows their counter before
      they use it and sees their awakening the moment their moves change.

  FIGHTING STYLES (new in 2.5; Main tab shows the one in use)
    Every character is played its own way (the table Brain.STYLES):
    * its own combos, taken from the TSB wiki's Combos page and the
      community techs: a short safe string used most of the time, a string
      after a forward dash lands, and the full combo when the enemy's
      evasive is down and they can't escape it. Examples: Hero Hunter does
      3 M1, mini uppercut, Flowing Water, side dash, Lethal Whirlwind Stream
      (the "Kyoto"); The Strongest Hero does Consecutive Punches, Shove,
      side dash, Uppercut, 3 M1, mini uppercut, Normal Punch.
    * its way in: brawlers walk and dash in, zoners (Wild Psychic, Sorcerer,
      Tech Prodigy, Destructive Cyborg) shoot on the way, others open with
      their gap closer.
    * reading the fight: two or more enemies in reach -> the character's
      crowd move; their counter is ready -> a grab or a shot first (a
      counter can't catch those); they block -> the guard break; they are
      down -> a move that hits downed targets.
    The label over its head names the technique it is doing.
    Combat tab -> "Character styles" switches this off (generic combos).
    Wall combos: when the game offers one (someone knocked into a wall) it
    takes it at once.

  HIT-CONFIRMED COMBOS (new in 3.4)
    Up to 3.3 a combo, once started, ran to its end whether or not anything
    was landing: punches, jump, slam, dash and move, all thrown at air. Now
    it checks. The first two punches are thrown regardless; from the third
    step on, and before every jump, slam, uppercut, dash or move, one of
    its hits has to have landed a moment ago (their health dropped, or the
    game shows them stunned or down). If not, the combo is dropped and it
    reads the fight again.
    It also tells a miss from a guard: a punch that hit air (they were out
    of reach by then, or down) no longer counts towards "they are
    blocking", which used to send it jumping for a guard break at nobody.
    The label shows what the last punch did: landed, missed, or no damage.
    Combat tab -> Check hits before continuing a combo.

  SPEED ON A PHONE, AND WHAT BEATS ITS TECHNIQUES (new in 3.3)
    * Speed governor: it measures the game's frame rate and how long the
      script takes per frame, and moves between four load levels (full 60
      decisions a second, phone 45, light 30, minimum 20 with learning
      paused). A phone starts on "phone". Main tab: Speed, Automatic speed,
      Speed mode.
    * From research on what beats its techniques (TSB wiki):
      - a 4th punch that misses or lands on a guard stuns the one who threw
        it: with three thrown and the target slipping out of reach, it lets
        the string go;
      - a forward dash is stopped by a guard and caught by a counter: it
        doesn't open with one into a raised guard, a counter stance or a
        ready counter;
      - some moves can't be countered (Crushing Pull, Windstorm Fury, Weboom,
        Collateral Ruin): it doesn't throw its counter at them;
      - more moves are marked as armored or invincible, so it doesn't punch
        into them when it recognises them.
      Burst isn't used: the game's Arsenal Update removed it for now.

  THE PHONE-SIZED NETWORK (new in 3.2)
    About 20,000 weights (20,420), thirty times the 3.1 one, and built to
    stay cheap on a phone:
    * Memory: it is fed the last eight looks at a player (about 1.6 s of
      what they did), so it learns sequences: "a guard follows their punch".
    * A fingerprint per player: eight numbers per player name that are
      learned along with the network, so the same network behaves
      differently for different people. Saved in the training file.
    * The crowd: how many others are close, how near, whether anyone is
      behind, how many are hostile.
    * Four predictions for the next 0.4 s: attack, guard, dash, counter.
      They feed the simulated exchanges and the thinking view.
    * Speed: one player is looked at per update, each at most five times a
      second; at most two learning steps per update; weights are saved to
      four decimals. Measured cost in the test: about 0.2 ms per update on
      the test machine.
    Why not 100 million weights: this script stores a number in 16 bytes
    (1.6 GB for 100 million), and one pass through that many would take
    about a second on a phone, where it has to decide 60 times a second.
    Also: armored and invincible moves it recognises are not punched into
    (Combat tab -> Don't punch into armor).

  PUNCHING WHEN NEAR, AND THE NEURAL NETWORK (new in 3.1)
    * Up close it punches. 3.0 made it stand behind its guard next to people:
      its simulated plan "let them swing first" and its guarding of
      animations it could only guess at. In the real game both are off now,
      and so is guarding on a predicted rhythm. It guards what it
      recognises: a punch or a move known by its id, and the game's own
      punch marker. A guard doesn't stop everything anyway (a grab, an
      unblockable like Normal Punch): those it dashes out of.
    * A real neural network, written in plain Lua: 681 weights, three
      layers, trained by backpropagation while you play. Five times a second
      it takes what it sees of each nearby player (distance, closing speed,
      facing, speed, time since their last attack, how often they attack,
      guarding, stunned, just hit, whether we are punching) and 0.4 s later
      learns whether they started an attack. Its guess feeds the simulated
      exchanges (how likely they are to swing first) and is shown in the
      thinking view. It is saved with the training. It is small on purpose: a network with billions of weights
      needs a data centre, not a script running inside the game.
    * LOGGED on the panel (and Main tab -> What it has logged) shows the
      counts: looks at players' positions and movement, hits it watched
      players land, its own hits, players in its training, exchanges
      simulated, the network's samples and how often it is right.
      Main tab -> Live learning switches the learning off and on.

  THE THINKING SPACE, SIMULATIONS AND SAVED TRAINING (new in 3.0)
    * Simulation 1, the thinking space: everyone on the field as the AI
      holds them in its head: where they are, which way they face, how fast
      they move, where it expects them in half a second, what they're doing,
      whether their dash / evasive / counter is thought to be up. Press
      WATCH IT THINK on the panel (or Main tab -> Thinking view) to see it:
      a top-down map with a dot per player, a pale dot where it expects them
      next, and under it the plan and what it knows about its target.
    * Simulation 2: before it commits up close it plays the next exchange
      against that player 900 times (300 for each of three plans: punch
      first, break their guard, let them swing and punish), with what their
      profile says they do: how often they guard, swing first, counter.
      The plan that comes out best is shown (thinking view, label). Acting on
      it is off by default since 3.3: in arena testing, letting it change how
      the AI opens lost fights the plain logic wins. Combat tab -> Act on the
      simulated plan turns it on.
    * Training: a profile per player name. It counts what they do (swings,
      guards, counters, dashes), the hits they land and take on anyone it
      can see, not only in its own fights, and how its own punches fared
      against them. Losing to someone makes it more careful with them;
      beating them, less.
    * The training is saved to UndyingHeroAI_training.json after every win
      or loss and every 30 s, and loaded on the next run (needs an executor
      that can write files). Main tab: Save training now, Forget all training.
    What this is not: a copy of the game's physics. The thinking space is
    the AI's own tracking and half-second prediction, and the simulated
    exchanges are a simple model of who does what first, not a replay of
    the game.

  THINKING, AIMING, LEARNING (new in 2.7)
    * Aim: every punch and move is sent with an aim point, the way the game's
      own client sends the mouse point. Ours is where the target will be when
      the move lands (their speed and turning, your ping, the move's windup
      and travel time), not where they are now.
    * Thinking: before a move in a combo, each move that step allows is
      weighed: its chance to land at that spot, and what landing it is worth
      (a finisher more, a guard break into a guard more, a long animation
      less). It throws the best one; if even the best is unlikely to land on
      a moving target, it throws none and keeps punching. The label shows it:
      "thinks: Shove 82%, Normal Punch 41% -> Shove".
    * Learning: every combo is scored by the health it took off that player.
      Once it has tried its strings on them, it mostly uses the one that
      works on them, and still tries the others now and then.
    * Knowing the opponent: from the character they play it knows whether
      they are a zoner (it dashes in at once), a guard breaker (it doesn't sit
      behind its guard), or have a counter (it opens with a grab or a shot).
    Combat tab: "Think before a move", "Learn the opponent".

  TAKING CONTROL BACK
    Press W, A, S, D or Space yourself (or push a gamepad stick) and the AI
    lets go at once. Press P (or the AI button) to hand it back.

  HOW IT FIGHTS (from the TSB wiki and community guides)
    * Walks straight at its target and punches. Inside 12 studs there is no
      strafing and no waiting at a distance: circling never lands a hit.
      (Combat tab: "Walk straight in", "Keep-distance tactics".)
    * Punches first up close; slow moves only from range or into an opening,
      and never at someone about to arrive in punching range.
    * Reads a forward dash from about 20 studs and side dashes out of its
      line (or blocks it). Back dashes (armored) out of ultimates.
    * Dodges projectiles and thrown objects (trash cans) with a side dash.
    * Effects on the ground (tornadoes, whirlpools, pulls): found in the
      Thrown folder and among anything added to the map after it started,
      as single parts or whole models. Judged by name, or by being tall and
      moving / spinning / throwing particles; craters and rubble are ignored,
      and so are its own effects. It walks round them, leaves at once when
      one lands on it (dashing if a dash is up), and ragdoll-cancels (side +
      Q) when knocked down inside one.
    * Combos: true downslams (the jump goes with the 3rd M1, so the slam
      lands inside its stun: no ragdoll cancel; goes through block), Twisted
      dash catches, extenders on downed targets, guard breaks.
    * Knows which moves a guard doesn't stop. A move it recognises (by its
      animation id or name) as a grab or an unblockable is not blocked: it
      side dashes across it, else back dashes, else gets out of reach. The
      label names the move ("sees: Shove (can't be blocked)").
    * Shows what it detects: a red highlight on whoever is attacking it, and
      a red line along the path of a thrown object it sees coming
      (Combat tab -> Show detected attacks).
    * Blocks toward the danger (block only covers the front), even when it
      comes from someone other than its target. They jump at its guard in
      the middle of a string: that is a downslam, which goes through block,
      so it counters or side dashes instead.
    * Two on one: backs out until both enemies are in front before attacking.
      Someone only standing near (a friend filming) is not an attacker.
    * Never stands next to someone doing nothing: it baits a counter for at
      most 3 s; in reach with nothing to do for a quarter second, it punches;
      with its string on cooldown it keeps the guard up.
    * A forward dash hits on contact, so after one lands it goes straight
      into three punches and then a move from the hotbar.
    * Counters. Theirs: it never hits into a counter stance (a string in
      progress stops), and when someone whose character has a counter ready
      starts something while standing still, it treats that as a possible
      stance for 1.2 s: guard up, hands off, shots from range if it has any.
      Its own: thrown only while their swing is still winding up and in
      reach, never at a swing that already landed or at their stance.
    * A swing from behind by someone other than its target: side dash out
      instead of turning its back on the target. The label over its head
      says how many are around and how many are behind.
    * M1 watchdog: if its punches never start an animation (the click isn't
      reaching the game), it switches the M1 method by itself.

  READING THE GAME (why it used to circle and not punch)
    The script doesn't know TSB's animation ids, so most of what an enemy
    does is a guess: "something short started" or "something long started".
    Taking every guess as an attack made it guard their hit reactions, stay
    out of reach while they flinched, and circle. Now each animation is read:
    * It started as our punch landed and their health dropped: a hit
      reaction. They're in hitstun, the string continues.
    * It started out of reach and they aren't closing in: a whiff. It waits
      just outside for the hit to pass, then walks in on the recovery.
    * Otherwise a real swing, guarded for the windup and the hit only. The
      rest of the animation is recovery and gets punished. Swings are
      counted: the 4th of a string is the finisher, punished right after.
    * Punches in reach that take no health: they're blocking, so it stops
      feeding the guard and breaks it (downslam, grab, dash round the back).
    What it knows exactly (no guessing): every character's M1 animations,
    the block, the dashes, three counter stances (Prey's Peril, Split Second
    Counter, Spiraling Storm) and about 30 moves, by their animation ids, and
    the markers TSB puts on a character ("Counter", "Ragdoll", "InDash", the
    "Blocking" attribute). The ids come from a decompiled copy of the game's
    tables and public scripts (December 2026) and change with game updates.
    A punch is also read from the "M1ing" marker the game puts on a
    punching character, so punches are seen even when the animation is one
    the table doesn't have. The label over its head says what it reads from
    its target ("sees: punch 2", "sees: counter stance", "sees: blocking").
    To add more: Debug tab -> Animation Logger, then AnimDB near the top of
    the RUNTIME section.

  HOW ITS PRESSES REACH THE GAME (new in 2.4)
    Up to 2.3 every press was a simulated click or key. TSB's own client
    only counts a click as a punch when nothing on screen is under it, and
    on some devices simulated input doesn't reach the game at all: the AI
    then walks up to people and does nothing. That is what "it hovers and
    never punches, dashes or dodges" was.
    TSB's client turns every press into a message on the character's
    "Communicate" remote (read from a decompiled copy of the client; it is
    how the game's own gamepad and phone buttons work). The AI now sends:
      punch      LeftClick / LeftClickRelease
      block      KeyPress F / KeyRelease F  (and the simulated key as well).
                 The press is sent again and again until the game says
                 the character is blocking (2.5.1): the game throws away a
                 block press that arrives during a punch's end lag, and its
                 own client re-sends it every frame for that reason. One
                 press was why it often didn't block.
      moves      the move's own Tool ("Console Move")
      awakening  KeyPress G
    Dashes still use a simulated Q, because the game's own dash code moves
    the character; each dash is checked (the game marks a dashing character,
    and a dash is fast), and after two that didn't happen dashes switch to a
    dash message plus a push. Jumping sets the humanoid's Jump directly.
    If punches sent as messages start no punch animation, the M1 watchdog
    falls back to clicks and taps; moves fall back to the keys the same way.
    A method that has worked is never switched away from (2.6.1): up to
    2.6.0, being comboed (presses that start nothing while it is held and
    losing health) made the watchdog switch from the working punch message
    to screen clicks, and from then on its punches went nowhere.
    Debug tab: M1 method, Block / moves / awakening, Dash method. Copy
    diagnostics shows which route is in use and how many messages went out.

  IT USED TO SWITCH ITSELF OFF
    Two causes, both fixed: its own punch click could land on the open menu
    or the AI button, and its own W/A/S/D/Space presses could be read as you
    taking control. Now a button ignores a press only when the AI's own
    click landed on that button, a menu it can't locate on screen is hidden
    before it punches (on phones the menu hides when you switch the AI on:
    MENU brings it back), and on phones key presses never count as taking
    control. Also: a hotkey press made by the AI itself never counts and the
    AI's own keys can't be picked as hotkeys (the menu re-binds a hotkey when
    you tap its row and press a key: the AI's next key press would have been
    taken, and from then on every block or dash switched it off); hotkeys
    can't be re-bound on a phone; a tap that fires twice flips it once; and
    no key is sent after it has been switched off.
    If it ever goes off again, the panel shows what did it ("Off: ..."), and
    Debug tab -> Copy diagnostics has the whole on/off history.

  CAMERA (Camera tab, or Humanize on the Main tab)
    Lock     the view snaps onto the target (default).
    Natural  no lock: the view turns toward the target the way a person
             moves the camera. Nothing while the target is near the middle,
             a short reaction delay when it drifts out, then a turn at a
             limited speed that settles a little off centre.
    Off      you move the camera.
    Humanize switches on the natural camera, a person's reaction time
    (120 ms, notices 96% of attacks) and a limited turning speed for the
    character.

  PUNCH TRAP MODE (T key, PUNCH TRAP button, or Main tab)
    Stays glued to the target and keeps them in hitstun:
    * M1, M1, 3rd M1 with a jump, slam: a true downslam, so no ragdoll cancel.
      With an extender ready, two strings are bridged with it and a dash.
    * While they're down it stands over them. As they stand up (0.5 s of stun
      immunity) it slams them on the get-up frame if its string is still at
      3; C-dashes or side dashes round to their back if they come up
      guarding; else forward dashes into them (a dash goes through the
      immunity).
    * Baits a ready counter (feints, pokes from range) before the first punch.
    * Chases with a forward dash when they get out.
    * Respects awakenings: keeps away until they run out, and never hits The
      Strongest Hero in Serious Mode (an invisible Death Counter).
    * Never presses a move the hotbar shows on cooldown.
    * Debug tab -> Input test: press each control once to check that the
      game feels the AI's presses on your device.

  HOW TO RUN IT
    Paste the WHOLE file into your executor (Delta, etc.) and execute it, in
    The Strongest Battlegrounds. The last line of the file is a comment that
    starts with "-- END OF UndyingHeroAI.lua": if your copy doesn't end with
    it, the copy was cut off and nothing will run.
    Or use the one-line loader from the README.

  WHAT YOU SEE WHEN IT STARTS
    * A small box at the top says what it is doing ("starting...", "downloading
      the WindUI menu", ...) and disappears when it is ready.
    * A small button panel on the left: AI, FIGHT MODE, PUNCH TRAP, FRIEND MY TARGET,
      TARGET and MENU (opens the WindUI window). It is there on phones and PCs,
      so there is always something on screen. Drag it by its title, fold it
      with "-", hide it from the Main tab.
    * The WindUI window (RightShift on PC, MENU button on phones). WindUI is
      downloaded from two places in turn; if both fail, the panel grows extra
      buttons (cam lock, pick player, add / remove friend) and is the menu.
      To skip WindUI completely, run  getgenv().UndyingHeroAI_NoWindUI = true
      before the script.
    * If something breaks while starting, a red box says which step failed and
      why, with a "Copy error" button. Once it is running, Debug tab ->
      "Copy diagnostics" copies a report of what worked and what didn't.

  FILE LAYOUT
    SECTION 1  BRAIN    pure Lua, no Roblox APIs. Decides what to do.
                        (The web test arena extracts this section between the
                        @@BRAIN markers and runs it unchanged, so the arena
                        tests exactly the code that runs in-game.)
    SECTION 2  RUNTIME  Roblox side: menus, perception, camera, movement,
                        key presses. Turns the brain's "intent" into input.
                        Runs inside a protected main() with the error box.

  HOTKEYS (defaults, rebindable in the UI; keyboard only)
    RightShift  show / hide the WindUI window (the panel when WindUI is off)
    P           AI on / off
    K           fight mode on / off
    T           punch trap on / off
    J           lock onto your current target (or the nearest player) / unlock
    L           mark whoever the AI is locked onto as a friend

  TARGET LOCK (LOCK button on the panel, J key, or Main tab -> Lock onto player)
    Pick one player and it fights only them until you unlock, through their
    deaths and respawns. Everyone else is still watched all the way round:
    their attacks are blocked and dodged, they are just never the target.
    Without a lock it stays on whoever it is fighting instead of re-picking:
    it only lets go when they're gone, or they've run off while someone else
    is hitting it.

  FRIENDS (Friends tab)
    Mark players as friends and the AI never targets them, never locks the
    camera on them, and holds any M1, move or Awakening that would hit one
    standing near its real target. The list is saved between runs when your
    executor supports writefile. Optionally, your Roblox friends count too.

  EXPERIMENTAL SYSTEMS (each one can be switched off in the Experimental tab)
    * Ping-compensated hit prediction (live ping + velocity + accel + dash model)
    * Hit-probability gate (uncertainty-aware commit for long cooldowns)
    * Enemy model: reads actions/animations, tracks their dash / evasive /
      counter cooldowns locally, learns real cooldowns from observed reuse
    * Anticipation engine (order-2 n-gram of their actions + attack rhythm)
    * Tactic bandit (UCB1 learns which tactic works on each opponent)
    * Danger-field navigation (sampling planner over predicted hit zones)
    * Wall-combo routing (positions so knockback pins them into a wall)
    * Time-to-kill focus targeting, weighted by who is actually threatening it
    * Meat-shield positioning (free-for-all: keeps its target between itself
      and the other attackers so their shots hit the target instead)
    * Undying insurance (holds Awakening while healthy so the death-awakening
      revive is live when HP gets low; spends it if held too long)
    * Trade check (never starts an M1 into an enemy swing that lands first)
    * Move confirmation (reads its own animations; a press the game ate is
      refunded instead of leaving the AI waiting on a move that never came)
    * Director camera (cinematic framing for recording videos)

  Use it in a private server with people who agreed to fight it. Running
  third-party scripts is against Roblox's Terms of Use and can get an account
  banned; that risk is yours.
================================================================================
]]

--==============================================================================
--  SECTION 1 :: BRAIN  (pure Lua: Luau, Lua 5.1 and Lua 5.3 compatible)
--  Rules for this section: no Roblox globals, no `//`, no `goto`, no
--  `continue`, no compound assignment, no bit ops, no math.clamp.
--==============================================================================
local Brain = (function()
--@@BRAIN_BEGIN
local Brain = {}
Brain.__index = Brain
Brain.VERSION = "3.4.0-exp"

local sqrt, abs, floor, exp, log = math.sqrt, math.abs, math.floor, math.exp, math.log
local cos, sin = math.cos, math.sin
local HUGE = math.huge

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function hyp(x, z) return sqrt(x * x + z * z) end

local function unit(x, z)
  local l = sqrt(x * x + z * z)
  if l < 1e-6 then return 0, 0, 0 end
  return x / l, z / l, l
end

local function lerp(a, b, t) return a + (b - a) * t end

-- true for an ordinary number (not nil, NaN or +-infinity)
local function fin(x) return type(x) == "number" and x == x and x > -HUGE and x < HUGE end

-- Attack kinds the brain knows. Anything else (a typo in AnimDB, "projectile",
-- "bullet", ...) is mapped onto one of these so no branch meets a kind it can't handle.
local KIND_ALIASES = { projectile = "ranged", bullet = "ranged", shot = "ranged", laser = "beam" }
local function normKind(k)
  k = KIND_ALIASES[k] or k
  if k == "melee" or k == "ranged" or k == "beam" or k == "grab" or k == "ult" then return k end
  return "melee"
end

-- Standard normal CDF (Abramowitz & Stegun 7.1.26, |error| < 1.5e-7).
local function phi(x)
  local sign = 1
  if x < 0 then sign = -1; x = -x end
  local t = 1 / (1 + 0.3275911 * x / 1.4142135623730951)
  local poly = ((((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t
  return 0.5 * (1 + sign * (1 - poly * exp(-(x * x) / 2)))
end

-- Deterministic Park-Miller RNG on doubles (identical in Luau and Lua 5.3).
local function makeRng(seed)
  local s = (floor(abs(tonumber(seed) or 1)) % 2147483646) + 1.0
  return function()
    s = (s * 16807.0) % 2147483647.0
    return s / 2147483647.0
  end
end

-- 16 compass directions for the navigation sampler (index 0 = stand still).
local DIRS = {}
for i = 1, 16 do
  local a = (i - 1) / 16 * 6.283185307179586
  DIRS[i] = { cos(a), sin(a) }
end

--------------------------------------------------------------------------------
-- Character data. Damage is % of 100 HP, cooldowns in seconds; windup, range
-- and lock are tuning estimates.
--
-- The brain picks moves by ROLE, so it can play any character it has a kit for:
--   counter   counter stance: thrown when a melee attack is about to land
--   poke      ranged: used from distance, into counter stances, while kiting
--   gap       gap closer (charge / lunge / teleport) used while approaching
--   gb        breaks or ignores a block
--   ext       combo extender, thrown after M1s while the target is stunned
--   fin       combo finisher
--   otg       hits a downed (ragdolled) target
--   breakout  clears space when it has been stuck blocking
--   execute   finishes a low-HP target within closeRange
--   grab      command grab (goes through block, close range)
--   buff      a toggle switched on once per life (Sorcerer's Infinity)
-- Optional per move: minRange (closest distance it's thrown from while
-- approaching), noRoll (approach use isn't left to chance), iframes, armor,
-- safe (safe on block), uncounterable (basic counters can't catch it),
-- reflects (a counter that bounces projectiles back), oneUse (awakened
-- one-shot moves), repress (seconds until the key is pressed a second time,
-- for two-press moves).
-- Per kit: twisted (the 4th M1 launches up, so the Twisted dash catch works),
-- noSlam (no downslam), noAura / noAwakening, endsOnMove (the awakening ends
-- after one move), alias (another name for the character).
-- Move names are the exact in-game names: the game gives you one Tool per move,
-- named after it, so the names tell which character you (and others) play.
-- A kit may list its own combo routes (slot numbers) and approach order;
-- anything missing is built from the roles by Brain.prepareKit.
--------------------------------------------------------------------------------
Brain.KITS = {
  -- Undying Hero (Zombieman). Both M1 finals launch upward, so Twisted works.
  UndyingHero = {
    name = "Undying Hero", based = "Zombieman", awakenName = "Unkillable", twisted = true,
    reviveOnAwaken = true,   -- the death awakening revives: worth holding the bar
    m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.34, comboLength = 4, comboReset = 1.1,
    stringCooldown = 1.0,  -- M1s lock out for about a second after the 4th hit
    finisherTime = 0.45,   -- the 4th M1's animation (the lockout starts after it)
    moves = {
      { key = "b1", slot = 1, name = "Grave Maker",   cd = 16,   windup = 0.38, range = 7.5, lock = 1.3,
        unblockable = true, hitsRagdoll = true, melee = true, aoe = true, ext = true, otg = true, breakout = true },
      { key = "b2", slot = 2, name = "Blast Breaker", cd = 22,   windup = 0.20, range = 26,  lock = 1.3,
        projectileSpeed = 110, ranged = true, hitsRagdoll = true, poke = true, fin = true },
      { key = "b3", slot = 3, name = "Point Blank",   cd = 18.5, windup = 0.05, range = 18,  lock = 1.0,
        chargeSpeed = 55, breaksGuard = true, hitsRagdoll = true, melee = true, gap = true, gb = true, fin = true },
      { key = "b4", slot = 4, name = "Crossfire",     cd = 22,   windup = 0.0,  range = 8,   lock = 1.0,
        counter = true },
    },
    -- Awakening ("Unkillable"). The awakened hotbar isn't documented: verify in-game.
    awakened = {
      { key = "a1", slot = 1, name = "Sky High",       cd = 16, windup = 0.30, range = 7,  lock = 1.2, melee = true, ext = true },
      { key = "a2", slot = 2, name = "Stay Put",       cd = 18, windup = 0.35, range = 10, lock = 1.2,
        melee = true, aoe = true, unblockable = true, ext = true },
      { key = "a3", slot = 3, name = "Devastation",    cd = 27, windup = 0.45, range = 40, lock = 1.8,
        closeRange = 8, projectileSpeed = 140, poke = true, minRange = 10, noRoll = true, execute = true },
      { key = "a4", slot = 4, name = "Phantom Frenzy", cd = 17, windup = 0.20, range = 14, lock = 1.5,
        chargeSpeed = 60, unblockable = true, melee = true, iframes = true, gap = true, minRange = 0, noRoll = true },
    },
    awakenDuration = 50,
    approach = { 3, 2 }, approachAwk = { 3, 4 },
    -- Combo routes. Steps: {"m1"} | {"wait", s} | {"dash", dir} | {"skill", slot, fallbackSlot...}
    --   | {"jump"} | {"slam"} (the M1 in the air after a jump: a downslam, goes through block)
    -- M1 steps that can't happen (ragdolled target, string cooldown) are skipped,
    -- so every route ends on a skill instead of dead inputs.
    routes = {
      short    = { {"m1"}, {"m1"}, {"m1"}, {"m1"} },
      -- "Twisted" tech: after the 4th M1, wait a beat and front dash to catch them
      -- from below, then extend with a skill while they're still stunned.
      twisted  = { {"m1"}, {"m1"}, {"m1"}, {"m1"}, {"wait", 0.18}, {"dash", "front"}, {"skill", 1, 3} },
      -- Full dump: only when their evasive is down (nothing can break it).
      -- 3 M1s -> Grave Maker loop -> dash catch -> 3 M1s -> Point Blank / Blast Breaker.
      dump     = { {"m1"}, {"m1"}, {"m1"}, {"skill", 1}, {"wait", 0.3}, {"dash", "front"},
                   {"m1"}, {"m1"}, {"m1"}, {"skill", 3, 2} },
      -- Guard break: unblockable Grave Maker, dash catch, string, finisher.
      breaker  = { {"skill", 1}, {"wait", 0.3}, {"dash", "front"}, {"m1"}, {"m1"}, {"m1"}, {"skill", 3, 2} },
      awakened = { {"m1"}, {"m1"}, {"m1"}, {"skill", 1, 2}, {"wait", 0.2}, {"skill", 4}, {"skill", 3} },
    },
  },

  -- The Strongest Hero (Saitama). Fast M1s, no ranged moves, no counter.
  StrongestHero = {
    name = "The Strongest Hero", based = "Saitama", alias = "Bald Hero", awakenName = "Serious Mode",
    noAura = true, endsOnMove = true,   -- Serious Mode: no aura, over after one move
    m1Range = 5.0, m1Windup = 0.10, m1Interval = 0.30,
    moves = {
      { name = "Normal Punch",        cd = 20, windup = 0.55, range = 7, lock = 1.4, melee = true,
        unblockable = true, gb = true, fin = true },
      { name = "Consecutive Punches", cd = 15, windup = 0.12, range = 6, lock = 1.2, melee = true,
        hitsRagdoll = true, ext = true, otg = true },
      { name = "Shove",               cd = 10, windup = 0.15, range = 6, lock = 0.7, melee = true,
        unblockable = true, gb = true, ext = true, breakout = true, reflects = true },
      { name = "Uppercut",            cd = 20, windup = 0.35, range = 6, lock = 1.0, melee = true,
        unblockable = true, hitsRagdoll = true, otg = true, ext = true },
    },
    -- Serious Mode: one move and it's over. Death Counter is invisible and kills
    -- whoever hits you within 10 s.
    awakened = {
      { name = "Death Counter",          cd = 600, windup = 0,   range = 60, lock = 1.0, counter = true, oneUse = true },
      { name = "Table Flip",             cd = 600, windup = 0.3, range = 14, lock = 8.5, aoe = true, iframes = true,
        fin = true, execute = true, closeRange = 12, oneUse = true },
      { name = "Serious Punch",          cd = 600, windup = 1.5, range = 30, lock = 9.5, aoe = true, iframes = true,
        fin = true, oneUse = true },
      { name = "Omni-Directional Punch", cd = 600, windup = 0.3, range = 9,  lock = 6,   grab = true, iframes = true,
        fin = true, execute = true, closeRange = 8, oneUse = true },
    },
    awakenDuration = 120,
    routes = {
      -- 2 M1 + Consecutive Punches + M1 + Normal Punch (the wiki's starter combo)
      dump     = { {"m1"}, {"m1"}, {"skill", 2}, {"m1"}, {"skill", 1, 4} },
      breaker  = { {"skill", 3}, {"m1"}, {"m1"}, {"m1"}, {"skill", 1, 4, 2} },
      awakened = { {"m1"}, {"m1"}, {"m1"}, {"skill", 4, 2, 3} },
    },
  },

  -- Hero Hunter (Garou). Close-range grappler; the 4th M1 launches up (Twisted).
  HeroHunter = {
    name = "Hero Hunter", based = "Garou", awakenName = "Rampage", twisted = true,
    m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.32,
    moves = {
      { name = "Flowing Water",           cd = 17, windup = 0.30, range = 10, lock = 1.6, melee = true, chargeSpeed = 50,
        hitsRagdoll = true, armor = true, ext = true, gap = true, minRange = 6 },
      { name = "Lethal Whirlwind Stream", cd = 20, windup = 0.20, range = 8,  lock = 1.4, melee = true,
        hitsRagdoll = true, ext = true, otg = true, fin = true },
      { name = "Hunter's Grasp",          cd = 15, windup = 0.20, range = 6,  lock = 1.2, melee = true,
        unblockable = true, hitsRagdoll = true, gb = true, ext = true, otg = true },
      { name = "Prey's Peril",            cd = 17, windup = 0,    range = 8,  lock = 1.0, counter = true, reflects = true },
    },
    awakened = {
      { name = "Water Stream Cutting Fist", alias = "Water Stream Rock Smashing", cd = 8.5, windup = 0.15, range = 7, lock = 1.4,
        melee = true, unblockable = true, hitsRagdoll = true, ext = true, otg = true },
      { name = "The Final Hunt",            cd = 600, windup = 0.15, range = 8,  lock = 3,   melee = true, armor = true,
        unblockable = true, fin = true, execute = true, closeRange = 8, oneUse = true },
      { name = "Rock Splitting Fist",       cd = 14,  windup = 0.20, range = 7,  lock = 1.4, melee = true, armor = true,
        gb = true, breakout = true, ext = true },
      { name = "Crushed Rock",              cd = 9.5, windup = 0.40, range = 16, lock = 1.6, chargeSpeed = 55,
        grab = true, gap = true, minRange = 5 },
    },
    awakenDuration = 49,
  },

  -- Hero Hunter's Monster Form (picked from the star next to Hero Hunter).
  MonsterForm = {
    name = "Hero Hunter (Monster Form)", based = "Monster Garou", alias = "Monster Form",
    awakenName = "Limit Breaker", twisted = true,
    m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.32,
    moves = {
      { name = "Doom Dive",     cd = 25, windup = 0.45, range = 16, lock = 1.6, unblockable = true, hitsRagdoll = true,
        gap = true, otg = true, minRange = 8, repress = 0.45 },   -- 1st press leaps back, 2nd press dives
      { name = "Crowd Buster",  cd = 22, windup = 0.35, range = 14, lock = 1.8, chargeSpeed = 50, hitsRagdoll = true,
        gap = true, ext = true, minRange = 6 },
      { name = "Hammer Heel",   cd = 20, windup = 0.35, range = 6,  lock = 1.0, melee = true, unblockable = true,
        hitsRagdoll = true, gb = true, otg = true, ext = true },
      { name = "Binding Cloth", cd = 20, windup = 0.20, range = 9,  lock = 1.4, ext = true, fin = true },
    },
    awakened = {
      { name = "Hunter's Mark",    cd = 22, windup = 0.2, range = 9,  lock = 2,   melee = true, iframes = true,
        gap = true, fin = true, minRange = 0 },
      { name = "Great Fajin",      cd = 21, windup = 0.6, range = 30, lock = 1.6, chargeSpeed = 60, iframes = true,
        poke = true, minRange = 8 },
      { name = "God Slayer",       cd = 27, windup = 0.4, range = 12, lock = 2.5, iframes = true, aoe = true,
        fin = true, execute = true, closeRange = 10 },
      { name = "Sky Ripping Fist", cd = 17, windup = 0.3, range = 12, lock = 1.6, armor = true, gap = true,
        ext = true, minRange = 4 },
    },
    awakenDuration = 50,
  },

  -- Destructive Cyborg (Genos). Mid-range zoner; most moves are safe on block.
  DestructiveCyborg = {
    name = "Destructive Cyborg", based = "Genos", awakenName = "Maximum Energy Output",
    m1Range = 5.5, m1Windup = 0.13, m1Interval = 0.36,
    moves = {
      { name = "Machine Gun Blows", cd = 15,   windup = 0.15, range = 7,  lock = 1.5, melee = true, hitsRagdoll = true,
        ext = true, otg = true, fin = true },   -- stuns you if blocked: never into a guard
      { name = "Ignition Burst",    cd = 17,   windup = 0.25, range = 14, lock = 1.2, chargeSpeed = 55, hitsRagdoll = true,
        gap = true, ext = true, otg = true, safe = true },
      { name = "Blitz Shot",        cd = 25,   windup = 0.35, range = 60, lock = 1.0, projectileSpeed = 90, ranged = true,
        hitsRagdoll = true, poke = true, otg = true, safe = true },
      { name = "Jet Dive",          cd = 17.5, windup = 0.40, range = 12, lock = 1.4, aoe = true, gap = true,
        fin = true, safe = true, minRange = 5 },
    },
    awakened = {
      { name = "Thunder Kick",        cd = 15,   windup = 0.2, range = 8,  lock = 2, melee = true, armor = true, ext = true, fin = true },
      { name = "Speedblitz Dropkick", cd = 20,   windup = 0.4, range = 30, lock = 2, chargeSpeed = 80, iframes = true,
        gap = true, minRange = 6 },
      { name = "Flamewave Cannon",    cd = 24.8, windup = 0.5, range = 50, lock = 2, projectileSpeed = 200, ranged = true, poke = true },
      { name = "Incinerate",          cd = 600,  windup = 0.8, range = 30, lock = 3, armor = true, aoe = true,
        execute = true, closeRange = 14, oneUse = true },
    },
    awakenDuration = 47,
  },

  -- Deadly Ninja (Speed-o'-Sound Sonic). Hit and run; about 1 s wind-up on most moves.
  DeadlyNinja = {
    name = "Deadly Ninja", based = "Speed-o'-Sound Sonic", awakenName = "Can You Even See Me?",
    m1Range = 6.0, m1Windup = 0.15, m1Interval = 0.34,
    moves = {
      { name = "Flash Strike",       cd = 17.5, windup = 0.9, range = 25, lock = 1.4, chargeSpeed = 70,
        gap = true, fin = true, minRange = 8 },
      { name = "Whirlwind Kick",     cd = 20,   windup = 0.4, range = 12, lock = 1.3, breaksGuard = true, gb = true, ext = true },
      { name = "Scatter",            cd = 21,   windup = 0.9, range = 12, lock = 1.6, ext = true, safe = true },
      { name = "Explosive Shuriken", cd = 17.6, windup = 0.9, range = 50, lock = 1.2, projectileSpeed = 80, ranged = true,
        hitsRagdoll = true, poke = true, otg = true },
    },
    awakened = {
      { name = "Twinblade Rush",       cd = 20,   windup = 0.1, range = 25, lock = 2.5, chargeSpeed = 90, armor = true,
        gap = true, fin = true, minRange = 0, noRoll = true },
      { name = "Straight On",          cd = 16.8, windup = 0.3, range = 30, lock = 3.5, gap = true, minRange = 10, repress = 0.8 },
      { name = "Carnage",              cd = 25.2, windup = 0.5, range = 30, lock = 2,   aoe = true, hitsRagdoll = true,
        poke = true, otg = true },
      { name = "Fourfold Flashstrike", cd = 25.2, windup = 0.6, range = 25, lock = 2,   armor = true, fin = true, ext = true },
    },
    awakenDuration = 42,
  },

  -- Brutal Demon (Metal Bat). Slowest M1s; the 4th M1 is already a (blockable) slam.
  BrutalDemon = {
    name = "Brutal Demon", based = "Metal Bat", awakenName = "Pumped Up", noSlam = true,
    m1Range = 6.5, m1Windup = 0.13, m1Interval = 0.42,
    moves = {
      { name = "Homerun",    cd = 17.7, windup = 0.25, range = 7,  lock = 1.4, melee = true, unblockable = true,
        hitsRagdoll = true, gb = true, otg = true, fin = true },
      { name = "Beatdown",   cd = 23,   windup = 0.30, range = 10, lock = 1.6, melee = true, chargeSpeed = 40,
        hitsRagdoll = true, ext = true, gap = true, minRange = 6 },
      { name = "Grand Slam", cd = 20,   windup = 0.45, range = 16, lock = 1.4, aoe = true, unblockable = true,
        hitsRagdoll = true, gb = true, otg = true, gap = true, minRange = 8 },
      { name = "Foul Ball",  cd = 23,   windup = 0.35, range = 30, lock = 1.4, projectileSpeed = 70, ranged = true, poke = true },
    },
    awakened = {
      { name = "Savage Tornado",      cd = 17,  windup = 0.5, range = 10, lock = 2.5, armor = true, unblockable = true,
        aoe = true, breakout = true, ext = true },
      { name = "Brutal Beatdown",     cd = 30,  windup = 0.4, range = 10, lock = 3,   armor = true, unblockable = true,
        fin = true, ext = true },
      { name = "Strength Difference", cd = 62,  windup = 0.4, range = 20, lock = 3,   armor = true, breaksGuard = true,
        chargeSpeed = 60, gap = true, fin = true, execute = true, closeRange = 12, minRange = 5 },
      { name = "Death Blow",          cd = 600, windup = 0,   range = 6,  lock = 2,   counter = true, oneUse = true },
    },
    awakenDuration = 47,
  },

  -- Blade Master (Atomic Samurai). Slow M1 startup, a counter in the base kit.
  BladeMaster = {
    name = "Blade Master", based = "Atomic Samurai", awakenName = "Scorching Blade",
    m1Range = 6.5, m1Windup = 0.16, m1Interval = 0.36,
    moves = {
      { name = "Quick Slice",          cd = 20,   windup = 0.20, range = 9,  lock = 1.5, melee = true, hitsRagdoll = true,
        ext = true, otg = true, fin = true },
      { name = "Atmos Cleave",         cd = 22,   windup = 0.50, range = 8,  lock = 2.0, aoe = true, breaksGuard = true,
        hitsRagdoll = true, gb = true, breakout = true, ext = true },
      { name = "Pinpoint Cut",         cd = 17,   windup = 0.25, range = 14, lock = 1.3, chargeSpeed = 55, breaksGuard = true,
        gb = true, gap = true, minRange = 6 },
      { name = "Split Second Counter", cd = 17.4, windup = 0,    range = 40, lock = 1.0, counter = true },
    },
    awakened = {
      { name = "Sunset",       cd = 15,   windup = 0.5, range = 20, lock = 3, unblockable = true, armor = true,
        gap = true, fin = true, minRange = 4 },
      { name = "Solar Cleave", cd = 15.2, windup = 0.3, range = 30, lock = 2, chargeSpeed = 70, unblockable = true,
        armor = true, gap = true, minRange = 6 },
      { name = "Sunrise",      cd = 20,   windup = 0.4, range = 12, lock = 2.5, unblockable = true, ext = true, fin = true },
      { name = "Atomic Slash", cd = 600,  windup = 0.8, range = 25, lock = 3, armor = true, uncounterable = true,
        execute = true, closeRange = 20, oneUse = true },
    },
    awakenDuration = 50,
  },

  -- Wild Psychic (Tatsumaki). Fastest M1 startup; ranged pulls and a tornado.
  WildPsychic = {
    name = "Wild Psychic", based = "Tatsumaki", awakenName = "Berserk",
    m1Range = 5.5, m1Windup = 0.09, m1Interval = 0.30,
    moves = {
      { name = "Crushing Pull",  cd = 22, windup = 0.30, range = 30, lock = 1.4, ranged = true, hitsRagdoll = true,
        uncounterable = true, poke = true, otg = true, ext = true, minRange = 4 },
      { name = "Windstorm Fury", cd = 20, windup = 0.30, range = 18, lock = 1.0, projectileSpeed = 20, hitsRagdoll = true,
        uncounterable = true, safe = true, poke = true, ext = true, otg = true, minRange = 3 },
      { name = "Stone Coffin",   cd = 25, windup = 0.40, range = 30, lock = 1.2, aoe = true, hitsRagdoll = true,
        safe = true, poke = true, otg = true, fin = true },
      { name = "Expulsive Push", cd = 19, windup = 0.20, range = 14, lock = 1.4, unblockable = true, gb = true,
        fin = true, repress = 0.6 },   -- press again to explode
    },
    awakened = {
      { name = "Cosmic Strike",    cd = 30,  windup = 0.3, range = 20, lock = 2.5, iframes = true, aoe = true,
        breakout = true, poke = true, minRange = 0 },
      { name = "Psychic Ricochet", cd = 15,  windup = 0.2, range = 8,  lock = 2.5, grab = true, ext = true, fin = true },
      { name = "Terrible Tornado", cd = 600, windup = 0.4, range = 30, lock = 4,   iframes = true, execute = true,
        closeRange = 25, oneUse = true },
      { name = "Sky Snatcher",     cd = 17,  windup = 0.3, range = 25, lock = 2,   chargeSpeed = 60, unblockable = true,
        gap = true, minRange = 6 },
    },
    awakenDuration = 53,
  },

  -- Martial Artist (Suiryu). Neutral-game specialist, short range.
  MartialArtist = {
    name = "Martial Artist", based = "Suiryu", awakenName = "Dragon's Descent",
    m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.32,
    moves = {
      { name = "Bullet Barrage", cd = 20, windup = 0.20, range = 7,  lock = 1.6, melee = true, hitsRagdoll = true,
        ext = true, otg = true, fin = true },
      { name = "Vanishing Kick", cd = 23, windup = 0.20, range = 16, lock = 1.2, chargeSpeed = 60, unblockable = true,
        hitsRagdoll = true, gap = true, gb = true, otg = true, minRange = 6, repress = 0.7 },
      { name = "Whirlwind Drop", cd = 15, windup = 0.30, range = 7,  lock = 1.2, aoe = true, safe = true,
        breakout = true, ext = true },
      { name = "Head First",     cd = 20, windup = 0.25, range = 6,  lock = 1.6, melee = true, breaksGuard = true,
        hitsRagdoll = true, gb = true, otg = true, fin = true },
    },
    awakened = {
      { name = "Grand Fissure",          cd = 16,  windup = 0.3, range = 18, lock = 2, unblockable = true, uncounterable = true,
        poke = true, gap = true, minRange = 3 },
      { name = "Twin Fangs",             cd = 15,  windup = 0.3, range = 12, lock = 2, armor = true, unblockable = true,
        hitsRagdoll = true, gap = true, ext = true, otg = true, minRange = 3 },
      { name = "Earth Splitting Strike", cd = 30,  windup = 0.4, range = 30, lock = 3, poke = true, fin = true, minRange = 8 },
      { name = "Last Breath",            cd = 600, windup = 1.2, range = 25, lock = 4, armor = true, uncounterable = true,
        execute = true, closeRange = 20, oneUse = true },
    },
    awakenDuration = 42,
  },

  -- Tech Prodigy (Child Emperor). Zoning; the final M1 launches up (Twisted).
  TechProdigy = {
    name = "Tech Prodigy", based = "Child Emperor", awakenName = "Iron Giant", twisted = true,
    m1Range = 5.5, m1Windup = 0.14, m1Interval = 0.32,
    moves = {
      { name = "Weboom",        cd = 18.3, windup = 0.25, range = 40, lock = 1.0, projectileSpeed = 40, ranged = true,
        hitsRagdoll = true, uncounterable = true, poke = true, otg = true, ext = true },
      { name = "Plasma Cannon", cd = 20.7, windup = 0.55, range = 60, lock = 1.4, projectileSpeed = 150, ranged = true,
        unblockable = true, hitsRagdoll = true, poke = true, fin = true },
      { name = "Trinity Tear",  cd = 19.5, windup = 0.30, range = 14, lock = 1.8, chargeSpeed = 40, hitsRagdoll = true,
        gap = true, ext = true, otg = true, fin = true, minRange = 5 },
      { name = "Twin Burst",    cd = 21.5, windup = 0.20, range = 20, lock = 1.4, ranged = true, hitsRagdoll = true,
        uncounterable = true, ext = true, otg = true },
    },
    awakened = {
      { name = "Photon Edge", cd = 8,   windup = 0.2, range = 10, lock = 2,   armor = true, unblockable = true,
        ext = true, fin = true, gb = true },
      { name = "Photon Dive", cd = 25,  windup = 0.6, range = 25, lock = 2.5, iframes = true, aoe = true,
        gap = true, fin = true, minRange = 6 },
      { name = "Conquest",    cd = 600, windup = 0.3, range = 12, lock = 4,   armor = true, grab = true,
        execute = true, closeRange = 10, oneUse = true },
      { name = "Missiles",    cd = 23,  windup = 0.5, range = 60, lock = 2,   armor = true, unblockable = true,
        ranged = true, poke = true },
    },
    awakenDuration = 86,
  },

  -- KJ (KJ's Final Ride). Fastest M1s; 32% wall combo.
  KJ = {
    name = "KJ", based = "KJ's Final Ride", awakenName = "20 Series", noAura = true, endsOnMove = true,
    m1Range = 5.5, m1Windup = 0.08, m1Interval = 0.28,
    moves = {
      { name = "Ravage",          cd = 17.5, windup = 0.20, range = 7,  lock = 1.8, melee = true, unblockable = true,
        hitsRagdoll = true, gb = true, fin = true, ext = true, otg = true },
      { name = "Swift Sweep",     cd = 15,   windup = 0.15, range = 7,  lock = 1.2, melee = true, unblockable = true,
        hitsRagdoll = true, gb = true, ext = true, otg = true },
      { name = "Collateral Ruin", cd = 23,   windup = 0.10, range = 10, lock = 1.0, armor = true, unblockable = true,
        uncounterable = true, aoe = true, breakout = true, ext = true },
      { name = "Spiraling Storm", cd = 22.5, windup = 0,    range = 8,  lock = 1.0, counter = true },
    },
    awakened = {
      { name = "Stoic Bomb",           cd = 600, windup = 0.5, range = 25, lock = 3, iframes = true, aoe = true,
        gap = true, fin = true, minRange = 6, oneUse = true },
      { name = "20-20-20 Dropkick",    cd = 600, windup = 0.2, range = 40, lock = 3, chargeSpeed = 120, iframes = true,
        uncounterable = true, gap = true, execute = true, closeRange = 30, minRange = 4, oneUse = true },
      { name = "Five Seasons",         cd = 600, windup = 0.3, range = 40, lock = 4, iframes = true,
        execute = true, closeRange = 30, oneUse = true },
      { name = "Unlimited Flex Works", cd = 600, windup = 0.1, range = 12, lock = 4, iframes = true,
        execute = true, closeRange = 10, oneUse = true },
    },
    awakenDuration = 120,
  },

  -- Sorcerer (Satoru Gojo). Private servers only; no awakening. Infinity is a
  -- toggle: it's switched on once per life and left on.
  Sorcerer = {
    name = "Sorcerer", based = "Satoru Gojo", noAwakening = true,
    m1Range = 5.0, m1Windup = 0.10, m1Interval = 0.34,
    moves = {
      { name = "Infinity", cd = 1,  windup = 0.1, range = 0,  lock = 0.4, buff = true },
      { name = "Repulse",  cd = 6,  windup = 0.3, range = 60, lock = 1.0, projectileSpeed = 250, ranged = true,
        unblockable = true, uncounterable = true, poke = true, fin = true, execute = true, closeRange = 40 },
      { name = "Erase",    cd = 10, windup = 0.5, range = 30, lock = 1.4, projectileSpeed = 60, ranged = true,
        unblockable = true, uncounterable = true, poke = true },
      { name = "Attract",  cd = 10, windup = 0.3, range = 20, lock = 1.6, unblockable = true, gap = true,
        ext = true, minRange = 4 },
    },
  },
}

-- Default cooldowns assumed for opponents' resources until we learn better.
Brain.ENEMY_CD = { dash = 4.5, side = 2.0, evasive = 20, counter = 15, skill = 8, ranged = 6, grab = 12, beam = 14, ult = 600 }

-- Actions that hurt.
local ATTACK = { m1 = true, skill = true, ranged = true, ult = true, grab = true, beam = true }

-- Tactics the bandit chooses between (per opponent class).
Brain.TACTICS = {
  { name = "rush",        dist = 2.5,  aggr = 1.0,  poke = 0.25 },
  { name = "bait",        dist = 8.5,  aggr = 0.55, poke = 0.55 },
  { name = "zone",        dist = 14,   aggr = 0.75, poke = 1.0  },
  { name = "counterfish", dist = 6.0,  aggr = 0.5,  poke = 0.2  },
}

-- M1 values a kit doesn't set itself.
local M1_DEFAULTS = { m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.34, comboLength = 4, comboReset = 1.1,
                      stringCooldown = 1.0, finisherTime = 0.45, awakenDuration = 50 }
local ROLES = { "counter", "poke", "gap", "gb", "ext", "fin", "otg", "breakout", "execute", "grab", "buff" }

local function rolesOf(list)
  local r = {}
  for _, role in ipairs(ROLES) do r[role] = {} end
  for i = 1, #list do
    local mv = list[i]
    for _, role in ipairs(ROLES) do
      if mv[role] then local t = r[role]; t[#t + 1] = i end
    end
  end
  return r
end

local function concat(a, b)
  local out = {}
  for i = 1, #a do out[#out + 1] = a[i] end
  for i = 1, #b do
    local dup = false
    for j = 1, #out do if out[j] == b[i] then dup = true end end
    if not dup then out[#out + 1] = b[i] end
  end
  return out
end

local function skillStep(slots)
  if #slots == 0 then return nil end
  local st = { "skill" }
  for i = 1, #slots do st[#st + 1] = slots[i] end
  return st
end

-- Fills in everything a kit leaves out: move keys and defaults, role lists,
-- approach order and combo routes. Safe to call more than once.
--------------------------------------------------------------------------------
-- NEURAL NETWORK: a small real one (a multilayer perceptron trained by
-- backpropagation, one sample at a time), written out in plain Lua. Leaky
-- ReLU hidden layers, a sigmoid output, cross-entropy loss.
-- It is small on purpose: this runs inside the game every frame on a phone.
--------------------------------------------------------------------------------
local NN = {}
NN.__index = NN
function NN.new(sizes, rand)
  local self = setmetatable({ sizes = sizes, w = {}, b = {}, steps = 0 }, NN)
  for l = 1, #sizes - 1 do
    local nin, nout = sizes[l], sizes[l + 1]
    local W, B = {}, {}
    local scale = sqrt(2 / nin)
    for j = 1, nout do
      local row = {}
      for i = 1, nin do row[i] = (rand() * 2 - 1) * scale end
      W[j], B[j] = row, 0
    end
    self.w[l], self.b[l] = W, B
  end
  return self
end
function NN:forward(x)
  local a = x
  local acts = { x }
  local layers = #self.w
  for l = 1, layers do
    local W, B = self.w[l], self.b[l]
    local out = {}
    for j = 1, #W do
      local sum = B[j]
      local row = W[j]
      for i = 1, #row do sum = sum + row[i] * a[i] end
      if l == layers then
        out[j] = 1 / (1 + exp(-clamp(sum, -30, 30)))
      elseif sum > 0 then
        out[j] = sum
      else
        out[j] = sum * 0.1
      end
    end
    a = out
    acts[l + 1] = out
  end
  self.acts = acts
  return a[1], a
end
-- one step of gradient descent on one sample (y: a number, or one per output);
-- returns what it predicted before learning. The gradient at the inputs is
-- left in self.inGrad.
function NN:train(x, y, lr)
  local p, outs = self:forward(x)
  local delta = {}
  if type(y) == "table" then
    for j = 1, #outs do delta[j] = outs[j] - (y[j] or 0) end
  else
    delta[1] = p - y
  end
  for l = #self.w, 1, -1 do
    local W, B = self.w[l], self.b[l]
    local aPrev = self.acts[l]
    local back = {}
    for i = 1, #aPrev do back[i] = 0 end
    for j = 1, #W do
      local d = delta[j]
      local row = W[j]
      for i = 1, #row do
        back[i] = back[i] + row[i] * d
        row[i] = row[i] - lr * d * aPrev[i]
      end
      B[j] = B[j] - lr * d
    end
    if l > 1 then
      for i = 1, #aPrev do
        if aPrev[i] <= 0 then back[i] = back[i] * 0.1 end
      end
    end
    delta = back
  end
  self.inGrad = delta
  self.steps = self.steps + 1
  return p, outs
end
function NN:count()
  local n = 0
  for l = 1, #self.w do n = n + #self.w[l] * (#self.w[l][1] + 1) end
  return n
end
Brain.NN = NN
local NET_BASE, NET_CROWD, NET_OUT = 10, 4, 4      -- numbers per look at a player, about the crowd, and predictions

--------------------------------------------------------------------------------
-- FIGHTING STYLES: how each character is played. The combos are the sample
-- combos from the TSB wiki's Combos page and the character techs the
-- community uses, written in a short notation:
--   m   an M1                  u   mini uppercut (the 4th M1 with jump held)
--   J S true downslam: the 3rd M1 with a jump on it, then the slam in the air
--   s2  move 2 (s2,3 = move 2, or move 3 if 2 is cooling down)
--   d   forward dash           ds  side dash        w0.3  wait 0.3 s
-- A move that is on cooldown is skipped and the route carries on.
--   combo    the full combo, used when their evasive is down (they can't escape it)
--   bnb      the short safe string used the rest of the time
--   dash     what follows a forward dash that landed
--   approach moves tried on the way in, in order (shots from range, gap closers)
--   crowd    the move for two or more enemies in reach
--------------------------------------------------------------------------------
Brain.STYLES = {
  UndyingHero = { desc = "Brawler with a gun: dash in, downslam into Grave Maker, Point Blank to close, Crossfire on their swing",
    bnb = "m m J S s1", bnbLabel = "downslam into Grave Maker",
    dash = "m m J S s1", crowd = 1 },
  StrongestHero = { desc = "Pure brawler: in their face, Shove and Normal Punch go through a guard",
    combo = "m m m s2 s3 ds s4 m m m u s1", label = "Consecutive Punches, Shove, Uppercut, Normal Punch",
    bnb = "m m s2 m s1,4", bnbLabel = "Consecutive Punches into Normal Punch",
    dash = "m m m s2 s3", approach = {} },
  HeroHunter = { desc = "Rushdown: mini uppercut into Flowing Water, side dash, Lethal Whirlwind Stream (Kyoto); Prey's Peril on their swing",
    combo = "m m m u s1 s3 m ds m m m u s2 m m J S", label = "uppercut, Flowing Water, Hunter's Grasp, Whirlwind Stream",
    bnb = "m m m u s1 ds s2", bnbLabel = "Kyoto: Flowing Water, side dash, Whirlwind Stream",
    dash = "m m m u s1 ds s2", approach = { 1 } },
  MonsterForm = { desc = "Bully: downslam, Hammer Heel on the ground, Crowd Buster and Binding Cloth to keep them down",
    combo = "m m J S s3 s2 s4 m m J S s1 ds d m m m s3", label = "downslam, Hammer Heel, Crowd Buster, Binding Cloth, Doom Dive",
    bnb = "m m J S s3", bnbLabel = "downslam into Hammer Heel",
    dash = "m m J S s3 s2", approach = { 2, 1 }, crowd = 2 },
  DestructiveCyborg = { desc = "Hybrid: Blitz Shot from range, then Machine Gun Blows into Ignition Burst and Jet Dive",
    combo = "m m m s1 s2 s3 s4", label = "Machine Gun Blows, Ignition Burst, Blitz Shot, Jet Dive",
    bnb = "m m m s1 s2", bnbLabel = "Machine Gun Blows into Ignition Burst",
    dash = "m m m s1 s2", approach = { 3, 2, 4 }, crowd = 4 },
  DeadlyNinja = { desc = "Hit and run: Shuriken and Flash Strike to get in, Scatter and Whirlwind Kick to keep the string going",
    combo = "m m m s3 m m m u s4 d m m J S s2 m m J S s1", label = "Scatter, uppercut, Shuriken, downslam, Whirlwind Kick, Flash Strike",
    bnb = "m m J S s2", bnbLabel = "Whirlwind Slam: downslam into Whirlwind Kick",
    dash = "m m m s3", approach = { 4, 1 } },
  BrutalDemon = { desc = "Heavy hitter: armor through their hits, Grand Slam and Homerun break guards, Foul Ball from range",
    combo = "m m m u s3 m m m m s4 d m m m m s1 s2", label = "uppercut, Grand Slam, Foul Ball, Homerun, Beatdown",
    bnb = "m m m u s3", bnbLabel = "uppercut into Grand Slam",
    dash = "m m m u s3", approach = { 4, 3, 2 }, crowd = 3 },
  BladeMaster = { desc = "Duelist: Pinpoint Cut to get in, Quick Slice between strings, Split Second Counter on their swing",
    combo = "m m m s1 m m m s3 m m J S", label = "Quick Slice, Pinpoint Cut, downslam",
    bnb = "m m m s1", bnbLabel = "Quick Slice",
    dash = "m m m s1 m m m s3", approach = { 3 }, crowd = 2 },
  WildPsychic = { desc = "Zoner: Crushing Pull, Stone Coffin and Windstorm from range, Expulsive Push when they get close",
    combo = "m m m m s1 s2 w0.3 s3 w0.3 m m m m s4", label = "Crushing Pull, Windstorm Fury, Stone Coffin, Expulsive Push",
    bnb = "m m m m s2", bnbLabel = "Wind Sage: Windstorm Fury and keep punching inside it",
    dash = "m m m m s1", approach = { 1, 3, 2 }, crowd = 3 },
  MartialArtist = { desc = "Pressure: Vanishing Kick to get in, Bullet Barrage and Head First in the string, Whirlwind Drop on a crowd",
    combo = "m m m s1 s4 m m J S s3 s2", label = "Bullet Barrage, Head First, downslam, Whirlwind Drop, Vanishing Kick",
    bnb = "m m J S s4", bnbLabel = "downslam into Head First",
    dash = "m m m s1 s4", approach = { 2 }, crowd = 3 },
  TechProdigy = { desc = "Gadgets: Weboom and Plasma Cannon from range, Twin Burst and Trinity Tear in the string",
    combo = "m m m s4 m m J S s1 d m m m m s3 m m J S s2", label = "Twin Burst, downslam, Weboom, Trinity Tear, Plasma Cannon",
    bnb = "m m m s4", bnbLabel = "Twin Burst",
    dash = "m m m s4", approach = { 1, 2, 3 } },
  KJ = { desc = "Combo machine: mini uppercut into Swift Sweep, Ravage and Collateral Ruin; Spiraling Storm on their swing",
    combo = "m m m u s2 d m m m u s1 ds d m m m u s3", label = "uppercut, Swift Sweep, Ravage, Collateral Ruin",
    bnb = "m m m u s2", bnbLabel = "uppercut into Swift Sweep",
    dash = "m m m u s2", approach = {}, crowd = 3 },
  Sorcerer = { desc = "Zoner: Infinity up, Erase and Repulse from range, Attract to pull them into punches",
    combo = "m m m s4 m m m m s2", label = "Attract into Repulse",
    bnb = "m m m m s2", bnbLabel = "string into Repulse",
    dash = "m m m s4", approach = { 3, 2, 4 } },
}

local function styleRoute(spec)
  local steps = {}
  for tok in string.gmatch(spec, "%S+") do
    local c = string.sub(tok, 1, 1)
    if tok == "m" then steps[#steps + 1] = { "m1" }
    elseif tok == "u" then steps[#steps + 1] = { "upper" }
    elseif tok == "J" then steps[#steps + 1] = { "m1jump" }
    elseif tok == "S" then steps[#steps + 1] = { "slam" }
    elseif tok == "d" then steps[#steps + 1] = { "dash", "front" }
    elseif tok == "ds" then steps[#steps + 1] = { "dash", "side" }
    elseif c == "w" then steps[#steps + 1] = { "wait", tonumber(string.sub(tok, 2)) or 0.2 }
    elseif c == "s" then
      local st = { "skill" }
      for n in string.gmatch(string.sub(tok, 2), "%d+") do st[#st + 1] = tonumber(n) end
      if #st > 1 then steps[#steps + 1] = st end
    end
  end
  return steps
end

function Brain.prepareKit(kit)
  if type(kit) ~= "table" then return nil end
  if kit._prepared then return kit end
  for k, v in pairs(M1_DEFAULTS) do if kit[k] == nil then kit[k] = v end end
  kit.name = kit.name or "Unknown"
  kit.moves = kit.moves or {}
  if not kit.awakened or #kit.awakened == 0 then kit.awakened = kit.moves end
  local function fix(list, prefix)
    for i = 1, #list do
      local mv = list[i]
      mv.slot = mv.slot or i
      mv.key = mv.key or (prefix .. i)
      mv.name = mv.name or ("Move " .. i)
      mv.cd = tonumber(mv.cd) or 15
      mv.windup = tonumber(mv.windup) or 0.2
      mv.range = tonumber(mv.range) or 8
      mv.lock = tonumber(mv.lock) or 1.0
      if mv.grab then mv.unblockable = true end
    end
  end
  fix(kit.moves, "b")
  if kit.awakened ~= kit.moves then fix(kit.awakened, "a") end
  kit._rn = rolesOf(kit.moves)
  kit._ra = rolesOf(kit.awakened)
  local rn, ra = kit._rn, kit._ra
  -- the character's style (Brain.STYLES): its way in. Its combos are installed below.
  local style = nil
  for key, k in pairs(Brain.KITS) do
    if k == kit then style = Brain.STYLES[key] end
  end
  kit.style = style
  kit.routeLabels = {}
  if style and type(style.approach) == "table" and not kit.approach then
    local list = {}
    for i = 1, #style.approach do
      if kit.moves[style.approach[i]] then list[#list + 1] = style.approach[i] end
    end
    kit.approach = list
  end
  kit.approach = kit.approach or concat(rn.gap, rn.poke)
  kit.approachAwk = kit.approachAwk or concat(ra.gap, ra.poke)
  -- generic routes from the roles; a kit's own routes replace them by name
  local m1 = { "m1" }
  local ext = concat(rn.ext, rn.otg)
  local otg = concat(rn.otg, rn.ext)
  local fin = concat(concat(rn.fin, rn.ext), rn.gb)
  local r = { short = { m1, m1, m1, m1 } }
  local extStep, finStep, otgStep = skillStep(ext), skillStep(fin), skillStep(otg)
  -- after a forward dash lands: three punches, then a move from the hotbar
  if finStep or extStep then r.dashcombo = { m1, m1, m1, finStep or extStep } end
  if extStep then
    r.twisted = { m1, m1, m1, m1, { "wait", 0.18 }, { "dash", "front" }, extStep }
    r.dump = { m1, m1, m1, skillStep({ ext[1] }), { "wait", 0.3 }, { "dash", "front" }, m1, m1, m1, finStep or extStep }
  end
  if not kit.noSlam then
    -- 3 M1s, jump, M1 in the air: a downslam. It ragdolls and goes through
    -- block, then a move that hits downed targets follows it up.
    -- True downslam: the jump goes with the 3rd M1 so the slam (the 4th M1, in
    -- the air) lands before the 3rd hit's stun ends: no ragdoll cancel.
    r.slambreak = { m1, m1, { "m1jump" }, { "slam" } }
    -- after they stand up with our string still at 3: jump, M1 = a downslam on
    -- the get-up frame (upside-down ragdoll), then a move while they're flipped
    r.getup = { { "jump" }, { "wait", 0.12 }, { "slam" } }
    if extStep then
      -- bridge two strings with an extender and a forward dash, end on a slam
      r.trapext = { m1, m1, m1, skillStep(ext), { "wait", 0.25 }, { "dash", "front" }, m1, m1, { "m1jump" }, { "slam" } }
    end
    if otgStep then
      r.getup[#r.getup + 1] = { "wait", 0.1 }
      r.getup[#r.getup + 1] = otgStep
      r.slam = { m1, m1, { "m1jump" }, { "slam" }, { "wait", 0.12 }, otgStep }
      r.slambreak[#r.slambreak + 1] = { "wait", 0.12 }
      r.slambreak[#r.slambreak + 1] = otgStep
    end
  end
  if #rn.gb > 0 and finStep then
    r.breaker = { skillStep({ rn.gb[1] }), { "wait", 0.3 }, { "dash", "front" }, m1, m1, m1, finStep }
  end
  local aExt = skillStep(concat(ra.ext, ra.gb))
  local aFin = skillStep(concat(concat(ra.fin, ra.gap), ra.poke))
  if aExt then
    r.awakened = { m1, m1, m1, aExt, { "wait", 0.2 } }
    if aFin then r.awakened[#r.awakened + 1] = aFin end
  end
  if type(kit.routes) == "table" then
    for name, route in pairs(kit.routes) do r[name] = route end
  end
  -- the character's own combos (they replace the generic ones by name)
  if style then
    local function ok(steps)
      -- every move the route names has to exist in this kit
      for i = 1, #steps do
        if steps[i][1] == "skill" then
          for j = 2, #steps[i] do
            if not kit.moves[steps[i][j]] then return false end
          end
        end
      end
      return #steps > 0
    end
    local function install(name, spec, label)
      if type(spec) ~= "string" then return end
      local steps = styleRoute(spec)
      if kit.noSlam then
        -- no downslam for this character: the jump and the slam become plain M1s
        for i = 1, #steps do
          if steps[i][1] == "m1jump" or steps[i][1] == "slam" then steps[i] = { "m1" } end
        end
      end
      if ok(steps) then
        r[name] = steps
        kit.routeLabels[name] = label
      end
    end
    install("dump", style.combo, style.label)
    install("bnb", style.bnb, style.bnbLabel)
    install("dashcombo", style.dash, "dash landed: " .. tostring(style.bnbLabel or "punches into a move"))
  end
  kit.routes = r
  kit._prepared = true
  return kit
end

-- Looks a kit up by key, display name or the character it's based on
-- (case and spaces ignored). Returns the key and the kit.
function Brain.findKit(name)
  if type(name) ~= "string" then return nil, nil end
  local function norm(x) return (string.gsub(string.lower(tostring(x or "")), "[^%w]", "")) end
  local n = norm(name)
  if n == "" then return nil, nil end
  for key, kit in pairs(Brain.KITS) do
    if norm(key) == n or norm(kit.name) == n or norm(kit.based) == n or (kit.alias and norm(kit.alias) == n) then
      return key, kit
    end
  end
  return nil, nil
end

-- Sorted list of kit keys (for menus).
function Brain.kitList()
  local out = {}
  for key in pairs(Brain.KITS) do out[#out + 1] = key end
  table.sort(out, function(a, b) return Brain.KITS[a].name < Brain.KITS[b].name end)
  return out
end

Brain.DEFAULTS = {
  enabled = true, fightMode = true, kit = "UndyingHero", seed = 1337,
  detectRadius = 160, engageRadius = 140,
  aggression = 0.85,       -- 0..1
  reactionTime = 0.07,     -- seconds before reacting to a seen attack (raise to humanize)
  reactChance = 0.96,      -- chance to notice any single attack (humanizer)
  autoBlock = true, autoCounter = true, autoDash = true, autoEvasive = true,
  useSkills = true, useUltimate = true, useTechs = true,
  ultBlind = false,        -- host can't read the ult bar: probe G periodically
  faceTarget = true, cameraLock = true, strafe = true,
  retreatHp = 0.22, targetStickiness = 10, lockFallback = true,
  -- TSB: forward and back dash share a 5 s cooldown, side dash 2 s. The evasive
  -- (ragdoll cancel) cooldown isn't published; players put it at 20-30 s.
  frontDashCooldown = 5.0, sideDashCooldown = 2.0, evasiveCooldown = 20, ultRetryInterval = 12,
  assumedEnemyReach = 7.0, enemyWalkSpeed = 16, selfWalkSpeed = 16, dashDecay = 6,
  extraLead = 0.0,         -- extra prediction lead (s): Roblox interpolation buffer etc.
  estDps = 9, hitGate = 0.45, banditC = 0.8, episodeLength = 8, minRagdollTime = 0.45,
  enemyWindup = 0.2,       -- typical M1 windup of opponents (trade check)
  tradeCheck = true,       -- never swing into a swing that lands first
  emergencyUlt = true,     -- awaken defensively when hurt or pressured
  respectAwakened = true,  -- an awakened enemy: keep away until it wears off (or awaken too)
  expRushRead = true,      -- someone dashing straight at us is about to hit: counter / guard early
  counterReads = true,     -- throw the counter on a confident rhythm read, not only on a seen swing
  respectDist = 24,        -- how far to stay from an awakened enemy
  rushRange = 20,          -- a forward dash covers about this much ground: read it from here
  useDownslam = true,      -- 3 M1s, jump, M1: ragdolls and goes through block
  juke = false,            -- side dash in and out of their forward-dash range in neutral (1v1 only)
  curveDash = true,        -- forward dashes arc in from the side instead of a straight line
  avoidHazards = true,     -- stay out of lingering effects (tornadoes, coffins, craters)
  flankGuard = true,       -- two on one: back out until both are in front before attacking
  punchTrap = false,       -- PUNCH TRAP mode: glue to them, 3 M1s -> downslam -> dash into the wake-up, repeat
  neverIdle = true,        -- in punching range with nothing to do for a quarter second: punch
  baitCounters = false,    -- feint in and out to draw a ready counter before attacking (hovers; off: it reacts to the stance instead)
  baitLimit = 1.2,         -- seconds to feint for their counter before going in anyway
  patience = 1.5,          -- seconds to wait at range with nothing thrown before walking in
  stickyTarget = true,     -- stay on the one we're fighting instead of re-picking all the time
  targetHold = 6,          -- seconds a fresh target is kept at least
  readCounters = true,     -- a ready counter + a stand-still animation: treat it as a counter stance
  counterWait = 1.2,       -- seconds to stay off someone who may be in a counter stance
  counterFresh = 0.2,      -- our own counter is only thrown this soon after their swing starts
  useStyle = true,         -- play each character its own way (Brain.STYLES): its combos, way in, crowd move
  blockGuesses = true,     -- guard animations the host could only guess at (the Roblox host turns this off)
  simAct = false,          -- act on the simulated plan (off: it is worked out and shown only; acting on it lost arena fights)
  simWait = true,          -- with simAct: allow the plan "guard up, let them swing" (the Roblox host turns this off)
  learnLive = true,        -- train the attack-predictor network while playing
  netHidden = { 24, 16 },  -- hidden layers (the Roblox host asks for { 128, 64 })
  netHistory = 1,          -- how many past looks at a player go in (the Roblox host: 8, about 1.6 s)
  netEmbed = 0,            -- size of each player's learned fingerprint (the Roblox host: 8)
  netBudget = 2,           -- learning steps per update at most (keeps every frame cheap)
  netLook = 0.2,           -- seconds between looks at the same player
  netRate = 0.03,          -- learning rate
  simulate = true,         -- play the next exchange out many times against what is known of this player, take the best plan
  simRollouts = 300,       -- simulated exchanges per plan (3 plans) each time it decides
  think = true,            -- weigh each move's chance to land where they'll be, throw the best or none
  thinkMin = 0.15,         -- a move less likely than this to land is held (half that into an opening).
                           -- 0.35 held too many: in the arena it could no longer finish fights
  learnRoutes = true,      -- per opponent: favour the combos that have taken the most health off them
  dodgeUnblockable = true, -- a move a guard doesn't stop (grab, unblockable): dash out instead of blocking
  respectArmor = true,     -- a move with armor or i-frames (known by id or name): don't punch into it
  safeDashIn = true,       -- no forward-dash opener into a guard, a counter stance or a ready counter
  safeFourth = true,       -- don't throw the 4th punch at someone slipping out of reach (a missed 4th stuns us)
  confirmHits = true,      -- a combo only continues while its hits are landing (health dropped, or stunned / down)
  standoff = false,        -- true: the old per-tactic waiting distances (circles out of reach)
  directClose = true,      -- inside 12 studs walk straight at them: no strafing, no circling
  readDownslam = true,     -- they jump at our guard mid-string: counter or dodge the downslam
  maxBlock = 1.2,          -- longest continuous guard before dashing out of it
  flankSpace = 10,         -- how far to back out (studs)
  safeWindup = false,      -- also refuse slow moves on free targets in reach (too passive)
  -- experimental systems
  expPrediction = true, expHitGate = true, expEnemyModel = true, expAnticipation = true,
  expBandit = true, expDangerField = true, expWallRouting = true, expTTKTargeting = true,
  expMeatShield = true,    -- FFA positioning: the target screens the others' shots
  expUndyingInsurance = true, insuranceHp = 0.45,  -- hold the ult so the revive is live at low HP
}

--------------------------------------------------------------------------------
-- Construction / configuration
--------------------------------------------------------------------------------
function Brain.new(cfg)
  local self = setmetatable({}, Brain)
  self.cfg = {}
  for k, v in pairs(Brain.DEFAULTS) do self.cfg[k] = v end
  if type(cfg) == "table" then
    for k, v in pairs(cfg) do self.cfg[k] = v end
  end
  self.kit = Brain.prepareKit(Brain.KITS[self.cfg.kit] or Brain.KITS.UndyingHero)
  self.rand = makeRng(self.cfg.seed)
  self:_fixCfg()
  self:reset()
  return self
end

function Brain:reset()
  self.now = 0
  self.ready = {}          -- cooldown key -> time it is ready again
  self.lockUntil = 0       -- our own move animation lock
  self.combo = 0
  self.lastM1 = -100
  self.mem = {}            -- enemy id -> memory (kinematics, cooldowns, habits)
  self.bandit = {}         -- opponent class -> tactic stats
  self.seen = {}           -- threat key -> first-seen record (reaction timer)
  self.gen = 0
  self.dead = {}
  self.targetId = nil
  self.lockedId = nil
  self.blocking = false
  self.blockUntil = 0
  self.blockStart = 0
  self.state = "IDLE"
  self.stateSince = 0
  self.reason = ""
  self.route = nil
  self.baitState = nil
  self.strafeSign = 1
  self.nextStrafeFlip = 0
  self.stuckT = 0
  self.unstickUntil = 0
  self.prevMoveX, self.prevMoveZ = 0, 0
  self.lastSkill = nil
  self.pending = nil
  self.episode = nil
  self.ultTryAt = 0
  self.myLastHp = nil
  self.buffed = false      -- a toggle move (Infinity) is on
  self.evasiveTry = nil    -- last ragdoll-cancel press, until we're seen standing
  self.hazards = {}
  self.routeBook = self.routeBook or {}     -- what has worked on each opponent (kept across resets)
  self.profiles = self.profiles or {}       -- what is known about each player (kept across resets, saved by the host)
  -- the attack predictor: will this player start an attack in the next 0.4 s?
  -- Inputs: the last netHistory looks at the player (their recent behaviour,
  -- oldest to newest), that player's own learned fingerprint (netEmbed
  -- numbers), and four numbers about the crowd around us. Outputs: will
  -- they, in the next 0.4 s, attack / guard / dash / counter?
  if not self.net then
    local cfg = self.cfg
    local hist = math.max(1, floor(tonumber(cfg.netHistory) or 1))
    local emb = math.max(0, floor(tonumber(cfg.netEmbed) or 0))
    local sizes = { hist * NET_BASE + emb + NET_CROWD }
    local hidden = type(cfg.netHidden) == "table" and cfg.netHidden or { 24, 16 }
    for i = 1, #hidden do sizes[#sizes + 1] = math.max(1, floor(tonumber(hidden[i]) or 16)) end
    sizes[#sizes + 1] = NET_OUT
    self.net = NN.new(sizes, makeRng((tonumber(cfg.seed) or 1) + 7919))
    self.netHist, self.netEmb = hist, emb
    self.netAcc, self.netSamples = 0.5, 0
  end
  self.nextJuke = 0
  self.stats = { m1 = 0, dash = 0, block = 0, counter = 0, skill = 0, ult = 0, evasive = 0,
                 predictedShots = 0, gatedSkips = 0, baits = 0, dumps = 0, anticipations = 0,
                 punishes = 0, routes = 0 }
  self.log = {}
end

-- Clears learned data (enemy models + bandit) but keeps settings.
function Brain:forget()
  self.mem = {}
  self.bandit = {}
  self.episode = nil
end

-- Settings the brain divides by: never let them reach 0 (or NaN).
local CFG_MIN = { dashDecay = 0.05, estDps = 0.5, episodeLength = 0.5 }
function Brain:_fixCfg()
  local c = self.cfg
  for k, lo in pairs(CFG_MIN) do
    local v = tonumber(c[k])
    if not fin(v) then v = Brain.DEFAULTS[k] end
    if v < lo then v = lo end
    c[k] = v
  end
end

function Brain:configure(t)
  if type(t) ~= "table" then return end
  for k, v in pairs(t) do self.cfg[k] = v end
  if t.kit then
    local key, kit = Brain.findKit(t.kit)
    if kit and kit ~= self.kit then
      self.kit = Brain.prepareKit(kit)
      self.cfg.kit = key
      -- another character: its cooldowns and combo state mean nothing now
      self.ready = {}
      self.route = nil
      self.combo = 0
      self.pending = nil
      self.lockUntil = 0
      self.buffed = false
    elseif kit then
      self.cfg.kit = key
    end
  end
  if t.seed then self.rand = makeRng(t.seed) end
  self:_fixCfg()
end

function Brain:lock(id) self.lockedId = id end
function Brain:unlock() self.lockedId = nil end

function Brain:_log(ev, detail)
  local l = self.log
  l[#l + 1] = { t = self.now, ev = ev, detail = detail }
  if #l > 300 then table.remove(l, 1) end
end

function Brain:_setState(it, s, reason)
  if s ~= self.state then
    self.state = s
    self.stateSince = self.now
    self:_log("state", s)
  end
  it.state = s
  it.reason = reason or ""
  self.reason = it.reason
end

--------------------------------------------------------------------------------
-- Our own cooldowns. The host may supply real values in self.cooldowns
-- (remaining seconds by key); otherwise we track them locally.
--------------------------------------------------------------------------------
function Brain:_isReady(key, me)
  local cds = me and me.cooldowns
  if cds and cds[key] ~= nil then return cds[key] <= 0 end
  return self.now >= (self.ready[key] or -HUGE)
end

function Brain:_spend(key, cd) self.ready[key] = self.now + cd end

--------------------------------------------------------------------------------
-- ENEMY MODEL: kinematics, action stream, cooldown inference, habits.
--------------------------------------------------------------------------------
--------------------------------------------------------------------------------
-- TRAINING: a profile per player (by name), built from everything the AI
-- sees them do, to anyone, and from how its own attacks fared against them.
-- The host saves and loads it (exportTraining / importTraining), so the AI
-- doesn't start from nothing each run.
--   seen     seconds watched        swings / blocks / counters / dashes  what they did
--   landed   hits they landed on anyone      tookHits  hits they took from anyone
--   myHit    our punches that hurt them      myBlocked our punches that did nothing
--   beatMe   times they killed us            iBeat     times we killed them
--   caution  0..1, up when they beat us, down when we beat them
--------------------------------------------------------------------------------
function Brain:_profile(name)
  name = tostring(name or "?")
  local p = self.profiles[name]
  if not p then
    p = { seen = 0, swings = 0, blocks = 0, counters = 0, dashes = 0, landed = 0, tookHits = 0,
          myHit = 0, myBlocked = 0, beatMe = 0, iBeat = 0, caution = 0 }
    self.profiles[name] = p
  end
  return p
end

function Brain:exportTraining()
  -- weights to four decimals: the file is a third of the size and nothing is lost that matters
  local function r4(v) return floor(v * 10000 + 0.5) / 10000 end
  local w, bb = {}, {}
  for l = 1, #self.net.w do
    w[l], bb[l] = {}, {}
    for j = 1, #self.net.w[l] do
      local row, src = {}, self.net.w[l][j]
      for i = 1, #src do row[i] = r4(src[i]) end
      w[l][j] = row
      bb[l][j] = r4(self.net.b[l][j])
    end
  end
  return { v = 2, profiles = self.profiles, routeBook = self.routeBook,
           net = { sizes = self.net.sizes, w = w, b = bb, steps = self.net.steps,
                   acc = self.netAcc, samples = self.netSamples } }
end

function Brain:importTraining(t)
  if type(t) ~= "table" then return false end
  local n = 0
  if type(t.profiles) == "table" then
    for name, p in pairs(t.profiles) do
      if type(name) == "string" and type(p) == "table" then
        local mine = self:_profile(name)
        for k, v in pairs(p) do
          if type(v) == "number" and v == v and mine[k] ~= nil then mine[k] = v end
        end
        -- their fingerprint (only if it is the right length and all numbers)
        if type(p.emb) == "table" and #p.emb == (self.netEmb or 0) and #p.emb > 0 then
          local okE, e = true, {}
          for i = 1, #p.emb do
            if fin(p.emb[i]) then e[i] = clamp(p.emb[i], -3, 3) else okE = false end
          end
          if okE then mine.emb = e end
        end
        n = n + 1
      end
    end
  end
  if type(t.routeBook) == "table" then
    for key, book in pairs(t.routeBook) do
      if type(key) == "string" and type(book) == "table" then
        local mine = self.routeBook[key] or {}
        self.routeBook[key] = mine
        for rn, e in pairs(book) do
          if type(rn) == "string" and type(e) == "table" and type(e.n) == "number" and type(e.dmg) == "number" then
            mine[rn] = { n = e.n, dmg = e.dmg }
          end
        end
      end
    end
  end
  -- the network: only if it is the same shape and every weight is a number
  local tn = t.net
  if type(tn) == "table" and type(tn.w) == "table" and type(tn.b) == "table" and type(tn.sizes) == "table" then
    local SZ = self.net.sizes
    local same = #tn.sizes == #SZ
    for i = 1, #SZ do if tn.sizes[i] ~= SZ[i] then same = false end end
    local good = same
    if good then
      for l = 1, #SZ - 1 do
        local W, B = tn.w[l], tn.b[l]
        if type(W) ~= "table" or type(B) ~= "table" or #W ~= SZ[l + 1] then good = false; break end
        for j = 1, #W do
          if type(W[j]) ~= "table" or #W[j] ~= SZ[l] or not fin(B[j]) then good = false; break end
          for i = 1, #W[j] do if not fin(W[j][i]) then good = false; break end end
        end
      end
    end
    if good then
      self.net.w, self.net.b = tn.w, tn.b
      self.net.steps = tonumber(tn.steps) or 0
      self.netAcc = clamp(tonumber(tn.acc) or 0.5, 0, 1)
      self.netSamples = tonumber(tn.samples) or 0
    end
  end
  self.stats.trainingLoaded = n
  return true, n
end

--------------------------------------------------------------------------------
-- SIMULATION 2: before committing up close, play the next exchange against
-- this player many times over, with what their profile says they do: how
-- often our punch meets their guard, how often they swing first, how often
-- they counter. Three plans are played out (cfg.simRollouts times each):
--   rush   punch first
--   break  open with a guard break (an unblockable move, a grab, a downslam)
--   wait   guard up, let them swing, punish
-- The plan with the best average (damage dealt minus damage taken, the
-- taken part weighed more against someone who has beaten us) is used.
--------------------------------------------------------------------------------
function Brain:_simulate(me, tgt, now)
  local cfg = self.cfg
  local m = tgt._m
  local p = m and m.prof
  if not p then return nil end
  local hits, blocked = p.myHit, p.myBlocked
  local pBlock = (p.blocks * 0.5 + blocked + 1) / (p.blocks * 0.5 + blocked + hits + 4)
  local rate = p.swings / math.max(p.seen, 6)                 -- swings per second while watched
  local pSwing = clamp(rate * 0.5 + 0.08, 0.05, 0.9)          -- they swing in the next half second
  -- the network's live guess, once it is right often enough to be worth mixing in
  if cfg.learnLive and self.net.steps >= 300 and self.netAcc >= 0.7 and m.pAtk then
    pSwing = clamp(0.5 * pSwing + 0.5 * m.pAtk, 0.05, 0.9)
    if m.pBlk then pBlock = clamp(0.6 * pBlock + 0.4 * m.pBlk, 0.02, 0.98) end
  end
  local pCounter = 0
  if m.hasCounter and self:_up(m, "counter") then
    pCounter = clamp((p.counters + 1) / (p.counters + p.swings * 0.15 + 5), 0.05, 0.6)
  end
  local haveBreak = self:_roleReady(me, "gb") ~= nil or self:_roleReady(me, "grab") ~= nil
  local haveCounter = self:_roleReady(me, "counter") ~= nil
  local fear = 1 + (p.caution or 0)
  local N = cfg.simRollouts or 300
  -- its own random stream: the simulations must not disturb the dice the real decisions roll
  if not self.simRand then self.simRand = makeRng((tonumber(cfg.seed) or 1) + 31337) end
  local rand = self.simRand
  local sum = { rush = 0, ["break"] = 0, wait = 0 }
  for _ = 1, N do
    -- rush: punch first
    local r = rand()
    if r < pCounter then sum.rush = sum.rush - 15 * fear
    elseif rand() < pBlock then
      if rand() < pSwing then sum.rush = sum.rush - 6 * fear end
    else sum.rush = sum.rush + 12 end
    -- break: a guard break first
    if haveBreak then
      if rand() < pBlock then sum["break"] = sum["break"] + 14
      elseif rand() < pSwing * 0.7 then sum["break"] = sum["break"] - 8 * fear
      else sum["break"] = sum["break"] + 8 end
    else
      -- a downslam: three punches into the guard first
      if rand() < pCounter then sum["break"] = sum["break"] - 15 * fear
      elseif rand() < pBlock then sum["break"] = sum["break"] + 9
      else sum["break"] = sum["break"] + 10 end
    end
    -- wait: guard, let them swing, punish
    local swung = rand() < pSwing or rand() < pSwing
    if swung then
      if haveCounter then sum.wait = sum.wait + 16 else sum.wait = sum.wait + 9 end
    else
      sum.wait = sum.wait - 1.5
    end
  end
  local best, bestV = "rush", -HUGE
  for _, name in ipairs({ "rush", "break", "wait" }) do
    local v = sum[name] / N
    sum[name] = v
    -- (punching first is the default: another plan has to be clearly better)
    if v > bestV + 1.0 or (name == "rush" and v > bestV) then best, bestV = name, v end
  end
  -- too little is known about them yet: punch first, and learn
  if p.seen < 8 and hits + blocked < 4 then best = "rush" end
  self.stats.sims = (self.stats.sims or 0) + N * 3
  self.plan = { name = best, t = now, id = tgt.id, sims = N * 3, rush = sum.rush, brk = sum["break"], wait = sum.wait,
                pBlock = pBlock, pSwing = pSwing, pCounter = pCounter }
  return self.plan
end

--------------------------------------------------------------------------------
-- SIMULATION 1: the thinking space. Everyone on the field as the AI holds
-- them in its head: where they are, which way they face, how fast they move,
-- where it expects them in half a second, what they're doing, what it
-- thinks is on cooldown, what it knows about them. For the host to draw.
--------------------------------------------------------------------------------
-- what has been logged and learned so far, for the host's counter
function Brain:learned()
  local players = 0
  for _ in pairs(self.profiles) do players = players + 1 end
  return { players = players, observed = self.stats.observed or 0, hitsWatched = self.stats.hitsWatched or 0,
           myHits = self.stats.hitsSeen or 0, sims = self.stats.sims or 0, losses = self.stats.lossesLearned or 0,
           weights = self.net:count(), samples = self.netSamples, steps = self.net.steps, acc = self.netAcc }
end

function Brain:thinkingSpace()
  local out = { ents = {}, plan = self.plan, sims = self.stats.sims or 0, target = self.targetId }
  local foes = self._foes or {}
  for i = 1, math.min(#foes, 16) do
    local o = foes[i]
    local m = o._m
    if m then
      local px, pz = self:_predict(o, m, 0.5)
      local state = "idle"
      if o.ragdolled then state = "down" elseif o.countering then state = "counter"
      elseif o.blocking then state = "block" elseif o.attacking then state = "attack"
      elseif o.stunned then state = "stunned" elseif o.action == "dash" then state = "dash" end
      local prof = m.prof
      out.ents[#out.ents + 1] = {
        id = o.id, name = o.name, x = o.pos.x, y = o.pos.y, z = o.pos.z,
        fx = o.look and o.look.x or 0, fz = o.look and o.look.z or 0,
        vx = m.vx, vz = m.vz, px = px, pz = pz, d = o._d, state = state,
        target = o.id == self.targetId, hostile = self:_hostile(o, self.now),
        dashUp = self:_up(m, "dash"), evasiveUp = self:_up(m, "evasive"),
        counterUp = m.hasCounter and self:_up(m, "counter") or false,
        swings = prof and prof.swings or 0, landed = prof and prof.landed or 0, caution = prof and prof.caution or 0,
      }
    end
  end
  return out
end

function Brain:_memFor(o, now)
  local m = self.mem[o.id]
  if m and not m.prof then m.prof = self:_profile(o.name or o.class or o.id) end
  if not m then
    m = {
      id = o.id, class = o.class or o.name or "enemy", firstSeen = now, lastSeen = now,
      px = o.pos.x, pz = o.pos.z, vx = 0, vz = 0, ax = 0, az = 0, var = 1.0, lastT = now,
      dash = nil, cd = {}, uses = {}, act = nil, actT = now, prev1 = "none", prev2 = "none",
      ngram = {}, beats = {}, lastActionEnd = -100, lastEndedAct = nil,
      wasRagdolled = false, ragStart = -100, hasCounter = false,
      dmgToMe = 0, lastHitMeT = -100, blockTime = 0, blockStart = nil,
    }
    self.mem[o.id] = m
    m.prof = self:_profile(o.name or o.class or o.id)
  end
  return m
end

function Brain:_onEnemyAction(m, a, now)
  -- order-2 n-gram over their action stream
  local ctx = m.prev2 .. ">" .. m.prev1
  local row = m.ngram[ctx]
  if not row then
    row = { _n = 0 }
    m.ngram[ctx] = row
  end
  row[a] = (row[a] or 0) + 1
  row._n = row._n + 1
  m.prev2 = m.prev1
  m.prev1 = a
  -- attack rhythm
  if ATTACK[a] then
    local b = m.beats
    b[#b + 1] = now
    if #b > 6 then table.remove(b, 1) end
  end
  -- cooldown inference: assume a default, learn from the fastest observed reuse
  local u = m.uses[a]
  if not u then
    u = { n = 0, last = -HUGE, minGap = HUGE }
    m.uses[a] = u
  end
  if u.n > 0 then
    local gap = now - u.last
    if gap > 0.3 and gap < u.minGap then u.minGap = gap end
  end
  u.n = u.n + 1
  u.last = now
  local base = Brain.ENEMY_CD[a]
  if base then
    local est = base
    if u.minGap < est then est = u.minGap end
    m.cd[a] = now + est
  end
  if a == "counter" then m.hasCounter = true end
  if a == "evasive" then self:_log("enemy_evasive", tostring(m.class)) end
  if ATTACK[a] then m.evA = now elseif a == "block" then m.evB = now elseif a == "dash" then m.evD = now
  elseif a == "counter" then m.evC = now end
  local prof = m.prof
  if prof then
    if ATTACK[a] then prof.swings = prof.swings + 1
    elseif a == "block" then prof.blocks = prof.blocks + 1
    elseif a == "counter" then prof.counters = prof.counters + 1
    elseif a == "dash" then prof.dashes = prof.dashes + 1 end
  end
end

function Brain:_observe(o, m, now)
  local dt = now - m.lastT
  local vx, vz
  if o.vel then
    vx, vz = o.vel.x, o.vel.z
  elseif dt > 1e-3 then
    vx, vz = (o.pos.x - m.px) / dt, (o.pos.z - m.pz) / dt
  else
    vx, vz = m.vx, m.vz
  end
  if dt > 1e-3 and dt < 0.5 then
    local ax, az = (vx - m.vx) / dt, (vz - m.vz) / dt
    local al = hyp(ax, az)
    if al > 400 then ax, az = ax / al * 400, az / al * 400 end
    local k = clamp(dt * 8, 0, 1)
    m.ax = lerp(m.ax, ax, k)
    m.az = lerp(m.az, az, k)
    -- how wrong was constant-velocity extrapolation? -> uncertainty
    local ex = o.pos.x - (m.px + m.vx * dt)
    local ez = o.pos.z - (m.pz + m.vz * dt)
    m.var = lerp(m.var, hyp(ex, ez) / dt, clamp(dt * 4, 0, 1))
  end
  -- dash detection from a speed spike
  local speed = hyp(vx, vz)
  local newDash = false
  if speed > self.cfg.enemyWalkSpeed * 1.9 and not o.ragdolled then
    if not m.dash or now - m.dash.t0 > 0.5 then
      m.dash = { t0 = now, v0 = speed }
      newDash = true
    end
  elseif m.dash and now - m.dash.t0 > 0.45 then
    m.dash = nil
  end
  m.px, m.pz, m.vx, m.vz = o.pos.x, o.pos.z, vx, vz
  if fin(o.pos.y) then
    m.dy = o.pos.y - (m.py or o.pos.y)
    m.py = o.pos.y
  end
  if m.prof and dt > 0 and dt < 0.5 and (o._d or 99) < 60 then m.prof.seen = m.prof.seen + dt end
  self.stats.observed = (self.stats.observed or 0) + 1       -- one more look at where someone is and how they move
  m.lastT, m.lastSeen = now, now

  -- action stream ("animation reading")
  local a = o.action
  if a == nil and o.countering then a = "counter" end
  if a == nil and o.blocking then a = "block" end
  if o.ragdolled and not m.wasRagdolled then m.ragStart = now end
  if a == nil and m.wasRagdolled and not o.ragdolled and now - m.ragStart < self.cfg.minRagdollTime then
    a = "evasive"   -- got up far too fast: they used their evasive
  end
  if a == nil and newDash then a = "dash" end
  m.wasRagdolled = o.ragdolled and true or false
  -- the same action again (a second M1 right after the first) is a new action
  local inst = nil
  if a ~= nil and fin(o.actionT) then inst = o.actionT end
  if a ~= m.act or (inst ~= nil and inst ~= m.actInst) then
    m.actInst = inst
    if m.act ~= nil then
      m.lastActionEnd = now
      m.lastEndedAct = m.act
      if m.act == "block" and m.blockStart then m.blockTime = m.blockTime + (now - m.blockStart) end
    end
    if a ~= nil then
      self:_onEnemyAction(m, a, now)
      if a == "block" then m.blockStart = now end
    end
    m.act = a
    m.actT = now
  end
end

-- Is the enemy's resource `a` (dash / evasive / counter ...) probably available?
function Brain:_up(m, a)
  if not self.cfg.expEnemyModel then return true end
  local t = m.cd[a]
  return t == nil or self.now >= t
end

--------------------------------------------------------------------------------
-- PING-COMPENSATED PREDICTION
-- lead = ping (we see them RTT/2 late and our input lands RTT/2 later)
--        + move windup + travel time. Returns predicted x, z and sigma.
--------------------------------------------------------------------------------
function Brain:_predict(o, m, lead)
  local x, z = o.pos.x, o.pos.z
  if not self.cfg.expPrediction or not m or lead <= 0 then return x, z, 0.8 end
  lead = clamp(lead, 0, 0.9)
  local vx, vz = m.vx, m.vz
  local sigma = 0.5 + m.var * lead * 0.5
  if o.ragdolled or o.stunned then
    local k = 10
    if o.ragdolled then k = 3 end
    local f = (1 - exp(-k * lead)) / k
    return x + vx * f, z + vz * f, sigma * 0.6
  end
  if m.dash then
    -- dashes decay roughly exponentially: integrate v0 * e^(-kt)
    local k = self.cfg.dashDecay
    local f = (1 - exp(-k * lead)) / k
    return x + vx * f, z + vz * f, sigma + 0.8
  end
  local dx = vx * lead + 0.5 * m.ax * lead * lead
  local dz = vz * lead + 0.5 * m.az * lead * lead
  local cap = math.max(hyp(vx, vz), self.cfg.enemyWalkSpeed * 1.15) * lead
  local dl = hyp(dx, dz)
  if dl > cap and dl > 0 then
    dx, dz = dx / dl * cap, dz / dl * cap
  end
  return x + dx, z + dz, sigma
end

-- Projectile / charge intercept: iterate t = base + distance(t) / speed.
function Brain:_intercept(o, m, me, base, speed, offset)
  local t = base
  local px, pz, s = o.pos.x, o.pos.z, 0.8
  for _ = 1, 4 do
    px, pz, s = self:_predict(o, m, t)
    local d = hyp(px - me.pos.x, pz - me.pos.z) - (offset or 0)
    if d < 0 then d = 0 end
    t = base + d / speed
  end
  return px, pz, s, t
end

-- P(hit) for a move with reach `range` aimed at the predicted point.
function Brain:_pHit(me, px, pz, sigma, range)
  local d = hyp(px - me.pos.x, pz - me.pos.z)
  return phi((range + 1.0 - d) / math.max(sigma, 0.2))
end

-- Trade check: returns the foe whose visible melee windup will connect before
-- an M1 we press now could (their start was ~half a ping before we saw it).
function Brain:_fasterSwing(foes, now, lat)
  local ours = lat * 0.5 + self.kit.m1Windup
  for i = 1, #foes do
    local o = foes[i]
    if o.attacking and not o.ragdolled and not o.stunned and o._facing > 0.25 then
      local kind = normKind(o.attackKind)
      if (kind == "melee" or kind == "ult") and o._d <= (o.attackRange or self.cfg.assumedEnemyReach) + 1.5 then
        local seen = now - (o._m.actT or now)
        if fin(o.actionT) then seen = now - o.actionT end
        local wind = self.cfg.enemyWindup
        if o._kit and o.action == "m1" and o._kit.m1Windup then wind = o._kit.m1Windup + 0.08 end
        local theirs = wind - seen - lat * 0.5
        if theirs > -0.05 and ours >= theirs - 0.02 then return o end
      end
    end
  end
  return nil
end

-- Wake-up guard: hold block while stunned/ragdolled so the guard is already up
-- on the first frame we can act again (the follow-up string hits a block).
function Brain:_wakeGuard(it, foes, now)
  if not self.cfg.autoBlock then self.blocking = false; return end
  local close = false
  for i = 1, #foes do
    if foes[i]._d < 10 and not foes[i].ragdolled then close = true; break end
  end
  if not close then self.blocking = false; return end
  it.block = true
  if not self.blocking then
    self.blocking = true
    self.blockStart = now
  end
  self.blockUntil = now + 0.3
end

-- Move confirmation: a key press only counts once our own character is seen
-- moving. If the press was eaten (stunned when it arrived, lag, server-side
-- cooldown) we refund the cooldown and drop the animation lock instead of
-- standing still for a whole move's worth of time. Needs a host that reports
-- me.busy (busyKnown = true).
function Brain:_confirmPending(me, now, lat)
  local p = self.pending
  if not p then return end
  if not me.busyKnown then self.pending = nil; return end
  local started
  if me.actionAt then started = me.actionAt >= p.t - 0.02 else started = me.busy end
  if started then
    self.pending = nil
    return
  end
  local disabled = (me.stunned or me.ragdolled) and now - p.t > 0.02
  if disabled or now - p.t > lat + 0.22 then
    if p.kind == "m1" then
      -- the swing never happened: rewind the string and the route step
      self.combo = p.combo
      self.ready.m1string = p.prevString
      self.lastM1 = p.prevLast
      if self.route and self.route == p.route and p.routeI then self.route.i = p.routeI end
    else
      self.ready[p.key] = p.prevReady
    end
    if self.lockUntil > now then self.lockUntil = now end
    self.pending = nil
    self.stats.dropped = (self.stats.dropped or 0) + 1
    self:_log("dropped", p.name)
  end
end

function Brain:_latency(snap)
  local p = tonumber(snap.ping) or 0
  if p > 2 then p = p / 1000 end      -- tolerate milliseconds
  return clamp(p, 0, 1)
end

--------------------------------------------------------------------------------
-- ANTICIPATION: P(next action is an attack) from the n-gram, and when the
-- next beat of their attack rhythm is due.
--------------------------------------------------------------------------------
function Brain:_anticipate(m)
  local pAtk, beat = 0.5, nil
  local row = m.ngram[m.prev2 .. ">" .. m.prev1]
  if row and row._n >= 3 then
    local atk = 0
    for k, c in pairs(row) do
      if k ~= "_n" and ATTACK[k] then atk = atk + c end
    end
    pAtk = (atk + 1) / (row._n + 2)
  end
  local b = m.beats
  if #b >= 3 then
    local sum, n = 0, 0
    for i = 2, #b do
      local g = b[i] - b[i - 1]
      if g < 1.2 then
        sum = sum + g
        n = n + 1
      end
    end
    if n >= 2 then beat = b[#b] + sum / n end
  end
  return pAtk, beat
end

--------------------------------------------------------------------------------
-- PERCEPTION
--------------------------------------------------------------------------------
--------------------------------------------------------------------------------
-- READING GUESSED ANIMATIONS
-- A host that doesn't know a game's animation ids can only guess: a short
-- one-shot is called "m1", a long one "skill". It marks the guess with
-- actionSure = false and says when it started (actionT). Taken at face value
-- a guess has the AI guarding hit reactions, flinches and whiffs for as long
-- as the animation plays, and keeping out of reach of someone who is only
-- reeling from our own punch. Every new animation is sorted into:
--   react : it began just as our own hit landed -> their hit reaction. They
--           are in hitstun: keep hitting.
--   whiff : it began out of reach and they aren't closing -> it can't touch
--           us. Wait out the hit, then walk in on the recovery.
--   swing : a real threat, but only for its windup and hit. What plays after
--           that is recovery: a punish window, not something to guard.
-- Swings close together are counted as one string. The 4th is the finisher
-- with the long end lag, so it is punished, not guarded.
--------------------------------------------------------------------------------
local GUESS_ACTIVE = { m1 = 0.32, skill = 0.65 }
function Brain:_vet(o, m, me, now, lat)
  o._whiffAge = nil
  local start = o.actionT
  if not o.attacking or not fin(start) then return end
  local kind = normKind(o.attackKind)
  local guess = o.actionSure == false
  local sw = m.swing
  if not sw or sw.inst ~= start then
    local n = 1
    if sw and sw.what == "swing" and start - sw.inst < 0.75 then n = sw.n + 1 end
    sw = { inst = start, n = n, what = "swing" }
    m.swing = sw
    local h = self.hitTry
    if guess and h and h.id == o.id and start - h.t > -0.01 and start - h.t < lat + h.wind + 0.45
       and h.d <= self.kit.m1Range + 1.5 then
      -- it began as our hit was due. With their health visible, it only
      -- counts once the health has dropped (the update can trail the
      -- animation by a moment); without it, timing is all there is.
      if h.hp == nil or o.hp == nil or o.hp < h.hp - 0.01 then
        sw.what = "react"
        self.stats.reactsRead = (self.stats.reactsRead or 0) + 1
      else
        sw.hpWas = h.hp
      end
    end
    -- Someone whose character has a counter, with it off cooldown, starts
    -- something while standing still and not in the middle of a string: it
    -- may be the counter stance. Hitting into one is the worst thing we can
    -- do, waiting a second costs little.
    if sw.what == "swing" and guess and self.cfg.readCounters and m.hasCounter and self:_up(m, "counter")
       and sw.n == 1 and o._d < 14 and hyp(m.vx, m.vz) < 4 then
      local b = m.beats
      if not (b and b[#b] and start - b[#b] < 1.0) then
        sw.what = "stance"
        self.stats.stancesRead = (self.stats.stancesRead or 0) + 1
      end
    end
    if sw.what == "swing" and (kind == "melee" or kind == "grab") then
      local reach = tonumber(o.attackRange) or self.cfg.assumedEnemyReach
      local closing = -(m.vx * o._ux + m.vz * o._uz)
      if closing < 0 then closing = 0 end
      local tHit = 0.3
      if o.action == "m1" then tHit = 0.2 end
      if o._d - closing * (tHit + lat * 0.5) > reach + 1.0 then
        sw.what = "whiff"
        self.stats.whiffsRead = (self.stats.whiffsRead or 0) + 1
      end
    end
  end
  local age = now - sw.inst
  local active = GUESS_ACTIVE[o.action] or 0.65
  if sw.hpWas and sw.what ~= "react" and age < 0.25 and o.hp ~= nil and o.hp < sw.hpWas - 0.01 then
    sw.what = "react"
    self.stats.reactsRead = (self.stats.reactsRead or 0) + 1
  end
  if sw.what == "react" then
    o.attacking, o.attackKind, o.attackRange, o.action = false, nil, nil, nil
    if age < 0.5 then o.stunned = true end
    return
  end
  -- A guessed animation (not one known by its id or name) that isn't a hit
  -- reaction: with blockGuesses off it is nothing to react to. The known ids
  -- cover every character's punches; guarding guesses made the AI stand
  -- behind its guard next to people instead of punching them.
  if guess and not self.cfg.blockGuesses then
    o.attacking, o.attackKind, o.attackRange = false, nil, nil
    return
  end
  if sw.what == "whiff" then
    o.attacking, o.attackKind = false, nil
    if age < active then o._whiffAge = age else o.recovering = true end
    return
  end
  if sw.what == "stance" then
    -- for the first moments it could still be a swing: the guard handles
    -- that (blocking doesn't set a counter off). After that, just don't hit.
    if age > active then o.attacking, o.attackKind = false, nil end
    if age < (self.cfg.counterWait or 1.2) then
      o.countering = true
      o.action = "counter"
    else
      o.attacking, o.attackKind = false, nil
      o.recovering = true
    end
    return
  end
  if (guess or o.action == "m1") and (kind == "melee" or kind == "grab") and age > active then
    -- the hit has landed or missed. Mid-string the next swing is due, so the
    -- guard stays up; after the finisher (or once they stop) they are open.
    -- (An M1 known by its id is timed the same way: its animation outlasts the hit.)
    local more = o.action == "m1" and sw.n < 4 and age < 0.56
    if not more then
      o.attacking, o.attackKind = false, nil
      o.recovering = true
    end
  end
end

-- Did our last hit land? Their health says so. On a host that can't read a
-- guard or a stun directly (snap.guessing), two things are worked out here:
--   * health dropped as our hit was due -> they are in hitstun for a moment
--   * two punches in reach in a row with no damage, and they face us -> they
--     are blocking: stop feeding the guard and break it (downslam, grab, a
--     dash round the back)
function Brain:_judgeHit(o, m, now, lat, closing)
  local h = self.hitTry
  if not h or h.id ~= o.id or h.judged or not m then return end
  if o.hp == nil or h.hp == nil then h.judged = true; return end
  if o.hp < h.hp - 0.01 then
    h.judged = true
    m.noDmg = 0
    m.hitByMeT = now
    if m.prof then m.prof.myHit = m.prof.myHit + 1 end
    self.stats.hitsSeen = (self.stats.hitsSeen or 0) + 1
  elseif now - h.t > lat + h.wind + 0.3 or (closing and now - h.t > lat + h.wind + 0.1) then
    h.judged = true
    if not h.skill and h.d <= self.kit.m1Range then
      if (o._d or 0) > self.kit.m1Range + 0.6 or o.ragdolled then
        -- they weren't there any more (or were down): it hit air. A miss
        -- says nothing about a guard.
        m.missed = (m.missed or 0) + 1
        m.missT = now
        self.stats.misses = (self.stats.misses or 0) + 1
      else
        m.noDmg = (m.noDmg or 0) + 1
        m.noDmgT = now
        if m.prof then m.prof.myBlocked = m.prof.myBlocked + 1 end
      end
    end
  elseif closing then
    h.judged = true     -- replaced before it could be judged: not counted either way
  end
end

-- LIVE LEARNING. Five times a second, for everyone within 14 studs, what the
-- AI sees of them goes in as ten numbers (distance, closing speed, whether
-- they face us, their speed, how long since their last attack, how often
-- they attack, guarding, stunned, just hit by us, whether we are punching).
-- 0.4 s later it knows the answer (did they start an attack?) and the
-- network takes one learning step on it. The network's guess is used to
-- decide whether guarding is worth it when we can't punch.
function Brain:_features(o, m, now)
  local closing = -(m.vx * o._ux + m.vz * o._uz)
  local b = m.beats
  local since = 3
  if b and b[#b] then since = clamp(now - b[#b], 0, 3) end
  local p = m.prof
  local rate = 0
  if p then rate = clamp(p.swings / math.max(p.seen, 6), 0, 2) end
  return {
    clamp(o._d / 12, 0, 2), clamp(closing / 20, -1.5, 1.5), o._facing or 0, clamp(hyp(m.vx, m.vz) / 20, 0, 2),
    since / 3, rate / 2, o.blocking and 1 or 0, (o.stunned or o.ragdolled) and 1 or 0,
    (now - (m.hitByMeT or -100) < 0.5) and 1 or 0, (now - self.lastM1 < 0.4) and 1 or 0,
  }
end

-- The network's input for one player: their last looks, their fingerprint,
-- and the crowd (how many others are close, how near the nearest one is,
-- whether anyone is behind us, how many are hostile).
function Brain:_netInput(o, m, foes, now)
  local x = {}
  local K = self.netHist
  local h = m.nnHist or {}
  local n = #h
  for k = 1, K do
    local f = h[n - K + k]                 -- oldest first; empty slots are zeros
    for i = 1, NET_BASE do x[#x + 1] = f and f[i] or 0 end
  end
  local p = m.prof
  if self.netEmb > 0 then
    local e = p and p.emb
    if p and (type(e) ~= "table" or #e ~= self.netEmb) then
      e = {}
      for i = 1, self.netEmb do e[i] = 0 end
      p.emb = e
    end
    for i = 1, self.netEmb do x[#x + 1] = e and e[i] or 0 end
  end
  local near, nearest, hostile, behind = 0, 20, 0, 0
  local me = self._me
  for i = 1, #foes do
    local q = foes[i]
    if q ~= o and q._d < 14 then
      near = near + 1
      if q._d < nearest then nearest = q._d end
      if self:_hostile(q, now) then hostile = hostile + 1 end
      if me and me.look and fin(me.look.x) and (me.look.x * q._ux + me.look.z * q._uz) < -0.2 then behind = 1 end
    end
  end
  x[#x + 1] = clamp(near / 3, 0, 1)
  x[#x + 1] = nearest / 20
  x[#x + 1] = clamp(hostile / 3, 0, 1)
  x[#x + 1] = behind
  return x
end

-- Speed: the network is never run for everyone every frame. One player is
-- looked at per update (round robin, each at most five times a second), and
-- at most cfg.netBudget learning steps are taken per update; answers that
-- are due wait in a short queue.
function Brain:_learnLive(foes, now)
  if not self.cfg.learnLive then return end
  local net = self.net
  local budget = self.cfg.netBudget or 2
  for i = 1, #foes do
    local m = foes[i]._m
    local q = m and m.nnQ
    if q then
      while budget > 0 and q[1] and now - q[1].t >= 0.4 do
        local sm = table.remove(q, 1)
        local function within(t) return t ~= nil and t > sm.t and t <= sm.t + 0.4 end
        local y = { within(m.evA) and 1 or 0, within(m.evB) and 1 or 0, within(m.evD) and 1 or 0, within(m.evC) and 1 or 0 }
        local b = m.beats
        if y[1] == 0 and b then
          for k = #b, 1, -1 do
            if b[k] > sm.t and b[k] <= sm.t + 0.4 then y[1] = 1; break end
            if b[k] <= sm.t then break end
          end
        end
        local guess = net:train(sm.x, y, self.cfg.netRate or 0.03)
        budget = budget - 1
        -- the fingerprint learns too: the gradient at its inputs
        local e = sm.emb
        if e and net.inGrad then
          local off = self.netHist * NET_BASE
          for k = 1, #e do e[k] = clamp(e[k] - 0.05 * (net.inGrad[off + k] or 0), -3, 3) end
        end
        local right = ((guess >= 0.5) and 1 or 0) == y[1]
        self.netAcc = self.netAcc + ((right and 1 or 0) - self.netAcc) * 0.02
        self.netSamples = self.netSamples + 1
      end
      while q[1] and now - q[1].t > 1.5 do table.remove(q, 1) end      -- too old to be worth a step
    end
  end
  -- one look per update, at whoever has waited longest
  local pick, oldest = nil, now
  for i = 1, #foes do
    local o = foes[i]
    local m = o._m
    if m and o._d <= 14 and not o.ragdolled and now - (m.nnAt or -10) >= (self.cfg.netLook or 0.2) and (m.nnAt or -10) < oldest then
      pick, oldest = o, m.nnAt or -10
    end
  end
  if pick then
    local m = pick._m
    m.nnAt = now
    local h = m.nnHist or {}
    m.nnHist = h
    h[#h + 1] = self:_features(pick, m, now)
    if #h > self.netHist then table.remove(h, 1) end
    local x = self:_netInput(pick, m, foes, now)
    local _, outs = net:forward(x)
    m.pAtk, m.pBlk, m.pDash, m.pCtr = outs[1], outs[2], outs[3], outs[4]
    local q = m.nnQ or {}
    m.nnQ = q
    if #q < 8 then q[#q + 1] = { x = x, t = now, emb = m.prof and m.prof.emb or nil } end
  end
end

-- Is this one actually fighting us? Someone standing near and watching (a
-- friend filming, a passer-by) must not bend our movement or stop a string.
function Brain:_hostile(o, now)
  if o.attacking then return true end
  local m = o._m
  if not m then return false end
  if now - (m.lastHitMeT or -100) < 6 then return true end
  local b = m.beats
  if b and b[#b] and now - b[#b] < 4 and (o._facing or 0) > 0.2 then return true end
  local closing = -(m.vx * o._ux + m.vz * o._uz)
  return closing > 8 and o._d < 25 and (o._facing or 0) > 0.6
end

function Brain:_perceive(snap, me, now)
  local list = snap.others or {}
  local foes, friends = {}, {}
  local mx, mz = me.pos.x, me.pos.z
  self._far = nil
  for i = 1, #list do
    local o = list[i]
    if o and o.pos and o.id ~= nil and fin(o.pos.x) and fin(o.pos.z) then
      -- odd numbers from the game (NaN / infinite health, a broken velocity)
      -- would poison every score they touch: replace them with sane values
      if type(o.pos.y) ~= "number" or not fin(o.pos.y) then o.pos.y = me.pos.y or 0 end
      if o.hp ~= nil and not fin(o.hp) then o.hp = 100 end
      if o.maxHp ~= nil and not fin(o.maxHp) then o.maxHp = 100 end
      if o.vel and not (fin(o.vel.x) and fin(o.vel.z)) then o.vel = nil end
      if o.look and not (fin(o.look.x) and fin(o.look.z)) then o.look = nil end
      if o.attackRange ~= nil and not fin(o.attackRange) then o.attackRange = nil end
      if o.ult ~= nil and not fin(o.ult) then o.ult = nil end
      o.awakened = o.awakened == true
      -- the character they play (from their move tools), when the host knows it
      o._kit = nil
      if type(o.kit) == "string" and Brain.KITS[o.kit] then o._kit = Brain.KITS[o.kit] end
      if o.friendly then
        -- marked as a friend: never a target, never a threat, never in the way of a hit
        if not o.dead then friends[#friends + 1] = o end
      elseif o.dead then
        if self.dead[o.id] == nil and o.id == self.targetId then
          -- our target went down: we beat them
          local wp = self:_profile(o.name or o.class or o.id)
          wp.iBeat = wp.iBeat + 1
          wp.caution = clamp(wp.caution - 0.1, 0, 1)
          self.trainingDirty = true
        end
        self.dead[o.id] = now
      else
        local ux, uz, d = unit(o.pos.x - mx, o.pos.z - mz)
        o._d, o._ux, o._uz = d, ux, uz
        local f = 0
        if o.look then f = -(o.look.x * ux + o.look.z * uz) end
        o._facing = f
        if d <= self.cfg.detectRadius then
          local m = self:_memFor(o, now)
          if o._kit then
            -- knowing their character means knowing their counter before they use it
            m.kit = o.kit
            local list = o._kit.moves or {}
            if o.awakened and o._kit.awakened then list = o._kit.awakened end
            for j = 1, #list do
              if list[j].counter then m.hasCounter = true end
              if list[j].reflects then m.reflects = true end
            end
          end
          self:_judgeHit(o, m, now, self.lat or 0, false)
          self:_vet(o, m, me, now, self.lat or 0)
          if snap.guessing then
            if now - (m.hitByMeT or -100) < 0.4 and not o.ragdolled then
              o.stunned = true
              o.attacking, o.attackKind = false, nil
            elseif (m.noDmg or 0) >= 2 and (m.noDmg or 0) <= 5 and now - (m.noDmgT or -100) < 1.0
                   and not o.ragdolled and f > 0.3 then
              o.blocking = true
              o._blockGuess = true
            end
          end
          self:_observe(o, m, now)
          o._m = m
          foes[#foes + 1] = o
        elseif o.targetable ~= false and (self._far == nil or d < self._far._d) then
          self._far = o      -- too far to fight, not too far to walk to
        end
      end
    end
  end
  -- Watching the field: someone's health dropped. Whoever is next to them,
  -- facing them and swinging (or swung a moment ago) landed that hit. It is
  -- written to both profiles, whether or not either of them is our target.
  for i = 1, #foes do
    local vic = foes[i]
    local vm = vic._m
    if vm and vic.hp ~= nil then
      if vm.lastHp ~= nil and vic.hp < vm.lastHp - 0.5 then
        local who = nil
        for j = 1, #foes do
          local a = foes[j]
          if a ~= vic and a._m and hyp(a.pos.x - vic.pos.x, a.pos.z - vic.pos.z) < 9 then
            local b = a._m.beats
            if a.attacking or (b and b[#b] and now - b[#b] < 0.7) then who = a; break end
          end
        end
        if vm.prof then vm.prof.tookHits = vm.prof.tookHits + 1 end
        if who and who._m.prof then
          who._m.prof.landed = who._m.prof.landed + 1
          self.stats.hitsWatched = (self.stats.hitsWatched or 0) + 1
        end
      end
      vm.lastHp = vic.hp
    end
  end
  table.sort(foes, function(a, b) return a._d < b._d end)
  self.friends = friends
  -- forget enemies not seen for a minute, and old deaths
  for id, m in pairs(self.mem) do
    if now - m.lastSeen > 60 then self.mem[id] = nil end
  end
  for id, t in pairs(self.dead) do
    if now - t > 60 then self.dead[id] = nil end
  end
  return foes
end

function Brain:_trackDamage(me, foes, now)
  for i = 1, #foes do
    local m = foes[i]._m
    m.dmgToMe = m.dmgToMe * 0.995
  end
  if self.myLastHp and me.hp and me.hp < self.myLastHp then
    local loss = self.myLastHp - me.hp
    local culprit = nil
    for i = 1, #foes do
      local o = foes[i]
      if o._d < 14 and o.attacking and o._facing > 0.2 then culprit = o; break end
    end
    if not culprit then culprit = foes[1] end
    if culprit then
      culprit._m.dmgToMe = culprit._m.dmgToMe + loss
      culprit._m.lastHitMeT = now
    end
  end
  self.myLastHp = me.hp
end

--------------------------------------------------------------------------------
-- THREATS (with human-like reaction time)
--------------------------------------------------------------------------------
function Brain:_noticed(key, now)
  local s = self.seen[key]
  if not s then
    s = { t = now, notice = self.rand() < self.cfg.reactChance }
    self.seen[key] = s
  end
  s.gen = self.gen
  return s.notice and (now - s.t) >= self.cfg.reactionTime
end

function Brain:_threat(foes, projectiles, me, now)
  local cfg = self.cfg
  self.gen = self.gen + 1
  local best, bestScore = nil, -HUGE
  for i = 1, #foes do
    local o = foes[i]
    -- jumping at us in the middle of their string, or onto our guard: the M1
    -- in the air is a downslam, and a downslam goes through block
    local slamming = false
    if cfg.readDownslam and not o.ragdolled and not o.stunned and o._d < 8 and o._facing > 0.4 then
      local up = (o.pos.y or 0) - (me.pos.y or 0)
      local vy = 0
      if o.vel and fin(o.vel.y) then vy = o.vel.y end
      local sw = o._m and o._m.swing
      -- a downslam comes after punches: with swing timing from the host it
      -- needs at least two of them just before; a host without it goes by
      -- our guard being up
      local stringing = sw ~= nil and sw.what == "swing" and sw.n >= 2 and now - sw.inst < 0.9
      local noTiming = sw == nil and o.actionT == nil
      -- in the air (going up or coming down), not merely standing higher up
      -- on stairs or a crater rim
      local moving = abs(vy) > 6 or abs((o._m and o._m.dy) or 0) > 0.05
      if (vy > 14 or (up > 2.5 and moving)) and (stringing or (noTiming and self.blocking)) then
        slamming = true
        if self:_noticed("s" .. tostring(o.id), now) then
          -- (scored above anything their own swing would score: a guard doesn't stop this)
          local score = 12 - o._d * 0.2
          if score > bestScore then
            bestScore = score
            best = { kind = "slam", src = o, d = o._d }
          end
        end
      end
    end
    if slamming then
      -- handled above
    elseif o.attacking and not o.ragdolled and not o.stunned then
      local reach = tonumber(o.attackRange) or cfg.assumedEnemyReach
      local kind = normKind(o.attackKind)
      local ranged = (kind == "ranged" or kind == "beam")
      local inZone
      if ranged then
        inZone = o._d <= reach and o._facing > 0.8
      else
        inZone = o._d <= reach + 2.0 and o._facing > 0.25
      end
      if inZone and o.attackUnblockable and cfg.dodgeUnblockable and self:_noticed("u" .. tostring(o.id), now) then
        -- a guard doesn't stop this one: it has to be got out of
        local score = 11 - o._d * 0.2
        if score > bestScore then
          bestScore = score
          best = { kind = "unblock", src = o, d = o._d, name = o.moveName }
        end
      elseif inZone and self:_noticed("a" .. tostring(o.id), now) then
        local score = (reach + 3 - o._d) + o._facing * 2
        if kind == "ult" or kind == "beam" then score = score + 6 end
        if kind == "grab" then score = score + 3 end
        if score > bestScore then
          bestScore = score
          local k = kind
          if ranged then k = "ranged" end
          best = { kind = k, src = o, d = o._d }
        end
      end
    elseif cfg.expRushRead and not o.ragdolled and not o.stunned and o._m then
      -- not swinging yet, but closing in fast and facing us: the hit is coming.
      -- A forward dash covers about 20 studs and ends in a punch, so it's read
      -- from that far out (seen as a dash, or as a speed no run reaches).
      local closing = -(o._m.vx * o._ux + o._m.vz * o._uz)
      local dashing = o.action == "dash"
      local rush = (o._d < 9 and o._facing > 0.6 and closing > 24)
        or (o._d < (cfg.rushRange or 20) and o._facing > 0.5 and (closing > 34 or (dashing and closing > 10)))
      if rush and self:_noticed("r" .. tostring(o.id), now) then
        local score = 4 - o._d * 0.2
        if score > bestScore then
          bestScore = score
          best = { kind = "rush", src = o, d = o._d, dashing = dashing }
        end
      end
    end
  end
  local plist = projectiles or {}
  for i = 1, #plist do
    local p = plist[i]
    if p and p.pos and p.vel then
      local rx, rz = me.pos.x - p.pos.x, me.pos.z - p.pos.z
      local vx, vz = p.vel.x, p.vel.z
      local vv = vx * vx + vz * vz
      if vv > 4 then
        local tca = (rx * vx + rz * vz) / vv
        if tca > 0 and tca < 0.9 then
          local cx, cz = rx - vx * tca, rz - vz * tca
          if hyp(cx, cz) < (p.radius or 1) + 2.2 and self:_noticed("p" .. tostring(p.id or i), now) then
            local score = 9 - tca * 5
            if score > bestScore then
              bestScore = score
              best = { kind = "projectile", src = p, eta = tca, ox = cx, oz = cz }
            end
          end
        end
      end
    end
  end
  for k, s in pairs(self.seen) do
    if s.gen ~= self.gen then self.seen[k] = nil end
  end
  return best
end

--------------------------------------------------------------------------------
-- TARGETING
--------------------------------------------------------------------------------
function Brain:_pickTarget(foes)
  local cfg = self.cfg
  local best, bestScore = nil, HUGE
  -- Stay on the one we're fighting. Switching in the middle of a fight throws
  -- the string away and turns our back on them. Let go only when they're
  -- gone, or they've got away while someone else is on top of us.
  if self.lockedId == nil and self.targetId ~= nil and cfg.stickyTarget then
    local cur = nil
    for i = 1, #foes do
      local o = foes[i]
      if o.id == self.targetId and o.targetable ~= false and o._d <= cfg.engageRadius then cur = o end
    end
    if cur then
      local held = self.now - (self.targetSince or -100)
      local keep = true
      if cur._d > 25 and held > (cfg.targetHold or 6) then
        -- they've been far off for a while and someone else is right here
        for i = 1, #foes do
          local o = foes[i]
          if o ~= cur and o.targetable ~= false and o._d < 10 and self:_hostile(o, self.now) then keep = false end
        end
      end
      if cur._d > 12 then
        for i = 1, #foes do
          local o = foes[i]
          if o ~= cur and o.targetable ~= false and o._d < 8 and o._m
             and self.now - (o._m.lastHitMeT or -100) < 1.5 then keep = false end
        end
      end
      if cur._d > 45 then keep = false end
      if cur.awakened and cfg.respectAwakened and not self._meAwakened then keep = false end
      if keep then return cur end
    end
  end
  for i = 1, #foes do
    local o = foes[i]
    if o.targetable ~= false and o._d <= cfg.engageRadius then
      if self.lockedId ~= nil and o.id == self.lockedId then return o end
      local s
      if cfg.expTTKTargeting then
        local hp = o.hp or 100
        local ttk = hp / cfg.estDps + o._d / 22
        local threat = 1 + clamp(o._m.dmgToMe / 20, 0, 2)
        if o.attacking and o._facing > 0.3 then threat = threat + 1.5 end
        if o._d < 10 then threat = threat + 0.5 end
        if o._d < 6 then threat = threat + 1.0 end
        -- engagement: who is actually fighting me right now
        if self.now - (o._m.lastHitMeT or -100) < 2.5 then threat = threat + 1.5 end
        local closing = -(o._m.vx * o._ux + o._m.vz * o._uz)   -- + = coming at me
        if closing > 4 then threat = threat + 0.8 elseif closing < -4 and o._d > 8 then threat = threat * 0.7 end
        s = ttk / threat
        if o.id == self.targetId then s = s * 0.45 end
        if o.ragdolled then s = s * 1.15 end
        if o.awakened and cfg.respectAwakened and not self._meAwakened then s = s * 3 end
      else
        s = o._d
        if o.hp and o.maxHp and o.maxHp > 0 then s = s - (1 - o.hp / o.maxHp) * 12 end
        if o.id == self.targetId then s = s - cfg.targetStickiness end
      end
      if s < bestScore then
        bestScore = s
        best = o
      end
    end
  end
  if self.lockedId ~= nil and not cfg.lockFallback then return nil end
  return best
end

--------------------------------------------------------------------------------
-- TACTIC BANDIT (UCB1 per opponent class)
--------------------------------------------------------------------------------
function Brain:_chooseTactic(o)
  local key = tostring(o.class or o.name or o.id)
  local b = self.bandit[key]
  if not b then
    b = { N = 0 }
    for i = 1, #Brain.TACTICS do b[i] = { n = 0, r = 0 } end
    self.bandit[key] = b
  end
  if not self.cfg.expBandit then return key, 1 end
  local bestI, bestV = 1, -HUGE
  for i = 1, #Brain.TACTICS do
    local s = b[i]
    local v
    if s.n == 0 then
      v = 1e9 - i
    else
      v = s.r / s.n + self.cfg.banditC * sqrt(log(b.N + 1) / s.n)
    end
    if v > bestV then
      bestV = v
      bestI = i
    end
  end
  return key, bestI
end

-- Scores the running tactic episode and feeds the result to the bandit.
-- died = we were killed during it: the worst result, whatever we dealt.
function Brain:_closeEpisode(myHpNow, died)
  local ep = self.episode
  if not ep then return nil end
  self.episode = nil
  local themLost = ep.hp0 - ep.lastHp
  local meLost = ep.myHp0 - (myHpNow or ep.myHp0)
  if died and meLost < ep.myHp0 then meLost = ep.myHp0 end
  local r = (themLost - meLost * 1.2) / 25
  local diedAt = self.dead[ep.id]
  if (diedAt and diedAt >= ep.t0) or ep.lastHp <= 0.5 then r = r + 0.5 end
  if died then r = r - 0.5 end
  if not fin(r) then r = 0 end
  r = clamp(r, -1, 1)
  local b = self.bandit[ep.key]
  if b and b[ep.i] then
    local s = b[ep.i]
    s.n = s.n + 1
    s.r = s.r + r
    b.N = b.N + 1
  end
  self:_log("tactic", ep.key .. ":" .. Brain.TACTICS[ep.i].name .. string.format(" r=%.2f", r))
  return r
end

function Brain:_episode(tgt, me, now)
  local ep = self.episode
  if ep and ((not tgt) or tgt.id ~= ep.id or now - ep.t0 > self.cfg.episodeLength) then
    self:_closeEpisode(me.hp, false)
    ep = nil
  end
  if not ep and tgt then
    local key, i = self:_chooseTactic(tgt)
    ep = { id = tgt.id, key = key, i = i, t0 = now, hp0 = tgt.hp or 100, lastHp = tgt.hp or 100, myHp0 = me.hp or 100 }
    self.episode = ep
  end
  if ep and tgt then ep.lastHp = tgt.hp or ep.lastHp end
  if ep then return Brain.TACTICS[ep.i] end
  return Brain.TACTICS[1]
end

--------------------------------------------------------------------------------
-- Helpers for actions
--------------------------------------------------------------------------------
local function newIntent()
  return {
    move = { x = 0, z = 0 }, sprint = false, jump = false,
    face = false, camLock = false,
    m1 = false, block = false, ult = false, evasive = false,
    state = "IDLE", reason = "", tactic = "", threat = "",
  }
end

-- World direction -> "front" | "back" | "left" | "right" relative to facing.
-- Right vector convention (Roblox & three.js): right = (-fz, fx).
local function relDir(fx, fz, wx, wz)
  local fwd = fx * wx + fz * wz
  local right = -fz * wx + fx * wz
  if abs(fwd) >= abs(right) then
    if fwd >= 0 then return "front" end
    return "back"
  end
  if right >= 0 then return "right" end
  return "left"
end

function Brain:_facing(it, me)
  if it.lookAt then
    local fx, fz = unit(it.lookAt.x - me.pos.x, it.lookAt.z - me.pos.z)
    if fx ~= 0 or fz ~= 0 then return fx, fz end
  end
  if me.look then return me.look.x, me.look.z end
  return 0, -1
end

function Brain:_canM1(now)
  if self._friendM1 then return false end   -- a friend is in the swing
  return now - self.lastM1 >= self.kit.m1Interval and now >= (self.ready.m1string or 0)
end

--------------------------------------------------------------------------------
-- FRIENDS: never hit someone the user marked as a friend
--------------------------------------------------------------------------------
function Brain:_friendNear(me, r)
  local fr = self.friends
  if not fr or not me or not me.pos then return false end
  for i = 1, #fr do
    if hyp(fr[i].pos.x - me.pos.x, fr[i].pos.z - me.pos.z) < r then return true end
  end
  return false
end

-- True when a friend stands where a move would land: in the lane toward the
-- aim point (reach plus a margin, `width` to either side) or within `splash`
-- of the aim point (area moves, knockback into them).
function Brain:_friendInWay(me, reach, ax, az, width, splash)
  local fr = self.friends
  if not fr or #fr == 0 or not me or not me.pos then return false end
  local mx, mz = me.pos.x, me.pos.z
  if ax == nil then
    local t = self._tgt
    if t and t.pos then ax, az = t.pos.x, t.pos.z
    elseif me.look then ax, az = mx + me.look.x * reach, mz + me.look.z * reach
    else return self:_friendNear(me, reach + 1.5) end
  end
  local dx, dz, dl = unit(ax - mx, az - mz)
  if dl < 0.1 then return self:_friendNear(me, reach + 1.5) end
  width = width or 4
  splash = splash or 6
  for i = 1, #fr do
    local p = fr[i].pos
    local rx, rz = p.x - mx, p.z - mz
    local along = rx * dx + rz * dz
    local perp = abs(rz * dx - rx * dz)
    if along > -1.5 and along < reach + 1.5 and perp < width then return true end
    if hyp(p.x - ax, p.z - az) < splash then return true end
  end
  return false
end

function Brain:_m1(it, now)
  if now - self.lastM1 > self.kit.comboReset then self.combo = 0 end
  local p = { kind = "m1", t = now, name = "M1", combo = self.combo, prevString = self.ready.m1string or 0,
              prevLast = self.lastM1, route = self.route, routeI = self.route and self.route.i }
  self.pending = p
  it.m1 = true
  self.lastM1 = now
  local ht = self._tgt
  if ht and ht._d then
    self:_judgeHit(ht, ht._m, now, self.lat or 0, true)
    self.hitTry = { id = ht.id, t = now, d = ht._d, wind = self.kit.m1Windup or 0.12, hp = ht.hp }
  end
  self.combo = self.combo + 1
  if self.combo >= (self.kit.comboLength or 4) then
    -- the string is done: M1 is on cooldown until the lockout ends
    self.combo = 0
    self.ready.m1string = now + (self.lat or 0) * 0.5 + (self.kit.finisherTime or 0.45)
                          + (self.kit.stringCooldown or 1.0) + 0.03
  end
  -- stay "busy" until a snapshot can show whether the swing started
  self.lockUntil = now + math.max(0.08, (self.lat or 0) + 0.05)
  self.stats.m1 = self.stats.m1 + 1
end

function Brain:_dash(it, dir, key, cd)
  it.dash = dir
  self.standoff = nil
  self:_spend(key, cd)
  self.lockUntil = self.now + math.max(0.22, (self.lat or 0) + 0.05)
  self.stats.dash = self.stats.dash + 1
end

-- Commit safety: a slow move is only thrown when it can't be beaten by a
-- quick swing during its windup, and a blockable one never into a raised guard.
function Brain:_safeCommit(mv, tgt)
  if not self.cfg.tradeCheck or not tgt or mv.counter or mv.iframes then return true end
  if tgt.stunned or tgt.ragdolled then return true end
  if tgt.blocking and not (mv.unblockable or mv.breaksGuard) then return false end
  if self.cfg.safeWindup and (mv.windup or 0) >= 0.15 and tgt._d ~= nil and tgt._d <= 7.5 and not tgt.recovering then return false end
  return true
end

function Brain:_useSkill(it, me, slot, moves, aimX, aimZ, why, force)
  local mv = moves[slot]
  if not force and not self:_safeCommit(mv, self._tgt) then
    self.stats.unsafeSkips = (self.stats.unsafeSkips or 0) + 1
    return false
  end
  if self:_friendInWay(me, mv.range or 8, aimX, aimZ) then
    self.stats.friendHolds = (self.stats.friendHolds or 0) + 1
    return false
  end
  it.skill = slot
  self.standoff = nil
  it.skillName = mv.name
  if mv.repress then it.repress = mv.repress end
  if me.awakened and self.kit.endsOnMove and moves == self.kit.awakened and moves ~= self.kit.moves then
    it.awakeEnds = true      -- Serious Mode / 20 Series: this move ends the awakening
  end
  self.pending = { kind = "skill", key = mv.key, t = self.now, prevReady = self.ready[mv.key] or 0, name = mv.name }
  self:_spend(mv.key, mv.cd)
  self.lockUntil = self.now + mv.lock
  self.lastSkill = { slot = slot, key = mv.key, t = self.now }
  local ht = self._tgt
  if ht and ht._d and not mv.counter and ht._d <= (mv.range or 8) + 1 then
    self.hitTry = { id = ht.id, t = self.now, d = math.min(ht._d, self.kit.m1Range), wind = (mv.windup or 0.2) + 0.3,
                    hp = ht.hp, skill = true }
  end
  self.stats.skill = self.stats.skill + 1
  if aimX then
    it.lookAt = { x = aimX, y = (it.lookAt and it.lookAt.y) or me.pos.y, z = aimZ }
    self.stats.predictedShots = self.stats.predictedShots + 1
  end
  self:_log("skill", mv.name .. (why and (" (" .. why .. ")") or ""))
  return true
end

-- THINKING AHEAD. Before a move is thrown, each move the moment allows is
-- weighed: where will they be when it lands (their speed and turning, our
-- ping, the move's windup and travel time), how likely is it to hit them
-- there, and what is that worth right now. Returns chance, aim x, aim z, worth.
function Brain:_weigh(me, tgt, mv, lat)
  local m = tgt._m
  local base = lat + self.cfg.extraLead + (mv.windup or 0)
  local px, pz, sg
  if mv.projectileSpeed then
    px, pz, sg = self:_intercept(tgt, m, me, base, mv.projectileSpeed, 0)
  elseif mv.chargeSpeed then
    px, pz, sg = self:_intercept(tgt, m, me, base, mv.chargeSpeed, 3)
  else
    px, pz, sg = self:_predict(tgt, m, base)
  end
  local dist = hyp(px - me.pos.x, pz - me.pos.z)
  local p
  if tgt.ragdolled then
    p = mv.hitsRagdoll and 0.95 or 0.08          -- most moves pass over a downed body
  elseif tgt.stunned then
    p = 0.95                                      -- they can't move out of it
    if dist > (mv.range or 8) + 1 then p = 0.2 end
  elseif mv.projectileSpeed then
    p = phi(2.2 / math.max(sg, 0.2)) * phi(((mv.range or 20) - dist) / math.max(sg, 0.2))
  else
    p = self:_pHit(me, px, pz, sg, mv.range or 8)
  end
  if tgt.blocking and not tgt.stunned and not (mv.unblockable or mv.breaksGuard or mv.grab) then p = p * 0.15 end
  if tgt.countering and not (mv.grab or mv.projectileSpeed or mv.ranged) then p = p * 0.05 end
  -- what landing it is worth: a finisher more, a guard break into a guard
  -- more, a long animation less (it is time we can't punch or block)
  local worth = 1
  if mv.fin then worth = worth + 0.3 end
  if tgt.blocking and (mv.unblockable or mv.breaksGuard or mv.grab) then worth = worth + 0.6 end
  if mv.execute and tgt.hp and tgt.hp <= 18 then worth = worth + 0.8 end
  worth = worth - math.min((mv.lock or 1), 3) * 0.08
  return p, px, pz, worth
end

-- Of the moves a combo step allows, the one worth most right now, or none
-- when even the best is unlikely to land. Leaves what it weighed in
-- self.thought for the label.
function Brain:_think(me, tgt, moves, slots, lat, open)
  local best, bestV, bestP, bx, bz = nil, -1, 0, nil, nil
  local notes = {}
  for j = 1, #slots do
    local mv = moves[slots[j]]
    if mv then
      local p, px, pz, worth = self:_weigh(me, tgt, mv, lat)
      notes[#notes + 1] = mv.name .. " " .. floor(p * 100 + 0.5) .. "%"
      if p * worth > bestV then best, bestV, bestP, bx, bz = slots[j], p * worth, p, px, pz end
    end
  end
  if best == nil then return nil end
  local need = self.cfg.thinkMin or 0.15
  if open then need = need * 0.5 end        -- into an opening: take a little more risk
  self.thought = { t = self.now, text = table.concat(notes, ", ") }
  self.stats.thoughts = (self.stats.thoughts or 0) + 1
  if bestP < need then
    self.thought.text = self.thought.text .. ": none likely to land, punching instead"
    self.stats.heldMoves = (self.stats.heldMoves or 0) + 1
    return nil
  end
  if #notes > 1 then self.thought.text = self.thought.text .. " -> " .. moves[best].name end
  return best, bx, bz
end

-- What kind of opponent this is, from the character they play (their moves
-- are known from the kits): a zoner shoots, a grappler grabs and breaks
-- guards, a counter user waits for our punch.
function Brain:_traits(o)
  local m = o._m
  if not m or not o._kit then return nil end
  if m.traits and m.traitsKit == o._kit then return m.traits end
  local shots, breaks, gaps, counter = 0, 0, 0, false
  local list = o._kit.moves or {}
  for i = 1, #list do
    local mv = list[i]
    if mv.projectileSpeed or mv.ranged or mv.poke then shots = shots + 1 end
    if mv.grab or mv.unblockable then breaks = breaks + 1 end
    if mv.gap then gaps = gaps + 1 end
    if mv.counter then counter = true end
  end
  local tr = { zoner = shots >= 2, grappler = breaks >= 2, rusher = gaps >= 2, counter = counter }
  local kind = "brawler"
  if tr.zoner then kind = "zoner" elseif tr.grappler then kind = "guard breaker" elseif tr.rusher then kind = "rusher" end
  if tr.counter then kind = kind .. " with a counter" end
  tr.kind = kind
  m.traits, m.traitsKit = tr, o._kit
  return tr
end

-- Gate a committal move on hit probability (experimental). Returns ok, x, z, p.
function Brain:_gate(me, tgt, mv, lat)
  local m = tgt._m
  local base = lat + self.cfg.extraLead + (mv.windup or 0)
  local px, pz, s
  if mv.projectileSpeed then
    px, pz, s = self:_intercept(tgt, m, me, base, mv.projectileSpeed, 0)
  elseif mv.chargeSpeed then
    px, pz, s = self:_intercept(tgt, m, me, base, mv.chargeSpeed, 3)
  else
    px, pz, s = self:_predict(tgt, m, base)
  end
  local p
  if mv.projectileSpeed then
    p = phi(2.2 / math.max(s, 0.2)) * phi((mv.range - hyp(px - me.pos.x, pz - me.pos.z)) / math.max(s, 0.2))
  else
    p = self:_pHit(me, px, pz, s, mv.range)
  end
  self.lastPHit = p
  if not self.cfg.expHitGate then return true, px, pz, p end
  if p < self.cfg.hitGate then
    self.stats.gatedSkips = self.stats.gatedSkips + 1
    return false, px, pz, p
  end
  return true, px, pz, p
end

function Brain:_ultReady(me, now)
  if self.kit.noAwakening then return false end
  if not self:_isReady("ult", me) then return false end
  if me.ult ~= nil then return me.ult >= 100 end
  if self.cfg.ultBlind then return now >= self.ultTryAt end
  return false
end

--------------------------------------------------------------------------------
-- COMBO ROUTES
--------------------------------------------------------------------------------
-- Picks the combo route that its cooldowns can actually finish. A route whose
-- extenders are all on cooldown degrades to a full 4-hit string (knockback)
-- instead of 3 M1s and a pause the enemy can punish.
function Brain:_routeFor(me, evasiveUp)
  local cfg, kit = self.cfg, self.kit
  local routes = kit.routes
  local function ready(step, list)
    if not step then return false end
    for j = 2, #step do
      local mv = list[step[j]]
      if mv ~= nil and cfg.useSkills and self:_isReady(mv.key, me) then return true end
    end
    return false
  end
  local function firstSkill(route)
    if not route then return nil end
    for i = 1, #route do
      if route[i][1] == "skill" then return route[i] end
    end
    return nil
  end
  if me.awakened then
    if routes.awakened and ready(firstSkill(routes.awakened), kit.awakened) then return "awakened" end
    return "short"
  end
  if cfg.expEnemyModel and not evasiveUp and routes.dump and ready(firstSkill(routes.dump), kit.moves) then return "dump" end
  -- Which string? The ones available now, in the style's order; once each has
  -- been tried on this opponent, mostly the one that has taken the most
  -- health off them, with the odd try of the others in case they adapt.
  local options = {}
  if cfg.useStyle and routes.bnb and ready(firstSkill(routes.bnb), kit.moves) then options[#options + 1] = "bnb" end
  if cfg.useTechs and kit.twisted and routes.twisted and self:_isReady("front", me) then
    local tw = routes.twisted
    for i = 1, #tw do
      if tw[i][1] == "skill" and ready(tw[i], kit.moves) then options[#options + 1] = "twisted"; break end
    end
  end
  if cfg.useDownslam and routes.slam and ready(firstSkill(routes.slam), kit.moves) then options[#options + 1] = "slam" end
  if cfg.learnRoutes and #options >= 2 and self._tgt then
    local book = self.routeBook[tostring(self._tgt.class or self._tgt.name or self._tgt.id)] or {}
    local total = 0
    for i = 1, #options do
      local e = book[options[i]]
      if not e or e.n == 0 then return options[i] end      -- not tried on them yet
      total = total + e.n
    end
    local bestN, bestV = options[1], -HUGE
    for i = 1, #options do
      local e = book[options[i]]
      local v = e.dmg + 4 * sqrt(log(total + 1) / e.n)
      if v > bestV then bestN, bestV = options[i], v end
    end
    self.stats.learnedPicks = (self.stats.learnedPicks or 0) + 1
    return bestN
  end
  if options[1] then return options[1] end
  if cfg.useTechs and kit.twisted and routes.twisted and self:_isReady("front", me) then
    local tw = routes.twisted
    for i = 1, #tw do
      if tw[i][1] == "skill" and ready(tw[i], kit.moves) then return "twisted" end
    end
  end
  -- downslam into a move that hits downed targets
  if cfg.useDownslam and routes.slam and ready(firstSkill(routes.slam), kit.moves) then return "slam" end
  return "short"
end

-- LEARNING THE OPPONENT. Every combo is scored by the health it took off
-- them, per opponent. Routes that keep landing on this player are chosen
-- more; ones they keep escaping, less. That becomes the AI's own style
-- against them.
function Brain:_scoreRoute(tgt)
  local rec = self.routeRec
  if not rec then return end
  self.routeRec = nil
  if not tgt or tgt.id ~= rec.id or tgt.hp == nil or rec.hp == nil then return end
  local dealt = clamp(rec.hp - tgt.hp, 0, 60)
  local key = tostring(tgt.class or tgt.name or tgt.id)
  local book = self.routeBook[key]
  if not book then
    book = {}
    self.routeBook[key] = book
  end
  local e = book[rec.name]
  if not e then
    e = { n = 0, dmg = 0 }
    book[rec.name] = e
  end
  e.n = e.n + 1
  e.dmg = e.dmg + (dealt - e.dmg) / math.min(e.n, 6)      -- a running average that keeps adapting
end

function Brain:_startRoute(name, tgt, now)
  self:_scoreRoute(tgt)
  self.routeRec = { name = name, id = tgt.id, hp = tgt.hp, t = now }
  local steps = self.kit.routes[name] or self.kit.routes.short
  self.route = { name = name, steps = steps, i = 1, t = now, id = tgt.id, stepT = now,
                 intoBlock = name == "slambreak" }   -- M1s into a guard on purpose: the slam breaks it
  self.stats.routes = self.stats.routes + 1
  if name == "dump" then self.stats.dumps = self.stats.dumps + 1 end
  self:_log("route", name)
end

-- The first move with this role in the current move set that is ready
-- (and, when given, within dist of its range). Returns slot, move.
function Brain:_roleReady(me, role, dist, awakened)
  local kit = self.kit
  if awakened == nil then awakened = me.awakened end
  local list = awakened and kit.awakened or kit.moves
  local slots = (awakened and kit._ra or kit._rn)[role]
  if not slots or not self.cfg.useSkills then return nil, nil end
  for i = 1, #slots do
    local mv = list[slots[i]]
    if mv and self:_isReady(mv.key, me) and (dist == nil or dist <= mv.range + 1) then return slots[i], mv end
  end
  return nil, nil
end

-- returns "abort" when the route can't continue, else "busy"
function Brain:_runRoute(it, me, tgt, moves, free, now, lat)
  local r = self.route
  local cfg, kit = self.cfg, self.kit
  if not r then return "abort" end
  if tgt.id ~= r.id or now - r.t > 9 or (tgt._d > 14 and not tgt.ragdolled) or r.i > #r.steps
     or now - r.stepT > 1.6 then
    self.route = nil
    return "abort"
  end
  it._desired = 2.2
  self:_setState(it, "COMBO", tostring(kit.routeLabels and kit.routeLabels[r.name] or r.name) .. " " .. r.i .. "/" .. #r.steps)
  if not free then return "busy" end
  local st = r.steps[r.i]
  local kind = st[1]
  -- HIT CONFIRMATION. A combo only goes on while it is actually landing.
  -- Landing = their health dropped from our hit a moment ago, or the host
  -- says they are stunned / down / in end lag. The first two punches are
  -- thrown regardless (that is how a string starts); from the third step
  -- on, and before every jump, slam, uppercut, dash or move, a hit has to
  -- have landed, or the combo is dropped and the fight is read afresh.
  -- (A guard break is thrown into a guard on purpose and is exempt.)
  if cfg.confirmHits and not r.intoBlock and r.name ~= "breaker" then
    local m = tgt._m
    local hitT = m and m.hitByMeT or -100
    local landing = tgt.stunned or tgt.ragdolled or tgt.recovering or now - hitT < 0.9
    local pending = self.hitTry ~= nil and not self.hitTry.judged and now - self.hitTry.t < lat + 0.45
    local commit = kind ~= "m1" and kind ~= "wait"
    if (commit or r.i >= 3) and r.i > 1 and not landing and not (kind == "m1" and pending) then
      self.route = nil
      self.stats.combosDropped = (self.stats.combosDropped or 0) + 1
      self.dropT = now
      self:_setState(it, "PRESSURE", "combo dropped: the hits aren't landing")
      return "abort"
    end
  end
  if kind == "wait" then
    if now - r.stepT >= st[2] then
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "jump" then
    -- jump for a downslam: only while they're still in reach
    if tgt.ragdolled or tgt._d > kit.m1Range + 1.5 or now < (self.ready.m1string or 0) then
      while r.steps[r.i] and r.steps[r.i][1] ~= "skill" do r.i = r.i + 1 end
      r.stepT = now
    else
      it.jump = true
      self.jumpT = now
      self.stats.jumps = (self.stats.jumps or 0) + 1
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "m1jump" then
    -- the 3rd M1 with a jump on it (true downslam). Low ping: M1 then jump in
    -- the same instant; high ping: jump first, M1 right after.
    if tgt.blocking and not tgt.stunned and not tgt.ragdolled and not r.intoBlock then
      self.route = nil
      return "abort"
    end
    if tgt.ragdolled or now < (self.ready.m1string or 0) or tgt._d > kit.m1Range + 1.5 then
      while r.steps[r.i] and r.steps[r.i][1] ~= "skill" do r.i = r.i + 1 end
      r.stepT = now
    elseif self:_canM1(now) then
      self:_m1(it, now)
      it.jump = true
      it.jumpOrder = "m1first"
      if (lat or 0) >= 0.1 then it.jumpOrder = "jumpfirst" end
      self.jumpT = now
      self.stats.jumps = (self.stats.jumps or 0) + 1
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "slam" then
    -- the M1 in the air: a downslam (ragdolls, goes through block)
    if tgt.ragdolled or tgt._d > kit.m1Range + 1.5 or now - r.stepT > 0.5 then
      r.i = r.i + 1
      r.stepT = now
    elseif self:_canM1(now) then
      self:_m1(it, now)
      it.slam = true
      self.stats.slams = (self.stats.slams or 0) + 1
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "m1" then
    if tgt.blocking and not tgt.stunned and not tgt.ragdolled and not r.intoBlock then
      -- they got their guard up mid-route: stop feeding the block
      self.route = nil
      return "abort"
    end
    if tgt.ragdolled then
      -- M1s can't touch a ragdolled body: skip to the next extender
      while r.steps[r.i] and r.steps[r.i][1] == "m1" do r.i = r.i + 1 end
      r.stepT = now
    elseif now < (self.ready.m1string or 0) then
      -- string cooldown: jump to the next extender
      while r.steps[r.i] and r.steps[r.i][1] == "m1" do r.i = r.i + 1 end
      r.stepT = now
    elseif tgt._d <= kit.m1Range + 0.8 and self:_canM1(now) then
      -- The 4th punch of a string that misses or lands on a guard stuns the
      -- one who threw it. With three thrown and them slipping out of reach,
      -- the string is let go instead.
      local fourth = cfg.safeFourth and self.combo >= 3 and now - self.lastM1 <= kit.comboReset
      if fourth and not tgt.stunned then
        local px, pz = self:_predict(tgt, tgt._m, lat + (kit.m1Windup or 0.12))
        if hyp(px - me.pos.x, pz - me.pos.z) > kit.m1Range + 0.2 then
          self.stats.fourthsHeld = (self.stats.fourthsHeld or 0) + 1
          self.route = nil
          return "abort"
        end
      end
      self:_m1(it, now)
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "upper" then
    -- mini uppercut: the 4th M1 with jump held. It launches them for a move.
    if tgt.blocking and not tgt.stunned and not tgt.ragdolled and not r.intoBlock then
      self.route = nil
      return "abort"
    end
    if tgt.ragdolled or now < (self.ready.m1string or 0) or tgt._d > kit.m1Range + 1.5 then
      r.i = r.i + 1
      r.stepT = now
    elseif self:_canM1(now) then
      self:_m1(it, now)
      it.jump = true
      it.jumpOrder = "m1first"
      it.upper = true
      self.stats.uppercuts = (self.stats.uppercuts or 0) + 1
      r.i = r.i + 1
      r.stepT = now
    end
  elseif kind == "dash" then
    if st[2] == "side" then
      -- a side dash in the middle of a combo (to catch them, or to cancel end lag)
      if cfg.autoDash and self:_isReady("side", me) then
        local dd = "left"
        if self.strafeSign > 0 then dd = "right" end
        self:_dash(it, dd, "side", cfg.sideDashCooldown)
      end
    elseif cfg.autoDash and self:_isReady("front", me) then
      local px, pz = self:_predict(tgt, tgt._m, lat + 0.1)
      it.lookAt = { x = px, y = tgt.pos.y, z = pz }
      self:_dash(it, st[2], "front", cfg.frontDashCooldown)
    end
    r.i = r.i + 1
    r.stepT = now
  elseif kind == "skill" then
    -- a route skill is an extender: only throw it into a combo (stunned / downed /
    -- in endlag), an unblockable into a guard, or a move with its own i-frames
    local open = tgt.stunned or tgt.ragdolled or tgt.recovering
    local slot = nil
    local allowed = {}
    for j = 2, #st do
      local mv = moves[st[j]]
      if mv and cfg.useSkills and self:_isReady(mv.key, me) and tgt._d <= mv.range + 1
         and (open or mv.iframes or (tgt.blocking and (mv.unblockable or mv.breaksGuard)) or not cfg.tradeCheck) then
        if not slot then slot = st[j] end
        allowed[#allowed + 1] = st[j]
      end
    end
    local px, pz = nil, nil
    if slot and cfg.think then
      -- weigh the ones allowed: the best one, aimed where they'll be, or none
      slot, px, pz = self:_think(me, tgt, moves, allowed, lat, open)
    end
    if slot then
      local mv = moves[slot]
      if not px then px, pz = self:_predict(tgt, tgt._m, lat + (mv.windup or 0)) end
      self:_useSkill(it, me, slot, moves, px, pz, r.name)
    end
    r.i = r.i + 1
    r.stepT = now
  end
  return "busy"
end

--------------------------------------------------------------------------------
-- DEFENSE: counter / block / evade / anticipation
--------------------------------------------------------------------------------
-- Block only covers the front: turn to the danger (the thrown object, or
-- whoever is swinging), which may not be the target we're locked onto.
local function faceDanger(it, me, threat)
  local src = threat and threat.src
  if not (src and src.pos) then return end
  local x, z = src.pos.x, src.pos.z
  if threat.kind == "projectile" and src.vel then
    -- a projectile: look back along its path
    x, z = me.pos.x - src.vel.x, me.pos.z - src.vel.z
  end
  it.lookAt = { x = x, y = me.pos.y, z = z }
  it.face = true
end

function Brain:_defend(it, me, foes, threat, free, now, lat)
  local cfg, kit = self.cfg, self.kit
  -- anticipation: pre-block the next beat of an attack rhythm
  if not threat and cfg.expAnticipation and cfg.autoBlock and (free or self.blocking) then
    for i = 1, #foes do
      local o = foes[i]
      -- (not while they're in the recovery of a swing: that's our opening)
      if o._d < 9 and not o.attacking and not o.ragdolled and not o.stunned and not o.recovering and o._facing > 0.3 then
        local pAtk, beat = self:_anticipate(o._m)
        if beat and pAtk >= 0.6 then
          local dtb = beat - (now + lat * 0.5)
          if dtb > -0.08 and dtb < 0.16 then
            threat = { kind = "anticipated", src = o, d = o._d, pAtk = pAtk }
            self.stats.anticipations = self.stats.anticipations + 1
            break
          end
        end
      end
    end
  end
  if not threat then
    -- the guard stays up a moment after a blocked hit (the next one of the
    -- string is usually right behind it), but not through a punish window:
    -- their swing is over and they're in reach
    local tg = self._tgt
    local open = tg ~= nil and (tg.recovering or tg.stunned) and tg._d <= kit.m1Range + 1.5
    if self.blocking and now < self.blockUntil and not open then
      it.block = true
      self:_setState(it, "BLOCK", "holding guard")
      return true
    end
    self.blocking = false
    return false
  end
  it.threat = threat.kind
  -- for the host's on-screen marks: who or what the danger is
  local tsrc = threat.src
  if tsrc then
    it.threatId = tsrc.id
    if threat.kind == "projectile" and tsrc.pos and tsrc.vel then
      it.threatPath = { x = tsrc.pos.x, y = tsrc.pos.y, z = tsrc.pos.z, vx = tsrc.vel.x, vz = tsrc.vel.z }
    end
  end
  local fx, fz = self:_facing(it, me)

  -- projectiles / beams: get out of the lane
  if threat.kind == "projectile" or threat.kind == "ranged" then
    if cfg.autoDash and free and self:_isReady("side", me) then
      local wx, wz = 0, 0
      local src = threat.src
      if threat.kind == "projectile" and threat.ox and threat.oz then
        wx, wz = unit(threat.ox, threat.oz)
      elseif src and src._ux and src._uz then
        wx, wz = -src._uz * self.strafeSign, src._ux * self.strafeSign
      end
      if wx == 0 and wz == 0 then wx, wz = -fz * self.strafeSign, fx * self.strafeSign end
      local d = relDir(fx, fz, wx, wz)
      if d == "front" or d == "back" then
        if self.strafeSign > 0 then d = "right" else d = "left" end
      end
      self:_dash(it, d, "side", cfg.sideDashCooldown)
      self:_setState(it, "EVADE", "side dash out of a " .. threat.kind)
      return true
    end
    -- an awakened enemy's move up close is often unblockable and huge: don't
    -- stand there and block it, back dash out (it has armor)
    local src = threat.src
    if src and src.awakened and (src._d or 99) < 10 and cfg.autoDash and free and self:_isReady("front", me) then
      self:_dash(it, "back", "front", cfg.frontDashCooldown)
      self:_setState(it, "EVADE", "back dash out of an awakened move")
      return true
    end
    if src and src.awakened and (src._d or 99) < 10 then
      it._flee = src
      if free then it.jump = true end
      self:_setState(it, "EVADE", "getting away from an awakened move")
      return true
    end
    if cfg.autoBlock then
      it.block = true
      faceDanger(it, me, threat)
      if not self.blocking then
        self.blocking = true
        self.blockStart = now
        self.stats.block = self.stats.block + 1
      end
      self.blockUntil = now + 0.2
      self:_setState(it, "BLOCK", "blocking a " .. threat.kind)
      return true
    end
    return false
  end

  -- a move a guard doesn't stop (a grab, an unblockable): get out of it.
  -- Side dash across it, else back dash, else walk and jump away.
  if threat.kind == "unblock" then
    self.blocking = false
    self.route = nil
    self.stats.unblockDodges = (self.stats.unblockDodges or 0) + 1
    local what = tostring(threat.name or "their move")
    if cfg.autoDash and free and self:_isReady("side", me) then
      local d = "left"
      if self.strafeSign > 0 then d = "right" end
      self:_dash(it, d, "side", cfg.sideDashCooldown)
      self:_setState(it, "EVADE", what .. " can't be blocked: side dash")
      return true
    end
    if cfg.autoDash and free and self:_isReady("front", me) then
      self:_dash(it, "back", "front", cfg.frontDashCooldown)
      self:_setState(it, "EVADE", what .. " can't be blocked: back dash")
      return true
    end
    it._flee = threat.src
    self:_setState(it, "EVADE", what .. " can't be blocked: getting out of reach")
    return true
  end

  -- a downslam goes through a guard: counter it, or get out from under it
  if threat.kind == "slam" then
    self.blocking = false
    self.stats.slamsRead = (self.stats.slamsRead or 0) + 1
    local sSlot, sMove = nil, nil
    if cfg.autoCounter and free then sSlot, sMove = self:_roleReady(me, "counter") end
    if sSlot then
      self:_useSkill(it, me, sSlot, me.awakened and kit.awakened or kit.moves, nil, nil, "counter")
      self.stats.counter = self.stats.counter + 1
      self:_setState(it, "COUNTER", sMove.name .. " vs their downslam")
      return true
    end
    if cfg.autoDash and free and self:_isReady("side", me) then
      local d = "left"
      if self.strafeSign > 0 then d = "right" end
      self:_dash(it, d, "side", cfg.sideDashCooldown)
      self:_setState(it, "EVADE", "side dash out from under a downslam")
      return true
    end
    it._flee = threat.src
    self:_setState(it, "EVADE", "backing out from under a downslam")
    return true
  end

  -- grabs ignore block: leave
  if threat.kind == "grab" then
    if cfg.autoDash and free and self:_isReady("side", me) then
      local d = "left"
      if self.strafeSign > 0 then d = "right" end
      self:_dash(it, d, "side", cfg.sideDashCooldown)
      self:_setState(it, "EVADE", "dodging a grab")
      return true
    end
    it._flee = threat.src
    if free and threat.d and threat.d < 7 then
      it.jump = true    -- most grabs catch you on the ground: hop over it while backing off
      self.stats.jumps = (self.stats.jumps or 0) + 1
      self:_setState(it, "EVADE", "jumping away from a grab")
      return true
    end
    self:_setState(it, "EVADE", "backing off a grab")
    return true
  end

  -- a forward dash on its way: step out of its line with a side dash (it
  -- whiffs and they're open), else meet it with the guard up. Block stops a
  -- forward dash; a counter is only thrown once it's close.
  local farRush = threat.kind == "rush" and (threat.d or 0) >= 8
  if farRush and cfg.autoDash and free and self:_isReady("side", me) then
    local src = threat.src
    local d = "left"
    if self.strafeSign > 0 then d = "right" end
    if src and src._ux then
      local wx, wz = -src._uz * self.strafeSign, src._ux * self.strafeSign
      d = relDir(fx, fz, wx, wz)
      if d == "front" or d == "back" then
        if self.strafeSign > 0 then d = "right" else d = "left" end
      end
    end
    self:_dash(it, d, "side", cfg.sideDashCooldown)
    self.stats.dashDodges = (self.stats.dashDodges or 0) + 1
    self:_setState(it, "EVADE", "side dash out of their forward dash")
    return true
  end

  -- an ultimate swinging at us: the back dash has armor and clears wide hits
  if threat.kind == "ult" and cfg.autoDash and free and self:_isReady("front", me) then
    self:_dash(it, "back", "front", cfg.frontDashCooldown)
    self:_setState(it, "EVADE", "armored back dash out of an ultimate")
    return true
  end

  -- a swing from behind by someone who isn't our target: turning to guard it
  -- shows our back to the target, so step out with a side dash when one is up
  local rsrc = threat.src
  if rsrc and threat.kind == "melee" and rsrc ~= self._tgt and self._tgt and me.look and rsrc._ux
     and fin(me.look.x) and fin(me.look.z) and (me.look.x * rsrc._ux + me.look.z * rsrc._uz) < -0.3
     and cfg.autoDash and free and self:_isReady("side", me) then
    local d = "left"
    if self.strafeSign > 0 then d = "right" end
    self:_dash(it, d, "side", cfg.sideDashCooldown)
    self.stats.rearDodges = (self.stats.rearDodges or 0) + 1
    self:_setState(it, "EVADE", "swing from behind: side dash out")
    return true
  end

  -- melee / ult / anticipated: counter if we can, else hold block
  local cSlot, cMove = nil, nil
  local readOk = threat.kind ~= "anticipated" or (cfg.counterReads and (threat.pAtk or 0) >= 0.72)
  if farRush then readOk = false end
  -- timing: a counter window is short. Throw it while their swing is still
  -- winding up (it catches the hit), not at a swing that has already landed
  -- or missed, and never at someone standing in their own counter stance.
  local csrc = threat.src
  if csrc and threat.kind == "melee" then
    if fin(csrc.actionT) and now - csrc.actionT > (cfg.counterFresh or 0.2) + (cfg.reactionTime or 0) then readOk = false end
    if csrc.countering then readOk = false end
    if csrc.attackUncounterable then readOk = false end      -- a counter doesn't catch this move
    local reach = (tonumber(csrc.attackRange) or cfg.assumedEnemyReach) + 0.5
    if csrc._d and csrc._d > reach then readOk = false end
  end
  if readOk and threat.kind ~= "ult" and cfg.autoCounter and free then
    cSlot, cMove = self:_roleReady(me, "counter")
  end
  if cSlot then
    self:_useSkill(it, me, cSlot, me.awakened and kit.awakened or kit.moves, nil, nil, "counter")
    self.stats.counter = self.stats.counter + 1
    self.blocking = false
    self:_setState(it, "COUNTER", cMove.name .. " vs " .. tostring(threat.src and threat.src.name or "attack"))
    return true
  end
  if cfg.autoBlock and (free or self.blocking) then
    -- turtle breaker: swarmed for too long -> clear space with an AoE
    -- (someone whose character grabs and breaks guards: don't sit behind the guard)
    local maxBlock = cfg.maxBlock or 1.2
    local gtr = cfg.think and threat.src and threat.src._kit and self:_traits(threat.src) or nil
    if gtr and gtr.grappler then maxBlock = math.min(maxBlock, 0.6) end
    if self.blocking and now - self.blockStart > maxBlock and free then
      local near = 0
      for i = 1, #foes do if foes[i]._d < 7 then near = near + 1 end end
      local bSlot = nil
      if near >= 1 then bSlot = self:_roleReady(me, "breakout") end
      if bSlot then
        self.blocking = false
        self:_useSkill(it, me, bSlot, me.awakened and kit.awakened or kit.moves, nil, nil, "breakout", true)
        self:_setState(it, "BREAKOUT", "AoE out of a long block")
        return true
      end
      if cfg.autoDash and self:_isReady("side", me) then
        self.blocking = false
        local d = "left"
        if self.strafeSign > 0 then d = "right" end
        self:_dash(it, d, "side", cfg.sideDashCooldown)
        self:_setState(it, "EVADE", "dash out of a long block")
        return true
      end
    end
    it.block = true
    faceDanger(it, me, threat)
    if not self.blocking then
      self.blocking = true
      self.blockStart = now
      self.stats.block = self.stats.block + 1
    end
    self.blockUntil = now + 0.22
    self.route = nil
    local why = "blocking " .. threat.kind
    if threat.kind == "anticipated" then why = "pre-blocking their rhythm" end
    self:_setState(it, "BLOCK", why)
    return true
  end
  if cfg.autoDash and free and self:_isReady("side", me) then
    local d = "left"
    if self.strafeSign > 0 then d = "right" end
    self:_dash(it, d, "side", cfg.sideDashCooldown)
    self:_setState(it, "EVADE", "side dash away from " .. threat.kind)
    return true
  end
  return false
end

--------------------------------------------------------------------------------
-- OFFENSE (combat state machine)
--------------------------------------------------------------------------------
-- Nothing to throw (the M1 string is on cooldown) with them standing in reach
-- and looking at us: keep the guard up instead of standing there open.
function Brain:_guardIdle(it, me, tgt, now)
  local cfg = self.cfg
  if not cfg.autoBlock or it.m1 or it.skill or it.dash or it.jump or it.ult then return false end
  if now >= (self.ready.m1string or 0) then return false end
  if tgt.stunned or tgt.ragdolled or tgt.recovering or (tgt._facing or 0) < 0.3 then return false end
  if tgt._d > self.kit.m1Range + 1.5 then return false end
  -- (The network doesn't get to drop this guard: letting it veto the guard
  -- cost a fight in the arena. Its guess feeds the simulated exchanges.)
  it.block = true
  if not self.blocking then
    self.blocking = true
    self.blockStart = now
    self.stats.block = self.stats.block + 1
  end
  self.blockUntil = now + 0.15
  self:_setState(it, "BLOCK", "string on cooldown: guard up")
  return true
end

-- A ranged poke at tgt with the first ready poke move (normal moves).
-- intoBlock = also fire at a raised guard. True when a poke was tried.
function Brain:_poke(it, me, tgt, lat, minD, why, intoBlock)
  local kit = self.kit
  local slots = kit._rn.poke
  local reflect = tgt._m and tgt._m.reflects and (tgt.countering or self:_up(tgt._m, "counter"))
  for i = 1, #slots do
    local mv = kit.moves[slots[i]]
    local bounced = reflect and mv.projectileSpeed and not mv.uncounterable
    if tgt._d >= minD and tgt._d <= mv.range and (intoBlock or not tgt.blocking or mv.unblockable)
       and not bounced and self:_isReady(mv.key, me) then
      local ok, px, pz = self:_gate(me, tgt, mv, lat)
      if ok then self:_useSkill(it, me, slots[i], kit.moves, px, pz, why) end
      return true
    end
  end
  return false
end

function Brain:_kite(it, me, tgt, free, now, lat)
  local cfg = self.cfg
  local d = tgt._d
  it._desired = 18
  it.sprint = d < 14
  if free and cfg.useSkills then self:_poke(it, me, tgt, lat, 7, "kite poke", false) end
  if free and not it.skill and d < 6 and cfg.autoDash and self:_isReady("front", me) then
    self:_dash(it, "back", "front", cfg.frontDashCooldown)
  end
  self:_setState(it, "KITE", "low HP: spacing and poking")
end

function Brain:_bait(it, me, tgt, free, now, lat)
  local cfg = self.cfg
  local b = self.baitState
  if not b or b.id ~= tgt.id or now - b.t > 2.4 then
    b = { id = tgt.id, t = now }
    self.baitState = b
    self.stats.baits = self.stats.baits + 1
    self:_log("bait", tostring(tgt.name))
  end
  local el = now - b.t
  if el < 0.45 then it._desired = 5.0 else it._desired = 9.5 end
  if free and el >= 0.4 and el < 0.7 and cfg.autoDash and self:_isReady("side", me) then
    local d = "left"
    if self.strafeSign > 0 then d = "right" end
    self:_dash(it, d, "side", cfg.sideDashCooldown)
  end
  -- projectiles can't be countered: poke while they sit on it
  if free and not it.dash and cfg.useSkills and not me.awakened then
    self:_poke(it, me, tgt, lat, 6, "poke a counter", true)
  end
  self:_setState(it, "BAIT", "their counter is up: feinting")
end

-- PUNCH TRAP: stay glued to the target and keep them in hitstun so they
-- can't move, block or use a move.
--  * The string is a true downslam: M1, M1, the 3rd M1 with a jump on it,
--    then the slam (4th M1 in the air) lands before the 3rd hit's stun ends,
--    so they can't ragdoll cancel it. A plain 4th M1 would knock them away.
--    When an extender is ready, two strings are bridged with it and a forward
--    dash first (Shove + dash, Consecutive Punches, ...).
--  * They're down: stand over them (a move that hits downed targets if any).
--  * They stand up with 0.5 s of stun immunity. Beat it with, in order: a
--    downslam on the get-up frame if our string is still at 3 (upside-down
--    ragdoll); a C-shaped forward dash or a side dash round to their back if
--    they come up guarding (block only covers the front); a forward dash
--    (it goes through the immunity); else guard until the immunity is over.
--  * Their counter is ready and they're free: bait it first (feints, pokes
--    from range) for up to baitLimit seconds; once stunned they can't use it.
--  * Out of reach: dash or sprint straight back in.
function Brain:_trap(it, me, tgt, free, now, lat)
  local cfg, kit = self.cfg, self.kit
  local d = tgt._d
  local tr = self.trapState
  if not tr or tr.id ~= tgt.id then
    tr = { id = tgt.id, wasDown = false, upT = nil }
    self.trapState = tr
  end
  it._navTarget = tgt
  it._desired = 1.8
  it.sprint = d > 6
  if tgt.ragdolled then
    tr.wasDown = true
    it._desired = 2.2
    local slot, mv = nil, nil
    if free and cfg.useSkills then slot, mv = self:_roleReady(me, "otg") end
    if slot then
      local px, pz = self:_predict(tgt, tgt._m, lat + mv.windup)
      self:_useSkill(it, me, slot, me.awakened and kit.awakened or kit.moves, px, pz, "trap: hit them while down")
      self:_setState(it, "TRAP", mv.name .. " on the ground")
      return
    end
    self:_setState(it, "TRAP", "standing over them for the wake-up")
    return
  end
  if tr.wasDown then
    tr.wasDown = false
    tr.upT = now
  end
  -- their counter is ready and they're free to throw it (once they're stunned
  -- they can't): the opener or a wake-up dash would feed it. Bait it out first
  -- (feint in and out, poke from range), for a few seconds at most.
  local m = tgt._m
  if cfg.baitCounters and m and m.hasCounter and self:_up(m, "counter") and not tgt.stunned and cfg.expEnemyModel
     and now >= (self.noBaitUntil or 0) then
    if self.baitTarget ~= tgt.id or now - (self.baitLast or -100) > 1.5 then
      self.baitTarget, self.baitSince = tgt.id, now
    end
    self.baitLast = now
    if now - self.baitSince < (cfg.baitLimit or 1.2) then
      self:_bait(it, me, tgt, free, now, lat)
      self:_setState(it, "TRAP", "baiting their counter before the trap")
      return
    end
    self.noBaitUntil = now + 15
  end
  if d > kit.m1Range + 0.5 then
    if free and cfg.autoDash and d >= 6 and d <= 20 and self:_isReady("front", me) then
      local px, pz = self:_predict(tgt, tgt._m, lat + 0.15)
      it.lookAt = { x = px, y = tgt.pos.y, z = pz }
      self:_dash(it, "front", "front", cfg.frontDashCooldown)
      if cfg.curveDash and d >= 11 then it.dashCurve = self.strafeSign end
      self:_setState(it, "TRAP", "dashing back in")
      return
    end
    self:_setState(it, "TRAP", "chasing them down")
    return
  end
  -- they just stood up: 0.5 s of stun immunity to get through
  if tr.upT and now - tr.upT < 0.55 then
    if not free then
      self:_setState(it, "TRAP", "waiting on their wake-up")
      return
    end
    local moves = me.awakened and kit.awakened or kit.moves
    -- our string is still at 3: jump + M1 slams them on the get-up frame
    if kit.routes.getup and cfg.useDownslam and self.combo >= 3 and now - self.lastM1 < (kit.comboReset or 1.1) - 0.1 then
      tr.upT = nil
      self:_startRoute("getup", tgt, now)
      self.route.intoBlock = true
      self:_runRoute(it, me, tgt, moves, free, now, lat)
      self:_setState(it, "TRAP", "downslam on their get-up")
      return
    end
    if cfg.autoDash and tgt.blocking then
      -- guard up on the get-up: go round it, to their back
      if self:_isReady("front", me) then
        tr.upT = nil
        self:_dash(it, "front", "front", cfg.frontDashCooldown)
        it.dashCurve = self.strafeSign * 2      -- a wide C round their guard
        self.stats.cDash = (self.stats.cDash or 0) + 1
        self:_setState(it, "TRAP", "C-dash round their guard")
        return
      end
      if self:_isReady("side", me) then
        tr.upT = nil
        local dd = "left"
        if self.strafeSign > 0 then dd = "right" end
        self:_dash(it, dd, "side", cfg.sideDashCooldown)
        self:_setState(it, "TRAP", "side dash behind their guard")
        return
      end
    elseif cfg.autoDash and self:_isReady("front", me) then
      tr.upT = nil
      local px, pz = self:_predict(tgt, tgt._m, lat + 0.1)
      it.lookAt = { x = px, y = tgt.pos.y, z = pz }
      self:_dash(it, "front", "front", cfg.frontDashCooldown)
      self:_setState(it, "TRAP", "forward dash through their wake-up")
      return
    end
    if cfg.autoBlock then it.block = true end
    self:_setState(it, "TRAP", "guarding until their wake-up immunity ends")
    return
  end
  tr.upT = nil
  if not free then
    self:_setState(it, "TRAP", "stringing")
    return
  end
  if cfg.useDownslam and not me.awakened and now >= (self.ready.m1string or 0) then
    local moves = kit.moves
    -- an extender is ready and they're open: bridge two strings with it
    local useExt = false
    if kit.routes.trapext and not tgt.blocking and cfg.useSkills then
      for _, st in ipairs(kit.routes.trapext) do
        if st[1] == "skill" then
          for j = 2, #st do
            local mv = moves[st[j]]
            if mv and self:_isReady(mv.key, me) then useExt = true end
          end
        end
      end
    end
    local name = (useExt and "trapext") or (kit.routes.slambreak and "slambreak") or nil
    if name then
      self:_startRoute(name, tgt, now)
      self:_runRoute(it, me, tgt, moves, free, now, lat)
      self:_setState(it, "TRAP", name == "trapext" and "two strings bridged with an extender" or "true downslam string")
      return
    end
  end
  if self:_canM1(now) then
    self:_m1(it, now)
    self:_setState(it, "TRAP", "punching")
    return
  end
  self:_setState(it, "TRAP", "in their face")
end

function Brain:_approach(it, me, tgt, free, now, lat, moves, tactic)
  local cfg = self.cfg
  local d = tgt._d
  -- Walk in to punching distance. (standoff = true brings back the old
  -- per-tactic waiting distances, which against real players mostly meant
  -- circling out of reach.)
  it._desired = 2.2
  if cfg.standoff then it._desired = tactic.dist end
  it.sprint = d > 16
  -- their swing started out of reach: don't walk into it. Stop just outside
  -- until the hit has passed, then go in on the recovery.
  if tgt._whiffAge then
    local r = (tonumber(tgt.attackRange) or cfg.assumedEnemyReach) + 1.0
    if d < r + 2.5 then
      it._desired = r
      self:_setState(it, "APPROACH", "their swing can't reach: waiting it out")
      return
    end
  end
  -- patience: a waiting tactic (counterfish, bait, zone) against someone who
  -- waits too is two people standing still. After a beat with nothing thrown
  -- by either side, walk in and start it.
  local so = self.standoff
  if not so or so.id ~= tgt.id or tgt.attacking or now - (so.seen or -100) > 0.5 then
    so = { id = tgt.id, t = now }
    self.standoff = so
  end
  so.seen = now
  local impatient = now - so.t > (cfg.patience or 1.5)
  if impatient and it._desired > 2.2 then it._desired = 2.2 end
  local aggr = tactic.aggr * cfg.aggression
  -- a zoner wants us at range: get in at once (dash as soon as it is up)
  local tr = cfg.think and self:_traits(tgt) or nil
  if tr and tr.zoner then aggr = 1 end
  -- a step or two from punching range: walk in and punch. A slow move here
  -- loses to their quicker M1 or forward dash.
  local close = d <= self.kit.m1Range + 3 and not tgt.recovering and not tgt.stunned
  -- they're on their way in: a move whose animation outlasts their walk to
  -- punching range hands them the first hit
  local eta = 99
  if not tgt.recovering and not tgt.stunned and not tgt.ragdolled then
    local closing = -(tgt._m.vx * tgt._ux + tgt._m.vz * tgt._uz)
    if closing > 4 then eta = math.max(d - self.kit.m1Range - 1, 0) / closing end
  end
  if free and cfg.useSkills then
    local kit = self.kit
    local order = me.awakened and kit.approachAwk or kit.approach
    local pbChance = aggr
    if not me.awakened and cfg.expEnemyModel and self:_up(tgt._m, "side") and not tgt.stunned and not tgt.recovering then
      pbChance = aggr * 0.3   -- they'd just side dash a raw charge
    end
    for i = 1, #order do
      local slot = order[i]
      local mv = moves[slot]
      if mv then
        local blockedOut = mv.poke and not mv.noRoll and tgt.blocking and not mv.unblockable
        local tooClose = (close or eta < (mv.lock or 0.5) + 0.1) and not (mv.noRoll and mv.iframes)
        if d >= (mv.minRange or 6) and d <= mv.range and not blockedOut and not tooClose and self:_isReady(mv.key, me) then
          local go = true
          if not mv.noRoll then
            if mv.gap then go = self.rand() < pbChance else go = self.rand() < tactic.poke * cfg.aggression end
          end
          if go then
            local ok, px, pz = self:_gate(me, tgt, mv, lat)
            if ok then
              self:_useSkill(it, me, slot, moves, px, pz, mv.gap and "gap close" or "poke")
              self:_setState(it, "APPROACH", mv.name .. (mv.gap and ": closing in" or ": from range"))
              return
            end
          end
        end
      end
    end
  end
  -- neutral jukes: a side dash in and out of their forward-dash range makes
  -- their dash (or a projectile) whiff, and costs only the 2 s side dash
  -- (1-on-1 only: in a crowd the side dash is worth more saved for a dodge)
  local crowd = false
  for _, o in ipairs(self._foes or {}) do
    if o ~= tgt and o._d < 18 then crowd = true end
  end
  if free and cfg.juke and cfg.autoDash and not crowd and d >= 9 and d <= 16 and tgt._facing > 0.5
     and not tgt.ragdolled and not tgt.attacking and now >= (self.nextJuke or 0) and self:_isReady("side", me)
     and self:_up(tgt._m, "dash") then
    self.nextJuke = now + 4 + self.rand() * 2
    local dd = "left"
    if self.strafeSign > 0 then dd = "right" end
    self:_dash(it, dd, "side", cfg.sideDashCooldown)
    self.stats.jukes = (self.stats.jukes or 0) + 1
    self:_setState(it, "APPROACH", "side dash juke")
    return
  end
  -- (A forward dash is stopped by a guard and caught by a counter: not into
  -- a raised guard, a counter stance or a counter that is ready.)
  local dashBeaten = cfg.safeDashIn and (tgt.blocking or tgt.countering
                     or (tgt._m.hasCounter and self:_up(tgt._m, "counter") and tgt._facing > 0.3))
  if free and cfg.autoDash and not dashBeaten and (tactic.name ~= "zone" or not cfg.standoff) and d >= 8 and d <= 20 and self:_isReady("front", me)
     and self.rand() < aggr then
    local px, pz = self:_predict(tgt, tgt._m, lat + 0.15)
    it.lookAt = { x = px, y = tgt.pos.y, z = pz }
    self:_dash(it, "front", "front", cfg.frontDashCooldown)
    -- curve in from the side: harder to block or counter head-on
    if cfg.curveDash and d >= 11 then it.dashCurve = self.strafeSign end
    -- the dash itself hits on contact: follow it with punches and a move
    self.dashIn = { id = tgt.id, t = now }
    self:_setState(it, "APPROACH", "front dash gap close")
    return
  end
  self:_setState(it, "APPROACH", "closing distance (" .. tactic.name .. ")")
end

function Brain:_offense(it, me, tgt, foes, free, now, lat, tactic)
  local cfg, kit = self.cfg, self.kit
  local m = tgt._m
  local d = tgt._d
  local moves = kit.moves
  if me.awakened then moves = kit.awakened end
  local hpFrac = 1
  if me.hp and me.maxHp and me.maxHp > 0 then hpFrac = me.hp / me.maxHp end
  local evasiveUp = self:_up(m, "evasive")
  local counterUp = m.hasCounter and self:_up(m, "counter")
  it._navTarget = tgt
  it._desired = 2.2
  if cfg.standoff then it._desired = tactic.dist end
  it.enemy = { evasiveUp = evasiveUp, counterUp = counterUp and true or false, dashUp = self:_up(m, "dash") }

  -- awaken when the bar is full (with Undying insurance: hold it for the low-HP
  -- moment so the death-awakening revive is live when it matters, or for a boss)
  if me.ult ~= nil and me.ult < 100 then self.ultFullSince = nil
  elseif me.ult ~= nil and not self.ultFullSince then self.ultFullSince = now end
  local heldLong = self.ultFullSince ~= nil and now - self.ultFullSince > 25   -- don't sit on it forever
  local holdUlt = cfg.expUndyingInsurance and kit.reviveOnAwaken and hpFrac >= cfg.insuranceHp and not heldLong
  if free and cfg.useUltimate and not me.awakened and d < 30 and not holdUlt and self:_ultReady(me, now)
     and not self:_friendNear(me, 12) then
    it.ult = true
    self:_spend("ult", 3)
    self.ultTryAt = now + cfg.ultRetryInterval
    self.lockUntil = now + 1.2
    self.stats.ult = self.stats.ult + 1
    self.route = nil
    self:_log("ult", "awakening")
    self:_setState(it, "AWAKEN", "ultimate ready: " .. tostring(kit.awakenName or "awakening"))
    return
  end

  -- trade check: someone's swing is already coming and lands before ours would
  if cfg.tradeCheck and cfg.autoBlock and not me.busy then
    local fast = self:_fasterSwing(foes, now, lat)
    if fast then
      self.route = nil
      it.block = true
      if not self.blocking then
        self.blocking = true
        self.blockStart = now
        self.stats.block = self.stats.block + 1
      end
      self.blockUntil = now + 0.2
      self.stats.tradesAvoided = (self.stats.tradesAvoided or 0) + 1
      self:_setState(it, "BLOCK", "their swing lands first: guard, then punish")
      return
    end
  end

  if hpFrac < cfg.retreatHp and not me.awakened and not cfg.punchTrap then
    self.route = nil
    return self:_kite(it, me, tgt, free, now, lat)
  end

  -- An armored or invincible move (known by its id or name): punches don't
  -- stop it, so punching on just eats it. Stop the string. If a guard holds
  -- it, guard; a move a guard doesn't hold is dashed out of in _defend.
  if cfg.respectArmor and tgt.attackArmor and tgt.attacking and not tgt.ragdolled then
    self.route = nil
    self.stats.armorHolds = (self.stats.armorHolds or 0) + 1
    local reach = (tonumber(tgt.attackRange) or cfg.assumedEnemyReach) + 2
    if d <= reach and not tgt.attackUnblockable and cfg.autoBlock and (free or self.blocking) then
      it.block = true
      if not self.blocking then
        self.blocking = true
        self.blockStart = now
        self.stats.block = self.stats.block + 1
      end
      self.blockUntil = now + 0.2
      self:_setState(it, "BLOCK", tostring(tgt.moveName or "their move") .. " has armor: guarding, not punching into it")
    else
      it._desired = reach + 1.5
      self:_setState(it, "EVADE", tostring(tgt.moveName or "their move") .. " has armor: staying out of it")
    end
    return
  end

  -- sitting in counter stance: don't feed it (a string in progress stops too)
  if tgt.countering then
    self.route = nil
    self.stats.counterHolds = (self.stats.counterHolds or 0) + 1
    it._desired = 10
    if free and cfg.useSkills and not me.awakened then self:_poke(it, me, tgt, lat, 6, "shoot the counter", true) end
    self:_setState(it, "BAIT", "they're in counter stance: waiting it out")
    return
  end

  if self.route then
    if self:_runRoute(it, me, tgt, moves, free, now, lat) ~= "abort" then
      if cfg.punchTrap then self:_setState(it, "TRAP", self.route and self.route.name == "slambreak" and "3 M1s into a downslam" or "stringing") end
      return
    end
  end

  if cfg.punchTrap then return self:_trap(it, me, tgt, free, now, lat) end

  -- punish recovery / whiffs
  local recent = now - m.lastActionEnd < 0.3 and m.lastEndedAct ~= nil
                 and (ATTACK[m.lastEndedAct] or m.lastEndedAct == "counter")
  if free and d < 8.5 and not tgt.ragdolled and (tgt.recovering or recent) then
    local r = self:_routeFor(me, evasiveUp)
    self:_startRoute(r, tgt, now)
    self.stats.punishes = self.stats.punishes + 1
    self:_runRoute(it, me, tgt, moves, free, now, lat)
    self:_setState(it, "PUNISH", "punishing their endlag (" .. r .. ")")
    return
  end

  -- their counter is up: bait it out instead of walking into it. Only for a
  -- few seconds: someone who never throws it would keep the AI hovering out
  -- of reach doing nothing, so after that it goes in anyway.
  if cfg.baitCounters and cfg.expEnemyModel and counterUp and d < 12 and not tgt.attacking and not tgt.ragdolled
     and not tgt.stunned and not tgt.blocking and now >= (self.noBaitUntil or 0) then
    if self.baitTarget ~= tgt.id or now - (self.baitLast or -100) > 1.5 then
      self.baitTarget, self.baitSince = tgt.id, now
    end
    self.baitLast = now
    if now - self.baitSince < (cfg.baitLimit or 1.2) then
      return self:_bait(it, me, tgt, free, now, lat)
    end
    self.noBaitUntil = now + 15
    self:_log("bait", "they won't throw the counter: going in")
  end

  -- execute a low target
  if free and cfg.useSkills and tgt.hp and tgt.hp <= 18 and d <= 10 then
    local slots = (me.awakened and kit._ra or kit._rn).execute
    for i = 1, #slots do
      local mv = moves[slots[i]]
      if d <= (mv.closeRange or 8) and self:_isReady(mv.key, me) then
        local px, pz = self:_predict(tgt, m, lat + mv.windup)
        self:_useSkill(it, me, slots[i], moves, px, pz, "execute")
        self:_setState(it, "EXECUTE", mv.name .. " finisher")
        return
      end
    end
  end

  if d > kit.m1Range + 0.5 then
    return self:_approach(it, me, tgt, free, now, lat, moves, tactic)
  end

  it._desired = 2.2
  if tgt.ragdolled then
    local slot, mv = nil, nil
    if free then slot, mv = self:_roleReady(me, "otg") end
    if slot then
      local px, pz = self:_predict(tgt, m, lat + mv.windup)
      self:_useSkill(it, me, slot, moves, px, pz, "hit them while down")
      self:_setState(it, "PRESSURE", mv.name .. " on a downed target")
      return
    end
    it._desired = 3.5
    self:_setState(it, "PRESSURE", "waiting for them to get up")
    return
  end

  -- Simulation 2: play the next exchange out against this player and take
  -- the plan that comes out best (see _simulate).
  local plan = nil
  if cfg.simulate and free and not tgt.stunned and not tgt.recovering and not self.route then
    plan = self.plan
    if not plan or plan.id ~= tgt.id or now - plan.t > 0.6 then plan = self:_simulate(me, tgt, now) end
  end
  -- The plan is worked out and shown, but only acted on with simAct: in the
  -- arena, acting on it (opening with a guard break because the simulations
  -- said so) lost fights the plain logic wins (Hard: 8 of 12 against 12 of 12).
  if cfg.simAct and cfg.simWait and plan and plan.name == "wait" and not tgt.attacking and tgt._facing > 0.3 and cfg.autoBlock
     and now >= (self.waitDone or 0) then
    -- guard up for a moment: the simulations say they swing first
    self.waitSince = self.waitSince or now
    if now - self.waitSince < 0.7 then
      it.block = true
      if not self.blocking then
        self.blocking = true
        self.blockStart = now
        self.stats.block = self.stats.block + 1
      end
      self.blockUntil = now + 0.15
      self:_setState(it, "BAIT", "guard up: " .. plan.sims .. " simulated exchanges say they swing first")
      return
    end
    self.waitSince, self.waitDone = nil, now + 3
  else
    self.waitSince = nil
  end
  local openBreak = cfg.simAct and plan ~= nil and plan.name == "break" and not tgt.blocking and now >= (self.breakDone or 0)
  if openBreak then self.breakDone = now + 2.5 end

  if tgt.blocking or openBreak then
    if free then
      local br = kit.routes.breaker
      local brSlot = nil
      if br and cfg.useSkills and not me.awakened then
        for i = 1, #br do
          if br[i][1] == "skill" then
            for j = 2, #br[i] do
              local mv = kit.moves[br[i][j]]
              if not brSlot and mv and self:_isReady(mv.key, me) then brSlot = br[i][j] end
            end
            break
          end
        end
      end
      if brSlot then
        self:_startRoute("breaker", tgt, now)
        self:_runRoute(it, me, tgt, moves, free, now, lat)
        self:_setState(it, "GUARDBREAK", "unblockable " .. kit.moves[brSlot].name)
        return
      end
      local gSlot, gMv = self:_roleReady(me, "gb", d)
      if not gSlot then gSlot, gMv = self:_roleReady(me, "grab", d) end
      if gSlot then
        local px, pz = self:_predict(tgt, m, lat + gMv.windup)
        self:_useSkill(it, me, gSlot, moves, px, pz, "guard break")
        self:_setState(it, "GUARDBREAK", gMv.name .. " through their guard")
        return
      end
      -- every character's own guard break: 3 M1s into the block, jump, slam
      if cfg.useDownslam and kit.routes.slambreak and not me.awakened and now >= (self.ready.m1string or 0)
         and d <= kit.m1Range + 0.5 then
        -- pick the string up where it is: after 3 M1s the next one has to be
        -- the one in the air (a 4th on the ground just ends the string)
        local c = 0
        if now - self.lastM1 <= kit.comboReset then c = self.combo end
        if c >= 3 and kit.routes.getup then
          self:_startRoute("getup", tgt, now)
        else
          self:_startRoute("slambreak", tgt, now)
          self.route.i = c + 1
        end
        self:_runRoute(it, me, tgt, moves, free, now, lat)
        self:_setState(it, "GUARDBREAK", "downslam through their guard")
        return
      end
      if cfg.autoDash and self:_isReady("side", me) then
        local dd = "left"
        if self.strafeSign > 0 then dd = "right" end
        self:_dash(it, dd, "side", cfg.sideDashCooldown)
        self:_setState(it, "GUARDBREAK", "side dash around their guard")
        return
      end
      if self:_canM1(now) then self:_m1(it, now) end
    end
    self:_setState(it, "GUARDBREAK", "chipping guard")
    return
  end

  -- reading the fight: two or more of them in reach of the character's
  -- crowd move -> use it; their counter is ready -> open with something a
  -- counter can't catch (a grab or a shot) instead of a punch
  if free and cfg.useStyle and cfg.useSkills and not me.awakened and kit.style then
    local cs = kit.style.crowd
    local cmv = cs and moves[cs]
    if cmv and self:_isReady(cmv.key, me) then
      local reach = math.min(cmv.range or 8, 10) + 1
      local n = 0
      for i = 1, #foes do
        local o = foes[i]
        if o._d <= reach and not o.ragdolled and (o == tgt or self:_hostile(o, now)) then n = n + 1 end
      end
      if n >= 2 and self:_useSkill(it, me, cs, moves, tgt.pos.x, tgt.pos.z, "crowd") then
        self.stats.crowdMoves = (self.stats.crowdMoves or 0) + 1
        self:_setState(it, "CROWD", cmv.name .. ": " .. n .. " of them in reach")
        return
      end
    end
    if counterUp and not tgt.stunned and not tgt.recovering and now - (self.counterOpenT or -100) > 4 then
      for slot = 1, #moves do
        local mv = moves[slot]
        if mv and not mv.counter and (mv.grab or mv.projectileSpeed or mv.ranged) and d <= (mv.range or 8)
           and d >= (mv.minRange or 0) and self:_isReady(mv.key, me) then
          local px, pz = self:_predict(tgt, m, lat + (mv.windup or 0))
          if self:_useSkill(it, me, slot, moves, px, pz, "beats a ready counter", true) then
            self.counterOpenT = now
            self.stats.counterOpeners = (self.stats.counterOpeners or 0) + 1
            self:_setState(it, "OPENER", mv.name .. ": their counter is up, and it can't catch this")
            return
          end
        end
      end
    end
  end

  if free then
    local r = self:_routeFor(me, evasiveUp)
    local di = self.dashIn
    local dashed = di ~= nil and di.id == tgt.id and now - di.t < 1.2
    -- (their evasive is down: the full combo comes first, dash or no dash)
    if dashed and r ~= "dump" and not me.awakened and kit.routes.dashcombo then r = "dashcombo" end
    self.dashIn = nil
    self:_startRoute(r, tgt, now)
    self:_runRoute(it, me, tgt, moves, free, now, lat)
    local label = kit.routeLabels and kit.routeLabels[r]
    if r == "dump" then
      self:_setState(it, "COMBO", "their evasive is down: " .. tostring(label or "full combo"))
    elseif r == "dashcombo" then
      self.stats.dashCombos = (self.stats.dashCombos or 0) + 1
      self:_setState(it, "COMBO", tostring(label or "forward dash landed: punches into a move"))
    end
    self:_guardIdle(it, me, tgt, now)
    return
  end
  self:_setState(it, "PRESSURE", "in their face")
end

--------------------------------------------------------------------------------
-- NAVIGATION: danger-field sampling planner (experimental) or simple steering
--------------------------------------------------------------------------------
function Brain:_navigate(it, me, tgt, foes, desired, projectiles, now)
  local cfg = self.cfg
  local mx, mz = me.pos.x, me.pos.z
  local tx, tz = tgt.pos.x, tgt.pos.z
  local bestX, bestZ = 0, 0

  if now >= self.nextStrafeFlip then
    self.strafeSign = -self.strafeSign
    self.nextStrafeFlip = now + 0.8 + self.rand() * 1.6
  end

  -- Close quarters: walk straight at them (or straight back out to the wanted
  -- distance). No sampling and no strafing: circling a target never lands a
  -- punch. The planner below is kept for the walk in from range and for when
  -- something has to be walked around (an effect on the ground, a thrown
  -- object's lane, a second attacker).
  -- (Keeping away from someone on purpose - an awakened enemy, low health -
  -- stays with the planner: backing off in a straight line just leaves the fight.)
  local direct = cfg.directClose and tgt._d <= 12 and desired <= 10.5
  if direct then
    local plist = projectiles or {}
    for j = 1, #plist do
      local p = plist[j]
      if p and p.pos and hyp(p.pos.x - mx, p.pos.z - mz) < 40 then direct = false; break end
    end
  end
  if direct and cfg.avoidHazards and self.hazards then
    local ux, uz = tgt._ux, tgt._uz
    for j = 1, #self.hazards do
      local h = self.hazards[j]
      local rx, rz = h.pos.x - mx, h.pos.z - mz
      local along = clamp(rx * ux + rz * uz, 0, tgt._d)
      if hyp(rx - ux * along, rz - uz * along) < h.radius + 2 then direct = false; break end
    end
  end
  if direct then
    for j = 1, #foes do
      local o = foes[j]
      if o ~= tgt and o._d < 9 and self:_hostile(o, now) then direct = false; break end
    end
  end

  if direct then
    local err = tgt._d - desired
    if err > 0.35 then
      -- lead their movement a little: cut a moving target off, don't trail it
      local m = tgt._m
      local lead = clamp(err / math.max(cfg.selfWalkSpeed, 1), 0, 0.45)
      local ax, az = tx - mx, tz - mz
      if m then ax, az = ax + m.vx * lead, az + m.vz * lead end
      bestX, bestZ = unit(ax, az)
      if bestX == 0 and bestZ == 0 then bestX, bestZ = tgt._ux, tgt._uz end
    elseif err < -0.9 then
      bestX, bestZ = -tgt._ux, -tgt._uz
    end
  elseif cfg.expDangerField then
    local reach = cfg.selfWalkSpeed * 0.45
    local wantX, wantZ = nil, nil
    if cfg.expWallRouting and tgt.wallDir and (tgt.wallDist or 99) < 16 then
      -- stand opposite the wall so our knockback pins them into it
      wantX = tx - tgt.wallDir.x * math.max(desired, 2.5)
      wantZ = tz - tgt.wallDir.z * math.max(desired, 2.5)
    end
    local bestS = -HUGE
    local plist = projectiles or {}
    for i = 0, 16 do
      local dx, dz = 0, 0
      if i > 0 then dx, dz = DIRS[i][1], DIRS[i][2] end
      local px, pz = mx + dx * reach, mz + dz * reach
      local dd = hyp(px - tx, pz - tz)
      local s = -abs(dd - desired)
      if wantX then s = s - hyp(px - wantX, pz - wantZ) * 0.35 end
      for j = 1, #foes do
        local o = foes[j]
        local hostile = o ~= tgt and self:_hostile(o, now)
        if o._d < 25 and o ~= tgt then
          local od = hyp(px - o.pos.x, pz - o.pos.z)
          if hostile then
            if od < 9 then s = s - (9 - od) * 0.55 end
            if o.attacking and not o.ragdolled then
              local r = (o.attackRange or cfg.assumedEnemyReach) + 1.5
              if od < r then s = s - (r - od) * 1.6 end
            end
          elseif od < 3 then
            s = s - (3 - od) * 0.4     -- just don't walk through a bystander
          end
        end
        if cfg.expMeatShield and hostile and o._d < 30 then
          -- free-for-all body blocking: keep our target between us and the
          -- others so their shots and AoE land on it, and never let anyone
          -- stand behind us
          local ax, az = unit(tx - px, tz - pz)
          local bx, bz, bd = unit(o.pos.x - px, o.pos.z - pz)
          local c = ax * bx + az * bz
          if bd > dd + 1 then s = s + clamp((c - 0.75) * 6, 0, 1.5) end
          if bd < 20 and c < 0 then s = s + c * 0.8 end
        end
      end
      for j = 1, #plist do
        local p = plist[j]
        if p and p.pos and p.vel then
          -- distance from candidate point to the projectile's next 0.8s of path
          local ax, az = p.pos.x, p.pos.z
          local bx, bz = ax + p.vel.x * 0.8, az + p.vel.z * 0.8
          local abx, abz = bx - ax, bz - az
          local ab2 = abx * abx + abz * abz
          if ab2 > 1e-6 then
            local t = clamp(((px - ax) * abx + (pz - az) * abz) / ab2, 0, 1)
            local cx, cz = ax + abx * t, az + abz * t
            if hyp(px - cx, pz - cz) < (p.radius or 1) + 2 then s = s - 6 end
          end
        end
      end
      local hz = self.hazards
      if cfg.avoidHazards and hz then
        for j = 1, #hz do
          local h = hz[j]
          local r = h.radius + 2.5
          local hd = hyp(px - h.pos.x, pz - h.pos.z)
          if hd < r then s = s - (r - hd) * 2.5 end
        end
      end
      s = s + (dx * self.prevMoveX + dz * self.prevMoveZ) * 0.6
      -- a little weave on the way in from range (harder to hit with a thrown
      -- object or a dash); never up close
      if cfg.strafe and tgt._d < 25 and tgt._d > 12 then
        s = s + (dx * -tgt._uz + dz * tgt._ux) * self.strafeSign * 0.35
      end
      if s > bestS then
        bestS = s
        bestX, bestZ = dx, dz
      end
    end
  else
    local ux, uz = tgt._ux, tgt._uz
    local radial = clamp((tgt._d - desired) / 3, -1, 1)
    local x, z = ux * radial, uz * radial
    if cfg.strafe and tgt._d < 25 and tgt._d > 12 then
      local s = 0.5 * self.strafeSign * (1 - abs(radial) * 0.6)
      x = x - uz * s
      z = z + ux * s
    end
    for j = 1, #foes do
      local o = foes[j]
      if o ~= tgt and o._d < 8 then
        local w = (8 - o._d) / 8 * 0.8
        x = x - o._ux * w
        z = z - o._uz * w
      end
    end
    local l
    bestX, bestZ, l = unit(x, z)
    if l < 0.15 then bestX, bestZ = 0, 0 end
  end

  -- stuck detection: trying to move but not moving -> jump and swap sides
  -- (A swing, a move, a stun or a guard slows or roots us: that isn't being
  -- stuck, and jumping out of it would wreck the string.)
  local moving = abs(bestX) + abs(bestZ) > 0.5
  local speed = 99
  if me.vel then speed = hyp(me.vel.x, me.vel.z) end
  local held = me.blocking or me.busy or me.stunned or now < self.lockUntil + 0.35 or now - self.lastM1 < 0.7
               or (fin(me.walkSpeed) and me.walkSpeed < cfg.selfWalkSpeed * 0.7)
  if moving and speed < 1.5 and not held and tgt._d > 5 then
    self.stuckT = self.stuckT + (self.step or 0.05)
    if self.stuckT > 0.7 then
      it.jump = true
      self.strafeSign = -self.strafeSign
      self.unstickUntil = now + 0.6
      self.stuckT = 0
    end
  else
    self.stuckT = 0
  end
  if now < self.unstickUntil then
    bestX, bestZ = unit(bestX - bestZ * self.strafeSign, bestZ + bestX * self.strafeSign)
  end
  it.move.x, it.move.z = bestX, bestZ
end

--------------------------------------------------------------------------------
-- AWAKENED ENEMIES: an awakened opponent hits far harder and has new moves.
-- Unless we're awakened too (or it's nearly dead), don't fight it: keep away,
-- chip it from range and let the awakening run out.
--------------------------------------------------------------------------------
-- True for an opponent whose awakening punishes any hit: The Strongest Hero's
-- Serious Mode can hide an invisible Death Counter that kills whoever hits it.
local function deadlyCounter(o)
  return o.awakened and o._kit ~= nil and o._kit.endsOnMove == true and o._kit.awakened ~= nil
         and o._kit.awakened[1] ~= nil and o._kit.awakened[1].counter == true
end

function Brain:_awakenedThreat(foes, me)
  if not self.cfg.respectAwakened then return nil end
  for i = 1, #foes do
    local o = foes[i]
    if o.awakened and o._d < 32 and not o.ragdolled then
      local frac = 1
      if o.hp and o.maxHp and o.maxHp > 0 then frac = o.hp / o.maxHp end
      if deadlyCounter(o) or o.deathCounter then return o end
      if not me.awakened and frac > 0.2 then return o end
    end
  end
  return nil
end

function Brain:_respect(it, me, o, free, now, lat)
  local cfg = self.cfg
  local d = o._d
  it._navTarget = o
  it._desired = cfg.respectDist
  it.sprint = true
  self.route = nil
  local closing = -(o._m.vx * o._ux + o._m.vz * o._uz)
  if free and cfg.autoDash and d < 10 then
    if self:_isReady("front", me) then
      self:_dash(it, "back", "front", cfg.frontDashCooldown)
      self:_setState(it, "RESPECT", "awakened enemy too close: back dash")
      return true
    end
    if closing > 6 and self:_isReady("side", me) then
      local dd = "left"
      if self.strafeSign > 0 then dd = "right" end
      self:_dash(it, dd, "side", cfg.sideDashCooldown)
      self:_setState(it, "RESPECT", "side dash away from an awakened rush")
      return true
    end
  end
  self.stats.respect = (self.stats.respect or 0) + 1
  if deadlyCounter(o) or o.deathCounter then
    -- any hit can trigger Death Counter: don't touch them until they use their move
    self:_setState(it, "RESPECT", tostring(o.name or "enemy") .. " is in Serious Mode: not hitting into a Death Counter")
    return true
  end
  if free and cfg.useSkills and d >= 10 then self:_poke(it, me, o, lat, 10, "chip an awakened enemy", false) end
  self:_setState(it, "RESPECT", tostring(o.name or "enemy") .. " is awakened: keeping away until it wears off")
  return true
end

--------------------------------------------------------------------------------
-- HAZARDS: lingering effects the host reports (a tornado, a stone coffin, a
-- crater) as { pos, radius, name }. We walk around them, dash out when one
-- holds us, and ragdoll-cancel out of one that knocked us down.
--------------------------------------------------------------------------------
function Brain:_readHazards(list)
  local out = {}
  if type(list) ~= "table" then return out end
  for i = 1, math.min(#list, 24) do
    local h = list[i]
    if type(h) == "table" and type(h.pos) == "table" and fin(h.pos.x) and fin(h.pos.z) then
      local r = tonumber(h.radius) or 4
      if not fin(r) then r = 4 end
      -- our own effects (h.mine) hurt them, not us
      if not h.mine then
        local px, pz = h.pos.x, h.pos.z
        -- a moving one (a tornado drifts): where it will be in a moment
        if type(h.vel) == "table" and fin(h.vel.x) and fin(h.vel.z) then
          px, pz = px + h.vel.x * 0.3, pz + h.vel.z * 0.3
        end
        local hgt = tonumber(h.height)
        if not fin(hgt) then hgt = 8 end
        local hz = { pos = { x = px, y = h.pos.y, z = pz }, radius = clamp(r, 1, 30), name = h.name, height = hgt }
        -- one we already gave up running from (see the exit in update)
        local ig = self.hazIgnore
        local ignored = ig ~= nil and self.now < ig.untilT
                        and (hyp(px - ig.x, pz - ig.z) < 5 or (ig.name ~= nil and ig.name == h.name))
        if not ignored then out[#out + 1] = hz end
      end
    end
  end
  return out
end

-- Someone other than the target, close, facing us and off to the side or
-- behind (not next to the target where we can see both).
function Brain:_flanker(me, tgt, foes)
  for i = 1, #foes do
    local o = foes[i]
    if o ~= tgt and o._d < 8 and not o.ragdolled and not o.stunned and (o._facing or 0) > 0.4
       and self:_hostile(o, self.now) then
      local c = o._ux * tgt._ux + o._uz * tgt._uz
      if c < 0.4 then return o end
    end
  end
  return nil
end

function Brain:_inHazard(me)
  local hz = self.hazards
  if not hz or not self.cfg.avoidHazards then return nil end
  for i = 1, #hz do
    local h = hz[i]
    -- on our level only: something far overhead or below can't touch us
    local dy = 0
    if fin(h.pos.y) and fin(me.pos.y) then dy = abs(h.pos.y - me.pos.y) end
    if dy <= (h.height or 8) * 0.5 + 4 and hyp(me.pos.x - h.pos.x, me.pos.z - h.pos.z) < h.radius + 0.5 then return h end
  end
  return nil
end

-- Ragdoll cancel (evasive): a side dash while down. The press is only paid for
-- once we're seen standing again; a press that didn't take is tried once more.
function Brain:_evasive(it, me, foes, why)
  local cfg = self.cfg
  local prev = self.evasiveTry
  local n = 1
  if prev and self.now - prev.t < 3 then n = prev.n + 1 end
  self.evasiveTry = { t = self.now, n = n }
  if n >= 2 then self:_spend("evasive", cfg.evasiveCooldown) else self:_spend("evasive", 0.7) end
  it.evasive = true
  local d = "left"
  if self.strafeSign > 0 then d = "right" end
  it.evasiveDir = d
  self.stats.evasive = self.stats.evasive + 1
  self:_log("evasive", why)
  self:_setState(it, "RECOVER", why)
end

--------------------------------------------------------------------------------
-- MAIN ENTRY: snapshot -> intent
--------------------------------------------------------------------------------
function Brain:update(snap, dt)
  local cfg = self.cfg
  snap = snap or {}
  local now = tonumber(snap.t) or (self.now + (dt or 0.05))
  self.step = clamp(now - (self.now or now), 0.005, 0.25)
  self.now = now
  local it = newIntent()
  local me = snap.self
  if not cfg.enabled then
    self.route = nil
    self.blocking = false
    self.episode = nil          -- a paused fight teaches the bandit nothing
    self:_setState(it, "OFF", "AI disabled")
    return it
  end
  local badPos = me and me.pos and not (fin(me.pos.x) and fin(me.pos.z))
  if not me or me.dead or not me.pos or badPos then
    if me and me.dead then
      if not self.wasDead then
        -- beaten: whoever hurt us last gets more respect next time
        local killer, last = nil, -HUGE
        for _, mm in pairs(self.mem) do
          if (mm.lastHitMeT or -HUGE) > last then killer, last = mm, mm.lastHitMeT end
        end
        if killer and killer.prof and self.now - last < 8 then
          killer.prof.beatMe = killer.prof.beatMe + 1
          killer.prof.caution = clamp(killer.prof.caution + 0.25, 0, 1)
          self.stats.lossesLearned = (self.stats.lossesLearned or 0) + 1
        end
        self.trainingDirty = true
      end
      self.wasDead = true
      self:_closeEpisode(0, true)
      self.buffed = false          -- toggles reset with the new life
    else
      self.episode = nil
    end
    self.route = nil
    self.blocking = false
    self.combo = 0
    if badPos and not me.dead then
      self:_setState(it, "IDLE", "waiting for a valid position")
    else
      self:_setState(it, "DEAD", "waiting to respawn")
    end
    return it
  end
  if me.hp ~= nil and not fin(me.hp) then me.hp = 100 end
  if me.maxHp ~= nil and not fin(me.maxHp) then me.maxHp = 100 end
  if type(me.pos.y) ~= "number" or not fin(me.pos.y) then me.pos.y = 0 end

  self.wasDead = false
  local lat = self:_latency(snap)
  self.lat = lat
  self:_confirmPending(me, now, lat)
  -- an evasive counts once we're up again: the cooldown runs from the press
  local ev = self.evasiveTry
  if ev and not me.ragdolled and now - ev.t < 1.0 then
    self.ready.evasive = ev.t + cfg.evasiveCooldown
    self.evasiveTry = nil
  elseif ev and now - ev.t > 3 then
    self.evasiveTry = nil
  end
  self.hazards = self:_readHazards(snap.hazards)
  local trap = self:_inHazard(me)
  local foes = self:_perceive(snap, me, now)
  self._foes = foes
  self._me = me
  self:_learnLive(foes, now)
  self:_trackDamage(me, foes, now)
  local threat = self:_threat(foes, snap.projectiles, me, now)
  local tgt = nil
  self._meAwakened = me.awakened == true
  if cfg.fightMode then tgt = self:_pickTarget(foes) end
  self._tgt = tgt
  self._friendM1 = tgt ~= nil and self:_friendInWay(me, self.kit.m1Range, tgt.pos.x, tgt.pos.z, 3.5, 3.5)
  local newId = tgt and tgt.id or nil
  if newId ~= self.targetId then
    self.targetSince = now
    if newId ~= nil and self.targetId ~= nil then self.stats.switches = (self.stats.switches or 0) + 1 end
  end
  self.targetId = newId
  it.targetId = self.targetId
  local tactic = self:_episode(tgt, me, now)
  it.tactic = tactic.name
  local free = now >= self.lockUntil and not me.stunned and not me.ragdolled and not me.busy

  -- camera / facing aim, ping compensated
  local face = tgt or foes[1]
  if face then
    local px, pz, s = self:_predict(face, face._m, lat + cfg.extraLead + 0.05)
    it.lookAt = { x = px, y = face.pos.y, z = pz }
    it.face = cfg.faceTarget
    it.camLock = cfg.cameraLock
    it.lead = lat + cfg.extraLead
    it.sigma = s
  end

  if me.ragdolled then
    self.route = nil
    self.blocking = false
    local near = foes[1] and foes[1]._d < 14
    if cfg.autoEvasive and self:_isReady("evasive", me) and (threat or near or trap) then
      local why = "evasive out of ragdoll"
      if trap then why = "evasive out of " .. tostring(trap.name or "an effect") end
      self:_evasive(it, me, foes, why)
    else
      self:_wakeGuard(it, foes, now)
      self:_setState(it, "RECOVER", "ragdolled")
    end
    return self:_finish(it, me, foes, tgt, snap, now)
  end
  if me.stunned then
    self.route = nil
    self:_wakeGuard(it, foes, now)
    self:_setState(it, "RECOVER", "stunned")
    return self:_finish(it, me, foes, tgt, snap, now)
  end

  -- Emergency awakening: when hurt or under fire, the ult is a defensive tool
  -- too (its startup is protected and Undying's death awakening needs it active).
  if cfg.emergencyUlt and cfg.useUltimate and not me.awakened and not me.busy and now >= self.lockUntil and self:_ultReady(me, now)
     and not self:_friendNear(me, 12) then
    local hpFrac = 1
    if me.hp and me.maxHp and me.maxHp > 0 then hpFrac = me.hp / me.maxHp end
    local pressured = threat ~= nil or self.blocking
    local scaryNear = self:_awakenedThreat(foes, me)
    if scaryNear and scaryNear._d < 18 then
      pressured = true
      hpFrac = 0      -- an awakened enemy in our face: awaken now, whatever the HP
    end
    local limit = 0.55
    local insure = cfg.expUndyingInsurance and self.kit.reviveOnAwaken
    if insure then limit = cfg.insuranceHp end
    if hpFrac < limit or (pressured and foes[1] and foes[1]._d < 12 and not insure) then
      it.ult = true
      it.block = false
      self.blocking = false
      self:_spend("ult", 3)
      self.ultTryAt = now + cfg.ultRetryInterval
      self.lockUntil = now + 1.2
      self.stats.ult = self.stats.ult + 1
      self.route = nil
      self:_log("ult", "emergency awakening")
      self:_setState(it, "AWAKEN", "awakening out of pressure")
      return self:_finish(it, me, foes, tgt, snap, now)
    end
  end

  if self:_defend(it, me, foes, threat, free, now, lat) then
    return self:_finish(it, me, foes, tgt, snap, now)
  end

  -- inside a lingering effect (a tornado, a whirlpool, a pull): get out now.
  -- A dash beats a pull that walking can't; otherwise walk straight out. The
  -- fight goes on once we're clear.
  -- (An effect that stays on top of us however far we run isn't a place we
  -- can leave: a status effect, an aura. After 1.5 s of trying, fight on.)
  if trap then
    local hs = self.hazStay
    if not hs or now - hs.seen > 0.5 then
      hs = { t = now }
      self.hazStay = hs
    end
    hs.seen = now
    if now - hs.t > 1.5 then
      -- one glued to us (it moved along while we ran) is ignored by name, wherever it goes
      local glued = hyp(trap.pos.x - me.pos.x, trap.pos.z - me.pos.z) < 2.5
      self.hazIgnore = { x = trap.pos.x, z = trap.pos.z, untilT = now + 8, name = glued and trap.name or nil }
      self.hazStay = nil
      self.stats.hazardGiveUps = (self.stats.hazardGiveUps or 0) + 1
      trap = nil
    end
  end
  if trap then
    self.route = nil
    self.stats.hazardExits = (self.stats.hazardExits or 0) + 1
    local fx, fz = self:_facing(it, me)
    local wx, wz = unit(me.pos.x - trap.pos.x, me.pos.z - trap.pos.z)
    if wx == 0 and wz == 0 then wx, wz = -fz, fx end
    if free and cfg.autoDash then
      local d = relDir(fx, fz, wx, wz)
      if (d == "left" or d == "right") and self:_isReady("side", me) then
        self:_dash(it, d, "side", cfg.sideDashCooldown)
      elseif (d == "front" or d == "back") and self:_isReady("front", me) then
        self:_dash(it, d, "front", cfg.frontDashCooldown)
      elseif self:_isReady("side", me) then
        if self.strafeSign > 0 then d = "right" else d = "left" end
        self:_dash(it, d, "side", cfg.sideDashCooldown)
      end
    end
    if it.dash then
      self:_setState(it, "EVADE", "dashing out of " .. tostring(trap.name or "an effect"))
    else
      it._flee = trap
      self:_setState(it, "EVADE", "getting out of " .. tostring(trap.name or "an effect"))
    end
    return self:_finish(it, me, foes, tgt, snap, now)
  end

  -- a toggle the kit wants on (Sorcerer's Infinity): switch it on once per life
  local buffSlot = nil
  if not self.buffed and free and not threat and self.kit._rn.buff[1] then
    buffSlot = self.kit._rn.buff[1]
    if self:_isReady(self.kit.moves[buffSlot].key, me) then
      self.buffed = true
      self:_useSkill(it, me, buffSlot, self.kit.moves, nil, nil, "switch on", true)
      self:_setState(it, "BUFF", self.kit.moves[buffSlot].name .. " on")
      return self:_finish(it, me, foes, tgt, snap, now)
    end
  end

  local scary = self:_awakenedThreat(foes, me)
  if scary and (tgt == nil or tgt.id == scary.id or scary._d < 16) then
    self:_respect(it, me, scary, free, now, lat)
    return self:_finish(it, me, foes, tgt, snap, now)
  end

  -- two on one: someone else is closing in from the side or behind while we
  -- fight the target. Don't start a string with our back open: step out so
  -- both are in front of us (the navigator keeps the target between us and
  -- the other one), then go again.
  if tgt and cfg.flankGuard and free and not (tgt.ragdolled and tgt._d < 6) then
    local fl = self:_flanker(me, tgt, foes)
    if fl then
      self.route = nil
      self.stats.flanks = (self.stats.flanks or 0) + 1
      it._navTarget = tgt
      it._desired = cfg.flankSpace or 10
      it.sprint = true
      self:_setState(it, "REPOSITION", "two on one: getting " .. tostring(fl.name or "them") .. " in front")
      return self:_finish(it, me, foes, tgt, snap, now)
    end
  end

  if tgt then
    self:_offense(it, me, tgt, foes, free, now, lat, tactic)
  elseif foes[1] then
    local nearest = foes[1]
    it._navTarget = nearest
    if cfg.fightMode then
      -- targets exist but are outside the engage radius / filtered: walk to the nearest targetable
      local seek = nil
      for i = 1, #foes do
        if foes[i].targetable ~= false then seek = foes[i]; break end
      end
      if seek then
        it._navTarget = seek
        it._desired = 4
        it.sprint = true
        self:_setState(it, "SEEK", "heading to " .. tostring(seek.name or seek.id))
      else
        it._desired = 10
        self:_setState(it, "GUARD", "no valid target nearby")
      end
    else
      it._desired = 10
      self:_setState(it, "GUARD", "fight mode off: defending only")
    end
  elseif cfg.fightMode and self._far then
    -- everyone is out of sight range: head for the nearest one
    it.move.x, it.move.z = self._far._ux, self._far._uz
    it.sprint = true
    self:_setState(it, "SEEK", "heading to " .. tostring(self._far.name or self._far.id))
  else
    self:_setState(it, "IDLE", "nobody nearby")
  end
  return self:_finish(it, me, foes, tgt, snap, now)
end

-- a combo that has ended (nothing running for a moment) is scored
function Brain:_scoreRouteIdle(tgt, now)
  local rec = self.routeRec
  if rec and self.route == nil and now - rec.t > 1.5 then self:_scoreRoute(tgt) end
end

function Brain:_finish(it, me, foes, tgt, snap, now)
  -- never stand in punching range doing nothing: free, nothing pressed for
  -- half a second, target standing there -> punch
  local cfg = self.cfg
  if tgt and cfg.fightMode and cfg.neverIdle and tgt._d <= self.kit.m1Range + 0.3
     and not (it.m1 or it.skill or it.dash or it.block or it.ult or it.evasive or it.jump)
     and not tgt.ragdolled and not tgt.countering and not deadlyCounter(tgt) and not self._friendM1
     and not me.stunned and not me.ragdolled and not me.busy and now >= self.lockUntil then
    self.idleSince = self.idleSince or now
    if now - self.idleSince > 0.25 and self:_canM1(now) then
      self.route = nil
      self:_m1(it, now)
      self.idleSince = nil
      self.stats.unstuck = (self.stats.unstuck or 0) + 1
      self:_setState(it, "PRESSURE", "in reach and doing nothing: punch")
    end
  else
    self.idleSince = nil
  end
  if it._navTarget and not it.block and not it.dash then
    self:_navigate(it, me, it._navTarget, foes, it._desired or 4, snap.projectiles, now)
  elseif it._flee then
    local x, z = unit(me.pos.x - it._flee.pos.x, me.pos.z - it._flee.pos.z)
    it.move.x, it.move.z = x, z
  end
  self.prevMoveX, self.prevMoveZ = it.move.x, it.move.z
  it._navTarget = nil
  it._flee = nil
  it._desired = nil
  local dbg = { nearby = #foes, combo = self.combo, route = self.route and self.route.name or "",
                pHit = self.lastPHit or 0 }
  -- who is around us, all the way round (not only where we're looking)
  local around, behind = 0, 0
  for i = 1, #foes do
    local o = foes[i]
    if o._d < 20 then
      around = around + 1
      if me.look and fin(me.look.x) and fin(me.look.z) and (me.look.x * o._ux + me.look.z * o._uz) < -0.2 then behind = behind + 1 end
    end
  end
  dbg.around, dbg.behind = around, behind
  if tgt then
    -- what it reads from the target right now
    local sees = "-"
    if tgt.countering then sees = "counter stance"
    elseif tgt.ragdolled then sees = "down"
    elseif tgt.blocking then sees = "blocking"
    elseif tgt.stunned then sees = "stunned"
    elseif tgt.attacking then
      local sw = tgt._m and tgt._m.swing
      if tgt.action == "m1" then sees = "punch " .. tostring(sw and sw.n or 1)
      else sees = tostring(tgt.moveName or tgt.action or "attack") end
      if tgt.attackUnblockable then sees = sees .. " (can't be blocked)" end
      if tgt.attackArmor then sees = sees .. " (armored)" end
    elseif tgt._whiffAge then sees = "swing out of reach"
    elseif tgt.recovering then sees = "recovering"
    elseif tgt.action == "dash" then sees = "dashing"
    elseif tgt.awakened then sees = "awakened" end
    dbg.sees = sees
    local tr = cfg.think and self:_traits(tgt) or nil
    if tr then dbg.matchup = tr.kind end
  end
  if tgt and tgt._m then
    local m = tgt._m
    local hitT, missT, blkT = m.hitByMeT or -100, m.missT or -100, m.noDmgT or -100
    local last = math.max(hitT, missT, blkT)
    if now - last < 1.5 then
      if last == hitT then dbg.lastHit = "landed" elseif last == missT then dbg.lastHit = "missed" else dbg.lastHit = "no damage (guard?)" end
    end
  end
  if self.thought and now - self.thought.t < 1.2 then dbg.thinks = self.thought.text end
  if tgt and tgt._m and tgt._m.pAtk then dbg.pAtk2 = tgt._m.pAtk end
  local pl = self.plan
  if pl and now - pl.t < 1.5 then
    local names = { rush = "punch first", ["break"] = "break their guard", wait = "let them swing" }
    dbg.plan = pl.sims .. " simulated: " .. tostring(names[pl.name] or pl.name)
  end
  self:_scoreRouteIdle(tgt, now)
  if tgt then
    dbg.dist = tgt._d
    local pAtk, beat = self:_anticipate(tgt._m)
    dbg.pAtk = pAtk
    dbg.beatIn = beat and (beat - now) or -1
    dbg.evasiveUp = self:_up(tgt._m, "evasive")
    dbg.counterUp = tgt._m.hasCounter and self:_up(tgt._m, "counter") or false
    dbg.dashUp = self:_up(tgt._m, "dash")
    local ep = self.episode
    if ep then dbg.tactic = Brain.TACTICS[ep.i].name end
  end
  it.debug = dbg
  it.enemy = nil
  return it
end

--------------------------------------------------------------------------------
-- Telemetry for the UI / video overlays
--------------------------------------------------------------------------------
function Brain:enemyReport(id)
  local m = self.mem[id]
  if not m then return nil end
  local pAtk, beat = self:_anticipate(m)
  local now = self.now
  local function left(a) local t = m.cd[a]; if not t then return 0 end; return math.max(0, t - now) end
  return { class = m.class, evasiveIn = left("evasive"), counterIn = left("counter"), dashIn = left("dash"),
           hasCounter = m.hasCounter, pAttack = pAtk, nextBeatIn = beat and (beat - now) or -1,
           blockTime = m.blockTime, uncertainty = m.var }
end

function Brain:telemetry()
  local tactics = {}
  for key, b in pairs(self.bandit) do
    local row = {}
    for i = 1, #Brain.TACTICS do
      local s = b[i]
      row[Brain.TACTICS[i].name] = { n = s.n, avg = (s.n > 0) and (s.r / s.n) or 0 }
    end
    tactics[key] = row
  end
  return { version = Brain.VERSION, time = self.now, state = self.state, reason = self.reason,
           stats = self.stats, tactics = tactics, log = self.log }
end

return Brain
--@@BRAIN_END
end)()

if game == nil then return Brain end   -- loaded outside Roblox (tests / test arena)

--==============================================================================
--  SECTION 2 :: ROBLOX RUNTIME
--  perception -> brain -> camera / movement / key presses, plus the menus.
--  It all runs inside a protected main(): if any step fails, a box on the
--  screen says which step and why, instead of the script dying silently.
--==============================================================================
local genv = (type(getgenv) == "function" and getgenv()) or _G

-- Running the script twice replaces the old copy cleanly.
if type(genv.UndyingHeroAI) == "table" and type(genv.UndyingHeroAI.Destroy) == "function" then
  pcall(genv.UndyingHeroAI.Destroy)
end
genv.UndyingHeroAI = nil

--------------------------------------------------------------------------------
-- BOOT: where our GUIs live, the loading line and the error box
--------------------------------------------------------------------------------
local Boot = { stage = "starting", log = {} }

-- Instance.new with properties. A property this Roblox build doesn't know is
-- skipped instead of stopping the script.
local function mk(className, props, parent)
  local o = Instance.new(className)
  if props then
    for k, v in pairs(props) do
      pcall(function() o[k] = v end)
    end
  end
  if parent then o.Parent = parent end
  return o
end

local function corner(parent, radius)
  return mk("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

-- gethui() (hidden from the game) > CoreGui > PlayerGui
local function guiHost()
  if Boot.host then return Boot.host end
  local host = nil
  if type(gethui) == "function" then
    local ok, h = pcall(gethui)
    if ok and h ~= nil then host = h end
  end
  if host == nil then
    pcall(function()
      local cg = game:GetService("CoreGui")
      local probe = Instance.new("ScreenGui")
      probe.Parent = cg
      probe:Destroy()
      host = cg
    end)
  end
  if host == nil then
    pcall(function()
      local pl = game:GetService("Players").LocalPlayer
      host = pl:FindFirstChildOfClass("PlayerGui") or pl:WaitForChild("PlayerGui", 10)
    end)
  end
  Boot.host = host
  return host
end

local function newScreenGui(name, order)
  local host = guiHost()
  if host then
    pcall(function()
      local old = host:FindFirstChild(name)
      if old then old:Destroy() end
    end)
  end
  local sg = mk("ScreenGui", { Name = name, ResetOnSpawn = false, DisplayOrder = order or 50,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
  if host then pcall(function() sg.Parent = host end) end
  return sg
end

local function bootBox(text, isError)
  pcall(function()
    if not Boot.gui then
      Boot.gui = newScreenGui("UndyingHeroAI_Boot", 1000)
      Boot.frame = mk("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
        Size = UDim2.fromOffset(380, 34), BackgroundColor3 = Color3.fromRGB(18, 20, 28), BackgroundTransparency = 0.1,
        BorderSizePixel = 0 }, Boot.gui)
      corner(Boot.frame, 8)
      Boot.label = mk("TextLabel", { Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6),
        Size = UDim2.new(1, -24, 1, -12), Font = Enum.Font.GothamMedium, TextSize = 14, TextWrapped = true,
        TextColor3 = Color3.fromRGB(235, 237, 245), TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, Boot.frame)
    end
    Boot.label.Text = text
    if isError and not Boot.errorShown then
      Boot.errorShown = true
      Boot.frame.Size = UDim2.fromOffset(460, 240)
      Boot.frame.BackgroundColor3 = Color3.fromRGB(70, 18, 24)
      Boot.label.Size = UDim2.new(1, -24, 1, -60)
      local copy = mk("TextButton", { Name = "Copy", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10),
        Size = UDim2.fromOffset(150, 36), BackgroundColor3 = Color3.fromRGB(52, 58, 80), BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(255, 255, 255), Text = "Copy error" }, Boot.frame)
      corner(copy, 8)
      local close = mk("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10),
        Size = UDim2.fromOffset(110, 36), BackgroundColor3 = Color3.fromRGB(52, 58, 80), BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(255, 255, 255), Text = "Close" }, Boot.frame)
      corner(close, 8)
      copy.Activated:Connect(function()
        if type(setclipboard) == "function" then
          pcall(setclipboard, Boot.report or text)
          copy.Text = "Copied"
        else
          print(Boot.report or text)
          copy.Text = "Printed (F9)"
        end
      end)
      close.Activated:Connect(function()
        pcall(function() Boot.gui:Destroy() end)
        Boot.gui, Boot.frame, Boot.label = nil, nil, nil
      end)
    end
  end)
end

local function bootStage(msg)
  Boot.stage = msg
  Boot.log[#Boot.log + 1] = msg
  if #Boot.log > 30 then table.remove(Boot.log, 1) end
  print("[UndyingHeroAI] " .. msg)
  if Boot.label and not Boot.errorShown then
    pcall(function() Boot.label.Text = "Undying Hero AI: " .. msg end)
  end
end

local function bootDone()
  if Boot.gui and not Boot.errorShown then
    pcall(function() Boot.gui:Destroy() end)
    Boot.gui, Boot.frame, Boot.label = nil, nil, nil
  end
end

bootBox("Undying Hero AI: starting...", false)
pcall(function()
  if not game:IsLoaded() then game.Loaded:Wait() end
end)

local function main()
  bootStage("reading game services")
  local Players          = game:GetService("Players")
  local RunService       = game:GetService("RunService")
  local UserInputService = game:GetService("UserInputService")
  local HttpService      = game:GetService("HttpService")
  local StarterGui       = game:GetService("StarterGui")
  local VIM, StatsService, GuiService = nil, nil, nil
  pcall(function() VIM = game:GetService("VirtualInputManager") end)
  pcall(function() StatsService = game:GetService("Stats") end)
  pcall(function() GuiService = game:GetService("GuiService") end)

  local LocalPlayer = Players.LocalPlayer
  local waited = 0
  while LocalPlayer == nil and waited < 30 do
    task.wait(0.25)
    waited = waited + 0.25
    LocalPlayer = Players.LocalPlayer
  end
  if LocalPlayer == nil then error("LocalPlayer not found: run this while you are in a game", 0) end

  -- phone / tablet: no keyboard, so the on-screen buttons are shown
  local IS_TOUCH = false
  pcall(function() IS_TOUCH = UserInputService.TouchEnabled == true and UserInputService.KeyboardEnabled ~= true end)

  ------------------------------------------------------------------------------
  -- Settings
  ------------------------------------------------------------------------------
  bootStage("setting up")
  local TARGET_MODES = { "Nearest Player", "Selected Player", "Players + NPCs", "NPCs / Dummies Only" }

  local Settings = {
    TargetMode = "Nearest Player",
    Character = "Auto",                 -- "Auto" = detect from your moves, or a kit key
    SelectedPlayer = nil,
    MovementMethod = "Humanoid:Move",   -- or "WASD Keys"
    CameraSmoothing = 0.35,             -- 0 = snap, 0.95 = very smooth
    CameraHeight = 1.5,                 -- aim offset on the target (studs)
    DirectorCam = false,                -- experimental cinematic camera
    WallScan = true,                    -- raycasts for wall-combo routing
    AuraDetect = true,                  -- spot awakened enemies by their aura effects
    TakeOverOnMove = true,              -- pressing W/A/S/D/Space yourself pauses the AI
    M1Method = "Game message",          -- how M1 is pressed: "Game message", "Mouse click", "Touch tap" or "Both"
    InputMethod = "Auto",               -- block / moves / awakening: "Auto" (game messages when the game has them), "Game messages", "Simulated keys"
    DashMethod = "Keys",                -- "Keys" (the game's own dash on a simulated Q) or "Message" (dash message + a push); switches by itself
    M1AutoFix = true,                   -- presses that never start an animation: try the next M1 method
    HighlightTarget = true,
    Overlay = true,
    BrainHz = 60,
    AnimLogger = false,
    ConfirmMoves = true,                -- experimental: refund presses that never became a move
    ReadHotbar = true,                  -- read the move cooldowns off TSB's hotbar
    MoveClick = false,                  -- also click after a move key (TSB "Auto Activate" set to OFF)
    ScanThrown = true,                  -- watch for thrown objects (trash cans...) and lingering effects
    ToggleKey = "P",
    FightKey = "K",
    TrapKey = "T",                      -- switch PUNCH TRAP mode
    LockKey = "J",                      -- lock onto a player / unlock
    CameraMode = "Lock",                -- "Lock" (snaps onto the target), "Natural" (turns like a person), "Off"
    NaturalSpeed = 260,                 -- natural camera: fastest turn, degrees per second
    NaturalDeadzone = 10,               -- natural camera: no correction while the target is this close to centre (degrees)
    TurnSpeed = 0,                      -- character turn speed in degrees per second (0 = instant)
    WallCombo = true,                   -- take a wall combo when the game offers one
    ShowThreats = true,                 -- red highlight on whoever is attacking, a line along a thrown object's path
    AutoPerf = true,                    -- watch the frame rate and the script's own cost, and lighten the load to keep the game smooth
    ScanEvery = 0.1,                    -- seconds between searches for thrown objects and effects
    AuraEvery = 1,                      -- seconds between aura checks per player
    ThinkEvery = 0.1,                   -- seconds between redraws of the thinking view
    -- friends: players the AI never targets or hits (Friends tab)
    Friends = {},                       -- [username] = true, saved between runs
    ProtectFriends = true,
    RobloxFriendsAreFriends = false,    -- also protect your Roblox friends list
    FriendKey = "L",                    -- friend whoever the AI is locked onto
    FriendPick = nil,
    Keys = {
      Dash = "Q", Block = "F", Ult = "G", Jump = "Space",
      Skills = { "One", "Two", "Three", "Four" },
      Forward = "W", Back = "S", Left = "A", Right = "D",
    },
  }

  -- Animation database: what an animation id means. Fill it with the Animation
  -- Logger (Debug tab). action: m1 | skill | ranged | ult | grab | beam | dash |
  -- side | evasive | counter | block. kind: melee | ranged | beam | grab | ult.
  local AnimDB = {
    -- ["rbxassetid://0000000000"] = { action = "counter", kind = "melee", range = 6 },
  }
  -- Known TSB animation ids. Collected in December 2026 from a decompiled copy
  -- of the game's own tables and from public scripts; the M1, block and dash
  -- ids agree across several sources, the single moves mostly across two.
  -- Ids change with game updates: anything not listed here is still read by
  -- the guessing rules, so a stale list costs accuracy, not function.
  local function addAnims(ids, entry)
    for id in string.gmatch(ids, "%d+") do AnimDB[id] = entry end
  end
  local M1_ANIM = { action = "m1", kind = "melee", range = 6 }
  addAnims([[
    10469493270 10469630950 10469639222 10469643643
    13532562418 13532600125 13532604085 13294471966
    13491635433 13296577783 13295919399 13295936866
    13370310513 13390230973 13378751717 13378708199
    14004222985 13997092940 14001963401 14136436157
    15259161390 15240216931 15240176873 15162694192
    16515503507 16515520431 16515448089 16552234590
    17889458563 17889461810 17889471098 17889290569
    17325510002 17325513870 17325522388 17325537719
    123005629431309 100059874351664 104895379416342 134775406437626
    125361499827663 105701432344953 104293439261333 114460992057353
    111644455066361 112778933066374 80488470577181 117726521294150
    122482492364036 125882667406347 134822631853770 76602138940033
    10503381238 13379003796 10470104242
  ]], M1_ANIM)     -- M1 strings of every character, the mini-uppercut and the downslam
  addAnims("12351854556 15311685628 78521642007560", { action = "counter", kind = "melee", range = 6 })
                   -- Prey's Peril, Split Second Counter, Spiraling Storm: the stance
  addAnims("15334974550", { action = "skill", kind = "melee", range = 8 })     -- Split Second Counter landing
  addAnims("10470389827", { action = "block" })
  addAnims("10479335397 13380255751", { action = "dash", kind = "melee", range = 18 })   -- forward dash
  addAnims("10491993682", { action = "dash" })                                           -- back dash (same cooldown)
  addAnims("10480796021 10480793962", { action = "side" })
  addAnims("11343250001 14516273501 7807831448", { ignore = true })   -- Death Counter victim, idle, walk
  addAnims("12447707844", { action = "ult", kind = "ult", range = 12 })
  for id, move in pairs({
    ["10468665991"] = "Normal Punch", ["10466974800"] = "Consecutive Punches", ["10471336737"] = "Shove",
    ["12510170988"] = "Uppercut", ["12272894215"] = "Flowing Water", ["12296882427"] = "Lethal Whirlwind Stream",
    ["12296113986"] = "Lethal Whirlwind Stream", ["12307656616"] = "Hunter's Grasp",
    ["12534735382"] = "Machine Gun Blows", ["12502664044"] = "Ignition Burst", ["12509505723"] = "Ignition Burst",
    ["12618271998"] = "Blitz Shot", ["12684390285"] = "Jet Dive", ["13376869471"] = "Flash Strike",
    ["13294790250"] = "Whirlwind Kick", ["13376962659"] = "Scatter", ["13501296372"] = "Explosive Shuriken",
    ["14003607057"] = "Homerun", ["14046756619"] = "Beatdown", ["14299135500"] = "Grand Slam",
    ["14351441234"] = "Foul Ball", ["15290930205"] = "Quick Slice", ["15145462680"] = "Atmos Cleave",
    ["15295895753"] = "Pinpoint Cut", ["16139108718"] = "Crushing Pull", ["16431491215"] = "Stone Coffin",
    ["16597322398"] = "Expulsive Push", ["17838006839"] = "Vanishing Kick", ["18179181663"] = "Head First",
    ["16945573694"] = "Ravage", ["16944265635"] = "Swift Sweep", ["17325254223"] = "Collateral Ruin",
    ["15955393872"] = "Wall Combo",
  }) do
    AnimDB[id] = { move = move }     -- what the move does comes from the character kits, by name
  end

  local ATTACK_RT = { m1 = true, skill = true, ranged = true, ult = true, grab = true, beam = true }
  local BLOCK_FLAGS = { "Blocking", "Block", "IsBlocking" }
  local COUNTER_FLAGS = { "Countering", "Counter", "CounterActive" }
  local RAGDOLL_FLAGS = { "Ragdoll", "Ragdolled", "Knocked" }
  local AWAKE_FLAGS = { "Awakened", "Ultimate Active", "UltActive", "InUltimate", "Ulted", "UltimateActive" }
  local ULT_ATTRS = { "Ultimate", "UltimateBar", "Awakening", "Ult", "UltimateMeter", "Ultimate Meter" }

  local brain = Brain.new({
    seed = math.floor((os.clock() * 1000) % 100000) + 1,
    extraLead = 0.05,   -- Roblox interpolates other characters ~50ms behind
    ultBlind = true,    -- if the ult bar can't be read, probe G every few seconds
    -- no added reaction delay in the real game: ping and guessed animations
    -- already cost time (the Combat tab sliders bring a delay back)
    reactionTime = 0, reactChance = 1,
    retreatHp = 0,      -- never run at low health (Combat tab slider brings it back)
    -- Up close it punches. It guards what it recognises (a punch or a move
    -- known by its id, the game's own punch marker), not animations it can
    -- only guess at, not a rhythm it predicts, and it doesn't stand behind
    -- its guard waiting for them to swing. (Combat tab brings each back.)
    blockGuesses = false, expAnticipation = false, simWait = false,
    -- the network, sized for a phone: about 20,000 weights. Eight past looks
    -- at each player (1.6 s of their behaviour), a fingerprint of 8 numbers
    -- per player, two hidden layers.
    netHidden = { 128, 64 }, netHistory = 8, netEmbed = 8, netBudget = 2,
  })

  local State = {
    enabled = false,
    conns = {},
    ids = setmetatable({}, { __mode = "k" }),
    nextId = 1,
    tracks = setmetatable({}, { __mode = "k" }),
    awake = setmetatable({}, { __mode = "k" }),   -- per character: awakening detector state
    lastDecision = -1,
    lastActionT = -10,
    lastBigMove = -10,
    lastClickT = -10,     -- our last M1 click (block can't come up for ~0.2 s after it)
    blockDownT = nil,
    dashCurve = nil,      -- curved forward dash in progress
    lastSkill = nil,
    hotbarSeenReady = {}, -- hotbar slots whose cooldown overlay has been seen empty
    m1Probe = { since = -10, n = 0, tries = 0 },  -- M1 presses since our character last animated
    intent = nil,
    targetModel = nil,
    highlight = nil,
    highlightFor = nil,
    overlay = nil,
    overlayLabel = nil,
    dashHold = nil,
    controlsDisabled = false,
    savedAutoRotate = nil,
    prevCamType = nil,
    directorSide = 1,
    natCam = { turning = false, reactAt = nil, speed = 0, offset = 0 },
    moveProbe = { n = 0, at = nil },
    directorFlipAt = 0,
    awakenedUntil = 0,
    ping = 0,
    pingAt = -10,
    wallCache = { t = -10 },
    unknownAnims = {},
    selfRagdolled = false,
    clickPt = nil,
    errors = 0,
    lastError = nil,
    uiErrors = 0,
    uiMade = 0,
    windUIError = nil,
    t0 = os.clock(),
  }

  local UI = { keys = {} }
  local WindUI, Window, Panel = nil, nil, nil

  local function now() return os.clock() - State.t0 end

  local function track(conn)
    State.conns[#State.conns + 1] = conn
    return conn
  end

  local function finite(x) return type(x) == "number" and x == x and x > -1e9 and x < 1e9 end

  local function notify(title, text)
    if WindUI and Window then
      local ok = pcall(function() WindUI:Notify({ Title = title, Content = text, Duration = 3, Icon = "bot" }) end)
      if ok then return end
    end
    pcall(function() StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 3 }) end)
  end

  local function viewport()
    local cam = workspace.CurrentCamera
    if cam then return cam.ViewportSize.X, cam.ViewportSize.Y end
    return 1280, 720
  end

  local function getChar()
    local c = LocalPlayer.Character
    if not c then return nil end
    local hum = c:FindFirstChildOfClass("Humanoid")
    local root = c:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return nil end
    return c, hum, root
  end

  local function flag(model, names)
    for _, n in ipairs(names) do
      local ok, a = pcall(function() return model:GetAttribute(n) end)
      if ok and a == true then return true end
      local c = model:FindFirstChild(n)
      if c and c:IsA("BoolValue") and c.Value then return true end
    end
    return false
  end

  ------------------------------------------------------------------------------
  -- INPUT: key presses and M1 through VirtualInputManager (executor fallback)
  ------------------------------------------------------------------------------
  local Input = { held = {}, sentAt = {} }
  local VK = { Q = 0x51, F = 0x46, G = 0x47, W = 0x57, A = 0x41, S = 0x53, D = 0x44,
               One = 0x31, Two = 0x32, Three = 0x33, Four = 0x34, Space = 0x20 }

  -- GAME MESSAGES. TSB's own client turns every press into a message on the
  -- character's "Communicate" remote: LeftClick, KeyPress, a move by its
  -- tool. That is how the game's gamepad and phone buttons work in its own
  -- code (read from a decompiled copy of the client). Sending the same
  -- messages doesn't depend on where the screen is clicked, on a button
  -- being under the click, or on the executor's simulated keyboard, which on
  -- some devices never reaches the game: the AI then walks and does nothing.
  local Remote = {}
  function Remote.get()
    local r = nil
    pcall(function()
      local char = LocalPlayer.Character
      local c = char and char:FindFirstChild("Communicate")
      if c and c:IsA("RemoteEvent") then r = c end
    end)
    return r
  end
  function Remote.send(msg)
    local r = Remote.get()
    if not r then return false end
    -- The game's client sends the mouse point with every click, key press and
    -- move: that is where a move is aimed. Ours is where the target will be.
    local aim = State.aim
    if aim and msg.MousePos == nil and (msg.Goal == "LeftClick" or msg.Goal == "KeyPress" or msg.Goal == "Console Move")
       and now() - aim.t < 0.5 then
      pcall(function() msg.MousePos = CFrame.new(aim.x, aim.y, aim.z) end)
    end
    State.msgSent = (State.msgSent or 0) + 1
    return (pcall(function() r:FireServer(msg) end))
  end
  local function useMessages()
    if Settings.InputMethod == "Simulated keys" then return false end
    return Remote.get() ~= nil
  end
  local function keyCodeOf(name)
    local kc = nil
    pcall(function() kc = Enum.KeyCode[name] end)
    return kc
  end
  -- a move's Tool (TSB gives every move as a Tool named after it)
  local function moveTool(moveName)
    if type(moveName) ~= "string" or moveName == "" then return nil end
    local want = string.gsub(string.lower(moveName), "[^%w]", "")
    local found = nil
    pcall(function()
      for _, holder in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
        if holder and not found then
          for _, c in ipairs(holder:GetChildren()) do
            if c:IsA("Tool") then
              local nm = c.Name
              local okA, attr = pcall(function() return c:GetAttribute("Name") end)
              if okA and type(attr) == "string" and attr ~= "" then nm = attr end
              if string.gsub(string.lower(tostring(nm)), "[^%w]", "") == want
                 or string.gsub(string.lower(c.Name), "[^%w]", "") == want then
                found = c
                break
              end
            end
          end
        end
      end
    end)
    return found
  end

  local function sendKey(down, name)
    Input.sentAt[name] = os.clock()
    -- block and the awakening as game messages (movement keys, Q and Space
    -- stay simulated keys: the game's own dash code reads which keys are held)
    local K = Settings.Keys
    if (name == K.Block or name == K.Ult) and useMessages() then
      local kc = keyCodeOf(name)
      if kc then
        local msg = { Goal = down and "KeyPress" or "KeyRelease", Key = kc }
        if down and name == K.Ult then
          pcall(function() msg.MoveDirection = LocalPlayer.Character.Humanoid.MoveDirection end)
        end
        local sent = Remote.send(msg)
        if sent and name == K.Ult then return end
      end
    end
    if VIM then
      local ok = pcall(function() VIM:SendKeyEvent(down, Enum.KeyCode[name], false, game) end)
      if ok then return end
    end
    local fn = keyrelease
    if down then fn = keypress end
    if type(fn) == "function" and VK[name] then pcall(fn, VK[name]) end
  end

  function Input.down(name)
    if not Input.held[name] then
      Input.held[name] = true
      sendKey(true, name)
    end
  end

  function Input.up(name)
    if Input.held[name] then
      Input.held[name] = nil
      sendKey(false, name)
    end
  end

  function Input.tap(name, hold)
    Input.down(name)
    task.delay(hold or 0.06, function() Input.up(name) end)
  end

  -- M1 clicks must never land on a menu or a button (that would press the
  -- button instead of attacking), so the click goes to a free spot on screen.
  local CLICK_SPOTS = { { 0.5, 0.5 }, { 0.5, 0.32 }, { 0.5, 0.68 }, { 0.32, 0.5 }, { 0.68, 0.5 },
                        { 0.3, 0.3 }, { 0.7, 0.3 }, { 0.5, 0.18 }, { 0.15, 0.5 }, { 0.85, 0.5 },
                        { 0.15, 0.25 }, { 0.85, 0.25 }, { 0.5, 0.85 } }

  local function rectOf(obj)
    local r = nil
    pcall(function()
      if obj and obj.Visible ~= false then
        local p, s = obj.AbsolutePosition, obj.AbsoluteSize
        if p and s and s.X > 0 and s.Y > 0 then r = { p.X, p.Y, p.X + s.X, p.Y + s.Y } end
      end
    end)
    return r
  end

  -- Returns the rects, and how many of them belong to the menu window (0 with
  -- the menu open means we can't tell where it is).
  local function coveredRects()
    local rects = {}
    if Panel and Panel.visible then
      local r = rectOf(Panel.frame)
      if r then rects[#rects + 1] = r end
    end
    local menuFrom = #rects
    if Window then
      pcall(function()
        if Window.Closed ~= true then
          local r = rectOf(Window.UIElements.Main)
          if r then rects[#rects + 1] = r end
        end
      end)
    end
    -- Everything the menu library put on screen (its window, its open
    -- button, dialogs), found when the window was built. The window's frame
    -- isn't always where the line above expects it.
    local vw, vh = viewport()
    local function collect(obj, depth)
      local ok, kids = pcall(function() return obj:GetChildren() end)
      if not ok or not kids then return end
      for i = 1, math.min(#kids, 40) do
        local c = kids[i]
        local isGui, visible = false, false
        pcall(function() isGui = c:IsA("GuiObject"); visible = c.Visible == true end)
        if isGui and visible then
          local r = rectOf(c)
          local w, h = 0, 0
          if r then w, h = r[3] - r[1], r[4] - r[2] end
          if r and w >= 40 and h >= 24 and not (w >= vw * 0.9 and h >= vh * 0.9) then
            if #rects < 40 then rects[#rects + 1] = r end
          elseif depth < 3 then
            collect(c, depth + 1)       -- a full-screen holder: look inside it
          end
        end
      end
    end
    for _, gui in ipairs(State.menuGuis or {}) do
      local live = false
      pcall(function() live = gui.Parent ~= nil and gui.Enabled ~= false end)
      if live then collect(gui, 1) end
    end
    local menuN = #rects - menuFrom
    if Boot.frame then
      local r = rectOf(Boot.frame)
      if r then rects[#rects + 1] = r end
    end
    return rects, menuN
  end

  -- The spot M1 clicks: never on our own menus, and off the game's buttons
  -- when a clear spot exists. If the game's buttons cover every spot (phones),
  -- it still clicks the first spot clear of our menus: skipping the click made
  -- the AI walk up to people and do nothing. A full-screen overlay doesn't
  -- count as a button. Returns nil only when our own menus cover every spot.
  local function clickPoint()
    local t = os.clock()
    if State.clickPt and t - State.clickPt.t < 0.5 then return State.clickPt.x, State.clickPt.y end
    local vw, vh = viewport()
    local inset = 0
    pcall(function() inset = GuiService:GetGuiInset().Y end)
    local rects = coveredRects()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local bx, by = nil, nil
    local ox, oy = nil, nil     -- first spot clear of our own menus
    for _, s in ipairs(CLICK_SPOTS) do
      local x, y = vw * s[1], vh * s[2]
      local ours = false
      for _, r in ipairs(rects) do
        -- check both screen and GUI coordinates (a ScreenGui may or may not skip the top bar)
        for _, yy in ipairs({ y, y - inset }) do
          if x >= r[1] - 10 and x <= r[3] + 10 and yy >= r[2] - 10 and yy <= r[4] + 10 then ours = true end
        end
      end
      if not ours then
        if not ox then ox, oy = x, y end
        local onButton = false
        if pg then
          pcall(function()
            for _, yy in ipairs({ y - inset, y }) do
              for _, g in ipairs(pg:GetGuiObjectsAtPosition(x, yy)) do
                if g.Visible and (g:IsA("GuiButton") or g:IsA("TextBox") or g.Active == true) then
                  local sz = g.AbsoluteSize
                  local overlay = sz and sz.X >= vw * 0.6 and sz.Y >= vh * 0.6
                  if not overlay then onButton = true end
                end
              end
            end
          end)
        end
        if not onButton then
          bx, by = x, y
          break
        end
      end
    end
    if not bx then bx, by = ox, oy end
    State.clickPt = { t = t, x = bx, y = by }
    return bx, by
  end

  -- M1. "Mouse click" sends a left click; "Touch tap" a finger tap (for games
  -- that only listen to touches on phones); "Both" sends the two.
  local TOUCH_ID = 7
  -- Our own punch click must never work our own controls: every control
  -- ignores what arrives right after one.
  -- A panel button ignores a press only when our own click landed on that
  -- very button; your own taps always count. The menu's switches ignore one
  -- only when a punch was clicked while the menu was open and we couldn't
  -- tell where on screen it was.
  local function selfClickedOn(obj)
    if os.clock() - (State.selfClickAt or -10) > 0.35 then return false end
    local r = rectOf(obj)
    local x, y = State.selfClickX, State.selfClickY
    if not r or not x then return false end
    local inset = 0
    pcall(function() inset = GuiService:GetGuiInset().Y end)
    for _, yy in ipairs({ y, y - inset }) do
      if x >= r[1] - 12 and x <= r[3] + 12 and yy >= r[2] - 12 and yy <= r[4] + 12 then return true end
    end
    return false
  end
  local function selfClicked()
    return State.selfClickBlind == true and os.clock() - (State.selfClickAt or -10) < 0.35
  end
  local function hideMenuForPunches(why)
    if not Window then return false end
    local open = false
    pcall(function() open = Window.Closed ~= true end)
    if not open then return false end
    local ok = pcall(function() Window:Toggle() end)
    if ok then
      State.clickPt = nil
      notify("Undying Hero AI", why or "Menu hidden so punches don't land on it. MENU button brings it back.")
    end
    return ok
  end
  function Input.click(force)
    if Settings.M1Method == "Game message" and Remote.get() then
      -- the same two messages the game's own gamepad / phone punch sends
      if Remote.send({ Goal = "LeftClick", Mobile = true }) then
        State.m1Msgs = (State.m1Msgs or 0) + 1
        task.delay(0.05, function() Remote.send({ Goal = "LeftClickRelease", Mobile = true }) end)
        return
      end
    end
    local x, y = clickPoint()
    if not x then
      -- our own menus cover every spot it could click. Hide the menu once;
      -- if you open it again yourself, punches wait until you close it.
      if not State.menuAutoHidden then
        State.menuAutoHidden = true
        if hideMenuForPunches() then x, y = clickPoint() end
      elseif not force then
        if os.clock() - (State.pausedNoteAt or -10) > 6 then
          State.pausedNoteAt = os.clock()
          notify("Undying Hero AI", "Menu open: punches wait until you close it (no free spot on screen to click)")
        end
        return
      end
    end
    if not x then
      if not force then return end
      local vw, vh = viewport()
      x, y = vw * 0.85, vh * 0.5
    end
    -- menu open and nowhere to be found on screen: hide it rather than risk
    -- a punch landing on one of its switches
    local blind = false
    if Window then
      local open = false
      pcall(function() open = Window.Closed ~= true end)
      if open then
        local _, menuN = coveredRects()
        if menuN == 0 and not hideMenuForPunches() then blind = true end
      end
    end
    State.selfClickBlind = blind
    State.selfClickAt, State.selfClickX, State.selfClickY = os.clock(), x, y
    local method = Settings.M1Method
    if method == "Game message" then method = "Mouse click" end     -- no remote in this game: click instead
    local done = false
    if VIM and method ~= "Touch tap" then
      done = pcall(function() VIM:SendMouseButtonEvent(x, y, 0, true, game, 1) end)
      if done then
        task.delay(0.03, function()
          pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, game, 1) end)
        end)
      end
    end
    if VIM and method ~= "Mouse click" then
      local ok = pcall(function() VIM:SendTouchEvent(TOUCH_ID, 0, x, y) end)
      if ok then
        done = true
        task.delay(0.04, function()
          pcall(function() VIM:SendTouchEvent(TOUCH_ID, 2, x, y) end)
        end)
      end
    end
    if not done and type(mouse1click) == "function" then pcall(mouse1click) end
  end

  function Input.releaseAll()
    local names = {}
    for name in pairs(Input.held) do names[#names + 1] = name end
    for _, name in ipairs(names) do Input.up(name) end
  end

  -- Default PlayerModule controls fight Humanoid:Move, so we pause them while
  -- the AI drives. If the executor can't require the module, movement is still
  -- applied after the controls every frame (see moveStep).
  local Controls = nil
  local function setControls(enabled)
    if Controls == nil then
      Controls = false
      pcall(function()
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        local pm = ps and ps:FindFirstChild("PlayerModule")
        if pm then Controls = require(pm):GetControls() end
      end)
    end
    if Controls then
      pcall(function()
        if enabled then Controls:Enable() else Controls:Disable() end
      end)
    end
  end

  ------------------------------------------------------------------------------
  -- PERCEPTION
  ------------------------------------------------------------------------------
  local PRIORITY_ACTION = {}
  for _, n in ipairs({ "Action", "Action2", "Action3", "Action4" }) do
    pcall(function() PRIORITY_ACTION[Enum.AnimationPriority[n]] = true end)
  end
  local RAGDOLL_STATES = {}
  for _, n in ipairs({ "Physics", "FallingDown", "Ragdoll", "PlatformStanding" }) do
    pcall(function() RAGDOLL_STATES[Enum.HumanoidStateType[n]] = true end)
  end

  local function idFor(obj)
    local id = State.ids[obj]
    if not id then
      id = State.nextId
      State.nextId = State.nextId + 1
      State.ids[obj] = id
    end
    return id
  end

  local function animIdOf(trackObj)
    local ok, id = pcall(function() return trackObj.Animation.AnimationId end)
    if ok and id then return tostring(id) end
    return "?"
  end

  -- Animation names. Many games name an animation after its move ("Crossfire")
  -- or what it does ("Block", "Counter"). Every character's move names are
  -- known from the kits, so a name match tells exactly which move it is.
  -- From the TSB wiki's move pages (December 2026). Armor or i-frames: punches
  -- don't stop the move or don't touch its user. Uncounterable: a counter
  -- stance doesn't catch it. Used on top of what the kits already say.
  local MOVE_NOTES = { armor = {}, uncounter = {} }
  for _, n in ipairs({ "Collateral Ruin", "Vanishing Kick", "Table Flip", "Serious Punch", "Omni-Directional Punch",
                       "The Final Hunt", "Rock Splitting Fist", "God Slayer", "Great Fajin", "Thunder Kick",
                       "Speedblitz Dropkick", "Incinerate", "Fourfold Flashstrike", "Savage Tornado", "Brutal Beatdown",
                       "Strength Difference", "Atomic Slash", "Solar Cleave", "Cosmic Strike", "Terrible Tornado",
                       "Psychic Ricochet", "Twin Fangs", "Last Breath", "Photon Edge", "Photon Dive", "Stoic Bomb",
                       "Five Seasons", "Unlimited Flex Works" }) do
    MOVE_NOTES.armor[n] = true
  end
  for _, n in ipairs({ "Crushing Pull", "Windstorm Fury", "Weboom", "Collateral Ruin" }) do MOVE_NOTES.uncounter[n] = true end
  local moveByName = nil
  local function animMoveIndex()
    if moveByName then return moveByName end
    moveByName = {}
    for _, kit in pairs(Brain.KITS) do
      for _, list in ipairs({ kit.moves or {}, kit.awakened or {} }) do
        for _, mv in ipairs(list) do
          local n = string.gsub(string.lower(tostring(mv.name or "")), "[^%a]", "")
          if #n >= 5 then
            local action, kind = "skill", "melee"
            if mv.counter then action, kind = "counter", "melee"
            elseif mv.grab then action, kind = "grab", "grab"
            elseif mv.beam then action, kind = "beam", "beam"
            elseif mv.poke or mv.ranged or mv.projectileSpeed then action, kind = "ranged", "ranged" end
            moveByName[#moveByName + 1] = { n = n, action = action, kind = kind, range = mv.range, name = mv.name,
                                            unblockable = (mv.unblockable or mv.grab) and true or false,
                                            armor = (mv.armor or mv.iframes or MOVE_NOTES.armor[mv.name]) and true or false,
                                            uncounterable = (mv.uncounterable or MOVE_NOTES.uncounter[mv.name]) and true or false }
          end
        end
      end
    end
    table.sort(moveByName, function(a, b) return #a.n > #b.n end)
    return moveByName
  end
  local ANIM_WORDS = {
    { "counter", "counter", "melee", 6 }, { "block", "block" }, { "guard", "block" },
    { "evasive", "evasive" }, { "dash", "dash" }, { "grab", "grab", "grab", 6 },
    { "awaken", "ult", "ult", 12 }, { "transform", "ult", "ult", 12 },
    { "uppercut", "m1", "melee", 7 }, { "downslam", "m1", "melee", 7 },
  }
  local IGNORE_WORDS = { "idle", "walk", "run", "fall", "jump", "climb", "swim", "emote", "dance", "sit",
                         "stun", "hurt", "knock", "ragdoll", "getup", "land", "taunt", "pose" }
  local function nameOf(trackObj)
    local n = ""
    pcall(function() n = tostring(trackObj.Name or "") end)
    if n == "" or n == "Animation" or n == "AnimationTrack" then
      pcall(function() n = tostring(trackObj.Animation and trackObj.Animation.Name or "") end)
    end
    return n
  end
  local function classifyByName(name)
    local n = string.gsub(string.lower(name), "[^%a]", "")
    if #n < 3 or n == "animation" or n == "animationtrack" then return nil end
    -- a full move name beats a generic word inside it ("Homerun" contains "run")
    for _, e in ipairs(animMoveIndex()) do
      if string.find(n, e.n, 1, true) then return e.action, e.kind, e.range, e end
    end
    for _, w in ipairs(IGNORE_WORDS) do
      if string.find(n, w, 1, true) then return false end
    end
    for _, w in ipairs(ANIM_WORDS) do
      if string.find(n, w[1], 1, true) then return w[2], w[3], w[4] end
    end
    return nil
  end

  -- Animation reading: known ids from AnimDB, then the animation's name, then
  -- timing heuristics.
  local function classify(trackObj, root)
    local id = animIdOf(trackObj)
    local known = AnimDB[id] or AnimDB[string.match(id, "%d+") or ""]
    if known then
      if known.ignore then return nil, nil, nil, id end
      if known.move then
        local a, k, r, mv = classifyByName(known.move)
        if a then return a, k, r, id, true, mv end
        return "skill", "melee", 10, id, true
      end
      return known.action, known.kind, known.range, id, true
    end
    local byName, kind, range, byMove = classifyByName(nameOf(trackObj))
    if byName == false then return nil, nil, nil, id end
    if byName then return byName, kind, range, id, true, byMove end
    if trackObj.Looped then return nil, nil, nil, id end
    if not PRIORITY_ACTION[trackObj.Priority] then return nil, nil, nil, id end
    local speed = 0
    if root then speed = root.AssemblyLinearVelocity.Magnitude end
    if speed > 45 then return "dash", nil, nil, id end
    local len = trackObj.Length or 0
    -- a guess: the brain only treats it as a threat for the first moments
    -- and inside these reaches (TSB's M1 reaches about 5-6 studs)
    if len > 0 and len < 0.75 then return "m1", "melee", 6, id end
    return "skill", "melee", 9, id
  end

  local function logAnim(model, id, guess, trackObj)
    local e = State.unknownAnims[id]
    if not e then
      e = { id = id, name = nameOf(trackObj), guess = guess, count = 0, length = trackObj.Length or 0, seenOn = model.Name }
      State.unknownAnims[id] = e
      print(string.format("[UndyingHeroAI] new animation %s on %s  guess=%s  length=%.2f", id, model.Name, tostring(guess), e.length))
    end
    e.count = e.count + 1
  end

  -- Hooks a character's Animator. A character whose Animator isn't there yet
  -- is retried every 0.5 s; the hook is dropped when the character leaves.
  local function watchCharacter(model)
    local info = State.tracks[model]
    if not info then
      info = { action = nil, kind = nil, range = nil, start = -10, endT = -10, hooked = false, nextTry = -10 }
      State.tracks[model] = info
    end
    if info.hooked then return info end
    local t0 = now()
    if t0 < info.nextTry then return info end
    info.nextTry = t0 + 0.5
    local hum = model:FindFirstChildOfClass("Humanoid")
    local animator = hum and hum:FindFirstChildOfClass("Animator")
    if not animator then return info end
    info.hooked = true
    local played = animator.AnimationPlayed:Connect(function(trackObj)
      info.anyT = now()
      pcall(function()
        -- a one-shot that isn't a walk / jump / land: what a press looks like
        if not trackObj.Looped and classifyByName(nameOf(trackObj)) ~= false then
          info.shotT = now()
          -- one starting on us right after a move was sent: that move went through
          local mp = State.moveProbe
          if mp and mp.at and model == LocalPlayer.Character and now() - mp.at <= 0.7 then mp.seen = true end
        end
      end)
      pcall(function()
        local root = model:FindFirstChild("HumanoidRootPart")
        local action, kind, range, id, sure, move = classify(trackObj, root)
        if Settings.AnimLogger and not (AnimDB[id] or AnimDB[string.match(id, "%d+") or ""]) then
          logAnim(model, id, action, trackObj)
        end
        if action then
          local t = now()
          -- someone else, close by: think on the very next frame, this may be a swing at us
          pcall(function()
            local mine = LocalPlayer.Character
            local mr = mine and mine:FindFirstChild("HumanoidRootPart")
            if model ~= mine and mr and root and (root.Position - mr.Position).Magnitude < 30 then
              State.lastDecision = -10
            end
          end)
          info.action, info.kind, info.range, info.start = action, kind, range, t
          info.sure = sure == true
          info.move = type(move) == "table" and move or nil
          local len = trackObj.Length
          if not len or len <= 0 then len = 0.6 end
          info.endT = t + math.min(len, 2.5)
          trackObj.Stopped:Connect(function()
            if info.start == t then info.endT = math.min(info.endT, now()) end
          end)
        end
      end)
    end)
    track(played)
    pcall(function()
      local gone
      gone = model.AncestryChanged:Connect(function(_, parent)
        if parent == nil then
          info.hooked = false
          pcall(function() played:Disconnect() end)
          pcall(function() gone:Disconnect() end)
        end
      end)
      track(gone)
    end)
    return info
  end

  -- TSB parents small marker instances to a character while a state lasts
  -- ("Ragdoll", "Counter", "InDash", ...; names from the game's own client
  -- script and public scripts). A marker only counts once it has been seen
  -- absent: something that is simply always there is never read as a state.
  -- Returns present, and when it appeared.
  local markerSeen = setmetatable({}, { __mode = "k" })
  local function marker(model, name)
    local rec = markerSeen[model]
    if not rec then
      rec = {}
      markerSeen[model] = rec
    end
    local has = false
    pcall(function() has = model:FindFirstChild(name) ~= nil end)
    local e = rec[name]
    if not e then
      e = { absent = not has }
      rec[name] = e
    end
    if not has then
      e.absent, e.since = true, nil
      return false
    end
    if not e.absent then return false end
    e.since = e.since or now()
    return true, e.since
  end

  local function isRagdolled(model, hum)
    if hum.PlatformStand then return true end
    local ok, st = pcall(function() return hum:GetState() end)
    if ok and RAGDOLL_STATES[st] then return true end
    if flag(model, RAGDOLL_FLAGS) then return true end
    return (marker(model, "Ragdoll"))
  end

  local function readPing()
    if StatsService then
      local ok, ms = pcall(function() return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() end)
      if ok and type(ms) == "number" and ms > 0 then return ms / 1000 end
    end
    local ok, p = pcall(function() return LocalPlayer:GetNetworkPing() end)
    if ok and type(p) == "number" and p > 0 then return p end
    return 0
  end

  -- The ult (awakening) bar, 0-100, from the player's or the character's
  -- attributes, or nil when the game doesn't expose it under a known name.
  local function readUltOf(player, char)
    for _, src in ipairs({ player, char }) do
      if src then
        for _, n in ipairs(ULT_ATTRS) do
          local ok, v = pcall(function() return src:GetAttribute(n) end)
          if ok and type(v) == "number" and v == v and v > -1e6 and v < 1e6 then return v end
        end
      end
    end
    return nil
  end
  local function readUlt(char) return readUltOf(LocalPlayer, char) end

  -- Awakening detector for any character. Three independent signs:
  --   1. a game flag (attribute) that says so
  --   2. the ult bar was full and is now draining (the bar drains while awakened)
  --   3. an aura: a lasting jump in glow / particle effects on the body
  local AURA_WEIGHT = { ParticleEmitter = 1, Beam = 1, Trail = 1, Fire = 1, Smoke = 1, Sparkles = 1,
                        PointLight = 1, SpotLight = 1, SurfaceLight = 1, Highlight = 2 }
  local function auraCount(model)
    local n = nil
    pcall(function()
      local list = model:GetDescendants()
      local c = 0
      for i = 1, math.min(#list, 800) do
        local d = list[i]
        local w = AURA_WEIGHT[d.ClassName]
        -- (our own target highlight is not part of their aura)
        if w and d.Enabled ~= false and d.Name ~= "UndyingHeroAI_Target" then c = c + w end
      end
      n = c
    end)
    return n
  end

  local function awakeState(model, player, t, withAura)
    local a = State.awake[model]
    if not a then
      a = { auraT = -10, samples = {}, base = nil, highSince = nil, lowSince = nil, aura = false,
            ult = nil, full = false, draining = false, drainUntil = -10, flagged = false }
      State.awake[model] = a
    end
    a.flagged = flag(model, AWAKE_FLAGS) or (player ~= nil and flag(player, AWAKE_FLAGS))
    local bar = readUltOf(player, model)
    if bar then
      if a.ult and bar < a.ult - 0.05 and bar > 0.5 and (a.full or a.draining) then
        a.draining = true
        a.drainUntil = t + 2.5
      end
      if bar >= 99.5 then a.full = true; a.draining = false
      elseif bar <= 0.5 then a.full = false; a.draining = false end
      a.ult = bar
    end
    if withAura and Settings.AuraDetect and t - a.auraT >= (Settings.AuraEvery or 1) then
      a.auraT = t
      local n = auraCount(model)
      if n then
        local smp = a.samples
        smp[#smp + 1] = n
        if #smp > 60 then table.remove(smp, 1) end
        local base = n
        for i = 1, #smp do if smp[i] < base then base = smp[i] end end
        a.base = base
        -- hit sparks and move effects add a few emitters for a second or two;
        -- an awakening aura adds many and stays
        if #smp >= 3 and n - base >= 6 then
          a.lowSince = nil
          a.highSince = a.highSince or t
          if t - a.highSince >= 4 then a.aura = true end
        else
          a.highSince = nil
          if a.aura and n - base < 2 then
            a.lowSince = a.lowSince or t
            if t - a.lowSince >= 2 then a.aura = false end
          end
        end
      end
    end
    local awakened = a.flagged or (a.draining and t < a.drainUntil) or a.aura
    return awakened, a.full and not awakened, a.ult
  end

  local rayParams = RaycastParams.new()
  pcall(function() rayParams.FilterType = Enum.RaycastFilterType.Exclude end)

  -- Nearest wall around a character (8 horizontal rays), cached at 5 Hz.
  local function wallInfo(model, root)
    local c = State.wallCache
    if c.model == model and now() - c.t < 0.2 then return c.dir, c.dist end
    local exclude = { model }
    if LocalPlayer.Character then exclude[#exclude + 1] = LocalPlayer.Character end
    local live = workspace:FindFirstChild("Live")
    if live then exclude[#exclude + 1] = live end
    rayParams.FilterDescendantsInstances = exclude
    local best, bestDir = 99, nil
    for i = 0, 7 do
      local a = i / 8 * math.pi * 2
      local dir = Vector3.new(math.cos(a), 0, math.sin(a))
      local hit = workspace:Raycast(root.Position, dir * 18, rayParams)
      if hit then
        local d = (hit.Position - root.Position).Magnitude
        if d < best then best, bestDir = d, dir end
      end
    end
    State.wallCache = { model = model, t = now(), dir = bestDir, dist = best }
    return bestDir, best
  end

  -- Projectiles and hazards, searched 10 times a second; the parts found are
  -- read fresh on every brain tick.
  --  * The Thrown folder (where TSB puts move effects): a fast part is a
  --    projectile, a big slow one is a lingering hazard (a tornado, a coffin).
  --  * Any loose (unanchored) part near us that flies fast: a thrown trash can
  --    or prop is just a loose part, not in any folder.
  local projParts, hazParts, projScanAt = {}, {}, -10
  local overlap = nil
  local function looseParts(myPos, myChar)
    local list = {}
    pcall(function()
      if not overlap then
        overlap = OverlapParams.new()
        overlap.FilterType = Enum.RaycastFilterType.Exclude
        overlap.MaxParts = 250
      end
      local ex = {}
      if myChar then ex[#ex + 1] = myChar end
      local live = workspace:FindFirstChild("Live")
      if live then ex[#ex + 1] = live end
      for _, pl in ipairs(Players:GetPlayers()) do
        if pl.Character then ex[#ex + 1] = pl.Character end
      end
      overlap.FilterDescendantsInstances = ex
      list = workspace:GetPartBoundsInRadius(myPos, 45, overlap) or {}
    end)
    return list
  end

  -- What an effect's name says about it. A danger word wins over a harmless
  -- one ("StoneCoffin"); a name with neither is judged by its shape and motion.
  local DANGER_WORDS = { "tornado", "whirl", "wind", "storm", "vortex", "cyclone", "twister", "hurricane",
                         "singular", "blackhole", "pull", "suck", "coffin", "prison", "cage", "trap", "flame",
                         "fire", "lava", "explos", "bomb", "meteor", "beam", "laser", "field", "domain", "zone",
                         "aoe", "hitbox", "spin", "geyser", "pillar" }
  local HARMLESS_WORDS = { "crater", "rock", "debris", "rubble", "dust", "smoke", "crack", "shock", "trail",
                           "afterimage", "impact", "ground", "chunk", "shard", "spark", "footstep", "ring" }
  local function effectWord(name)
    local n = string.gsub(string.lower(tostring(name or "")), "[^%a]", "")
    for _, w in ipairs(DANGER_WORDS) do
      if string.find(n, w, 1, true) then return "danger" end
    end
    for _, w in ipairs(HARMLESS_WORDS) do
      if string.find(n, w, 1, true) then return "harmless" end
    end
    return nil
  end

  -- Things added straight under workspace after we started: some effects are
  -- parented there instead of in a folder. The map and everything that was
  -- already there is the baseline and is never looked at.
  local wsBaseline, wsNew, wsScanAt = nil, {}, -10
  local function newWorkspaceKids(t)
    if not wsBaseline then
      wsBaseline = {}       -- (a plain table: a weak one would forget the map and report it as new)
      pcall(function()
        for _, c in ipairs(workspace:GetChildren()) do wsBaseline[c] = true end
      end)
      return wsNew
    end
    if t - wsScanAt < 0.25 then return wsNew end
    wsScanAt = t
    wsNew = {}
    pcall(function()
      local kids = workspace:GetChildren()
      for i = 1, math.min(#kids, 600) do
        local c = kids[i]
        if not wsBaseline[c] and #wsNew < 60 and c.Name ~= "Live" and c.Name ~= "Thrown"
           and (c:IsA("BasePart") or c:IsA("Model") or c:IsA("Folder"))
           and c:FindFirstChildOfClass("Humanoid") == nil then
          wsNew[#wsNew + 1] = c
        end
      end
    end)
    return wsNew
  end

  -- Where an effect is and how big: a part's own box, a model's bounding box.
  local function boxOf(obj)
    local part, pos, size = nil, nil, nil
    pcall(function()
      if obj:IsA("BasePart") then
        part = obj
        pos, size = obj.Position, obj.Size
      else
        part = obj:FindFirstChildWhichIsA("BasePart", true)
        if part then
          pos, size = part.Position, part.Size
          if obj:IsA("Model") then
            local ok, cf, sz = pcall(function() return obj:GetBoundingBox() end)
            if ok and cf and sz then pos, size = cf.Position, sz end
          end
        end
      end
    end)
    return part, pos, size
  end

  local effectSeen, effectSweepAt = {}, -10   -- obj -> first / last sighting (swept when unseen for 5 s)
  local function scanProjectiles(myPos, myChar)
    local t = now()
    if t - projScanAt >= (Settings.ScanEvery or 0.1) then
      projScanAt = t
      projParts, hazParts = {}, {}
      local seen = {}
      if t - effectSweepAt > 2 then
        effectSweepAt = t
        for obj, e in pairs(effectSeen) do
          if t - (e.lastT or e.t0) > 5 then effectSeen[obj] = nil end
        end
      end
      local function nearestEnemyDist(pos)
        local best = 1e9
        for model in pairs(State.tracks) do
          if model ~= myChar then
            local r = model:FindFirstChild("HumanoidRootPart")
            if r then
              local d = (r.Position - pos).Magnitude
              if d < best then best = d end
            end
          end
        end
        return best
      end
      -- obj: a part, or a model / folder holding the effect's parts
      local function consider(obj, inEffects)
        if seen[obj] then return end
        seen[obj] = true
        local part, pos, size = boxOf(obj)
        if not part or not pos or not size then return end
        local okv, v, anchored = pcall(function() return part.AssemblyLinearVelocity, part.Anchored end)
        if not okv or not v then return end
        local dist = (pos - myPos).Magnitude
        if not finite(dist) then return end
        if v.Magnitude > 25 and dist < 90 and (inEffects or not anchored) then
          if #projParts < 24 then projParts[#projParts + 1] = part end
          return
        end
        if not inEffects or dist > 60 then return end
        -- a lingering effect. Track it: effects are often moved by script
        -- (anchored, no physics velocity), so speed and spin come from what
        -- changed between scans.
        local e = effectSeen[obj]
        local look = nil
        pcall(function() look = part.CFrame.LookVector end)
        if not e then
          e = { t0 = t, pos = pos, look = look, vel = Vector3.new(0, 0, 0), live = false, mine = false }
          effectSeen[obj] = e
          -- ours: it appeared right after one of our own moves, nearer to us
          -- than to anyone else, or on top of our target (where our moves land)
          local since = t - (State.lastSkillT or -10)
          if since < 0.9 and since > -0.05 and dist < 30 then
            local onTarget = false
            pcall(function()
              local tr = State.targetModel and State.targetModel:FindFirstChild("HumanoidRootPart")
              onTarget = tr ~= nil and (tr.Position - pos).Magnitude < 10
            end)
            if dist <= nearestEnemyDist(pos) or onTarget then e.mine = true end
          end
        else
          local dtm = t - (e.lastT or e.t0)
          if dtm > 0.02 then
            local dv = (pos - e.pos) / dtm
            if finite(dv.X) and finite(dv.Z) and dv.Magnitude < 60 then e.vel = dv end
            if dv.Magnitude > 0.6 then e.live = true end
            if look and e.look and look:Dot(e.look) < 0.995 then e.live = true end
            e.pos, e.look = pos, look
          end
        end
        e.lastT = t
        if v.Magnitude > 1 then e.live = true end
        local wide = math.max(size.X, size.Z)
        local word = effectWord(obj.Name)
        if word == nil and part ~= obj then word = effectWord(part.Name) end
        local is = false
        if word == "danger" then
          is = wide >= 3
        elseif word == nil then
          -- no telling name: a tall, wide thing that moves, spins or throws
          -- particles (a crater or a rock does none of these)
          local emits = false
          pcall(function()
            emits = obj:FindFirstChildWhichIsA("ParticleEmitter", true) ~= nil or obj:FindFirstChildWhichIsA("Beam", true) ~= nil
          end)
          is = wide >= 5 and size.Y >= 2 and (size.Y >= 6 or e.live or emits)
        end
        -- (it has to last: a hit spark or a shockwave is gone before it matters)
        if is and t - e.t0 >= 0.35 and #hazParts < 12 then
          hazParts[#hazParts + 1] = { obj = obj, part = part, e = e, radius = math.min(math.max(wide * 0.5, 2.5), 14),
                                      height = size.Y }
        end
      end
      local folder = workspace:FindFirstChild("Thrown")
      if folder then
        local kids = folder:GetChildren()
        for i = 1, math.min(#kids, 300) do
          consider(kids[i], true)
        end
      end
      for _, c in ipairs(newWorkspaceKids(t)) do
        if c.Parent ~= nil then
          if c:IsA("Folder") then
            local ok, kids = pcall(function() return c:GetChildren() end)
            if ok and kids then
              for i = 1, math.min(#kids, 40) do consider(kids[i], true) end
            end
          else
            consider(c, true)
          end
        end
      end
      if Settings.ScanThrown then
        local loose = looseParts(myPos, myChar)
        for i = 1, math.min(#loose, 250) do
          local part = loose[i]
          local ok, anchored = pcall(function() return part.Anchored end)
          if ok and not anchored then consider(part, false) end
        end
      end
    end
    local out = {}
    for _, d in ipairs(projParts) do
      local ok, pos, v, size = pcall(function() return d.Position, d.AssemblyLinearVelocity, d.Size end)
      if ok and d.Parent ~= nil and finite(v.X) and finite(v.Z) and v.Magnitude > 40 and (pos - myPos).Magnitude < 70 then
        out[#out + 1] = { id = idFor(d), pos = { x = pos.X, y = pos.Y, z = pos.Z },
                          vel = { x = v.X, y = v.Y, z = v.Z }, radius = math.max(size.X, size.Z) * 0.5,
                          name = d.Name }
        if #out >= 12 then break end
      end
    end
    local hz = {}
    for _, h in ipairs(hazParts) do
      local ok, pos = pcall(function()
        local _, p = boxOf(h.obj)
        return p
      end)
      if ok and pos and h.obj.Parent ~= nil and finite(pos.X) and finite(pos.Z) and (pos - myPos).Magnitude < 60 then
        hz[#hz + 1] = { pos = { x = pos.X, y = pos.Y, z = pos.Z }, radius = h.radius, name = h.obj.Name,
                        height = h.height, vel = { x = h.e.vel.X, z = h.e.vel.Z }, mine = h.e.mine or nil }
      end
    end
    State.hazards = hz
    return out, hz
  end

  local function gatherCharacters()
    local list, seen = {}, {}
    local live = workspace:FindFirstChild("Live")
    if live then
      for _, m in ipairs(live:GetChildren()) do
        if m:IsA("Model") then seen[m] = true; list[#list + 1] = m end
      end
    end
    for _, pl in ipairs(Players:GetPlayers()) do
      local c = pl.Character
      if c and not seen[c] then seen[c] = true; list[#list + 1] = c end
    end
    return list
  end

  ------------------------------------------------------------------------------
  -- FRIENDS: players the AI never targets or hits. The list is saved to
  -- UndyingHeroAI_friends.json when the executor offers writefile/readfile.
  ------------------------------------------------------------------------------
  local FRIENDS_FILE = "UndyingHeroAI_friends.json"
  local robloxFriend = {}   -- [UserId] = true / false, filled in the background

  local function isFriend(player)
    if not player or not Settings.ProtectFriends then return false end
    if Settings.Friends[player.Name] then return true end
    if Settings.RobloxFriendsAreFriends then
      local known = robloxFriend[player.UserId]
      if known == nil then
        robloxFriend[player.UserId] = false          -- until the lookup answers
        task.spawn(function()
          local ok, yes = pcall(function() return LocalPlayer:IsFriendsWith(player.UserId) end)
          robloxFriend[player.UserId] = ok and yes == true
        end)
        return false
      end
      return known
    end
    return false
  end

  local function friendNames()
    local list = {}
    for name in pairs(Settings.Friends) do list[#list + 1] = name end
    table.sort(list)
    return list
  end

  local function saveFriends()
    if type(writefile) ~= "function" then return end
    pcall(function() writefile(FRIENDS_FILE, HttpService:JSONEncode(friendNames())) end)
  end

  local function loadFriends()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return end
    pcall(function()
      if not isfile(FRIENDS_FILE) then return end
      local list = HttpService:JSONDecode(readfile(FRIENDS_FILE))
      if type(list) ~= "table" then return end
      for _, name in ipairs(list) do
        if type(name) == "string" and name ~= "" then Settings.Friends[name] = true end
      end
    end)
  end
  loadFriends()

  ------------------------------------------------------------------------------
  -- TRAINING FILE: what the AI has learned about each player (their habits,
  -- which of its combos work on them, who has beaten it) is written to
  -- UndyingHeroAI_training.json and read back on the next run, so it doesn't
  -- start from nothing. Needs an executor with writefile / readfile.
  ------------------------------------------------------------------------------
  local TRAINING_FILE = "UndyingHeroAI_training.json"
  local Training = {}
  function Training.count()
    local n = 0
    for _ in pairs(brain.profiles or {}) do n = n + 1 end
    return n
  end
  local function saveTraining()
    if type(writefile) ~= "function" then return false end
    local ok = pcall(function() writefile(TRAINING_FILE, HttpService:JSONEncode(brain:exportTraining())) end)
    if ok then
      State.trainingSavedAt = now()
      brain.trainingDirty = false
    end
    return ok
  end
  local function loadTraining()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return end
    pcall(function()
      if not isfile(TRAINING_FILE) then return end
      local ok, n = brain:importTraining(HttpService:JSONDecode(readfile(TRAINING_FILE)))
      if ok then State.trainingLoaded = n end
    end)
  end
  function Training.forget()
    brain.profiles, brain.routeBook = {}, {}
    for _, m in pairs(brain.mem) do m.prof = nil end
    saveTraining()
  end
  loadTraining()

  ------------------------------------------------------------------------------
  -- THINKING VIEW: watch what the AI holds in its head. A top-down map of
  -- everyone it tracks (Simulation 1): a dot where they are, a line for the
  -- way they face, a small pale dot where it expects them in half a second.
  -- Red = its target, orange = attacking it, grey = others, green = itself.
  -- Underneath: how many exchanges it has simulated (Simulation 2), the plan
  -- they gave, and what it knows about its target.
  ------------------------------------------------------------------------------
  local Think = { on = false, gui = nil, dots = {}, at = -10, R = 60, PX = 105 }   -- R: studs shown from the middle; PX: pixels for that
  local function thinkDot(i)
    local d = Think.dots[i]
    if d then return d end
    d = {}
    d.dot = mk("Frame", { Size = UDim2.fromOffset(9, 9), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 }, Think.map)
    corner(d.dot, 5)
    d.ghost = mk("Frame", { Size = UDim2.fromOffset(5, 5), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0,
      BackgroundTransparency = 0.45 }, Think.map)
    corner(d.ghost, 3)
    d.face = mk("Frame", { Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0,
      BackgroundColor3 = Color3.fromRGB(255, 255, 255) }, Think.map)
    d.name = mk("TextLabel", { Size = UDim2.fromOffset(90, 12), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1,
      TextColor3 = Color3.fromRGB(230, 230, 240), TextSize = 10, Font = Enum.Font.Gotham, Text = "" }, Think.map)
    Think.dots[i] = d
    return d
  end
  local function buildThinkView()
    local sg = newScreenGui("UndyingHeroAI_Think", 55)
    local frame = mk("Frame", { Name = "View", Size = UDim2.fromOffset(230, 330), AnchorPoint = Vector2.new(1, 0),
      Position = UDim2.new(1, -10, 0, 60), BackgroundColor3 = Color3.fromRGB(14, 16, 24), BackgroundTransparency = 0.15,
      BorderSizePixel = 0 }, sg)
    corner(frame, 10)
    mk("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(255, 196, 70),
      TextSize = 12, Font = Enum.Font.GothamBold, Text = "WHAT THE AI IS THINKING" }, frame)
    Think.map = mk("Frame", { Name = "Map", Size = UDim2.fromOffset(210, 210), Position = UDim2.fromOffset(10, 20),
      BackgroundColor3 = Color3.fromRGB(26, 30, 44), BorderSizePixel = 0, ClipsDescendants = true }, frame)
    corner(Think.map, 8)
    Think.me = mk("Frame", { Size = UDim2.fromOffset(9, 9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
      BackgroundColor3 = Color3.fromRGB(80, 220, 120), BorderSizePixel = 0 }, Think.map)
    corner(Think.me, 5)
    Think.text = mk("TextLabel", { Size = UDim2.new(1, -16, 0, 92), Position = UDim2.fromOffset(8, 234), BackgroundTransparency = 1,
      TextColor3 = Color3.fromRGB(225, 228, 238), TextSize = 11, Font = Enum.Font.Gotham, TextWrapped = true,
      TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, frame)
    Think.gui, Think.frame = sg, frame
  end
  local function updateThinkView(root)
    if not Think.on or not Think.gui then return end
    local t = now()
    if t - Think.at < (Settings.ThinkEvery or 0.1) then return end
    Think.at = t
    local ts = brain:thinkingSpace()
    local mx, mz = root.Position.X, root.Position.Z
    local scale = Think.PX / Think.R
    local shown, target = 0, nil
    for i, e in ipairs(ts.ents) do
      local d = thinkDot(i)
      local x, z = (e.x - mx) * scale, (e.z - mz) * scale
      local gx, gz = (e.px - mx) * scale, (e.pz - mz) * scale
      local col = Color3.fromRGB(150, 155, 170)
      if e.target then col = Color3.fromRGB(255, 70, 70) elseif e.hostile then col = Color3.fromRGB(255, 160, 60) end
      d.dot.Position = UDim2.new(0.5, x, 0.5, z)
      d.dot.BackgroundColor3 = col
      d.ghost.Position = UDim2.new(0.5, gx, 0.5, gz)
      d.ghost.BackgroundColor3 = col
      d.face.Position = UDim2.new(0.5, x + e.fx * 7, 0.5, z + e.fz * 7)
      d.name.Position = UDim2.new(0.5, x, 0.5, z - 6)
      d.name.Text = tostring(e.name or "?") .. (e.state ~= "idle" and (" [" .. e.state .. "]") or "")
      d.dot.Visible, d.ghost.Visible, d.face.Visible, d.name.Visible = true, true, true, true
      shown = i
      if e.target then target = e end
    end
    for i = shown + 1, #Think.dots do
      local d = Think.dots[i]
      d.dot.Visible, d.ghost.Visible, d.face.Visible, d.name.Visible = false, false, false, false
    end
    local lg = brain:learned()
    local lines = { "Simulation 1: tracking " .. #ts.ents .. " player(s), " .. Training.count() .. " known in training",
                    "Simulation 2: " .. tostring(ts.sims) .. " exchanges simulated",
                    string.format("Network: %d weights, %d samples learned, right %d%% of the time",
                      lg.weights, lg.samples, math.floor(lg.acc * 100 + 0.5)) }
    local pl = ts.plan
    if pl then
      lines[#lines + 1] = string.format("Plan: %s  (punch first %.1f, break guard %.1f, let them swing %.1f)",
        ({ rush = "punch first", ["break"] = "break their guard", wait = "let them swing" })[pl.name] or tostring(pl.name),
        pl.rush or 0, pl.brk or 0, pl.wait or 0)
      lines[#lines + 1] = string.format("They guard %d%%, swing first %d%%, counter %d%%",
        math.floor((pl.pBlock or 0) * 100 + 0.5), math.floor((pl.pSwing or 0) * 100 + 0.5), math.floor((pl.pCounter or 0) * 100 + 0.5))
    end
    if target then
      lines[#lines + 1] = string.format("%s: %d swings seen, %d hits landed, careful %d%%  dash %s  evasive %s",
        tostring(target.name), target.swings, target.landed, math.floor(target.caution * 100 + 0.5),
        target.dashUp and "up" or "down", target.evasiveUp and "up" or "down")
    end
    Think.text.Text = table.concat(lines, "\n")
  end
  ------------------------------------------------------------------------------
  -- SPEED GOVERNOR: keeps the game smooth on the device it runs on. It
  -- measures the frame rate and how long the script itself takes per frame,
  -- and moves between four load levels. Lower levels think a little less
  -- often and learn a little less per frame; the fighting logic is the same.
  --   0 full      60 decisions/s, 2 learning steps per frame, scans 10x/s
  --   1 phone     45 decisions/s, 1 learning step, scans 7x/s
  --   2 light     30 decisions/s, 1 learning step, looks 3x/s, scans 5x/s
  --   3 minimum   20 decisions/s, learning paused (it keeps what it knows), scans 3x/s
  ------------------------------------------------------------------------------
  local Perf = { level = -1, fps = 60, cost = 0, at = -10, goodSince = nil, userLearn = true }
  Perf.LEVELS = {
    [0] = { name = "full",    hz = 60, budget = 2, look = 0.2,  scan = 0.1,  aura = 1, sims = 300, think = 0.1, learn = true },
    [1] = { name = "phone",   hz = 45, budget = 1, look = 0.2,  scan = 0.15, aura = 2, sims = 300, think = 0.15, learn = true },
    [2] = { name = "light",   hz = 30, budget = 1, look = 0.3,  scan = 0.2,  aura = 3, sims = 150, think = 0.2, learn = true },
    [3] = { name = "minimum", hz = 20, budget = 0, look = 0.5,  scan = 0.3,  aura = 6, sims = 100, think = 0.3, learn = false },
  }
  function Perf.apply(level, quiet)
    level = math.max(0, math.min(3, level))
    if level == Perf.level then return end
    local L = Perf.LEVELS[level]
    Perf.level = level
    Settings.BrainHz, Settings.ScanEvery, Settings.AuraEvery, Settings.ThinkEvery = L.hz, L.scan, L.aura, L.think
    brain:configure({ netBudget = L.budget, netLook = L.look, simRollouts = L.sims,
                      learnLive = L.learn and Perf.userLearn })
    if not quiet then notify("Undying Hero AI", "Speed: " .. L.name .. " mode (" .. L.hz .. " decisions a second)") end
    if UI.perfInfo then pcall(function() UI.perfInfo:SetDesc("Mode: " .. L.name) end) end
  end
  -- fps: the game's frame rate; cost: milliseconds of script per frame
  function Perf.govern(fps, cost)
    Perf.fps, Perf.cost = fps, cost
    if not Settings.AutoPerf then return end
    local t = now()
    local frame = 1000 / math.max(fps, 1)
    local heavy = fps < 38 or cost > frame * 0.18          -- the game is struggling, or we take too much of a frame
    local easy = fps > 52 and cost < frame * 0.06
    if heavy then
      Perf.goodSince = nil
      if t - Perf.at > 3 and Perf.level < 3 then
        Perf.at = t
        Perf.apply(Perf.level + 1)
      end
    elseif easy then
      Perf.goodSince = Perf.goodSince or t
      if t - Perf.goodSince > 12 and t - Perf.at > 12 and Perf.level > 0 then
        Perf.at, Perf.goodSince = t, nil
        Perf.apply(Perf.level - 1)
      end
    else
      Perf.goodSince = nil
    end
  end
  function Perf.text()
    local L = Perf.LEVELS[math.max(Perf.level, 0)]
    return string.format("Mode: %s (%d decisions a second)   game: %d fps   script: %.2f ms a frame   automatic: %s",
      L.name, L.hz, math.floor(Perf.fps + 0.5), Perf.cost, Settings.AutoPerf and "on" or "off")
  end
  -- a phone starts on the phone level; the governor moves it from there
  Perf.apply(IS_TOUCH and 1 or 0, true)

  -- WHAT IT HAS LOGGED: the counter behind the LOGGED button and the Main tab
  local function loggedText()
    local lg = brain:learned()
    return table.concat({
      "Looks at players' positions and movement: " .. tostring(lg.observed),
      "Hits it watched players land: " .. tostring(lg.hitsWatched) .. "   its own hits confirmed: " .. tostring(lg.myHits),
      "Players in its training: " .. tostring(lg.players) .. "   losses it learned from: " .. tostring(lg.losses),
      "Exchanges simulated: " .. tostring(lg.sims),
      string.format("Neural network: %d weights, %d samples, %d learning steps, right %d%% of the time",
        lg.weights, lg.samples, lg.steps, math.floor(lg.acc * 100 + 0.5)),
      "Live learning is " .. (brain.cfg.learnLive and "ON" or "OFF"),
    }, "\n")
  end
  local function showLogged()
    notify("What the AI has logged", loggedText())
    if UI.loggedInfo then pcall(function() UI.loggedInfo:SetDesc(loggedText()) end) end
  end
  local function setLiveLearning(on)
    Perf.userLearn = on and true or false
    brain:configure({ learnLive = on and Perf.LEVELS[math.max(Perf.level, 0)].learn and true or false })
    if UI.liveToggle then pcall(function() UI.liveToggle:Set(brain.cfg.learnLive) end) end
    if Panel then Panel.refresh() end
  end

  local function setThinkView(on)
    on = on and true or false
    Think.on = on
    if on and not Think.gui then pcall(buildThinkView) end
    if Think.gui then pcall(function() Think.gui.Enabled = on end) end
    if UI.thinkToggle then pcall(function() UI.thinkToggle:Set(on) end) end
    if Panel then Panel.refresh() end
  end

  local function friendsText()
    local list = friendNames()
    if #list == 0 then return "No friends yet. Pick a player above and press Add as friend." end
    local rows = {}
    for _, name in ipairs(list) do
      local here = false
      pcall(function() here = Players:FindFirstChild(name) ~= nil end)
      rows[#rows + 1] = name .. (here and "  (in this server)" or "")
    end
    return (Settings.ProtectFriends and "Protected:\n" or "Protection is OFF:\n") .. table.concat(rows, "\n")
  end

  local function setFriend(name, on)
    if type(name) ~= "string" or name == "" or name == LocalPlayer.Name then return end
    Settings.Friends[name] = on and true or nil
    saveFriends()
    if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
    if Panel then Panel.refresh() end
    notify("Undying Hero AI", on and (name .. " is a friend: the AI won't attack them") or (name .. " removed from friends"))
  end

  local function friendCurrentTarget()
    local model = State.targetModel
    local player = model and Players:GetPlayerFromCharacter(model)
    if not player then
      notify("Undying Hero AI", "No player target to friend right now")
      return
    end
    setFriend(player.Name, true)
  end

  local function isTargetable(player)
    if player and isFriend(player) then return false end
    local mode = Settings.TargetMode
    if mode == "Selected Player" then return player ~= nil and player.Name == Settings.SelectedPlayer end
    if mode == "Players + NPCs" then return true end
    if mode == "NPCs / Dummies Only" then return player == nil end
    return player ~= nil
  end

  -- Which character a player plays, from their move tools: TSB gives every
  -- move as a Tool named after it (in the Backpack, or in the character while
  -- held). The awakened moves are other tools, so the same check also tells
  -- whether they're awakened. Cached for a second per player.
  local toolIndex = nil
  local function toolKey(x) return (string.gsub(string.lower(tostring(x or "")), "[^%w]", "")) end
  local function getToolIndex()
    if toolIndex then return toolIndex end
    toolIndex = {}
    for key, kit in pairs(Brain.KITS) do
      local lists = { kit.moves or {} }
      if kit.awakened and kit.awakened ~= kit.moves then lists[2] = kit.awakened end
      for li, list in ipairs(lists) do
        for _, mv in ipairs(list) do
          for _, nm in ipairs({ mv.name, mv.alias }) do
            local n = toolKey(nm)
            if #n >= 4 then
              toolIndex[n] = toolIndex[n] or {}
              local e = toolIndex[n]
              e[#e + 1] = { kit = key, awake = li == 2 }
            end
          end
        end
      end
    end
    return toolIndex
  end

  local toolCache = setmetatable({}, { __mode = "k" })
  local function toolInfo(player, char, t)
    local owner = player or char
    if not owner then return nil, false, 0 end
    local c = toolCache[owner]
    if c and t - c.t < 1.0 then return c.kit, c.awake, c.n end
    c = { t = t, kit = nil, awake = false, n = 0 }
    toolCache[owner] = c
    local idx = getToolIndex()
    local base, awk, seen = {}, {}, {}
    pcall(function()
      local holders = {}
      if char then holders[#holders + 1] = char end
      if player then holders[#holders + 1] = player:FindFirstChildOfClass("Backpack") end
      for _, h in ipairs(holders) do
        for _, tl in ipairs(h:GetChildren()) do
          if tl:IsA("Tool") then
            local n = toolKey(tl.Name)
            if not seen[n] then
              seen[n] = true
              for _, e in ipairs(idx[n] or {}) do
                local tbl = base
                if e.awake then tbl = awk end
                tbl[e.kit] = (tbl[e.kit] or 0) + 1
              end
            end
          end
        end
      end
    end)
    local best, bestN, bestAwake = nil, 0, false
    for k, n in pairs(base) do if n > bestN then best, bestN, bestAwake = k, n, false end end
    for k, n in pairs(awk) do if n > bestN then best, bestN, bestAwake = k, n, true end end
    if best and bestN >= 2 then c.kit, c.awake, c.n = best, bestAwake, bestN end
    return c.kit, c.awake, c.n
  end

  -- Move cooldowns off TSB's hotbar (PlayerGui.Hotbar.Backpack.Hotbar.<1-4>.
  -- Base.Cooldown: an overlay that shrinks to nothing when the move is ready).
  -- Only used to hold a press back: a slot counts as cooling only after its
  -- overlay has been seen empty once, so a layout that differs can't freeze
  -- the moves. Returns { [slot] = true } for the slots cooling down, or nil.
  local function hotbarCooling()
    if not Settings.ReadHotbar then return nil end
    local out = nil
    pcall(function()
      local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
      local hb = pg and pg:FindFirstChild("Hotbar")
      hb = hb and hb:FindFirstChild("Backpack")
      hb = hb and hb:FindFirstChild("Hotbar")
      if not hb then return end
      for i = 1, 4 do
        local slot = hb:FindFirstChild(tostring(i))
        local base = slot and slot:FindFirstChild("Base")
        local cd = base and base:FindFirstChild("Cooldown")
        if cd and cd:IsA("GuiObject") then
          local sz = cd.Size
          local full = cd.Visible and (sz.X.Scale > 0.02 or sz.X.Offset > 2) and (sz.Y.Scale > 0.02 or sz.Y.Offset > 2)
          if not full then
            State.hotbarSeenReady[i] = true
          elseif State.hotbarSeenReady[i] then
            out = out or {}
            out[i] = true
          end
        end
      end
    end)
    return out
  end

  local function selfSnapshot(char, hum, root, t)
    local p, v, lk = root.Position, root.AssemblyLinearVelocity, root.CFrame.LookVector
    local rag = isRagdolled(char, hum)
    State.selfRagdolled = rag
    local blocking = Input.held[Settings.Keys.Block] == true
    local stunned = (not rag) and hum.WalkSpeed < 1 and not blocking and (t - State.lastActionT) > 1.0
    local ult = readUlt(char)
    local own = watchCharacter(char)
    -- busy = one of our own moves is playing. An animation only guessed from
    -- its timing counts only right after we pressed something: TSB plays
    -- plenty of other one-shot animations (hit reactions, landings) that would
    -- otherwise freeze the AI.
    local acting = own.action ~= nil and own.action ~= "dash" and own.action ~= "side" and own.action ~= "block" and t < own.endT
      and (own.sure or own.start <= State.lastActionT + 0.6 and own.start >= State.lastActionT - 0.05)
    -- an M1's animation can run far longer than the swing; the brain times
    -- the string itself, so a guessed M1 animation only holds us briefly
    if acting and (own.action == "m1" or (not own.sure and State.lastActionKind == "m1")) and t > own.start + 0.28 then
      acting = false
    end
    if not finite(v.X) or not finite(v.Z) then v = Vector3.new(0, 0, 0) end
    local myKit, myAwake = toolInfo(LocalPlayer, char, t)
    local cooling = hotbarCooling()
    local cds = nil
    State.myKitFromTools, State.myAwakeFromTools = myKit, myAwake
    if cooling then
      local list = brain.kit.moves
      if State.awakenedUntil > t or myAwake then list = brain.kit.awakened end
      cds = {}
      for slot in pairs(cooling) do
        local mv = list and list[slot]
        if mv and mv.key then cds[mv.key] = 1 end
      end
    end
    State.hotbarCds = cds
    return {
      id = 0, pos = { x = p.X, y = p.Y, z = p.Z }, vel = { x = v.X, y = v.Y, z = v.Z }, look = { x = lk.X, z = lk.Z },
      hp = hum.Health, maxHp = math.max(hum.MaxHealth, 1), ult = ult,
      awakened = State.awakenedUntil > t or (myAwake and myKit == brain.cfg.kit) or (awakeState(char, LocalPlayer, t, false)),
      cooldowns = cds,
      stunned = stunned, ragdolled = rag, busy = acting, actionAt = own.start, walkSpeed = hum.WalkSpeed,
      busyKnown = Settings.ConfirmMoves and own.hooked == true,
      blocking = blocking, dead = hum.Health <= 0,
    }
  end

  local function othersSnapshot(myChar, myRoot, t)
    local out, byId = {}, {}
    local maxD = brain.cfg.detectRadius * 1.2
    local farModel, farDist, farPlayer = nil, 1e9, nil
    for _, model in ipairs(gatherCharacters()) do
      if model ~= myChar then
        local hum = model:FindFirstChildOfClass("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart")
        local p = root and root.Position
        if hum and root and finite(p.X) and finite(p.Y) and finite(p.Z)
           and (p - myRoot.Position).Magnitude > maxD and hum.Health > 0 then
          -- too far to read, not too far to walk to: remember the nearest one we may fight
          local pl = Players:GetPlayerFromCharacter(model)
          local dd = (p - myRoot.Position).Magnitude
          if dd < farDist and not isFriend(pl) and isTargetable(pl) then farModel, farDist, farPlayer = model, dd, pl end
        end
        if hum and root and finite(p.X) and finite(p.Y) and finite(p.Z)
           and (p - myRoot.Position).Magnitude <= maxD then
          local player = Players:GetPlayerFromCharacter(model)
          local friendly = isFriend(player)
          local info = watchCharacter(model)
          local v, lk = root.AssemblyLinearVelocity, root.CFrame.LookVector
          if not finite(v.X) or not finite(v.Y) or not finite(v.Z) then v = Vector3.new(0, 0, 0) end
          local acting = info.action ~= nil and t < info.endT
          local action = nil
          if acting then action = info.action end
          local attacking = acting and ATTACK_RT[info.action] == true
          local o = {
            id = idFor(model), name = player and player.Name or model.Name,
            class = player and ("player:" .. player.Name) or model.Name,
            isPlayer = player ~= nil, friendly = friendly, targetable = (not friendly) and isTargetable(player),
            pos = { x = p.X, y = p.Y, z = p.Z }, vel = { x = v.X, y = v.Y, z = v.Z }, look = { x = lk.X, z = lk.Z },
            hp = hum.Health, maxHp = math.max(hum.MaxHealth, 1), dead = hum.Health <= 0,
            action = action, attacking = attacking,
            attackKind = attacking and (info.kind or "melee") or nil,
            attackRange = attacking and info.range or nil,
            blocking = action == "block" or flag(model, BLOCK_FLAGS),
            countering = action == "counter" or flag(model, COUNTER_FLAGS),
            ragdolled = isRagdolled(model, hum),
          }
          -- when the animation started, and whether its meaning is known or a guess
          if acting then
            o.actionT = info.start
            o.actionSure = info.sure == true
          end
          -- which move it is (known by id or name), and whether a guard stops it
          if acting and info.move then
            o.moveName = info.move.name
            if attacking and info.move.unblockable then o.attackUnblockable = true end
            -- armor or i-frames: punches don't stop this move (or don't touch its user)
            if attacking and info.move.armor then o.attackArmor = true end
            if attacking and info.move.uncounterable then o.attackUncounterable = true end
          end
          -- state markers on the character: a counter stance, a dash
          if marker(model, "Counter") or marker(model, "HunterCounter") or marker(model, "AtomicCounter") then
            o.countering = true
          end
          local dashing, dashAt = marker(model, "InDash")
          if dashing and not acting then
            o.action, o.actionT, o.actionSure = "dash", dashAt, true
          end
          -- The game marks a punching character with an "M1ing" child. When
          -- the animation isn't one we know (a new character, changed ids),
          -- that marker is the punch: read as one swing per M1 interval for
          -- as long as it stays, so the guard holds through the whole string.
          -- (Only for the moment it appears. How long the game leaves the
          -- marker on isn't known; read for as long as it stays, a marker that
          -- lingers looked like endless punching and kept the AI off them.)
          local punching, punchAt = marker(model, "M1ing")
          if punching and t - punchAt < 0.4 and not acting then
            o.action, o.attacking, o.attackKind, o.attackRange = "m1", true, "melee", 6
            o.actionT, o.actionSure = punchAt, true
            if info.markerAt ~= punchAt then
              info.markerAt = punchAt
              State.markerPunches = (State.markerPunches or 0) + 1
            end
          end
          local aw, full, bar = awakeState(model, player, t, not friendly)
          o.awakened, o.ultFull, o.ult = aw, full, bar
          -- their character (and awakening) from their move tools
          local ek, eAwake = toolInfo(player, model, t)
          if not ek then
            -- TSB also names the character in an attribute
            pcall(function()
              local ch = model:GetAttribute("Character")
              if type(ch) == "string" and ch ~= "" then ek = Brain.findKit(ch) end
            end)
          end
          o.kit = ek
          if eAwake then o.awakened = true end
          -- a child named Counter appears while The Strongest Hero's Death
          -- Counter is up (seen in public scripts; unverified)
          if model:FindFirstChild("Counter") and (o.awakened or ek == "StrongestHero") then
            o.deathCounter = true
            o.countering = true
          end
          if Settings.WallScan and model == State.targetModel then
            local dir, dist = wallInfo(model, root)
            if dir then
              o.wallDir = { x = dir.X, z = dir.Z }
              o.wallDist = dist
            end
          end
          out[#out + 1] = o
          byId[o.id] = model
        end
      end
    end
    if farModel then
      local root = farModel:FindFirstChild("HumanoidRootPart")
      local hum = farModel:FindFirstChildOfClass("Humanoid")
      if root and hum then
        local p = root.Position
        out[#out + 1] = {
          id = idFor(farModel), name = farPlayer and farPlayer.Name or farModel.Name,
          class = farPlayer and ("player:" .. farPlayer.Name) or farModel.Name, isPlayer = farPlayer ~= nil,
          friendly = false, targetable = true,
          pos = { x = p.X, y = p.Y, z = p.Z }, vel = { x = 0, y = 0, z = 0 }, look = { x = 0, z = 1 },
          hp = hum.Health, maxHp = math.max(hum.MaxHealth, 1), dead = false,
        }
      end
    end
    return out, byId
  end

  ------------------------------------------------------------------------------
  -- OUTPUT: movement, facing, camera, actions
  ------------------------------------------------------------------------------
  local function restoreAutoRotate(hum)
    if State.savedAutoRotate ~= nil and hum then
      pcall(function() hum.AutoRotate = State.savedAutoRotate end)
      State.savedAutoRotate = nil
    end
  end

  local function restoreCamera()
    local cam = workspace.CurrentCamera
    if cam and State.prevCamType ~= nil then
      cam.CameraType = State.prevCamType
      State.prevCamType = nil
    end
  end

  local function applyMovement(it, hum)
    local mx, mz = it.move.x, it.move.z
    if State.dashHold then mx, mz = State.dashHold.x, State.dashHold.z end
    if not finite(mx) or not finite(mz) then mx, mz = 0, 0 end
    local K = Settings.Keys
    if Settings.MovementMethod == "WASD Keys" then
      local cam = workspace.CurrentCamera
      local fwd, right = 0, 0
      if cam then
        local lv = cam.CFrame.LookVector
        local fx, fz = lv.X, lv.Z
        local l = math.sqrt(fx * fx + fz * fz)
        if l > 1e-3 then
          fx, fz = fx / l, fz / l
          fwd = mx * fx + mz * fz
          right = -fz * mx + fx * mz
        end
      end
      if fwd > 0.35 then Input.down(K.Forward) else Input.up(K.Forward) end
      if fwd < -0.35 then Input.down(K.Back) else Input.up(K.Back) end
      if right > 0.35 then Input.down(K.Right) else Input.up(K.Right) end
      if right < -0.35 then Input.down(K.Left) else Input.up(K.Left) end
    else
      hum:Move(Vector3.new(mx, 0, mz), false)
    end
    if it.jump then
      hum.Jump = true
      -- the key too: TSB reads a held Space for the uppercut / air M1 variants
      Input.tap(K.Jump, 0.12)
      if useMessages() then
        local kc = keyCodeOf(K.Jump)
        if kc then
          Remote.send({ Goal = "KeyPress", Key = kc })
          task.delay(it.upper and 0.25 or 0.15, function() Remote.send({ Goal = "KeyRelease", Key = kc }) end)
        end
      end
    end
  end

  local function applyFacing(it, hum, root)
    local la = it.lookAt
    local canTurn = it.face and la and finite(la.x) and finite(la.z) and hum.Health > 0
      and not State.selfRagdolled and not hum.Sit and not hum.PlatformStand
    if canTurn then
      if State.savedAutoRotate == nil then State.savedAutoRotate = hum.AutoRotate end
      hum.AutoRotate = false
      local p = root.Position
      local goal = Vector3.new(la.x, p.Y, la.z)
      local c = State.dashCurve
      if c and now() < c.untilT then
        -- curved forward dash: start turned to one side, swing back onto the
        -- target while the dash carries us (it follows where we face)
        local k = math.max(0, (c.untilT - now()) / c.dur)
        local ang = c.sign * 0.75 * k
        local dx, dz = goal.X - p.X, goal.Z - p.Z
        local cs, sn = math.cos(ang), math.sin(ang)
        goal = Vector3.new(p.X + dx * cs - dz * sn, p.Y, p.Z + dx * sn + dz * cs)
      end
      local clock = os.clock()
      local fdt = math.min(clock - (State.faceClock or clock), 0.1)
      State.faceClock = clock
      if Settings.TurnSpeed > 0 and not (c and now() < c.untilT) and (goal - p).Magnitude > 0.5 then
        -- turn like a person: at a limited speed instead of snapping round
        local lk = root.CFrame.LookVector
        local diff = math.atan2(goal.Z - p.Z, goal.X - p.X) - math.atan2(lk.Z, lk.X)
        while diff > math.pi do diff = diff - 2 * math.pi end
        while diff < -math.pi do diff = diff + 2 * math.pi end
        local a = math.min(math.abs(diff), math.rad(Settings.TurnSpeed) * fdt)
        if diff < 0 then a = -a end
        local cs, sn = math.cos(a), math.sin(a)
        root.CFrame = CFrame.lookAt(p, p + Vector3.new(lk.X * cs - lk.Z * sn, 0, lk.X * sn + lk.Z * cs))
      elseif (goal - p).Magnitude > 0.5 then
        root.CFrame = CFrame.lookAt(p, goal)
      end
    else
      restoreAutoRotate(hum)
    end
  end

  local function doDash(dir, hum, root, curve)
    local K = Settings.Keys
    if dir == "front" and curve and curve ~= 0 then
      State.dashCurve = { sign = curve, dur = 0.35, untilT = now() + 0.35 }
    end
    local lk = root.CFrame.LookVector
    local fx, fz = lk.X, lk.Z
    local wx, wz = fx, fz
    local key = K.Forward
    if dir == "back" then wx, wz, key = -fx, -fz, K.Back
    elseif dir == "right" then wx, wz, key = -fz, fx, K.Right
    elseif dir == "left" then wx, wz, key = fz, -fx, K.Left end
    State.dashHold = { x = wx, z = wz, untilT = now() + 0.18 }
    State.dashTry = { t = now(), dir = dir }
    if Settings.DashMethod == "Message" and Remote.get() then
      -- The dash as a message (what the game's client sends after its own
      -- dash code ran) plus the push that code would have given the character.
      local kc = keyCodeOf(key)
      Remote.send({ Dash = kc, Key = keyCodeOf(K.Dash), Goal = "KeyPress" })
      local side = dir == "left" or dir == "right"
      State.dashPush = { x = wx, z = wz, speed = side and 46 or 62, t0 = now(), dur = side and 0.26 or 0.36 }
      hum:Move(Vector3.new(wx, 0, wz), false)
      return
    end
    local heldBefore = Input.held[key]
    -- hold the direction so the game reads it, then tap Q
    Input.down(key)
    hum:Move(Vector3.new(wx, 0, wz), false)
    task.delay(0.03, function()
      if not State.enabled then return end       -- switched off in the meantime: send nothing
      Input.tap(K.Dash, 0.06)
      task.delay(0.12, function()
        if not heldBefore and Settings.MovementMethod ~= "WASD Keys" then Input.up(key) end
      end)
    end)
  end

  local function fireActions(it, char, hum, root, t)
    local K = Settings.Keys
    if it.block then
      if not Input.held[K.Block] then
        Input.down(K.Block)
        State.blockDownT = t
      elseif State.blockDownT and State.blockDownT < State.lastClickT + 0.22 and t > State.lastClickT + 0.26 then
        -- block can't come up for ~0.2 s after an M1: a guard pressed in that
        -- window may never register, so press it again once the lockout is over
        Input.up(K.Block)
        Input.down(K.Block)
        State.blockDownT = t
      end
      -- The game's own client re-sends the block press every frame until the
      -- character is blocking: a press that arrives during a punch's end lag
      -- or a hit reaction is thrown away. One press was often not enough.
      local guarding = false
      pcall(function() guarding = char:GetAttribute("Blocking") == true end)
      if guarding then
        if not State.guardSeen then
          State.guardSeen = true
          State.blocksConfirmed = (State.blocksConfirmed or 0) + 1
        end
      elseif useMessages() and t - (State.blockMsgAt or -10) >= 0.045 then
        State.blockMsgAt = t
        local kc = keyCodeOf(K.Block)
        if kc then
          Remote.send({ Goal = "KeyPress", Key = kc })
          State.blockResends = (State.blockResends or 0) + 1
        end
      end
    else
      State.guardSeen = false
      Input.up(K.Block)
    end
    if it.evasive then
      -- ragdoll cancel: hold a side (or back) direction and press dash
      doDash(it.evasiveDir or "left", hum, root)
      State.lastActionT = t
      State.lastActionKind = "dash"
    end
    if it.dash then
      doDash(it.dash, hum, root, it.dashCurve)
      State.lastActionT = t
      State.lastActionKind = "dash"
    end
    if it.skill and K.Skills[it.skill] then
      local key = K.Skills[it.skill]
      -- a move by its tool: fires whatever the "Auto Activate" setting is
      local tool = nil
      if useMessages() then tool = moveTool(it.skillName) end
      -- (three moves in a row sent as messages with no animation starting on
      -- us afterwards: that route isn't working here, go back to the keys)
      local mp = State.moveProbe
      if mp.at then
        if mp.seen then
          mp.n = 0
          mp.okTotal = (mp.okTotal or 0) + 1
        else
          mp.n = mp.n + 1
        end
        mp.at, mp.seen = nil, false
        -- (move messages that have worked before are kept: a move that didn't
        -- start then was on cooldown or we were hit)
        if mp.n >= 4 and not State.moveViaKeys and (mp.okTotal or 0) < 2 then
          State.moveViaKeys = true
          notify("Moves weren't starting", "Move messages aren't working here: using the move keys instead")
        end
      end
      if State.moveViaKeys then tool = nil end
      local function pressMove()
        if tool and tool.Parent ~= nil and Remote.send({ Tool = tool, Goal = "Console Move" }) then
          State.moveMsgs = (State.moveMsgs or 0) + 1
          mp.at = t
          return
        end
        Input.tap(key, 0.06)
      end
      pressMove()
      State.lastActionT = t
      State.lastActionKind = "skill"
      State.lastSkillT = t
      State.lastBigMove = t
      State.lastSkill = { slot = it.skill, t = t, name = it.skillName }
      if Settings.MoveClick and not tool then
        -- TSB setting "Auto Activate" OFF: a move key only selects the move and
        -- the next click fires it
        task.delay(0.08, function() if State.enabled then Input.click() end end)
      end
      if it.repress then
        -- two-press moves (Doom Dive's dive, Expulsive Push's blast)
        task.delay(it.repress, function()
          if State.enabled then pressMove() end
        end)
      end
      if it.awakeEnds then State.awakenedUntil = t + 1.0 end
    end
    if it.ult then
      local bar = readUlt(char)
      Input.tap(K.Ult, 0.08)
      State.lastActionT = t
      State.lastActionKind = "skill"
      State.lastSkillT = t
      State.lastBigMove = t
      if bar and bar >= 100 then State.awakenedUntil = t + (brain.kit.awakenDuration or 50) end
    end
    if it.m1 and not it.block then
      if it.jumpOrder == "jumpfirst" then
        -- true downslam on high ping: the jump goes out first, the M1 right after
        task.delay(0.05, function() if State.enabled then Input.click() end end)
      else
        Input.click()
      end
      -- M1 watchdog: a click that reached the game starts a one-shot animation
      -- on our character within a moment. (Walk, jump and landing animations
      -- don't count: they play whether or not the click worked.) After 6
      -- clicks in a row with none, try the next M1 method.
      local p = State.m1Probe
      local own = State.tracks[char]
      local prev = State.lastClickT
      local shot = own and own.shotT or -10
      -- the game marks a punching character with an "M1ing" child
      local okM, since = pcall(function() return select(2, marker(char, "M1ing")) end)
      if okM and type(since) == "number" and since > shot then shot = since end
      -- A press made while we're being hit, held or knocked down starts no
      -- animation whatever the method: it says nothing about the method.
      local hpNow = hum.Health
      if State.hpSeen and hpNow < State.hpSeen - 0.01 then State.hurtAt = t end
      State.hpSeen = hpNow
      local helpless = (t - (State.hurtAt or -10)) < 1.5 or State.selfRagdolled == true
      pcall(function()
        if char:FindFirstChild("Ragdoll") or char:FindFirstChild("Freeze") or char:FindFirstChild("Slowed") then helpless = true end
      end)
      p.ok = p.ok or {}
      local method = Settings.M1Method
      if t - prev > 2.5 then
        p.n = 0
      elseif shot >= prev - 0.02 and shot <= prev + 0.5 then
        p.n = 0
        p.ok[method] = (p.ok[method] or 0) + 1
      elseif not helpless then
        p.n = p.n + 1
      end
      p.since = t
      State.lastActionT = t
      State.lastActionKind = "m1"
      State.lastClickT = t
      -- a method that has landed punches before is never switched away from:
      -- a dry spell then has another cause (out of reach, stunned, on cooldown)
      if Settings.M1AutoFix and p.n >= 8 and p.tries < 3 and (p.ok[method] or 0) < 3 then
        -- one input at a time first: "Both" can land as two punches
        local nextMethod = { ["Game message"] = "Mouse click", ["Mouse click"] = "Touch tap", ["Touch tap"] = "Both",
                             ["Both"] = "Game message" }
        Settings.M1Method = nextMethod[Settings.M1Method] or "Mouse click"
        p.tries = p.tries + 1
        p.since, p.n = t, 0
        notify("M1 wasn't landing", "Switched M1 method to " .. Settings.M1Method .. " (Debug tab)")
      end
    end
  end

  -- Experimental: cinematic side-on framing of both fighters, cuts on big moves.
  local function directorCam(cam, root, it, dt)
    if cam.CameraType ~= Enum.CameraType.Scriptable then
      State.prevCamType = cam.CameraType
      cam.CameraType = Enum.CameraType.Scriptable
    end
    local t = now()
    if t >= State.directorFlipAt or (t - State.lastBigMove) < 0.05 then
      State.directorSide = -State.directorSide
      State.directorFlipAt = t + 7 + math.random() * 5
      State.lastBigMove = -10
    end
    local a = root.Position
    local b = Vector3.new(it.lookAt.x, it.lookAt.y or a.Y, it.lookAt.z)
    local sep = b - a
    local d = math.max(sep.Magnitude, 4)
    local side = Vector3.new(-sep.Z, 0, sep.X)
    if side.Magnitude < 1e-3 then side = Vector3.new(1, 0, 0) end
    side = side.Unit * State.directorSide
    local mid = (a + b) * 0.5
    local goal = CFrame.lookAt(mid + side * (10 + d * 0.9) + Vector3.new(0, 4 + d * 0.15, 0), mid + Vector3.new(0, 1.5, 0))
    cam.CFrame = cam.CFrame:Lerp(goal, 1 - (0.04 ^ dt))
  end

  -- NATURAL CAMERA: no lock. The view turns toward the target the way a
  -- person moves a mouse or a thumb: nothing while the target is near the
  -- middle of the view; when it drifts out there is a short reaction delay,
  -- then the view swings round at a limited speed, easing in, and settles a
  -- little off centre. Only the left / right angle is touched.
  local function naturalCam(cam, root, la, dt)
    local n = State.natCam
    local cf = cam.CFrame
    local look = cf.LookVector
    local tx, tz = la.x - root.Position.X, la.z - root.Position.Z
    if tx * tx + tz * tz < 1 then return end
    if look.X * look.X + look.Z * look.Z < 1e-4 then return end     -- looking straight down
    local diff = math.atan2(tz, tx) + n.offset - math.atan2(look.Z, look.X)
    while diff > math.pi do diff = diff - 2 * math.pi end
    while diff < -math.pi do diff = diff + 2 * math.pi end
    local t = now()
    if not n.turning then
      if math.abs(diff) > math.rad(Settings.NaturalDeadzone) then
        n.reactAt = n.reactAt or (t + 0.10 + math.random() * 0.18)
        if t >= n.reactAt then n.turning = true end
      else
        n.reactAt = nil
      end
    end
    if n.turning then
      local want = math.min(math.rad(Settings.NaturalSpeed), math.abs(diff) * 7 + 0.5)
      n.speed = n.speed + (want - n.speed) * math.min(1, dt * 12)
      local a = math.min(math.abs(diff), n.speed * dt)
      if diff < 0 then a = -a end
      local cs, sn = math.cos(a), math.sin(a)
      local pos = cf.Position
      cam.CFrame = CFrame.lookAt(pos, pos + Vector3.new(look.X * cs - look.Z * sn, look.Y, look.X * sn + look.Z * cs))
      if math.abs(diff) < math.rad(2.5) then
        n.turning, n.reactAt, n.speed = false, nil, 0
        n.offset = (math.random() - 0.5) * math.rad(8)      -- not dead centre next time either
      end
    end
  end

  local function cameraStep(dt)
    if not State.enabled then return end
    local it = State.intent
    local cam = workspace.CurrentCamera
    if not it or not cam then return end
    local _, _, root = getChar()
    if not root then return end
    local la = it.lookAt
    local okAim = la ~= nil and finite(la.x) and finite(la.z) and finite(la.y or 0)
    if Settings.DirectorCam and okAim then
      directorCam(cam, root, it, dt)
      return
    end
    restoreCamera()
    if it.camLock and okAim and Settings.CameraMode == "Natural" then
      naturalCam(cam, root, la, dt or 1 / 60)
    elseif it.camLock and okAim then
      local aim = Vector3.new(la.x, (la.y or root.Position.Y) + Settings.CameraHeight, la.z)
      local from = cam.CFrame.Position
      if (aim - from).Magnitude > 0.5 then
        local goal = CFrame.lookAt(from, aim)
        local keep = math.clamp(Settings.CameraSmoothing, 0, 0.95)
        cam.CFrame = cam.CFrame:Lerp(goal, 1 - keep ^ (dt * 60))
      end
    end
  end

  -- A fresh Highlight per target, kept outside the target's model, so a target
  -- that dies and despawns can't leave a destroyed Highlight behind.
  local function updateHighlight(model)
    local want = Settings.HighlightTarget and model ~= nil and model.Parent ~= nil
    if not want then
      if State.highlight then pcall(function() State.highlight:Destroy() end) end
      State.highlight, State.highlightFor = nil, nil
      return
    end
    if State.highlight and State.highlightFor == model and State.highlight.Parent ~= nil then return end
    if State.highlight then pcall(function() State.highlight:Destroy() end) end
    local h = mk("Highlight", { Name = "UndyingHeroAI_Target", FillColor = Color3.fromRGB(255, 60, 60),
      FillTransparency = 0.75, OutlineColor = Color3.fromRGB(255, 220, 80), OutlineTransparency = 0,
      DepthMode = Enum.HighlightDepthMode.AlwaysOnTop })
    h.Adornee = model
    local placed = pcall(function() h.Parent = game:GetService("CoreGui") end)
    if not placed then pcall(function() h.Parent = model end) end
    State.highlight, State.highlightFor = h, model
  end

  -- DETECTED ATTACKS ON SCREEN: a red highlight on the one whose attack the AI
  -- is answering, and a red line along the path of a thrown object it sees
  -- coming. They fade after a third of a second.
  local function updateThreatMarks(it, byId)
    local t = now()
    local model = Settings.ShowThreats and it and it.threat and it.threatId and byId and byId[it.threatId] or nil
    if model then
      if not State.threatHl or State.threatHl.Parent == nil then
        State.threatHl = mk("Highlight", { Name = "UndyingHeroAI_Threat", FillColor = Color3.fromRGB(255, 40, 40),
          FillTransparency = 0.55, OutlineColor = Color3.fromRGB(255, 255, 255), OutlineTransparency = 0.2 })
        local placed = pcall(function() State.threatHl.Parent = game:GetService("CoreGui") end)
        if not placed then pcall(function() State.threatHl.Parent = workspace.CurrentCamera end) end
      end
      pcall(function() State.threatHl.Adornee = model; State.threatHl.Enabled = true end)
      State.threatUntil = t + 0.35
    elseif State.threatHl and t > (State.threatUntil or 0) then
      pcall(function() State.threatHl.Enabled = false; State.threatHl.Adornee = nil end)
    end
    local path = Settings.ShowThreats and it and it.threatPath or nil
    if path and finite(path.x) and finite(path.z) and finite(path.vx) and finite(path.vz) then
      if not State.threatLine or State.threatLine.Parent == nil then
        State.threatLine = mk("Part", { Name = "UndyingHeroAI_Path", Anchored = true, CanCollide = false,
          Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 40, 40), Transparency = 0.25 })
        pcall(function() State.threatLine.CanQuery = false; State.threatLine.CanTouch = false end)
        pcall(function() State.threatLine.Parent = workspace.CurrentCamera end)
      end
      pcall(function()
        local a = Vector3.new(path.x, path.y or 3, path.z)
        local b = a + Vector3.new(path.vx, 0, path.vz) * 0.8
        local len = (b - a).Magnitude
        if len > 0.5 then
          State.threatLine.Size = Vector3.new(0.3, 0.3, len)
          State.threatLine.CFrame = CFrame.lookAt((a + b) / 2, b)
          State.threatLine.Transparency = 0.25
        end
      end)
      State.pathUntil = t + 0.35
    elseif State.threatLine and t > (State.pathUntil or 0) then
      pcall(function() State.threatLine.Transparency = 1 end)
    end
  end

  local function updateOverlay(char, it)
    if not Settings.Overlay or not State.enabled then
      if State.overlay then pcall(function() State.overlay.Enabled = false end) end
      return
    end
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not head then return end
    if not State.overlay or State.overlay.Parent ~= head then
      if State.overlay then pcall(function() State.overlay:Destroy() end) end
      local bb = mk("BillboardGui", { Name = "UndyingHeroAI_Overlay", Size = UDim2.fromOffset(280, 48),
        StudsOffset = Vector3.new(0, 3.4, 0), AlwaysOnTop = true })
      local tl = mk("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 235, 120), TextStrokeTransparency = 0.3, TextScaled = true,
        Font = Enum.Font.GothamBold, Text = "" }, bb)
      bb.Parent = head
      State.overlay, State.overlayLabel = bb, tl
    end
    State.overlay.Enabled = true
    if it then
      local txt = "AI: " .. tostring(it.state) .. "\n" .. tostring(it.reason or "")
      local dbg = it.debug
      if dbg and dbg.sees and dbg.sees ~= "-" then txt = txt .. "\nsees: " .. tostring(dbg.sees) end
      if dbg and dbg.lastHit then txt = txt .. "\nlast punch: " .. tostring(dbg.lastHit) end
      if dbg and dbg.thinks then txt = txt .. "\nthinks: " .. tostring(dbg.thinks) end
      if dbg and (dbg.around or 0) > 1 then
        txt = txt .. "\n" .. tostring(dbg.around) .. " around"
        if (dbg.behind or 0) > 0 then txt = txt .. ", " .. tostring(dbg.behind) .. " behind" end
      end
      State.overlayLabel.Text = txt
    end
  end

  ------------------------------------------------------------------------------
  -- MAIN LOOP
  ------------------------------------------------------------------------------
  local function step(dt)
    if not State.enabled then return end
    local char, hum, root = getChar()
    if not char then return end
    local stepClock = os.clock()
    if type(dt) == "number" and dt > 0 then State.fpsEma = (State.fpsEma or 60) + (1 / dt - (State.fpsEma or 60)) * 0.05 end
    -- training: saved after a win or a loss, and every 30 s while fighting
    if brain.trainingDirty or now() - (State.trainingSavedAt or -10) > 30 then
      State.trainingSavedAt = now()
      pcall(saveTraining)
    end
    pcall(updateThinkView, root)
    if now() - (State.loggedAt or -10) > 1 then
      State.loggedAt = now()
      if UI.loggedInfo then pcall(function() UI.loggedInfo:SetDesc(loggedText()) end) end
      if Panel then pcall(Panel.refresh) end
    end
    local t = now()
    if t - State.pingAt > 1 then
      State.ping = readPing()
      State.pingAt = t
    end
    if t - State.lastDecision >= 1 / math.max(Settings.BrainHz, 5) then
      State.lastDecision = t
      local others, byId = othersSnapshot(char, root, t)
      local snap = {
        t = t, ping = State.ping,
        self = selfSnapshot(char, hum, root, t),
        others = others,
        guessing = true,     -- stuns and guards aren't readable here: the brain works them out
      }
      snap.projectiles, snap.hazards = scanProjectiles(root.Position, char)
      local ok, it = pcall(brain.update, brain, snap, dt)
      if ok and it and it.lookAt and finite(it.lookAt.x) and finite(it.lookAt.z) then
        State.aim = { x = it.lookAt.x, y = (finite(it.lookAt.y or 0) and it.lookAt.y) or root.Position.Y, z = it.lookAt.z, t = t }
      end
      if ok and it then
        State.intent = it
        State.targetModel = it.targetId and byId[it.targetId] or nil
        fireActions(it, char, hum, root, t)
        pcall(updateHighlight, State.targetModel)
        pcall(updateOverlay, char, it)
        pcall(updateThreatMarks, it, byId)
      else
        State.errors = State.errors + 1
        State.lastError = tostring(it)
        if State.errors % 30 == 1 then warn("[UndyingHeroAI] brain error: " .. tostring(it)) end
      end
    end
    local it = State.intent
    if it then
      if State.dashHold and t > State.dashHold.untilT then State.dashHold = nil end
      applyMovement(it, hum)
      applyFacing(it, hum, root)
    end
  end

  -- Runs right after the default controls each frame, so the AI's movement
  -- wins even when the controls module couldn't be paused.
  -- Did the dash we asked for happen? The game marks a dashing character with
  -- an "InDash" child, and a dash is far faster than a run. Two asked-for
  -- dashes in a row that never happened: the simulated keys aren't reaching
  -- the game, so dashes switch to the message route.
  local function checkDash(char, root)
    local dt = State.dashTry
    if not dt then return end
    local age = now() - dt.t
    local v = root.AssemblyLinearVelocity
    local fast = finite(v.X) and finite(v.Z) and math.sqrt(v.X * v.X + v.Z * v.Z) > 34
    if char:FindFirstChild("InDash") or (fast and not State.dashPush) then
      State.dashTry = nil
      State.dashFails = 0
      State.dashesSeen = (State.dashesSeen or 0) + 1
    elseif age > 0.4 then
      State.dashTry = nil
      if Settings.DashMethod == "Keys" then
        State.dashFails = (State.dashFails or 0) + 1
        -- (a dash asked for while stunned or on the game's cooldown doesn't
        -- happen either: once a keyed dash has been seen, the keys work)
        if State.dashFails >= 3 and (State.dashesSeen or 0) == 0 and Remote.get() then
          Settings.DashMethod = "Message"
          State.dashFails = 0
          notify("Dash wasn't happening", "Simulated keys aren't reaching the game: dashes now go as game messages")
        end
      end
    end
  end

  local function moveStep()
    if not State.enabled then return end
    local it = State.intent
    if not it then return end
    local char, hum, root = getChar()
    if not hum then return end
    applyMovement(it, hum)
    applyFacing(it, hum, root)
    pcall(checkDash, char, root)
    -- WALL COMBO: when someone is knocked into a wall the game puts a
    -- "WallCombo" marker on us, and its own client answers a dash press with
    -- this message. Take it: it's free damage.
    if Settings.WallCombo and brain.cfg.fightMode and now() - (State.wallComboAt or -10) > 0.6 then
      local offered = false
      pcall(function() offered = char:FindFirstChild("WallCombo") ~= nil end)
      if offered then
        State.wallComboAt = now()
        if Remote.send({ Goal = "Wall Combo" }) then State.wallCombos = (State.wallCombos or 0) + 1 end
      end
    end
    local push = State.dashPush
    if push then
      local k = (now() - push.t0) / push.dur
      if k >= 1 or not finite(k) then
        State.dashPush = nil
      else
        -- fast at the start, easing off, like the game's own dash
        local sp = push.speed * (1 - 0.55 * k)
        pcall(function()
          local vy = root.AssemblyLinearVelocity.Y
          root.AssemblyLinearVelocity = Vector3.new(push.x * sp, vy, push.z * sp)
        end)
      end
    end
  end

  local function setEnabled(on, message, force)
    on = on and true or false
    if on == State.enabled then return end
    -- one change at a time: a tap that fires twice, or anything else flipping
    -- it back within a fifth of a second, is dropped (and counted)
    local clock = os.clock()
    if not force and clock - (State.enabledChangedAt or -10) < 0.2 then
      State.flapsDropped = (State.flapsDropped or 0) + 1
      if UI.enabledToggle then task.delay(0, function() pcall(function() UI.enabledToggle:Set(State.enabled) end) end) end
      return
    end
    State.enabledChangedAt = clock
    State.toggleLog = State.toggleLog or {}
    table.insert(State.toggleLog, string.format("%s %s @%.0fs", on and "ON" or "OFF", tostring(message or (on and "switched on" or "switched off")), now()))
    if #State.toggleLog > 8 then table.remove(State.toggleLog, 1) end
    State.enabled = on
    local _, hum = getChar()
    if on then
      brain.route = nil
      brain.blocking = false
      if Settings.MovementMethod == "Humanoid:Move" then
        setControls(false)
        State.controlsDisabled = true
      end
      notify("Undying Hero AI", "AI ON  (" .. Settings.TargetMode .. ")")
      -- on a phone the menu covers the middle of the screen, where it punches
      State.menuAutoHidden = false
      if IS_TOUCH and hideMenuForPunches("AI ON. Menu hidden so punches don't land on it: MENU button brings it back.") then
        State.menuAutoHidden = true
      end
    else
      State.offWhy = string.format("%s (at %.0f s)", tostring(message or "switched off"), now())
      Input.releaseAll()
      if State.controlsDisabled then
        setControls(true)
        State.controlsDisabled = false
      end
      if hum then
        pcall(function() hum:Move(Vector3.new(0, 0, 0), false) end)
        restoreAutoRotate(hum)
      end
      pcall(restoreCamera)
      pcall(updateHighlight, nil)
      if State.overlay then pcall(function() State.overlay.Enabled = false end) end
      pcall(function() if State.threatHl then State.threatHl.Enabled = false end end)
      pcall(function() if State.threatLine then State.threatLine.Transparency = 1 end end)
      State.intent = nil
      State.dashHold = nil
      State.targetModel = nil
      notify("Undying Hero AI", message or "AI OFF: you have control")
    end
    if UI.enabledToggle then pcall(function() UI.enabledToggle:Set(on) end) end
    if Panel then Panel.refresh() end
  end

  local function setFightMode(on)
    on = on and true or false
    if brain.cfg.fightMode == on then return end
    brain:configure({ fightMode = on })
    notify("Undying Hero AI", on and "Fight mode ON" or "Fight mode OFF (defend only)")
    if UI.fightToggle then pcall(function() UI.fightToggle:Set(on) end) end
    if Panel then Panel.refresh() end
  end

  local function setPunchTrap(on)
    on = on and true or false
    if brain.cfg.punchTrap == on then return end
    brain:configure({ punchTrap = on })
    if on and not brain.cfg.fightMode then setFightMode(true) end
    notify("Undying Hero AI", on and "PUNCH TRAP ON: it stays on them and keeps them stunned" or "Punch trap OFF")
    if UI.trapToggle then pcall(function() UI.trapToggle:Set(on) end) end
    if Panel then Panel.refresh() end
  end

  local function setTargetMode(mode)
    Settings.TargetMode = mode or "Nearest Player"
    if Panel then Panel.refresh() end
  end

  -- CAMERA MODE: "Lock" snaps the view onto the target, "Natural" turns it
  -- toward the target like a person would, "Off" leaves the camera to you.
  local CAMERA_MODES = { "Lock", "Natural", "Off" }
  local function setCameraMode(mode)
    if mode ~= "Natural" and mode ~= "Off" then mode = "Lock" end
    Settings.CameraMode = mode
    brain:configure({ cameraLock = mode ~= "Off" })
    State.natCam = { turning = false, reactAt = nil, speed = 0, offset = 0 }
    if UI.cameraMode then pcall(function() UI.cameraMode:Select(mode) end) end
    if Panel then Panel.refresh() end
  end
  -- HUMANIZE: play like a person. Natural camera, a person's reaction time,
  -- and the character turns at a limited speed instead of snapping round.
  local function setHumanize(on)
    on = on and true or false
    Settings.Humanize = on
    if on then
      setCameraMode("Natural")
      brain:configure({ reactionTime = 0.12, reactChance = 0.96 })
      Settings.TurnSpeed = 600
    else
      setCameraMode("Lock")
      brain:configure({ reactionTime = 0, reactChance = 1 })
      Settings.TurnSpeed = 0
    end
    notify("Undying Hero AI", on and "Humanize ON: natural camera, human reactions" or "Humanize OFF: camera lock, instant reactions")
    if UI.humanToggle then pcall(function() UI.humanToggle:Set(on) end) end
    if Panel then Panel.refresh() end
  end

  -- TARGET LOCK: fight one chosen player and nobody else, for as long as the
  -- lock is on (through their deaths and respawns). Everyone else is still
  -- watched all the way round: their attacks are blocked and dodged, they are
  -- just never chosen as the target.
  local function lockedName()
    if Settings.TargetMode == "Selected Player" then return Settings.SelectedPlayer end
    return nil
  end
  local function lockOnto(name)
    if name == nil or name == "" then
      Settings.SelectedPlayer = nil
      if Settings.TargetMode == "Selected Player" then Settings.TargetMode = "Nearest Player" end
      notify("Undying Hero AI", "Target lock OFF: fights the nearest player")
    else
      Settings.SelectedPlayer = name
      Settings.TargetMode = "Selected Player"
      if not brain.cfg.fightMode then brain:configure({ fightMode = true }) end
      notify("Undying Hero AI", "Locked onto " .. tostring(name))
    end
    brain.targetId = nil     -- drop whoever it was on
    if UI.targetMode then pcall(function() UI.targetMode:Select(Settings.TargetMode) end) end
    if UI.lockDropdown then pcall(function() UI.lockDropdown:Select(Settings.SelectedPlayer) end) end
    if UI.fightToggle then pcall(function() UI.fightToggle:Set(brain.cfg.fightMode) end) end
    if Panel then Panel.refresh() end
  end
  local function toggleLock()
    if lockedName() then lockOnto(nil); return end
    local model = State.targetModel
    local player = model and Players:GetPlayerFromCharacter(model)
    if not player then
      -- nobody targeted yet: the nearest player who isn't a friend
      local _, _, root = nil, nil, nil
      pcall(function() root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") end)
      local best = 1e9
      for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not isFriend(p) then
          local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
          if r and root then
            local d = (r.Position - root.Position).Magnitude
            if d < best then best, player = d, p end
          end
        end
      end
    end
    if player then lockOnto(player.Name) else notify("Undying Hero AI", "No player near to lock onto") end
  end

  ------------------------------------------------------------------------------
  -- CHARACTER: which TSB character you're playing decides which moves the AI
  -- knows. "Auto" reads it from the game (move tools in your Backpack, the
  -- move names on your hotbar, or an attribute naming the character) and
  -- checks again every few seconds; or pick one by hand.
  ------------------------------------------------------------------------------
  local AUTO_CHAR = "Auto-detect"
  local CHAR_ATTRS = { "Character", "SelectedCharacter", "CharacterName", "Moveset", "CurrentCharacter", "Class" }
  local function normName(x)
    local n = string.gsub(string.lower(tostring(x or "")), "[^%w]", "")
    n = string.gsub(n, "^%d+", "")
    n = string.gsub(n, "%d+$", "")
    return n
  end
  local moveIndex = nil
  local function kitMoveIndex()
    if moveIndex then return moveIndex end
    moveIndex = {}
    for key, kit in pairs(Brain.KITS) do
      for _, list in ipairs({ kit.moves or {}, kit.awakened or {} }) do
        for _, mv in ipairs(list) do
          for _, nm in ipairs({ mv.name, mv.alias }) do
            local n = normName(nm)
            if #n >= 4 then
              moveIndex[n] = moveIndex[n] or {}
              moveIndex[n][key] = true
            end
          end
        end
      end
    end
    return moveIndex
  end

  -- Returns kitKey, reason or nil.
  local function detectCharacter()
    for _, src in ipairs({ LocalPlayer, LocalPlayer.Character }) do
      if src then
        for _, a in ipairs(CHAR_ATTRS) do
          local ok, v = pcall(function() return src:GetAttribute(a) end)
          if ok and type(v) == "string" then
            local key = Brain.findKit(v)
            if key then return key, "game says " .. v end
          end
        end
      end
    end
    local index = kitMoveIndex()
    local seen, score = {}, {}
    local function consider(text)
      if type(text) ~= "string" or #text > 48 then return end
      local n = normName(text)
      if #n < 4 or seen[n] then return end
      local kits = index[n]
      if kits then
        seen[n] = true
        for key in pairs(kits) do score[key] = (score[key] or 0) + 1 end
      end
    end
    pcall(function()
      for _, c in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
        if c then
          for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") then consider(t.Name) end
          end
        end
      end
    end)
    pcall(function()
      local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
      if pg then
        local list = pg:GetDescendants()
        for i = 1, math.min(#list, 5000) do
          local g = list[i]
          if g:IsA("TextLabel") or g:IsA("TextButton") then consider(g.Text) end
        end
      end
    end)
    local best, bestN, tie = nil, 0, false
    for key, n in pairs(score) do
      if n > bestN then best, bestN, tie = key, n, false
      elseif n == bestN then tie = true end
    end
    if best and bestN >= 2 and not tie then return best, bestN .. " of its moves seen" end
    if best and tie and score[brain.cfg.kit] == bestN then return brain.cfg.kit, bestN .. " of its moves seen" end
    return nil, nil
  end

  local function kitName(key)
    local kit = Brain.KITS[key]
    return kit and kit.name or tostring(key)
  end

  local function charLabel()
    local name = kitName(brain.cfg.kit)
    if Settings.Character == "Auto" then
      if State.charWhy then return name .. " (auto)" end
      return name .. " (auto: not sure yet)"
    end
    return name
  end

  local function applyCharacter(key, why)
    if not key or not Brain.KITS[key] then return end
    State.charWhy = why
    if brain.cfg.kit ~= key then
      brain:configure({ kit = key })
      State.awakenedUntil = 0
      local st = Brain.STYLES[key]
      notify("Undying Hero AI", "Playing as " .. kitName(key) .. (why and ("  (" .. why .. ")") or "")
        .. (st and ("\n" .. st.desc) or ""))
    end
    if UI.styleInfo then
      pcall(function()
        local st = Brain.STYLES[brain.cfg.kit]
        local k = brain.kit
        local lines = { st and st.desc or "-" }
        if k and k.routeLabels then
          if k.routeLabels.bnb then lines[#lines + 1] = "Main string: " .. k.routeLabels.bnb end
          if k.routeLabels.dump then lines[#lines + 1] = "Full combo (their evasive is down): " .. k.routeLabels.dump end
        end
        if st and st.crowd and k and k.moves[st.crowd] then lines[#lines + 1] = "On a crowd: " .. k.moves[st.crowd].name end
        UI.styleInfo:SetDesc(table.concat(lines, "\n"))
      end)
    end
    if Panel then Panel.refresh() end
  end

  local function charChoices()
    local out = { AUTO_CHAR }
    for _, key in ipairs(Brain.kitList()) do out[#out + 1] = kitName(key) end
    return out
  end

  local function setCharacter(choice)
    if choice == nil or choice == "Auto" or choice == AUTO_CHAR then
      Settings.Character = "Auto"
      State.charWhy = nil
      State.nextDetect = 0
      notify("Undying Hero AI", "Character: auto-detect")
    else
      local key = Brain.findKit(choice)
      if not key then return end
      Settings.Character = key
      applyCharacter(key, "picked by you")
    end
    if UI.charPick then pcall(function() UI.charPick:Select(Settings.Character == "Auto" and AUTO_CHAR or kitName(Settings.Character)) end) end
    if Panel then Panel.refresh() end
  end

  local function autoDetectTick(t)
    if Settings.Character ~= "Auto" or t < (State.nextDetect or 0) then return end
    State.detectStart = State.detectStart or t
    State.nextDetect = t + 5
    local key, why = detectCharacter()
    if key then
      applyCharacter(key, why)
    elseif not State.charWarned and t - (State.detectStart or t) > 15 then
      State.charWarned = true
      notify("Undying Hero AI", "Couldn't tell which character you're playing. Pick it with the CHARACTER button / menu.")
    end
  end

  -- Hotkeys come from two places (WindUI keybinds and our own listener), so a
  -- second call for the same key within 0.25 s is ignored.
  local keyGate = {}
  local function gated(name, fn)
    local t = os.clock()
    if keyGate[name] and t - keyGate[name] < 0.25 then return end
    keyGate[name] = t
    fn()
  end
  -- The menu's key binds listen to every key press, the AI's own included.
  -- If a bind ever ends up on a key the AI uses (the menu lets you re-bind by
  -- tapping the row and pressing a key, and the AI's next press would be
  -- taken as that key), the AI would switch itself off every time it blocks
  -- or dashes. So: a hotkey press that the AI made itself never counts, the
  -- AI's keys can't be chosen as hotkeys, and binds can't be changed on a
  -- phone (no keyboard there to choose one with).
  local function aiKeys()
    local K = Settings.Keys
    local list = { K.Forward, K.Back, K.Left, K.Right, K.Jump, K.Dash, K.Block, K.Ult }
    for _, k in ipairs(K.Skills or {}) do list[#list + 1] = k end
    local out = {}
    for _, k in ipairs(list) do
      if type(k) == "string" and k ~= "" then out[#out + 1] = k end
    end
    return out
  end
  local function isAiKey(name)
    for _, k in ipairs(aiKeys()) do if k == name then return true end end
    return false
  end
  local function aiPressed(name)
    if type(name) ~= "string" then return false end
    if isAiKey(name) then return true end
    local sent = Input.sentAt[name]
    return Input.held[name] == true or (sent ~= nil and os.clock() - sent < 1.0)
  end
  local function hotkey(name, fn)
    return function(key)
      if aiPressed(key) then return end
      gated(name, fn)
    end
  end
  local function toggleAI() gated("ai", function() setEnabled(not State.enabled, State.enabled and "AI OFF: AI key" or nil) end) end
  local function toggleFight() gated("fight", function() setFightMode(not brain.cfg.fightMode) end) end
  local function toggleTrap() gated("trap", function() setPunchTrap(not brain.cfg.punchTrap) end) end
  local function friendKeyPressed() gated("friend", friendCurrentTarget) end

  local function playerNames()
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
      if p ~= LocalPlayer then names[#names + 1] = p.Name end
    end
    table.sort(names)
    return names
  end

  local function copyToClipboard(text)
    if type(setclipboard) == "function" then
      pcall(setclipboard, text)
      notify("Undying Hero AI", "Copied to clipboard")
    else
      print(text)
      notify("Undying Hero AI", "No clipboard: printed to console (F9)")
    end
  end

  local function statusText()
    local it = State.intent
    if not State.enabled then return "AI is OFF.  Press " .. Settings.ToggleKey .. " or flip the switch." end
    if not it then return "Starting..." end
    local d = it.debug or {}
    local tgtName = "none"
    if State.targetModel then tgtName = State.targetModel.Name end
    local route = d.route
    if type(route) ~= "string" or route == "" then route = "-" end
    return string.format(
      "Character: %s\nState: %s\n%s\nTarget: %s   dist %.1f\nTactic: %s   ping %.0f ms\nP(hit) %.0f%%   route %s",
      charLabel(), tostring(it.state), tostring(it.reason or ""), tgtName, tonumber(d.dist) or 0, tostring(it.tactic or "-"),
      State.ping * 1000, (tonumber(d.pHit) or 0) * 100, route)
  end

  local function enemyText()
    local id = brain.targetId
    if not id then return "No target." end
    local r = brain:enemyReport(id)
    if not r then return "No data yet." end
    local beat = tonumber(r.nextBeatIn) or -1
    local aw = "no"
    pcall(function()
      local a = State.targetModel and State.awake[State.targetModel]
      if a then
        local on = a.flagged or (a.draining and now() < a.drainUntil) or a.aura
        if on then aw = "YES (keep away)" elseif a.full then aw = "bar full: can awaken any time" end
        if a.ult then aw = aw .. string.format("  (bar %.0f)", a.ult) end
      end
    end)
    return "Awakened: " .. aw .. "\n" .. string.format(
      "Evasive ready in %.1fs\nCounter %s (%.1fs)\nDash ready in %.1fs\nP(next is attack) %.0f%%   next beat %s\nAim uncertainty %.1f",
      tonumber(r.evasiveIn) or 0, r.hasCounter and "seen" or "not seen", tonumber(r.counterIn) or 0,
      tonumber(r.dashIn) or 0, (tonumber(r.pAttack) or 0) * 100,
      (beat >= 0) and string.format("%.2fs", beat) or "-", tonumber(r.uncertainty) or 0)
  end

  local function diagnosticsText()
    local ex = "unknown"
    pcall(function() if type(identifyexecutor) == "function" then ex = tostring((identifyexecutor())) end end)
    local vw, vh = viewport()
    return table.concat({
      "Undying Hero AI v" .. Brain.VERSION,
      "executor: " .. ex .. "   touch screen: " .. tostring(IS_TOUCH) .. "   screen: " .. math.floor(vw) .. "x" .. math.floor(vh),
      "menu: " .. (Window and "WindUI" or ("on-screen buttons (WindUI: " .. tostring(State.windUIError) .. ")")),
      "menu items that failed: " .. tostring(State.uiErrors),
      "VirtualInputManager: " .. tostring(VIM ~= nil) .. "   controls module: " .. tostring(Controls and true or false),
      "AI on: " .. tostring(State.enabled) .. "   runtime errors: " .. State.errors .. "   last: " .. tostring(State.lastError),
      "last switched off by: " .. tostring(State.offWhy or "-"),
      "speed: " .. Perf.text(),
      "game remote (Communicate): " .. tostring(Remote.get() ~= nil) .. "   M1 method: " .. tostring(Settings.M1Method)
        .. "   dash method: " .. tostring(Settings.DashMethod) .. "   messages sent: " .. tostring(State.msgSent or 0)
        .. " (punches " .. tostring(State.m1Msgs or 0) .. ", moves " .. tostring(State.moveMsgs or 0) .. ")   dashes seen: "
        .. tostring(State.dashesSeen or 0) .. "   guards up: " .. tostring(State.blocksConfirmed or 0)
        .. " (press re-sent " .. tostring(State.blockResends or 0) .. " times)   punches read from the M1ing marker: "
        .. tostring(State.markerPunches or 0),
      "on/off history: " .. table.concat(State.toggleLog or {}, " | ") .. "   rapid flips dropped: " .. tostring(State.flapsDropped or 0),
      "start-up: " .. table.concat(Boot.log, " > "),
    }, "\n")
  end

  -- Undo everything this script changed. Also used when start-up fails half way.
  local function cleanupRuntime()
    State.enabled = false
    pcall(Input.releaseAll)
    if State.controlsDisabled then
      pcall(setControls, true)
      State.controlsDisabled = false
    end
    pcall(function()
      local _, hum = getChar()
      if hum then hum:Move(Vector3.new(0, 0, 0), false); restoreAutoRotate(hum) end
    end)
    pcall(restoreCamera)
    for _, c in ipairs(State.conns) do pcall(function() c:Disconnect() end) end
    State.conns = {}
    pcall(function() RunService:UnbindFromRenderStep("UndyingHeroAI_Camera") end)
    pcall(function() RunService:UnbindFromRenderStep("UndyingHeroAI_Move") end)
    if State.highlight then pcall(function() State.highlight:Destroy() end) end
    if State.overlay then pcall(function() State.overlay:Destroy() end) end
    if Window then pcall(function() Window:Destroy() end) end
    if Panel then Panel.destroy() end
  end
  Boot.cleanup = cleanupRuntime

  ------------------------------------------------------------------------------
  -- WINDUI MENU (two download sources; if both fail, the on-screen panel
  -- below becomes the full menu)
  ------------------------------------------------------------------------------
  local WINDUI_URLS = {
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
  }

  local function httpGet(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" then return body end
    local req = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
      or (type(syn) == "table" and type(syn.request) == "function" and syn.request) or nil
    if req then
      local ok2, res = pcall(req, { Url = url, Method = "GET" })
      if ok2 and type(res) == "table" and type(res.Body) == "string" then return res.Body end
    end
    error("could not download it: " .. tostring(body), 0)
  end

  local function loadWindUI()
    if genv.UndyingHeroAI_NoWindUI == true then return nil, "turned off with UndyingHeroAI_NoWindUI" end
    if type(loadstring) ~= "function" then return nil, "this executor has no loadstring" end
    local lastErr = "unknown"
    for i, url in ipairs(WINDUI_URLS) do
      bootStage("downloading the WindUI menu (" .. i .. "/" .. #WINDUI_URLS .. ")")
      local ok, lib = pcall(function()
        local src = httpGet(url)
        if type(src) ~= "string" or #src < 1000 then
          error("download failed (" .. tostring(type(src) == "string" and #src or src) .. " bytes)", 0)
        end
        local fn, cerr = loadstring(src)
        if type(fn) ~= "function" then error("could not compile it: " .. tostring(cerr), 0) end
        return fn()
      end)
      if ok and type(lib) == "table" and type(lib.CreateWindow) == "function" then return lib end
      lastErr = ok and ("unexpected result: " .. type(lib)) or tostring(lib)
      warn("[UndyingHeroAI] WindUI from " .. url .. " failed: " .. lastErr)
    end
    return nil, lastErr
  end

  -- Every WindUI call goes through these: an element that fails is skipped
  -- (and counted) instead of stopping the rest of the menu.
  local DUMMY = setmetatable({}, { __index = function() return function() end end })

  local function safeTab(tab)
    if tab == DUMMY then return DUMMY end
    return setmetatable({}, { __index = function(_, method)
      return function(_, cfg)
        local f = tab[method]
        if type(f) ~= "function" then return DUMMY end
        local ok, el = pcall(f, tab, cfg)
        if ok then
          State.uiMade = State.uiMade + 1
          if el == nil then return DUMMY end
          return el
        end
        State.uiErrors = State.uiErrors + 1
        warn("[UndyingHeroAI] menu item failed (" .. tostring(method) .. " " .. tostring(cfg and cfg.Title) .. "): " .. tostring(el))
        return DUMMY
      end
    end })
  end

  local function newTab(cfg)
    local ok, tab = pcall(function() return Window:Tab(cfg) end)
    if not ok or tab == nil then
      -- an icon this WindUI version doesn't have can break a tab: retry without it
      ok, tab = pcall(function() return Window:Tab({ Title = cfg.Title }) end)
    end
    if not ok or tab == nil then
      State.uiErrors = State.uiErrors + 1
      warn("[UndyingHeroAI] tab failed: " .. tostring(cfg.Title))
      return safeTab(DUMMY)
    end
    return safeTab(tab)
  end

  local function brainToggle(tab, title, desc, key)
    return tab:Toggle({ Title = title, Desc = desc, Value = brain.cfg[key] and true or false,
      Callback = function(v) brain:configure({ [key] = v and true or false }); if Panel then Panel.refresh() end end })
  end

  local function brainSlider(tab, title, desc, key, lo, hi, stepSize, scale)
    scale = scale or 1
    local cur = tonumber(brain.cfg[key]) or lo
    local default = math.floor(cur * scale + 0.5)
    if default < lo then default = lo end
    if default > hi then default = hi end
    return tab:Slider({ Title = title, Desc = desc, Step = stepSize,
      Value = { Min = lo, Max = hi, Default = default },
      Callback = function(v) brain:configure({ [key] = (tonumber(v) or 0) / scale }) end })
  end

  local function buildUI()
    local vw, vh = viewport()
    -- note which screen guis exist now: whatever appears while the window is
    -- built belongs to the menu, and punches must never be clicked onto it
    local before, hosts = {}, {}
    pcall(function() hosts[#hosts + 1] = guiHost() end)
    pcall(function() hosts[#hosts + 1] = game:GetService("CoreGui") end)
    pcall(function() hosts[#hosts + 1] = LocalPlayer:FindFirstChildOfClass("PlayerGui") end)
    for _, h in ipairs(hosts) do
      pcall(function() for _, c in ipairs(h:GetChildren()) do before[c] = true end end)
    end
    local function noteMenuGuis()
      State.menuGuis = State.menuGuis or {}
      for _, h in ipairs(hosts) do
        pcall(function()
          for _, c in ipairs(h:GetChildren()) do
            if not before[c] and c:IsA("ScreenGui") and string.sub(c.Name, 1, 13) ~= "UndyingHeroAI" then
              before[c] = true
              State.menuGuis[#State.menuGuis + 1] = c
            end
          end
        end)
      end
    end
    local okWin, win = pcall(function()
      return WindUI:CreateWindow({
        Title = "Undying Hero AI",
        Icon = "bot",
        Author = "AI vs Players  |  v" .. Brain.VERSION,
        Folder = "UndyingHeroAI",
        Size = UDim2.fromOffset(math.floor(math.min(600, vw - 40)), math.floor(math.min(480, vh - 40))),
        Theme = "Dark",
        Transparent = true,
        SideBarWidth = IS_TOUCH and 150 or 190,
      })
    end)
    if not okWin or win == nil then
      State.windUIError = "window: " .. tostring(win)
      return
    end
    Window = win
    noteMenuGuis()
    task.delay(1, noteMenuGuis)     -- some of it is created a moment later
    pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
    pcall(function()
      Window:EditOpenButton({ Title = "Undying Hero AI", Icon = "bot", CornerRadius = UDim.new(0, 12),
                              StrokeThickness = 2, Draggable = true, Enabled = true })
    end)

    -- MAIN
    local Main = newTab({ Title = "Main", Icon = "bot" })
    UI.status = Main:Paragraph({ Title = "Status", Desc = statusText() })
    UI.enabledToggle = Main:Toggle({ Title = "AI Enabled", Desc = "Master switch. Off = you have control back (camera, movement, keys)",
      Value = false, Callback = function(v)
        v = v and true or false
        if selfClicked() and v ~= State.enabled then
          -- that was our own punch landing on the menu, not you
          task.delay(0, function() pcall(function() UI.enabledToggle:Set(State.enabled) end) end)
          return
        end
        setEnabled(v, (not v) and "AI OFF: switched off in the menu" or nil)
      end })
    UI.keys.toggle = Main:Keybind({ Title = "AI on/off key", Desc = "Press to switch the AI on or off", Value = Settings.ToggleKey,
      Blacklist = aiKeys(), CanChange = not IS_TOUCH,
      Callback = hotkey("ai", function() setEnabled(not State.enabled, State.enabled and "AI OFF: AI key" or nil) end) })
    UI.charPick = Main:Dropdown({ Title = "Character", Desc = "Which TSB character you're playing. Auto-detect reads your moves from the game",
      Values = charChoices(), Value = AUTO_CHAR,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        local cur = Settings.Character == "Auto" and AUTO_CHAR or kitName(Settings.Character)
        if v ~= cur then setCharacter(v) end
      end })
    UI.styleInfo = Main:Paragraph({ Title = "Fighting style", Desc = (Brain.STYLES[brain.cfg.kit] and Brain.STYLES[brain.cfg.kit].desc) or "-" })
    UI.fightToggle = Main:Toggle({ Title = "Fight Mode", Desc = "Lock onto a target and fight it. Off = defend only",
      Value = brain.cfg.fightMode, Callback = function(v)
        v = v and true or false
        if selfClicked() and v ~= brain.cfg.fightMode then
          task.delay(0, function() pcall(function() UI.fightToggle:Set(brain.cfg.fightMode) end) end)
          return
        end
        setFightMode(v)
      end })
    UI.keys.fight = Main:Keybind({ Title = "Fight mode key", Desc = "Press to switch fight mode", Value = Settings.FightKey,
      Blacklist = aiKeys(), CanChange = not IS_TOUCH,
      Callback = hotkey("fight", function() setFightMode(not brain.cfg.fightMode) end) })
    UI.trapToggle = Main:Toggle({ Title = "PUNCH TRAP mode", Desc = "Stays glued to them: 3 M1s, downslam, forward dash into their wake-up, repeat. They stay stunned",
      Value = brain.cfg.punchTrap, Callback = function(v)
        v = v and true or false
        if selfClicked() and v ~= brain.cfg.punchTrap then
          task.delay(0, function() pcall(function() UI.trapToggle:Set(brain.cfg.punchTrap) end) end)
          return
        end
        setPunchTrap(v)
      end })
    UI.thinkToggle = Main:Toggle({ Title = "Thinking view", Desc = "Watch what the AI holds in its head: a top-down map of everyone it tracks and where it expects them next, the exchanges it simulated and the plan they gave",
      Value = false, Callback = function(v)
        v = v and true or false
        if v ~= Think.on then setThinkView(v) end
      end })
    UI.perfInfo = Main:Paragraph({ Title = "Speed", Desc = Perf.text() })
    Main:Toggle({ Title = "Automatic speed", Desc = "Watches the game's frame rate and the script's own cost and lightens its load to keep the game smooth (thinks a little less often, learns a little less per frame). Off = stays on the mode below",
      Value = Settings.AutoPerf, Callback = function(v) Settings.AutoPerf = v and true or false end })
    Main:Dropdown({ Title = "Speed mode", Desc = "Full: 60 decisions a second. Phone: 45. Light: 30. Minimum: 20, learning paused. Automatic speed moves between them by itself",
      Values = { "full", "phone", "light", "minimum" }, Value = Perf.LEVELS[math.max(Perf.level, 0)].name,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        for lv = 0, 3 do if Perf.LEVELS[lv].name == v then Perf.apply(lv) end end
      end })
    UI.liveToggle = Main:Toggle({ Title = "Live learning (neural network)", Desc = "A small neural network learns while you play: from what it sees of each player it predicts whether they are about to attack. Off = it stops learning and keeps what it knows",
      Value = brain.cfg.learnLive, Callback = function(v)
        v = v and true or false
        if v ~= brain.cfg.learnLive then setLiveLearning(v) end
      end })
    UI.loggedInfo = Main:Paragraph({ Title = "What it has logged", Desc = loggedText() })
    Main:Button({ Title = "Show what it has logged", Desc = "Same as the LOGGED button on the panel", Callback = showLogged })
    UI.trainInfo = Main:Paragraph({ Title = "Training", Desc = "Loaded " .. tostring(State.trainingLoaded or 0) .. " player(s) from the last runs. Saved to UndyingHeroAI_training.json after every win or loss and every 30 s." })
    Main:Button({ Title = "Save training now", Callback = function()
      local ok = saveTraining()
      notify("Undying Hero AI", ok and ("Training saved: " .. Training.count() .. " player(s)") or "This executor can't write files: training lasts for this run only")
    end })
    Main:Button({ Title = "Forget all training", Desc = "Start from nothing again", Callback = function()
      Training.forget()
      notify("Undying Hero AI", "Training forgotten")
    end })
    UI.humanToggle = Main:Toggle({ Title = "Humanize", Desc = "Play like a person: no camera lock (the view turns toward the enemy naturally), human reaction time, and the character turns instead of snapping round",
      Value = Settings.Humanize == true, Callback = function(v)
        v = v and true or false
        if v ~= (Settings.Humanize == true) and not selfClicked() then setHumanize(v) end
      end })
    UI.keys.trap = Main:Keybind({ Title = "Punch trap key", Desc = "Press to switch punch trap mode", Value = Settings.TrapKey,
      Blacklist = aiKeys(), CanChange = not IS_TOUCH,
      Callback = hotkey("trap", function() setPunchTrap(not brain.cfg.punchTrap) end) })
    UI.lockDropdown = Main:Dropdown({ Title = "Lock onto player", Desc = "Pick a player: it fights only them until you unlock (it still blocks and dodges everyone else)",
      Values = playerNames(), AllowNone = true,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        if v ~= lockedName() then lockOnto(v) end
      end })
    Main:Button({ Title = "Lock onto my target / the nearest player", Desc = "Same as the LOCK button on the panel",
      Callback = function() if not lockedName() then toggleLock() end end })
    Main:Button({ Title = "Unlock", Desc = "Back to fighting the nearest player",
      Callback = function() if lockedName() then lockOnto(nil) end end })
    Main:Button({ Title = "Refresh the player list",
      Callback = function() pcall(function() UI.lockDropdown:Refresh(playerNames()) end) end })
    UI.keys.lock = Main:Keybind({ Title = "Lock key", Desc = "Lock onto your current target (or the nearest player); press again to unlock", Value = Settings.LockKey,
      Blacklist = aiKeys(), CanChange = not IS_TOUCH,
      Callback = hotkey("lock", toggleLock) })
    UI.targetMode = Main:Dropdown({ Title = "Target Mode", Values = TARGET_MODES, Value = Settings.TargetMode,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        setTargetMode(v)
      end })
    Main:Toggle({ Title = "Take over when I move", Desc = "Pressing W, A, S, D or Space yourself (or a gamepad stick) turns the AI off so you can play",
      Value = Settings.TakeOverOnMove, Callback = function(v) Settings.TakeOverOnMove = v and true or false end })
    Main:Toggle({ Title = "On-screen buttons", Desc = "The small AI / Fight / Friend / Menu panel on the left of the screen",
      Value = true, Callback = function(v) if Panel then Panel.setVisible(v and true or false) end end })
    Main:Button({ Title = "Panic: stop everything", Desc = "Releases every key and turns the AI off",
      Callback = function() if not selfClicked() then setEnabled(false, "AI OFF: Panic button") end end })

    -- COMBAT
    local Combat = newTab({ Title = "Combat", Icon = "swords" })
    Combat:Section({ Title = "Defense" })
    brainToggle(Combat, "Auto Block", "Hold F when an attack is coming", "autoBlock")
    brainToggle(Combat, "Auto Counter", "Use your character's counter move when a melee attack is coming", "autoCounter")
    brainToggle(Combat, "Auto Dash / Evade", "Side dash out of projectiles, grabs and incoming forward dashes; armored back dash out of ultimates", "autoDash")
    brainToggle(Combat, "Auto Evasive", "Ragdoll cancel (side + Q) when knocked down near an enemy or inside an effect", "autoEvasive")
    brainToggle(Combat, "Read forward dashes", "Someone dashing at you from up to 20 studs: side dash out of the line, or block it", "expRushRead")
    brainToggle(Combat, "Stay out of effects", "Walk around tornadoes, coffins and other lingering effects; dash out when one holds you", "avoidHazards")
    brainToggle(Combat, "Don't get sandwiched", "Two on one: back out until both enemies are in front before attacking (people only standing near don't count)", "flankGuard")
    brainToggle(Combat, "No dash into a guard or counter", "A forward dash is stopped by a guard and caught by a counter: don't open with one into a raised guard, a counter stance or a ready counter", "safeDashIn")
    brainToggle(Combat, "Check hits before continuing a combo", "A combo only goes on while it is landing: their health has to drop from its hit (or they are stunned or down) before the third punch, a jump, a slam, a dash or a move. Otherwise the combo is dropped", "confirmHits")
    brainToggle(Combat, "Hold a 4th punch that would miss", "A 4th punch that misses or lands on a guard stuns you: let the string go when they slip out of reach", "safeFourth")
    brainToggle(Combat, "Don't punch into armor", "A move with armor or invincibility that it recognises: stop the string and guard it (or stay out of it) instead of punching on", "respectArmor")
    brainToggle(Combat, "Dodge what can't be blocked", "A grab or an unblockable move it recognises: side dash or back dash out instead of guarding", "dodgeUnblockable")
    Combat:Toggle({ Title = "Show detected attacks", Desc = "Red highlight on whoever is attacking it, and a red line along the path of a thrown object it sees coming",
      Value = Settings.ShowThreats, Callback = function(v) Settings.ShowThreats = v and true or false end })
    brainToggle(Combat, "Read downslams", "They jump at your guard in the middle of their string: counter or side dash, a downslam goes through block", "readDownslam")
    Combat:Toggle({ Title = "Watch for thrown objects", Desc = "Loose parts flying at you (trash cans, props) are dodged like projectiles",
      Value = Settings.ScanThrown, Callback = function(v) Settings.ScanThrown = v and true or false end })
    brainToggle(Combat, "Respect awakened enemies", "When an enemy awakens: keep away, chip from range and let it run out (or awaken too)", "respectAwakened")
    Combat:Toggle({ Title = "Spot awakenings by their aura", Desc = "Treat a lasting burst of glow / particles on an enemy as an awakening",
      Value = Settings.AuraDetect, Callback = function(v) Settings.AuraDetect = v and true or false end })
    Combat:Section({ Title = "Offense" })
    brainToggle(Combat, "Use Moves (1-4)", "Your character's four moves", "useSkills")
    brainToggle(Combat, "Use Awakening (G)", "Awaken when the bar is full", "useUltimate")
    brainToggle(Combat, "Guard guessed animations", "Also guard animations it doesn't recognise. Off by default: it made it stand behind its guard next to people instead of punching", "blockGuesses")
    brainToggle(Combat, "Guard on a predicted rhythm", "Raise the guard just before the next punch of a rhythm it thinks it sees. Off by default", "expAnticipation")
    brainToggle(Combat, "Act on the simulated plan", "Let the simulated exchanges change how it opens (guard break first, or wait for their swing). Off by default: in testing it lost fights the plain logic wins. The plan is still worked out and shown", "simAct")
    brainToggle(Combat, "Let them swing first", "Allow the simulated plan that waits behind the guard for their swing. Off by default", "simWait")
    brainToggle(Combat, "Simulate before committing", "Play the next exchange out hundreds of times against what it knows of this player (how often they guard, swing first, counter) and take the plan that comes out best", "simulate")
    brainToggle(Combat, "Think before a move", "Weigh each move's chance to land where the target will be (their speed, your ping, the move's windup); throw the best one, or none and keep punching", "think")
    brainToggle(Combat, "Learn the opponent", "Keep score of which combos take health off this player and favour those", "learnRoutes")
    brainToggle(Combat, "Character styles", "Play each character its own way: its own combos (from the TSB wiki), its way in, its crowd move, a grab or a shot against a ready counter", "useStyle")
    brainToggle(Combat, "Combo Techs", "Twisted dash, extenders and loops", "useTechs")
    brainToggle(Combat, "Walk straight in", "Inside 12 studs go straight at the target: no strafing, no circling", "directClose")
    brainToggle(Combat, "Bait counters first", "Feint in and out for a moment to draw a ready counter before attacking. Looks like hovering: off by default (it stops when it sees the stance instead)", "baitCounters")
    brainToggle(Combat, "Keep-distance tactics", "Old behaviour: wait 6 to 14 studs out for some of the fight. Circles out of reach against real players: off by default", "standoff")
    brainToggle(Combat, "Downslams", "3 M1s, jump, M1: knocks them down and goes through block", "useDownslam")
    Combat:Toggle({ Title = "Wall combos", Desc = "Take a wall combo whenever the game offers one (someone knocked into a wall)",
      Value = Settings.WallCombo, Callback = function(v) Settings.WallCombo = v and true or false end })
    brainToggle(Combat, "Curved forward dash", "Forward dashes arc in from the side instead of a straight line", "curveDash")
    brainToggle(Combat, "Side-dash jukes (1v1)", "Side dash in and out of their dash range to bait a whiff (lost in AI-vs-AI tests: off by default)", "juke")
    brainToggle(Combat, "Probe G when the bar can't be read", "Try G every few seconds in combat", "ultBlind")
    Combat:Section({ Title = "Personality" })
    brainSlider(Combat, "Aggression %", "How often it commits", "aggression", 0, 100, 1, 100)
    brainSlider(Combat, "Reaction time (ms)", "Delay before it reacts to an attack", "reactionTime", 0, 500, 10, 1000)
    brainSlider(Combat, "Notice chance %", "Chance to see each attack (lower = beatable)", "reactChance", 40, 100, 1, 100)
    brainSlider(Combat, "Retreat at HP %", "Kite and poke below this health", "retreatHp", 0, 60, 1, 100)
    brainSlider(Combat, "Engage radius", "Fight mode chases targets inside this", "engageRadius", 10, 400, 5, 1)
    brainSlider(Combat, "Detect radius", "Players inside this count as nearby", "detectRadius", 20, 500, 5, 1)

    -- EXPERIMENTAL
    local Exp = newTab({ Title = "Experimental", Icon = "flask-conical" })
    Exp:Paragraph({ Title = "Experimental systems",
      Desc = "Each one can be switched off to compare. They learn during the fight: the longer it fights you, the better it reads you." })
    brainToggle(Exp, "Ping-compensated prediction", "Aim where their hitbox will be when the move lands (ping + velocity + accel + dash model)", "expPrediction")
    brainSlider(Exp, "Extra lead (ms)", "Added to ping for Roblox interpolation", "extraLead", 0, 250, 5, 1000)
    brainToggle(Exp, "Hit-probability gate", "Only spend long cooldowns when P(hit) is high", "expHitGate")
    brainSlider(Exp, "Gate threshold %", "Minimum P(hit) to commit", "hitGate", 10, 95, 1, 100)
    brainToggle(Exp, "Enemy model", "Reads their actions, tracks their dash/evasive/counter cooldowns, baits counters, dumps combos when evasive is down", "expEnemyModel")
    brainToggle(Exp, "Anticipation", "Predicts their next action and attack rhythm, pre-blocks the beat", "expAnticipation")
    brainToggle(Exp, "Tactic learner", "UCB1 bandit learns which tactic works on each opponent", "expBandit")
    brainSlider(Exp, "Exploration", "How much the learner experiments", "banditC", 0, 200, 5, 100)
    brainToggle(Exp, "Danger-field navigation", "Samples 17 moves and avoids predicted hit zones", "expDangerField")
    brainToggle(Exp, "Wall-combo routing", "Positions so knockback pins them into walls", "expWallRouting")
    brainToggle(Exp, "Undying insurance", "Holds the awakening until HP is low (or a boss shows up) so the death-awakening revive is ready", "expUndyingInsurance")
    brainToggle(Exp, "Meat-shield positioning", "TSB is free-for-all: keeps its target between itself and the others so their shots hit each other", "expMeatShield")
    brainToggle(Exp, "Time-to-kill targeting", "Focuses the target it can kill fastest relative to its threat", "expTTKTargeting")
    Exp:Toggle({ Title = "Move confirmation", Desc = "Watches its own animations; a key press that never became a move (eaten by stun or lag) gets its cooldown refunded instead of idling",
      Value = Settings.ConfirmMoves, Callback = function(v) Settings.ConfirmMoves = v and true or false end })
    Exp:Toggle({ Title = "Director camera", Desc = "Cinematic side-on framing for recording", Value = Settings.DirectorCam,
      Callback = function(v) Settings.DirectorCam = v and true or false; if not v then pcall(restoreCamera) end end })
    Exp:Button({ Title = "Forget learned data", Desc = "Reset enemy models and tactic stats",
      Callback = function() brain:forget(); notify("Undying Hero AI", "Learned data cleared") end })

    -- CAMERA & MOVEMENT
    local Cam = newTab({ Title = "Camera & Movement", Icon = "camera" })
    UI.cameraMode = Cam:Dropdown({ Title = "Camera mode", Desc = "Lock: snaps onto the target. Natural: no lock, the view turns toward the target like a person moving the camera. Off: you move the camera",
      Values = CAMERA_MODES, Value = Settings.CameraMode,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        if v ~= Settings.CameraMode then setCameraMode(v) end
      end })
    Cam:Slider({ Title = "Natural camera: turn speed", Desc = "Fastest turn in degrees per second", Step = 10,
      Value = { Min = 90, Max = 720, Default = Settings.NaturalSpeed },
      Callback = function(v) Settings.NaturalSpeed = math.max(30, tonumber(v) or 260) end })
    Cam:Slider({ Title = "Natural camera: dead zone", Desc = "No correction while the target is within this many degrees of the middle", Step = 1,
      Value = { Min = 0, Max = 30, Default = Settings.NaturalDeadzone },
      Callback = function(v) Settings.NaturalDeadzone = math.max(0, tonumber(v) or 10) end })
    brainToggle(Cam, "Face Target", "Turn the character to face the target", "faceTarget")
    brainToggle(Cam, "Strafe", "Circle the target instead of walking straight in", "strafe")
    Cam:Slider({ Title = "Camera smoothing %", Step = 1, Value = { Min = 0, Max = 95, Default = math.floor(Settings.CameraSmoothing * 100) },
      Callback = function(v) Settings.CameraSmoothing = (tonumber(v) or 0) / 100 end })
    Cam:Slider({ Title = "Aim height", Step = 0.5, Value = { Min = 0, Max = 6, Default = Settings.CameraHeight },
      Callback = function(v) Settings.CameraHeight = tonumber(v) or 0 end })
    Cam:Dropdown({ Title = "Movement method", Values = { "Humanoid:Move", "WASD Keys" }, Value = Settings.MovementMethod,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        Settings.MovementMethod = v or "Humanoid:Move"
        Input.releaseAll()
        if State.enabled then
          setControls(Settings.MovementMethod ~= "Humanoid:Move")
          State.controlsDisabled = Settings.MovementMethod == "Humanoid:Move"
        end
      end })
    Cam:Slider({ Title = "Brain rate (Hz)", Step = 1, Value = { Min = 10, Max = 60, Default = Settings.BrainHz },
      Callback = function(v) Settings.BrainHz = math.max(5, tonumber(v) or 30) end })

    -- TARGETS
    local Targets = newTab({ Title = "Targets", Icon = "crosshair" })
    UI.playerDropdown = Targets:Dropdown({ Title = "Selected player", Desc = "Used by the 'Selected Player' target mode",
      Values = playerNames(), AllowNone = true,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        Settings.SelectedPlayer = v
      end })
    Targets:Button({ Title = "Refresh player list",
      Callback = function() pcall(function() UI.playerDropdown:Refresh(playerNames()) end) end })
    Targets:Toggle({ Title = "Highlight target", Value = Settings.HighlightTarget,
      Callback = function(v) Settings.HighlightTarget = v and true or false; if not v then pcall(updateHighlight, nil) end end })
    UI.nearby = Targets:Paragraph({ Title = "Nearby", Desc = "-" })

    -- FRIENDS
    local Friends = newTab({ Title = "Friends", Icon = "users" })
    Friends:Paragraph({ Title = "Friends are safe",
      Desc = "The AI never targets or locks onto a friend, and holds any M1, move or Awakening that would hit a friend standing near its target." })
    Friends:Toggle({ Title = "Never attack friends", Desc = "Off = friends are treated like everyone else",
      Value = Settings.ProtectFriends, Callback = function(v)
        Settings.ProtectFriends = v and true or false
        if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
      end })
    UI.friendPick = Friends:Dropdown({ Title = "Player", Desc = "Someone in this server", Values = playerNames(), AllowNone = true,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        Settings.FriendPick = v
      end })
    Friends:Button({ Title = "Add as friend", Callback = function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, true) else notify("Undying Hero AI", "Pick a player first") end
    end })
    Friends:Button({ Title = "Remove from friends", Callback = function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, false) else notify("Undying Hero AI", "Pick a player first") end
    end })
    Friends:Button({ Title = "Friend my current target", Desc = "Whoever the AI is locked onto right now",
      Callback = friendCurrentTarget })
    UI.keys.friend = Friends:Keybind({ Title = "Friend-target key", Desc = "Press to friend whoever the AI is locked onto",
      Value = Settings.FriendKey, Blacklist = aiKeys(), CanChange = not IS_TOUCH,
      Callback = hotkey("friend", friendCurrentTarget) })
    Friends:Toggle({ Title = "My Roblox friends count as friends", Desc = "Checks each player against your Roblox friends list",
      Value = Settings.RobloxFriendsAreFriends, Callback = function(v) Settings.RobloxFriendsAreFriends = v and true or false end })
    Friends:Button({ Title = "Clear all friends", Callback = function()
      Settings.Friends = {}
      saveFriends()
      if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
      if Panel then Panel.refresh() end
      notify("Undying Hero AI", "Friends list cleared")
    end })
    UI.friends = Friends:Paragraph({ Title = "Friends", Desc = friendsText() })

    -- DEBUG
    local Debug = newTab({ Title = "Debug", Icon = "bug" })
    Debug:Toggle({ Title = "Overlay above my character", Value = Settings.Overlay,
      Callback = function(v) Settings.Overlay = v and true or false end })
    UI.enemy = Debug:Paragraph({ Title = "Enemy model (current target)", Desc = "-" })
    Debug:Toggle({ Title = "Animation logger", Desc = "Prints animation ids it doesn't know (F9)", Value = Settings.AnimLogger,
      Callback = function(v) Settings.AnimLogger = v and true or false end })
    Debug:Button({ Title = "Copy logged animation ids", Callback = function()
      local list = {}
      for _, e in pairs(State.unknownAnims) do list[#list + 1] = e end
      copyToClipboard(HttpService:JSONEncode(list))
    end })
    Debug:Button({ Title = "Copy fight telemetry (JSON)", Callback = function()
      copyToClipboard(HttpService:JSONEncode(brain:telemetry()))
    end })
    Debug:Button({ Title = "Copy diagnostics", Desc = "Executor, menu and error info, for bug reports",
      Callback = function() copyToClipboard(diagnosticsText()) end })

    -- Input test: press each control once, so you can see which ones reach the
    -- game on your device (watch your character after each press).
    Debug:Section({ Title = "Input test" })
    Debug:Paragraph({ Title = "Does the game feel the AI's presses?",
      Desc = "Each button presses one control once. If your character doesn't react, that input doesn't reach the game on this device: try the other M1 method, or tell whoever gave you the script." })
    Debug:Dropdown({ Title = "M1 method", Desc = "Game message: the punch message the game's own gamepad / phone button sends (works on every device). The others click or tap the screen",
      Values = { "Game message", "Mouse click", "Touch tap", "Both" }, Value = Settings.M1Method,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        if v == "Game message" or v == "Mouse click" or v == "Touch tap" or v == "Both" then
          if v ~= Settings.M1Method then State.m1Probe.tries = 3 end     -- your pick: stop switching it
          Settings.M1Method = v
        end
      end })
    Debug:Dropdown({ Title = "Block / moves / awakening", Desc = "Auto: game messages when the game has them, else simulated keys",
      Values = { "Auto", "Game messages", "Simulated keys" }, Value = Settings.InputMethod,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        if v == "Auto" or v == "Game messages" or v == "Simulated keys" then Settings.InputMethod = v end
      end })
    Debug:Dropdown({ Title = "Dash method", Desc = "Keys: the game's own dash on a simulated Q. Message: dash message plus a push. Switches to Message by itself when dashes don't happen",
      Values = { "Keys", "Message" }, Value = Settings.DashMethod,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        if v == "Keys" or v == "Message" then Settings.DashMethod = v end
      end })
    Debug:Toggle({ Title = "Switch M1 method when M1 isn't landing", Desc = "After 6 presses with no punch animation, try the next method",
      Value = Settings.M1AutoFix, Callback = function(v) Settings.M1AutoFix = v and true or false end })
    Debug:Toggle({ Title = "Moves need a click", Desc = "Turn on if TSB's own setting \"Auto Activate\" is OFF (a move key then only selects the move)",
      Value = Settings.MoveClick, Callback = function(v) Settings.MoveClick = v and true or false end })
    Debug:Toggle({ Title = "Read cooldowns from the hotbar", Desc = "Never presses a move the hotbar shows as cooling down",
      Value = Settings.ReadHotbar, Callback = function(v) Settings.ReadHotbar = v and true or false end })
    local K = Settings.Keys
    Debug:Button({ Title = "Test: M1", Callback = function() Input.click(true) end })
    Debug:Button({ Title = "Test: dash (Q)", Callback = function() Input.tap(K.Dash, 0.06) end })
    Debug:Button({ Title = "Test: side dash (D + Q)", Callback = function()
      Input.down(K.Right)
      task.delay(0.04, function() Input.tap(K.Dash, 0.06) end)
      task.delay(0.2, function() Input.up(K.Right) end)
    end })
    Debug:Button({ Title = "Test: block for 1 s (F)", Callback = function()
      Input.down(K.Block)
      task.delay(1, function() Input.up(K.Block) end)
    end })
    Debug:Button({ Title = "Test: jump", Callback = function() Input.tap(K.Jump, 0.1) end })
    Debug:Button({ Title = "Test: downslam (jump, then M1 in the air)", Callback = function()
      Input.tap(K.Jump, 0.12)
      pcall(function()
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then h.Jump = true end
      end)
      task.delay(0.2, function() Input.click(true) end)
    end })
    for i = 1, 4 do
      Debug:Button({ Title = "Test: move " .. i, Callback = function() Input.tap(K.Skills[i], 0.06) end })
    end
    Debug:Button({ Title = "Test: awakening (G)", Callback = function() Input.tap(K.Ult, 0.08) end })

    pcall(function() Window:SelectTab(1) end)
  end

  ------------------------------------------------------------------------------
  -- ON-SCREEN PANEL: big tappable buttons. Shown on phones and tablets, and
  -- whenever WindUI can't load (then it also gets the camera and friend
  -- controls). Drag it by the title; "-" folds it to one line.
  ------------------------------------------------------------------------------
  local COLORS = {
    bg = Color3.fromRGB(18, 20, 28), bar = Color3.fromRGB(32, 36, 50), text = Color3.fromRGB(235, 237, 245),
    dim = Color3.fromRGB(190, 195, 210), on = Color3.fromRGB(40, 150, 84), off = Color3.fromRGB(165, 50, 56),
    btn = Color3.fromRGB(52, 58, 80), accent = Color3.fromRGB(255, 196, 70),
  }

  local function buildPanel(full)
    local P = { buttons = {}, visible = true, collapsed = false, full = full }
    local W, BTN_H, GAP, TITLE_H, STATUS_H = 220, 34, 6, 30, full and 64 or 44
    local keys = { "AI", "Char", "Fight", "Trap", "Lock", "Think", "Logged", "Friend", "Target" }
    if Window then keys[#keys + 1] = "Menu" end
    if full then
      keys[#keys + 1] = "CamLock"
      keys[#keys + 1] = "Player"
      keys[#keys + 1] = "AddFriend"
      keys[#keys + 1] = "RemoveFriend"
    end
    -- a phone held sideways is about 360 px tall: shrink the buttons to fit
    local _, screenH = viewport()
    local room = screenH - 24 - TITLE_H - STATUS_H - 10
    if #keys * (BTN_H + GAP) > room then
      GAP = 4
      BTN_H = math.max(20, math.floor(room / #keys) - GAP)
    end
    local bodyH = #keys * (BTN_H + GAP) + STATUS_H + 10

    local sg = newScreenGui("UndyingHeroAI_Panel", 60)
    P.gui = sg
    local _, vh = viewport()
    local scale = vh / 620
    if scale > 1.1 then scale = 1.1 end
    if scale < 0.6 then scale = 0.6 end
    -- never taller than 88% of the screen (short phone screens in landscape)
    local fitScale = (vh * 0.88) / (TITLE_H + bodyH)
    if fitScale < scale then scale = math.max(fitScale, 0.45) end
    local top = math.floor(vh * 0.22)
    local tall = (TITLE_H + bodyH) * scale
    if top + tall > vh - 8 then top = math.max(4, math.floor(vh - 8 - tall)) end
    local root = mk("Frame", { Name = "Panel", Position = UDim2.new(0, 12, 0, top), Size = UDim2.fromOffset(W, TITLE_H + bodyH),
      BackgroundColor3 = COLORS.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Active = true }, sg)
    corner(root, 10)
    mk("UIStroke", { Color = COLORS.accent, Thickness = 1.5, Transparency = 0.35 }, root)
    mk("UIScale", { Scale = scale }, root)
    P.frame = root

    local title = mk("TextButton", { Name = "Title", Size = UDim2.new(1, 0, 0, TITLE_H), BackgroundColor3 = COLORS.bar,
      BorderSizePixel = 0, AutoButtonColor = false, Text = "  Undying Hero AI", TextXAlignment = Enum.TextXAlignment.Left,
      Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = COLORS.accent }, root)
    corner(title, 10)
    local fold = mk("TextButton", { Name = "Fold", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 3),
      Size = UDim2.fromOffset(26, 24), BackgroundTransparency = 1, Text = "-", Font = Enum.Font.GothamBold,
      TextSize = 20, TextColor3 = COLORS.text }, root)
    local body = mk("Frame", { Name = "Body", Position = UDim2.fromOffset(0, TITLE_H), Size = UDim2.new(1, 0, 0, bodyH),
      BackgroundTransparency = 1 }, root)
    P.title, P.body = title, body

    local y = 8
    for _, key in ipairs(keys) do
      local b = mk("TextButton", { Name = key, Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, BTN_H),
        BackgroundColor3 = COLORS.btn, BorderSizePixel = 0, AutoButtonColor = true, Text = key,
        Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = COLORS.text }, body)
      corner(b, 8)
      mk("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, b)
      mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
      P.buttons[key] = b
      y = y + BTN_H + GAP
    end
    P.status = mk("TextLabel", { Name = "Status", Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, STATUS_H),
      BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = COLORS.dim,
      TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, body)

    local function statusLine()
      if not State.enabled then
        if State.offWhy then return "Off: " .. tostring(State.offWhy) end
        return "Off. Tap AI to start."
      end
      local it = State.intent
      local tgt = State.targetModel and State.targetModel.Name or "no target"
      local s = tostring(it and it.state or "starting") .. "  |  " .. tgt
      if full then
        local fr = friendNames()
        s = s .. "\nFriends: " .. (#fr > 0 and table.concat(fr, ", ") or "none")
      end
      return s
    end

    function P.refresh()
      pcall(function()
        local b = P.buttons
        b.AI.Text = State.enabled and "AI: ON  (tap to take over)" or "AI: OFF (tap to let it play)"
        b.AI.BackgroundColor3 = State.enabled and COLORS.on or COLORS.off
        b.Char.Text = "CHARACTER: " .. charLabel()
        b.Fight.Text = brain.cfg.fightMode and "FIGHT MODE: ON" or "FIGHT MODE: OFF (defend)"
        b.Fight.BackgroundColor3 = brain.cfg.fightMode and COLORS.on or COLORS.btn
        b.Trap.Text = brain.cfg.punchTrap and "PUNCH TRAP: ON" or "PUNCH TRAP: OFF"
        b.Trap.BackgroundColor3 = brain.cfg.punchTrap and COLORS.on or COLORS.btn
        local lgd = brain:learned()
        b.Logged.Text = "LOGGED: " .. tostring(lgd.observed) .. " looks, " .. tostring(lgd.samples) .. " learned"
        b.Think.Text = Think.on and "THINKING VIEW: ON" or "WATCH IT THINK"
        b.Think.BackgroundColor3 = Think.on and COLORS.on or COLORS.btn
        local ln = lockedName()
        b.Lock.Text = ln and ("LOCKED: " .. tostring(ln) .. " (tap = unlock)") or "LOCK ONTO A PLAYER"
        b.Lock.BackgroundColor3 = ln and COLORS.on or COLORS.btn
        b.Friend.Text = "FRIEND MY TARGET"
        b.Target.Text = "TARGET: " .. Settings.TargetMode
        if b.Menu then b.Menu.Text = "OPEN / CLOSE MENU" end
        if b.CamLock then b.CamLock.Text = "CAMERA: " .. string.upper(Settings.CameraMode) end
        if b.Player then b.Player.Text = "PLAYER: " .. (Settings.FriendPick or "tap to pick") end
        if b.AddFriend then b.AddFriend.Text = "ADD PLAYER AS FRIEND" end
        if b.RemoveFriend then b.RemoveFriend.Text = "REMOVE PLAYER FROM FRIENDS" end
        P.title.Text = P.collapsed and ("  AI: " .. (State.enabled and "ON" or "OFF") .. "  |  Undying Hero")
          or "  Undying Hero AI"
        P.status.Text = statusLine()
      end)
    end

    function P.setVisible(v)
      P.visible = v and true or false
      pcall(function() sg.Enabled = P.visible end)
    end

    function P.destroy()
      pcall(function() sg:Destroy() end)
    end

    local function on(key, fn)
      local b = P.buttons[key]
      if not b then return end
      local lastPress = -10
      local handler = function()
        if selfClickedOn(b) then return end      -- our own punch landed on this button
        if os.clock() - lastPress < 0.12 then return end    -- one tap, one press
        lastPress = os.clock()
        local ok, err = pcall(fn)
        if not ok then warn("[UndyingHeroAI] button " .. key .. ": " .. tostring(err)) end
        P.refresh()
      end
      local ok = pcall(function() track(b.Activated:Connect(handler)) end)
      if not ok then pcall(function() track(b.MouseButton1Click:Connect(handler)) end) end
    end

    on("AI", function() setEnabled(not State.enabled, State.enabled and "AI OFF: AI button" or nil) end)
    on("Fight", function() setFightMode(not brain.cfg.fightMode) end)
    on("Trap", function() setPunchTrap(not brain.cfg.punchTrap) end)
    on("Char", function()
      local list = charChoices()
      local cur = Settings.Character == "Auto" and AUTO_CHAR or kitName(Settings.Character)
      local i = 1
      for k, n in ipairs(list) do if n == cur then i = k end end
      setCharacter(list[i % #list + 1])
    end)
    on("Lock", toggleLock)
    on("Think", function() setThinkView(not Think.on) end)
    on("Logged", showLogged)
    on("Friend", friendCurrentTarget)
    on("Target", function()
      local i = 1
      for k, m in ipairs(TARGET_MODES) do if m == Settings.TargetMode then i = k end end
      setTargetMode(TARGET_MODES[i % #TARGET_MODES + 1])
      if UI.targetMode then pcall(function() UI.targetMode:Select(Settings.TargetMode) end) end
    end)
    on("Menu", function() if Window then Window:Toggle() end end)
    on("CamLock", function()
      local i = 1
      for k, m in ipairs(CAMERA_MODES) do if m == Settings.CameraMode then i = k end end
      setCameraMode(CAMERA_MODES[i % #CAMERA_MODES + 1])
    end)
    on("Player", function()
      local names = playerNames()
      if #names == 0 then
        Settings.FriendPick = nil
        notify("Undying Hero AI", "No other players in this server")
        return
      end
      local i = 0
      for k, n in ipairs(names) do if n == Settings.FriendPick then i = k end end
      Settings.FriendPick = names[i % #names + 1]
      -- also used by the "Selected Player" target mode, but never moves a lock that is on
      if not lockedName() then Settings.SelectedPlayer = Settings.FriendPick end
    end)
    on("AddFriend", function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, true)
      else notify("Undying Hero AI", "Tap PLAYER to pick someone first") end
    end)
    on("RemoveFriend", function()
      if Settings.FriendPick then setFriend(Settings.FriendPick, false)
      else notify("Undying Hero AI", "Tap PLAYER to pick someone first") end
    end)

    pcall(function()
      track(fold.Activated:Connect(function()
        P.collapsed = not P.collapsed
        body.Visible = not P.collapsed
        root.Size = UDim2.fromOffset(W, P.collapsed and TITLE_H or (TITLE_H + bodyH))
        fold.Text = P.collapsed and "+" or "-"
        P.refresh()
      end))
    end)

    -- drag by the title bar (mouse or finger)
    pcall(function()
      local dragging, dragStart, startPos = false, nil, nil
      track(title.InputBegan:Connect(function(input)
        local ty = input.UserInputType
        if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then
          dragging, dragStart, startPos = true, input.Position, root.Position
        end
      end))
      track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local ty = input.UserInputType
        if ty == Enum.UserInputType.MouseMovement or ty == Enum.UserInputType.Touch then
          local d = input.Position - dragStart
          root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
      end))
      track(UserInputService.InputEnded:Connect(function(input)
        local ty = input.UserInputType
        if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then dragging = false end
      end))
    end)

    P.refresh()
    return P
  end

  ------------------------------------------------------------------------------
  -- Build the menus
  ------------------------------------------------------------------------------
  local lib, why = loadWindUI()
  if lib then
    WindUI = lib
    bootStage("building the WindUI menu")
    local okUI, errUI = pcall(buildUI)
    if not okUI then
      State.windUIError = "build: " .. tostring(errUI)
      warn("[UndyingHeroAI] WindUI build failed: " .. tostring(errUI))
    end
    if Window and State.uiMade < 5 then
      State.windUIError = "only " .. State.uiMade .. " menu items worked"
      pcall(function() Window:Destroy() end)
      Window = nil
    end
  else
    State.windUIError = why
  end

  bootStage("building the on-screen buttons")
  local fullPanel = Window == nil
  local okPanel, panelOrErr = pcall(buildPanel, fullPanel)
  if okPanel then
    Panel = panelOrErr
    -- shown on every device, so there is always something on screen even if
    -- the WindUI window fails to draw (it can be hidden from the Main tab)
    Panel.setVisible(true)
  else
    warn("[UndyingHeroAI] on-screen buttons failed: " .. tostring(panelOrErr))
  end
  if not Window and not Panel then
    error("neither the WindUI menu nor the on-screen buttons could be built (WindUI: "
      .. tostring(State.windUIError) .. ")", 0)
  end

  ------------------------------------------------------------------------------
  -- Wiring
  ------------------------------------------------------------------------------
  bootStage("connecting")


  -- our own hotkey listener: works with and without WindUI
  local function keyFor(which, default)
    local v = nil
    pcall(function() v = UI.keys[which] and UI.keys[which].Value end)
    if type(v) == "string" and v ~= "" and not isAiKey(v) then return v end
    return default
  end
  track(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    pcall(function()
      if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
      if UserInputService:GetFocusedTextBox() then return end
      local name = input.KeyCode.Name
      local sent = Input.sentAt[name]
      -- a key the AI itself pressed or is holding (its presses can arrive late on a slow frame)
      if Input.held[name] or (sent and os.clock() - sent < 1.0) then return end
      if name == keyFor("toggle", Settings.ToggleKey) then toggleAI()
      elseif name == keyFor("fight", Settings.FightKey) then toggleFight()
      elseif name == keyFor("trap", Settings.TrapKey) then toggleTrap()
      elseif name == keyFor("lock", Settings.LockKey) then gated("lock", toggleLock)
      elseif name == keyFor("friend", Settings.FriendKey) then friendKeyPressed()
      elseif name == "RightShift" and not Window and Panel then Panel.setVisible(not Panel.visible)
      elseif State.enabled and Settings.TakeOverOnMove and not IS_TOUCH then
        -- (on a phone there is no keyboard: every key press is the AI's own)
        local K = Settings.Keys
        if name == K.Forward or name == K.Back or name == K.Left or name == K.Right or name == K.Jump then
          setEnabled(false, "You took control. Press " .. tostring(keyFor("toggle", Settings.ToggleKey))
            .. " or tap the AI button to hand it back.")
        end
      end
    end)
  end))
  -- the same with a gamepad: moving the left stick or pressing A takes over
  track(UserInputService.InputChanged:Connect(function(input, processed)
    if processed or not State.enabled or not Settings.TakeOverOnMove or IS_TOUCH then return end
    pcall(function()
      if input.KeyCode == Enum.KeyCode.Thumbstick1 and input.Position.Magnitude > 0.6
         and string.find(input.UserInputType.Name, "Gamepad", 1, true) then
        setEnabled(false, "You took control with the gamepad. The AI button hands it back.")
      end
    end)
  end))

  track(RunService.Heartbeat:Connect(function(dt)
    local c0 = os.clock()
    local ok, err = pcall(step, dt)
    if State.enabled then
      State.costEma = (State.costEma or 0) + ((os.clock() - c0) * 1000 - (State.costEma or 0)) * 0.05
      if now() - (State.perfAt or -10) > 1 then
        State.perfAt = now()
        pcall(Perf.govern, State.fpsEma or 60, State.costEma or 0)
        if UI.perfInfo then pcall(function() UI.perfInfo:SetDesc(Perf.text()) end) end
      end
    end
    if not ok then
      State.errors = State.errors + 1
      State.lastError = tostring(err)
      if State.errors % 60 == 1 then warn("[UndyingHeroAI] step error: " .. tostring(err)) end
    end
  end))

  RunService:BindToRenderStep("UndyingHeroAI_Camera", Enum.RenderPriority.Camera.Value + 1, function(dt)
    pcall(cameraStep, dt)
  end)
  RunService:BindToRenderStep("UndyingHeroAI_Move", Enum.RenderPriority.Input.Value + 1, function()
    pcall(moveStep)
  end)

  track(LocalPlayer.CharacterAdded:Connect(function()
    State.savedAutoRotate = nil
    State.overlay = nil
    State.awakenedUntil = 0
    State.selfRagdolled = false
    brain.myLastHp = nil
    brain.route = nil
    State.nextDetect = now() + 2      -- a new body can mean a new character
    Input.releaseAll()
    if State.enabled and Settings.MovementMethod == "Humanoid:Move" then
      task.delay(0.5, function() if State.enabled then setControls(false) end end)
    end
  end))

  local function refreshPlayers()
    if UI.playerDropdown then pcall(function() UI.playerDropdown:Refresh(playerNames()) end) end
    if UI.friendPick then pcall(function() UI.friendPick:Refresh(playerNames()) end) end
    if UI.friends then pcall(function() UI.friends:SetDesc(friendsText()) end) end
    if Panel then Panel.refresh() end
  end
  track(Players.PlayerAdded:Connect(refreshPlayers))
  track(Players.PlayerRemoving:Connect(function(p)
    if p.Name == Settings.SelectedPlayer then
      if lockedName() then lockOnto(nil) else Settings.SelectedPlayer = nil end
    end
    if p.Name == Settings.FriendPick then Settings.FriendPick = nil end
    task.defer(refreshPlayers)
  end))

  -- UI readouts at 4 Hz
  local uiAcc = 0
  track(RunService.Heartbeat:Connect(function(dt)
    uiAcc = uiAcc + dt
    if uiAcc < 0.25 then return end
    uiAcc = 0
    pcall(autoDetectTick, now())
    if UI.status then pcall(function() UI.status:SetDesc(statusText()) end) end
    if UI.enemy then pcall(function() UI.enemy:SetDesc(enemyText()) end) end
    if Panel and Panel.visible then Panel.refresh() end
    if UI.nearby then
      pcall(function()
        local _, _, root = getChar()
        if not root then return end
        local rows = {}
        for _, p in ipairs(Players:GetPlayers()) do
          local c = p.Character
          local r = c and c:FindFirstChild("HumanoidRootPart")
          if p ~= LocalPlayer and r then
            local d = (r.Position - root.Position).Magnitude
            if d <= brain.cfg.detectRadius then
              rows[#rows + 1] = string.format("%s  %.0f studs%s", p.Name, d, isFriend(p) and "  (friend)" or "")
            end
          end
        end
        UI.nearby:SetDesc(#rows > 0 and table.concat(rows, "\n") or ("Nobody within " .. tostring(brain.cfg.detectRadius) .. " studs"))
      end)
    end
  end))

  local function destroy()
    pcall(setEnabled, false)
    pcall(saveTraining)
    pcall(function() if Think.gui then Think.gui:Destroy() end end)
    pcall(function() if State.threatHl then State.threatHl:Destroy() end end)
    pcall(function() if State.threatLine then State.threatLine:Destroy() end end)
    State.threatHl, State.threatLine = nil, nil
    cleanupRuntime()
    pcall(function() if Boot.gui then Boot.gui:Destroy() end end)
    Boot.gui, Boot.frame, Boot.label = nil, nil, nil
    genv.UndyingHeroAI = nil
  end

  genv.UndyingHeroAI = {
    Brain = Brain, brain = brain, Settings = Settings, State = State, AnimDB = AnimDB, Input = Input,
    Panel = Panel, Boot = Boot, Window = Window,
    SetEnabled = function(on, message) setEnabled(on, message, true) end,
    SetFightMode = setFightMode, SetFriend = setFriend, Destroy = destroy,
    SaveTraining = saveTraining, LoadTraining = loadTraining, SetThinkView = setThinkView, Think = Think,
    LoggedText = loggedText, Perf = Perf, PerfGovern = Perf.govern, PerfText = Perf.text,
    Diagnostics = diagnosticsText,
  }

  bootDone()
  bootStage("ready")
  if Window then
    notify("Undying Hero AI", "Loaded v" .. Brain.VERSION .. "  |  buttons on the left" .. (IS_TOUCH and "" or ", RightShift = menu"))
  else
    notify("Undying Hero AI", "Menu couldn't load, so the on-screen buttons are the menu. (" .. tostring(State.windUIError) .. ")")
  end
end

local mainOk, mainErr = pcall(main)
if not mainOk then
  local ex = "unknown executor"
  pcall(function() if type(identifyexecutor) == "function" then ex = tostring((identifyexecutor())) end end)
  Boot.report = "Undying Hero AI v" .. Brain.VERSION .. " could not start\nexecutor: " .. ex
    .. "\nstep: " .. tostring(Boot.stage) .. "\nerror: " .. tostring(mainErr)
    .. "\nsteps: " .. table.concat(Boot.log, " > ")
  warn("[UndyingHeroAI] " .. Boot.report)
  if type(Boot.cleanup) == "function" then pcall(Boot.cleanup) end
  bootBox("Undying Hero AI could not start.\nStep: " .. tostring(Boot.stage) .. "\nError: " .. tostring(mainErr)
    .. "\n\nTap Copy error and send it to whoever gave you the script.", true)
end

-- END OF UndyingHeroAI.lua  (if your copy doesn't end with this line, it was cut off: copy it again)
