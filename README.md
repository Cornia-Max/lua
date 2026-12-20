# Undying Hero AI

A Lua AI that plays the Undying Hero character in The Strongest Battlegrounds (Roblox), plus a 3D test arena where the same Lua brain fights waves of bots.

Everything that runs in Roblox is one file: **`UndyingHeroAI.lua`**.

> **Use it in a private server with people who agreed to fight it.** Running third-party scripts breaks Roblox's Terms of Use and can get the account banned. The script has no anti-cheat bypass, and that risk is yours.

## Running it

Join a TSB server, pick Undying Hero, then run this in your executor (Delta included):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Cornia-Max/lua/refs/heads/claude/peaceful-heisenberg-0856ys/UndyingHeroAI.lua"))()
```

The one-line loader only works while this GitHub repository is public. If it gives an error such as `attempt to call a nil value`, the download failed: paste the file instead.

Or paste the whole of `UndyingHeroAI.lua` into the executor. The one-line version is easier on a phone, where pasting a 3,700-line file can get cut off. The file's last line is a comment that starts with `-- END OF UndyingHeroAI.lua`. If your pasted copy doesn't end with that line, it was cut off and won't run.

While it starts, a small box at the top of the screen shows each step. Then:

- **On every device,** a small panel of buttons appears on the left: **AI**, **FIGHT MODE**, **FRIEND MY TARGET**, **TARGET** and **OPEN / CLOSE MENU**. Drag it by its title, and press `-` to fold it to one line. You can hide it in **Main → On-screen buttons**.
- **PC:** the WindUI window also opens. `RightShift` shows or hides it. On a phone, use the panel's menu button.
- **If WindUI can't be downloaded** (it tries two sources), the button panel becomes the whole menu. It adds camera lock, a player picker, and add or remove friend.
- **If anything fails during start-up,** a red box says which step failed and why. Press **Copy error** and send the text to whoever is helping you. Once it's running, **Debug → Copy diagnostics** gives the same kind of report.

To skip WindUI completely and use only the button panel, run `getgenv().UndyingHeroAI_NoWindUI = true` before the script.

## What it does

- **Controls the character.** Camera, movement, dash (Q), block (F), M1, moves 1 to 4 and Awakening (G). It presses keys through `VirtualInputManager`, the same way a player does.
- **Detects nearby players and NPCs.** It reads their position, velocity, HP, animations and block/ragdoll state.
- **Has a fight mode.** It locks the camera onto a target and fights it. With fight mode off, it only defends.
- **WindUI window** with an on/off switch. `RightShift` shows or hides the window, `P` switches the AI on or off, and `K` switches fight mode. All three keys can be rebound. A small on-screen button panel does the same with taps, for phones.
- **Friends list.** Players you mark as friends are never targeted, never locked onto, and never hit by accident (see below).

## Friends

Open the **Friends** tab in the WindUI window. (Without WindUI, use the panel's **PLAYER** button to pick someone, then **ADD PLAYER AS FRIEND**.)

- **Player** dropdown, then **Add as friend** or **Remove from friends**.
- **Friend my current target**, or press `L`: marks whoever the AI is locked onto right now. It drops them and moves to the next enemy.
- **Never attack friends**: the master switch. Turn it off and friends are treated like everyone else; the list is kept.
- **My Roblox friends count as friends**: also protects everyone on your Roblox friends list.
- **Clear all friends** empties the list.

A friend is never a target or a threat. If a friend stands next to the enemy, the AI holds any M1, move or Awakening that would hit them too, and attacks once the friend is clear. The list is saved to `UndyingHeroAI_friends.json` in the executor's workspace, when the executor supports `writefile`, so it comes back next time. From another script, use `getgenv().UndyingHeroAI.SetFriend("Name", true)`.

## How it decides

The file has two sections:

- **Section 1, the brain.** Pure Lua between the `--@@BRAIN_BEGIN` and `--@@BRAIN_END` markers. It runs in Luau, Lua 5.1 and Lua 5.3.
- **Section 2, the Roblox runtime.** It builds a snapshot of the world (you, every foe and projectiles) about 30 times a second. Then it calls `brain:update(snapshot, dt)` and turns the returned intent into camera, movement and key presses.

The brain is a state machine: `SEEK → APPROACH → PRESSURE / COMBO / PUNISH / BAIT / KITE`, with `BLOCK`, `COUNTER`, `EVADE`, `BREAKOUT`, `GUARDBREAK`, `RECOVER` and `AWAKEN` as interrupts. The WindUI status line and the arena HUD both show the current state with a one-line reason, such as "their swing lands first: guard, then punish".

- **Ping-compensated hit prediction.** It aims where the enemy's hitbox will be when the move lands, not where it is now. The lead time is live ping + move windup + projectile travel. The position comes from enemy velocity and acceleration, with separate models for dashes (exponential decay) and for ragdolled or stunned targets, and is capped at a plausible top speed. Projectile shots solve for the intercept point. It also tracks how uncertain that estimate is (σ, in studs).
- **Local enemy model.** It reads enemy animations to track each enemy's evasive (about 20 s), counter and dash cooldowns on its own clock. It learns real cooldowns from observed reuse.
- **When to do what:**
  - Bait a counter when the enemy has one ready.
  - Hold block when an attack is coming.
  - Dump a full combo route (M1 ×3 → Grave Maker → dash → M1 ×3 → Point Blank) when the enemy's evasive is on cooldown.
- **Combo routes check cooldowns.** If a route's skill is on cooldown it falls back to a shorter route instead of stalling. A route stops as soon as the target blocks.

## Experimental systems

Each one has a switch in the Experimental tab.

| System | What it does |
|---|---|
| Ping-compensated prediction | The aim model described above, including the uncertainty estimate |
| Hit-probability gate | Holds long-cooldown moves until P(hit) is high enough |
| Local cooldown tracking | Times each enemy's evasive, counter and dash from their animations |
| Rhythm anticipation | Learns each enemy's attack timing and action patterns, then guards just before the swing |
| Tactic learning | A UCB1 bandit picks rush, bait, zone or counterfish separately for each enemy type |
| Danger-field movement | Plans paths that stay out of predicted hit zones and projectile lanes |
| Wall-combo routing | Moves so that knockback pins the enemy against a wall |
| Time-to-kill targeting | Picks the target it can finish fastest, weighted by who is actually attacking it |
| Meat-shield positioning | In free-for-all fights, keeps its target between itself and the other attackers |
| Undying insurance | Holds Awakening while healthy so the death-awakening revive is ready at low HP |
| Trade check | Never starts an M1 into an enemy swing that will land first |
| Move confirmation | Watches its own animations and refunds key presses the game ignored, so it doesn't wait on a move that never happened |
| Director camera | Cinematic side-on framing for recording |

## Teaching it TSB's animations

Out of the box, the runtime guesses what an enemy is doing from animation priority, length and speed. To make it read moves exactly:

1. In the Debug tab, turn on **Animation logger**.
2. Fight a few rounds.
3. Use **Copy logged animation ids**.
4. Add the ids to the `AnimDB` table in the script, for example:

```lua
["rbxassetid://123"] = { action = "counter", kind = "melee", range = 6 }
```

## Test arena

`arena/index.html` is a 3D battlegrounds-style arena, built with three.js. It runs the brain section of `UndyingHeroAI.lua` unchanged, inside Fengari (a Lua 5.3 VM written in JavaScript).

The bots are original types with genre powers:

- Heavy Fist
- Pyro Cyborg
- Shadow Ninja
- Mind Bender
- Blade Saint
- Iron Monk
- Arena Champion (the boss)

Their powers include projectiles, beams, counters, grabs, gravity wells and ultimates. Hits can damage other bots too, so bot attacks hurt each other as well as the AI.

```bash
npm install
npm run build                            # copy the brain section into arena/brain_src.js
cd arena && python3 -m http.server 8000  # then open http://localhost:8000
```

**Modes:**

- **Gauntlet:** 5 waves, 19 bots on Normal.
- **Chaos:** every bot at once.
- **Duel:** you fight the AI with keyboard and mouse.

**Controls:**

- The Controls window is the WindUI-style panel. It has the same toggles as in Roblox, plus difficulty, seed, simulated ping (0 to 300 ms), speed and camera.
- The HUD shows:
  - the keys the AI is pressing
  - its state and the reason for it
  - its ping lead and the target model (P(hit), P(attack), and the enemy's evasive, counter and dash cooldowns)
  - a minimap and a kill feed
- **Hotkeys:** `C` camera, `P` pause, `H` HUD, `R` restart, `N` next seed, `[` and `]` speed, `K` or `RightShift` Controls window.
- **URL options:** `?seed=7919&diff=hard&mode=chaos&latency=150&cam=cine&hud=0`

A seed replays exactly the same way every time in the same engine. A browser run and a Node run of the same seed can drift apart late in a long match. For example, on seed 7919 both runs agree for the first four minutes; then the browser's AI wins at 5:25 instead of 5:02.

Stills from the recorded preview are in `preview/`. The video itself is left out of git because of its size. To film your own footage, press `H` to hide the HUD, or open the page with `?hud=0`, and screen-record.

## Tests

```bash
npm test
```

This runs:

- the brain spec in Luau
- three Roblox runs against mocks:
  - a normal start on PC
  - a phone where WindUI can't be downloaded and the game's own controls fight the AI's movement
  - a start-up that breaks halfway, to check the error box and the clean-up
- the headless gauntlet

Latest results, at 90 ms simulated ping:

| Check | Result |
|---|---|
| Brain spec (Luau) | 108 passed, 0 failed |
| Roblox run: normal start on PC | 83 passed, 0 failed |
| Roblox run: phone, no WindUI, controls fighting back | 43 passed, 0 failed |
| Roblox run: start-up breaks halfway | 13 passed, 0 failed |
| Normal gauntlet, 12 seeds (the test requires all wins) | 12 of 12 won; 32 of 32 in longer runs |
| Hard gauntlet (full-strength bots plus a 3-bot boss squad) | about 20 of 32 won |
| Brain cost | about 0.5 ms per update in Fengari |
| Prediction A/B at 150 ms ping, 16 seeds | Bullets hit 78% with prediction on vs 76% off; skills 50.5% vs 47.6% |

The prediction gain is real but small, because the arena's bots move predictably. The arena is a test bed and not the real game: TSB's hitboxes, animation ids and timings differ, so tune the AnimDB and the cooldowns in `Brain.KITS` against the real game.

## Files

| Path | What it is |
|---|---|
| `UndyingHeroAI.lua` | The whole Roblox script (brain + runtime + WindUI) |
| `arena/index.html` | 3D arena, HUD and Controls window |
| `arena/core.js` | Deterministic sim: physics, kits, bot AI, waves, simulated latency |
| `arena/lua_bridge.js` | Runs the brain in Fengari and passes snapshots and intents between JavaScript and Lua |
| `arena/brain_src.js` | Generated by `npm run build` from the brain section |
| `tests/` | Luau brain spec, Roblox mocks, headless gauntlet |
