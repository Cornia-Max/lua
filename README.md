# Undying Hero AI

A Lua AI that plays The Strongest Battlegrounds (Roblox), plus a 3D test arena where the same Lua brain fights waves of bots. It started as an Undying Hero AI, which is why the script keeps that name, but it now plays every character.

Everything that runs in Roblox is one file: **`UndyingHeroAI.lua`**.

> **Use it in a private server with people who agreed to fight it.** Running third-party scripts breaks Roblox's Terms of Use and can get the account banned. The script has no anti-cheat bypass, and that risk is yours.

## Running it

Join a TSB server, pick any character, then run this in your executor (Delta included):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Cornia-Max/lua/refs/heads/claude/peaceful-heisenberg-0856ys/UndyingHeroAI.lua"))()
```

The one-line loader only works while this GitHub repository is public. If it gives an error such as `attempt to call a nil value`, the download failed: paste the file instead.

Or paste the whole of `UndyingHeroAI.lua` into the executor. The one-line version is easier on a phone, where pasting a 5,000-line file can get cut off. The file's last line is a comment that starts with `-- END OF UndyingHeroAI.lua`. If your pasted copy doesn't end with that line, it was cut off and won't run.

While it starts, a small box at the top of the screen shows each step. Then:

- **On every device,** a small panel of buttons appears on the left: **AI**, **FIGHT MODE**, **PUNCH TRAP**, **FRIEND MY TARGET**, **TARGET** and **OPEN / CLOSE MENU**. Drag it by its title, and press `-` to fold it to one line. You can hide it in **Main → On-screen buttons**.
- **PC:** the WindUI window also opens. `RightShift` shows or hides it. On a phone, use the panel's menu button.
- **If WindUI can't be downloaded** (it tries two sources), the button panel becomes the whole menu. It adds camera lock, a player picker, and add or remove friend.
- **If anything fails during start-up,** a red box says which step failed and why. Press **Copy error** and send the text to whoever is helping you. Once it's running, **Debug → Copy diagnostics** gives the same kind of report.

To skip WindUI completely and use only the button panel, run `getgenv().UndyingHeroAI_NoWindUI = true` before the script.

## What it does

- **Controls the character.** Camera, movement, dash (Q), block (F), M1, moves 1 to 4 and Awakening (G). It presses keys through `VirtualInputManager`, the same way a player does.
- **Detects nearby players and NPCs.** It reads their position, velocity, HP, animations and block/ragdoll state.
- **Has a fight mode.** It locks the camera onto a target and fights it. With fight mode off, it only defends.
- **WindUI window** with an on/off switch. `RightShift` shows or hides the window, `P` switches the AI on or off, `K` switches fight mode, `T` switches punch trap mode and `J` locks onto a player. The keys can be rebound. A small on-screen button panel does the same with taps, for phones.
- **Friends list.** Players you mark as friends are never targeted, never locked onto, and never hit by accident (see below).
- **Knows every character.** It reads your character from the move tools in your backpack, and switches its move list when you change character or awaken. To force a character, use **Main → Character** or the panel's **CHAR** button (it cycles through all 13, then back to Auto).
- **Knows the enemy's character too.** It reads the game's own name for their character, so it knows who has a counter (and which counters bounce projectiles back), what each of their moves reaches, and when they awaken. It keeps away from an awakened enemy.

## The training is backed up

Up to 3.5.6 the Main tab had a **Forget all training** button: one tap, no question asked, right under the save buttons. Pressed by accident, it wiped everything the AI had learned, for good. From 3.5.7:

- **That button is gone.** Nothing in the menu deletes the training. (`Training.forget()` is still there from the console.)
- **A backup is kept.** Every start, the training file is copied to `UndyingHeroAI_training_backup.json`, never a smaller one over a bigger one.
- **It restores itself.** If the training file is missing, cannot be read (a write cut short when the game closed), or holds much less than the backup, the backup is loaded instead and a notice says so.
- **The two buttons left that clear anything** (this session's enemy models, the friends list) need two taps within three seconds and ignore the AI's own clicks.

Training that was wiped before 3.5.7 cannot be brought back: there was no backup then.

## The weights on your device

The script keeps its training in `UndyingHeroAI_training.json`, one long line it loads on the next run. From 3.5.4 it also writes **`UndyingHeroAI_weights.txt`**, made to be read:

- the network's shape and each layer's range
- every weight, one line per neuron
- each player it knows: their rating, how often they guard, slip and land, and whether they dash in
- which of its moves landed on each player

It is written with every save (at most once a minute), when you tap **LOGGED**, and from **Main → Save the weights where I can read them**.

Both files are in the executor's workspace folder on the device. For Delta that is usually the `Delta` folder in the phone's storage, then `Workspace`. Open it with any file manager.

## The menu's X

In WindUI the X on the window's top bar destroys the window for good, with every menu control. From 3.5.1 the X only hides the window, like the `-` beside it. The **OPEN / CLOSE MENU** button on the panel, `RightShift`, or WindUI's own open button brings it back.

## Taking control back

Press any of `W`, `A`, `S`, `D` or `Space` and the AI lets go straight away: you move, and it stops pressing keys. Press `P`, or tap the **AI** button, to hand it back. On a phone, tap **AI** to switch it off and on.

## How it fights

These are the TSB techniques it uses, from research on the wiki and the community. Each one has a switch in the **Combat** tab.

- **Walks straight in and punches.** Inside 12 studs it goes straight at its target: no strafing and no waiting at a distance. Within punching range it throws M1s instead of a slow move, and it never starts a slow move at someone about to arrive in punching range.
- **Forward dash into a combo.** Forward dash from 8 to 20 studs to close in, with a curve from the side. The dash hits on contact, so when it lands the AI goes straight into three punches and then a move from the hotbar.
- **Other dashes.** Side dash out of projectiles, grabs and incoming forward dashes. Armored back dash out of ultimates. Forward and back dash share a 5 s cooldown; side dash is 2 s.
- **Reads forward dashes.** Someone dashing at it from up to 20 studs: it side dashes out of the line, or blocks if the side dash is spent.
- **Blocks toward the danger.** Block only covers the front, so it turns to face the thrown object or the person swinging, even when that isn't its target. A swing from behind by someone else is side-dashed instead, so its back never faces the target.
- **Reads downslams.** They jump at its guard in the middle of their string: a downslam goes through block, so it counters or side dashes.
- **Thrown objects.** Trash cans and other loose parts flying at it are dodged like projectiles.
- **Effects on the ground.** Tornadoes, whirlpools and pulls are found in the `Thrown` folder and among anything added to the map after the script started, as single parts or whole models. An effect is judged by its name, or by being tall and moving, spinning or throwing particles. Craters and rubble are ignored, and so are the AI's own effects. It walks round them, leaves at once when one lands on it (with a dash if one is up), and ragdoll-cancels when knocked down inside one.
- **Breaks out of combos.** Evasive (ragdoll cancel: side + Q) as soon as it's knocked down near an enemy. A press that didn't take is tried once more.
- **True downslams.** M1, M1, then the 3rd M1 with a jump on it, then the slam (the 4th M1, in the air). The slam lands before the 3rd hit's stun ends, so they can't ragdoll cancel it. It goes through block, so it is also the guard break.
- **Counters.**
  - Theirs: it never hits into a counter stance, and a string in progress stops. When someone whose character has a counter ready starts something while standing still, it treats that as a possible stance for 1.2 s: guard up, hands off, shots from range if it has any.
  - Its own: thrown only while their swing is still winding up and in reach. Never at a swing that already landed, and never at their stance.
- **Never stands next to someone doing nothing.** In punching range with nothing to do for a quarter second, it punches. With its string on cooldown it keeps the guard up. It baits a counter for at most 1.2 s.
- **M1 watchdog.** If 8 punches in a row show no punch on your character (one of the known M1 animations, or the game's own punching marker), the click isn't reaching the game, so it switches the M1 method and tells you. From 3.5 only a real punch counts as proof: before, a hit reaction on you or your own dash was taken for one, so a dead method was kept. Picking a method yourself in the Debug tab turns this off.
- **Doesn't get sandwiched.** Two on one, when the second attacker comes from the side or behind, it backs out until both are in front. Someone only standing near (a friend filming) doesn't count.
- **Respects ultimates.** It keeps away from awakened enemies until the awakening runs out, or awakens too.

Side-dash jukes and the old keep-distance tactics are switches, off by default.

## How it fights now (3.5)

Version 3.5 came out of two things: a code review of the whole script, which confirmed about 45 faults, and a run of live fights reported by the person using it. This section describes the result. The older sections below still describe the parts that did not change.

**It knows who it is fighting.** TSB marks every character with the game's own short name for it (the `Character` attribute: `Bald`, `Hunter`, `Zombie`, `Batter`, `Blade`, `Esper` and so on). Up to 3.4 the AI did not know those names, and other players' move tools are not sent to your device, so it never recognised anyone it fought. Now the label over its head says `vs Hero Hunter`, and it knows their counter, how far each of their moves reaches and whether a guard stops it.

**No script.** Up close, every moment is a choice between the next punch and each move that is ready. It takes the one worth most:

> chance it lands × the damage it does × its record on this player

- **Chance.** While they are stunned by one of its hits, a move that comes out before that stun ends lands for sure. One that comes out later only lands if they let it, and how often this player guards or slips sets that chance.
- **Damage.** Each move's damage, startup and what it leaves the target in come from the TSB wiki (`Brain.MOVE_DATA`, 100 moves). Numbers the wiki does not give are marked as estimates in the file.
- **One step ahead.** Grave Maker leaves them beside it for Point Blank, so Grave Maker comes first; Point Blank first would fling them away.
- **Record.** A move that missed on a player counts for half the next time. That record is saved with the training.

**The way in is a forward dash,** thrown from 7 to 18 studs. The dash lands the first hit, two punches follow, then the move. It does not dash into a raised guard or a counter stance it can see. Knocked away, it walks up and dashes in again.

**Every hit is checked.** Their health has to drop.
- At most three punches go out with nothing confirmed.
- The fourth punch of a string, which stuns whoever throws it at nothing, is never thrown unconfirmed.
- After that it probes one punch at a time.
- No move, dash or jump follows a punch that did not land.
- It measures how long a punch takes from the press to their health dropping, and uses that for the next verdict.

**No jump strings by default.** The downslam and the mini uppercut need a jump timed to a punch, and that timing did not hold up in the live game. **Combat → Jump strings (downslam)** brings them back.

**No bait.** It no longer backs off a player because their character has a counter. A counter stance it actually sees (the game's marker, or the animation by its id) is not punched into.

**Dodge first.** The first swing of their string is side-dashed, to the side with room and away from a wall, and then punished. With no side dash ready it guards.

**Their forward dash (3.5.1).** It reads a dash from 26 studs out, at any speed over 30 studs a second straight at it (a run is 16 to 25), and side-dashes it, or guards when no side dash is ready. A dash started from close cannot be reacted to in time, so it also remembers who dashes in, and saves that. Against such a player, with their dash up and its own on cooldown, it walks in behind its guard: a guard stops a forward dash and leaves them stuck in front of it. Its own dash in arcs from the side when thrown from 11 studs or more.

**Leaping moves (3.5.2).** Someone in the air and coming at it is doing a leaping move: a slam, a dive or a jumping grab, such as Brutal Demon's Grand Slam, Monster Form's Doom Dive, Martial Artist's Whirlwind Drop and Head First, or Destructive Cyborg's Jet Dive. Faster than any run, it is read as one whoever they play; slower, when their character has such a move ready. It side-dashes out from under it. With no side dash it guards, unless that character's leap is one a guard does not stop: then it back-dashes or gets out on foot.

**Dodge, not guard (3.5.3).** It guards only what is actually thrown at it, and only when no dash is ready. The guard while its own string cools down and the guarded walk-in of 3.5.1 are off by default, because it stood behind its guard far too much. A forward dash seen from any distance, and a swing that would land before its own, are side-dashed.

**Blasts from any side (3.5.3).** TSB moves many blasts by script, with no physics speed, and those were never seen as flying things. Their speed is now worked out from how far they moved between two looks. Something that appears right in front of a player who faces it from range is taken for their shot at once. It dashes out of the path: sideways, or forward or back when the path crosses its own.

**The counter (3.5.3).**
- It is thrown only when the stance can be up before their hit lands (their punch's startup against its ping and press delay).
- While guarding a string, it is thrown just before their next punch is due.
- A player who punished its counter is not countered again for 30 seconds.

**Out of a combo (3.5.3).** Stunned in their string, it takes the opening when they leave the ground (a jump for a slam or an uppercut) or pause: the counter if it is ready, else a side dash.

**Their ping (3.5.3).** The game shows every player's ping. A move that arrives sooner than they can see and answer it counts as likely to land. The ping is on the label and in the thinking view.

**What stands around (3.5.3).** Sixteen rays, twice a second, find trees, walls and rocks. It walks round one that is in its way. The thinking view draws them in grey, the effects on the ground in purple, and for each player what they are doing, who they play and how high they are.

**Rewards (3.5.6).** Damage it deals adds to its reward, point for point. Health it loses takes from it. A win adds 25 and a loss takes 25. The total is on the label and is saved.

Every choice is then judged by what it earned or cost:

- a move, by whether it landed
- an answer to their attack (dodge, guard or counter), by the health it cost in the moment after
- a dash in, by whether it was hit on the way

Against each player, the answer that keeps costing health gives way to the one that does not. Three dashes in a row that cost health make it walk in for a while.

**It learns what hits it (3.5.5).** Every time its health drops, the animation the attacker started just before is written down under its id:

- how far away they were when it began
- how long it took to land
- how much it took off
- whether it came through the guard, or from the air

The next time anyone starts that animation, it is an attack with that reach and timing, guarded or dodged as what it is, even though the script has no name for it. An animation seen many times that only ever hit once is left alone. The label says what the last hit was and how it got through: from behind, through the guard, in their combo, while it was attacking, or in the open. The attack book is saved with the training and listed in `UndyingHeroAI_weights.txt`.

**It reads their character.** An animation it cannot name is read as one of that character's moves when all of this holds: the character is known, they are free, they are looking at it, and they stand inside the reach of a move of theirs that is not cooling down. It picks the most dangerous move that fits and answers it as that move: a guard, or a dash when a guard does not stop it.

**Knocked down.**
- The ragdoll cancel goes to the side with room.
- For half a second after standing up nothing can stun it (TSB's get-up immunity), so it punches through their punches.
- Put down twice in ten seconds, it side dashes out instead and comes back with the dash.
- Up to 3.4, a move it was thrown out of kept it "busy" for the rest of that move's animation after it stood up. That is fixed.

**The field.** Anyone walking or dashing up on its back while it fights is treated as an enemy and stepped out of, so that both are in front. Someone only standing by is left alone. Pinned to a wall with their hits landing, it gets out along the wall first.

**Hurt** (under 35% health): the character's space move pushes them off, and it only goes in on an opening. For Undying Hero that move is Blast Breaker, used up close and never from across the map.

**It rates every player** as weak, average or strong, from how much of its offense they guard or slip and how much of theirs lands. The rating is on the label and is saved. Someone who rarely guards or slips is hit with the slower, harder moves; a strong defender is not trusted to stand still for them.

**What it still cannot know.** TSB publishes almost no frame data, so stun lengths and startups are estimates. They are corrected only by what it measures and by each move's record.

### Fighting styles

Every character has a style in `Brain.STYLES`, researched again for 3.5 from the TSB wiki and community guides. A style is a set of leanings, not a script. It holds:

- the strings its choices lean towards, and how many punches come before a move
- the moves that go through a guard
- the moves worth throwing on the way in, each with the distances it lands at
- the move that makes room when it is hurt
- the crowd move
- how the awakening is played

No style contains a jump. Three of the thirteen:

| Character | How it is played |
|---|---|
| Undying Hero | Dash in, two punches, Grave Maker, Point Blank on the launched body. Blast Breaker only up close. Awakened: Stay Put's long stun into Devastation point-blank. |
| The Strongest Hero | Two punches, Consecutive Punches, one more punch, Normal Punch. Shove and Uppercut through a guard. |
| Hero Hunter | Three punches, Flowing Water, Hunter's Grasp on the downed body, dash back in for Lethal Whirlwind Stream. |

**Combat → Free choice** off brings back fixed strings (the style's own). Every step is still hit-checked, and a string that failed once on a player is not tried on them again for a while.

### What the code review found

Three independent reviews read the brain and the Roblox half line by line and wrote a repro for almost every fault. The ones that mattered most in a fight:

| Fault | What it did in a fight | Fix |
|---|---|---|
| The hit check added in 3.4 never held a punch | It still threw whole strings at nothing; a dropped combo restarted in the same frame | Every punch and move now waits on real verdicts (see above) |
| Enemy characters were never recognised | It did not know their counter, their reach or their moves | The game's own character names are mapped |
| An awakening was guessed from particle effects | A player in the middle of a fight looked awakened, and it kept away from them | Only the game's own `Ulted` flag counts; the guess is off by default |
| A move it was knocked out of kept it "busy" | It stood there after getting up | The lock is cleared on a knockdown or a stun |
| A move the game refused was treated as thrown | It stood in EXECUTE or GUARDBREAK pressing nothing | A refused press falls through to the next option |
| A route timed out during its own move's animation | Any string with a long move ended at that move | The timer waits for the animation |
| An onlooker's unknown animation made them an attacker | It dropped its combo and backed off for four seconds | A guess that is ignored is no longer booked as a swing |
| One jump went out as 4 to 8 jump presses | Jumps came out wrong | One press per jump |
| Decisions ran at half the configured rate | 30 a second where the menu said 60 | The timing carries its remainder |
| The speed governor stepped down on any phone under 38 fps and never came back | Learning off and slow scans for the rest of the session | It follows the script's own cost, not the game's frame rate |
| The M1 watchdog took a hit reaction for a punch | A punch method that did nothing was kept | Only a real punch counts as proof |
| An ignored awakening press was believed for 50 seconds | It planned with the awakened moves while the keys fired base moves | Believed for 1.5 s, then only on evidence |
| The AI was almost never told it was stunned | It threw punches and moves into its own hitstun | Stun is read from being hit while rooted |
| A player joining or leaving wiped the target lock | The lock was lost, or moved to someone else | A refreshed list no longer fires the picker |

## Speed on a phone, and what beats its techniques

New in 3.3.

**Speed governor.** The script measures the game's frame rate and how long it takes itself per frame, and moves between four load levels. The fighting logic is the same on every level; lower levels decide a little less often and learn a little less per frame.

| Level | Decisions a second | Learning steps a frame | Notes |
|---|---|---|---|
| full | 60 | 2 | A PC starts here |
| phone | 45 | 1 | A phone starts here |
| light | 30 | 1 | Scans for effects 5 times a second |
| minimum | 20 | 0 | Learning paused; it keeps what it knows |

It steps down when the game drops under about 38 fps or the script takes more than about a sixth of a frame, and steps back up after 12 smooth seconds. **Main → Speed** shows the mode, the frame rate and the script's cost; **Automatic speed** and **Speed mode** let you take over. I couldn't test on a Galaxy A15 itself, so the thresholds are a starting point.

**What beats its techniques**, from research on the TSB wiki, and the answers added:

| Its technique | What beats it | What it does now |
|---|---|---|
| Punch string | A 4th punch that misses or lands on a guard stuns the one who threw it | With three thrown and the target slipping out of reach, it lets the string go |
| Forward-dash opener | A guard stops it, a counter catches it | No dash opener into a raised guard, a counter stance or a ready counter |
| Its counter | Some moves can't be countered: Crushing Pull, Windstorm Fury, Weboom, Collateral Ruin | It keeps its counter for something else |
| Punching on | Moves with armor or invincibility (28 more names marked from the wiki) | It stops the string and guards, or stays out of reach, when it recognises the move |
| Blocking | Unblockable moves, grabs, a downslam, hits from behind | Already handled: dashes out, reads the downslam, turns to the danger |

Limits: armored and uncounterable moves are only acted on when the script recognises the move, by one of the animation ids it knows or by the animation's name. Most awakened moves have no known id. Burst isn't used: the game's Arsenal Update removed it for now.

## The phone-sized network

New in 3.2. The network grew from 681 weights to 20,420, and gained the things a bigger model is good for, in a form a phone can run.

| Ability | How it is done here |
|---|---|
| Memory over time | It is fed the last eight looks at a player, about 1.6 seconds of what they did, so it learns sequences such as "a guard follows their punch" |
| Modelling each opponent | Every player name gets a fingerprint of eight numbers that is learned along with the network, so one network behaves differently for different people. Saved in the training file |
| Awareness of several players | Four inputs describe the crowd: how many others are close, how near the nearest is, whether anyone is behind, how many are hostile |
| What it predicts | For the next 0.4 seconds: will they attack, guard, dash, counter. The guesses feed the simulated exchanges and show in the thinking view |

Kept cheap on a phone:

- one player is looked at per update, each at most five times a second;
- at most two learning steps per update, however many players are around;
- weights are saved to four decimals, so the training file stays small.

In the test, a player who always guards right after punching is learned: after watching them, the network expects the guard, and its attack guesses are right about 90% of the time. The cost there is about 0.2 ms per update on the test machine; a phone is slower, and I haven't measured one.

**Why not 100 million weights.** This script stores each number in 16 bytes, so 100 million weights is about 1.6 GB, more than Roblox gets on a phone. One pass through that many takes about a second on a phone, and the AI has to decide 60 times a second. A model that size also needs millions of examples; a fight gives a few per second. 20,000 weights is what fits.

**Armor.** A move with armor or invincibility that it recognises is no longer punched into: it stops its string and guards the move, or stays out of its reach. Switch: **Combat → Don't punch into armor**.

## Punching when near, and the neural network

New in 3.1.

**It punches when it is near.** Version 3.0 made it stand behind its guard next to people. Two things did that: its simulated plan "let them swing first", and guarding animations it could only guess at. In the real game both are now off, and so is guarding on a predicted rhythm. It guards what it recognises: a punch or a move known by its animation id, and the game's own punch marker. A guard doesn't stop everything anyway; a grab or an unblockable move such as Normal Punch goes through it, and those it dashes out of. Each of the three can be switched back on in the **Combat** tab.

**A real neural network that learns while you play.** It is a multilayer perceptron written in plain Lua, trained by backpropagation one sample at a time. In 3.1 it had 681 weights; see **The phone-sized network** above for the current one.

- Five times a second, for each player within 14 studs, it takes ten numbers: distance, closing speed, whether they face the AI, their speed, time since their last attack, how often they attack, whether they are guarding, whether they are stunned, whether the AI just hit them, and whether the AI is punching.
- 0.4 seconds later it knows the answer (did they start an attack?) and takes one learning step.
- Once it is right at least 70% of the time, its guess feeds the simulated exchanges (how likely they are to swing first) and shows in the thinking view. I first let it decide when to drop the guard; that cost a fight in the arena, so it no longer does.
- It is saved with the training and loaded on the next run.

In the test where a player punches whenever they are close, it predicts their attacks correctly more than 70% of the time after watching them.

About the size: you asked for 120 billion parameters. A network that size needs hundreds of gigabytes of memory and data-centre hardware. A script running inside Roblox on a phone can afford a few hundred weights per frame, so that is what this is.

**What it has logged.** Tap **LOGGED** on the panel, or look at **Main → What it has logged**:

- looks at players' positions and movement;
- hits it watched players land, and its own confirmed hits;
- players in its training, and losses it learned from;
- exchanges simulated;
- the network's samples, learning steps and how often it is right.

**Main → Live learning** switches the learning off and on. Off, it keeps what it knows and stops changing.

## The thinking space, simulations and saved training

New in 3.0.

**Simulation 1: the thinking space.** The AI keeps everyone on the field in its head: where they are, which way they face, how fast they move, where it expects them in half a second, what they're doing, and whether it thinks their dash, evasive and counter are up. Press **WATCH IT THINK** on the panel, or switch on **Main → Thinking view**, to see it:

- a top-down map with a dot per player: green is the AI, red its target, orange anyone attacking it, grey the rest;
- a short line for the way each one faces, and a pale dot where it expects them next;
- underneath, the plan it chose and what it knows about its target.

**Simulation 2: playing the exchange out first.** Before it commits up close, it plays the next exchange against that player 900 times: 300 for each of three plans.

| Plan | When it wins the simulations |
|---|---|
| Punch first | Its punches have been landing on them, or little is known about them yet |
| Break their guard | They guard most of its punches |
| Let them swing, then punish | They swing first a lot, more so when its own counter is ready |

The simulations use that player's profile: how often they guard, how often they swing first, how often they counter. The label shows the result, for example `900 simulated: break their guard`.

**The plan is shown, not acted on (since 3.3).** I tested it: on the Hard arena, letting the plan change how the AI opens won 8 of 12, and the same build with the planner only watching won 12 of 12. The model of an exchange is too simple to beat the tested logic, so by default it now only informs the display. **Combat → Act on the simulated plan** turns it on if you want to try it.

**Training.** One profile per player name:

- what they do: swings, guards, counters, dashes;
- hits they land and take on anyone it can see, so it also learns from fights it is only watching;
- how its own punches fared against them: landed, or did nothing;
- who beat whom. Losing to someone makes it more careful with them (their hits count for more in the simulations); beating them, less.

It is saved to `UndyingHeroAI_training.json` after every win or loss and every 30 seconds, and loaded on the next run, so it doesn't start from nothing. That needs an executor that can write files; without one the training lasts for the run. **Main → Save training now** saves it at once. Nothing in the menu deletes it, and a backup copy is kept (see *The training is backed up*).

What this is not: a copy of the game's physics. The thinking space is the AI's own tracking plus a half-second prediction, drawn from above. The simulated exchanges are a simple model of who does what first, not a replay of the game. I haven't been able to check any of it in the live game.

## Thinking, aiming and learning

New in 2.7, for moves that missed a moving target or came out too late.

- **Aim.** Every punch and move is sent with an aim point, the way the game's own client sends the mouse point. The AI's aim point is where the target will be when the move lands, worked out from their speed and turning, your ping, and the move's windup and travel time. Before 2.7 its messages carried no aim point at all.
- **Thinking before a move.** In a combo, each move the step allows is weighed: its chance to land at that spot, and what landing it is worth (a finisher more, a guard break into a guard more, a long animation less). It throws the best one. If even the best is unlikely to land on a moving target, it throws none and keeps punching. The label shows it, for example `thinks: Shove 82%, Normal Punch 41% -> Shove`.
- **Learning the opponent.** Every combo is scored by the health it took off that player. Once it has tried its strings on them, it mostly uses the one that works on them, and still tries the others now and then in case they adapt. The scores last for the session.
- **Knowing what they are.** From the character they play, it knows whether they are a zoner (it dashes in at once), a guard breaker (it doesn't sit behind its guard) or have a counter (it opens with a grab or a shot).
- **Faster decisions.** It now decides 60 times a second (was 40).

Limits: the chance to land is an estimate from how the target has been moving, so a sudden change of direction still beats it. Whether the game uses the aim point for every move isn't something I could check in the live game.

## Reading the real game

The script doesn't know TSB's animation ids, so most of what an enemy does arrives as a guess: "something short started" or "something long started". Until version 2.3 every guess was taken as an attack. That is why it circled and didn't punch: it guarded their hit reactions, was pushed out of reach while they flinched, and three of its four tactics waited 6 to 14 studs out.

Each animation is now sorted:

| What it sees | What it is | What the AI does |
|---|---|---|
| It starts as our punch lands and their health drops | A hit reaction | Keeps the string going: they're in hitstun |
| It starts out of reach and they aren't closing in | A whiff | Waits just outside for the hit to pass, then walks in on the recovery |
| It starts in reach | A real swing | Guards the windup and the hit only; the rest of the animation is recovery and gets punished |
| The 4th swing in a row | The finisher of a string | Punishes right after its hit |
| Two punches in reach take no health | They're blocking | Stops feeding the guard and breaks it (downslam, grab, dash round the back) |

Some things it now reads exactly, with no guessing: every character's M1 animations, the block, the dashes, three counter stances (Prey's Peril, Split Second Counter, Spiraling Storm) and about 30 moves, by their animation ids. It also reads the markers TSB puts on a character (`Counter`, `Ragdoll`, `InDash`, the `Blocking` attribute). The ids come from a decompiled copy of the game's own tables and from public scripts, collected in December 2026; the M1, block and dash ids agree across several sources. Ids change with game updates. Anything not in the table is still read by the guessing rules, so an out-of-date table costs accuracy and nothing else.

To add more ids, see **Teaching it TSB's animations** below.

## How its presses reach the game

Up to version 2.3 every press was a simulated click or key. Reading a decompiled copy of TSB's own client showed why that fails for some people:

- the game only counts a click as a punch when nothing on screen is under it;
- the dash reads which movement key is held at that moment;
- on some devices simulated clicks and keys don't reach the game at all.

When that happens the AI can still walk (it moves the character directly), so it walks up to people and hovers there without punching, dashing or blocking.

TSB's client turns every press into a message on the character's `Communicate` remote; that is how the game's own gamepad and phone buttons work. From 2.4 the AI sends those messages itself:

| Action | What is sent | Fallback |
|---|---|---|
| Punch | `LeftClick`, then `LeftClickRelease` | Clicks and taps, if 8 punches show no punch |
| Block | `KeyPress F` / `KeyRelease F`, and the simulated key as well. The press is sent again until the game says the character is blocking | |
| Moves 1-4 | The move's own Tool (`Console Move`) | The move keys, if 4 moves start no animation |
| Awakening | `KeyPress G` | The key, in a game without the remote |
| Dash | A simulated `Q` with the direction key held, because the game's own dash code moves the character | A dash message plus a push, after three dashes that didn't happen |
| Jump | The humanoid's `Jump` | |

**Why it often didn't block (fixed in 2.5.1).** The game throws away a block press that arrives during a punch's end lag or a hit reaction. Its own client re-sends the press every frame until the character is blocking. The script used to send it once, so the guard often never came up and only the counter answered their punches. It now re-sends until the game's `Blocking` attribute is set. **Copy diagnostics** shows how many guards really came up.

**Seeing their attacks on screen (2.6).** A red highlight marks whoever is attacking the AI, and a red line shows the path of a thrown object it sees coming. Both fade after a third of a second. The label names the move when it knows it, for example `sees: Shove (can't be blocked)`. Switch them off with **Combat → Show detected attacks**.

**Seeing their punches.** A punch is read from its animation id when known, and also from the `M1ing` marker the game puts on a punching character, so punches are seen for characters whose ids aren't in the table. The label over the AI's head says what it reads from its target: `sees: punch 2`, `sees: counter stance`, `sees: blocking`.

**Punches that stopped going through mid-session (fixed in 2.6.1).** The fallbacks above had a flaw. While the AI was being comboed, its presses started no animation (it was held and losing health), and after a few of those the script concluded the punch message wasn't working and switched to screen clicks, which don't work on every device. From then on it walked around its target and never punched. Running version 2.6.0 against the new test shows exactly that switch. Now a press made while it is being hit doesn't count, and a method that has landed punches before is never switched away from. The same rule applies to moves and dashes.

Two more things from 2.5.1 and 2.6.0 that made it hover and hop are also fixed:

- The game's `M1ing` marker was read as a punch for as long as it stayed on the enemy. If the marker lingers, that looked like endless punching and kept the AI off them. It is now read once, when it appears.
- A jumping enemy could be read as a downslam, and the AI hopped when walking out of an unblockable move. A downslam read now needs at least two punches just before, and it no longer hops.

Every dash is checked: the game marks a dashing character, and a dash is much faster than a run. The **Debug** tab has the three method menus, and **Copy diagnostics** shows which route is in use and how many messages went out.

The message formats come from the decompiled client and from public bots that use them. They are not verified by me in the live game, and a game update can change them; the fallbacks are there for that.

## If it switches itself off

Up to version 2.2 it could switch itself off in two ways. Both are fixed:

- **Its own punch click landed on the menu or the AI button.** A button now ignores a press only when the AI's own click landed on that very button, so your taps always count. Every window the menu library puts on screen is found and avoided. A menu the script can't locate is hidden before it punches, and on phones the menu hides when you switch the AI on (**MENU** brings it back).
- **Its own W, A, S, D or Space presses were read as you taking control.** Keys the AI holds or pressed in the last second no longer count, and on phones key presses never count (there is no keyboard, so every key press is the AI's own).

- **A hotkey ended up on one of the AI's own keys.** The menu re-binds a hotkey when you tap its row and then press a key. If a row was tapped by accident, the AI's next key press (block, dash) became the AI on/off key, and from then on every block or dash switched it off. Now a hotkey press made by the AI itself never counts, the AI's keys can't be picked as hotkeys, and hotkeys can't be re-bound on a phone.
- **A tap that fired twice.** A change within a fifth of a second of the last one is dropped, so one tap can't switch it on and straight off again.

I confirmed how the menu library behaves by reading its source (its switches, key binds and window), not by running the real game. If it still goes off, the panel shows what did it (`Off: ...`), and **Debug → Copy diagnostics** has the whole on/off history. Send me that line.

## Camera and Humanize

| Camera mode | What it does |
|---|---|
| **Lock** (default) | The view snaps onto the target |
| **Natural** | No lock. The view turns toward the target the way a person moves the camera: nothing while the target is near the middle, a short reaction delay when it drifts out, then a turn at a limited speed that settles a little off centre |
| **Off** | You move the camera |

Change it in the **Camera & Movement** tab. **Humanize** on the Main tab switches on the natural camera, a person's reaction time (120 ms, notices 96% of attacks) and a limited turning speed for the character. With Humanize on it reacts later than with it off, so it blocks and counters less often.

## Target lock

Tap **LOCK** on the panel, press `J`, or pick a name under **Main → Lock onto player**. It then fights only that player until you unlock, through their deaths and respawns. Everyone else is still watched all the way round: their attacks are blocked and dodged, they are just never the target.

Without a lock it stays on whoever it is fighting instead of re-picking. It lets go only when they're gone, or they've run off while someone else is hitting it.

## Punch trap mode

Press `T`, tap **PUNCH TRAP**, or use **Main → PUNCH TRAP mode**. Turning it on also turns fight mode on. The AI stays glued to its target and tries to keep them in hitstun so they can't move, block or use a move:

1. **The string.** A true downslam (M1, M1, M1 with a jump, slam). A plain 4th M1 would knock them away and free them. When the character has an extender ready, it bridges two strings with it and a forward dash first (for example Shove and a dash on The Strongest Hero).
2. **While they're down,** it stands over them and uses a move that hits downed targets if it has one.
3. **As they stand up** they get 0.5 s of stun immunity. In order, it tries:
   - a downslam on the get-up frame, if its string is still at 3 (the upside-down ragdoll tech);
   - a C-shaped forward dash, or a side dash, round to their back if they come up blocking (block only covers the front);
   - a forward dash into them, which goes through the immunity;
   - otherwise it guards until the immunity is over.
4. **Their counter.** While their counter is ready and they're free to throw it, it baits it first (feints in and out, pokes from range) for up to 3 s. Once they're stunned they can't counter.
5. **If they get out,** it chases with a forward dash.

It doesn't kite at low HP in this mode. It still blocks, dodges and respects awakened enemies like the normal mode.

How it did in testing, 40 fights each (see **Tests**): an even 20–20 against a copy of the AI with human-speed reactions (the normal mode went 23–17 there). Against a copy with perfect reactions it loses (13–27), because always pressing gets countered. So it's a mode for the video and for pressuring people, not the strongest setting.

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

The brain is a state machine: `SEEK → APPROACH → PRESSURE / COMBO / PUNISH / BAIT / KITE` (or `TRAP` in punch trap mode), with `BLOCK`, `COUNTER`, `EVADE`, `BREAKOUT`, `GUARDBREAK`, `REPOSITION`, `RECOVER` and `AWAKEN` as interrupts. The WindUI status line and the arena HUD both show the current state with a one-line reason, such as "their swing lands first: guard, then punish".

- **Ping-compensated hit prediction.** It aims where the enemy's hitbox will be when the move lands, not where it is now. The lead time is live ping + move windup + projectile travel. The position comes from enemy velocity and acceleration, with separate models for dashes (exponential decay) and for ragdolled or stunned targets, and is capped at a plausible top speed. Projectile shots solve for the intercept point. It also tracks how uncertain that estimate is (σ, in studs).
- **Local enemy model.** It reads enemy animations to track each enemy's evasive (about 20 s), counter and dash cooldowns on its own clock. It learns real cooldowns from observed reuse.
- **When to do what:**
  - Bait a counter when the enemy has one ready.
  - Hold block when an attack is coming.
  - Dump a full combo route when the enemy's evasive is on cooldown. Each character has its own routes, built from its moves by role (counter, poke, gap closer, guard break, extender, finisher, OTG, breakout).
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

The script ships with a table of known ids (see **Reading the real game**). Anything not in it is guessed from animation priority, length and speed. To add ids, for example after a game update:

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
- nine real-game fight scenarios in the Roblox mock (see below)
- sixteen runtime cases, one per fault the 3.5 code review found in the Roblox half (each starts from a freshly loaded script, and each fails on the build that had the fault)
- the headless gauntlet

Latest results, at 90 ms simulated ping:

| Check | Result |
|---|---|
| Brain spec (Luau) | 678 passed, 0 failed |
| Roblox run: normal start on PC | 163 passed, 0 failed |
| Roblox run: phone, no WindUI, controls fighting back | 49 passed, 0 failed |
| Roblox run: start-up breaks halfway | 13 passed, 0 failed |
| Real-game fight scenarios (9) | 63 passed, 0 failed |
| Runtime cases (16) | 173 passed, 0 failed |
| Normal gauntlet, 12 seeds (the test requires 10 wins) | 11 of 12 won (12 of 12 on 3.4; the seed it loses changes with any small tweak) |
| Hard gauntlet (full-strength bots plus a 3-bot boss squad) | 10 of 12 won (9 of 12 on 3.4) |
| Arena on 3.5.1 to 3.5.7 | not run in full (the two gauntlet lines above were measured on 3.5.0; a Normal run on 3.5.1 gave 10 of 12) |
| Brutal gauntlet (two bots attack at once, tougher bots) | 0 of 12 won when last measured (version 2.5); not run since |
| Brain cost | about 0.45 ms per update in Fengari |
| Prediction A/B at 150 ms ping, 16 seeds | Bullets hit 78% with prediction on vs 76% off; skills 50.5% vs 47.6% (measured on version 2.2) |

### Real-game fight scenarios

The arena tells the brain exactly what every bot is doing. The real game doesn't: the script sees animations it can't name. `tests/roblox_mock_steps_fight.luau` plays that situation in the Roblox mock. The enemy is a player whose animations are all unknown, a punch that lands takes health and makes them flinch, and the game answers the AI's inputs with long animations, as TSB does. Each fight lasts 12 seconds.

| Scenario | Version 2.2 | Version 2.3 |
|---|---|---|
| `spam`: walks in and M1s in 4-hit strings, like most players | 4 punches landed | 13 landed, first hit at 2.2 s, in reach 94% of the time |
| `still`: stands there and flinches when hit | 9 landed | 15 landed |
| `strafe`: runs rings around it and swings when close | 0 landed, never in reach, 79% of its walking was sideways | 7 landed, in reach 80% of the time |
| `nonstop`: swings forever with no pause | 0 thrown | 12 landed |
| `watcher`: `spam` plus someone standing next to the fight | 4 landed, backed off from the watcher | 13 landed, ignores the watcher |
| `blocker`: punches do no damage | jumps for the downslam | the same, and it reads the guard from the missing damage |
| `effects`: tornadoes and craters on the ground | 2 of 11 checks passed | 11 of 11 |
| `known`: a counter stance, a block and an M1 played with their real ids, and a counter marker | not run (2.2 has no id table) | 9 of 9: no punch into the stance or the marker, guard up on their M1, guard break on their block |
| `messages`: simulated clicks and keys never reach the game | 0 punches landed, 0 guards, 0 moves, 0 dashes (it sent 54 screen clicks that went nowhere; measured on 2.3.1) | 28 punches landed, guards and moves go through, dashes switch to the message route, no screen click used (2.4) |

Both columns come from running the same test file against each version.

On version 3.5 the same file gives: `still` 14 punches landed, first hit at 1.0 s; `spam` 15 landed, first hit at 0.7 s; `strafe` 14 of 15 landed; `blocker` 12 punches in 12 s (a string at full pace would be 25 or more), a move that goes through the guard, and no jump. For 3.5 the mock world also moves the character when it dashes, and a forward dash that reaches the enemy lands its hit, because the way in is now a dash. The enemy in these fights doesn't hit back for damage, so they show whether the AI attacks and moves correctly, not whether it wins.

The arena's bots are simpler than a real player, so the harder checks matter more. `tests/arena_ab.mjs` runs three of them:

- **`mirror`:** the AI against a copy of itself, 1-on-1, one setting changed. The opponent combos, dashes, reads dashes, counters and ragdoll-cancels, so it is the closest thing here to a skilled player. These fights use TSB's 0.5 s of stun immunity after getting up (a forward dash or a downslam goes through it).
- **`gauntlet`:** the wave gauntlet on Normal, Hard or Brutal, with any settings.
- **`pro`:** 1-on-1 against each bot type, tuned to react fast and forward dash a lot, with the AI's HP and punch speed. The AI wins all of these, so they are only a smoke test.

```bash
node tests/arena_ab.mjs mirror '{"juke":true}' '{}' 40
node tests/arena_ab.mjs gauntlet '{"flankGuard":false}' brutal 12
```

Mirror results, 40 fights each, one setting changed on side A:

| Side A | A won | B (defaults) won |
|---|---|---|
| Side-dash jukes on | 14 | 25 (1 draw) |
| Forward-dash read off | 14 | 26 |
| Downslams off | 14 | 26 |
| Curved forward dash off | 17 | 23 |

That's why jukes are off by default and the forward-dash read and the curved dash are on. Downslams won those mirror fights too, but in the live game the jump timing failed, so from 3.5 they are off by default. Against a real person jukes might still bait a dash, so the switch stays.

Punch trap, 40 fights each:

| Side A | Side B | A won | B won |
|---|---|---|---|
| Punch trap | Normal AI with human-speed reactions (220 ms, notices 85% of attacks) | 20 | 20 |
| Normal AI | The same human-speed copy | 23 | 17 |
| Punch trap | Normal AI with full-speed reactions | 13 | 27 |

The breakdown of what hit the punch trap AI found two problems, both now fixed:
- it opened its strings into the enemy's counter, so it now baits a ready counter first;
- it blocked an awakened move that is unblockable up close, so up-close moves from an awakened enemy are now dodged instead. The arena also wasn't telling the brain when an enemy was awakened; the Roblox runtime always did.

Version 2.3 against the old movement and targeting settings (`standoff` on, `directClose` off, `stickyTarget` off), 30 fights: the new defaults won 17, the old settings 13.

On Hard, version 3.5 wins 10 of 12 and Normal 11 of 12. Its defaults follow what was reported from live fights (dash in first, dodge first, no jump strings, no shots from across the map), and the arena's bots are not the live game. On Hard, version 3.3 wins 12 of 12 (2.2 won 9; builds 3.0 to 3.2, which acted on the simulated plan, won 8 to 11). With 12 seeds, runs swing by about two wins, so that is not a clear gain. Brutal still beats it every time: two bots attacking at once is its weakest spot.

The prediction gain is real but small, because the arena's bots move predictably. The arena is a test bed and not the real game: TSB's hitboxes, animation ids and timings differ, so tune the AnimDB and the cooldowns in `Brain.KITS` against the real game.

## Files

| Path | What it is |
|---|---|
| `UndyingHeroAI.lua` | The whole Roblox script (brain + runtime + WindUI) |
| `arena/index.html` | 3D arena, HUD and Controls window |
| `arena/core.js` | Deterministic sim: physics, kits, bot AI, waves, simulated latency |
| `arena/lua_bridge.js` | Runs the brain in Fengari and passes snapshots and intents between JavaScript and Lua |
| `arena/brain_src.js` | Generated by `npm run build` from the brain section |
| `BladeBallAI.lua`, `bladeball/` | The Blade Ball auto block, its arena and its Roblox test (last section) |
| `tests/` | Luau brain spec, Roblox mocks (start-up, phone, fight scenarios, runtime cases), headless gauntlet, `arena_ab.mjs` (mirror / gauntlet / pro A/B tool) |

---

# Blade Ball Auto Block

> **Blade Ball kicks you for running this, even switched off** (see the end of this section).

A separate script, `BladeBallAI.lua`. It only blocks; you move, aim and use abilities yourself. The same warning applies: use it with people who agreed to it, because running scripts breaks Roblox's Terms of Use and can get an account banned.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Cornia-Max/lua/refs/heads/claude/peaceful-heisenberg-0856ys/BladeBallAI.lua"))()
```

The menu is WindUI, and it starts switched **off**. It has **Auto block** (also the `P` key), **Timing** in milliseconds, **Press with** (the F key, or a tap on the game's own block button), **Test: press block once**, and **Show the ball's path**. If WindUI can't be downloaded, a small box with the same switch appears.

**What it touches.** It reads the balls and characters and presses block, at most once a frame. Versions 1.0 and 1.1 also fired the game's internal block event, up to five times a frame; someone was kicked the moment they switched it on, and that is the most likely reason. 1.2 fires no events and calls no remotes. It does not hide from the game: if the game still kicks you, stop using it there, because pushing on can get the account banned.

**How it decides.** It flies the ball forward in its head, including its curve and acceleration, and presses when the time left equals your ping plus a margin. When the ball would cross from the other player to you in less than your ping, it works out when they will return it and presses for that instead. In the fastest rallies it presses every frame.

**The arena** (`bladeball/run.sh`) gives the script delayed, jittery views at 30 to 60 fps and 30 to 180 ms ping. The real game's block window, cooldown and curve aren't published, so every fight draws them at random from wide ranges. Results on seeds not used for tuning, next to my version of the common "press inside a distance" rule:

| | This script | Distance rule |
|---|---|---|
| Ball at 100 studs/s | 98% | 71% |
| 200 | 96% | 82% |
| 400 | 96% | 80% |
| 700 | 99% | 55% |
| 1000 | 99% | 31% |
| One on one, 60 blocks in a row, up to 900 studs/s | 37% | 0% |
| Point blank (10 to 25 studs) at 900 studs/s, 40 blocks in a row | 26% | 0% |
| Eight-player round won | 28% | 1% |

Most lost eight-player rounds end on a ball whose whole flight was shorter than the ping, from someone who could have sent it to anyone. No reaction covers that.

Point blank, more than half of the losses at 900 studs/s are balls that go out and back within a single frame. No press fits in there; the menu says how far to back up. 1.1 won more of these (46%) with its extra presses inside a frame, which were removed in 1.2.

**Live game: it does not work there.** Version 1.2.0 was kicked as soon as it was loaded, while switched off and before it had pressed anything. The game reacts to a script running, not to how it blocks. This project does not try to get around that, so don't keep loading it in Blade Ball: repeated kicks can end in a ban.

`bladeball/core_next.lua` is a further predictor, without any Roblox code. It also backs away as the ball speeds up. In the arena, starting 10 to 25 studs apart at 900 studs/s, that took 40 blocks in a row from 32% to 67% (600 fights each, seeds not used for tuning). It could drive a bot in a game of your own.
