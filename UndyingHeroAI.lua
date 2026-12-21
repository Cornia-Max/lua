--[[
================================================================================
  UNDYING HERO AI  ::  an AI that plays The Strongest Battlegrounds
  Version 3.5.7-exp   (single-file build)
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
    * It knows who it is fighting. TSB marks every character with the game's
      own short name for it (the "Character" attribute: "Bald", "Hunter",
      "Zombie", "Batter", "Blade", "Esper", ...). Up to 3.4 the AI didn't
      know those names, and other players' move tools aren't sent to your
      phone, so it never recognised anyone it fought. Now the label says
      "vs Hero Hunter", and it knows their counter, how far each of their
      moves reaches and whether a guard stops it.

  HOW IT FIGHTS NOW (new in 3.5)
    A code review of the whole script (about 45 confirmed faults) and a
    series of live fights reported by its user changed how it fights:
    * NO SCRIPT. Up close every moment is a choice between the next punch
      and each move that is ready, and it takes the one worth most:
          chance it lands  x  the damage it does  x  its record on this player
      While they are stunned by one of its hits, a move that comes out
      before that stun ends lands for sure; one that comes out later only
      lands if they let it. Each move's damage, startup and what it leaves
      them in come from the TSB wiki (Brain.MOVE_DATA, 100 moves; numbers
      the wiki doesn't give are marked as estimates). It looks one step
      ahead (Grave Maker leaves them beside it for Point Blank; Point Blank
      first would fling them away). A move that missed on a player counts
      for half the next time: it corrects its own mistakes, and that record
      is saved with the training.
    * THE WAY IN is a forward dash thrown from 7 to 18 studs: the dash lands
      the first hit, two punches follow, then the move. Not into a raised
      guard or a counter stance it can see. Knocked away, it walks up and
      dashes in again.
    * EVERY HIT IS CHECKED. Their health has to drop. At most three punches
      go out with nothing confirmed, the fourth (the one that stuns whoever
      throws it at nothing) never does, and after that it probes one punch
      at a time. No move, dash or jump follows a punch that didn't land.
      It measures how long a punch takes from the press to their health
      dropping and uses that for the next verdict.
    * NO JUMP STRINGS by default (downslam, mini uppercut): their timing
      did not hold up in the live game. Combat tab brings them back.
    * NO BAIT. It no longer backs off players because their character has
      a counter. A counter stance it actually sees (the game's marker, or
      the animation by its id) is not punched into; nothing else is.
    * DODGE FIRST. The first swing of their string is side-dashed (to the
      side with room, away from a wall) and punished; with no side dash
      ready it guards.
    * THEIR FORWARD DASH (3.5.1). It is read from 26 studs out, at any speed
      over 30 studs a second straight at it (a run is 16 to 25), and
      side-dashed, or guarded when no side dash is ready. A dash started
      from close can't be reacted to in time, so it also remembers who
      dashes in (saved with the training): against such a player, with
      their dash up and its own on cooldown, it walks in behind its guard.
      A guard stops a forward dash and leaves them stuck in front of it.
      Its own dash in arcs from the side when thrown from 11 studs or more.
    * LEAPING MOVES (3.5.2). Someone in the air and coming at it is doing a
      leaping move: a slam, a dive, a jumping grab (Brutal Demon's Grand
      Slam, Monster Form's Doom Dive, Martial Artist's Whirlwind Drop and
      Head First, Destructive Cyborg's Jet Dive). Faster than any run it is
      read as one whoever they play; slower, when their character has such
      a move ready. It side-dashes out from under it. With no side dash it
      guards, unless that character's leap is one a guard doesn't stop:
      then it back-dashes or gets out on foot.
    * DODGE, NOT GUARD (3.5.3). It guards only what is actually thrown at
      it, and only when no dash is ready: the guard while its own string
      cools down and the guarded walk-in of 3.5.1 are off (it stood behind
      its guard far too much). A forward dash seen from any distance, and a
      swing that would land before its own, are side-dashed.
    * BLASTS FROM ANY SIDE (3.5.3). TSB moves many blasts by script, with no
      physics speed, and those were never seen as flying things. Their
      speed is now worked out from how far they moved between two looks,
      and something that appears right in front of a player facing it from
      range is taken for their shot at once. It dashes out of the path
      (sideways, or forward or back when the path crosses its own).
    * THE COUNTER (3.5.3). Thrown only when the stance can be up before
      their hit lands (their punch's startup against its ping and press
      delay); while guarding a string it is thrown just before their next
      punch is due; and a player who punished its counter is not countered
      again for 30 seconds.
    * OUT OF A COMBO (3.5.3). Stunned in their string, it takes the opening
      when they leave the ground (a jump for a slam or an uppercut) or pause:
      the counter if it is ready, else a side dash.
    * THEIR PING (3.5.3). The game shows every player's ping; a move that
      arrives sooner than they can see and answer it counts as likely to
      land. It is on the label and in the thinking view.
    * WHAT STANDS AROUND (3.5.3). Sixteen rays, twice a second, find trees,
      walls and rocks. It walks round one that is in its way, and the
      thinking view draws them (grey), the effects on the ground (purple)
      and what each player is doing, who they play and how high they are.
    * REWARDS (3.5.6). Damage it deals adds to its reward, point for
      point; health it loses takes from it. A win adds 25, a loss takes 25.
      The total is on the label and saved. Every choice is judged by what
      it earned or cost: a move by whether it landed, an answer to their
      attack (dodge, guard, counter) by the health it cost in the moment
      after, a dash in by whether it was hit on the way. Against each
      player, the answer that keeps costing health gives way to the one
      that doesn't, and three dashes in that cost health make it walk in
      for a while.
    * IT LEARNS WHAT HITS IT (3.5.5). Every time its health drops, the
      animation the attacker started just before is written down under its
      id: how far away they were, how long it took to land, how much it
      took off, whether it came through the guard or from the air. The next
      time anyone starts that animation it is an attack with that reach and
      timing, guarded or dodged as what it is, even though the script has
      no name for it. The label says what the last hit was and how it got
      through (from behind, through the guard, in their combo, while it was
      attacking, in the open). Saved with the training and listed in the
      readable weights file.
    * IT READS THEIR CHARACTER. An animation it can't name, from a character
      it knows, standing free, looking at it and inside the reach of one of
      that character's moves that isn't cooling down, is read as that move
      (the most dangerous one that fits) and answered as that move: a guard,
      or a dash when a guard doesn't stop it.
    * KNOCKED DOWN: the ragdoll cancel goes to the side with room. Up again,
      nothing can stun it for half a second (TSB's get-up immunity), so it
      punches through their punches; put down twice in ten seconds, it side
      dashes out instead and comes back with the dash. (Up to 3.4 a move it
      was thrown out of kept it "busy" for the rest of that move's
      animation after it stood up.)
    * THE FIELD. Anyone walking or dashing up on its back while it fights
      is treated as an enemy and stepped out of, so both are in front.
      Someone only standing by is left alone. Pinned to a wall with their
      hits landing, it gets out along the wall first.
    * HURT (under 35% health): the character's space move pushes them off
      (Undying Hero: Blast Breaker up close, never from across the map),
      and it only goes in on an opening.
    * IT RATES EVERY PLAYER from how they defend and attack (how much of its
      offense they guard or slip, how much of theirs lands): weak, average
      or strong, shown on the label and saved. Someone who rarely guards or
      slips is hit with the slower, harder moves; a strong defender is not
      trusted to stand still for them.
    What it still can't know: TSB publishes almost no frame data, so stun
    lengths and startups are estimates, corrected only by what it measures
    and by each move's record.

  FIGHTING STYLES (researched again for 3.5; Main tab shows the one in use)
    Every character has a style (the table Brain.STYLES): the strings its
    choices lean towards, the moves that go through a guard, the moves
    worth throwing on the way in and between which distances, the move
    that makes room, the crowd move, and how its awakening is played. No
    style contains a jump. Three of the thirteen:
    * Undying Hero: dash in, two punches, Grave Maker, Point Blank on the
      launched body; Blast Breaker only up close; awakened, Stay Put's long
      stun into Devastation point-blank.
    * The Strongest Hero: two punches, Consecutive Punches, one more punch,
      Normal Punch; Shove and Uppercut through a guard.
    * Hero Hunter: three punches, Flowing Water, Hunter's Grasp on the
      downed body, dash back in for Lethal Whirlwind Stream.
    Combat tab -> "Free choice" off brings back fixed strings (the style's
    own), with every step still hit-checked; a string that failed once on a
    player is then not tried on them again for a while.
    Wall combos: when the game offers one (someone knocked into a wall) it
    takes it at once.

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
      that can write files). Main tab: Save training now. (No button deletes
      the training, and a backup copy is kept: see THE TRAINING IS BACKED UP.)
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
    and a dash is fast), and after three that didn't happen dashes switch to a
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

  THE TRAINING IS BACKED UP (3.5.7)
    Up to 3.5.6 the Main tab had a "Forget all training" button, one tap,
    no question asked, right under the save buttons. Pressed by accident it
    wiped everything the AI had learned, for good. It is gone. And now:
    * every start, the training file is copied to
      UndyingHeroAI_training_backup.json (never a smaller one over a bigger
      one);
    * if the training file is missing, unreadable or holds much less than
      the backup, the backup is loaded by itself;
    * the two buttons left that clear anything (this session's enemy
      models, the friends list) need two taps and ignore the AI's own
      clicks.

  THE WEIGHTS ON YOUR DEVICE (3.5.4)
    Next to UndyingHeroAI_training.json (one long line the script loads) it
    now writes UndyingHeroAI_weights.txt, made to be read: the network's
    shape, every weight layer by layer, and what it knows about each player
    (their rating, how often they guard, slip and land, which of its moves
    worked on them). It is written with every save (at most once a minute),
    when you tap LOGGED, and from Main -> "Save the weights where I can read
    them". Both files are in the executor's workspace folder on the device
    (for Delta, usually the Delta folder in the phone's storage, then
    Workspace): open it with any file manager.

  THE MENU'S X (3.5.1)
    In WindUI the X on the window's top bar destroys the window for good,
    with every menu control ("You will not be able to open it again"). Here
    the X only hides the window, like the "-" beside it. The MENU button on
    the panel, RightShift, or WindUI's own open button brings it back.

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
Brain.VERSION = "3.5.7-exp"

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
  for _ = 1, 4 do s = (s * 16807.0) % 2147483647.0 end    -- (a small seed's first numbers are all near 0)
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
    name = "Undying Hero", based = "Zombieman", code = "Zombie", awakenName = "Unkillable", twisted = true,
    reviveOnAwaken = true,   -- the death awakening revives: worth holding the bar
    m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.34, comboLength = 4, comboReset = 1.1,
    stringCooldown = 1.0,  -- M1s lock out for about a second after the 4th hit
    finisherTime = 0.45,   -- the 4th M1's animation (the lockout starts after it)
    moves = {
      { key = "b1", slot = 1, name = "Grave Maker",   cd = 16,   windup = 0.38, range = 7.5, lock = 1.3,
        unblockable = true, hitsRagdoll = true, melee = true, aoe = true, ext = true, otg = true, breakout = true },
      { key = "b2", slot = 2, name = "Blast Breaker", cd = 22,   windup = 0.20, range = 26,  lock = 1.3,
        projectileSpeed = 110, ranged = true, hitsRagdoll = true },
      { key = "b3", slot = 3, name = "Point Blank",   cd = 18.5, windup = 0.05, range = 18,  lock = 1.0,
        chargeSpeed = 55, breaksGuard = true, hitsRagdoll = true, melee = true, gap = true, gb = true, fin = true },
      { key = "b4", slot = 4, name = "Crossfire",     cd = 22,   windup = 0.0,  range = 8,   lock = 1.0,
        counter = true },
    },
    -- Awakening ("Unkillable"). The awakened hotbar isn't documented: verify in-game.
    -- Awakening ("Unkillable"), with the axe out: the bar is Arsenal (the
    -- weapon wheel) and the three axe moves. The pistol and sniper moves
    -- (Phantom Frenzy, High Caliber, Intervention) need a weapon change the
    -- AI doesn't make; a move whose tool isn't on the bar is never pressed.
    awakened = {
      { key = "a1", slot = 1, name = "Arsenal",        cd = 0.25, windup = 0, range = 0, lock = 0.3, buff = true },
      { key = "a2", slot = 2, name = "Sky High",       cd = 16, windup = 0.30, range = 7,  lock = 1.2, melee = true, ext = true,
        breaksGuard = true },
      { key = "a3", slot = 3, name = "Stay Put",       cd = 18, windup = 0.35, range = 10, lock = 1.2,
        melee = true, aoe = true, unblockable = true, ext = true },
      { key = "a4", slot = 4, name = "Devastation",    cd = 27, windup = 0.45, range = 40, lock = 1.8,
        closeRange = 8, projectileSpeed = 140, poke = true, minRange = 10, noRoll = true, execute = true },
    },
    awakenDuration = 50,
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
    },
  },

  -- The Strongest Hero (Saitama). Fast M1s, no ranged moves, no counter.
  StrongestHero = {
    name = "The Strongest Hero", based = "Saitama", alias = "Bald Hero", code = "Bald", awakenName = "Serious Mode",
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
    name = "Hero Hunter", based = "Garou", code = "Hunter", awakenName = "Rampage", twisted = true,
    m1Range = 5.5, m1Windup = 0.12, m1Interval = 0.32,
    moves = {
      { name = "Flowing Water",           cd = 17, windup = 0.30, range = 10, lock = 1.6, melee = true, chargeSpeed = 50, breaksGuard = true,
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
      { name = "The Final Hunt",            cd = 600, windup = 0.15, range = 5,  lock = 3,   melee = true, armor = true,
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
    name = "Hero Hunter (Monster Form)", based = "Monster Garou", alias = "Monster Form", code = "Monster",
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
    name = "Destructive Cyborg", based = "Genos", code = "Cyborg", awakenName = "Maximum Energy Output",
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
    name = "Deadly Ninja", based = "Speed-o'-Sound Sonic", code = "Ninja", awakenName = "Can You Even See Me?",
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
    name = "Brutal Demon", based = "Metal Bat", code = "Batter", awakenName = "Pumped Up", noSlam = true,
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
    name = "Blade Master", based = "Atomic Samurai", code = "Blade", awakenName = "Scorching Blade",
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
    name = "Wild Psychic", based = "Tatsumaki", code = "Esper", awakenName = "Berserk",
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
    name = "Martial Artist", based = "Suiryu", code = "Purple", awakenName = "Dragon's Descent",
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
    name = "Tech Prodigy", based = "Child Emperor", code = "Tech", awakenName = "Iron Giant", twisted = true,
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
    name = "KJ", based = "KJ's Final Ride", awakenName = "20 Series", noAura = true,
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
    name = "Sorcerer", based = "Satoru Gojo", code = "Gojo", noAwakening = true,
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

-- TIMING AND DAMAGE (3.5), from the TSB wiki's Basic Combat, Techniques and
-- character pages. Lines marked "est" hold a number the wiki doesn't give
-- (it rarely gives frame data): an estimate, chosen on the cautious side.
-- Seconds, and damage in % of a 100-health bar.
Brain.TIMING = {
  m1Stun = 0.45,      -- est: a landed M1 holds them about this long (strings link at every swing rate)
  m1StunThird = 0.6,  -- est: the 3rd M1 holds a little longer (community)
  moveStun = 0.6,     -- est: a move with no figure of its own
  dashStun = 0.45,    -- est: the forward dash's hit starts a combo like an M1
  ragdoll = 2.0,      -- wiki: a ragdolled player can't act for 2 s (a ragdoll cancel ends it early)
  getUp = 0.5,        -- wiki: stun immunity after standing up (a forward dash goes through it)
  noBlock = 0.2,      -- wiki: no blocking for about 0.2 s after one's own M1
  m1Dmg = 3.5,        -- wiki: a string is 3 + 3 + 4 + 4
  dashDmg = 4.0,      -- wiki: the forward dash's hit (5.3 point-blank, where it knocks back instead)
}
-- Per-move figures by kit and move name:
--   dmg     damage landing on a standing target     dmgBlocked  when they guard it
--   leaves  "stun" (standing, can't act), "launch", "ragdoll", "knockback"
--   stunT   seconds from its last hit until they can act again
--   far     true when a follow-up has to walk or dash back in first
--   startup seconds from the press until it can hit   endlag  when it misses
--   anim    how long the whole move runs when it lands (the length of the
--           wiki's clip of it: an upper bound). The AI is inside its own
--           move for that long and so are they.
Brain.MOVE_DATA = {
  UndyingHero = {
    ["Grave Maker"] = { dmg = 14.5, dmgBlocked = 14.5, leaves = "launch", stunT = 2, startup = 0.4, endlag = 0.9, anim = 5.36 },  -- est: startup endlag
    ["Blast Breaker"] = { dmg = 12.1, dmgBlocked = 2, leaves = "knockback", stunT = 0.6, far = true, startup = 0.25, endlag = 0.8, anim = 2 },  -- est: stunT startup endlag
    ["Point Blank"] = { dmg = 21, dmgBlocked = 5, leaves = "ragdoll", stunT = 2, far = true, startup = 0.3, endlag = 0.9, anim = 4.66 },  -- est: startup endlag
    ["Crossfire"] = { dmg = 21, leaves = "ragdoll", stunT = 2, far = true, startup = 0, endlag = 1, anim = 5.2 },  -- est: endlag
    ["Sky High"] = { dmg = 33, leaves = "ragdoll", stunT = 2, startup = 0.8, endlag = 1, anim = 9.07 },  -- est: startup endlag
    ["Stay Put"] = { dmg = 25, leaves = "stun", stunT = 8, startup = 0.7, endlag = 1, anim = 8.95 },  -- est: startup endlag
    ["Devastation"] = { dmg = 100, leaves = "ragdoll", stunT = 2, far = true, startup = 1.5, endlag = 1, anim = 14.4, dmgFar = 35 },  -- est: startup endlag
    ["Phantom Frenzy"] = { dmg = 41, dmgBlocked = 41, leaves = "ragdoll", stunT = 2, far = true, startup = 0.3, endlag = 0.8, anim = 4.47 },  -- est: startup endlag
  },
  StrongestHero = {
    ["Normal Punch"] = { dmg = 31, dmgBlocked = 31, leaves = "knockback", stunT = 2.5, far = true, startup = 0.6, endlag = 0.6, anim = 3.28 },  -- est: stunT startup endlag
    ["Consecutive Punches"] = { dmg = 14.5, dmgBlocked = 0, leaves = "stun", stunT = 0.35, startup = 0.15, endlag = 0.6, anim = 2.64 },  -- est: dmgBlocked stunT startup endlag
    ["Shove"] = { dmg = 6.9, dmgBlocked = 6.9, leaves = "knockback", stunT = 1, far = true, startup = 0.2, endlag = 0.3, anim = 2.88 },  -- est: stunT startup endlag
    ["Uppercut"] = { dmg = 15, dmgBlocked = 15, leaves = "launch", stunT = 2, far = true, startup = 0.4, endlag = 0.5, anim = 3.36 },  -- est: stunT startup endlag
    ["Death Counter"] = { dmg = 100, leaves = "none", stunT = 0, startup = 0, endlag = 0, anim = 10 },
    ["Table Flip"] = { dmg = 100, dmgBlocked = 21, leaves = "ragdoll", stunT = 2, far = true, startup = 0, endlag = 0, anim = 8.5 },
    ["Serious Punch"] = { dmg = 70, dmgBlocked = 11, leaves = "knockback", stunT = 2.5, far = true, startup = 1.5, endlag = 0, anim = 9.5 },  -- est: stunT
    ["Omni-Directional Punch"] = { dmg = 100, leaves = "ragdoll", stunT = 2, far = true, startup = 0.4, endlag = 0.5, anim = 19.5 },  -- est: startup endlag
  },
  HeroHunter = {
    ["Flowing Water"] = { dmg = 24.5, dmgBlocked = 24.5, leaves = "ragdoll", stunT = 2, far = true, startup = 0.35, endlag = 0.3, anim = 3.63 },  -- est: startup endlag
    ["Lethal Whirlwind Stream"] = { dmg = 18.5, dmgBlocked = 0, leaves = "launch", stunT = 2, startup = 0.25, endlag = 0.3, anim = 4.36 },  -- est: dmgBlocked startup endlag
    ["Hunter's Grasp"] = { dmg = 8.3, dmgBlocked = 8.3, leaves = "ragdoll", stunT = 2, far = true, startup = 0.3, endlag = 0.8, anim = 3.06 },  -- est: startup endlag
    ["Prey's Peril"] = { dmg = 21, leaves = "launch", stunT = 2, far = true, startup = 0, endlag = 1, anim = 4.95 },  -- est: endlag
    ["Water Stream Cutting Fist"] = { dmg = 26.3, dmgBlocked = 26.3, leaves = "ragdoll", stunT = 1, startup = 0.15, endlag = 0.5, anim = 3.54 },  -- est: startup endlag
    ["The Final Hunt"] = { dmg = 69, leaves = "launch", stunT = 2.5, far = true, startup = 0.15, endlag = 1, anim = 4.38 },  -- est: stunT startup endlag
    ["Rock Splitting Fist"] = { dmg = 37.8, leaves = "launch", stunT = 2, far = true, startup = 0.3, endlag = 0.5, anim = 3.24 },  -- est: startup endlag
    ["Crushed Rock"] = { dmg = 27, dmgBlocked = 27, leaves = "ragdoll", stunT = 2, startup = 0.45, endlag = 1.2, anim = 4.7 },  -- est: startup endlag
  },
  MonsterForm = {
    ["Doom Dive"] = { dmg = 12.6, dmgBlocked = 12.6, leaves = "ragdoll", stunT = 2, startup = 0.9, endlag = 0.6, anim = 4.67 },  -- est: startup endlag
    ["Crowd Buster"] = { dmg = 18, dmgBlocked = 6, leaves = "ragdoll", stunT = 2, startup = 0.45, endlag = 0.4, anim = 7.21 },  -- est: startup endlag
    ["Hammer Heel"] = { dmg = 9, dmgBlocked = 9, leaves = "knockback", stunT = 1.5, far = true, startup = 0.5, endlag = 0.1, anim = 3.27 },  -- est: stunT startup
    ["Binding Cloth"] = { dmg = 13, dmgBlocked = 0, leaves = "ragdoll", stunT = 2, startup = 0.25, endlag = 0.7, anim = 5.07 },  -- est: dmgBlocked startup endlag
    ["Hunter's Mark"] = { dmg = 47, leaves = "knockback", stunT = 2, far = true, startup = 0.25, endlag = 0.6, anim = 10.86 },  -- est: stunT startup endlag
    ["Great Fajin"] = { dmg = 25, leaves = "ragdoll", stunT = 2, far = true, startup = 0.6, endlag = 0.8, anim = 6 },  -- est: stunT startup endlag
    ["God Slayer"] = { dmg = 53, leaves = "ragdoll", stunT = 2, far = true, startup = 0.5, endlag = 0.8, anim = 24 },  -- est: stunT startup endlag
    ["Sky Ripping Fist"] = { dmg = 49.7, leaves = "knockback", stunT = 2, far = true, startup = 0.5, endlag = 0.8, anim = 15.07 },  -- est: stunT startup endlag
  },
  DestructiveCyborg = {
    ["Machine Gun Blows"] = { dmg = 20.8, dmgBlocked = 0, leaves = "launch", stunT = 2, startup = 0.15, endlag = 1, anim = 2.7 },  -- est: dmgBlocked startup endlag
    ["Ignition Burst"] = { dmg = 14, dmgBlocked = 13.6, leaves = "ragdoll", stunT = 2, far = true, startup = 0.35, endlag = 0.3, anim = 3.65 },  -- est: startup endlag
    ["Blitz Shot"] = { dmg = 15, dmgBlocked = 5.3, leaves = "ragdoll", stunT = 2, far = true, startup = 0.4, endlag = 0.2, anim = 2.64 },  -- est: startup endlag
    ["Jet Dive"] = { dmg = 20, dmgBlocked = 5, leaves = "ragdoll", stunT = 2, startup = 0.7, endlag = 0.3, anim = 3.3 },  -- est: startup endlag
    ["Thunder Kick"] = { dmg = 41, leaves = "ragdoll", stunT = 2, far = true, startup = 0.3, endlag = 0.8, anim = 5.92 },  -- est: startup endlag
    ["Speedblitz Dropkick"] = { dmg = 49, leaves = "ragdoll", stunT = 2, startup = 0.4, endlag = 1, anim = 5.36 },  -- est: startup endlag
    ["Flamewave Cannon"] = { dmg = 35, leaves = "knockback", stunT = 2, far = true, startup = 0.5, endlag = 0.8, anim = 5.68 },  -- est: stunT startup endlag
    ["Incinerate"] = { dmg = 30, leaves = "knockback", stunT = 1.5, far = true, startup = 0.8, endlag = 1, anim = 11.92 },  -- est: stunT startup endlag
  },
  DeadlyNinja = {
    ["Flash Strike"] = { dmg = 15, dmgBlocked = 0, leaves = "stun", stunT = 0.4, startup = 1, endlag = 0.3, anim = 1.65 },  -- est: dmgBlocked stunT endlag
    ["Whirlwind Kick"] = { dmg = 12, dmgBlocked = 12, leaves = "ragdoll", stunT = 1.5, startup = 0.4, endlag = 0.6, anim = 2.41 },  -- est: stunT endlag
    ["Scatter"] = { dmg = 17, leaves = "knockback", stunT = 0.8, startup = 1, endlag = 0.3, anim = 2.75 },  -- est: stunT endlag
    ["Explosive Shuriken"] = { dmg = 15, dmgBlocked = 10, leaves = "ragdoll", stunT = 2, far = true, startup = 1, endlag = 0.4, anim = 1.92 },  -- est: endlag
    ["Twinblade Rush"] = { dmg = 40, leaves = "knockback", stunT = 2, far = true, startup = 0.1, endlag = 0.8, anim = 6.84 },  -- est: stunT startup endlag
    ["Straight On"] = { dmg = 30, leaves = "knockback", stunT = 1.5, far = true, startup = 0.5, endlag = 1, anim = 6.18 },  -- est: stunT startup endlag
    ["Carnage"] = { dmg = 17.8, leaves = "ragdoll", stunT = 2, far = true, startup = 0.5, endlag = 0.6, anim = 2.76 },  -- est: startup endlag
    ["Fourfold Flashstrike"] = { dmg = 35, dmgBlocked = 20, leaves = "stun", stunT = 1, startup = 0.6, endlag = 1.2, anim = 3.57 },  -- est: stunT startup endlag
  },
  BrutalDemon = {
    ["Homerun"] = { dmg = 15, dmgBlocked = 15, leaves = "launch", stunT = 2, far = true, startup = 0.3, endlag = 1.2, anim = 3.01 },  -- est: startup endlag
    ["Beatdown"] = { dmg = 16.3, dmgBlocked = 0, leaves = "ragdoll", stunT = 2, startup = 0.15, endlag = 1, anim = 3.41 },  -- est: dmgBlocked startup endlag
    ["Grand Slam"] = { dmg = 17, dmgBlocked = 17, leaves = "ragdoll", stunT = 2, far = true, startup = 0.7, endlag = 0.5, anim = 3.28 },  -- est: startup endlag
    ["Foul Ball"] = { dmg = 15, leaves = "knockback", stunT = 1.2, far = true, startup = 0.5, endlag = 1.3, anim = 4 },  -- est: stunT startup endlag
    ["Savage Tornado"] = { dmg = 23.5, dmgBlocked = 23.5, leaves = "ragdoll", stunT = 2, far = true, startup = 0.6, endlag = 0.8, anim = 7.68 },  -- est: startup endlag
    ["Brutal Beatdown"] = { dmg = 50, dmgBlocked = 50, leaves = "ragdoll", stunT = 2, startup = 0.6, endlag = 0.8, anim = 12.64 },  -- est: startup endlag
    ["Strength Difference"] = { dmg = 65, dmgBlocked = 43, leaves = "knockback", stunT = 2.5, far = true, startup = 0.4, endlag = 1 },  -- est: stunT startup endlag
    ["Death Blow"] = { dmg = 125, leaves = "none", stunT = 0, startup = 0, endlag = 0 },
  },
  BladeMaster = {
    ["Quick Slice"] = { dmg = 18.3, dmgBlocked = 0, leaves = "stun", stunT = 0.4, far = true, startup = 0.35, endlag = 1, anim = 2.91 },  -- est: dmgBlocked stunT far startup endlag
    ["Atmos Cleave"] = { dmg = 18.3, leaves = "ragdoll", stunT = 2, startup = 0.6, endlag = 0.1, anim = 4.01 },  -- est: startup
    ["Pinpoint Cut"] = { dmg = 15, dmgBlocked = 5, leaves = "launch", stunT = 2, far = true, startup = 0.3, endlag = 0.7, anim = 3.61 },  -- est: dmgBlocked startup endlag
    ["Split Second Counter"] = { dmg = 10, leaves = "stun", stunT = 1, startup = 0, endlag = 1, anim = 3.06 },  -- est: stunT endlag
    ["Sunset"] = { dmg = 63, dmgBlocked = 63, leaves = "ragdoll", stunT = 2, far = true, startup = 0.5, endlag = 0.8, anim = 7 },  -- est: startup endlag
    ["Solar Cleave"] = { dmg = 29, dmgBlocked = 29, leaves = "ragdoll", stunT = 2, startup = 0.3, endlag = 0.6, anim = 3.8 },  -- est: startup endlag
    ["Sunrise"] = { dmg = 47, dmgBlocked = 47, leaves = "knockback", stunT = 2, far = true, startup = 0.5, endlag = 0.8, anim = 6.5 },  -- est: stunT startup endlag
    ["Atomic Slash"] = { dmg = 100, leaves = "ragdoll", stunT = 2, far = true, startup = 1, endlag = 1 },  -- est: startup endlag
  },
  WildPsychic = {
    ["Crushing Pull"] = { dmg = 13, dmgBlocked = 0, leaves = "ragdoll", stunT = 2, startup = 0.35, endlag = 0.9, anim = 2.81 },  -- est: dmgBlocked startup endlag
    ["Windstorm Fury"] = { dmg = 7.9, dmgBlocked = 4.7, leaves = "ragdoll", stunT = 2.5, startup = 0.5, endlag = 0.1, anim = 4.06 },  -- est: stunT startup
    ["Stone Coffin"] = { dmg = 11.7, dmgBlocked = 3, leaves = "knockback", stunT = 2, startup = 0.45, endlag = 0.3, anim = 3.19 },  -- est: stunT startup endlag
    ["Expulsive Push"] = { dmg = 12.5, dmgBlocked = 12.5, leaves = "launch", stunT = 2, far = true, startup = 0.6, endlag = 1, anim = 3 },  -- est: startup endlag
    ["Cosmic Strike"] = { dmg = 52.3, leaves = "ragdoll", stunT = 2, far = true, startup = 0.4, endlag = 0.8 },  -- est: startup endlag
    ["Psychic Ricochet"] = { dmg = 40.5, dmgBlocked = 40.5, leaves = "ragdoll", stunT = 2, startup = 0.3, endlag = 0.8, anim = 8.5 },  -- est: startup endlag
    ["Terrible Tornado"] = { dmg = 94.7, dmgBlocked = 0, leaves = "ragdoll", stunT = 2, startup = 0.5, endlag = 1 },  -- est: dmgBlocked startup endlag
    ["Sky Snatcher"] = { dmg = 27, dmgBlocked = 27, leaves = "ragdoll", stunT = 2, far = true, startup = 0.4, endlag = 0.8 },  -- est: startup endlag
  },
  MartialArtist = {
    ["Bullet Barrage"] = { dmg = 15.1, dmgBlocked = 0, leaves = "knockback", stunT = 1.2, startup = 0.2, endlag = 1, anim = 5.21 },  -- est: dmgBlocked stunT startup endlag
    ["Vanishing Kick"] = { dmg = 7.5, dmgBlocked = 7.5, leaves = "knockback", stunT = 1, far = true, startup = 0.25, endlag = 0.6, anim = 3.15 },  -- est: stunT startup endlag
    ["Whirlwind Drop"] = { dmg = 12, dmgBlocked = 12, leaves = "ragdoll", stunT = 2, startup = 0.5, endlag = 0.3, anim = 3.45 },  -- est: startup endlag
    ["Head First"] = { dmg = 17.5, dmgBlocked = 1, leaves = "ragdoll", stunT = 2, startup = 0.25, endlag = 0.7, anim = 6.3 },  -- est: startup endlag
    ["Grand Fissure"] = { dmg = 50, dmgBlocked = 50, leaves = "launch", stunT = 2, startup = 0.5, endlag = 0.8, anim = 3.75 },  -- est: startup endlag
    ["Twin Fangs"] = { dmg = 40, dmgBlocked = 40, leaves = "ragdoll", stunT = 2, startup = 0.3, endlag = 0.8, anim = 7.04 },  -- est: startup endlag
    ["Earth Splitting Strike"] = { dmg = 61, leaves = "knockback", stunT = 2, far = true, startup = 0.5, endlag = 1, anim = 13.7 },  -- est: stunT startup endlag
    ["Last Breath"] = { dmg = 85, leaves = "ragdoll", stunT = 2, far = true, startup = 2, endlag = 1, anim = 17.6 },  -- est: startup endlag
  },
  TechProdigy = {
    ["Weboom"] = { dmg = 16.5, dmgBlocked = 8.6, leaves = "ragdoll", stunT = 2, far = true, startup = 0.8, endlag = 0.4, anim = 5.34 },  -- est: startup endlag
    ["Plasma Cannon"] = { dmg = 10.1, dmgBlocked = 10.1, leaves = "knockback", stunT = 1.2, far = true, startup = 0.6, endlag = 0.5, anim = 3.27 },  -- est: stunT startup endlag
    ["Trinity Tear"] = { dmg = 20, dmgBlocked = 15, leaves = "launch", stunT = 2, startup = 0.35, endlag = 0.9, anim = 5.61 },  -- est: dmgBlocked startup endlag
    ["Twin Burst"] = { dmg = 15.6, dmgBlocked = 7.1, leaves = "ragdoll", stunT = 2, far = true, startup = 0.2, endlag = 0.4, anim = 3.81 },  -- est: startup endlag
    ["Photon Edge"] = { dmg = 51.5, leaves = "ragdoll", stunT = 2, far = true, startup = 0.4, endlag = 0.8, anim = 10.26 },  -- est: startup endlag
    ["Photon Dive"] = { dmg = 65, leaves = "ragdoll", stunT = 2, startup = 1, endlag = 0.8, anim = 8.05 },  -- est: startup endlag
    ["Conquest"] = { dmg = 100, dmgBlocked = 25.5, leaves = "ragdoll", stunT = 2, far = true, startup = 0.5, endlag = 1, anim = 35.2 },  -- est: startup endlag
    ["Missiles"] = { dmg = 35, dmgBlocked = 35, leaves = "ragdoll", stunT = 1.5, startup = 1, endlag = 0.8, anim = 5 },  -- est: stunT startup endlag
  },
  KJ = {
    ["Ravage"] = { dmg = 25.5, dmgBlocked = 25.5, leaves = "knockback", stunT = 2, far = true, startup = 0.35, endlag = 0.6, anim = 8.68 },  -- est: stunT startup endlag
    ["Swift Sweep"] = { dmg = 13.9, dmgBlocked = 13.9, leaves = "knockback", stunT = 1.5, far = true, startup = 0.25, endlag = 0.5, anim = 2.18 },  -- est: stunT startup endlag
    ["Collateral Ruin"] = { dmg = 15, dmgBlocked = 15, leaves = "launch", stunT = 2, far = true, startup = 0.3, endlag = 0.1, anim = 4.05 },  -- est: startup
    ["Spiraling Storm"] = { dmg = 15, leaves = "knockback", stunT = 2, far = true, startup = 0, endlag = 1, anim = 4.64 },  -- est: stunT endlag
    ["Stoic Bomb"] = { dmg = 25, leaves = "ragdoll", stunT = 2, far = true, startup = 1, endlag = 0.5, anim = 6 },  -- est: startup
    ["20-20-20 Dropkick"] = { dmg = 100, leaves = "none", stunT = 0, startup = 0.3, endlag = 0.8 },  -- est: startup endlag
    ["Five Seasons"] = { dmg = 100, leaves = "none", stunT = 0, startup = 1.5, endlag = 0.5, anim = 19.2 },  -- est: startup endlag
    ["Unlimited Flex Works"] = { dmg = 100, leaves = "none", stunT = 0, startup = 0, endlag = 0.5 },  -- est: endlag
  },
  Sorcerer = {
    ["Infinity"] = { dmg = 0, leaves = "none", stunT = 0, startup = 0.1, endlag = 0 },  -- est: startup
    ["Repulse"] = { dmg = 100, dmgBlocked = 100, leaves = "none", stunT = 0, startup = 0.3, endlag = 0.5 },  -- est: startup endlag
    ["Erase"] = { dmg = 100, dmgBlocked = 100, leaves = "none", stunT = 0, startup = 0.8, endlag = 0.8 },  -- est: startup endlag
    ["Attract"] = { dmg = 100, dmgBlocked = 100, leaves = "none", stunT = 0, startup = 0.5, endlag = 0.8 },  -- est: startup endlag
  },
}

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
-- FIGHTING STYLES: how each character is played (3.5: researched again from
-- the TSB wiki and community guides, and written with no jump-timed tech:
-- no downslam and no mini uppercut, their timing didn't hold up in the live
-- game). A style is a set of OPTIONS the AI leans towards, not a script: in
-- the close fight it chooses each punch and move itself (Brain:_choose), and
-- the moves these strings name only get a head start in that choice.
--   m    an M1               sN  move N (sN,M = move N, or M if N is cooling down)
--   d    forward dash        ds  side dash        wX  wait X seconds
--   bnb      the main string; the punches before its first move say how many
--            punches should land before a move is chosen
--   dash     what follows a forward dash that landed
--   combo    the longer string (their evasive is down, or they defend badly)
--   options  two to four alternative strings, most reliable first
--   guard    moves that go through or round a raised guard, best first
--   approach { move, from, to }: moves worth throwing on the way in, each only
--            between those distances (where it actually lands on a moving player)
--   space    moves that push them off, for when the AI is hurt
--   crowd    the move for two or more enemies in reach
--   links    moves that connect straight from an M1's stun, most reliable first
--   down     moves to throw at a body that is knocked down or launched, best first
--   awk / awkApproach / awkNote   the same for the awakening, and how it is played
--------------------------------------------------------------------------------
Brain.STYLES = {
  -- Route notation: m = one M1; sN = move N (sN,M = move N, or M if N is cooling down);
  -- d = forward dash; ds = side dash (sideways, away from the line to them);
  -- wX = wait X seconds after the step before it has finished. No jumps anywhere.
  -- bnb/dash/combo are named picks out of the same pool as options: every string is
  -- one OPTION, ordered in options from the most to the least reliable.
  -- approach / awkApproach entries are { slot, minDistance, maxDistance } in studs.
  -- Two extra fields, because a string cannot say them: links = base moves that connect straight from an
  -- M1's stun (most reliable first); down = base moves to throw at a body that is already knocked down or
  -- launched (best first). A move written after FOUR m's is a follow-up to that knockdown, not a stun link.

  -- 1 Grave Maker, 2 Blast Breaker, 3 Point Blank, 4 Crossfire (counter: never in a route)
  -- awakened (axe out): 1 Arsenal (the weapon wheel: never pressed), 2 Sky High, 3 Stay Put, 4 Devastation
  UndyingHero = {
    desc = "Axe and guns: forward dash in, two punches, Grave Maker, Point Blank on the launched body; Blast Breaker only up close to shove them off, Crossfire on their swing",
    bnb = "m m s1 s3", bnbLabel = "two punches, Grave Maker, Point Blank",
    dash = "m m s1 s3",
    combo = "m m s1 s3 d m m m s2", label = "Grave Maker, Point Blank, dash back in, three punches, Blast Breaker",
    options = { "m m s1", "m m s1 s3", "m m m s3", "m m m s2 d" },
    links = { 1, 3, 2 }, down = { 3, 1, 2 },
    guard = { 1, 3 },
    approach = { { 3, 7, 14 } },
    space = { 2, 3 },
    crowd = 1,
    awk = "m m m s3 s4,2", awkLabel = "Stay Put stun, then Devastation point-blank (Sky High if it is cooling down)",
    awkApproach = {},
    awkNote = "Unkillable (50 s, axe out): punch into Stay Put, its 8 s dizzy stun makes Devastation point-blank a sure kill; Sky High is the armor-breaking fallback, and a full bar is worth holding because awakening while dead revives you",
  },

  -- 1 Normal Punch, 2 Consecutive Punches, 3 Shove, 4 Uppercut
  -- awakened: 1 Death Counter (counter: never in a route), 2 Table Flip, 3 Serious Punch, 4 Omni-Directional Punch
  StrongestHero = {
    desc = "Brawler with no range: dash in, two punches, Consecutive Punches, one more punch, Normal Punch (59% they cannot escape); Shove and Uppercut go through a guard",
    bnb = "m m s2 m s1", bnbLabel = "Consecutive Punches, one punch, Normal Punch",
    dash = "m m s2 m s1",
    combo = "m m s2 m s4 s1", label = "Consecutive Punches, Uppercut, Normal Punch in the air",
    options = { "m m s2 m s1", "m m m s3", "m m m s4 s1", "m m s2 m s4 s1" },
    links = { 2, 3, 4, 1 }, down = { 2, 4, 3 },
    guard = { 3, 4, 1 },
    approach = {},
    space = { 3 },
    crowd = nil,
    awk = "m m m s2,4,3", awkLabel = "three punches into Table Flip",
    awkApproach = {},
    awkNote = "Serious Mode lasts until its one move is used and never heals, so walk them down with punches and spend the move as three punches into Table Flip (its push is instant, a stunned opponent cannot block it, and it kills the nearest one); Death Counter instead when they are the one swinging",
  },

  -- 1 Flowing Water, 2 Lethal Whirlwind Stream, 3 Hunter's Grasp, 4 Prey's Peril (counter: never in a route)
  -- awakened: 1 Water Stream Cutting Fist, 2 The Final Hunt, 3 Rock Splitting Fist, 4 Crushed Rock
  HeroHunter = {
    desc = "Grappler: punches into Flowing Water, step in for Hunter's Grasp on the downed body, dash back in for Lethal Whirlwind Stream; Prey's Peril on their swing",
    bnb = "m m m s1 w0.3 s3", bnbLabel = "Flowing Water, step in, Hunter's Grasp",
    dash = "m m s1 w0.3 s3",
    combo = "m m m s1 w0.3 s3 d m m m s2", label = "Flowing Water, Hunter's Grasp, dash back in, Lethal Whirlwind Stream",
    options = { "m m m s1", "m m m s1 w0.3 s3", "m m m s3", "m m m s2 w0.4 s1" },
    links = { 1, 3, 2 }, down = { 3, 2, 1 },
    guard = { 3, 1 },
    approach = { { 1, 7, 11 } },
    space = { 3, 1 },
    crowd = 1,
    awk = "m m m s1 s2,4", awkLabel = "Water Stream Cutting Fist into The Final Hunt (Crushed Rock once it is spent)",
    awkApproach = { { 4, 7, 15 } },
    awkNote = "Rampage (49 s, short cooldowns): Crushed Rock is the way in, any punch string goes into Water Stream Cutting Fist and from there The Final Hunt point-blank (one use, 69%, lost if it misses); afterwards loop Water Stream and Crushed Rock, and keep Rock Splitting Fist for their dash attacks",
  },

  -- 1 Doom Dive, 2 Crowd Buster, 3 Hammer Heel, 4 Binding Cloth
  -- awakened: 1 Hunter's Mark, 2 Great Fajin, 3 God Slayer, 4 Sky Ripping Fist
  MonsterForm = {
    desc = "Chaser: punches into Binding Cloth, Hammer Heel as they come down, Crowd Buster to pick them up, Doom Dive last; Crowd Buster is also the way in",
    bnb = "m m m s4 s3 s2", bnbLabel = "Binding Cloth, Hammer Heel, Crowd Buster",
    dash = "m m s4 s3 s2",
    combo = "m m m s4 s3 s2 s1", label = "Binding Cloth, Hammer Heel, Crowd Buster, Doom Dive",
    options = { "m m m s4", "m m m s4 s3 s2", "m m m s3 s2", "m m m m s2" },
    links = { 4, 3 }, down = { 3, 2, 1, 4 },
    guard = { 3, 1 },
    approach = { { 2, 8, 14 } },
    space = { 1, 3 },
    crowd = 2,
    awk = "m m m s1 s3 s4", awkLabel = "Hunter's Mark, God Slayer on the marked target, Sky Ripping Fist",
    awkApproach = { { 1, 4, 9 }, { 2, 12, 28 } },
    awkNote = "Limit Breaker (50 s): Hunter's Mark first because it marks them, then God Slayer on the marked target, Sky Ripping Fist and Great Fajin for whoever runs; that Mark plus God Slayer also unlocks Cosmic Form, which kills its user when it ends",
  },

  -- 1 Machine Gun Blows, 2 Ignition Burst, 3 Blitz Shot, 4 Jet Dive
  -- awakened: 1 Thunder Kick, 2 Speedblitz Dropkick, 3 Flamewave Cannon, 4 Incinerate
  DestructiveCyborg = {
    desc = "Safe mid-range bully: punches into Machine Gun Blows, Ignition Burst on the launched body (its biggest hit), Blitz Shot and Jet Dive to finish; never Machine Gun Blows into a guard",
    bnb = "m m m s1 s2", bnbLabel = "Machine Gun Blows into Ignition Burst",
    dash = "m m s1 s2",
    combo = "m m m s1 s2 s3 s4", label = "Machine Gun Blows, Ignition Burst, Blitz Shot, Jet Dive",
    options = { "m m m s1", "m m m s1 s2", "m m m m s2", "m m m s2" },
    links = { 1, 2 }, down = { 2, 1, 3 },
    guard = { 2, 3 },
    approach = { { 4, 8, 13 }, { 3, 10, 20 } },
    space = { 2, 3 },
    crowd = 4,
    awk = "m m m s1 s2 s3", awkLabel = "Thunder Kick, Speedblitz Dropkick, Flamewave Cannon",
    awkApproach = { { 2, 10, 25 }, { 3, 10, 22 } },
    awkNote = "Maximum Energy Output (47 s): Speedblitz Dropkick is the invulnerable way in on someone standing, punches go into Thunder Kick (they cannot ragdoll-cancel it), Flamewave Cannon at mid range; Incinerate once, point-blank, on someone low or downed",
  },

  -- 1 Flash Strike, 2 Whirlwind Kick, 3 Scatter, 4 Explosive Shuriken
  -- awakened: 1 Twinblade Rush, 2 Straight On, 3 Carnage, 4 Fourfold Flashstrike
  DeadlyNinja = {
    desc = "Hit and run: punches into Scatter (it brings them back to you), punches into Whirlwind Kick, then Explosive Shuriken and Flash Strike on the downed body",
    bnb = "m m m s3 m m m s2", bnbLabel = "Scatter, three punches, Whirlwind Kick",
    dash = "m m s3 m m m s2",
    combo = "m m m s3 m m m s2 s4 s1", label = "Scatter, Whirlwind Kick, Explosive Shuriken, Flash Strike",
    options = { "m m m s3", "m m m s2", "m m m s3 m m m s2", "m m m m s4 s1" },
    links = { 3, 2 }, down = { 4 },
    guard = { 3, 2, 4 },
    approach = { { 1, 11, 20 } },
    space = { 2 },
    crowd = 3,
    awk = "m m m s1 s4", awkLabel = "Twinblade Rush into Fourfold Flashstrike",
    awkApproach = { { 1, 6, 22 }, { 4, 8, 20 } },
    awkNote = "Can You Even See Me? (42 s, nothing is one-use): Twinblade Rush is instant and cannot be ragdoll-cancelled, so it is both the way in and the follow-up to any punch; Fourfold Flashstrike after it, Carnage on a group, and do not throw Straight On into a guard",
  },

  -- 1 Homerun, 2 Beatdown, 3 Grand Slam, 4 Foul Ball
  -- awakened: 1 Savage Tornado, 2 Brutal Beatdown, 3 Strength Difference, 4 Death Blow (counter: never in a route)
  BrutalDemon = {
    desc = "Slow heavy bat: punches into Beatdown, Homerun off the ground, side dash and Grand Slam under them; Homerun, Grand Slam and the Foul Ball grab ignore a guard",
    bnb = "m m m s2 s1", bnbLabel = "Beatdown, Homerun off the ground",
    dash = "m m s2 s1",
    combo = "m m m s2 s1 ds s3 s4", label = "Beatdown, Homerun, side dash, Grand Slam, Foul Ball",
    options = { "m m m s2", "m m m s2 s1", "m m m m s1", "m m m m s1 s2" },
    links = { 2, 1 }, down = { 1, 4, 3, 2 },
    guard = { 1, 3, 4 },
    approach = { { 3, 14, 22 }, { 2, 7, 12 }, { 4, 9, 16 } },
    space = { 1, 4 },
    crowd = 3,
    awk = "m m m s3,2 s1", awkLabel = "Strength Difference (Brutal Beatdown if it is cooling down), then Savage Tornado",
    awkApproach = { { 3, 6, 16 }, { 1, 5, 10 } },
    awkNote = "Pumped Up (47 s): Strength Difference is the armored dash that cannot be escaped once it lands, Brutal Beatdown and Savage Tornado are the unblockable follow-ups; Death Blow is the one-use counter, raised only when they are about to hit from close",
  },

  -- 1 Quick Slice, 2 Atmos Cleave, 3 Pinpoint Cut, 4 Split Second Counter (counter: never in a route)
  -- awakened: 1 Sunset, 2 Solar Cleave, 3 Sunrise, 4 Atomic Slash
  BladeMaster = {
    desc = "Duelist: punches into Quick Slice, Pinpoint Cut to get back in, Atmos Cleave on the falling body; Split Second Counter on their swing",
    bnb = "m m m s1 s3", bnbLabel = "Quick Slice, Pinpoint Cut back in",
    dash = "m m s1 s3",
    combo = "m m m s1 s3 s2", label = "Quick Slice, Pinpoint Cut, Atmos Cleave",
    options = { "m m m s1", "m m m s1 s3", "m m m m s3", "m m m m w0.3 s2 s1" },
    links = { 1, 3 }, down = { 2, 1, 3 },
    guard = { 2, 3 },
    approach = { { 3, 7, 12 } },
    space = { 1, 2 },
    crowd = 2,
    awk = "m m m s1 s2 s3", awkLabel = "Sunset, Solar Cleave, Sunrise",
    awkApproach = { { 2, 8, 26 }, { 1, 5, 14 } },
    awkNote = "Scorching Blade (50 s): Solar Cleave catches anyone running, punches go into Sunset (63%, unblockable), Sunrise only on someone who cannot counter; Atomic Slash once, on an opponent who is down with no evasive, because it kills from full health",
  },

  -- 1 Crushing Pull, 2 Windstorm Fury, 3 Stone Coffin, 4 Expulsive Push
  -- awakened: 1 Cosmic Strike, 2 Psychic Ricochet, 3 Terrible Tornado, 4 Sky Snatcher
  WildPsychic = {
    desc = "Control: a full four-punch string, Crushing Pull to drag the downed body back, Stone Coffin they cannot escape, then Expulsive Push; fastest punches in the game",
    bnb = "m m m m s1 s3", bnbLabel = "four punches, Crushing Pull, Stone Coffin",
    dash = "m m m m s1 s3",
    combo = "m m m m s1 s2 s3 m m m m s4", label = "Crushing Pull, Windstorm Fury, Stone Coffin, four punches, Expulsive Push",
    options = { "m m m m s1", "m m m m s1 s3", "m m m m s3", "m m m m s2 s3" },
    links = {}, down = { 1, 3, 2, 4 },
    guard = { 4 },
    approach = { { 1, 8, 20 }, { 3, 8, 20 }, { 2, 4, 9 } },
    space = { 4, 2 },
    crowd = 3,
    awk = "m m m s2 s1", awkLabel = "Psychic Ricochet, Cosmic Strike while they bounce",
    awkApproach = { { 4, 8, 22 }, { 1, 0, 10 } },
    awkNote = "Berserk (53 s): Psychic Ricochet is the unblockable grab off any punch and gives 8 s of armor, Cosmic Strike can be thrown while they bounce, Sky Snatcher chases; Terrible Tornado once (95%), only on someone downed with no evasive or stuck in a missed move, never into a guard",
  },

  -- 1 Bullet Barrage, 2 Vanishing Kick, 3 Whirlwind Drop, 4 Head First
  -- awakened: 1 Grand Fissure, 2 Twin Fangs, 3 Earth Splitting Strike, 4 Last Breath
  MartialArtist = {
    desc = "Pressure: punches into Bullet Barrage, Head First as they roll, Whirlwind Drop and Vanishing Kick twice on the downed body; Whirlwind Drop is the safe button",
    bnb = "m m m s1 s4", bnbLabel = "Bullet Barrage into Head First",
    dash = "m m s1 s4",
    combo = "m m m s1 s4 s3 s2", label = "Bullet Barrage, Head First, Whirlwind Drop, Vanishing Kick twice",
    options = { "m m m s3", "m m m s2", "m m m s1 s4", "m m m s4" },
    links = { 3, 2, 1, 4 }, down = { 4, 2, 3, 1 },
    guard = { 3, 2, 4 },
    approach = { { 2, 8, 15 } },
    space = { 3, 2 },
    crowd = 3,
    awk = "m m m s2 s1 s4", awkLabel = "Twin Fangs, Grand Fissure, Last Breath",
    awkApproach = { { 2, 6, 12 }, { 1, 8, 18 }, { 3, 10, 28 } },
    awkNote = "Dragon's Descent (42 s, the shortest): punches into Twin Fangs (armored, unblockable), Grand Fissure under them, and Last Breath (one use, 85%) as the last hit of that string; Earth Splitting Strike from range, it cannot hit someone right in front of you",
  },

  -- 1 Weboom, 2 Plasma Cannon, 3 Trinity Tear, 4 Twin Burst
  -- awakened: 1 Photon Edge, 2 Photon Dive, 3 Conquest, 4 Missiles
  TechProdigy = {
    desc = "Gadgets: Weboom walks them down, punches into Twin Burst, Trinity Tear as you come down, Plasma Cannon through any guard",
    bnb = "m m m s4 s3", bnbLabel = "Twin Burst into Trinity Tear",
    dash = "m m s4 s3",
    combo = "m m m s4 s1 s3 s2", label = "Twin Burst, Weboom, Trinity Tear, Plasma Cannon",
    options = { "m m m s4", "m m m s4 s3", "m m m m s3", "m m m s1" },
    links = { 4, 1 }, down = { 3, 1, 4, 2 },
    guard = { 2, 1 },
    approach = { { 1, 8, 25 }, { 2, 10, 22 }, { 3, 6, 12 } },
    space = { 4, 1 },
    crowd = 3,
    awk = "m m s1 s2", awkLabel = "two mech punches, Photon Edge, Photon Dive",
    awkApproach = { { 4, 12, 50 }, { 2, 8, 25 } },
    awkNote = "Iron Giant (86 s, 115 HP, ordinary hits do not stun it): two mech punches into Photon Edge is a true combo and Photon Edge is back every 8 s, Photon Dive on groups, Missiles from range; Conquest once, an instant kill but blockable, so only on someone downed or stuck in a move",
  },

  -- 1 Ravage, 2 Swift Sweep, 3 Collateral Ruin, 4 Spiraling Storm (counter: never in a route)
  -- awakened: 1 Stoic Bomb, 2 20-20-20 Dropkick, 3 Five Seasons, 4 Unlimited Flex Works
  KJ = {
    desc = "Fast hands, big knockback: punches into Swift Sweep, dash back in, punches into Ravage; Collateral Ruin to get people off you, Spiraling Storm on their swing",
    bnb = "m m m s2 d m m m s1", bnbLabel = "Swift Sweep, dash back in, Ravage",
    dash = "m m s1",
    combo = "m m m s2 d m m m m s3 d s1", label = "Swift Sweep, dash, four punches, Collateral Ruin, dash, Ravage",
    options = { "m m m s2", "m m m s1", "m m m s2 d m m m s1", "m m m m s3 d s1" },
    links = { 2, 1 }, down = { 2, 1, 3 },
    guard = { 2, 1, 3 },
    approach = {},
    space = { 3 },
    crowd = 3,
    awk = "m m m s2", awkLabel = "three punches into 20-20-20 Dropkick",
    awkApproach = { { 2, 6, 28 } },
    awkNote = "20 Series ends on a move: spend it on 20-20-20 Dropkick, an instant kill that goes through Death Counter and Death Blow and does not end the awakening when it misses; Unlimited Flex Works only unlocks after 700 damage dealt, Stoic Bomb only standing right on top of them",
  },

  -- 1 Infinity (toggle, switched on once), 2 Repulse, 3 Erase, 4 Attract. No awakening.
  Sorcerer = {
    desc = "Infinity on and everything kills: a four-punch string ends in a 96% Black Flash, Repulse down a straight line, Erase at range, Attract for a group",
    bnb = "m m m m s2", bnbLabel = "four punches (the last is a 96% Black Flash), Repulse to finish",
    dash = "m m m m s2",
    combo = "m m m m s2", label = "four punches, Repulse",
    options = { "m m m m s2", "m m m s2", "m m m s4" },
    links = { 2, 4, 3 }, down = { 2, 3, 4 },
    guard = { 2, 3, 4 },
    approach = { { 2, 6, 40 }, { 3, 12, 40 }, { 4, 5, 18 } },
    space = { 2, 4 },
    crowd = 4,
    awk = nil, awkLabel = nil,
    awkApproach = {},
    awkNote = "No awakening: keep Infinity switched on, nobody near you can hurt you and every move is an instant kill",
  },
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
  kit._byKey = {}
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
      mv._tool = (string.gsub(string.lower(mv.name), "[^%w]", ""))
      if mv.alias then mv._toolAlias = (string.gsub(string.lower(mv.alias), "[^%w]", "")) end
      kit._byKey[mv.key] = mv
    end
  end
  fix(kit.moves, "b")
  if kit.awakened ~= kit.moves then fix(kit.awakened, "a") end
  -- what each move does (damage, what it leaves them in, for how long)
  local kitKey = nil
  for key, k in pairs(Brain.KITS) do
    if k == kit then kitKey = key end
  end
  local data = kitKey and Brain.MOVE_DATA[kitKey] or nil
  local function facts(list)
    for i = 1, #list do
      local mv = list[i]
      local dd = data and data[mv.name] or nil
      if dd then
        for k, val in pairs(dd) do
          if mv[k] == nil then mv[k] = val end
        end
      end
      if mv.dmg == nil then mv.dmg = mv.fin and 16 or 12 end
      if mv.leaves == nil then mv.leaves = mv.ext and "stun" or "knockback" end
      if mv.stunT == nil then mv.stunT = mv.leaves == "stun" and 0.8 or 0.4 end
    end
  end
  facts(kit.moves)
  if kit.awakened ~= kit.moves then facts(kit.awakened) end
  kit.m1Dmg = kit.m1Dmg or Brain.TIMING.m1Dmg
  kit.m1Stun = kit.m1Stun or Brain.TIMING.m1Stun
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
  -- Moves on the way in, each with the distances it actually lands at
  -- ({ slot, from, to }); the style's list replaces the kit's own.
  kit.band, kit.bandAwk = {}, {}
  local function bands(src, list, into)
    local out = {}
    for i = 1, #src do
      local e = src[i]
      local slot, lo, hi = e, nil, nil
      if type(e) == "table" then slot, lo, hi = e[1], e[2], e[3] end
      local mv = list[slot]
      if mv and not mv.counter then
        out[#out + 1] = slot
        if lo or hi then into[slot] = { tonumber(lo) or 0, tonumber(hi) or mv.range or 8 } end
      end
    end
    return out
  end
  if style and type(style.approach) == "table" then kit.approach = bands(style.approach, kit.moves, kit.band) end
  if style and type(style.awkApproach) == "table" and kit.awakened ~= kit.moves then
    kit.approachAwk = bands(style.awkApproach, kit.awakened, kit.bandAwk)
  end
  -- The style as leanings, not a script: the moves its strings use get a
  -- head start when the next thing to do is chosen, and its main string says
  -- how many punches come before a move.
  kit.prior, kit.priorAwk = {}, {}
  kit.links, kit.linksAwk = {}, {}     -- moves the style throws straight after punches: they link from an M1's stun
  local function lean(spec, w, into, links)
    if type(spec) ~= "string" then return end
    local prev, nth = nil, 0
    for tok in string.gmatch(spec, "%S+") do
      if string.sub(tok, 1, 1) == "s" then
        nth = nth + 1
        local first = true
        for n in string.gmatch(string.sub(tok, 2), "%d+") do
          local slot = tonumber(n)
          local ww = w
          if nth > 1 then ww = w * 0.6 end       -- the string's first move leans most
          if not first then ww = ww * 0.5 end    -- (an "or else" move)
          if (into[slot] or 0) < ww then into[slot] = ww end
          if prev == "m" and links then links[slot] = true end
          first = false
        end
      end
      prev = tok
    end
  end
  if style then
    lean(style.bnb, 0.3, kit.prior, kit.links)
    lean(style.dash, 0.25, kit.prior, kit.links)
    for i, spec in ipairs(style.options or {}) do lean(spec, math.max(0.3 - 0.07 * (i - 1), 0.08), kit.prior, kit.links) end
    lean(style.combo, 0.1, kit.prior, kit.links)
    lean(style.awk, 0.3, kit.priorAwk, kit.linksAwk)
    local lead = 0
    for tok in string.gmatch(style.bnb or "", "%S+") do
      if tok == "m" then lead = lead + 1 else break end
    end
    -- (four means the move follows the knockdown of the 4th punch, not a stun)
    if lead >= 1 then kit.punchesFirst = math.min(lead, 4) end
    if type(style.links) == "table" then
      -- the style names its stun links itself: a move written after four
      -- punches follows a knockdown and isn't one
      kit.links = {}
      for _, slot in ipairs(style.links) do
        if kit.moves[slot] and not kit.moves[slot].counter then kit.links[slot] = true end
      end
    end
    kit.downPrior = {}
    for i, slot in ipairs(style.down or {}) do
      if kit.moves[slot] then kit.downPrior[slot] = math.max(0.35 - 0.1 * (i - 1), 0.05) end
    end
  end
  -- what goes through a raised guard, and what pushes someone off us
  kit.guardSlots, kit.spaceSlots = {}, {}
  if style then
    kit.guardSlots = bands(style.guard or {}, kit.moves, {})
    kit.spaceSlots = bands(style.space or {}, kit.moves, {})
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
    local function ok(steps, list)
      -- every move the route names has to exist in this kit (and a counter
      -- is never part of a string)
      for i = 1, #steps do
        if steps[i][1] == "skill" then
          for j = 2, #steps[i] do
            local mv = list[steps[i][j]]
            if not mv or mv.counter then return false end
          end
        end
      end
      return #steps > 0
    end
    local function install(name, spec, label, list)
      if type(spec) ~= "string" then return end
      list = list or kit.moves
      local steps = styleRoute(spec)
      if kit.noSlam then
        -- no downslam for this character: the jump and the slam become plain M1s
        for i = 1, #steps do
          if steps[i][1] == "m1jump" or steps[i][1] == "slam" then steps[i] = { "m1" } end
        end
      end
      if ok(steps, list) then
        r[name] = steps
        kit.routeLabels[name] = label
      end
    end
    install("dump", style.combo, style.label)
    install("bnb", style.bnb, style.bnbLabel)
    install("dashcombo", style.dash, "dash landed: " .. tostring(style.bnbLabel or "punches into a move"))
    if kit.awakened ~= kit.moves then install("awakened", style.awk, style.awkLabel, kit.awakened) end
  end
  kit.routes = r
  kit._prepared = true
  return kit
end

-- Looks a kit up by key, display name, the character it's based on, or the
-- game's own short name for it (the "Character" attribute TSB puts on every
-- character: "Bald", "Hunter", "Zombie", ...). Case and spaces ignored.
-- Returns the key and the kit.
function Brain.findKit(name)
  if type(name) ~= "string" then return nil, nil end
  local function norm(x) return (string.gsub(string.lower(tostring(x or "")), "[^%w]", "")) end
  local n = norm(name)
  if n == "" then return nil, nil end
  for key, kit in pairs(Brain.KITS) do
    if norm(key) == n or norm(kit.name) == n or norm(kit.based) == n or (kit.alias and norm(kit.alias) == n)
       or (kit.code and norm(kit.code) == n) then
      return key, kit
    end
  end
  -- (first names too: "Garou", "Genos", "Sonic", "Tatsumaki", "Gojo")
  for key, kit in pairs(Brain.KITS) do
    local b = norm(kit.based)
    if #n >= 4 and b ~= "" and (string.find(b, n, 1, true) or string.find(n, b, 1, true)) then return key, kit end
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
  rushRange = 26,          -- a forward dash covers about 20 studs and is seen a moment late: read it from here
  counterMath = true,      -- a counter is only thrown when the stance can be up before their hit lands (their startup, our ping)
  counterRead = true,      -- while guarding their string: the counter goes out just before their next punch is due
  counterBan = 30,         -- seconds without countering a player who punished our counter
  comboBreak = true,       -- being comboed: an opening (they left the ground, or paused) is taken to counter or dash out
  rewards = true,          -- damage dealt adds to the reward, health lost takes from it; what costs health is done less
  winReward = 25, lossPenalty = 25,   -- a win adds this much, a loss takes this much
  learnAttacks = true,     -- an animation that was followed by us losing health is remembered as an attack (how far, how fast, through a guard or not)
  readLeaps = true,        -- someone in the air and coming at us is doing a leaping move (a slam, a dive, a jumping grab)
  guardWalk = false,       -- walk in behind the guard against someone who has dashed in before (off: it guarded far too much)
  idleGuard = false,       -- guard while our own string is on cooldown and they stand in reach (off: guard only what is thrown)
  useDownslam = false,     -- jump-timed strings (3 M1s, jump, M1). Off: the timing doesn't hold up in the live game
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
  readCounters = false,    -- guess a counter stance from a stand-still animation (off: it backed the AI off players who weren't countering)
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
  dashFirst = true,        -- the way in is a forward dash thrown at the right distance (it lands the first hit)
  dashMin = 7, dashMax = 18,   -- that distance, in studs
  dodgeFirst = true,       -- the first swing of a string is side-dashed, not guarded (then punished); no dash: guard
  cautionHp = 0.35,        -- under this share of health: push them off with the style's space move, go in on openings
  dumpFailed = true,       -- a combo that failed once on a player is not tried on them again for routeFailTime
  routeFailTime = 25,
  rateThem = true,         -- rate each player (weak / average / strong) and fight them accordingly
  readKit = true,          -- an unnamed animation from a known character, in reach of one of its moves, is read as that move
  watchBack = true,        -- anyone closing in from the side or behind while we fight is treated as an enemy
  sneakRange = 11,
  wallNear = 5,            -- a wall this close with them on the open side, while they are landing hits: get out
  wakePunch = true,        -- punch through their punches in the half second of stun immunity after standing up
  freeChoice = true,       -- no script: each moment it picks between the next punch and every ready move (see _choose)
  punchesFirst = 2,        -- punches that have to land before a move is chosen (a style can say otherwise)
  chooseMin = 0.45,        -- a move is only chosen when it is at least this likely to land
  freePunches = 3,         -- punches thrown before one has to be seen landing (see _punchOK)
  probeWait = false,       -- wait for each verdict before the next unconfirmed punch
  probeGap = 0.45, probeGrow = 0.1,  -- seconds between lone probes while nothing lands, and how it grows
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
  self.hitTry, self.hitOld = nil, nil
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
  self.routeFail = self.routeFail or {}     -- combos that failed on each opponent, and when
  self.moveBook = self.moveBook or {}       -- per opponent, per move: thrown and landed (kept across resets, saved)
  self.atkBook = self.atkBook or {}         -- animations that have hit us: what each one does (kept across resets, saved)
  self.rewards = self.rewards or { n = 0, got = 0, hit = 0, win = 0, hurt = 0, loss = 0, dealt = 0, lost = 0 }   -- (saved)
  self.defBook = self.defBook or {}         -- per player, per answer (dodge, block, counter): tried, and came out unhurt (saved)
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
  -- A move whose tool isn't on the hotbar right now can't be pressed: an
  -- awakening that swaps weapon sets (Undying Hero's axe and pistols), or a
  -- move list that isn't the one the game is showing. (Only when the host
  -- sends the tools it sees, and at least one of this list's moves is there.)
  if self.toolsOk and me and me.tools then
    local mv = self.kit._byKey and self.kit._byKey[key]
    if mv and mv._tool and not me.tools[mv._tool] and not (mv._toolAlias and me.tools[mv._toolAlias]) then return false end
  end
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
--   myHit    our punches that hurt them      myBlocked our punches they guarded
--   myMiss   our punches they got out of     whiffs    swings of theirs that hit air
--   rushes   times they came at us with a forward dash
--   beatMe   times they killed us            iBeat     times we killed them
--   caution  0..1, up when they beat us, down when we beat them
--------------------------------------------------------------------------------
function Brain:_profile(name)
  name = tostring(name or "?")
  local p = self.profiles[name]
  if not p then
    p = { seen = 0, swings = 0, blocks = 0, counters = 0, dashes = 0, landed = 0, tookHits = 0,
          myHit = 0, myBlocked = 0, myMiss = 0, whiffs = 0, rushes = 0, beatMe = 0, iBeat = 0, caution = 0 }
    self.profiles[name] = p
  end
  if p.myMiss == nil then p.myMiss = 0 end
  if p.whiffs == nil then p.whiffs = 0 end
  if p.rushes == nil then p.rushes = 0 end
  return p
end

-- HOW GOOD ARE THEY? Worked out from what this player has done so far (and
-- saved with the training): how much of our offense they stop (guarding it,
-- or not being there), and how much of their own lands.
--   kind    "unknown" (too little seen), "weak", "average" or "strong"
--   blocks  share of our punches they guarded     dodges  share they got out of
--   acc     share of their swings that landed
function Brain:_rate(p)
  local r = { kind = "unknown", blocks = 0, dodges = 0, acc = 0, n = 0 }
  if not p then return r end
  local mine = p.myHit + p.myBlocked + (p.myMiss or 0)
  r.n = mine
  if mine >= 6 then
    r.blocks = p.myBlocked / mine
    r.dodges = (p.myMiss or 0) / mine
  end
  local theirs = p.landed + (p.whiffs or 0)
  if p.swings >= 6 then r.acc = clamp(p.landed / math.max(p.swings, theirs, 1), 0, 1) end
  if mine < 6 and p.swings < 6 then return r end
  local def = r.blocks + r.dodges
  local score = 0.6 * def + 0.4 * r.acc + 0.15 * (p.caution or 0)
  if score < 0.22 then r.kind = "weak" elseif score < 0.45 then r.kind = "average" else r.kind = "strong" end
  return r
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
  return { v = 2, profiles = self.profiles, routeBook = self.routeBook, moveBook = self.moveBook, atkBook = self.atkBook,
           rewards = self.rewards, defBook = self.defBook,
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
  if type(t.rewards) == "table" then
    for _, k in ipairs({ "n", "hit", "win", "hurt", "loss", "dealt", "lost" }) do
      if fin(t.rewards[k]) and t.rewards[k] >= 0 then self.rewards[k] = t.rewards[k] end
    end
    if fin(t.rewards.got) then self.rewards.got = t.rewards.got end      -- (the total can be below zero)
  end
  if type(t.defBook) == "table" then
    for key, book in pairs(t.defBook) do
      if type(key) == "string" and type(book) == "table" then
        local mine = self.defBook[key] or {}
        self.defBook[key] = mine
        for kind, e in pairs(book) do
          if type(kind) == "string" and type(e) == "table" and fin(e.n) and fin(e.ok) and e.n >= 0 and e.ok >= 0 then
            mine[kind] = { n = e.n, ok = math.min(e.ok, e.n), cost = fin(e.cost) and clamp(e.cost, 0, 100) or 0 }
          end
        end
      end
    end
  end
  if type(t.atkBook) == "table" then
    local n = 0
    for id, e in pairs(t.atkBook) do
      if n < 300 and type(id) == "string" and type(e) == "table" and fin(e.hits) and fin(e.n) and e.hits >= 0 then
        self.atkBook[id] = { n = math.max(e.n, 1), hits = e.hits, dmg = fin(e.dmg) and e.dmg or 0,
          reach = fin(e.reach) and clamp(e.reach, 0, 40) or 6, delay = fin(e.delay) and clamp(e.delay, 0.05, 1.6) or 0.3,
          thru = fin(e.thru) and e.thru or 0, air = fin(e.air) and e.air or 0,
          name = type(e.name) == "string" and e.name or nil, kit = type(e.kit) == "string" and e.kit or nil }
        n = n + 1
      end
    end
  end
  if type(t.moveBook) == "table" then
    for key, book in pairs(t.moveBook) do
      if type(key) == "string" and type(book) == "table" then
        local mine = self.moveBook[key] or {}
        self.moveBook[key] = mine
        for mn, e in pairs(book) do
          if type(mn) == "string" and type(e) == "table" and fin(e.n) and fin(e.hit) and e.n >= 0 and e.hit >= 0 then
            mine[mn] = { n = e.n, hit = math.min(e.hit, e.n) }
          end
        end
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
           weights = self.net:count(), samples = self.netSamples, steps = self.net.steps, acc = self.netAcc,
           attacks = (function()
             local n = 0
             for _ in pairs(self.atkBook) do n = n + 1 end
             return n
           end)(), hitsTaken = self.stats.hitsTaken or 0, rewards = self.rewards }
end

-- REWARDS. Damage it deals adds to its reward, point for point. Health it
-- loses takes from it, point for point. A win adds winReward, a loss takes
-- lossPenalty. The total is shown and saved, and every choice is judged by
-- what it earned or cost afterwards:
--   * a move thrown at a player: did it land (_noteMove)
--   * an answer to their attack (dodge, guard, counter): the health it cost
--     us in the 0.8 s after (_defOpen / _defWorth). Against each player the
--     answer that keeps costing health gives way to the one that doesn't.
--   * a forward dash in: three in a row that cost health, and it stops
--     opening with the dash against that player for a while.
function Brain:_reward(what, r)
  local R = self.rewards
  R.n = R.n + 1
  R.got = R.got + r
  R[what] = (R[what] or 0) + 1
  if what == "hit" then R.dealt = (R.dealt or 0) + r
  elseif what == "hurt" then R.lost = (R.lost or 0) - r end
  self.trainingDirty = true
  -- (a win or a loss is saved at once; everything else waits for the next timed save)
  if what == "win" or what == "loss" then self.trainingUrgent = true end
end

-- an answer to their attack is on its way: what it cost is read 0.8 s later
function Brain:_defOpen(src, kind, now, me)
  if not self.cfg.rewards or not src or me.hp == nil then return end
  self:_defClose(now, me)
  self.defTry = { key = tostring(src.class or src.name or src.id), kind = kind, t = now, hp = me.hp }
end
function Brain:_defClose(now, me)
  local d = self.defTry
  if not d then return end
  self.defTry = nil
  local book = self.defBook[d.key]
  if not book then
    book = {}
    self.defBook[d.key] = book
  end
  local e = book[d.kind]
  if not e then
    e = { n = 0, ok = 0, cost = 0 }
    book[d.kind] = e
  end
  local lost = 0
  if me.hp ~= nil and me.hp < d.hp then lost = d.hp - me.hp end
  e.n = e.n + 1
  if lost < 0.5 then e.ok = e.ok + 1 end
  e.cost = (e.cost or 0) + (lost - (e.cost or 0)) / math.min(e.n, 6)     -- health lost per use, lately
  if e.n > 12 then e.n, e.ok = e.n * 0.75, e.ok * 0.75 end              -- old tries fade
  self.trainingDirty = true
end
-- what an answer has been worth against this player: 1 when it costs
-- nothing, down to 0 when it costs 12 health or more each time (1 until it
-- has been tried twice)
function Brain:_defWorth(src, kind)
  if not self.cfg.rewards or not src then return 1 end
  local book = self.defBook[tostring(src.class or src.name or src.id)]
  local e = book and book[kind]
  if not e or e.n < 2 then return 1 end
  return 1 - clamp((e.cost or 0) / 12, 0, 1)
end

-- THE ATTACKS THAT HIT US. Every time our health drops, the animation the
-- attacker started just before is written down under its id: how far away
-- they were when it began, how long it took to land, how much it took off
-- us, whether it came through our guard, whether they were in the air. The
-- next time anyone starts that animation it is no longer "something
-- unknown": it is an attack with that reach and that timing, guarded or
-- dodged as what it is. Saved with the training.
function Brain:_learnAttack(o, loss, now, me)
  local m = o._m
  local la = m and m.lastAnim
  if not la then return end
  local book = self.atkBook
  local e = book[la.id]
  if not e then
    local count = 0
    for _ in pairs(book) do count = count + 1 end
    if count >= 300 then return end
    e = { n = 1, hits = 0, dmg = 0, reach = 0, delay = 0.3, thru = 0, air = 0 }
    book[la.id] = e
  end
  e.hits = e.hits + 1
  local k = math.min(e.hits, 5)
  e.dmg = e.dmg + (loss - e.dmg) / k
  if la.d + 1 > e.reach then e.reach = math.min(la.d + 1, 40) end
  local took = clamp(now - la.t - (self.lat or 0) * 0.5, 0.05, 1.6)
  e.delay = e.delay + (took - e.delay) / k
  if self.blocking then e.thru = e.thru + 1 end
  if la.air then e.air = e.air + 1 end
  e.name = la.name or e.name
  e.kit = o.kit or e.kit
  -- how it got us
  local how = "in the open"
  local behind = me.look and fin(me.look.x) and fin(me.look.z) and (me.look.x * o._ux + me.look.z * o._uz) < -0.2
  if self.blocking and not behind then how = "through the guard"
  elseif behind then how = "from behind"
  elseif me.stunned or me.ragdolled then how = "in their combo"
  elseif now < self.lockUntil or now - self.lastM1 < 0.4 then how = "while attacking (theirs landed first)"
  elseif la.air then how = "from the air" end
  local what = e.name
  if not what then
    what = "an attack it couldn't name"
    if o._kit then what = "one of " .. tostring(o._kit.name) .. "'s attacks" end
  end
  self.lastHitBy = { who = o.name, what = what, dmg = loss, t = now, how = how, id = la.id }
  self.stats.hitsTaken = (self.stats.hitsTaken or 0) + 1
  self.hitHow = self.hitHow or {}
  self.hitHow[how] = (self.hitHow[how] or 0) + 1
  self.trainingDirty = true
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
        -- what they are doing (the move by name when it is known or read
        -- from their character), who they play, their ping, how far above us
        doing = o.attacking and (o.moveName or (o.action == "m1" and "punch") or o.action) or nil,
        kit = o._kit and o._kit.name or nil, ping = o.ping, dy = (o.pos.y or 0) - ((self._me and self._me.pos.y) or 0),
      }
    end
  end
  out.obstacles = self.obstacles
  out.hazards = self.hazards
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
  if a == "counter" then m.hasCounter, m.sawCounter = true, true end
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
    -- nothing was thrown, so there is nothing to judge
    local h = self.hitTry
    if h and not h.judged and abs(h.t - p.t) < 0.02 then h.judged = true end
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
    if sw and (sw.what == "swing" or sw.what == "whiff") and start - sw.inst < 0.75 then n = sw.n + 1 end
    sw = { inst = start, n = n, what = "swing" }
    m.swing = sw
    local h = self:_tryAt(o.id, start, lat)
    if guess and h then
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
        if m.prof then m.prof.whiffs = (m.prof.whiffs or 0) + 1 end
      end
    end
  end
  if not guess and o.moveName and o._kit and not sw.booked then
    sw.booked = true
    local list = o._kit.moves or {}
    if o.awakened and o._kit.awakened then list = o._kit.awakened end
    for i = 1, #list do
      if list[i].name == o.moveName then
        m.moveCd = m.moveCd or {}
        m.moveCd[o.moveName] = sw.inst + (tonumber(list[i].cd) or 12)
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
    -- KNOWING THE CHARACTER. An animation that can't be named, from someone
    -- whose character is known, who is free, looking at us and inside the
    -- reach of one of that character's moves that isn't cooling down: it is
    -- read as that move, the most dangerous one that fits, and answered as
    -- that move is answered (a guard, or a dash when a guard doesn't stop it).
    -- AN ANIMATION THAT HAS HIT US BEFORE (the attack book): an attack with
    -- the reach and timing it showed then, through a guard if that is how it
    -- got us. (One seen many times that only ever hit once is left alone.)
    local known = nil
    if self.cfg.learnAttacks and sw.what == "swing" and o.animId ~= nil then known = self.atkBook[tostring(o.animId)] end
    if known and known.hits >= 1 and known.hits * 5 >= known.n and (o._facing or 0) > 0.3
       and age < (known.delay or 0.3) + 0.45 then
      o.attacking, o.attackKind = true, "melee"
      o.attackRange = math.max(known.reach or 6, 5)
      o.moveName = o.moveName or known.name or "an attack that hit it before"
      o.moveLearned = true
      if (known.thru or 0) >= 1 and (known.thru or 0) * 2 >= known.hits then o.attackUnblockable = true end
      if not sw.learnedSeen then
        sw.learnedSeen = true
        self.stats.learnedReads = (self.stats.learnedReads or 0) + 1
      end
      return
    end
    local mv = nil
    if self.cfg.readKit and sw.what == "swing" and o.action == "skill" then mv = self:_likelyMove(o, m, sw, now) end
    if mv and age < (mv.windup or 0.2) + 0.8 then
      o.attacking, o.attackRange = true, mv.range
      o.attackKind = "melee"
      if mv.projectileSpeed then o.attackKind = "ranged" end
      o.moveName, o.moveGuess = mv.name, true
      if mv.unblockable or mv.grab or mv.breaksGuard then o.attackUnblockable = true end
      if mv.armor then o.attackArmor = true end
      return
    end
    -- (the action goes too: left in place it was booked as a swing, and one
    -- unknown animation made an onlooker an attacker for four seconds)
    o.attacking, o.attackKind, o.attackRange, o.action = false, nil, nil, nil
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

-- Which of their character's moves an unnamed animation most likely is: one
-- they could be using now (not a counter or a toggle, not one we saw them
-- use within its cooldown) that reaches us from where they stand. The most
-- dangerous first: one a guard doesn't stop, then the hardest hitting. The
-- pick is remembered for that animation and its cooldown is booked, so the
-- next unnamed animation is read as another of their moves.
function Brain:_likelyMove(o, m, sw, now)
  local kit = o._kit
  if not kit or (o._facing or 0) < 0.5 or o.ragdolled or o.stunned then return nil end
  if sw.kitMove ~= nil then return sw.kitMove or nil end
  local list = kit.moves or {}
  if o.awakened and kit.awakened then list = kit.awakened end
  m.moveCd = m.moveCd or {}
  local best, bestV = nil, -1
  for i = 1, #list do
    local mv = list[i]
    if mv and not mv.counter and not mv.buff and (m.moveCd[mv.name] or 0) <= sw.inst
       and o._d <= (tonumber(mv.range) or 8) + 1.5 then
      local v = (tonumber(mv.dmg) or 12) / 20
      if mv.unblockable or mv.grab or mv.breaksGuard then v = v + 2 end
      if v > bestV then best, bestV = mv, v end
    end
  end
  sw.kitMove = best or false
  if best then
    m.moveCd[best.name] = sw.inst + (tonumber(best.cd) or 12)
    self.stats.kitReads = (self.stats.kitReads or 0) + 1
  end
  return best
end

-- LEAPING MOVES: the user jumps or dives at you and comes down on you with
-- a slam, a kick or a grab (Brutal Demon's Grand Slam, Monster Form's Doom
-- Dive, Martial Artist's Whirlwind Drop and Head First, Destructive Cyborg's
-- Jet Dive, Undying Hero's Sky High). Seen as someone in the air and coming
-- at us. Returns the one of their character's that is up, if any.
local LEAPS = { ["Grand Slam"] = true, ["Doom Dive"] = true, ["Whirlwind Drop"] = true, ["Head First"] = true,
                ["Jet Dive"] = true, ["Sky High"] = true }
function Brain:_theirLeap(o, now)
  local kit, m = o._kit, o._m
  if not kit or not m then return nil end
  local list = kit.moves or {}
  if o.awakened and kit.awakened then list = kit.awakened end
  for i = 1, #list do
    local mv = list[i]
    if mv and LEAPS[mv.name] and ((m.moveCd and m.moveCd[mv.name]) or 0) <= now then return mv end
  end
  return nil
end

-- Their most dangerous move that is up and reaches us from where they stand
-- (for the label, and for not walking into it).
function Brain:_theirReach(o, now)
  local kit, m = o._kit, o._m
  if not kit or not m then return nil end
  local list = kit.moves or {}
  if o.awakened and kit.awakened then list = kit.awakened end
  local best = nil
  for i = 1, #list do
    local mv = list[i]
    if mv and not mv.counter and not mv.buff and ((m.moveCd and m.moveCd[mv.name]) or 0) <= now then
      if not best or (tonumber(mv.range) or 8) > (tonumber(best.range) or 8) then best = mv end
    end
  end
  return best
end

-- Did our last hit land? Their health says so. On a host that can't read a
-- guard or a stun directly (snap.guessing), two things are worked out here:
--   * health dropped as our hit was due -> they are in hitstun for a moment
--   * two punches in reach in a row with no damage, and they face us -> they
--     are blocking: stop feeding the guard and break it (downslam, grab, a
--     dash round the back)
function Brain:_judgeHit(o, m, now, lat)
  if not m then return end
  local a, b = self.hitOld, self.hitTry
  if a and (a.judged or a.id ~= o.id) then a = nil end
  if b and (b.judged or b.id ~= o.id) then b = nil end
  if not a then a, b = b, nil end          -- a = the oldest one still open
  if not a then return end
  if o.hp == nil or a.hp == nil then
    a.judged = true
    if b then b.judged = true end
    return
  end
  if o.hp < a.hp - 0.01 then
    -- their health dropped: the oldest punch in the air takes the credit, a
    -- later one needs a further drop of its own
    a.judged, a.hit = true, true
    self:_reward("hit", clamp(a.hp - o.hp, 0, 100))      -- the damage it did is the reward
    if b then b.hp = o.hp end
    m.noDmg, m.dry = 0, 0
    m.hitByMeT = now
    -- how long it took, press to their health dropping: measured, not assumed
    local took = now - a.t
    if not a.skill and took > 0.02 and took < 1.2 then
      if self.hitDelay then self.hitDelay = self.hitDelay * 0.8 + took * 0.2 else self.hitDelay = took end
    end
    -- when the stun from it ends (the hit landed about half a ping before it showed)
    local T = Brain.TIMING
    local stun = a.stunT
    if not stun then
      if a.skill then
        stun = T.moveStun
      else
        stun = self.kit.m1Stun or T.m1Stun
        if a.n == 3 then stun = math.max(stun, T.m1StunThird) end
      end
    end
    m.stunEnd = now - lat * 0.5 + stun
    m.hitKind = a.kind or (a.skill and "move" or "m1")
    if not a.skill then
      if now - (m.strT or -100) > self.kit.comboReset then m.strHits = 0 end
      m.strHits = (m.strHits or 0) + 1
      m.strT = now
    elseif a.kind == "move" then
      m.strHits = 0            -- a move landed: the punches before the next one start again
      if a.anim and self.liveGame then
        -- (in the live game: the test arena's moves have their own lengths)
        -- it runs its whole course now (the wiki's clip length, a little
        -- short of it): nothing else can be pressed until it is over, and
        -- a stun it leaves starts at its end, not at its first hit
        local over = a.t + math.min(a.anim, 9) * 0.8
        if over > self.lockUntil then self.lockUntil = over end
        if a.leaves == "stun" then m.stunEnd = over + stun end
      end
    end
    if a.name then self:_noteMove(o, a.name, true) end
    if m.prof then m.prof.myHit = m.prof.myHit + 1 end
    self.stats.hitsSeen = (self.stats.hitsSeen or 0) + 1
    return
  end
  local reach = self.kit.m1Range
  for pass = 1, 2 do
    local h = a
    if pass == 2 then h = b end
    local wait = 0
    if h then
      wait = lat + h.wind + 0.3
      -- (with the delay measured, the verdict doesn't have to wait as long)
      if not h.skill and self.hitDelay then wait = clamp(self.hitDelay * 1.5 + 0.12, 0.25, wait + 0.15) end
    end
    if h and now - h.t > wait then
      h.judged = true
      if h.name then self:_noteMove(o, h.name, false) end
      if not h.skill then
        -- a punch with nothing to show for it. Every one counts toward the
        -- "dry" run that slows the punching down (see _punchOK).
        m.dry = (m.dry or 0) + 1
        m.dryT = now
        if h.d > reach or (o._d or 0) > reach + 0.6 or o.ragdolled then
          -- thrown from too far, or they weren't there any more (or were
          -- down): it hit air. A miss says nothing about a guard.
          m.missed = (m.missed or 0) + 1
          m.missT = now
          m.dryKind = "miss"
          if m.prof then m.prof.myMiss = (m.prof.myMiss or 0) + 1 end
          self.stats.misses = (self.stats.misses or 0) + 1
        else
          if now - (m.noDmgT or -100) > 1.5 then m.noDmg = 0 end     -- old ones don't add up to a guard
          m.noDmg = (m.noDmg or 0) + 1
          m.noDmgT = now
          m.dryKind = "guard"
          if m.prof then m.prof.myBlocked = m.prof.myBlocked + 1 end
        end
      end
    end
  end
end

-- THE MOVE BOOK: per opponent, how often each move has been thrown at them
-- and how often it took health off them. A move that keeps missing on this
-- player counts for less the next time one is chosen: that is the AI
-- correcting its own mistakes.
function Brain:_noteMove(o, name, hit)
  local key = tostring(o.class or o.name or o.id)
  local book = self.moveBook[key]
  if not book then
    book = {}
    self.moveBook[key] = book
  end
  local e = book[name]
  if not e then
    e = { n = 0, hit = 0 }
    book[name] = e
  end
  e.n = e.n + 1
  if hit then e.hit = e.hit + 1 end
  if e.n > 12 then e.n, e.hit = e.n * 0.75, e.hit * 0.75 end     -- old tries fade: they can change
  self.trainingDirty = true
end

-- 1 for a move never thrown at them or one that always lands; one miss
-- halves it, two in a row and it is a third.
function Brain:_trust(o, name)
  local book = self.moveBook[tostring(o.class or o.name or o.id)]
  local e = book and book[name]
  if not e then return 1 end
  return (e.hit + 1) / (e.n + 1)
end

-- Seconds they stay stunned from here, as far as it can be told: from the
-- time our last hit landed and what that hit does (Brain.TIMING, move data).
function Brain:_stunLeft(tgt, now)
  if tgt.ragdolled then return 0 end
  local m = tgt._m
  local e = m and m.stunEnd
  if e and e > now then return e - now end
  if tgt.stunned then return 0.3 end
  return 0
end

-- A new punch or move goes in the air. The one before it stays open until
-- its own verdict is in (at the pace of a string a punch is thrown before the
-- last one's damage can show).
function Brain:_newTry(t)
  local old = self.hitTry
  if old and not old.judged then
    local older = self.hitOld
    if older and not older.judged then older.judged = true end   -- three in the air: the oldest goes uncounted
    self.hitOld = old
  end
  self.hitTry = t
end

-- The try of ours whose hit was due when something of theirs began at `start`.
function Brain:_tryAt(id, start, lat)
  for pass = 1, 2 do
    local h = self.hitTry
    if pass == 2 then h = self.hitOld end
    if h and h.id == id and start - h.t > -0.01 and start - h.t < lat + h.wind + 0.45
       and h.d <= self.kit.m1Range + 1.5 then
      return h
    end
  end
  return nil
end

-- PUNCH, CHECK, PUNCH. May another punch be thrown at this player?
--   * our last verdict was a hit (their health dropped), or the host says
--     they are stunned: yes, the string goes on at full pace
--   * nothing confirmed: the opening two go out. After that every punch
--     waits for the verdict on the one before it, and while nothing lands
--     the pace drops (0.5 s between probes, then 0.6 ... 0.9 s). After
--     misses the probe also has to be well inside reach where they will be.
--     The 4th punch of a string (the one that stuns whoever throws it at
--     nothing) is never thrown unconfirmed.
--   * the first probe that lands puts the full combo back
-- Returns ok, the reason when not, and true when the punch is a lone probe.
function Brain:_punchOK(me, tgt, now, lat)
  local cfg, kit = self.cfg, self.kit
  local m = tgt._m
  if not cfg.confirmHits or not m or tgt.hp == nil then return true end
  -- stunned, or stuck in the end lag of something that missed: an opening
  -- is always punched
  if tgt.stunned or tgt.recovering then return true end
  local dry = m.dry or 0
  if dry > 0 and now - (m.dryT or -100) > 3 then dry = 0; m.dry = 0 end   -- old news
  if dry == 0 and now - (m.hitByMeT or -100) < 0.9 then return true end
  local fly = 0
  local h = self.hitTry
  if h and h.id == tgt.id and not h.judged and not h.skill then fly = fly + 1 end
  h = self.hitOld
  if h and h.id == tgt.id and not h.judged and not h.skill then fly = fly + 1 end
  local live = now - self.lastM1 <= kit.comboReset
  if self.combo >= 3 and live then
    if fly > 0 then return false, "checking the last punch landed" end
    return false, "not throwing the finisher at nothing"
  end
  local freeN = cfg.freePunches or 2
  if dry + fly < freeN then return true end
  if fly > 0 and cfg.probeWait ~= false then return false, "checking the last punch landed" end
  local gap = (cfg.probeGap or 0.5) + (cfg.probeGrow or 0.1) * math.min(dry - freeN, 4)
  if now - self.lastM1 < gap then
    return false, "the last " .. dry .. " punches didn't land: taking a look before the next"
  end
  if m.dryKind == "miss" then
    local px, pz = self:_predict(tgt, m, lat + (kit.m1Windup or 0.12))
    if hyp(px - me.pos.x, pz - me.pos.z) > kit.m1Range - 0.5 then
      return false, "they keep slipping out of reach: getting closer first"
    end
  end
  return true, nil, true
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
  if now < (m.hostileUntil or -100) then return true end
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
          self:_reward("win", self.cfg.winReward or 25)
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
            local kc, kr = false, false
            for j = 1, #list do
              if list[j].counter then kc = true end
              if list[j].reflects then kr = true end
            end
            m.hasCounter = kc or m.sawCounter == true
            m.reflects = kr
          end
          if o.animId ~= nil and fin(o.actionT) and (m.lastAnim == nil or m.lastAnim.t ~= o.actionT) then
            m.lastAnim = { id = tostring(o.animId), t = o.actionT, d = d, air = ((o.pos.y or 0) - (me.pos.y or 0)) > 3,
                           name = o.moveName, sure = o.actionSure ~= false }
            local known = self.atkBook[m.lastAnim.id]
            if known then known.n = known.n + 1 end
          end
          self:_judgeHit(o, m, now, self.lat or 0)
          self:_vet(o, m, me, now, self.lat or 0)
          if snap.guessing then
            -- (a move known for sure that has armor, or that began after our
            -- hit, is not erased by that hit: armor means the punch did
            -- damage and stopped nothing)
            local through = o.attacking and o.actionSure
                            and (o.attackArmor or (o.actionT or -100) > (m.hitByMeT or -100))
            if now < (m.stunEnd or -100) and not o.ragdolled and not through then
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
    self.hitMeT = now
    self:_reward("hurt", -clamp(loss, 0, 100))            -- health lost comes off the reward
    -- whoever started an animation most recently (and not a flinch from a
    -- hit of ours) is the one that did it: that animation is an attack
    if self.cfg.learnAttacks then
      local best, bestT = nil, -HUGE
      for i = 1, #foes do
        local o = foes[i]
        local la = o._m.lastAnim
        local sw = o._m.swing
        local flinch = sw ~= nil and la ~= nil and sw.inst == la.t and sw.what == "react"
        if la and not flinch and o._d < 30 and now - la.t > 0.03 and now - la.t < 1.8 and la.t > bestT then
          best, bestT = o, la.t
        end
      end
      if best then
        self:_learnAttack(best, loss, now, me)
        if not culprit then culprit = best end
      end
    end
    if not culprit then
      -- (not on whoever happens to be nearest: a shot that lands after its
      -- animation, an effect or a fall made a passer-by the target)
      local c = foes[1]
      if c and (c.id == self.targetId or (c._d < 8 and (c._facing or 0) > 0.2)) then culprit = c end
    end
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
      -- (a run is 16 to 25 studs a second, a dash about 60: anything over 30
      -- straight at us is a dash, and one the game marks as a dash only has
      -- to be coming our way)
      local rush = (o._d < 9 and o._facing > 0.6 and closing > 24)
        or (o._d < (cfg.rushRange or 26) and o._facing > 0.5 and (closing > 30 or (dashing and closing > 6)))
      -- IN THE AIR AND COMING AT US: a leaping move. Faster than any run it
      -- is one whoever they play; slower, it is one when their character
      -- has such a move and it isn't cooling down (a plain running jump
      -- from anyone else is left alone).
      local up = (o.pos.y or 0) - (me.pos.y or 0)
      local vy = 0
      if o.vel and fin(o.vel.y) then vy = o.vel.y end
      local air = up > 3 or vy > 15
      local leap = nil
      if cfg.readLeaps and air and o._facing > 0.4 and o._d < 30 then
        local lm = self:_theirLeap(o, now)
        if closing > 24 or (lm and closing > 8 and o._d <= (tonumber(lm.range) or 10) + 10) then
          leap = { kind = "leap", src = o, d = o._d, name = lm and lm.name or nil,
                   hard = lm ~= nil and (lm.unblockable or lm.grab) and true or false }
        end
      end
      if leap and self:_noticed("l" .. tostring(o.id), now) then
        local score = 10 - o._d * 0.2
        if score > bestScore then
          bestScore = score
          best = leap
          if leap.name and o._m then
            -- that move is spent: the next time they are in the air it is something else
            o._m.moveCd = o._m.moveCd or {}
            if now - (o._m.leapT or -100) > 1.5 then
              local lm = self:_theirLeap(o, now)
              if lm then o._m.moveCd[lm.name] = now + (tonumber(lm.cd) or 15) end
            end
            o._m.leapT = now
          end
        end
        rush = false
      end
      if rush then
        -- this player dashes in: remembered (and saved), so the next one is expected
        local mm = o._m
        if now - (mm.rushT or -100) > 1.5 then
          mm.rushN = (mm.rushN or 0) + 1
          if mm.prof then mm.prof.rushes = (mm.prof.rushes or 0) + 1 end
        end
        mm.rushT = now
      end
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
    self:_newTry({ id = ht.id, t = now, d = ht._d, wind = self.kit.m1Windup or 0.12, hp = ht.hp, n = self.combo + 1 })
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
  -- (a counter stance or a toggle hits nobody: a friend nearby doesn't hold it)
  if not mv.counter and not mv.buff and self:_friendInWay(me, mv.range or 8, aimX, aimZ) then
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
    self:_newTry({ id = ht.id, t = self.now, d = math.min(ht._d, self.kit.m1Range), wind = (mv.windup or 0.2) + 0.3,
                   hp = ht.hp, skill = true, kind = "move", name = mv.name, stunT = mv.stunT,
                   anim = mv.anim, leaves = mv.leaves })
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
    if mv.grab or mv.unblockable or mv.breaksGuard then breaks = breaks + 1 end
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
-- FREE CHOICE. No script. With them in reach, every moment is a choice
-- between the next punch and each move that is ready, and the one worth most
-- is taken:
--     chance it lands  x  the damage it does  x  how it has done on this player
--   * chance: while they are stunned by a hit of ours, a move that comes out
--     before that stun ends (its startup plus half the ping against the time
--     the stun has left) lands for sure. One that comes out later only lands
--     if they don't answer it: what this player usually does (guards, slips)
--     sets that chance.
--   * damage: each move's own (Brain.MOVE_DATA), more if it keeps them there
--     for further punches, more again if it finishes them.
--   * record: a move that has missed on this player counts for less (_trust).
-- The character's style only leans the choice (kit.prior): its strings are
-- options, not orders. Returns slot, aim x, aim z, text for the label.
--------------------------------------------------------------------------------
function Brain:_choose(me, tgt, moves, now, lat, stunLeft)
  local cfg, kit = self.cfg, self.kit
  local m = tgt._m
  if not cfg.useSkills or not m then return nil end
  local rt = nil
  if cfg.rateThem and m.prof then rt = self:_rate(m.prof) end
  local prior, links = kit.prior, kit.links
  if moves == kit.awakened and moves ~= kit.moves then prior, links = kit.priorAwk, kit.linksAwk
  elseif tgt.ragdolled and kit.downPrior then prior = kit.downPrior end       -- a body on the ground: the style's own order for that
  local best, bestV, bestP, bx, bz = nil, 0, 0, nil, nil
  local notes = {}
  for slot = 1, #moves do
    local mv = moves[slot]
    if mv and not mv.counter and not mv.buff and self:_isReady(mv.key, me)
       and tgt._d <= (mv.range or 8) + 0.5 and tgt._d >= (mv.minRange or 0) then
      local p0, px, pz = self:_weigh(me, tgt, mv, lat)
      local p = p0
      -- when it would reach them: the measured delay from our press to our
      -- character starting it (half the ping until that has been measured),
      -- then the move's own startup
      local arrive = (self.inLag or lat * 0.5) + (mv.startup or mv.windup or 0.2)
      if tgt.ragdolled then
        p = mv.hitsRagdoll and 0.9 or 0.05
      elseif stunLeft > 0 and arrive <= stunLeft + 0.05 then
        p = 0.95                                 -- out before their stun ends: it can't be answered
      elseif stunLeft > 0 and links and links[slot] and m.hitKind ~= "move" then
        p = 0.9                                  -- the character's own follow-up to punches (the stun figure is an estimate)
      else
        -- they are free by the time it comes out: it lands if they let it
        local escape = 0.45
        if rt and rt.kind ~= "unknown" then
          local guards = rt.blocks
          if mv.unblockable or mv.breaksGuard or mv.grab then guards = 0 end
          escape = clamp(0.2 + rt.dodges + guards, 0.1, 0.9)
        end
        p = math.min(p0, 1 - escape)
        if tgt.recovering then p = math.max(p, math.min(p0, 0.8)) end   -- stuck in their own end lag
        -- their ping (the game shows it): a move that arrives sooner than
        -- they can see it and answer can't be guarded or dodged on reaction
        if fin(tgt.ping) and tgt.ping > 0 and arrive < 0.22 + tgt.ping then p = math.max(p, math.min(p0, 0.75)) end
      end
      local dmg = mv.dmg or 12
      local v = p * dmg * self:_trust(tgt, mv.name)
      if mv.leaves == "stun" then v = v + p * 2 * (kit.m1Dmg or 3.5)         -- it keeps them there: punches follow
      elseif not mv.far then v = v + p * (kit.m1Dmg or 3.5) end              -- they end up next to us
      if not tgt.blocking and mv.dmgFar and tgt._d > 9 then v = v - p * (dmg - mv.dmgFar) end   -- weaker from range
      -- one step ahead: what it sets up. A move that leaves them standing
      -- stunned or down beside us is worth part of the best thing that can
      -- follow (anything after a stun; after a launch or a knockdown only a
      -- move that hits a body).
      if not mv.far and (not tgt.hp or dmg < tgt.hp) then
        local nextV = 0
        for s2 = 1, #moves do
          local m2 = moves[s2]
          if m2 and s2 ~= slot and not m2.counter and not m2.buff and self:_isReady(m2.key, me) then
            local p2 = 0.05
            if mv.leaves == "stun" then p2 = 0.85 elseif m2.hitsRagdoll then p2 = 0.8 end
            local v2 = p2 * (m2.dmg or 12) * self:_trust(tgt, m2.name)
            if v2 > nextV then nextV = v2 end
          end
        end
        v = v + p * 0.8 * nextV
      end
      if tgt.hp and dmg >= tgt.hp then v = v * 1.5 end                       -- it finishes them
      if prior and prior[slot] then v = v * (1 + prior[slot]) end
      v = v - (1 - p) * (mv.lock or 1) * 2                                   -- missing it costs its end lag
      notes[#notes + 1] = mv.name .. " " .. floor(p * 100 + 0.5) .. "% x" .. floor(dmg + 0.5)
      if v > bestV then best, bestV, bestP, bx, bz = slot, v, p, px, pz end
    end
  end
  if #notes > 0 then
    self.thought = { t = now, text = table.concat(notes, ", ") }
    self.stats.thoughts = (self.stats.thoughts or 0) + 1
  end
  -- against simply punching on: a punch is worth its damage, nearly for sure
  if best and bestP >= (cfg.chooseMin or 0.45) and bestV > 0.9 * (kit.m1Dmg or 3.5) then
    if self.thought then self.thought.text = self.thought.text .. " -> " .. moves[best].name end
    return best, bx, bz, moves[best].name .. ": " .. floor(bestP * 100 + 0.5) .. "% to land, "
                           .. floor((moves[best].dmg or 12) + 0.5) .. " damage"
  end
  if self.thought and #notes > 0 then self.thought.text = self.thought.text .. " -> punch" end
  return nil
end

-- One moment of the close fight, chosen freely. True when it acted or is
-- deliberately waiting (the label says which).
function Brain:_flow(it, me, tgt, moves, now, lat)
  local cfg, kit = self.cfg, self.kit
  local m = tgt._m
  local stunLeft = self:_stunLeft(tgt, now)
  local conf = stunLeft > 0
  local live = now - self.lastM1 <= kit.comboReset
  local thrown = 0
  if live then thrown = self.combo end
  local landed = 0
  if m.strT and now - m.strT <= kit.comboReset then landed = m.strHits or 0 end
  local need = kit.punchesFirst or cfg.punchesFirst or 2
  local stringDone = now < (self.ready.m1string or 0) or thrown >= math.max(3, need)
  it._desired = 2.2
  -- a move: once enough punches have landed, or when the string can't go on
  if (conf and (landed >= need or stringDone))
     or (not conf and stringDone and not tgt.attacking and (m.dry or 0) < 2) then
    local slot, px, pz, note = self:_choose(me, tgt, moves, now, lat, stunLeft)
    if slot and self:_useSkill(it, me, slot, moves, px, pz, "chosen", true) then
      self.stats.chosen = (self.stats.chosen or 0) + 1
      self:_setState(it, "COMBO", note)
      return true
    end
  end
  -- a punch
  local ok, why, probe = self:_punchOK(me, tgt, now, lat)
  if not ok then
    it._desired = 1.8
    self:_setState(it, "CHECK", why)
    return true
  end
  if tgt._d <= kit.m1Range + 0.8 and self:_canM1(now) then
    if thrown >= 3 and cfg.safeFourth and not tgt.stunned then
      -- the 4th punch stuns whoever throws it at nothing: only where they will be
      local px, pz = self:_predict(tgt, m, lat + (kit.m1Windup or 0.12))
      if hyp(px - me.pos.x, pz - me.pos.z) > kit.m1Range + 0.2 then
        self.stats.fourthsHeld = (self.stats.fourthsHeld or 0) + 1
        self:_setState(it, "CHECK", "the 4th punch would miss: letting the string go")
        return true
      end
    end
    self:_m1(it, now)
    if probe then self.stats.probes = (self.stats.probes or 0) + 1 end
  end
  if probe then
    it._desired = 1.8
    self:_setState(it, "CHECK", "one punch, then a look: the last " .. tostring(m.dry or 0) .. " didn't land")
  elseif conf then
    self:_setState(it, "COMBO", "punch " .. tostring(math.min(thrown + 1, 4)) .. ": they are stunned for " .. floor(stunLeft * 100 + 0.5) / 100 .. " s more")
  else
    self:_setState(it, "PRESSURE", "punching")
  end
  return true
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
  -- A combo that failed on this player once is dumped: not tried on them
  -- again for a while (they have its answer; the others get their turn).
  local tg = self._tgt
  local key = tostring(tg and (tg.class or tg.name or tg.id) or "?")
  local failed = self.routeFail[key]
  local function dumped(name)
    local t = failed and failed[name]
    return cfg.dumpFailed and t ~= nil and self.now - t < (cfg.routeFailTime or 25)
  end
  if me.awakened then
    if routes.awakened and not dumped("awakened") and ready(firstSkill(routes.awakened), kit.awakened) then return "awakened" end
    return "short"
  end
  -- the full combo: when they can't escape it (evasive down), or against
  -- someone rated a weak defender
  local weak = cfg.rateThem and tg ~= nil and tg._m ~= nil and tg._m.prof ~= nil and self:_rate(tg._m.prof).kind == "weak"
  if ((cfg.expEnemyModel and not evasiveUp) or weak) and routes.dump and not dumped("dump")
     and ready(firstSkill(routes.dump), kit.moves) then
    return "dump"
  end
  -- Which string? The ones available now, in the style's order; once each has
  -- been tried on this opponent, mostly the one that has taken the most
  -- health off them, with the odd try of the others in case they adapt.
  local options = {}
  if cfg.useStyle and routes.bnb and not dumped("bnb") and ready(firstSkill(routes.bnb), kit.moves) then options[#options + 1] = "bnb" end
  if cfg.useTechs and kit.twisted and routes.twisted and not dumped("twisted") and self:_isReady("front", me) then
    local tw = routes.twisted
    for i = 1, #tw do
      if tw[i][1] == "skill" and ready(tw[i], kit.moves) then options[#options + 1] = "twisted"; break end
    end
  end
  if cfg.useDownslam and routes.slam and not dumped("slam") and ready(firstSkill(routes.slam), kit.moves) then options[#options + 1] = "slam" end
  -- They are low: the saved string, the one that has taken the most off this
  -- player so far. No experiments now.
  if cfg.learnRoutes and #options >= 1 and tg and tg.hp and tg.maxHp and tg.hp <= 0.3 * tg.maxHp then
    local book = self.routeBook[key] or {}
    local bestN, bestV = nil, 0
    for i = 1, #options do
      local e = book[options[i]]
      if e and e.n >= 1 and e.dmg > bestV then bestN, bestV = options[i], e.dmg end
    end
    if bestN then
      self.stats.savedPicks = (self.stats.savedPicks or 0) + 1
      return bestN
    end
  end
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
  return "short"
end

-- A combo that failed (its hits stopped landing, or they got a guard up in
-- the middle of it) is written down against that player.
function Brain:_failRoute(r, tgt, now)
  if not self.cfg.dumpFailed or not r or r.name == "short" or r.name == "breaker" then return end
  if r.i <= (r.first or 1) then return end      -- it never got going: nothing learned about it
  local key = tostring(tgt.class or tgt.name or tgt.id)
  local f = self.routeFail[key]
  if not f then
    f = {}
    self.routeFail[key] = f
  end
  f[r.name] = now
  self.stats.routesDumped = (self.stats.routesDumped or 0) + 1
  self:_log("route", tostring(r.name) .. " failed on " .. tostring(tgt.name) .. ": dumped")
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
  if not rec.deep then return end     -- dropped on its opening punches: the route itself was never tried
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
  -- The game counts the string, not the route: with punches of this string
  -- already thrown, the route starts that many punches in, so its 4th punch
  -- (the uppercut, the slam) is the game's 4th and not a plain finisher.
  local first = 1
  if self.combo > 0 and now - self.lastM1 <= self.kit.comboReset then
    local c = self.combo
    while c > 0 and steps[first] and steps[first][1] == "m1" and steps[first + 1] do
      first = first + 1
      c = c - 1
    end
  end
  self.route = { name = name, steps = steps, i = first, first = first, t = now, id = tgt.id, stepT = now,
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
  -- (the step timer doesn't run while our own move is still playing: a move
  -- with a long animation used to end every string it was part of)
  if tgt.id ~= r.id or now - r.t > 14 or (tgt._d > 14 and not tgt.ragdolled) or r.i > #r.steps
     or now - math.max(r.stepT, self.lockUntil) > 1.6 then
    self.route = nil
    return "abort"
  end
  it._desired = 2.2
  self:_setState(it, "COMBO", tostring(kit.routeLabels and kit.routeLabels[r.name] or r.name) .. " " .. r.i .. "/" .. #r.steps)
  if not free then return "busy" end
  local st = r.steps[r.i]
  local kind = st[1]
  if not cfg.useDownslam then
    -- jump strings are switched off: the jump is skipped, its punches are plain ones
    if kind == "jump" then
      r.i = r.i + 1
      r.stepT = now
      return "busy"
    end
    if kind == "m1jump" or kind == "slam" or kind == "upper" then kind = "m1" end
  end
  -- HIT CONFIRMATION. A combo only goes on while it is actually landing:
  -- every punch waits on the verdict of the one before it (_punchOK), and a
  -- jump, slam, uppercut, dash or move is only thrown when the last verdict
  -- was a hit (their health dropped) or the host says they are stunned or
  -- down. A guard break thrown into a raised guard is exempt: its punches
  -- are meant to land on the guard.
  local exempt = r.name == "breaker" or (r.intoBlock and (tgt.blocking or r.name == "getup"))
  if cfg.confirmHits and not exempt and tgt.hp ~= nil and kind ~= "wait" then
    local m = tgt._m
    local sure = tgt.stunned or tgt.ragdolled
                 or (m ~= nil and (m.dry or 0) == 0 and now - (m.hitByMeT or -100) < 0.9)
    local ok, why = true, nil
    if kind == "m1" then
      ok, why = self:_punchOK(me, tgt, now, lat)
    elseif r.i > 1 and not sure then
      ok = false
      local h = self.hitTry
      if h and h.id == tgt.id and not h.judged then why = "checking the last punch landed" end
    end
    if not ok then
      if why == "checking the last punch landed" then
        self:_setState(it, "CHECK", why)
        return "busy"
      end
      self.route = nil
      self.stats.combosDropped = (self.stats.combosDropped or 0) + 1
      self:_failRoute(r, tgt, now)
      self:_setState(it, "CHECK", "combo dropped: " .. tostring(why or "the hits aren't landing"))
      return "abort"
    end
  end
  if (kind ~= "m1" and kind ~= "wait") or r.i >= 3 then
    local rec = self.routeRec
    if rec and rec.name == r.name then rec.deep = true end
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
      self:_failRoute(r, tgt, now)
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
      if (d == "front" or d == "back") and self:_isReady("front", me) then
        -- the way out is ahead or behind (a shot crossing our line): a side dash would run along its path
        self:_dash(it, d, "front", cfg.frontDashCooldown)
        self:_setState(it, "EVADE", d .. " dash out of a " .. threat.kind)
        return true
      end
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
    if sSlot and self:_useSkill(it, me, sSlot, me.awakened and kit.awakened or kit.moves, nil, nil, "counter", true) then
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

  -- a leaping move coming down on us (a slam, a dive, a jumping grab): out
  -- from under it with a side dash. No side dash: the guard, unless their
  -- character's leap is one a guard doesn't stop, then a back dash or out on foot.
  if threat.kind == "leap" then
    self.route = nil
    self.stats.leapsRead = (self.stats.leapsRead or 0) + 1
    local what = tostring(threat.name or "a leaping move")
    if cfg.autoDash and free and self:_isReady("side", me) then
      self.blocking = false
      self:_dash(it, self:_sideFor(it, me, threat.src), "side", cfg.sideDashCooldown)
      self:_setState(it, "EVADE", what .. " coming down: side dash out from under it")
      return true
    end
    if threat.hard then
      self.blocking = false
      if cfg.autoDash and free and self:_isReady("front", me) then
        self:_dash(it, "back", "front", cfg.frontDashCooldown)
        self:_setState(it, "EVADE", what .. " can't be blocked: back dash out from under it")
        return true
      end
      it._flee = threat.src
      self:_setState(it, "EVADE", what .. " can't be blocked: getting out from under it")
      return true
    end
    if cfg.autoBlock and (free or self.blocking) then
      it.block = true
      faceDanger(it, me, threat)
      if not self.blocking then
        self.blocking = true
        self.blockStart = now
        self.stats.block = self.stats.block + 1
      end
      self.blockUntil = now + 0.3
      self:_setState(it, "BLOCK", what .. " coming down: guard up")
      return true
    end
    it._flee = threat.src
    self:_setState(it, "EVADE", what .. " coming down: getting out from under it")
    return true
  end

  -- a forward dash on its way: step out of its line with a side dash (it
  -- whiffs and they're open), else meet it with the guard up. Block stops a
  -- forward dash; a counter is only thrown once it's close.
  local farRush = threat.kind == "rush" and ((threat.d or 0) >= 8 or (cfg.dodgeFirst and not self.blocking))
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

  -- JUST UP. For half a second after standing up nothing can stun us (TSB's
  -- get-up immunity): their punches don't stop ours, so we punch.
  if self.waking and threat.kind == "melee" and rsrc and rsrc.action == "m1" and rsrc == self._tgt
     and not self.hurt and (rsrc._d or 99) <= kit.m1Range + 0.8 then
    self.stats.wakePunches = (self.stats.wakePunches or 0) + 1
    self.blocking = false
    return false
  end

  -- DODGE FIRST. The first swing of a string, seen coming, with a side dash
  -- in hand: step out of it instead of standing in it. It hits air, they are
  -- stuck in its end lag, and the forward dash back in lands first. The rest
  -- of a string (and no side dash) gets the counter or the guard below.
  -- (which of the two against this player: the one that has kept us unhurt.
  -- The dodge goes first unless the guard's record against them is clearly better.)
  if cfg.dodgeFirst and threat.kind == "melee" and rsrc and rsrc._ux and not self.blocking
     and cfg.autoDash and free and self:_isReady("side", me)
     and self:_defWorth(rsrc, "dodge") + 0.2 >= self:_defWorth(rsrc, "block") then
    local sw = rsrc._m and rsrc._m.swing
    if sw == nil or sw.n == nil or sw.n <= 1 or self.hurt then
      local dd = self:_sideFor(it, me, rsrc)
      self:_defOpen(rsrc, "dodge", now, me)
      self:_dash(it, dd, "side", cfg.sideDashCooldown)
      self.route = nil
      self.stats.swingDodges = (self.stats.swingDodges or 0) + 1
      self:_setState(it, "EVADE", "side dash out of their swing")
      return true
    end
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
    if csrc.moveGuess then readOk = false end                -- a move only guessed at: no telling whether a counter catches it
    local cm = csrc._m
    if cm and now < (cm.noCounterUntil or -100) then readOk = false end     -- they punished our counter before
    -- THE MATH. Their punch has been running for its age plus half a ping
    -- by the time we see it, and our stance needs our press delay to come
    -- up. If that is longer than their punch's startup, the counter would
    -- come up into a hit that has already landed: guard instead.
    if cfg.counterMath and readOk and csrc.action == "m1" and fin(csrc.actionT) then
      local startup = ((csrc._kit and tonumber(csrc._kit.m1Windup)) or 0.14) + 0.08
      local late = (now - csrc.actionT) + lat * 0.5 + (self.inLag or lat * 0.5)
      if late > startup - 0.03 then            -- (a tie goes to the punch)
        readOk = false
        self.stats.countersHeld = (self.stats.countersHeld or 0) + 1
      end
    end
    local reach = (tonumber(csrc.attackRange) or cfg.assumedEnemyReach) + 0.5
    if csrc._d and csrc._d > reach then readOk = false end
  end
  if readOk and threat.kind ~= "ult" and cfg.autoCounter and free then
    cSlot, cMove = self:_roleReady(me, "counter")
  end
  if cSlot and self:_useSkill(it, me, cSlot, me.awakened and kit.awakened or kit.moves, nil, nil, "counter", true) then
    self.stats.counter = self.stats.counter + 1
    if csrc then self.ctrTry = { id = csrc.id, t = now, hp = csrc.hp, myHp = me.hp } end
    self:_defOpen(csrc, "counter", now, me)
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
    -- THE READ. Guarding their string: the next punch starts one beat after
    -- the last. The counter goes out just before that beat, so the stance is
    -- already up when the punch arrives (reacting to the punch itself is too
    -- late at any real ping). If they stop instead and punish it, they are
    -- not countered again for a while (see ctrTry).
    if cfg.counterRead and cfg.autoCounter and self.blocking and free and threat.kind == "melee" and csrc
       and csrc.action == "m1" and not csrc.moveGuess and not csrc.attackUncounterable and not csrc.countering
       and not (csrc._m and now < (csrc._m.noCounterUntil or -100)) then
      local sw = csrc._m and csrc._m.swing
      if sw and sw.n >= 1 and sw.n < 4 then
        local beat = (csrc._kit and tonumber(csrc._kit.m1Interval)) or 0.36
        local due = sw.inst + beat
        local lead = (self.inLag or lat * 0.5) + lat * 0.5 + 0.06
        if now >= due - lead and now < due + 0.05 then
          local ps, pm = self:_roleReady(me, "counter")
          if ps and self:_useSkill(it, me, ps, me.awakened and kit.awakened or kit.moves, nil, nil, "counter read", true) then
            self.stats.counter = self.stats.counter + 1
            self.stats.counterReads = (self.stats.counterReads or 0) + 1
            self.ctrTry = { id = csrc.id, t = now, hp = csrc.hp, myHp = me.hp }
            self.blocking = false
            self:_setState(it, "COUNTER", pm.name .. ": up for their next punch")
            return true
          end
        end
      end
    end
    -- the guard has kept earning 0 against this player and a dodge hasn't: dodge
    if cfg.rewards and not self.blocking and free and cfg.autoDash and threat.kind == "melee" and csrc and csrc._ux
       and self:_isReady("side", me) and self:_defWorth(csrc, "block") + 0.2 < self:_defWorth(csrc, "dodge") then
      self:_defOpen(csrc, "dodge", now, me)
      self:_dash(it, self:_sideFor(it, me, csrc), "side", cfg.sideDashCooldown)
      self.route = nil
      self.stats.swingDodges = (self.stats.swingDodges or 0) + 1
      self:_setState(it, "EVADE", "the guard hasn't held against them: side dash")
      return true
    end
    it.block = true
    faceDanger(it, me, threat)
    if not self.blocking then
      self.blocking = true
      self.blockStart = now
      self.stats.block = self.stats.block + 1
      self:_defOpen(threat.src, "block", now, me)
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
  if not cfg.idleGuard then return false end       -- (3.5.3: a guard is for something thrown at us, not for standing there)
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
    -- (a shot is only thrown between the distances its style gives it; a
    -- style that lists none for it doesn't shoot it from range at all)
    local band = kit.band and kit.band[slots[i]]
    local inBand = true
    if band then inBand = tgt._d >= band[1] and tgt._d <= band[2]
    elseif kit.style and kit.style.approach then inBand = false end
    if inBand and tgt._d >= minD and tgt._d <= mv.range and (intoBlock or not tgt.blocking or mv.unblockable)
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
    if free and cfg.useSkills then slot, mv = self:_roleReady(me, "otg", d) end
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
  local pok, pwhy, probe = self:_punchOK(me, tgt, now, lat)
  if not pok then
    self:_setState(it, "TRAP", pwhy)
    return
  end
  if cfg.useDownslam and not me.awakened and not probe and now >= (self.ready.m1string or 0) then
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
  -- knocked away and still down: a move that reaches a body from here
  if tgt.ragdolled and free and cfg.freeChoice and cfg.useSkills then
    local cs, cx, cz, note = self:_choose(me, tgt, moves, now, lat, 0)
    if cs and self:_useSkill(it, me, cs, moves, cx, cz, "on a downed target", true) then
      self.stats.chosen = (self.stats.chosen or 0) + 1
      self:_setState(it, "COMBO", note .. " (they are down)")
      return
    end
  end
  -- THE WAY IN: a forward dash thrown at the right distance. The dash itself
  -- lands the first hit, and punches into a move follow it (the style's
  -- "dash" string). Not into a raised guard or a counter stance that can be
  -- seen. Hurt: only on an opening, or once nothing has happened for a beat.
  local hpFrac = 1
  if me.hp and me.maxHp and me.maxHp > 0 then hpFrac = me.hp / me.maxHp end
  local hurt = hpFrac < (cfg.cautionHp or 0) and not me.awakened and not cfg.punchTrap
  local opening = tgt.recovering or tgt.stunned or tgt._whiffAge ~= nil or (tgt._facing or 0) < 0.2
  local wary = hurt and not opening and not impatient
  if cfg.dashFirst and free and cfg.autoDash and not wary and d >= (cfg.dashMin or 7) and d <= (cfg.dashMax or 18)
     and now >= (tgt._m.noDashInUntil or -100)
     and not tgt.ragdolled and not (cfg.safeDashIn and (tgt.blocking or tgt.countering))
     and self:_isReady("front", me) then
    local px, pz = self:_predict(tgt, tgt._m, lat + 0.15)
    it.lookAt = { x = px, y = tgt.pos.y, z = pz }
    self:_dash(it, "front", "front", cfg.frontDashCooldown)
    -- from further out it arcs in from the side: off the line of their own
    -- forward dash, and round the front of a guard
    if cfg.curveDash and d >= 11 then it.dashCurve = self.strafeSign end
    self.dashIn = { id = tgt.id, t = now }
    self.stats.dashIns = (self.stats.dashIns or 0) + 1
    if cfg.rewards and me.hp ~= nil then self.dashTry = { id = tgt.id, t = now, hp = me.hp } end
    -- the dash's own hit gets a verdict like any punch
    self:_newTry({ id = tgt.id, t = now, d = math.min(d, self.kit.m1Range), wind = d / 55 + 0.15, hp = tgt.hp,
                   skill = true, kind = "dash", stunT = Brain.TIMING.dashStun })
    self:_setState(it, "APPROACH", "forward dash in: it lands the first hit")
    return
  end
  if wary and d < 14 then
    it._desired = 9
    self:_setState(it, "CAUTION", "low health: out of their reach until they slip")
    return
  end
  -- THEIR DASH. Our own dash isn't there to go first with, they are free,
  -- looking at us, inside their dash's reach with it ready, and this player
  -- has come at us with a forward dash before: walk in behind the guard. A
  -- guard stops a forward dash, and they are stuck in its end lag in front
  -- of us. (Seen too late, a dash from this close can't be reacted to.)
  local tm = tgt._m
  local dasher = (tm.rushN or 0) >= 1 or (tm.prof ~= nil and (tm.prof.rushes or 0) >= 2)
  if cfg.guardWalk and cfg.autoBlock and dasher and (free or self.blocking) and not tgt.ragdolled and not tgt.stunned
     and not tgt.recovering and d > self.kit.m1Range + 1.5 and d <= (cfg.rushRange or 26) - 4 and (tgt._facing or 0) > 0.5
     and self:_up(tm, "dash") then
    it.block = true
    it.blockMove = true          -- (the navigator keeps walking: guarding doesn't mean standing)
    it.lookAt = { x = tgt.pos.x, y = tgt.pos.y, z = tgt.pos.z }
    it.face = true
    if not self.blocking then
      self.blocking = true
      self.blockStart = now
      self.stats.block = self.stats.block + 1
      self.stats.guardWalks = (self.stats.guardWalks or 0) + 1
    end
    self.blockUntil = now + 0.15
    self:_setState(it, "APPROACH", "walking in behind the guard: they dash in, and theirs is up")
    return
  end
  if free and cfg.useSkills then
    local kit = self.kit
    local order = me.awakened and kit.approachAwk or kit.approach
    local bandOf = me.awakened and kit.bandAwk or kit.band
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
        -- the style says at which distances this move lands: only there
        local band = bandOf and bandOf[slot]
        local lo, hi = mv.minRange or 6, mv.range
        if band then
          lo, hi = band[1], math.min(band[2], mv.range)
          tooClose = eta < (mv.windup or 0.2) + 0.1
        end
        if d >= lo and d <= hi and not blockedOut and not tooClose and self:_isReady(mv.key, me)
           and (not tgt.ragdolled or mv.hitsRagdoll) then
          local go = true
          if not mv.noRoll and not band then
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
  if not cfg.dashFirst and free and cfg.autoDash and not dashBeaten and (tactic.name ~= "zone" or not cfg.standoff) and d >= 8 and d <= 20 and self:_isReady("front", me)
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
    self.ultPressT = now
    self.ultTryAt = now + cfg.ultRetryInterval
    self.lockUntil = now + 1.2
    self.stats.ult = self.stats.ult + 1
    self.route = nil
    self:_log("ult", "awakening")
    self:_setState(it, "AWAKEN", "ultimate ready: " .. tostring(kit.awakenName or "awakening"))
    return
  end

  -- trade check: someone's swing is already coming and lands before ours would
  -- (not in the half second after standing up: nothing of theirs can stun us then)
  if cfg.tradeCheck and cfg.autoBlock and not me.busy and not self.waking then
    local fast = self:_fasterSwing(foes, now, lat)
    if fast and cfg.dodgeFirst and cfg.autoDash and free and not self.blocking and self:_isReady("side", me) then
      self.route = nil
      self:_dash(it, self:_sideFor(it, me, type(fast) == "table" and fast or tgt), "side", cfg.sideDashCooldown)
      self.stats.tradesAvoided = (self.stats.tradesAvoided or 0) + 1
      self.stats.swingDodges = (self.stats.swingDodges or 0) + 1
      self:_setState(it, "EVADE", "their swing lands first: side dash out of it")
      return
    end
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

  -- HURT: make room first. With them on top of us, the style's space move
  -- (the one that pushes them off) comes out before anything else.
  local hurt = hpFrac < (cfg.cautionHp or 0) and not me.awakened and not cfg.punchTrap
  self.hurt = hurt
  if hurt and free and cfg.useSkills and d <= 9 and not tgt.stunned and not tgt.ragdolled
     and now - (self.spaceT or -100) > 4 then
    local sp = kit.spaceSlots or {}
    for i = 1, #sp do
      local mv = kit.moves[sp[i]]
      if mv and d <= mv.range and self:_isReady(mv.key, me) then
        local px, pz = self:_predict(tgt, m, lat + (mv.windup or 0))
        if self:_useSkill(it, me, sp[i], kit.moves, px, pz, "making room", true) then
          self.spaceT = now
          self.route = nil
          self.stats.spaceMoves = (self.stats.spaceMoves or 0) + 1
          self:_setState(it, "SPACE", mv.name .. ": low health, pushing them off")
          return
        end
      end
    end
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
    it._desired = 7
    if free and cfg.useSkills and not me.awakened then self:_poke(it, me, tgt, lat, 6, "shoot the counter", true) end
    self:_setState(it, "HOLD", "they're in counter stance: not hitting into it")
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
  if not cfg.freeChoice and free and d < 8.5 and not tgt.ragdolled and (tgt.recovering or recent) and self:_punchOK(me, tgt, now, lat) then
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
  if free and cfg.useSkills and tgt.hp and tgt.hp <= 18 and d <= 40 then
    local slots = (me.awakened and kit._ra or kit._rn).execute
    for i = 1, #slots do
      local mv = moves[slots[i]]
      if d <= (mv.closeRange or 8) and self:_isReady(mv.key, me) then
        local px, pz = self:_predict(tgt, m, lat + mv.windup)
        if self:_useSkill(it, me, slots[i], moves, px, pz, "execute") then
          self:_setState(it, "EXECUTE", mv.name .. " finisher")
          return
        end
      end
    end
  end

  if d > kit.m1Range + 0.5 then
    return self:_approach(it, me, tgt, free, now, lat, moves, tactic)
  end

  it._desired = 2.2
  if tgt.ragdolled then
    if free and cfg.freeChoice then
      local cs, cx, cz, note = self:_choose(me, tgt, moves, now, lat, 0)
      if cs and self:_useSkill(it, me, cs, moves, cx, cz, "on a downed target", true) then
        self.stats.chosen = (self.stats.chosen or 0) + 1
        self:_setState(it, "COMBO", note .. " (they are down)")
        return
      end
    end
    local slot, mv = nil, nil
    if free then slot, mv = self:_roleReady(me, "otg", d) end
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
      -- the style's own answers to a guard, best first
      local gs = kit.guardSlots or {}
      if cfg.useSkills and not me.awakened then
        for i = 1, #gs do
          local gmv = kit.moves[gs[i]]
          if gmv and d <= gmv.range + 0.5 and self:_isReady(gmv.key, me) then
            local gx, gz = self:_predict(tgt, m, lat + (gmv.windup or 0))
            if self:_useSkill(it, me, gs[i], kit.moves, gx, gz, "through their guard", true) then
              self.stats.guardMoves = (self.stats.guardMoves or 0) + 1
              self:_setState(it, "GUARDBREAK", gmv.name .. " through their guard")
              return
            end
          end
        end
      end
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
        if self:_useSkill(it, me, gSlot, moves, px, pz, "guard break", true) then
          self:_setState(it, "GUARDBREAK", gMv.name .. " through their guard")
          return
        end
      end
      -- anything ready that a guard doesn't stop (awakened sets have these
      -- without the guard-break role)
      if cfg.useSkills then
        for slot = 1, #moves do
          local mv = moves[slot]
          if mv and not mv.counter and (mv.unblockable or mv.breaksGuard or mv.grab) and d <= (mv.range or 8) + 0.5
             and d >= (mv.minRange or 0) and self:_isReady(mv.key, me) then
            local px, pz = self:_predict(tgt, m, lat + (mv.windup or 0))
            if self:_useSkill(it, me, slot, moves, px, pz, "through their guard", true) then
              self.stats.guardMoves = (self.stats.guardMoves or 0) + 1
              self:_setState(it, "GUARDBREAK", mv.name .. " through their guard")
              return
            end
          end
        end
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
          self.route.intoBlock = true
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
      if self:_canM1(now) and self:_punchOK(me, tgt, now, lat) then self:_m1(it, now) end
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
        local bounced = m.reflects and mv and mv.projectileSpeed and not mv.uncounterable
        if mv and not mv.counter and not bounced and (mv.grab or mv.projectileSpeed or mv.ranged) and d <= (mv.range or 8)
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

  if free and cfg.freeChoice then
    self.dashIn = nil
    self:_flow(it, me, tgt, moves, now, lat)
    self:_guardIdle(it, me, tgt, now)
    return
  end
  if free then
    -- punch, check, punch: nothing confirmed and two in a row with nothing to
    -- show -> no string. One probe at a time, each after the last verdict.
    local ok, why, probe = self:_punchOK(me, tgt, now, lat)
    if not ok then
      it._desired = 1.8
      self:_setState(it, "CHECK", why)
      self:_guardIdle(it, me, tgt, now)
      return
    end
    if probe then
      if self:_canM1(now) then
        self:_m1(it, now)
        self.stats.probes = (self.stats.probes or 0) + 1
      end
      it._desired = 1.8
      self:_setState(it, "CHECK", "one punch, then a look: the last " .. tostring(m.dry or 0) .. " didn't land")
      return
    end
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
-- THE FIELD. While we fight one player, anyone else walking or dashing up on
-- us from the side or behind, looking at us, is about to hit us in the back.
-- (Someone standing and watching isn't: it takes closing in.) Returns them.
function Brain:_sneak(me, tgt, foes, now)
  local cfg = self.cfg
  if not cfg.watchBack or not me.look or not fin(me.look.x) or not fin(me.look.z) then return nil end
  for i = 1, #foes do
    local o = foes[i]
    local m = o._m
    if o ~= tgt and m and o.targetable ~= false and not o.ragdolled and not o.stunned
       and o._d < (cfg.sneakRange or 11) and (o._facing or 0) > 0.5
       and (me.look.x * o._ux + me.look.z * o._uz) < 0.25 then
      local closing = -(m.vx * o._ux + m.vz * o._uz)
      if closing > 5 or o.action == "dash" or o._d < 5 then
        m.hostileUntil = now + 6
        if now - (m.sneakT or -100) > 2.5 then
          m.sneakT = now
          return o
        end
      end
    end
  end
  return nil
end

-- Which side to dash to: across the line to the danger, to the side with
-- room. A wall next to us decides it; otherwise the usual side.
function Brain:_sideFor(it, me, src)
  local fx, fz = self:_facing(it, me)
  local ux, uz = fx, fz
  if src and src._ux then ux, uz = src._ux, src._uz end
  local sign = self.strafeSign
  local w = me.wallDir
  if w and fin(w.x) and fin(w.z) and (me.wallDist or 99) < 8 then
    local side = (-uz) * w.x + ux * w.z          -- > 0: the wall is on the "+" side
    if side > 0.15 then sign = -1 elseif side < -0.15 then sign = 1 end
  end
  local wx, wz = -uz * sign, ux * sign
  local d = relDir(fx, fz, wx, wz)
  if d == "front" or d == "back" then
    if sign > 0 then d = "right" else d = "left" end
  end
  return d
end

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
  it.evasiveDir = self:_sideFor(it, me, foes and foes[1] or nil)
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
        self:_reward("loss", -(self.cfg.lossPenalty or 25))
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

  if self.wasDead then self.ready = {} end           -- a new life: every cooldown starts again
  self.wasDead = false
  if me.awakened and not self.wasAwake then
    -- a new awakening: its moves (the one-use ones too) are fresh
    for k in pairs(self.ready) do
      if string.sub(tostring(k), 1, 1) == "a" then self.ready[k] = nil end
    end
  end
  self.wasAwake = me.awakened == true
  local lat = self:_latency(snap)
  self.lat = lat
  self.liveGame = snap.guessing == true
  -- an awakening press the game didn't take (the bar still reads full and
  -- nothing happened): each next try waits twice as long, up to 30 s,
  -- instead of pressing G and standing still for it every 3 s
  if self.ultPressT then
    if me.awakened then
      self.ultPressT, self.ultFails = nil, 0
    elseif now - self.ultPressT > 2.5 then
      self.ultFails = (self.ultFails or 0) + 1
      self.ready.ult = self.ultPressT + math.min(3 * 2 ^ self.ultFails, 30)
      self.ultPressT = nil
    end
  end
  -- which of our moves the game is showing right now, when the host can see them
  self.toolsOk = false
  if type(me.tools) == "table" then
    local list = self.kit.moves
    if me.awakened then list = self.kit.awakened end
    for i = 1, #list do
      if me.tools[list[i]._tool] or (list[i]._toolAlias and me.tools[list[i]._toolAlias]) then self.toolsOk = true end
    end
  end
  -- the host's own measurement of press-to-action delay, when it has one
  self.inLag = nil
  if fin(snap.inputLag) and snap.inputLag > 0 and snap.inputLag < 1 then self.inLag = snap.inputLag end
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
  -- what stands around us (trees, walls, rocks): points where the host's rays hit
  self.obstacles = nil
  if type(snap.obstacles) == "table" then self.obstacles = snap.obstacles end
  local trap = self:_inHazard(me)
  local foes = self:_perceive(snap, me, now)
  self._foes = foes
  self._me = me
  self:_learnLive(foes, now)
  self:_trackDamage(me, foes, now)
  -- how the last answer to their attack went (0.8 s on: the health it cost)
  if self.defTry and now - self.defTry.t > 0.8 then self:_defClose(now, me) end
  -- how the last forward dash in went: hit on the way = 0
  local dt2 = self.dashTry
  if dt2 and now - dt2.t > 1.0 then
    self.dashTry = nil
    local who = nil
    for i = 1, #foes do
      if foes[i].id == dt2.id then who = foes[i] end
    end
    if who and who._m and me.hp ~= nil then
      local mm = who._m
      if me.hp < dt2.hp - 0.5 then mm.dashBad = (mm.dashBad or 0) + 1 else mm.dashBad = 0 end
      if (mm.dashBad or 0) >= 3 then
        mm.dashBad = 0
        mm.noDashInUntil = now + 20
        self.stats.dashInsDropped = (self.stats.dashInsDropped or 0) + 1
        self:_log("dash", "three dashes in at " .. tostring(who.name) .. " got us hit: walking in for a while")
      end
    end
  end
  -- how our last counter went: it landed (their health dropped), or it was
  -- baited and punished (ours did, theirs didn't). A player who punished it
  -- isn't countered again for a while: that is them knowing our counter.
  local ct = self.ctrTry
  if ct and now - ct.t > 1.2 then
    local who = nil
    for i = 1, #foes do
      if foes[i].id == ct.id then who = foes[i] end
    end
    if who and who._m then
      local landed = who.hp ~= nil and ct.hp ~= nil and who.hp < ct.hp - 0.5
      local punished = me.hp ~= nil and ct.myHp ~= nil and me.hp < ct.myHp - 0.5
      if landed then
        who._m.ctrFails = 0
        self.stats.countersLanded = (self.stats.countersLanded or 0) + 1
      elseif punished then
        who._m.ctrFails = (who._m.ctrFails or 0) + 1
        who._m.noCounterUntil = now + (cfg.counterBan or 30)
        self.stats.countersPunished = (self.stats.countersPunished or 0) + 1
        self:_log("counter", "punished by " .. tostring(who.name) .. ": no counter on them for a while")
      end
    end
    self.ctrTry = nil
  end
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
    if not self.wasDown then
      -- a new knockdown: how many in the last ten seconds
      if now - (self.downStart or -100) < 10 then self.downN = (self.downN or 0) + 1 else self.downN = 1 end
      self.downStart = now
    end
    self.wasDown = true
    self.downT = now
    -- whatever we were doing was cut short: its animation doesn't hold us once we are up
    if self.lockUntil > now then self.lockUntil = now end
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
  self.wasDown = false
  if me.stunned then
    self.route = nil
    if self.lockUntil > now then self.lockUntil = now end
    self:_wakeGuard(it, foes, now)
    self:_setState(it, "RECOVER", "stunned")
    -- THE WAY OUT OF A COMBO. Whoever is hitting us leaves an opening when
    -- they leave the ground (a jump for a slam or an uppercut takes longer
    -- than a punch) or when they pause longer than a string allows. In it:
    -- the counter if it is ready (it catches a downslam), else a side dash.
    -- (A press the game doesn't take costs nothing in the game.)
    if cfg.comboBreak and now - (self.breakTryT or -100) > 0.35 then
      local atk = nil
      for i = 1, #foes do
        local o = foes[i]
        if o._m and now - (o._m.lastHitMeT or -100) < 1.2 and o._d < 10 and (atk == nil or o._d < atk._d) then atk = o end
      end
      if atk then
        local up = (atk.pos.y or 0) - (me.pos.y or 0)
        local vy = 0
        if atk.vel and fin(atk.vel.y) then vy = atk.vel.y end
        local sw = atk._m.swing
        local paused = sw ~= nil and now - sw.inst > 0.6 and now - (atk._m.lastHitMeT or -100) > 0.6
        if up > 2.5 or vy > 14 or paused then
          self.breakTryT = now
          self.stats.breakTries = (self.stats.breakTries or 0) + 1
          local opening = paused and "they paused" or "they left the ground"
          local cs, cmv = nil, nil
          local banned = now < (atk._m.noCounterUntil or -100)
          if cfg.autoCounter and not banned then cs, cmv = self:_roleReady(me, "counter") end
          if cs and self:_useSkill(it, me, cs, me.awakened and self.kit.awakened or self.kit.moves, nil, nil, "combo break", true) then
            it.block = false
            self.blocking = false
            self.ctrTry = { id = atk.id, t = now, hp = atk.hp, myHp = me.hp }
            self:_setState(it, "BREAK", opening .. ": " .. cmv.name .. " to break the combo")
          elseif cfg.autoDash and self:_isReady("side", me) then
            it.block = false
            self.blocking = false
            self:_dash(it, self:_sideFor(it, me, atk), "side", cfg.sideDashCooldown)
            self:_setState(it, "BREAK", opening .. ": side dash out of the combo")
          end
        end
      end
    end
    return self:_finish(it, me, foes, tgt, snap, now)
  end
  -- UP AGAIN. For half a second after standing up we can't be stunned
  -- (Brain.TIMING.getUp). Put down twice in a row: use it to get out with a
  -- side dash, the forward dash back in lands first. Otherwise we punch
  -- through their punches (see _defend).
  self.waking = cfg.wakePunch and self.downT ~= nil and now - self.downT < Brain.TIMING.getUp
  if self.waking and tgt and tgt._d <= self.kit.m1Range + 0.8 then self.blocking = false end   -- up and swinging, not behind the guard
  if self.waking and free and tgt and cfg.autoDash and tgt._d < 9 and (self.downN or 0) >= 2
     and self:_isReady("side", me) then
    self:_dash(it, self:_sideFor(it, me, tgt), "side", cfg.sideDashCooldown)
    self.downN = 0
    self.stats.wakeEscapes = (self.stats.wakeEscapes or 0) + 1
    self:_setState(it, "ESCAPE", "up again: side dash out, they had us down twice")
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
      self.ultPressT = now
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

  -- someone coming up on our back while we fight: don't take it in the back.
  -- A side dash puts both of them in front; no dash: step out the same way.
  if tgt and free and cfg.watchBack then
    local sn = self:_sneak(me, tgt, foes, now)
    if sn then
      self.route = nil
      self.stats.sneaksSeen = (self.stats.sneaksSeen or 0) + 1
      local who = tostring(sn.name or "someone")
      if cfg.autoDash and sn._d < 9 and self:_isReady("side", me) then
        self:_dash(it, self:_sideFor(it, me, sn), "side", cfg.sideDashCooldown)
        self:_setState(it, "EVADE", who .. " is coming up behind: side dash, both in front")
      else
        it._navTarget = tgt
        it._desired = cfg.flankSpace or 10
        it.sprint = true
        self:_setState(it, "REPOSITION", who .. " is coming up behind: getting both in front")
      end
      return self:_finish(it, me, foes, tgt, snap, now)
    end
  end

  -- PINNED TO A WALL. A wall right behind or beside us, them on the open
  -- side, and their hits landing (or our guard up): out along the wall first.
  local wd = me.wallDir
  if tgt and free and wd and fin(wd.x) and fin(wd.z) and (me.wallDist or 99) < (cfg.wallNear or 5) and tgt._d < 9
     and (wd.x * tgt._ux + wd.z * tgt._uz) < 0.2
     and (now - (self.hitMeT or -100) < 1.5 or self.blocking) and now - (self.wallOutT or -100) > 1.2 then
    self.route = nil
    self.stats.wallEscapes = (self.stats.wallEscapes or 0) + 1
    if cfg.autoDash and self:_isReady("side", me) then
      self.wallOutT = now
      self:_dash(it, self:_sideFor(it, me, tgt), "side", cfg.sideDashCooldown)
      self:_setState(it, "ESCAPE", "pinned to a wall: side dash out along it")
    else
      -- walk out: away from the wall and across their line
      local sx, sz = -tgt._uz * self.strafeSign, tgt._ux * self.strafeSign
      if sx * wd.x + sz * wd.z > 0 then sx, sz = -sx, -sz end
      it._flee = { pos = { x = me.pos.x + wd.x * 3 - sx * 4, z = me.pos.z + wd.z * 3 - sz * 4 } }
      self:_setState(it, "ESCAPE", "pinned to a wall: walking out along it")
    end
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
  local held = it.state == "RESPECT" or it.state == "EVADE" or it.state == "REPOSITION" or it.state == "HOLD"
               or it.state == "CHECK" or it.state == "CAUTION" or it.state == "ESCAPE" or it.state == "EXECUTE"
  local waitStep = self.route ~= nil and self.route.steps[self.route.i] ~= nil and self.route.steps[self.route.i][1] == "wait"
  if tgt and cfg.fightMode and cfg.neverIdle and not held and not waitStep and tgt._d <= self.kit.m1Range + 0.3
     and not (it.m1 or it.skill or it.dash or it.block or it.ult or it.evasive or it.jump)
     and not tgt.ragdolled and not tgt.countering and not deadlyCounter(tgt) and not self._friendM1
     and not me.stunned and not me.ragdolled and not me.busy and now >= self.lockUntil then
    self.idleSince = self.idleSince or now
    if now - self.idleSince > 0.25 and self:_canM1(now) and self:_punchOK(me, tgt, now, self.lat or 0) then
      self.route = nil
      self:_m1(it, now)
      self.idleSince = nil
      self.stats.unstuck = (self.stats.unstuck or 0) + 1
      self:_setState(it, "PRESSURE", "in reach and doing nothing: punch")
    end
  else
    self.idleSince = nil
  end
  if it._navTarget and (not it.block or it.blockMove) and not it.dash then
    self:_navigate(it, me, it._navTarget, foes, it._desired or 4, snap.projectiles, now)
  elseif it._flee then
    local x, z = unit(me.pos.x - it._flee.pos.x, me.pos.z - it._flee.pos.z)
    it.move.x, it.move.z = x, z
  end
  local obs = self.obstacles
  if obs and (it.move.x ~= 0 or it.move.z ~= 0) and not it.dash then
    local mvx, mvz = unit(it.move.x, it.move.z)
    for i = 1, #obs do
      local p = obs[i]
      if p and fin(p.x) and fin(p.z) then
        local rx, rz, dd = unit(p.x - me.pos.x, p.z - me.pos.z)
        -- right in the way, and nearer than whoever we are walking to
        if dd < 4.5 and rx * mvx + rz * mvz > 0.7 and (tgt == nil or tgt._d > dd + 1.5) then
          local dot = mvx * rx + mvz * rz
          local sx, sz = mvx - rx * dot, mvz - rz * dot          -- slide along it
          if hyp(sx, sz) < 0.2 then sx, sz = -rz * self.strafeSign, rx * self.strafeSign end
          mvx, mvz = unit(sx, sz)
          self.stats.obstacleSteers = (self.stats.obstacleSteers or 0) + 1
        end
      end
    end
    local ml = hyp(it.move.x, it.move.z)
    it.move.x, it.move.z = mvx * ml, mvz * ml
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
      if tgt.moveGuess then sees = sees .. "? (read from their character)" end
      if tgt.moveLearned then sees = sees .. " (learned: it hit us before)" end
      if tgt.attackUnblockable then sees = sees .. " (can't be blocked)" end
      if tgt.attackArmor then sees = sees .. " (armored)" end
    elseif it.threat == "leap" and it.threatId == tgt.id then sees = "leaping in"
    elseif tgt._whiffAge then sees = "swing out of reach"
    elseif tgt.recovering then sees = "recovering"
    elseif tgt.action == "dash" then sees = "dashing"
    elseif tgt.awakened then sees = "awakened" end
    dbg.sees = sees
    if fin(tgt.ping) and tgt.ping > 0 then dbg.theirPing = floor(tgt.ping * 1000 + 0.5) end
    if tgt._kit then
      dbg.vs = tgt._kit.name
      local tm = self:_theirReach(tgt, now)
      if tm then dbg.theirs = tm.name .. " (reaches " .. floor((tonumber(tm.range) or 8) + 0.5) .. ")" end
    end
    if cfg.rateThem and tgt._m and tgt._m.prof then
      local rt = self:_rate(tgt._m.prof)
      dbg.rating = rt.kind
      if rt.kind ~= "unknown" then
        dbg.ratingWhy = "guards " .. floor(rt.blocks * 100 + 0.5) .. "%, slips " .. floor(rt.dodges * 100 + 0.5)
                        .. "%, lands " .. floor(rt.acc * 100 + 0.5) .. "%"
      end
    end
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
  local R = self.rewards
  if R and R.n > 0 then
    local total = floor(R.got + 0.5)
    dbg.reward = (total >= 0 and "+" or "") .. total .. " (dealt " .. floor((R.dealt or 0) + 0.5) .. ", lost "
                 .. floor((R.lost or 0) + 0.5) .. ", " .. floor(R.win + 0.5) .. " wins, " .. floor(R.loss + 0.5) .. " losses)"
  end
  local hb = self.lastHitBy
  if hb and now - hb.t < 3 then
    dbg.hitBy = tostring(hb.who) .. ": " .. tostring(hb.what) .. " (-" .. floor(hb.dmg + 0.5) .. ", " .. tostring(hb.how) .. ")"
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
    AuraDetect = false,                 -- guess an awakening from particle effects (off: a character in a fight has plenty of those;
                                        -- the game's own "Ulted" flag on the character is what is read)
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
    wallCache = setmetatable({}, { __mode = "k" }),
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
  -- WindUI ends every dropdown Refresh and Select by calling the dropdown's
  -- Callback with the value it holds, as if you had just picked it. Our own
  -- calls go through here and the callbacks return while UI.silent is set.
  -- (A player joining refreshes the player lists: the stale value the
  -- "Selected player" list handed back used to wipe or move the target lock.)
  function UI.quiet(el, method, arg)
    if not el then return end
    UI.silent = (UI.silent or 0) + 1
    pcall(function() el[method](el, arg) end)
    UI.silent = UI.silent - 1
  end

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
  -- Returns whether a press went out (false: held back, nothing was thrown).
  function Input.click(force)
    if Settings.M1Method == "Game message" and Remote.get() then
      -- the same two messages the game's own gamepad / phone punch sends
      if Remote.send({ Goal = "LeftClick", Mobile = true }) then
        State.m1Msgs = (State.m1Msgs or 0) + 1
        task.delay(0.05, function() Remote.send({ Goal = "LeftClickRelease", Mobile = true }) end)
        return true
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
        return false
      end
    end
    if not x then
      if not force then return false end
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
    if not done and type(mouse1click) == "function" then done = (pcall(mouse1click)) end
    return done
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
                                            unblockable = (mv.unblockable or mv.grab or mv.breaksGuard) and true or false,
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
              State.thinkNow = true
            end
          end)
          info.action, info.kind, info.range, info.start = action, kind, range, t
          info.id = id
          info.sure, info.track = sure == true, trackObj
          -- a punch animation the game itself names (known by id): what the M1 watchdog looks for on us
          if action == "m1" and sure == true then info.m1T = t end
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

  -- M1 WATCHDOG. A press that reached the game shows on our own character
  -- within a moment: one of the game's punch animations starts (known by its
  -- id), or the game's "M1ing" marker appears. Nothing else counts. Any
  -- one-shot animation used to: a hit reaction on us, our own dash or a move
  -- then passed for a punch, and a punch method that did nothing was kept.
  -- Input.watch runs every frame and settles the presses still waiting.
  function Input.watch(char, hum, t)
    -- Hurt, held or knocked down: a press made then starts nothing whatever
    -- the method, so it says nothing about the method. (selfSnapshot uses
    -- the time of the last hit too: a walk speed of 0 after one is a stun.)
    local hp = hum.Health
    if State.hpSeen and hp < State.hpSeen - 0.01 then State.hurtAt = t end
    State.hpSeen = hp
    State.helpless = (t - (State.hurtAt or -10)) < 1.5 or State.selfRagdolled == true
      or char:FindFirstChild("Ragdoll") ~= nil or char:FindFirstChild("Freeze") ~= nil
      or char:FindFirstChild("Slowed") ~= nil
    local own = State.tracks[char]
    local seen = own and own.m1T or -10
    local has, since = marker(char, "M1ing")
    if has and since > seen then seen = since end
    local p = State.m1Probe
    local q = p.q
    if not q or not q[1] then
      p.seenT = math.max(p.seenT or -10, seen)       -- (a punch that showed with no press waiting answers none later)
      return
    end
    p.ok = p.ok or {}
    for i = 1, #q do
      -- (a press followed by a dash or a move: what starts next may be that)
      if State.helpless or State.lastActionKind ~= "m1" then q[i].void = true end
    end
    local s = q[1]
    if seen > (p.seenT or -10) and seen >= s.t - 0.02 then
      -- a punch showed: it answers the oldest press still waiting
      p.seenT = seen
      table.remove(q, 1)
      if not s.void then
        p.n = 0
        p.ok[s.method] = (p.ok[s.method] or 0) + 1
        -- Press to punch, as measured: the brain gets it as snap.inputLag.
        -- (Only when no other press is out: whose punch it was is certain then.)
        if not q[1] then
          local lag = math.max(0.02, math.min(0.6, seen - s.t))
          State.lagEma = State.lagEma and (State.lagEma + (lag - State.lagEma) * 0.2) or lag
          State.lagN = (State.lagN or 0) + 1
        end
      end
      s = q[1]
    end
    -- a press unanswered for 0.6 s was not a punch
    while s and t - s.t > 0.6 do
      table.remove(q, 1)
      if not s.void then p.n = p.n + 1 end
      s = q[1]
    end
  end

  -- One M1, through the watchdog. Returns false when the press was held back
  -- (our own menu over every spot it could click): nothing was thrown, so
  -- nothing is counted.
  function Input.punch()
    local t = now()
    local p = State.m1Probe
    p.ok, p.q = p.ok or {}, p.q or {}
    if t - State.lastClickT > 2.5 then p.n = 0 end      -- "in a row": a pause starts the count again
    -- After 8 presses in a row that showed no punch, try the next M1 method.
    -- A method that has landed punches before is never switched away from:
    -- a dry spell then has another cause (out of reach, stunned, on cooldown).
    local method = Settings.M1Method
    if Settings.M1AutoFix and p.n >= 8 and (p.ok[method] or 0) < 3 then
      if p.tries < 3 then
        -- one input at a time first: "Both" can land as two punches
        local nextMethod = { ["Game message"] = "Mouse click", ["Mouse click"] = "Touch tap", ["Touch tap"] = "Both",
                             ["Both"] = "Game message" }
        p.first = p.first or method
        Settings.M1Method = nextMethod[method] or "Mouse click"
        p.tries = p.tries + 1
        p.since, p.n = t, 0
        notify("M1 wasn't landing", "Switched M1 method to " .. Settings.M1Method .. " (Debug tab)")
      elseif p.tries == 3 and p.first then
        -- Every method tried and none showed a punch: either nothing works
        -- here or the game no longer shows punches the way we look for them.
        -- Staying on the last one tried gains nothing: back to the first.
        Settings.M1Method, p.first, p.tries, p.n = p.first, nil, 4, 0
        notify("M1 wasn't landing", "No M1 method showed a punch: back to " .. Settings.M1Method .. " (Debug tab)")
      end
      method = Settings.M1Method
    end
    if not Input.click() then return false end
    if #p.q >= 4 then table.remove(p.q, 1) end
    p.q[#p.q + 1] = { t = t, method = method }
    p.since = t
    State.lastActionT, State.lastActionKind, State.lastClickT = t, "m1", t
    return true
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
        -- (our own highlights and marks are not part of their aura)
        if w and d.Enabled ~= false and string.sub(d.Name, 1, 14) ~= "UndyingHeroAI_" then c = c + w end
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
    -- (one entry per character: with a single entry, asking about the target
    -- and about ourselves in the same frame cast every ray again each time)
    local c = State.wallCache[model]
    if c and now() - c.t < 0.25 then return c.dir, c.dist end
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
    State.wallCache[model] = { t = now(), dir = bestDir, dist = best }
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
      State.fastFx = {}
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
          -- Something that appears right in front of someone who is facing
          -- us from range is most likely their shot. Until its real speed is
          -- known (the next scan), it is taken to fly along their facing, so
          -- a blast is seen the moment it leaves them, from any side.
          if not e.mine and Settings.BlastGuess ~= false then
            pcall(function()
              for model in pairs(State.tracks) do
                if model ~= myChar then
                  local r = model:FindFirstChild("HumanoidRootPart")
                  if r and (r.Position - pos).Magnitude < 7 and (r.Position - myPos).Magnitude > 9 then
                    local lk = r.CFrame.LookVector
                    local toMe = myPos - r.Position
                    toMe = Vector3.new(toMe.X, 0, toMe.Z)
                    if toMe.Magnitude > 0.1 and lk:Dot(toMe.Unit) > 0.8 then
                      e.fast, e.fastT, e.fastGuess = Vector3.new(lk.X, 0, lk.Z) * 90, t, true
                    end
                  end
                end
              end
            end)
          end
        else
          local dtm = t - (e.lastT or e.t0)
          if dtm > 0.02 then
            local dv = (pos - e.pos) / dtm
            if finite(dv.X) and finite(dv.Z) and dv.Magnitude < 60 then e.vel = dv end
            -- moved by script and fast: a blast or a thrown thing with no
            -- physics velocity. Its speed is what it covered between scans.
            if finite(dv.X) and finite(dv.Z) and dv.Magnitude >= 22 and dv.Magnitude < 400 then
              e.fast, e.fastT, e.fastGuess = dv, t, nil
            elseif e.fastGuess and dv.Magnitude < 8 then
              e.fast, e.fastGuess = nil, nil            -- it didn't fly after all
            end
            if dv.Magnitude > 0.6 then e.live = true end
            if look and e.look and look:Dot(e.look) < 0.995 then e.live = true end
            e.pos, e.look = pos, look
          end
        end
        e.lastT = t
        if e.fast and not e.mine and t - (e.fastT or -10) < 0.4 and #State.fastFx < 12 then
          State.fastFx[#State.fastFx + 1] = { obj = obj, e = e, wide = math.max(size.X, size.Z) }
        end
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
    for _, f in ipairs(State.fastFx or {}) do
      if #out >= 12 then break end
      local ok, pos = pcall(function()
        local _, p = boxOf(f.obj)
        return p
      end)
      local fv = f.e.fast
      if ok and pos and fv and f.obj.Parent ~= nil and finite(pos.X) and finite(pos.Z) and (pos - myPos).Magnitude < 80 then
        out[#out + 1] = { id = idFor(f.obj), pos = { x = pos.X, y = pos.Y, z = pos.Z },
                          vel = { x = fv.X, y = fv.Y, z = fv.Z }, radius = math.max(f.wide * 0.5, 1),
                          name = f.obj.Name, scripted = true }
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
  -- THE READABLE COPY. The training file is one long line of JSON for the
  -- script to load. This is the same thing written out to be read: the
  -- network's shape and every weight, layer by layer, and what it knows
  -- about each player. It goes next to the training file, in the executor's
  -- workspace folder on the device, where a file manager can open it.
  Training.TEXT_FILE = "UndyingHeroAI_weights.txt"
  function Training.report()
    local L = {}
    local function add(x) L[#L + 1] = x end
    local lg = brain:learned()
    local stamp = "?"
    pcall(function() stamp = os.date("%Y-%m-%d %H:%M:%S") end)
    add("UNDYING HERO AI: WHAT IT HAS LEARNED")
    add("saved " .. tostring(stamp) .. "   version " .. tostring(Brain.VERSION))
    add("The script loads " .. TRAINING_FILE .. " (the same data as JSON). This file is only for reading.")
    add("")
    add("NETWORK")
    local net = brain.net
    local sizes = net and net.sizes or {}
    add("  shape: " .. table.concat(sizes, " -> ") .. "   (" .. tostring(lg.weights) .. " weights)")
    add("  learning steps " .. tostring(lg.steps) .. ", samples " .. tostring(lg.samples) .. ", right "
      .. tostring(math.floor((lg.acc or 0) * 100 + 0.5)) .. "% of the time")
    add("  inputs: the last looks at a player (distance, closing speed, facing, speed, time since their last attack,")
    add("          how often they attack, guarding, stunned, just hit by us, whether we are punching), their")
    add("          fingerprint, and the crowd around us")
    add("  outputs: will they attack / guard / dash / counter in the next 0.4 s")
    if net and net.w then
      for l = 1, #net.w do
        local lo, hi, sum, n = math.huge, -math.huge, 0, 0
        for j = 1, #net.w[l] do
          for i = 1, #net.w[l][j] do
            local w = net.w[l][j][i]
            if w < lo then lo = w end
            if w > hi then hi = w end
            sum = sum + math.abs(w)
            n = n + 1
          end
        end
        add(string.format("  layer %d (%d -> %d): %d weights, from %.4f to %.4f, average size %.4f",
          l, sizes[l] or 0, sizes[l + 1] or 0, n, n > 0 and lo or 0, n > 0 and hi or 0, n > 0 and sum / n or 0))
      end
    end
    add("")
    local names = {}
    for name in pairs(brain.profiles or {}) do names[#names + 1] = name end
    table.sort(names)
    add("PLAYERS (" .. #names .. ")")
    for _, name in ipairs(names) do
      local p = brain.profiles[name]
      local r = brain:_rate(p)
      add(string.format("  %s: %s  | guards %d%% of our punches, slips %d%%, lands %d%% of theirs", name, r.kind,
        math.floor(r.blocks * 100 + 0.5), math.floor(r.dodges * 100 + 0.5), math.floor(r.acc * 100 + 0.5)))
      add(string.format("      watched %d s, %d swings (%d landed, %d hit air), %d guards, %d counters, dashed in %d times",
        math.floor(p.seen or 0), p.swings or 0, p.landed or 0, p.whiffs or 0, p.blocks or 0, p.counters or 0, p.rushes or 0))
      add(string.format("      our punches on them: %d landed, %d guarded, %d missed   they beat us %d, we beat them %d, careful %d%%",
        p.myHit or 0, p.myBlocked or 0, p.myMiss or 0, p.beatMe or 0, p.iBeat or 0, math.floor((p.caution or 0) * 100 + 0.5)))
    end
    add("")
    add("MOVES (thrown at each player, and how often they landed)")
    local keys = {}
    for key in pairs(brain.moveBook or {}) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
      local parts = {}
      for mn, e in pairs(brain.moveBook[key]) do
        parts[#parts + 1] = string.format("%s %.0f of %.0f", mn, e.hit or 0, e.n or 0)
      end
      table.sort(parts)
      add("  " .. key .. ": " .. table.concat(parts, ", "))
    end
    add("")
    add("REWARDS (damage dealt adds, health lost takes away; a win +25, a loss -25)")
    local R = brain.rewards or { n = 0, got = 0 }
    add(string.format("  total %+d: damage dealt %d in %d hits, health lost %d in %d hits, %d wins, %d losses",
      math.floor((R.got or 0) + 0.5), math.floor((R.dealt or 0) + 0.5), R.hit or 0, math.floor((R.lost or 0) + 0.5), R.hurt or 0,
      R.win or 0, R.loss or 0))
    local dkeys = {}
    for key in pairs(brain.defBook or {}) do dkeys[#dkeys + 1] = key end
    table.sort(dkeys)
    for _, key in ipairs(dkeys) do
      local parts = {}
      for kind, e in pairs(brain.defBook[key]) do
        parts[#parts + 1] = string.format("%s unhurt %.0f of %.0f (costs %.1f health a time)", kind, e.ok or 0, e.n or 0, e.cost or 0)
      end
      table.sort(parts)
      add("  answers to " .. key .. ": " .. table.concat(parts, ", "))
    end
    add("")
    add("ATTACKS THAT HAVE HIT IT (by animation id: learned from being hit)")
    local ids = {}
    for id in pairs(brain.atkBook or {}) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return (brain.atkBook[a].hits or 0) > (brain.atkBook[b].hits or 0) end)
    for _, id in ipairs(ids) do
      local e = brain.atkBook[id]
      add(string.format("  %s%s: hit %d times of %d seen, about %.0f damage, from up to %.0f studs, lands %.2f s after it starts%s%s",
        id, e.name and (" (" .. e.name .. ")") or (e.kit and (" (" .. e.kit .. ")") or ""), e.hits or 0, e.n or 0, e.dmg or 0,
        e.reach or 0, e.delay or 0, (e.thru or 0) > 0 and (", through the guard " .. e.thru .. " times") or "",
        (e.air or 0) > 0 and (", from the air " .. e.air .. " times") or ""))
    end
    local hows = {}
    for how, n in pairs(brain.hitHow or {}) do hows[#hows + 1] = how .. " " .. n end
    table.sort(hows)
    if #hows > 0 then add("  how the hits got through this run: " .. table.concat(hows, ", ")) end
    add("")
    add("EVERY WEIGHT (one line per neuron: its bias, then the weight on each of its inputs)")
    if net and net.w then
      for l = 1, #net.w do
        add("layer " .. l)
        for j = 1, #net.w[l] do
          local row = {}
          local src = net.w[l][j]
          for i = 1, #src do row[i] = string.format("%.4f", src[i]) end
          add(string.format("  %d: bias %.4f | %s", j, net.b[l][j] or 0, table.concat(row, " ")))
        end
      end
    end
    return table.concat(L, "\n")
  end
  -- Writes the readable copy (at most once a minute unless asked for now).
  function Training.saveText(nowPlease)
    if type(writefile) ~= "function" then return false end
    if not nowPlease and now() - (State.textSavedAt or -100) < 60 then return true end
    local ok = pcall(function() writefile(Training.TEXT_FILE, Training.report()) end)
    if ok then State.textSavedAt = now() end
    return ok
  end
  local function saveTraining()
    if type(writefile) ~= "function" then return false end
    local ok = pcall(function() writefile(TRAINING_FILE, HttpService:JSONEncode(brain:exportTraining())) end)
    if ok then
      State.trainingSavedAt = now()
      brain.trainingDirty = false
      brain.trainingUrgent = false
      Training.saveText(false)
    end
    return ok
  end
  -- THE BACKUP. Every start, the training file as it was is copied to
  -- UndyingHeroAI_training_backup.json, but never a smaller one over a
  -- bigger one. If the training file is missing, can't be read (a write cut
  -- short when the game closed), or holds much less than the backup, the
  -- backup is loaded instead: what it had learned comes back by itself.
  Training.BACKUP_FILE = "UndyingHeroAI_training_backup.json"
  function Training.read(file)
    local data, raw = nil, nil
    pcall(function()
      if isfile(file) then
        raw = readfile(file)
        data = HttpService:JSONDecode(raw)
      end
    end)
    if type(data) ~= "table" then return nil, nil, -1 end
    -- how much is in it: the network's learning steps, and 50 for every player and learned attack
    local size = 0
    pcall(function()
      size = tonumber(data.net and data.net.steps) or 0
      for _ in pairs(data.profiles or {}) do size = size + 50 end
      for _ in pairs(data.atkBook or {}) do size = size + 50 end
    end)
    return data, raw, size
  end
  local function loadTraining()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return end
    local main, mainRaw, mainSize = Training.read(TRAINING_FILE)
    local back, _, backSize = Training.read(Training.BACKUP_FILE)
    local use, from = main, "file"
    if back and (not main or mainSize < backSize * 0.5) then use, from = back, "backup" end
    if use then
      pcall(function()
        local ok, n = brain:importTraining(use)
        if ok then
          State.trainingLoaded = n
          State.trainingFrom = from
        end
      end)
    end
    if main and mainRaw and mainSize > 0 and mainSize >= backSize and type(writefile) == "function" then
      pcall(function() writefile(Training.BACKUP_FILE, mainRaw) end)
    end
    if from == "backup" and State.trainingLoaded then
      pcall(function()
        task.delay(4, function()
          notify("Undying Hero AI", "The training file was empty or unreadable: what it had learned was brought back from the backup copy")
        end)
      end)
    end
  end
  function Training.forget()
    brain.profiles, brain.routeBook, brain.moveBook, brain.routeFail = {}, {}, {}, {}
    for _, m in pairs(brain.mem) do m.prof = nil end
    -- The network too (it kept everything it had learned): the weights of a
    -- newly built one are put in through the brain's own export and import.
    pcall(function() brain:importTraining({ net = Brain.new(brain.cfg):exportTraining().net }) end)
    saveTraining()
    -- (asked for on purpose, from the console: the backup goes too, or the next start would bring it all back)
    if type(writefile) == "function" then
      pcall(function() writefile(Training.BACKUP_FILE, HttpService:JSONEncode(brain:exportTraining())) end)
    end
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
  -- Trees, walls, rocks: where sixteen rays from us hit something that is
  -- not a character. For the map in the thinking view, and so the AI walks
  -- round what is in its way.
  Think.scan = function(root)
    local exclude = {}
    if LocalPlayer.Character then exclude[#exclude + 1] = LocalPlayer.Character end
    local live = workspace:FindFirstChild("Live")
    if live then exclude[#exclude + 1] = live end
    rayParams.FilterDescendantsInstances = exclude
    local out = {}
    local origin = root.Position
    for i = 0, 15 do
      local a = i / 16 * math.pi * 2
      local dir = Vector3.new(math.cos(a), 0, math.sin(a))
      local hit = workspace:Raycast(origin, dir * 45, rayParams)
      if hit then out[#out + 1] = { x = hit.Position.X, z = hit.Position.Z } end
    end
    State.obstacles = out
  end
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
      local tag = e.state
      if e.doing then tag = tostring(e.doing) end
      local label = tostring(e.name or "?")
      if e.kit then label = label .. " (" .. tostring(e.kit) .. ")" end
      if tag ~= "idle" then label = label .. " [" .. tag .. "]" end
      if e.dy and math.abs(e.dy) > 3 then label = label .. (e.dy > 0 and " up " or " down ") .. math.floor(math.abs(e.dy) + 0.5) end
      if e.ping and e.ping > 0 then label = label .. " " .. math.floor(e.ping * 1000 + 0.5) .. "ms" end
      d.name.Text = label
      d.dot.Visible, d.ghost.Visible, d.face.Visible, d.name.Visible = true, true, true, true
      shown = i
      if e.target then target = e end
    end
    for i = shown + 1, #Think.dots do
      local d = Think.dots[i]
      d.dot.Visible, d.ghost.Visible, d.face.Visible, d.name.Visible = false, false, false, false
    end
    -- what stands around (grey) and the effects on the ground (purple)
    Think.marks = Think.marks or {}
    local n = 0
    local function mark(x, z, size, col)
      n = n + 1
      local f = Think.marks[n]
      if not f then
        f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 0 }, Think.map)
        Think.marks[n] = f
      end
      f.Size = UDim2.fromOffset(size, size)
      f.Position = UDim2.new(0.5, (x - mx) * scale, 0.5, (z - mz) * scale)
      f.BackgroundColor3 = col
      f.Visible = true
    end
    for _, p in ipairs(ts.obstacles or {}) do
      if n < 40 then mark(p.x, p.z, 5, Color3.fromRGB(110, 115, 130)) end
    end
    for _, h in ipairs(ts.hazards or {}) do
      if n < 40 and h.pos then mark(h.pos.x, h.pos.z, math.max(6, (h.radius or 3) * 2 * scale), Color3.fromRGB(170, 90, 220)) end
    end
    for i = n + 1, #Think.marks do Think.marks[i].Visible = false end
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
  -- measures how long the script itself takes per frame, as a share of the
  -- frame, and moves between four load levels. Lower levels think a little
  -- less often and learn a little less per frame; the fighting logic is the
  -- same. A low frame rate alone changes nothing: a phone that runs the game
  -- at 30 fps isn't slow because of us, and thinking less wouldn't speed it up.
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
    local share = cost / (1000 / math.max(fps, 1))         -- how much of a frame is ours
    local slow = fps < 38                                  -- the game is struggling: less is allowed then
    local heavy = share > 0.18 or (slow and share > 0.08)
    -- Whatever the frame rate: we aren't what slows it. (Well under the
    -- limit, so that the level above, which costs more, isn't too heavy at once.)
    local easy = share < (slow and 0.04 or 0.06)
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
      "Hits it has taken this run: " .. tostring(lg.hitsTaken) .. "   attacks learned from being hit: " .. tostring(lg.attacks),
      string.format("Reward: %+d (damage dealt %d, health lost %d, %d wins, %d losses)",
        math.floor((lg.rewards.got or 0) + 0.5), math.floor((lg.rewards.dealt or 0) + 0.5), math.floor((lg.rewards.lost or 0) + 0.5),
        lg.rewards.win or 0, lg.rewards.loss or 0),
      string.format("Neural network: %d weights, %d samples, %d learning steps, right %d%% of the time",
        lg.weights, lg.samples, lg.steps, math.floor(lg.acc * 100 + 0.5)),
      "Live learning is " .. (brain.cfg.learnLive and "ON" or (Perf.userLearn and "PAUSED (minimum speed mode)" or "OFF")),
    }, "\n")
  end
  local function showLogged()
    -- (the readable copy of the weights is written too, so it can be opened on the device)
    local wrote = Training.saveText(true)
    notify("What the AI has logged", loggedText() .. (wrote and ("\nWeights written to " .. Training.TEXT_FILE) or ""))
    if UI.loggedInfo then pcall(function() UI.loggedInfo:SetDesc(loggedText()) end) end
  end
  -- The menu switch is your choice (Perf.userLearn) and stays as you set it.
  -- The minimum speed mode pauses learning on top of it and gives it back.
  local function setLiveLearning(on)
    Perf.userLearn = on and true or false
    brain:configure({ learnLive = on and Perf.LEVELS[math.max(Perf.level, 0)].learn and true or false })
    if UI.liveToggle then pcall(function() UI.liveToggle:Set(Perf.userLearn) end) end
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
    -- Guarding: what the game says (its "Blocking" attribute). Our own held
    -- key only counts until that attribute has been seen once: the key can be
    -- down with no guard up (a press the game threw away while we were held).
    local blocking = Input.held[Settings.Keys.Block] == true
    local okB, attr = pcall(function() return char:GetAttribute("Blocking") end)
    if okB and attr ~= nil then State.blockAttrSeen = true end
    if State.blockAttrSeen then blocking = okB and attr == true end
    local ult = readUlt(char)
    local own = watchCharacter(char)
    -- One of our own animations is playing: known by its id or name, or only
    -- guessed from its timing but started right after we pressed something
    -- (TSB plays plenty of other one-shot animations: hit reactions, landings).
    local fromPress = own.sure or own.start <= State.lastActionT + 0.6 and own.start >= State.lastActionT - 0.05
    local mine = own.action ~= nil and t < own.endT and fromPress
    -- Stunned: the game has rooted us (walk speed 0) and that isn't our guard
    -- or a move of our own: its animation is playing (the track itself says
    -- so: its length is often not known yet when it starts), the brain is
    -- still inside the move it pressed, or we pressed something a moment ago
    -- and the game hasn't shown it yet. Having been hit since our last press
    -- settles it whatever is playing. This used to need a whole second without
    -- any press of ours, and our own guard key hid it: the AI was almost
    -- never told, and kept pressing keys the game was throwing away.
    local hurtAt = State.hurtAt or -10
    local hit = t - hurtAt < 1.5 and hurtAt > State.lastActionT
    local playing = false
    pcall(function() playing = own.track.IsPlaying == true and t < own.start + 4 end)
    local ours = mine or (playing and own.action ~= nil and fromPress) or t < (tonumber(brain.lockUntil) or 0)
      or t - State.lastActionT < 0.3
    local stunned = (not rag) and hum.WalkSpeed < 1 and not blocking and (hit or not ours)
    -- busy = one of our own moves is playing (a dash or the guard isn't one);
    -- a guessed animation that didn't follow a press would freeze the AI
    local acting = mine and own.action ~= "dash" and own.action ~= "side" and own.action ~= "block"
    -- an M1's animation can run far longer than the swing; the brain times
    -- the string itself, so a guessed M1 animation only holds us briefly
    if acting and (own.action == "m1" or (not own.sure and State.lastActionKind == "m1")) and t > own.start + 0.28 then
      acting = false
    end
    if not finite(v.X) or not finite(v.Z) then v = Vector3.new(0, 0, 0) end
    local myKit, myAwake = toolInfo(LocalPlayer, char, t)
    if Settings.WallScan then
      pcall(function()
        local wdir, wdist = wallInfo(char, root)
        State.myWall = wdir and { dir = { x = wdir.X, z = wdir.Z }, dist = wdist } or nil
      end)
    else
      State.myWall = nil
    end
    if not State.myToolsT or t - State.myToolsT > 0.5 then
      State.myToolsT = t
      local set, any = {}, false
      pcall(function()
        for _, holder in ipairs({ char, LocalPlayer:FindFirstChildOfClass("Backpack") }) do
          for _, tl in ipairs(holder:GetChildren()) do
            if tl:IsA("Tool") then
              set[toolKey(tl.Name)] = true
              local okA, attr = pcall(function() return tl:GetAttribute("Name") end)
              if okA and type(attr) == "string" and attr ~= "" then set[toolKey(attr)] = true end
              any = true
            end
          end
        end
      end)
      State.myTools = any and set or nil
    end
    local shown = (myAwake and myKit == brain.cfg.kit) or (awakeState(char, LocalPlayer, t, false))
    -- Our own awakening press (see fireActions): kept once the game shows it
    -- (the awakened moves are there, the game flags it, or the bar is no
    -- longer full), dropped when the bar still reads full a moment later.
    local try = State.awakenTry
    if try then
      if shown or (ult ~= nil and ult < 99.5) then
        State.awakenedUntil = try.t + try.dur
        State.awakenTry = nil
      elseif t - try.t > 1.5 then
        State.awakenTry, State.awakenFailAt = nil, t
        State.awakenedUntil = 0
      end
    end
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
      awakened = State.awakenedUntil > t or shown,
      cooldowns = cds,
      stunned = stunned, ragdolled = rag, busy = acting, actionAt = own.start, walkSpeed = hum.WalkSpeed,
      busyKnown = Settings.ConfirmMoves and own.hooked == true,
      blocking = blocking, dead = hum.Health <= 0,
      -- the nearest wall around us (to get out when pinned against one, and
      -- to side dash away from it), and the move tools on our bar right now
      -- (a move whose tool isn't there is never pressed)
      wallDir = State.myWall and State.myWall.dir or nil, wallDist = State.myWall and State.myWall.dist or nil,
      tools = State.myTools,
    }
  end

  local function othersSnapshot(myChar, myRoot, t)
    local out, byId = {}, {}
    local maxD = brain.cfg.detectRadius * 1.2
    local farModel, farDist, farPlayer = nil, 1e9, nil
    -- One character at a time, each inside its own pcall: a malformed model
    -- (a decoy whose "HumanoidRootPart" isn't a part, a body being removed)
    -- is skipped. It used to stop the whole frame: no decision was made, and
    -- the last one kept driving the character.
    local function look(model)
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
          o.animId = info.id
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
        pcall(function()
          local pg = player and player:GetAttribute("Ping")
          if type(pg) == "number" and pg >= 0 and pg < 2000 then o.ping = pg / 1000 end
        end)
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
    for _, model in ipairs(gatherCharacters()) do
      if model ~= myChar and not pcall(look, model) then
        -- (counted once each, for the diagnostics)
        State.badSeen = State.badSeen or setmetatable({}, { __mode = "k" })
        if not State.badSeen[model] then
          State.badSeen[model] = true
          State.badModels = (State.badModels or 0) + 1
        end
      end
    end
    pcall(function()
      if not farModel then return end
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
    end)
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
      -- The key and the message go out once per decision (this runs every
      -- frame, twice, with the same decision: one jump used to go out as
      -- several messages), and not again while the last one is still held.
      local clock = now()
      if State.jumpFor ~= it and clock - (State.jumpAt or -10) >= 0.1 then
        State.jumpAt = clock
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
      State.jumpFor = it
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
      -- (four moves in a row sent as messages with no animation starting on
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
      if bar and bar >= 100 then
        -- Believed for a moment only: the game throws the press away when we
        -- are held or in the middle of a move. selfSnapshot keeps the belief
        -- once the game shows the awakening, and drops it if the bar still
        -- reads full. (A press that was just thrown away isn't believed at
        -- all the next time, until the game shows it.)
        if t - (State.awakenFailAt or -100) > 30 then State.awakenedUntil = t + 1.5 end
        State.awakenTry = { t = t, dur = brain.kit.awakenDuration or 50 }
      end
    end
    if it.m1 and not it.block then
      -- (Input.punch keeps the M1 watchdog's books; a press that is held back isn't counted as thrown)
      if it.jumpOrder == "jumpfirst" then
        -- true downslam on high ping: the jump goes out first, the M1 right after
        task.delay(0.05, function() if State.enabled then Input.punch() end end)
      else
        Input.punch()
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
      if dbg and dbg.vs then
        txt = txt .. "\nvs " .. tostring(dbg.vs)
        if dbg.rating and dbg.rating ~= "unknown" then txt = txt .. " (" .. tostring(dbg.rating) .. ")" end
      elseif dbg and dbg.rating and dbg.rating ~= "unknown" then
        txt = txt .. "\nthey look " .. tostring(dbg.rating)
      end
      if dbg and dbg.theirs then txt = txt .. "\ntheir " .. tostring(dbg.theirs) end
      if dbg and dbg.theirPing then txt = txt .. "\ntheir ping " .. tostring(dbg.theirPing) .. " ms" end
      if dbg and dbg.sees and dbg.sees ~= "-" then txt = txt .. "\nsees: " .. tostring(dbg.sees) end
      if dbg and dbg.lastHit then txt = txt .. "\nlast punch: " .. tostring(dbg.lastHit) end
      if dbg and dbg.hitBy then txt = txt .. "\nhit by " .. tostring(dbg.hitBy) end
      if dbg and dbg.reward then txt = txt .. "\nreward " .. tostring(dbg.reward) end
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
    -- training: saved at once after a win or a loss, otherwise at most every
    -- 20 s when something was learned (every hit teaches it something now,
    -- and a save writes the whole network out), and every 30 s regardless.
    -- A save that failed (no file access, a full disk) waits 30 s too.
    local clock = now()
    local since = clock - (State.trainingSavedAt or -10)
    if (brain.trainingDirty and clock >= (State.trainingRetryAt or -10) and (brain.trainingUrgent or since > 20)) or since > 30 then
      State.trainingSavedAt = clock
      local okSave, saved = pcall(saveTraining)
      if not (okSave and saved) then State.trainingRetryAt = clock + 30 end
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
    -- every frame: were we just hit, and did our last punch show (M1 watchdog)
    pcall(Input.watch, char, hum, t)
    -- The time owed is carried over (by at most one interval): with the mark
    -- simply set to "now", a frame as long as the interval missed every other
    -- frame, and it decided about half as often as the setting says.
    local every = 1 / math.max(Settings.BrainHz, 5)
    if State.thinkNow or t - State.lastDecision >= every then
      if State.thinkNow then
        State.thinkNow, State.lastDecision = nil, t      -- asked for early (someone near started something): nothing is owed
      else
        State.lastDecision = math.max(State.lastDecision + every, t - every)
      end
      local others, byId = othersSnapshot(char, root, t)
      if Settings.WallScan and t - (State.obsAt or -10) > 0.5 then
        State.obsAt = t
        pcall(Think.scan, root)
      end
      local snap = {
        t = t, ping = State.ping,
        self = selfSnapshot(char, hum, root, t),
        others = others,
        guessing = true,     -- stuns and guards aren't readable here: the brain works them out
        -- measured here: seconds from our punch press to the game showing the
        -- punch on our character (nil until seen three times), and the frame rate
        inputLag = (State.lagN or 0) >= 3 and State.lagEma or nil,
        fps = State.fpsEma,
        obstacles = State.obstacles,
      }
      snap.projectiles, snap.hazards = scanProjectiles(root.Position, char)
      local ok, it = pcall(brain.update, brain, snap, dt)
      if ok and it and it.lookAt and finite(it.lookAt.x) and finite(it.lookAt.z) then
        State.aim = { x = it.lookAt.x, y = (finite(it.lookAt.y or 0) and it.lookAt.y) or root.Position.Y, z = it.lookAt.z, t = t }
      end
      if ok and it then
        State.stepFails = 0
        State.intent = it
        State.targetModel = it.targetId and byId[it.targetId] or nil
        fireActions(it, char, hum, root, t)
        pcall(updateHighlight, State.targetModel)
        pcall(updateOverlay, char, it)
        pcall(updateThreatMarks, it, byId)
      else
        State.errors = State.errors + 1
        State.lastError = tostring(it)
        State.stepFails = (State.stepFails or 0) + 1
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
  -- an "InDash" child, and a dash is far faster than a run. Three asked-for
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
    UI.quiet(UI.cameraMode, "Select", mode)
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
    UI.quiet(UI.targetMode, "Select", Settings.TargetMode)
    UI.quiet(UI.lockDropdown, "Select", Settings.SelectedPlayer)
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
      State.awakenedUntil, State.awakenTry = 0, nil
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
    UI.quiet(UI.charPick, "Select", Settings.Character == "Auto" and AUTO_CHAR or kitName(Settings.Character))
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
      "AI on: " .. tostring(State.enabled) .. "   runtime errors: " .. State.errors .. "   last: " .. tostring(State.lastError)
        .. "   malformed characters skipped: " .. tostring(State.badModels or 0),
      "last switched off by: " .. tostring(State.offWhy or "-"),
      "speed: " .. Perf.text() .. "   press to punch: "
        .. ((State.lagN or 0) >= 3 and string.format("%.0f ms", State.lagEma * 1000) or "not measured yet"),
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
    State.unloading = true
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
        IgnoreAlerts = true,     -- (no "you will not be able to open it again" dialog: its X only hides, see below)
      })
    end)
    if not okWin or win == nil then
      State.windUIError = "window: " .. tostring(win)
      return
    end
    Window = win
    -- THE WINDOW'S OWN X. In WindUI the X on the top bar destroys the window,
    -- and with it WindUI's notifications, dropdowns and every menu control,
    -- for good ("You will not be able to open it again"). Here it only hides
    -- the window, like the "-" next to it: the MENU button, RightShift or
    -- WindUI's own open button brings it back. (The script's own unload
    -- still destroys it, through the kept original.)
    pcall(function()
      local realDestroy = Window.Destroy
      if type(realDestroy) == "function" then
        State.windowDestroy = realDestroy
        Window.Destroy = function(self, ...)
          if State.unloading then return realDestroy(self, ...) end
          pcall(function()
            if self.Closed ~= true then self:Close() end
          end)
          notify("Undying Hero AI", "Menu hidden, not closed. The MENU button brings it back.")
          return { Destroy = function() end }
        end
      end
    end)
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
        if (UI.silent or 0) > 0 then return end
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
    Main:Toggle({ Title = "Automatic speed", Desc = "Watches how much of each frame the script itself takes and lightens its load when that is too much (thinks a little less often, learns a little less per frame). A game that is slow for other reasons doesn't lower it. Off = stays on the mode below",
      Value = Settings.AutoPerf, Callback = function(v) Settings.AutoPerf = v and true or false end })
    Main:Dropdown({ Title = "Speed mode", Desc = "Full: 60 decisions a second. Phone: 45. Light: 30. Minimum: 20, learning paused. Automatic speed moves between them by itself",
      Values = { "full", "phone", "light", "minimum" }, Value = Perf.LEVELS[math.max(Perf.level, 0)].name,
      Callback = function(v)
        if type(v) == "table" then v = v[1] or v.Title end
        for lv = 0, 3 do if Perf.LEVELS[lv].name == v then Perf.apply(lv) end end
      end })
    UI.liveToggle = Main:Toggle({ Title = "Live learning (neural network)", Desc = "A small neural network learns while you play: from what it sees of each player it predicts whether they are about to attack. Off = it stops learning and keeps what it knows. (The minimum speed mode pauses it whatever this says)",
      Value = Perf.userLearn, Callback = function(v)
        v = v and true or false
        if v ~= Perf.userLearn then setLiveLearning(v) end
      end })
    UI.loggedInfo = Main:Paragraph({ Title = "What it has logged", Desc = loggedText() })
    Main:Button({ Title = "Show what it has logged", Desc = "Same as the LOGGED button on the panel", Callback = showLogged })
    UI.trainInfo = Main:Paragraph({ Title = "Training", Desc = "Loaded " .. tostring(State.trainingLoaded or 0) .. " player(s) from the last runs. Saved to UndyingHeroAI_training.json after every win or loss and every 30 s." })
    Main:Button({ Title = "Save the weights where I can read them",
      Desc = "Writes " .. Training.TEXT_FILE .. " (every weight, and what it knows about each player) next to the training file, in your executor's workspace folder",
      Callback = function()
        saveTraining()
        local ok = Training.saveText(true)
        notify("Undying Hero AI", ok and ("Saved " .. Training.TEXT_FILE .. " and UndyingHeroAI_training.json in the executor's workspace folder (Delta: the Delta folder in your phone's storage, then Workspace)")
          or "This executor can't write files (no writefile)")
      end })
    Main:Button({ Title = "Save training now", Callback = function()
      local ok = saveTraining()
      notify("Undying Hero AI", ok and ("Training saved: " .. Training.count() .. " player(s)") or "This executor can't write files: training lasts for this run only")
    end })
    -- (3.5.7: there is no button that deletes the training any more. One tap on
    -- it, next to the save buttons, wiped everything it had learned, with no
    -- way back. Training.forget() is still there for the console.)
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
        if (UI.silent or 0) > 0 then return end
        if type(v) == "table" then v = v[1] or v.Title end
        if v ~= lockedName() then lockOnto(v) end
      end })
    Main:Button({ Title = "Lock onto my target / the nearest player", Desc = "Same as the LOCK button on the panel",
      Callback = function() if not lockedName() then toggleLock() end end })
    Main:Button({ Title = "Unlock", Desc = "Back to fighting the nearest player",
      Callback = function() if lockedName() then lockOnto(nil) end end })
    Main:Button({ Title = "Refresh the player list",
      Callback = function() UI.quiet(UI.lockDropdown, "Refresh", playerNames()) end })
    UI.keys.lock = Main:Keybind({ Title = "Lock key", Desc = "Lock onto your current target (or the nearest player); press again to unlock", Value = Settings.LockKey,
      Blacklist = aiKeys(), CanChange = not IS_TOUCH,
      Callback = hotkey("lock", toggleLock) })
    UI.targetMode = Main:Dropdown({ Title = "Target Mode", Values = TARGET_MODES, Value = Settings.TargetMode,
      Callback = function(v)
        if (UI.silent or 0) > 0 then return end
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
    brainToggle(Combat, "Read forward dashes", "Someone dashing at you from up to 26 studs: side dash out of the line, or guard it", "expRushRead")
    brainToggle(Combat, "Guard on the way in against dashers", "Walk in behind the guard against a player who has dashed in before. Off by default: it guarded far too much", "guardWalk")
    brainToggle(Combat, "Guard while the string cools down", "Hold the guard when your own punches are on cooldown and they stand in reach. Off by default: it guards only what is thrown", "idleGuard")
    brainToggle(Combat, "Counter only when it can work", "Throw the counter only if the stance can be up before their hit lands (their startup, your ping)", "counterMath")
    brainToggle(Combat, "Counter their next punch", "While guarding their string, throw the counter just before their next punch is due", "counterRead")
    brainToggle(Combat, "Break out of combos", "Stunned in their string: when they leave the ground or pause, counter or side dash out", "comboBreak")
    brainToggle(Combat, "Read leaping moves", "Someone in the air and coming at you: side dash out from under it", "readLeaps")
    brainToggle(Combat, "Stay out of effects", "Walk around tornadoes, coffins and other lingering effects; dash out when one holds you", "avoidHazards")
    brainToggle(Combat, "Don't get sandwiched", "Two on one: back out until both enemies are in front before attacking (people only standing near don't count)", "flankGuard")
    brainToggle(Combat, "No dash into a guard or counter", "A forward dash is stopped by a guard and caught by a counter: no dash in at a raised guard or a counter stance it can see", "safeDashIn")
    brainToggle(Combat, "Check that hits land", "Their health has to drop. At most three punches go out unconfirmed, the 4th never does, and no move, dash or jump follows a punch that did not land", "confirmHits")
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
    brainToggle(Combat, "Keep-distance tactics", "Old behaviour: wait 6 to 14 studs out for some of the fight. Circles out of reach against real players: off by default", "standoff")
    brainToggle(Combat, "Jump strings (downslam)", "3 M1s, jump, M1. Off by default: the jump timing does not hold up in the live game, and the strings fail", "useDownslam")
    brainToggle(Combat, "Dash in first", "The way in is a forward dash thrown at the right distance: the dash lands the first hit, punches and a move follow", "dashFirst")
    brainToggle(Combat, "Dodge the first swing", "Side dash out of the first swing of their string and punish it, instead of guarding. No side dash ready: guard", "dodgeFirst")
    brainToggle(Combat, "Rate each player", "Works out how well each player defends and attacks (weak, average, strong), saves it, and fights them accordingly", "rateThem")
    brainToggle(Combat, "Drop a combo that failed", "A combo that failed once on a player is not tried on them again for a while", "dumpFailed")
    brainToggle(Combat, "Free choice", "No script: each moment it picks between the next punch and every ready move by chance to land x damage x its record on this player. Off: the style's fixed strings", "freeChoice")
    brainToggle(Combat, "Read their character", "An animation it cannot name, from a character it knows, in reach of one of that character's moves: read as that move and answered as it", "readKit")
    brainToggle(Combat, "Watch my back", "Anyone walking or dashing up behind while it fights is treated as an enemy and stepped out of", "watchBack")
    brainToggle(Combat, "Punch through on the get-up", "Half a second of stun immunity after standing up: punch through their punches (down twice in a row: side dash out instead)", "wakePunch")
    Combat:Toggle({ Title = "Wall combos", Desc = "Take a wall combo whenever the game offers one (someone knocked into a wall)",
      Value = Settings.WallCombo, Callback = function(v) Settings.WallCombo = v and true or false end })
    brainToggle(Combat, "Curved forward dash", "Forward dashes arc in from the side instead of a straight line", "curveDash")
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
    -- A button that clears something needs two taps within three seconds, and
    -- is never pressed by one of the AI's own clicks.
    UI.twice = function(key, what)
      if selfClicked() then return false end
      local t = os.clock()
      if UI.twiceKey == key and t - (UI.twiceAt or -10) < 3 then
        UI.twiceKey = nil
        return true
      end
      UI.twiceKey, UI.twiceAt = key, t
      notify("Undying Hero AI", "Tap again within 3 seconds to " .. what)
      return false
    end
    Exp:Button({ Title = "Forget this fight's enemy models", Desc = "Resets what it tracked about the players around it in this session (not the saved training). Tap twice",
      Callback = function()
        if not UI.twice("forget", "reset this session's enemy models") then return end
        brain:forget()
        notify("Undying Hero AI", "This session's enemy models were reset. The saved training is untouched")
      end })

    -- CAMERA & MOVEMENT
    local Cam = newTab({ Title = "Camera & Movement", Icon = "camera" })
    UI.cameraMode = Cam:Dropdown({ Title = "Camera mode", Desc = "Lock: snaps onto the target. Natural: no lock, the view turns toward the target like a person moving the camera. Off: you move the camera",
      Values = CAMERA_MODES, Value = Settings.CameraMode,
      Callback = function(v)
        if (UI.silent or 0) > 0 then return end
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
        if (UI.silent or 0) > 0 then return end      -- our own refresh of the list: not a pick
        if type(v) == "table" then v = v[1] or v.Title end
        Settings.SelectedPlayer = v
      end })
    Targets:Button({ Title = "Refresh player list",
      Callback = function() UI.quiet(UI.playerDropdown, "Refresh", playerNames()) end })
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
        if (UI.silent or 0) > 0 then return end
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
    Friends:Button({ Title = "Clear all friends", Desc = "Tap twice", Callback = function()
      if not UI.twice("friends", "clear the whole friends list") then return end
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
          if v ~= Settings.M1Method then State.m1Probe.tries, State.m1Probe.first = 3, nil end     -- your pick: stop switching it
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
    Debug:Toggle({ Title = "Switch M1 method when M1 isn't landing", Desc = "After 8 presses in a row that show no punch on your character, try the next method",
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
      UI.quiet(UI.targetMode, "Select", Settings.TargetMode)
    end)
    on("Menu", function()
      if not Window then return end
      local dead = false
      pcall(function() dead = Window.Destroyed == true end)
      if not dead then
        Window:Toggle()
        return
      end
      -- WindUI destroyed its window after all (another build of it, or its
      -- own code path): the panel becomes the whole menu, as when WindUI
      -- can't be downloaded
      Window = nil
      pcall(function() StarterGui:SetCore("SendNotification", { Title = "Undying Hero AI",
        Text = "The WindUI menu is gone. This panel now has every control; run the script again for the full menu.", Duration = 6 }) end)
      task.defer(function()
        pcall(function() P.destroy() end)
        local okP, np = pcall(buildPanel, true)
        if okP and type(np) == "table" then
          Panel = np
          pcall(function() Panel.setVisible(true); Panel.refresh() end)
        end
      end)
    end)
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
      State.unloading = true
      pcall(function() Window:Destroy() end)
      State.unloading = false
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
      State.stepFails = (State.stepFails or 0) + 1
      if State.errors % 60 == 1 then warn("[UndyingHeroAI] step error: " .. tostring(err)) end
    end
    -- Several frames in a row without a new decision (the step keeps failing):
    -- the last decision must not go on driving the character. Let go of
    -- everything until a decision can be made again.
    if (State.stepFails or 0) >= 5 and State.intent then
      State.intent, State.dashHold, State.dashPush = nil, nil, nil
      pcall(Input.releaseAll)
      pcall(function()
        local _, hum = getChar()
        if hum then hum:Move(Vector3.new(0, 0, 0), false) end
      end)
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
    State.awakenedUntil, State.awakenTry = 0, nil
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
    -- (quietly: a list refreshed by us must never count as a pick, see UI.quiet)
    local names = playerNames()
    UI.quiet(UI.playerDropdown, "Refresh", names)
    UI.quiet(UI.lockDropdown, "Refresh", names)
    UI.quiet(UI.friendPick, "Refresh", names)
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
    SaveTraining = saveTraining, LoadTraining = loadTraining, SetThinkView = setThinkView, Think = Think, Training = Training,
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
