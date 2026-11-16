# Level 1: First Light

Follows PLAN.md section 6 (template) exactly. All constants come from PLAN.md section 3. Words defined in PLAN.md (stud, world, tag, attribute, echo, signal, check) are used the same way here. **Level origin** = the floor top directly under the centre of `CP0_Pad` (PLAN.md 3.4), so the floor top is y 0 and the pad centre is y 0.5. East = +X, North = -Z, up = +Y. Part positions below are the part's centre, relative to the level origin. In the real map, add `(0, 0, 0)` because Level 1 is built at X = 0 (PLAN.md 3.4).

## 1. Summary

New idea: **you can switch worlds, and a switch changes what is solid.** Location: Sunflower Docks, a chain of golden floating docks over a shallow sea. Surprise: the first time you press E the dock turns to starlight, you float, and you can hop onto a step that was too tall a moment ago. Beats: 5. Target time: **solo 4 to 5 minutes, duo 3 to 4 minutes** (first-time players). The polished first minute is in section 10.

## 2. Teaches

- Press E to switch, and Night gravity is floaty: Beat 1.
- Parts belong to a world; a bridge that is whole in Day is gone at Night: Beat 2.
- Never switch while standing on a part of the world you are leaving (you fall): Beat 2.
- The mid-air switch: jump, press E in the air, land on something that only exists in the other world: Beat 3.
- Two plates that exist in different worlds, pressed at once (solo: echo; duo: two players): Beat 4.
- Jump off a plate and switch, so your echo stays on the plate: Beat 5.
- Falling costs a few seconds only (water sends you to a checkpoint): Beat 2.

## 3. Layout

```
 Top-down. East = right (+X). North = up the page (-Z). Each cell ~ 10 studs. Origin = [S].
 Heights (top surface): dock y=0 ; everything after Beat 1 is y=11 ; sea (hazard) y=-10.

 BEAT 1 DOCK + STEP            BEAT 2 BRIDGE      BEAT 3 PETALS (Day) / CAPS (Night)
 x -4..26                      x 26..66           x 66..113
 +------------------+                              
 |[S]  Pip  |STEP 11|=====glass bridge (Day)====[Isle]--P1--P2--P3 ..7.. [Cap] ..4..[Plaza]
 |     Luma |tall   |  20 long        CP2 here    4   6   6   |7 north    8x8
 +------------------+                                          \__[ShardCap] (Night only)
   CP0        CP1 on step top

 BEAT 4 PLAZA x 113..137           BEAT 5 DAWN ISLE + DOOR x 157..215
 +-----------+                     +---------+  6   [PetalPlate]  (Day, north)   
 | DayPlate  |                     |  CP4    |------[           ]
 |  (north)  |==Drawbridge 20==>   | Isle    |  6   [MoonCap+NightPlate] (Night, south)
 | NightPlate|  (rises from sea)   +---------+            \ 10 /--[DoorStep]|DOOR|[Exit]
 +-----------+                                                  
  CP3
```

Beat numbers: 1 = Dock + Tall Step (x -4..26), 2 = Glass Bridge (x 26..66), 3 = Petal Hop (x 66..113), 4 = Twin Plates (x 113..157), 5 = Dawn Door (x 157..215).

## 4. Parts list

Gaps are edge to edge. "Top" = top surface height. All Level 1 parts live in `Workspace.Levels.Level1`. Folder attributes: `LevelIndex=1`, `Title="First Light"`, `KillY=-50` (lowest platform surface is the sea at y = -10, minus 40).

Builder rules used (PLAN.md 3.4): (1) Plates are half-sunk: plate centre y = floor top, so plate top is 0.5 above the floor. (2) Checkpoint pads and the sea are `CanCollide = false`. (3) Checkpoint pads are rotated Orientation Y = -90 so the pad's LookVector points east (verify in Studio). (4) Nothing you can stand on (`CanCollide = true`) other than `DockMain` is within 12 studs of the face of `TallStep` (x 16). Scenery there is `CanCollide = false`. Reason: a Day player standing on something 2 tall next to the step would face a climb of 9, which a Day jump can reach (the highest Day ledge is 9), so the step would stop blocking Day.

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| **Beat 1** | | | | | | |
| DockMain | none | none | 30, 2, 16 | 11, -1, 0 | Both | x -4..26, top y 0 |
| CP0_Pad | Checkpoint | Order=0, StartWorld="Day" | 8, 1, 8 | 0, 0.5, 0 | Both | `SpawnLocation` sits on it, Neutral = true |
| DockRail_N | none | none | 8, 2, 1 | 0, 1, -7.5 | Both | x -4..4. Ends 12 studs from the face of the step (x 16), so it cannot be used to climb it: from the rail top the step is still 9 up, which a Day jump can reach, but the 12-stud gap is above the Day impossible gap (11) |
| DockRail_S | none | none | 8, 2, 1 | 0, 1, 7.5 | Both | same |
| DockRail_W | none | none | 1, 2, 16 | -3.5, 1, 0 | Both | stops walking backwards off the spawn |
| TallStep | none | none | 10, 11, 16 | 21, 5.5, 0 | Both | x 16..26, top y 11 (Day blocking height 11; Night required climb 11). Stone, no Truss, no climbable shape |
| NightShroom_1 | NightOnly | none | 2, 3, 2 | 10, 1.5, -3 | Night | glowing arrow of mushrooms, `CanCollide = false` |
| NightShroom_2 | NightOnly | none | 2, 3, 2 | 12, 1.5, 0 | Night | `CanCollide = false` |
| NightShroom_3 | NightOnly | none | 2, 3, 2 | 14, 1.5, 3 | Night | `CanCollide = false` |
| CP1_Pad | Checkpoint | Order=1, StartWorld="Day" | 8, 1, 8 | 20, 11.5, 0 | Both | on top of TallStep, `CanCollide = false` |
| **Beat 2** | | | | | | |
| GlassBridge | DayOnly | none | 20, 1, 6 | 36, 10.5, 0 | Day | x 26..46, top y 11, width 6 |
| BridgeGlassRail_N | DayOnly | none | 20, 2, 0.5 | 36, 12, -3.25 | Day | decor, `CanCollide = false` |
| BridgeGlassRail_S | DayOnly | none | 20, 2, 0.5 | 36, 12, 3.25 | Day | decor, `CanCollide = false` |
| BrokenStub_W | NightOnly | none | 4, 1, 6 | 28, 10.5, 0 | Night | cracked glow edge, `CanCollide = false` (tells the story: bridge is broken) |
| BrokenStub_E | NightOnly | none | 4, 1, 6 | 44, 10.5, 0 | Night | same |
| SunIsland | none | none | 20, 2, 16 | 56, 10, 0 | Both | x 46..66, top y 11 |
| CP2_Pad | Checkpoint | Order=2, StartWorld="Day" | 8, 1, 8 | 50, 11.5, 0 | Both | `CanCollide = false` |
| Sunwater | Hazard | none | 250, 1, 80 | 105, -10.5, 0 | Both | top y -10, x -20..230, z -40..40, `CanCollide = false`, `CanTouch = true`. The only hazard in the level |
| **Beat 3** | | | | | | |
| Petal_1 | DayOnly | none | 4, 2, 4 | 72, 10, 0 | Day | x 70..74, top y 11. Gap from SunIsland: 4 |
| Petal_2 | DayOnly | none | 4, 2, 4 | 82, 10, 0 | Day | x 80..84. Gap from Petal_1: 6 |
| Petal_3 | DayOnly | none | 4, 2, 4 | 92, 10, 0 | Day | x 90..94. Gap from Petal_2: 6 |
| PetalBud_1 | NightOnly | none | 3, 3, 3 | 72, 12.5, 0 | Night | closed bud where the petal was, `CanCollide = false` |
| PetalBud_2 | NightOnly | none | 3, 3, 3 | 82, 12.5, 0 | Night | `CanCollide = false` |
| PetalBud_3 | NightOnly | none | 3, 3, 3 | 92, 12.5, 0 | Night | `CanCollide = false` |
| MoonCap_Route | NightOnly | none | 8, 2, 8 | 105, 10, 0 | Night | x 101..109, z -4..4, top y 11. Gap from Petal_3: 7 |
| MoonCap_Shard | NightOnly | none | 8, 2, 8 | 92, 10, -13 | Night | x 88..96, z -17..-9. Gap from Petal_3 (north edge z = -2): 7. Gap to MoonCap_Route: 5 in x |
| StarShard_L1 | StarShard, NightOnly | ShardId="L1" | 2, 2, 2 | 92, 13, -13 | Night | floats 1 stud above MoonCap_Shard top |
| BigSunflower | none | none | 6, 30, 6 | 82, 15, 24 | Both | scenery, `CanCollide = false`, far from the route |
| **Beat 4** | | | | | | |
| Plaza | none | none | 24, 2, 24 | 125, 10, 0 | Both | x 113..137, z -12..12, top y 11. Gap from MoonCap_Route: 4 |
| CP3_Pad | Checkpoint | Order=3, StartWorld="Day" | 8, 1, 8 | 118, 11.5, 0 | Both | `CanCollide = false` |
| PlateGate_Day | Plate, DayOnly | Signal="L1_Gate" | 6, 1, 6 | 127, 11, -6 | Day | z -9..-3, top y 11.5 (half-sunk) |
| PlateGate_Night | Plate, NightOnly | Signal="L1_Gate" | 6, 1, 6 | 127, 11, 6 | Night | z 3..9, top y 11.5. 12 studs (centre to centre) from the Day plate |
| Drawbridge | Mover | Signal="L1_Gate", MoveOffset=(0,25,0), MoveTime=2, Latch=true | 20, 1, 8 | rest: 147, -14.5, 0 (open: 147, 10.5, 0) | Both | rests 4 studs under the sea surface; rises to x 137..157, top y 11 |
| **Beat 5** | | | | | | |
| DawnIsle | none | none | 24, 2, 24 | 169, 10, 0 | Both | x 157..181, z -12..12, top y 11. Gap from Plaza (bridge up): 20 |
| CP4_Pad | Checkpoint | Order=4, StartWorld="Day" | 8, 1, 8 | 162, 11.5, 0 | Both | `CanCollide = false` |
| SunPetal_Plate | DayOnly | none | 6, 2, 6 | 190, 10, -9 | Day | x 187..193, z -12..-6, top y 11. Gap from DawnIsle: 6 |
| PlateExit_Day | Plate, DayOnly | Signal="L1_Exit" | 6, 1, 6 | 190, 11, -9 | Day | on SunPetal_Plate, top y 11.5 |
| MoonCap_Plate | NightOnly | none | 8, 2, 8 | 191, 10, 5 | Night | x 187..195, z 1..9, top y 11. Gap from DawnIsle: 6. Gap from SunPetal_Plate (z -6 to 1): 7 |
| PlateExit_Night | Plate, NightOnly | Signal="L1_Exit" | 6, 1, 6 | 191, 11, 5 | Night | on MoonCap_Plate, top y 11.5 |
| DoorStep | none | none | 10, 2, 10 | 210, 10, 0 | Both | x 205..215, z -5..5, top y 11. Gap from MoonCap_Plate: 10 |
| DawnDoor | Mover | Signal="L1_Exit", MoveOffset=(0,18,0), MoveTime=1.5, Latch=true | 1, 18, 10 | 211, 20, 0 | Both | closed: y 11..29. Open: bottom at y 29. 18 tall: the Night blocking height (and above the Day one, 11) |
| DoorWall_N | none | none | 1, 18, 10 | 211, 20, -10 | Both | z -15..-5, stops a Night jump around the door (way around about 20 studs, Beat 5) |
| DoorWall_S | none | none | 1, 18, 10 | 211, 20, 10 | Both | z 5..15 |
| ExitPortal | Exit | NeedsLantern=false | 2, 8, 8 | 213.5, 15, 0 | Both | glowing doorway (Solara gold + sunrise glow) |
| **NPCs** | see section 9 | | | | | NPC models, positions in section 9. Day NPCs are `DayOnly`, Night NPCs are `NightOnly`, all `CanCollide = false` |

## 5. Signals

A signal is on when every plate with that name is pressed. Both movers below are `Latch = true`, so they only ever open a path and can never trap anyone (PLAN.md 4.3, rule 3). The latch lasts until the level resets (`resetLevel`), not until a respawn.

| Signal | Plates (with world) | Movers (with world, MoveOffset / TurnDegrees, Latch) | What it opens |
|---|---|---|---|
| `L1_Gate` | `PlateGate_Day` (Day), `PlateGate_Night` (Night) | `Drawbridge` (Both), MoveOffset (0, 25, 0), TurnDegrees 0, MoveTime 2, Latch true | A 20-stud bridge from the Plaza to Dawn Isle |
| `L1_Exit` | `PlateExit_Day` (Day), `PlateExit_Night` (Night) | `DawnDoor` (Both), MoveOffset (0, 18, 0), TurnDegrees 0, MoveTime 1.5, Latch true | The door in front of `ExitPortal` |

Check: starting the server prints no builder warning for Level 1 (every Signal has at least one Plate and one Mover; no duplicate Order; KillY present).

## 6. Beats

"Press E" = the switch key (PLAN.md 2.2). Every figure uses the numbers measured in Roblox Studio on 14 November 2026 (PLAN.md 3.1). A figure marked "computed" comes from the formulas and is **verify in Studio**. Each beat's "Reset path" bullet also lists how a player could get stuck or cheat, and what stops them.

### Beat 1: Dock and Tall Step (first switch, no risk)

- **Goal:** press E once, feel the Night gravity, and climb the 11-stud step that cannot be climbed in Day. Nothing here can hurt you except walking off the dock into the sea (a 2-second respawn).
- **Solo solution:**
  1. Spawn on CP0 in Day. Walk east to Pip (4, 1, 4); his line tells you to press E.
  2. Press E anywhere on the dock. You are in Night. An echo appears at your feet in Day (harmless here; it just stands there).
  3. Walk east until you are within 6 studs of the face of `TallStep` (x = 10 or more) and jump while holding forward. In Night you rise 14.65 studs and land on top (y = 11).
  4. Touching `CP1_Pad` saves the checkpoint (Order 1).
- **Duo solution:** the same, done by each player on their own. No echoes (duo mode). The players may be in different worlds; nothing in this beat needs them together. A player who stays in Day sees Pip and the dock; the other sees Luma and the glowing mushrooms.
- **Numbers used:** `TallStep` height 11. Day cannot climb it: 11 is the Day blocking height, and the highest ledge a Day jump gets onto is 9 (10 fails; Day jump height 7.27). Night can: 11 is the Night required climb (the most a level may ask), the Night jump height is 14.65, and 11 is below the Night grey zone (12 to 17). Margin in Night: 3.65 studs. In the ruler course a Night ledge of 11 was reached from 2, 5 and 9 studs away. Time above 11 studs in a Night jump is about 0.55 s (computed), covering about 8.7 studs forward, so a jump started within 6 studs of the face works. Headroom: nothing overhead within 20 studs (Night jump height 14.65 plus about 5 for the body).
- **Reset path:** walking off the dock, or any fall, lands in `Sunwater` and sends you to CP0 (Order 0, Day), or CP1 once touched. The Reset button does the same. Cold start from CP0 with no echo: yes.
  - Stuck or cheat: (a) Climbing in Day: from the dock floor the step is 11, the Day blocking height, and a Day jump gets onto 9 at most, so it fails. Nothing else can be stood on within 12 studs of the face (the rails end at x 4 and the spawn pad ends at x 4, section 4 rule 4), so no standing surface shortens the climb. A jump that starts in Day rises only 7.27; pressing E in the air makes it a Night jump, which is the intended way up. (b) Pressing E on the step top: `TallStep` is Both, so you stay up. (c) Not discovering E: Pip's speech bubble and the free hint (section 9) say it, and the `NightShroom` arrow points at the step. (d) Jumping down from the step is safe (the dock is Both).
- **Check:** in Day, 10 jump attempts from the dock onto `TallStep` give 0 successes; in Night, 5 jumps from 6 studs away give at least 4 successes; the first E press prints one switch and `workspace.Gravity == 98.1` on that client.

### Beat 2: Glass Bridge (parts belong to a world)

- **Goal:** cross a 20-stud gap on a bridge that exists only in Day, and learn that switching while standing on a part of the world you are leaving drops you.
- **Solo solution:**
  1. Stand on `CP1_Pad` (step top). If you are in Night you see two cracked stubs and no bridge; press E to go to Day. The glass bridge appears.
  2. Walk east 20 studs across the bridge (about 1.3 s). Do not press E on the bridge.
  3. Touch `CP2_Pad` on `SunIsland` (Order 2).
- **Duo solution:** both players must be in Day to cross. A player in Night sees broken stubs and the partner walking on thin air (as an outline); the partner can press "Switch!" (callout) to tell them. Each player crosses on their own.
- **Numbers used:** gap 20 is at least the Day impossible gap (11) and the Night impossible gap (20), so no jump crosses it, even with a take-off switch (17.6 maximum). Bridge width 6 (path width 6 or more). A fall from y 11 to the sea at y -10 is 21 studs: about 0.46 s in Day gravity, 0.65 s in Night gravity (computed).
- **Reset path:** a fall lands in `Sunwater` and sends you to CP1 in Day, so the bridge is there again. If you pressed E on the bridge in solo, the echo you made stands in Day in mid-air where the bridge was; respawning into Day removes it (PLAN.md 2.5). Cold start from CP1: yes.
  - Stuck or cheat: (a) Jumping the gap in Night: 17.6 < 20, you land in the sea and respawn at CP1. (b) Switching on the bridge: you fall and respawn at CP1; the cost is about 3 s. (c) A partner in Night at CP1 cannot cross; pressing E takes them to Day (the bridge never blocks a switch, because switching into Day only tests Day solids and the stubs have `CanCollide = false`).
- **Check:** in Day, 5 crossings give 5 arrivals at `CP2_Pad` and 0 respawns; pressing E in the middle of the bridge gives a respawn at Order 1 within 2 s; in Night, 5 jumps off the step edge give 5 respawns at Order 1.

### Beat 3: Petal Hop (the mid-air switch)

- **Goal:** hop across three Day-only petals, then make the signature move once: jump, press E in the air, land on a Night-only mushroom cap 7 studs away.
- **Solo solution:**
  1. From CP2, walk east and jump to `Petal_1` (gap 4), `Petal_2` (gap 6), `Petal_3` (gap 6), all in Day.
  2. On `Petal_3`, stand at the east edge. Jump east. Press E while in the air, any time from 0.15 s after take-off until just before you would touch down.
  3. You land on `MoonCap_Route` in Night. The echo stays on `Petal_3` (the last ground you stood on was in Day, the world you left), harmless.
  4. Walk east and jump the 4-stud gap to `Plaza`. Touching `CP3_Pad` saves Order 3.
- **Duo solution:** both players do the three petals and the hop in Day, one after the other (petals are 4 by 4 and players never collide, so both can stand on one). Callouts help the timing. No echo.
- **Numbers used:** petal gaps 4, 6, 6 (Day safe gap 6). The hop gap is 7: with the switch at the top of the jump (about 0.25 s after take-off) you travel 10.13 studs (measured, PLAN.md 3.1; safe 7). The cap spans 7 to 15 studs from the take-off edge. Switch at the top: 10.13, in the middle of the cap. An earlier switch goes further: about 13 studs at 0.15 s and about 14 at 0.1 s, still on the cap; only a switch in the first 0.05 s or so goes past the far edge (computed, verify in Studio). A late switch, near the end of a Day jump, gives close to the flat Day distance of 8.8, still on the cap. A Day jump alone reaches 8.8, but the cap does not exist in Day, so a jump with no switch never lands. A switch at the instant of take-off gives the full Night flight (17.33 measured, PLAN.md 3.1), which overshoots the cap by about 2.3 studs (a retry). Cap to Plaza gap 4 (Night safe gap 12). Headroom: nothing overhead within 20 studs.
- **Reset path:** a fall lands in `Sunwater` and sends you to CP2 in Day. A Day echo (on `Petal_3`) is removed because you respawn into Day. Cold start from CP2: yes.
  - Stuck or cheat: (a) Pressing E while standing on a petal: it vanishes and you fall to CP2. (b) Stuck in Night on `SunIsland` seeing closed buds: press E to return to Day (`SunIsland` is Both, so the switch is never blocked there). (c) Reaching the cap from `SunIsland` in Night: the nearest cap edge (x = 101) is 35 studs away, above 20. (d) Late switch: if your feet are below the cap top (y 11) while your body is over the cap, the switch is refused with the "can't switch here" flash and you fall; retry. (e) A switch in the first 0.05 s or so after take-off lands you past the cap; retry.
- **Check:** 10 attempts with the switch at the top of the jump give at least 8 landings on `MoonCap_Route`; 10 attempts with no switch give 0; the Output shows exactly one switch per attempt.

### Beat 4: Twin Plates (two worlds at once)

- **Goal:** press a Day-only plate and a Night-only plate at the same moment to raise the drawbridge.
- **Solo solution:**
  1. Arrive on `Plaza` (CP3). You arrive in Night after Beat 3, so press E to be in Day first (or use (b) below, which starts in Night). Walk to `PlateGate_Day` (north plate, 127, 11, -6) and stand on it. It glows (Neon) when pressed.
  2. Press E. You are in Night; the echo stands on the Day plate, in Day, so the plate stays pressed.
  3. Walk 12 studs south to `PlateGate_Night` (visible now) and stand on it. Both plates are pressed: `Drawbridge` rises for 2 s and stays up.
  4. Walk east across the bridge to `DawnIsle`.
- **Duo solution:** player A stands on `PlateGate_Day` in Day. Player B presses E to be in Night and stands on `PlateGate_Night`. The bridge rises. Both cross. Either may switch freely afterwards.
- **Numbers used:** plates 6 by 1 by 6, half-sunk (top 0.5 above the floor), centres 12 apart, so walking between them takes under 1 s. Bridge gap 20: at least 20 (Night) and 11 (Day), so no jump crosses without the bridge, even with a take-off switch (17.6 maximum). The deck rests 4 studs under the sea surface, so nobody can stand on it before it rises.
- **Reset path:** a fall or Reset sends you to CP3 and removes a Day echo (a Night echo stays, as it is in the other world). Plates unpress when nobody stands on them. A latched bridge stays up, so a second visit is only a walk. Cold start from CP3 with the bridge down: yes (the steps above).
  - Stuck or cheat: (a) Standing on the Night plate while in Day: the server sees the plate but the player is not in its world, so nothing counts (PLAN.md 2.4). (b) Solo alternative, reverse order: go to Night first, stand on the Night plate, press E. You are in Day and the echo stays on the Night plate (in Night). Walk to the Day plate. Also works. (c) Jumping from the plaza corner to `DawnIsle` is also 20 studs and ends in the sea.
- **Check:** standing on only one plate for 10 s leaves the bridge down; both plates pressed (solo with echo, or duo) raise the deck to y 10.5 within 2.5 s; stepping off both plates afterwards leaves the bridge up.

### Beat 5: Dawn Door (the hop with an echo)

- **Goal:** open `DawnDoor` by pressing a Day-only plate on a petal and a Night-only plate on a cap, 7 studs apart, then walk through `ExitPortal`.
- **Solo solution (the hop):**
  1. Start at CP4 on `DawnIsle` in Day. Jump 6 studs to `SunPetal_Plate` (north). `PlateExit_Day` is pressed.
  2. Stand on the petal's south edge (z = -6). Jump south (toward +Z) and press E in the air, as in Beat 3.
  3. The echo stays on the petal in Day, so `PlateExit_Day` stays pressed. You land on `MoonCap_Plate` in Night and press `PlateExit_Night`. `DawnDoor` rises and stays up.
  4. Jump east 10 studs to `DoorStep` and walk through the door to `ExitPortal`.
- **Solo alternative (the fall):** from `DawnIsle` in Night, jump 6 studs onto `MoonCap_Plate`, then press E. The cap vanishes, you fall and respawn at CP4 in Day; the Night echo stays on the Night plate (PLAN.md 2.5). Walk to the petal plate in Day: both are pressed. Costs one respawn; allowed.
- **Duo solution:** A jumps to `SunPetal_Plate` in Day and waits. B presses E on `DawnIsle` (Night) and jumps 6 studs to `MoonCap_Plate`. The door opens (latched). B jumps 10 studs to `DoorStep`. A then does the hop (jump south, press E in the air) and joins. Either player touching `ExitPortal` ends the level for both (PLAN.md E8).
- **Numbers used:** isle to petal 6 (Day safe 6). Isle to cap 6 (Night safe 12). Petal to cap 7 (the Beat 3 hop, landing zone 7 to 15). Cap to `DoorStep` 10 (Night safe 12). Isle to `DoorStep` 24: at least 20, so no jump crosses it. Petal to `DoorStep` 12: at least 11, so a Day jump cannot cross it; a take-off switch (Night flight 17.6) could reach the front of the door, but the door is still shut, so nothing is skipped. Door height 18 is the Night blocking height: the highest ledge a Night jump gets onto is 16 (17 fails), so 18 stops you, and 11 already stops Day. `DoorWall` panels extend the wall to z = -15 and z = 15, so going around from the door side of `DoorStep` (edge at z = 5) and back needs about 20 studs of flight (two legs of about 10), which is at least the Night impossible gap of 20, and more than 17.6.
- **Reset path:** Reset or a fall sends you to CP4 (Day) and removes a Day echo; a Night echo stays. A latched door stays open. Cold start from CP4: yes, both solutions start from the isle.
  - Stuck or cheat: (a) Standing on the cap in Night and pressing E: you fall and respawn (the fall solution), no softlock. (b) A solo player who presses E on the petal without jumping falls and respawns in Day; the Day echo is removed; nothing is pressed; retry with the hop. (c) Skipping the door: see Numbers. (d) A second player joining while the echo holds a plate: the echo is removed and the plate is released (E5); an already open door stays open.
- **Check:** solo hop, 10 attempts give at least 7 door openings, and the Output shows `PlateExit_Day.Pressed == true` while the player stands on the cap; 10 Night take-off-switch jumps from the west edge of `DoorStep` do not get past the closed door or walls; touching `ExitPortal` calls `completeLevel` exactly once.

## 7. Checkpoints

Respawn puts you 3 studs above the pad top, facing east (pad LookVector = +X). Checkpoint Order only goes up (PLAN.md 2.6). There are no lantern rules in this level.

| Order | StartWorld | Position (pad centre) | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 (`CP0_Pad`) | Day | 0, 0.5, 0 | yes: press E, jump onto `TallStep` in Night | CP1 by the Night jump (Beat 1) |
| 1 (`CP1_Pad`) | Day | 20, 11.5, 0 | yes: you respawn in Day, so the bridge is there | CP2 by the glass bridge (Beat 2) |
| 2 (`CP2_Pad`) | Day | 50, 11.5, 0 | yes: petals are Day and you respawn in Day | CP3 by the petal hop (Beat 3) |
| 3 (`CP3_Pad`) | Day | 118, 11.5, 0 | yes: plates plus echo, or a latched bridge already up | CP4 across `Drawbridge` (Beat 4) |
| 4 (`CP4_Pad`) | Day | 162, 11.5, 0 | yes: the hop, or the fall solution, or a latched door already open | `ExitPortal` (Beat 5) |

Check: for each row, reset there with no echo, in solo, and reach the next row without help; 5 passes out of 5.

## 8. Star Shard

- **Part:** `StarShard_L1` (tags `StarShard`, `NightOnly`; `ShardId = "L1"`), a spinning star-shaped gem at (92, 13, -13), 1 stud above `MoonCap_Shard`.
- **Which world:** Night only. A Day player cannot see it, and the server only counts it for a player in Night (PLAN.md `onShard`).
- **How to reach it (the tricky switch):**
  1. Do Beat 3 as usual up to `Petal_3` (Day).
  2. Stand on the **north** edge of `Petal_3` (z = -2). Jump north (toward -Z) and press E in the air. The cap is invisible in Day, so you jump into empty air and trust the move.
  3. You land on `MoonCap_Shard` (z -17 to -9, 7 to 15 studs from the edge: the same landing zone as Beat 3). Touch the shard.
  4. Return in Night: jump 5 studs east (x 96 to 101) to `MoonCap_Route`. The diagonal is about 7 studs (Night safe 12). Continue Beat 3.
- **Why you cannot cheat it:** from `SunIsland` (x = 66) the shard cap is 22 studs away (x = 88), above the Night impossible gap of 20, so it cannot be reached in Night. In Day it does not exist.
- **Why it is optional:** it is a side trip; it blocks nothing and gives no advantage. A fall while trying only costs a respawn at CP2. In duo each player collects their own shard (`Data.addShard` is per player).
- **Teaser:** while in Night on `SunIsland`, the cap and the shard glow in the distance, 22 studs away, where you cannot reach them.
- **Check:** a player in Night touching `StarShard_L1` gets `Shards` containing `"L1"` and `SfxShard` plays; a player in Day running through the same spot gets nothing; touching it a second time does nothing.

## 9. NPC hints

NPCs are scenery models with a speech bubble (a BillboardGui, visible within 20 studs). Sunfolk are `DayOnly` (they sleep as statues at Night); Moonfolk are `NightOnly`. Maximum 80 characters per line. Position is the NPC's feet.

| Who | World | Position | Text |
|---|---|---|---|
| Pip (Sunfolk) | Day | 4, 1, 4 | Hello, Keeper! Press E to peek at the night side. |
| Luma (Moonfolk) | Night | 6, 1, -4 | So floaty! Hop up the big step while the moon is out. |
| Pip (Sunfolk) | Day | 23, 12, 4 | Glass bridges love the sun. Moonlight makes them shy. |
| Luma (Moonfolk) | Night | 23, 12, -4 | The bridge is asleep. Press E to wake it up. |
| Pip (Sunfolk) | Day | 58, 12, 4 | Petals love the sun. Jump, then press E in mid-air! |
| Luma (Moonfolk) | Night | 58, 12, -4 | Something shiny sleeps north of the third petal. |
| Pip (Sunfolk) | Day | 120, 12, 8 | One plate loves the sun. The other loves the moon. |
| Luma (Moonfolk) | Night | 120, 12, -8 | Stand on one, press E, then run to the other one. |
| Pip (Sunfolk) | Day | 163, 12, 6 | Two plates, two worlds. One of you holds the sun. |
| Luma (Moonfolk) | Night | 163, 12, -6 | Alone? Jump off the sun plate, then press E in the air. |

**Hint text for the free hint and the paid hint.** The hint shows the other world's parts for 10 s (PLAN.md `HintSeconds`); the text below is shown with it. The beat is chosen by the player's current checkpoint Order (stored word for word in `Shared.Hints`, PLAN 5.3).

| Player's checkpoint Order (beat) | Hint text (max 80 characters) |
|---|---|
| 0 (Beat 1) | Press E. Night jumps go higher. Climb the big stone step. |
| 1 (Beat 2) | The glass bridge only exists in Day. Press E to bring it back. |
| 2 (Beat 3) | Jump from the last petal and press E in the air. |
| 3 (Beat 4) | Stand on the sun plate, press E, then run to the moon plate. |
| 4 (Beat 5) | Jump off the sun petal and press E in the air to reach the moon cap. |

## 10. Art and audio notes

- **Mood:** warm, cheerful, a little wonder. Golden dawn dock over a teal sea; at Night the same dock becomes calm, starlit and floaty. Nothing scary.
- **Landmarks:** `BigSunflower` (tall, 30 studs) visible from the spawn, so the player always knows where they are; a paper-bird flock and a small windmill on `DawnIsle`; the glowing `ExitPortal` seen from the Plaza as the goal.
- **Colours (PLAN.md 3.5 only):** Day: docks `SolaraCream`, wood `SolaraEmber`, sea and roofs `SolaraTeal`, petals and bridge glass `SolaraGold`. Night: mushrooms and broken-stub glow `LunaraCyan`, caps `LunaraViolet`, stars `LunaraStar`, deep shadows `LunaraIndigo`. `Sunwater` is a Both part, so it cannot change colour per world; use `SolaraTeal` with a glassy material and let the per-world lighting darken it.
- **Plate look:** Day plates `SolaraGold`, Night plates `LunaraCyan`; both turn Neon when pressed (server).
- **Sounds (only those in PLAN.md 5.2):** `MusicDay`/`MusicNight` throughout; `SfxSwitchDay`/`SfxSwitchNight` on E; `SfxDenied` on a refused switch; `SfxCheckpoint` on a new checkpoint; `SfxPlate` when a plate presses and when `Drawbridge` or `DawnDoor` starts to move (reuse, no new Sound); `SfxShard` on the shard; `SfxLevelDone` at the exit.
- **Level end:** touching `ExitPortal` plays `SfxLevelDone`, the portal glows `SolaraGold`, then after 2.5 s the team moves to Level 2.

### The first 60 seconds (must feel finished)

Timings are for a first-time player who plays without help. The beat after the first minute (the mid-air switch) happens near 70 to 90 s.

| Time | What the player sees and hears | Made by | Check that can fail |
|---|---|---|---|
| 0.0 to 1.5 s | Black fades to clear; Day music rises to volume 0.5 | HUD `Fade`; `MusicDay` | No black screen is left after 2 s |
| 1.5 to 4 s | Camera behind the character, facing east along the dock; sunflower sways; paper birds fly over; Pip's bubble reads "Hello, Keeper! Press E to peek at the night side." | `CP0_Pad` facing; Pip | Pip's bubble is readable from the spawn point (within 20 studs, in view) |
| 4 to 10 s | Player walks east; `TallStep` looms 11 studs tall; no hazard anywhere in the first 40 studs except walking off the sides | `DockMain`, `TallStep` | Nobody falls before the first E press in 5 test runs with new players |
| about 10 s | First E: gold-to-cyan flash 0.3 s, chime, camera pulse (FOV 70 to 76 to 70 over 0.25 s), music crossfades over 0.6 s, lighting tweens over 0.4 s; Pip becomes a statue, mushrooms glow, Luma speaks | `playSwitchFx`, `applyWorld` | The whole effect plays within 0.5 s of the key press |
| 10 to 20 s | Floaty jump up the step; landing on top | Night gravity 98.1 | A new player lands on the step within 3 tries |
| about 20 s | Touch `CP1_Pad`: soft chime and toast "Checkpoint" | `onCheckpoint`, `SfxCheckpoint` | Toast shows within 0.5 s |
| 20 to 28 s | Cracked glowing bridge stubs, sky full of stars; Luma: "The bridge is asleep. Press E to wake it up." | `BrokenStub_*`, Luma | The stubs are visible from the step top |
| about 28 s | Second E: glass bridge appears, light sparkles on it | `GlassBridge` shown by `setVisible` | The bridge is solid on the first frame after the flash |
| 30 to 40 s | Cross the bridge; view of `SunIsland`, petals and the far portal | scenery | Crossing takes 1.5 s or less |
| 40 to 60 s | `CP2_Pad`, Pip: "Petals love the sun. Jump, then press E in mid-air!"; first petal hops | `Petal_1`, `Petal_2` | Reaching `Petal_2` by 60 s for a first-time player in at least 3 of 5 test runs |

## 11. Edge cases

| # | Situation | Result |
|---|---|---|
| L1-1 | Solo on `PetalPlate` with an echo on a plate; a second player joins | Echo removed at once; the plate is released; if `DawnDoor` or `Drawbridge` is already open it stays open (Latch). Joiner spawns at the existing player's checkpoint in Day. Toast "A Keeper joined! Echoes are off." (PLAN.md E5) |
| L1-2 | Duo, one player leaves while on `PlateGate_Night` | Plate released. If `Drawbridge` is already up it stays; if not, the remaining player solves Beat 4 solo with their echo (E7) |
| L1-3 | Players at different checkpoints, for example A at CP4 and B at CP2 | Allowed. Each respawns at their own pad. Plates count both players wherever they are. The latched `Drawbridge` is up for B too. Either player touching `ExitPortal` moves both after 2.5 s (E8) |
| L1-4 | Lantern holder leaves, lantern rules | Not applicable: Level 1 has no lantern and no pedestal |
| L1-5 | Solo, hop in Beat 3 or 5 with the switch before the player has left the ground | Not a mid-air switch: the player is grounded, so the echo is made at their feet in the world they left (E1) and the petal vanishes under them; they fall |
| L1-6 | Solo, second mid-air switch before landing | Old echo removed, no new echo (E3); the plate it held is released |
| L1-7 | Both players on the same plate | Counts once; the other world's plate is still needed |
| L1-8 | Player touches the shard in Day | Nothing happens; shard is `NightOnly` |
| L1-9 | Player respawns while the echo is in Night and they respawn in Day (CP0 to CP4 all have `StartWorld = "Day"`) | Night echo stays; Day echo is removed (PLAN.md 2.5) |
| L1-10 | Level exit touched while an echo exists | `goToLevel` clears the echo; Level 2 starts with no echo |
| L1-11 | A player is on the bridge in Day and their partner presses E in Night | No effect on the first player; each world is per player |
| L1-12 | Player falls into the sea while holding a plate-pressing echo in Day (solo) | Respawn in Day removes the Day echo; the plate is released; a latched mover stays open |

## 12. Done checks

1. Server start prints `[Shared] self-test ok` and no builder warnings for Level 1 (section 5 check).
2. Beat 1: 0 of 10 Day jumps climb `TallStep`; at least 4 of 5 Night jumps do (section 6).
3. Beat 2: 5 of 5 Day crossings reach CP2; pressing E mid-bridge respawns at CP1 within 2 s; 5 of 5 Night jumps off the step edge respawn at CP1.
4. Beat 3: at least 8 of 10 switch-at-the-top hops land on `MoonCap_Route`; 0 of 10 no-switch hops do.
5. Beat 4 solo: stand on the Day plate, press E, walk to the Night plate: `Drawbridge` is at y 10.5 within 2.5 s and stays up after both plates are released.
6. Beat 4 duo: A on the Day plate, B in Night on the Night plate: `Drawbridge` rises; no echo exists (`#workspace.Echoes:GetChildren() == 0`).
7. Beat 5 solo, hop: `DawnDoor` opens in at least 7 of 10 attempts, and the echo is on `SunPetal_Plate` while the player is on `MoonCap_Plate`.
8. Beat 5 solo, fall solution: also opens `DawnDoor` after exactly one respawn.
9. Beat 5 duo: A holds the Day plate, B presses the Night plate, door opens, both reach `ExitPortal`.
10. `Sunwater` hazard: 5 Day falls give 5 respawns at the right checkpoint; no purchase prompt or error appears.
11. Wrong-world rule: in a 2-player test, player in Night standing on `PlateGate_Day` 10 s does not press it (`Pressed == false`).
12. Shard: collecting `StarShard_L1` in Night works once; rejoin shows `Shards = "L1"` and the shard is invisible to that player (PLAN.md 5.7 check).
13. Cold start: for each checkpoint in section 7, reset there in solo and reach the next one; 5 of 5 pass.
14. No cheat: 10 Night take-off-switch jumps cannot cross the 20-stud bridge gap, cannot reach `DoorStep` from `DawnIsle` (24 studs), and cannot pass the door or walls.
15. First minute: 3 of 5 first-time testers reach `Petal_2` within 60 s, and press E for the first time within 20 s, with no outside help.
16. **Full solo run:** Spawn to `ExitPortal` with no Skip and no hint, in 5 minutes or less; Level 2 starts at its Order 0 within 3 s of the exit.
17. **Full duo run:** two players, Spawn to `ExitPortal`, in 4 minutes or less; both arrive at Level 2 Order 0 within 3 s of each other.

## Requests to the manager

None open. Resolved in PLAN.md: hint text in `Shared.Hints` and `Notify("Hint", {seconds, text})` (5.3, 5.4); half-sunk plates, `CanCollide = false` pads and sea, pad facing Y = -90 (3.4, verify V23); start fade and music rise (`introFade` and music start, 5.3); NPC bubbles as scenery (5.5); Movers never trigger hazards (`onHazard`, 5.3). `TallStep` is 11 tall, from the measured numbers (14 November 2026): a Day player reaches 9, so 11 is the Day blocking height, and 11 is also the most a level may ask in Night. There is no room either way: if the avatar-size lock (PLAN.md Q15, V33) fails in Studio, the Day blocking height rises to 12 and this step needs a second look.

## Change log, 14 November 2026 (measured jump numbers)

Source: PLAN.md 3.1, measured in Roblox Studio on 14 November 2026 (standard avatar, locked by Q15). Only the step is forced to a new height. Everything after it was raised by the same 2 studs, so every gap and every climb after Beat 1 stays flat and unchanged.

| What | Old value | New value | Why |
|---|---|---|---|
| `TallStep` size and position | 10, 9, 16 at (21, 4.5, 0), top y 9 | 10, 11, 16 at (21, 5.5, 0), top y 11 | A Day jump now gets onto a ledge of 9, so 9 no longer blocks Day. The Day blocking height is 11. 11 is also the most a level may ask in Night, so it is the only height that works |
| Layout sketch: heights line and "STEP 9" label | everything after Beat 1 is y=9; STEP 9 | y=11; STEP 11 | Follows the step and the raise |
| `DockRail_N`, `DockRail_S` | 20, 2, 1 at (6, 1, plus or minus 7.5), x -4..16, "rail top 2 + Day climb 5 = 7 < 9" | 8, 2, 1 at (0, 1, plus or minus 7.5), x -4..4, ends 12 studs from the step face | A rail of 2 next to an 11 step leaves a climb of 9, which Day can reach. Ending the rail 12 studs away (above the Day impossible gap 11) keeps the step blocking in Day. The rails still cover x -4..4, where the first E press happens |
| Builder rule 4 (scenery near the step) | scenery within 10 studs of `TallStep` at most 2 tall or `CanCollide = false` | nothing you can stand on except `DockMain` within 12 studs of the step face; scenery there is `CanCollide = false` | The old 2-stud allowance no longer blocks Day (2 + 9 = 11) |
| `CP1_Pad` | y 9.5 | y 11.5 | Sits on the step top. Also section 7 row 1 |
| `GlassBridge` | centre y 8.5, top y 9 | centre y 10.5, top y 11 | Bridge stays level with the step top |
| `BridgeGlassRail_N`, `BridgeGlassRail_S` | y 10 | y 12 | Sit on the bridge |
| `BrokenStub_W`, `BrokenStub_E` | y 8.5 | y 10.5 | Same level as the bridge they replace |
| `SunIsland`, `CP2_Pad` | y 8 (top 9), pad 9.5 | y 10 (top 11), pad 11.5 | Raised with the level. Also section 7 row 2 |
| `Petal_1`, `Petal_2`, `Petal_3` | y 8, top 9 | y 10, top 11 | Raised with the level. Gaps 4, 6, 6 unchanged (Day safe gap 6) |
| `PetalBud_1`, `PetalBud_2`, `PetalBud_3` | y 10.5 | y 12.5 | Sit where the petals were |
| `MoonCap_Route`, `MoonCap_Shard` | y 8, top 9 | y 10, top 11 | Raised with the level. Gaps unchanged (7, then 4 to the Plaza) |
| `StarShard_L1` and section 8 | (92, 11, -13) | (92, 13, -13) | Stays 1 stud above `MoonCap_Shard` |
| `Plaza`, `CP3_Pad` | y 8 (top 9), pad 9.5 | y 10 (top 11), pad 11.5 | Raised with the level. Also section 7 row 3 |
| `PlateGate_Day`, `PlateGate_Night` | y 9, top 9.5 | y 11, top 11.5 | Half-sunk plates on the raised Plaza. Beat 4 solo step 1 coordinates updated too |
| `Drawbridge` and the `L1_Gate` row in section 5 | MoveOffset (0, 23, 0), open at y 8.5, top y 9 | MoveOffset (0, 25, 0), open at y 10.5, top y 11 | The deck still rests at y -14.5 (4 under the sea) and must end level with the Plaza and `DawnIsle`, 2 higher |
| `DawnIsle`, `CP4_Pad` | y 8 (top 9), pad 9.5 | y 10 (top 11), pad 11.5 | Raised with the level. Also section 7 row 4 |
| `SunPetal_Plate`, `PlateExit_Day` | y 8 and 9 | y 10 and 11 | Raised with the level. Gap from the isle still 6 |
| `MoonCap_Plate`, `PlateExit_Night` | y 8 and 9 | y 10 and 11 | Raised with the level. Gaps still 6 (isle) and 7 (petal, mid-air switch) |
| `DoorStep` | y 8, top 9 | y 10, top 11 | Raised with the level. Gap from the cap still 10 |
| `DawnDoor` | centre y 18, closed y 9..27, open bottom 27 | centre y 20, closed y 11..29, open bottom 29 | Still 18 tall above the floor it stands on |
| `DoorWall_N`, `DoorWall_S` | 1, 18, 9 at (211, 18, plus or minus 9.5), z to plus or minus 14 | 1, 18, 10 at (211, 20, plus or minus 10), z to plus or minus 15 | Raised with the door. Lengthened 1 stud each: the way around is now about 20 studs (two legs of about 10, from the door-side edge at z 5 around the wall end at z 15), the Night impossible gap. At z 14 it was about 18, which a take-off switch (17.6) nearly reaches |
| `ExitPortal` | y 13 (9..17) | y 15 (11..19) | Stands on the raised `DoorStep` |
| NPC rows from x 23 onward (8 rows) | feet y 10 | feet y 12 | Raised with the level (same 1 above the surface as before) |
| Section 6 intro sentence | figures computed from formulas, verify in Studio | figures use the 14 November 2026 measurements | The formulas under-read |
| Beat 1 goal and solo step 3 | 9-stud step; rise 12.74; land at y 9 | 11-stud step; rise 14.65; land at y 11 | New step height and measured Night jump |
| Beat 1 numbers sentence | Day wall 9 or more, Day climbs 5, jump 6.37; Night climbs 11, jump 12.74, margin 2; about 8.8 studs over 0.55 s | Day blocking height 11, highest Day ledge 9, jump 7.27; Night required climb 11, jump 14.65, margin 3.65, Night 11 reached from 2, 5 and 9 studs; about 8.7 studs over 0.55 s above 11 | Measured numbers. 11 is outside the Night grey zone (12 to 17) and outside the Day grey zone (6 to 10) |
| Beat 1 stuck or cheat (a) | rail top 2 + 5 = 7 and 2 + 6.37 = 8.37, under 9; a mid-air switch adds no height | from the floor 11 is the Day blocking height; nothing else to stand on within 12 studs; a Day jump rises 7.27; pressing E in the air makes it the intended Night jump | The old rail sums no longer hold |
| Headroom sentences in Beat 1 and Beat 3 | nothing overhead within 18 studs | nothing overhead within 20 studs | Night jump height 14.65 plus about 5 for the body. PLAN.md 3.4 still says 18 |
| Beat 2 numbers | impossible gap (19); take-off switch 16.3 maximum; fall 19 studs, 0.44 s Day, 0.62 s Night | impossible gap (20); 17.6 maximum; fall 21 studs, about 0.46 s Day, 0.65 s Night | Measured numbers; the bridge is 2 higher above the sea |
| Beat 2 stuck or cheat (a) | 16.3 < 20 | 17.6 < 20 | Measured longest Night gap |
| Beat 3 numbers sentence | top of jump 9.8; switch at 0.1 s 13.3; at 0.255 s 9.8; at 0.45 s 8.2; Day jump alone 8.15; take-off switch 16.3, overshoot 1.3 | top of jump (about 0.25 s) 10.13 measured; switch before 0.15 s about 13 (computed); late switch near the flat Day distance 8.8; Day jump alone 8.8; take-off switch 17.6, overshoot about 2.6 | Measured numbers. The cap still spans 7 to 15, so every case except a take-off switch still lands |
| Beat 3 solo step 2 and stuck (e) | switch from 0.1 s after take-off; before 0.1 s lands past | from 0.15 s; before 0.15 s lands past | With the larger Night jump an early switch goes further, so the safe window starts a little later |
| Beat 3 stuck (c) and (d) | above 19; cap top y 9 | above 20; cap top y 11 | Night impossible gap; raised cap |
| Beat 4 numbers sentence | gap 20 above 19 and 11 | gap 20 at least 20 (Night) and 11 (Day), take-off switch 17.6 maximum | Measured numbers |
| Beat 4 check and done check 5 | deck at y 8.5 | deck at y 10.5 | Raised bridge |
| Beat 5 numbers sentence | isle and petal to `DoorStep` "above 19 and 11"; door 18 above the wall that stops you (16); way around about 20, above 16.3 | isle to `DoorStep` 24 at least 20; petal to `DoorStep` 12 stated honestly (a take-off switch can reach the shut door front, nothing is skipped); 18 is the Night blocking height (highest ledge 16, 17 fails); way around about 20, at least 20 and above 17.6 | Measured numbers. The old claim that a petal to `DoorStep` hop is impossible was not true with a take-off switch |
| Done check 14 | cannot reach `DoorStep` | cannot reach `DoorStep` from `DawnIsle` (24 studs) | Matches the Beat 5 numbers |
| Section 10, first 60 seconds, row 4 to 10 s | `TallStep` looms 9 studs tall | 11 studs tall | New step height |
| Requests to the manager (last sentence) | `TallStep` stays 9; raise to 10 if Day reaches 9 | `TallStep` is 11, with no room either way; the avatar-size lock (Q15, V33) must hold | A Day player does reach 9 |
| Beat 3 numbers sentence and stuck (e) (reviewer) | "a switch before about 0.15 s goes further, about 13"; "a switch before 0.15 s lands you past the cap"; take-off switch 17.6, overshoot about 2.6 | about 13 at 0.15 s and about 14 at 0.1 s, still on the cap; only a switch in the first 0.05 s or so goes past; take-off switch 17.33 (measured), overshoot about 2.3 | Worked out from the measured jump (same model as Level 3's identical 7-gap hop): the cap's far edge (15) is passed only by a switch before about 0.05 s. The take-off-switch figure is the measured 17.33, not the plain Night jump 17.6. Solo step 2 keeps "from 0.15 s" as a safe instruction |
