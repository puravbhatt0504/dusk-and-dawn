# Level 3: The Relay

Follows PLAN.md section 6 (template) exactly. All constants come from PLAN.md section 3. Words defined in PLAN.md (stud, world, tag, attribute, echo, signal, check, pedestal, lantern) are used the same way here. This level only uses ideas taught in Levels 1 and 2 (the E switch, world-tagged parts, plates, the echo, one-world hazards, cross-world levers, the mid-air switch) plus its own new idea: **carrying the lantern**. It is built to behave the same way as the relay floor of Level 5 (`design/levels/level-5-eclipse-tower.md`, Beat 2): same pedestal rules, same "set it down to switch" rhythm.

**Level origin** = the point on the floor directly under the centre of `CP0_Pad` (floor top is y = 0; the pad sits on it). East = +X, North = -Z, up = +Y. Part positions are the part's centre, relative to the level origin. In the real map add `(1200, 0, 0)` because Level 3 is built around X = 1200 (PLAN.md 3.4).

## 1. Summary

New idea: **whoever holds the lantern cannot switch worlds, so the lantern changes worlds only by being set down on a pedestal, and a plate held by your echo or your friend opens the way.** Location: the Lantern Mines, a crystal cave of stone pedestals and chasms (dim and sunlit in Day, glowing in Night). Surprise: you press E with the lantern in your hand and the game says "Holding the lantern"; the way forward is to set it down, switch, and pick it up again, and later to step on a plate, press E, and watch your own echo keep the door open while you carry the light through. Beats: 5. Target time: **solo 8 to 10 minutes, duo 6 to 8 minutes** (first-time players).

## 2. Teaches

- Press F at a pedestal to take or place the lantern; placing it saves your place for everyone: Beat 1.
- The holder cannot press E ("Holding the lantern" flash): Beat 1 (feel it), Beat 2 (need to get around it).
- The hand-off: set the lantern down, press E, pick it up again, to continue in the other world: Beat 2.
- The route alternates Day-only and Night-only stretches; a pedestal sits at every world change: Beat 2.
- Taking the lantern in the wrong world corrects itself: you fall, you reappear at the pedestal in the right world: Beat 2.
- A plate in the other world holds a gate open while your echo (solo) or your friend (duo) stands on it. The gate closes when nobody is on the plate: Beat 3 (Night plate, Day stretch) and Beat 4 (Day plate, Night stretch).
- Carrying the lantern across floaty Night jumps; a fall sends the lantern back to the last pedestal it was set on: Beat 4.
- Catch-up (duo): a partner stuck behind a closed gate presses Reset and arrives at the newest pedestal: Beat 3.
- The relay: in duo nobody holding the lantern ever needs to switch, because the lantern is handed over at pedestals. Solo does the same as place, switch, take: Beat 5.
- Only the holder can finish the level: Beat 5.
- Optional: two mid-air switches (there and back) in a hidden cove, possible only with the lantern set down: Star Shard.

## 3. Layout

```
 Top-down. East = right (+X). North = up the page (-Z). Corridor floor is 20 wide (z -10..10).
 One character is about 4 studs along x. All floor tops are y = 0. Chasms drop to DeepDark (top y -12).
 ## Both floor   DD Day-only   NN Night-only   ~~ chasm   P# pedestal   (=N) Night plate   (=D) Day plate
 |G| gate (Both, closed)   *0 CP0 pad   X ExitPortal   @ Star Shard

 ROW 1   x -10 .. 240
        x=-10                44 68             104 128                      172 196               240
        +--------------------+~~+--------------+~~~+------------------------+~~~~+-----------------+
        | BEAT 1: HALL       |c1| I3  (BEAT 2)  |c2 | I4  (BEAT 3)           |c3  | I5  (BEAT 4)    |
        |  *0   P1      P2   |DD|        P3     |NN |  P4          (=N)   |G|DD  |  P5       (=D) |G|
        |                    |DD|               |NN |                       |DD  |                   |
        +--------------------+~~+------+-------+~~~+------------------------+~~~~+-----------------+
                                       | cove opening (x 74..98), south side -> Star Shard cove (see below)
        Beat 1 = Hall (x -10..44)   Beat 2 = Hand-off (x 44..128)   Beat 3 = Held Gate 1 (x 128..198)
        c1, c2, c3 are 24-stud chasms. DD/NN between the islands are the bridges (24 long, 8 wide).
        Gate 1 is at x 164..168 (|G|), Gate 2 at x 232..236.

 ROW 2   x 240 .. 506
        x=240       310                350 392            426        478           506
        +--stones--+----------------+~~~~+----+--------+~~~~~+------+~~~~~~~~~~+--+------------+
        | BEAT 4    | I6  (BEAT 5)   |steps| I7 |        |leaps|stones| I8      X                |
        | NN  NN  NN|  P6            |DD DD DD| P7       | NN    NN  |          exit portal     |
        +-----------+----------------+--------+----------+------------------------------------+
        Stones (Night-only, 10 x 8): x 248..258, 268..278, 290..300 (Beat 4).
        Steps (Day-only, 6 x 6): x 356..362, 368..374, 380..386 (Beat 5, first half).
        Stones (Night-only, 10 x 8): x 436..446, 458..468 (Beat 5, second half).

 STAR SHARD COVE (south of I3, reached through the opening in the south wall)
        z=10   cove floor (Both), z 10..22         x 74..98
        z=22   ---- edge ----
               ~~ gap 6 ~~
        z=28   TP_Shard  (Day-only, 8x8)           z 28..36
               ~~ gap 7 ~~                         (the hop: Day jump, press E in the air)
        z=43   Cap_Shard (Night-only, 8x8) + @     z 43..51
        z=52   back wall
```

Beat numbers: 1 = Lantern Hall (x -10..44), 2 = Hand-off (x 44..128), 3 = Held Gate, Night plate (x 128..198), 4 = Stepping Stones, Day plate (x 196..310), 5 = Relay Run (x 310..506).

The route, stretch by stretch. A **stretch** is the part of the route between two pedestals. Day-only and Night-only alternate:

| Stretch | Between | World you must be in | What you cross |
|---|---|---|---|
| S0 | P1 to P2 | Either (all Both) | Hall floor, 24 studs |
| S1 | P2 to P3 | Day | `DayBridge_1` over chasm 1 |
| S2 | P3 to P4 | Night | `NightBridge_1` over chasm 2 |
| S3 | P4 to P5 | Day | `Gate_1`, then `DayBridge_2` over chasm 3 |
| S4 | P5 to P6 | Night | `Gate_2`, then three Night stones |
| S5 | P6 to P7 | Day | three Day steps |
| S6 | P7 to the exit | Night | two Night stones |

## 4. Parts list

Gaps are edge to edge. All Level 3 parts live in `Workspace.Levels.Level3`. Folder attributes: `LevelIndex=3`, `Title="The Relay"`, `KillY=-52` (the lowest platform surface is `DeepDark` at y = -12, minus 40).

Builder rules (the same as Levels 1 and 2, plus two for the lantern; PLAN.md 3.4 and 2.7):

1. Plates are half-sunk: plate centre y = floor top, so the plate top is 0.5 above the floor.
2. `Checkpoint` pads and `DeepDark` are `CanCollide = false`. Pad and pedestal Orientation Y = -90, so their LookVector points east and a respawn faces east.
3. Pedestals are never `DayOnly` or `NightOnly`. The only plain `Checkpoint` is `CP0_Pad`, which comes before the first pedestal (PLAN.md 4.3 rule 5).
4. Decor (crystals, light shafts, signs) is `CanCollide = false`, or at most 2 studs tall if it is within 10 studs of a plate or pedestal. Nothing decorative may sit inside a switch-safe spot.
5. `Gate_1` and `Gate_2` have no `Latch` attribute (default false): they close again when the plate is released.
6. Walls reach down to `DeepDark` (y -12) and up to y = 36 (west wall, east wall, south wall west of the cove) or y = 38 (north wall and south wall east of the cove, the two that run beside the gates), so a chasm looks enclosed and nobody can jump out over the top. The highest place a player can stand is a closed gate's top (y 20; a rising gate can lift a player standing in its slot), and 20 + 18 (the wall that stops a Night jump) = 38. Everywhere else the highest place is a pedestal top (y 4), and 4 + 18 = 22 is below 36.
7. Placing is forward-only (PLAN.md 2.7): the lantern goes on `LastPedestal` or an empty pedestal with a higher Order, never back. Beat 1 (b) still works because P1 is `LastPedestal` until something is placed.

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| **Cave shell** | | | | | | |
| Cave_WallW | none | none | 2, 48, 24 | -11, 12, 0 | Both | closes the start, x -12..-10 |
| Cave_WallN | none | none | 520, 50, 2 | 248, 13, -11 | Both | x -12..508, z -12..-10, top y 38 (18 above a closed gate top) |
| Cave_WallS_1 | none | none | 86, 48, 2 | 31, 12, 11 | Both | x -12..74. South wall west of the cove opening |
| Cave_WallS_2 | none | none | 410, 50, 2 | 303, 13, 11 | Both | x 98..508, top y 38. South wall east of the cove opening (the opening is x 74..98) |
| Cave_WallE | none | none | 2, 48, 24 | 507, 12, 0 | Both | closes the end, x 506..508 |
| DeepDark | Hazard | none | 600, 1, 200 | 250, -12.5, 30 | Both | top y -12, x -50..550, z -70..130, `CanCollide = false`. The only hazard. A fall sends you to your checkpoint |
| Decor_CrystalsNight | none | none | various | along both walls, y 0 to 6 | Night | tag `NightOnly` on a Model of glowing crystals, `CanCollide = false` |
| Decor_ShaftsDay | none | none | various | along both walls | Day | tag `DayOnly` on a Model of gold light shafts, `CanCollide = false` |
| **Beat 1: Lantern Hall** | | | | | | |
| Floor_B1 | none | none | 54, 2, 20 | 17, -1, 0 | Both | x -10..44, top y 0 |
| CP0_Pad | Checkpoint | Order=0, StartWorld="Day" | 8, 1, 8 | 0, 0.5, 0 | Both | `SpawnLocation` sits on it, Neutral = true |
| P1 | Pedestal | Order=1, StartWorld="Day" | 4, 4, 4 | 14, 2, -6 | Both | lowest Order: the lantern starts here |
| Lantern | Lantern | none | model, about 2, 3, 2 | 14, 5.5, -6 | Both | Model with a PrimaryPart and a warm `PointLight`. The only lantern in the level |
| P2 | Pedestal | Order=2, StartWorld="Day" | 4, 4, 4 | 38, 2, -6 | Both | end of Beat 1 |
| Sign_Lantern | none | none | 8, 4, 0.5 | 6, 3, -9.75 | Both | on the north wall. SurfaceGui text: "F or X button or tap: take or place the lantern. You cannot press E while you hold it." `CanCollide = false` |
| **Beat 2: Hand-off** | | | | | | |
| DayBridge_1 | DayOnly | none | 28, 2, 8 | 56, -1, 0 | Day | x 42..70, top y 0. Chasm 1 is x 44..68 (24 wide); 2 studs of overlap each side |
| Floor_I3 | none | none | 36, 2, 20 | 86, -1, 0 | Both | island I3, x 68..104 |
| P3 | Pedestal | Order=3, StartWorld="Night" | 4, 4, 4 | 86, 2, -6 | Both | hand-off from Day to Night |
| NightBridge_1 | NightOnly | none | 28, 2, 8 | 116, -1, 0 | Night | x 102..130, top y 0. Chasm 2 is x 104..128 (24 wide) |
| **Beat 3: Held Gate 1** | | | | | | |
| Floor_I4 | none | none | 44, 2, 20 | 150, -1, 0 | Both | island I4, x 128..172 |
| P4 | Pedestal | Order=4, StartWorld="Day" | 4, 4, 4 | 136, 2, -6 | Both | hand-off from Night to Day |
| PlateNight_1 | Plate, NightOnly | Signal="L3_Gate1" | 6, 1, 6 | 150, 0, 6 | Night | x 147..153, z 3..9, top y 0.5. 18.4 studs from P4 |
| Gate_1 | Mover | Signal="L3_Gate1", MoveOffset=(0,-21,0), MoveTime=1 | 4, 20, 22 | closed: 166, 10, 0 (open: 166, -11, 0) | Both | x 164..168. A stone portcullis. 20 tall (above the Day blocking height of 11 and the Night blocking height of 18), 22 wide so it overlaps both walls. Open, its top is 1 below the floor |
| Sign_Gate1 | none | none | 8, 4, 0.5 | 160, 3, -9.75 | Both | text: "This door is open only while the moon plate is pressed." `CanCollide = false` |
| DayBridge_2 | DayOnly | none | 28, 2, 8 | 184, -1, 0 | Day | x 170..198. Chasm 3 is x 172..196 (24 wide) |
| **Beat 4: Stepping Stones** | | | | | | |
| Floor_I5 | none | none | 44, 2, 20 | 218, -1, 0 | Both | island I5, x 196..240 |
| P5 | Pedestal | Order=5, StartWorld="Night" | 4, 4, 4 | 204, 2, -6 | Both | hand-off from Day to Night |
| PlateDay_2 | Plate, DayOnly | Signal="L3_Gate2" | 6, 1, 6 | 218, 0, 6 | Day | x 215..221, z 3..9, top y 0.5. 18.4 studs from P5 |
| Gate_2 | Mover | Signal="L3_Gate2", MoveOffset=(0,-21,0), MoveTime=1 | 4, 20, 22 | closed: 234, 10, 0 (open: 234, -11, 0) | Both | x 232..236. Same as Gate_1 |
| Sign_Gate2 | none | none | 8, 4, 0.5 | 226, 3, -9.75 | Both | text: "This door is open only while the sun plate is pressed." `CanCollide = false` |
| Stone_1 | NightOnly | none | 10, 2, 8 | 253, -1, 0 | Night | x 248..258, top y 0. Gap from I5: 8 |
| Stone_2 | NightOnly | none | 10, 2, 8 | 273, -1, 0 | Night | x 268..278. Gap from Stone_1: 10 |
| Stone_3 | NightOnly | none | 10, 2, 8 | 295, -1, 0 | Night | x 290..300. Gap from Stone_2: 12 |
| **Beat 5: Relay Run** | | | | | | |
| Floor_I6 | none | none | 40, 2, 20 | 330, -1, 0 | Both | island I6, x 310..350. Gap from Stone_3: 10 |
| P6 | Pedestal | Order=6, StartWorld="Day" | 4, 4, 4 | 318, 2, -6 | Both | hand-off from Night to Day |
| DayStep_1 | DayOnly | none | 6, 2, 6 | 359, -1, 0 | Day | x 356..362. Gap from I6: 6 |
| DayStep_2 | DayOnly | none | 6, 2, 6 | 371, -1, 0 | Day | x 368..374. Gap: 6 |
| DayStep_3 | DayOnly | none | 6, 2, 6 | 383, -1, 0 | Day | x 380..386. Gap: 6 |
| Floor_I7 | none | none | 34, 2, 20 | 409, -1, 0 | Both | island I7, x 392..426. Gap from DayStep_3: 6 |
| P7 | Pedestal | Order=7, StartWorld="Night" | 4, 4, 4 | 400, 2, -6 | Both | hand-off from Day to Night |
| NightStone_1 | NightOnly | none | 10, 2, 8 | 441, -1, 0 | Night | x 436..446. Gap from I7: 10 |
| NightStone_2 | NightOnly | none | 10, 2, 8 | 463, -1, 0 | Night | x 458..468. Gap: 12 |
| Floor_I8 | none | none | 28, 2, 20 | 492, -1, 0 | Both | island I8, x 478..506. Gap from NightStone_2: 10 |
| ExitPortal | Exit | NeedsLantern=true | 2, 8, 8 | 498, 4, 0 | Both | glowing doorway; only the lantern holder finishes the level |
| **Star Shard cove (south of I3)** | | | | | | |
| Floor_Cove | none | none | 24, 2, 12 | 86, -1, 16 | Both | x 74..98, z 10..22, joins I3 at z = 10 through the south-wall opening |
| TP_Shard | DayOnly | none | 8, 2, 8 | 86, -1, 32 | Day | the take-off pad, x 82..90, z 28..36. Gap from the cove floor: 6 |
| Cap_Shard | NightOnly | none | 8, 2, 8 | 86, -1, 47 | Night | x 82..90, z 43..51. Gap from TP_Shard: 7. 21 studs from the cove floor edge |
| StarShard_L3 | StarShard, NightOnly | ShardId="L3" | 2, 2, 2 | 86, 2, 47 | Night | floats 1 stud above `Cap_Shard` |
| Cove_WallW | none | none | 2, 34, 44 | 73, 5, 32 | Both | x 72..74, z 10..54 |
| Cove_WallE | none | none | 2, 34, 44 | 99, 5, 32 | Both | x 98..100 |
| Cove_WallBack | none | none | 28, 34, 2 | 86, 5, 53 | Both | z 52..54, 1 stud behind the cap |
| **NPCs** | see section 9 | | | | | Day NPCs are `DayOnly`, Night NPCs are `NightOnly`, all `CanCollide = false` |

### Pedestal list

The lantern starts on P1. A pedestal becomes a checkpoint for every player only when the lantern is placed on it (PLAN.md 2.7, 3.3). `StartWorld` is the world of the stretch that follows the pedestal, so a respawn there puts you in the right world to take the lantern and go.

| Pedestal | Order | StartWorld | Position (centre) | Stretch that follows it | Why that StartWorld |
|---|---|---|---|---|---|
| P1 | 1 | Day | 14, 2, -6 | S0 (Both) | Day is the spawn world |
| P2 | 2 | Day | 38, 2, -6 | S1 (Day bridge) | the bridge exists only in Day |
| P3 | 3 | Night | 86, 2, -6 | S2 (Night bridge) | the bridge exists only in Night |
| P4 | 4 | Day | 136, 2, -6 | S3 (Gate_1 and Day bridge) | the stretch is Day |
| P5 | 5 | Night | 204, 2, -6 | S4 (Gate_2 and Night stones) | the stretch is Night |
| P6 | 6 | Day | 318, 2, -6 | S5 (Day steps) | the stretch is Day |
| P7 | 7 | Night | 400, 2, -6 | S6 (Night stones to the exit) | the stretch is Night |

A respawn puts you 3 studs above the pedestal top (y = 7) and you land on it. Because `StartWorld` is never the same as the world of the echo that holds the gate (the echo holds a plate in the world you are not in, see below), a respawn never removes the echo that holds a gate open (PLAN.md 2.5).

### The lantern rule from PLAN.md section 6, checked

"Any plate the echo must hold for the holder has to be reachable on foot from a pedestal, in the world the holder will continue in." The plate is in the world the holder is leaving; the holder walks back to the pedestal in the world they continue in, over a Both floor.

| Plate | World of plate (echo or partner stands in) | Holder continues in | Pedestal | Walk from plate to pedestal | Floor on the way |
|---|---|---|---|---|---|
| PlateNight_1 | Night | Day | P4 | 18.4 studs, about 1.2 s | `Floor_I4` (Both) |
| PlateDay_2 | Day | Night | P5 | 18.4 studs, about 1.2 s | `Floor_I5` (Both) |

Switch spots (where the route expects `E`): at the pedestals P3 to P7 and at the two plates. Each is at least 2 studs from any solid part that exists only in the destination world, so a switch is never refused there (PLAN.md 2.3): nearest Night-only solid to P3 is `NightBridge_1` at x 102 (16 studs away); nearest Day-only solid to P3 is `DayBridge_1` at x 70 (16 away); P4 is 34 and the Night plate 20 from `DayBridge_2`; P5 and the Day plate are 30 or more from `Stone_1`; P6 is 38 from `DayStep_1` and 18 from `Stone_3`; P7 is 14 from `DayStep_3` and 36 from `NightStone_1`. The cove floor is 6 from `TP_Shard`, which is where the first hop starts, not a switch spot.

## 5. Signals

A signal is on when every plate with that name is pressed (PLAN.md Words). Both movers are **not** latched: they close again when the plate is released.

| Signal | Plates (with world) | Movers (with world, MoveOffset / TurnDegrees, Latch) | What it opens |
|---|---|---|---|
| `L3_Gate1` | `PlateNight_1` (Night) | `Gate_1` (Both), MoveOffset (0, -21, 0), TurnDegrees 0, MoveTime 1, Latch false | The stone door at x 164..168 between I4 and `DayBridge_2` |
| `L3_Gate2` | `PlateDay_2` (Day) | `Gate_2` (Both), MoveOffset (0, -21, 0), TurnDegrees 0, MoveTime 1, Latch false | The stone door at x 232..236 between I5 and the Night stones |

Why the gates are not latched: this level exists to show that a plate must be held while the lantern passes, and that the holder cannot hold it (the holder must walk away). A latch would make the echo and the partner unnecessary. This is still safe under PLAN.md 4.3 because every beat has a reset path and the catch-up rule below.

**Catch-up rule (duo).** The plate holder cannot follow the lantern through a gate they are holding open (they would have to step off). The fix uses only PLAN.md rules: placing the lantern on a pedestal raises every player's checkpoint to that pedestal (PLAN.md 2.7), and the Reset button sends a player to their checkpoint (PLAN.md 2.6). So once the holder has set the lantern on the far pedestal, the plate holder steps off the plate and presses Reset to arrive on that pedestal. Solo does not need this: the player is already past the gate.

Check: starting the server prints no builder warning for Level 3 (each Signal has one Plate and one Mover; `Order` values 0 to 7 are unique; no world-tagged Pedestal; only `CP0_Pad` is a plain Checkpoint; `KillY` present).

## 6. Beats

"Press E" = the switch key (PLAN.md 2.2). "Press F" = the pedestal prompt (keyboard F, gamepad X, tap on touch). Words used in this section:

- **Take**: press F at the pedestal where the lantern sits ("Take lantern"). The lantern goes into your right hand and `HoldingLantern` becomes true.
- **Place**: press F at an empty pedestal while holding it ("Place lantern"). Every player's checkpoint is raised to that pedestal.
- **Hand-off**: place, press E, take. In duo, the partner who is not holding the lantern switches first, and the lantern changes hands at the pedestal.
- **Hold a plate**: stand on a plate. In solo, the echo holds it after you switch. The plate glows (Neon) while pressed.
- **Catch-up**: the partner presses the Reset button (top right) after the lantern is placed on a new pedestal, and arrives above it.

All jump and gap figures come from the numbers measured in Studio and written in PLAN.md 3.1 (14 November 2026). Day: safe gap 6, impossible gap 11, blocking wall 11, longest jump 8.8. Night: safe gap 12, impossible gap 20, blocking wall 18, longest jump 17.6. The only figures still **verify in Studio** are the mid-air switch timing windows in the Star Shard section, which are worked out from the measured jump height. Each beat's "Reset path" also lists how a player could get stuck or cheat, and what stops them. Gap summary (all gaps edge to edge):

| Gap | Where | Jumper's world | Size | Rule from PLAN.md 3.1 | Result |
|---|---|---|---|---|---|
| Chasms 1, 2, 3 | between islands | Day or Night | 24 | impossible gap: Day 11 or more, Night 20 or more | cannot be jumped, even with a take-off switch (17.6 is the longest jump of any kind) |
| Stone chain, Beat 4 | I5 to Stone_1 to Stone_2 to Stone_3 to I6 | Night | 8, 10, 12, 10 | Night safe gap 12 | safe; skipping a stone means a gap of 28 or more (smallest: 8 + 10 + 10), above 20, so no stone can be skipped |
| Whole stone chain | I5 edge to I6 edge | either | 70 | impossible gaps 11 and 20 | cannot be skipped |
| Day steps, Beat 5 | I6 to DayStep_1 to 2 to 3 to I7 | Day | 6, 6, 6, 6 | Day safe gap 6 | safe |
| Whole step chain | I6 edge to I7 edge | either | 42 | impossible gaps 11 and 20 | cannot be skipped |
| Night leaps, Beat 5 | I7 to NightStone_1 to NightStone_2 to I8 | Night | 10, 12, 10 | Night safe gap 12 | safe |
| Whole leap chain | I7 edge to I8 edge | either | 52 | impossible gaps 11 and 20 | cannot be skipped |
| Gates | `Gate_1`, `Gate_2` | either | 20 tall | wall that stops you: Day 11 or more, Night 18 or more. The highest ledge a Night player gets onto is 16 from the floor (17 fails) and 16.5 from a plate top, so a 20 tall gate (19.5 above a plate top) is never in the grey zone. A pedestal top (y 4) is 16 below the gate top, but the pedestals are 26 studs from the gates, more than the longest Night jump (17.6) | cannot be jumped |
| Climbs | whole level | Day or Night | none | required climb: Day 5, Night 11 | nothing in the route is climbed: floors are y 0, plates 0.5, stones and steps are y 0, pedestals 4. No part the route depends on has a top in the Day grey zone (6 to 10) or the Night grey zone (12 to 17). The lantern (top y 7) is `CanCollide = false`. `ExitPortal` is 8 tall, but it works by touch from any side, so it does not matter whether a player can or cannot get on top of it |
| Headroom | all stretches | Night | none overhead | needs about 20 (measured Night jump 14.65 + 5; PLAN.md 3.4 still says 18) | no ceiling collides (the cave roof is `CanCollide = false`, y 30 or more) |

### Beat 1: Lantern Hall (take, carry, place; no risk)

- **Goal:** take the lantern from P1, carry it 24 studs to P2, place it. Learn F, learn that placing saves your place, and see "Holding the lantern" once. Nothing here can hurt you.
- **Solo solution:**
  1. Spawn on `CP0_Pad` in Day facing east. Read `Sign_Lantern`. Walk east to P1 at (14, 2, -6) (about 1 s).
  2. Press F within reach of P1: prompt "Take lantern". The lantern is in your hand.
  3. Optional: press E. A red flash with the text "Holding the lantern" appears. You stay in Day. No echo is made.
  4. Walk east to P2 at (38, 2, -6) (24 studs, about 1.5 s). Press F: prompt "Place lantern". The toast "Checkpoint" shows and `SfxCheckpoint` plays. Your checkpoint is Order 2.
- **Duo solution:** player A takes at P1 and places at P2. Player B walks along. B can press E freely (B is not holding the lantern). Both checkpoints become Order 2 when A places it. The players may be in different worlds; the hall is Both.
- **Numbers used:** no jumps. Hall floor 20 wide (path width 6 or more). Walls reach y 36, and y 38 beside the gates (a gate top at y 20 plus the Night blocking wall of 18).
- **Reset path:** there is no hazard in the hall. Walking east off `Floor_B1` at x 44 enters chasm 1 (Beat 2). A fall sends you to `CP0_Pad` (Order 0, Day), or to P2 if you placed the lantern there. If you were holding the lantern when you fell, it returns to `LastPedestal`, which is P1 before anything is placed. Cold start from CP0: yes (take, carry, place).
  - Stuck or cheat: (a) E held for the whole hall: only a flash. (b) Placing the lantern back on P1 is allowed; it makes P1 your checkpoint (Order 1) and changes nothing else. (c) Two players pressing F on P1 in the same frame: one gets the lantern (PLAN.md 2.7). (d) The player cannot drop the lantern in the hall; it only leaves a hand onto a pedestal.
- **Check:** take at P1 sets `HoldingLantern` to true; pressing E 3 times gives 3 "Holding the lantern" flashes and `World` stays `"Day"`; placing at P2 sets `CheckpointOrder` to 2, and pressing Reset puts the player above P2 (y 7) within 1.5 s.

### Beat 2: Hand-off (set it down to switch)

- **Goal:** carry the lantern over the Day-only glass bridge, set it down at P3, switch to Night, pick it up, and carry it over the Night-only moon bridge. This is the first time the holder must get around the "cannot switch" rule.
- **Solo solution:**
  1. At P2, in Day, take the lantern (press F). Check the `WorldBadge` shows Day.
  2. Walk east across `DayBridge_1` (28 studs, about 1.8 s) to island I3.
  3. At P3 (86, 2, -6) press F: "Place lantern". Checkpoint Order 3 is saved.
  4. Press E. You are in Night; `DayBridge_1` vanishes behind you and `NightBridge_1` appears ahead. An echo stands in Day at your feet (it holds nothing; harmless).
  5. Press F: "Take lantern". Walk east across `NightBridge_1` (x 102..130) to island I4. You arrive in Night.
- **Duo solution (the real relay):**
  1. Both in Day at P2. Player A takes the lantern. Both cross `DayBridge_1`.
  2. On I3, player B presses E (B is in Night; B is not holding anything). A, still in Day, places the lantern at P3. Both checkpoints become Order 3.
  3. B takes the lantern at P3 (B is in Night). B crosses `NightBridge_1` carrying it.
  4. A presses E (A is in Night) and follows. Nobody who was holding the lantern ever pressed E.
- **Numbers used:** chasms 1 and 2 are 24 wide: above the Day impossible gap (11) and the Night impossible gap (20), and above the longest jump of any kind (17.6). Bridges are 24 long (flush with the floors; an overlap z-fights, M28) and 8 wide (path width 6 or more). Falling from y 0 to `DeepDark` (y -12) takes 0.35 s in Day gravity and 0.49 s in Night gravity.
- **Reset path:** a fall sends you to the newest placed pedestal: P2 (Day) before P3 is placed, P3 (Night) afterwards. The lantern returns to `LastPedestal`, so you take it again at the pedestal you reappear on. Cold start from P2: yes (Day, take, cross). Cold start from P3: yes (Night, take, cross).
  - Stuck or cheat: (a) Taking the lantern at P2 while in Night: the bridge does not exist, you walk off and fall, and you reappear at P2 in Day, which fixes the mistake. The hint says "Be in Day". (b) Taking it at P3 while in Day: the Night bridge does not exist, you fall, and you reappear at P3 in Night. (c) Jumping a chasm: see Numbers. (d) Pressing E on a bridge when you are not holding anything: you fall and reappear at the checkpoint. (e) Pressing E while holding: refused, flash only.
- **Check:** 5 of 5 correct-world crossings of each bridge with the lantern end on I3 / I4 with `HoldingLantern` true; place at P3, E, take gives `World == "Night"` and `HoldingLantern == true`; a fall from `NightBridge_1` while holding puts the lantern on P3 within 1 s and `HoldingLantern` false; 5 Night jumps off the edge of chasm 1 give 5 respawns at P2 (or CP0 if P2 was never placed).

### Beat 3: Held Gate 1 (a Night plate holds a door; the Day stretch)

- **Goal:** the stone door `Gate_1` blocks the Day bridge. Hold the Night-only plate with your echo (solo) or friend (duo), and carry the lantern through in Day.
- **Solo solution:**
  1. Arrive on I4 in Night holding the lantern. Press F at P4 (136, 2, -6): "Place lantern". Order 4 is saved. You see `PlateNight_1` glowing in the distance and the closed door.
  2. Walk to `PlateNight_1` (150, 0, 6) and stand on it. It turns Neon.
  3. Press E. You are in Day. **The echo stands in Night on the plate**, so the plate stays pressed and `Gate_1` sinks (1 s) and stays down. In Day you see the door open and no plate.
  4. Walk back to P4 (18.4 studs, 1.2 s). Press F: "Take lantern".
  5. Walk east through the open `Gate_1` (x 164..168) and across `DayBridge_2` (x 170..198) to I5. You arrive in Day.
- **Duo solution:**
  1. Player B (holding the lantern from Beat 2, in Night) places it at P4. Both checkpoints become Order 4.
  2. Player A (in Night) stands on `PlateNight_1`. `Gate_1` sinks.
  3. B presses E (B in Day), takes the lantern at P4, walks through `Gate_1` and across `DayBridge_2`. A stays on the plate the whole time. B calls "Wait!" (R) if A moves.
  4. B places the lantern at P5 on I5. Both checkpoints become Order 5.
  5. Catch-up: A steps off the plate and presses Reset. A arrives above P5, in Night (the `StartWorld` of P5). `Gate_1` closes behind; nobody needs it again.
- **Numbers used:** plate to P4: 18.4 studs. `Gate_1`: 20 tall, 22 wide, MoveTime 1 s. Chasm 3 is 24 wide (above 11 and 20). `DayBridge_2` is 24 long and 8 wide.
- **Reset path:** a fall from `DayBridge_2` sends you to P4 in Day. The echo is in Night, so it stays (a respawn into Day does not remove a Night echo, PLAN.md 2.5), `Gate_1` stays open, and the lantern is back on P4: take it and go again. The Reset button or the Roblox "Reset Character" menu removes the echo, so the gate closes: that is the cold start. Cold start from P4: you reappear in Day with the lantern on P4, no echo, gate closed. Press E (Night), walk to `PlateNight_1`, press E (Day), walk back to P4, take, cross. Yes.
  - Stuck or cheat: (a) Pressing E on the plate while holding the lantern: "Holding the lantern" flash. Walk back, place it, then continue. (b) Standing on `PlateNight_1` while in Day: the plate does not exist in Day, and the server does not count it (PLAN.md 2.4). (c) Walking through the gate in Night: it is a Both part, so it blocks in both worlds. (d) Jumping the gate: 20 tall against the Night blocking height of 18 (the highest ledge a Night player gets onto from the floor is 16, from a plate top 16.5). The pedestals are at least 26 studs from the gate, further than the longest Night jump (17.6), so nobody can start from a pedestal top (4 + 16 = 20). (e) Partner steps off the plate while the holder is in the doorway: `Gate_1` rises into the holder; PLAN.md E16 applies (pushed; a push off the edge is a normal respawn at P4 with the lantern back on P4). The Wait! callout and the sign prevent it. (f) Partner stuck behind the closed gate: they press Reset once the lantern is on P5 (catch-up), or at any time to return to P4.
- **Check:** standing on `PlateNight_1` in Night for 3 s moves `Gate_1` to y -11 within 1.5 s; stepping off returns it to y 10 within 1.5 s; solo: E on the plate gives `#workspace.Echoes:GetChildren() == 1` and the gate stays open for 30 s while the player walks to P4 and takes the lantern; 5 of 5 crossings of `DayBridge_2` with the lantern; a Day player on `PlateNight_1` for 10 s leaves `Pressed == false`.

### Beat 4: Stepping Stones (a Day plate holds a door; the Night stretch)

- **Goal:** mirror of Beat 3, but the stretch is Night and has floaty jumps. Hold the Day-only plate, carry the lantern through `Gate_2`, and leap four gaps (8, 10, 12, 10 studs) while holding it.
- **Solo solution:**
  1. Arrive on I5 in Day holding the lantern. Press F at P5 (204, 2, -6): "Place lantern". Order 5 is saved.
  2. Walk to `PlateDay_2` (218, 0, 6) and stand on it.
  3. Press E. You are in Night. **The echo stands in Day on the plate**, so `Gate_2` sinks and stays down.
  4. Walk back to P5 (18.4 studs). Press F: "Take lantern" (you are in Night).
  5. Walk east through `Gate_2` (x 232..236) to the island edge (x 240). Run and jump to `Stone_1` (gap 8), `Stone_2` (gap 10), `Stone_3` (gap 12) and `Floor_I6` (gap 10). In Night you hang in the air for about 1.1 s.
- **Duo solution:**
  1. Player B placed the lantern at P5 in Day (end of Beat 3). Player A arrives by Reset at P5 in Night.
  2. Player B (in Day) stands on `PlateDay_2`. `Gate_2` sinks.
  3. A takes the lantern at P5, walks through `Gate_2`, and leaps the four gaps, then places the lantern at P6 on I6. Both checkpoints become Order 6.
  4. Catch-up: B steps off the plate and presses Reset. B arrives above P6, in Day (the `StartWorld` of P6).
- **Numbers used:** gaps 8, 10, 12, 10; Night safe gap 12 (a full-speed jump from the edge covers up to 17.6, and 13 to 19 is the grey zone, never used). Stones are 10 deep, so skipping a stone means a gap of 28 or more (8 + 10 + 10 is the smallest), above the Night impossible gap of 20. Stones are 8 wide (Night landing 6 by 6 or more). Whole chain 70: no jump crosses it. `PlateDay_2` is 18.4 studs from P5.
- **Reset path:** a fall from the stones sends you to P5 in Night. The echo is in Day, so it stays and `Gate_2` stays open; the lantern returns to P5. Take it and try again at once. The Reset button removes the echo: cold start from P5: press E (Day), walk to the plate, press E (Night), walk back, take, go. Yes.
  - Stuck or cheat: (a) Taking the lantern at P5 while still in Day: the stones do not exist; you walk off, fall, and reappear at P5 in Night, which fixes it. (b) Stepping onto the plate in Night: not counted. (c) Taking off from a gate top: it is at y 20 and the walls beside the gates reach y 38, 18 higher (the Night blocking height), so no Night jump gets out. (d) A mid-air switch cannot be used by the holder. A non-holder who tries a Day to Night take-off switch from I5 reaches 17.3 at most (17.6 with a plain Night jump), far short of 70.
- **Check:** with the echo on `PlateDay_2`, `Gate_2` stays at y -11 for 30 s; 5 attempts per gap with the lantern in hand give at least 4 landings each; a fall holding the lantern puts it on P5 within 1 s and the player on P5 (y 7) in Night within 2 s with `Gate_2` still open; the Reset button then closes the gate within 1.5 s.

### Beat 5: Relay Run (the twist: three hand-offs, then the exit)

- **Goal:** do the whole rhythm without a plate: place, switch, take, three times, across Day steps and Night stones, and carry the lantern into `ExitPortal`.
- **Solo solution:**
  1. Arrive on I6 in Night holding the lantern. Press F at P6 (318, 2, -6): "Place lantern". Order 6 is saved. Press E (Day). Press F: "Take lantern".
  2. Walk east to the edge (x 350). Hop `DayStep_1`, `DayStep_2`, `DayStep_3`, `Floor_I7` (gaps 6, 6, 6, 6, all Day).
  3. At P7 (400, 2, -6) press F: "Place lantern". Order 7 is saved. Press E (Night). Press F: "Take lantern".
  4. Walk east to the edge (x 426). Leap `NightStone_1` (gap 10), `NightStone_2` (gap 12), `Floor_I8` (gap 10).
  5. Walk to `ExitPortal` at (498, 4, 0) holding the lantern. `completeLevel` runs once.
- **Duo solution (the relay):**
  1. Player A placed the lantern at P6 in Night (end of Beat 4). Player B arrives by Reset at P6 in Day.
  2. B takes the lantern (B in Day) and hops the Day steps to I7. A presses E (A in Day) and follows.
  3. At I7, A presses E (A in Night). B, still in Day, places the lantern at P7. A takes it. Neither pressed E while holding.
  4. A leaps the Night stones carrying the lantern. B presses E (B in Night) and follows.
  5. A touches `ExitPortal` holding the lantern. If B touches it first, the toast reads "Bring the lantern" and nothing else happens.
- **Numbers used:** Day gaps 6 (safe 6). Steps are 6 by 6 (Day landing 4 by 4 or more). Night gaps 10, 12, 10 (safe 12). Stones 10 deep. Whole chains 42 and 52: no jump crosses them.
- **Reset path:** a fall from the steps sends you to P6 in Day (the lantern returns to P6); a fall from the stones sends you to P7 in Night (the lantern returns to P7). Cold start from P6: yes (Day, take, hop). Cold start from P7: yes (Night, take, leap). If you forgot to place at P7 and fall, you return to P6, which is a short walk.
  - Stuck or cheat: (a) Taking the lantern at P6 while in Night: steps do not exist, you fall, you reappear at P6 in Day. (b) Taking it at P7 in Day: stones do not exist, you fall, you reappear at P7 in Night. (c) Touching `ExitPortal` without the lantern: toast "Bring the lantern", no completion (PLAN.md `onExit`). (d) Skipping a chain: see Numbers. (e) The partner touching the exit first: harmless toast.
- **Check:** solo run P6 to the exit uses exactly 2 E presses and 0 respawns; touching `ExitPortal` without the lantern 3 times gives 3 toasts and no completion; touching it with the lantern calls `completeLevel` exactly once; duo run: no player presses E while `HoldingLantern` is true (0 "Holding the lantern" flashes in the run).

## 7. Checkpoints

Respawn puts you 3 studs above the pad or pedestal top (y 1 for the pad, y 7 for pedestals), facing east. Checkpoint Order only goes up (PLAN.md 2.6). After the first pedestal there are no plain checkpoints (PLAN.md 4.3 rule 5): pedestals count only when the lantern has been placed on them, and then for every player. If you have not placed the lantern anywhere, your checkpoint is `CP0_Pad`.

| Order | StartWorld | Position | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 (`CP0_Pad`) | Day | 0, 0.5, 0 | yes: lantern is on P1 after any reset; take it, carry it to P2 | P2 (Beat 1) |
| 1 (P1) | Day | 14, 2, -6 | yes: only if the lantern was placed back on P1; take it and go | P2 (Beat 1) |
| 2 (P2) | Day | 38, 2, -6 | yes: you are in Day; take, cross `DayBridge_1` | P3 (Beat 2) |
| 3 (P3) | Night | 86, 2, -6 | yes: you are in Night; take, cross `NightBridge_1` | P4 (Beat 2) |
| 4 (P4) | Day | 136, 2, -6 | yes: E, plate, E, back, take, cross (no echo needed beforehand) | P5 (Beat 3) |
| 5 (P5) | Night | 204, 2, -6 | yes: E, plate, E, back, take, leap | P6 (Beat 4) |
| 6 (P6) | Day | 318, 2, -6 | yes: take, hop the Day steps | P7 (Beat 5) |
| 7 (P7) | Night | 400, 2, -6 | yes: take, leap the Night stones | `ExitPortal` (Beat 5) |

Check: for each row, reset there in solo with no echo and reach the next row without help; 8 passes out of 8.

## 8. Star Shard

- **Part:** `StarShard_L3` (tags `StarShard`, `NightOnly`; `ShardId = "L3"`), a spinning star gem at (86, 2, 47) on `Cap_Shard` in the hidden cove south of island I3. The opening in the south wall is at x 74..98; a ring of `NightOnly` glowing mushrooms points at it. Counted only for a player in Night.
- **The tricky switch (there and back, with the lantern set down):** two mid-air switches. Day jump to Night cap, then Night jump to Day pad. The player cannot hop while holding the lantern ("Holding the lantern" flash), so the lantern must be placed at P3 first.
- **How to reach it:**
  1. Place the lantern at P3 (or just do not take it from P3 yet). Walk through the cove opening to the cove floor and stand at its south edge (z = 22), in Day.
  2. Jump 6 studs south to `TP_Shard` (Day-only, z 28..36). It does not exist in Night.
  3. Stand at the south edge of `TP_Shard` (z = 36). Jump south and press E in the air. Press it from 0.1 s to 0.45 s after take-off. You land on `Cap_Shard` (z 43..51). Touch the shard.
  4. Return: stand at the north edge of the cap (z = 43). Jump north and press E in the air, any time from take-off to about 0.5 s after take-off. You switch to Day and land on `TP_Shard`. Hop 6 studs north to the cove floor.
- **Numbers (measured in PLAN.md 3.1, the windows below are worked out from the measured jump height of 7.27 Day and 14.65 Night, verify in Studio):** the first hop crosses a gap of 7, which is the Day to Night mid-air safe distance (7; the measured switch near the top of the jump flew 10.13). The landing zone on the cap is 7 to 15 studs from the take-off edge. Distance flown for a switch at: 0.10 s about 14.4; 0.20 s about 11.9; 0.30 s about 10.1 (matches the measured 10.13 near the top of the jump); 0.40 s about 9.1; 0.45 s about 8.9; a switch just before touchdown (0.5 s) still flies about 8.7, more than the 7 needed. A switch earlier than 0.1 s overshoots the far edge (0.05 s about 15.9). A switch at the instant of take-off flies the full Night jump (17.3) and overshoots by 2.3 studs (the back wall is 1 stud behind the cap, so you hit it and drop onto the cap; otherwise retry). The return hop crosses a gap of 7, below the Night to Day mid-air safe distance (10; the measured switch near the top flew 14.67). Its landing zone on `TP_Shard` is also 7 to 15 studs: a switch at 0 s about 8.7; 0.1 s about 10.2; 0.2 s about 11.5; 0.3 s about 12.6; 0.4 s about 13.6; 0.5 s about 14.5; 0.51 s (measured) 14.67; 0.56 s about 15.0; later switches overshoot. The cap and the pad are 7 studs apart, so a Night jump with no switch (17.6) falls into the chasm, and a Day jump has no cap to land on.
- **Why you cannot cheat it:** `Cap_Shard` is 21 studs from the nearest standable ground in Night (the cove floor edge), above the Night impossible gap of 20, and a take-off switch from the cove edge flies at most 17.3 (17.6 with no switch at all). `TP_Shard` exists only in Day, so a Night player cannot use it as a stepping stone. In Day the cap does not exist.
- **Solo echo:** the first hop makes an echo in Day at `TP_Shard` (the last ground you stood on was in Day, the world you left). The second hop removes it and makes an echo in Night on the cap. Both are harmless; neither holds a plate.
- **Why it is optional:** it is a side room with no gate and no plate; it blocks nothing. A miss is a fall, a respawn at the newest placed pedestal (P3 if you placed there), and a retry. Each duo player collects their own shard.
- **Teaser:** from island I3 in Night, the cap and the shard glow through the cove opening, out of reach.
- **Check:** a Night player touching `StarShard_L3` gets `"L3"` added to `Shards` and `SfxShard` plays; a Day player cannot see it; 10 first hops with the switch between 0.1 s and 0.4 s give at least 8 landings on `Cap_Shard`; 10 return hops with the switch before 0.5 s give at least 8 landings on `TP_Shard`; 10 attempts with no switch give 0 landings; with the lantern in hand, pressing E on `TP_Shard` gives the "Holding the lantern" flash and no switch.

## 9. NPC hints

NPCs are scenery models with a speech bubble (a BillboardGui, visible within 20 studs, no script). Sunfolk are `DayOnly` (statues at Night); Moonfolk are `NightOnly`. Maximum 80 characters per line. Position is the NPC's feet; none stands on a path that blocks a bridge or a plate.

| Who | World | Position | Text |
|---|---|---|---|
| Pip (Sunfolk) | Day | 6, 0, 4 | Hi, Keeper! Press F at a pedestal to pick up the lantern. |
| Luma (Moonfolk) | Night | 6, 0, 4 | The lantern is heavy. You cannot switch worlds while you hold it. |
| Pip (Sunfolk) | Day | 40, 0, 4 | Set the lantern on a pedestal to save your place for everyone. |
| Luma (Moonfolk) | Night | 40, 0, 4 | Glass bridges are for the sun. Moon bridges are for the night. |
| Pip (Sunfolk) | Day | 80, 0, -6 | Put the lantern down, press E, pick it up. That is the trick! |
| Luma (Moonfolk) | Night | 92, 0, -6 | Pass the lantern at a pedestal. Nobody has to switch while holding it. |
| Pip (Sunfolk) | Day | 80, 0, 6 | Hop to the sun step, hop again, and press E in the air. |
| Luma (Moonfolk) | Night | 86, 0, 8 | A secret room! Put the lantern down first. Mid-air switches need free hands. |
| Luma (Moonfolk) | Night | 134, 0, 4 | A stuck door! A moon plate opens it. Stand on it, then press E. |
| Pip (Sunfolk) | Day | 156, 0, 4 | The door stays open only while someone stands on the plate. |
| Pip (Sunfolk) | Day | 206, 0, 4 | Your echo can hold the sun plate while you carry the light. |
| Luma (Moonfolk) | Night | 224, 0, 4 | Friend holding the door? Set the lantern down, then they press Reset. |
| Luma (Moonfolk) | Night | 316, 0, 4 | Down, switch, up. Down, switch, up. You are getting good at this! |
| Pip (Sunfolk) | Day | 396, 0, 4 | Last stretch! Set it down and pick it up in the moon. |
| Luma (Moonfolk) | Night | 424, 0, 4 | The moon stones are far apart, but you float. Run and jump! |
| Pip (Sunfolk) | Day | 484, 0, 4 | Carry the light to the glowing door, Keeper! |

**Hint text for the free hint and the paid hint.** The hint shows the other world's parts for 10 s (PLAN.md `HintSeconds`); the text is shown with it. The text is chosen by the player's current checkpoint Order (stored word for word in `Shared.Hints`, PLAN 5.3). Order 0 and 1 are both Beat 1; Order 3 covers the second half of Beat 2.

| Player's checkpoint Order (beat) | Hint text (max 80 characters) |
|---|---|
| 0 (Beat 1) | Go to the pedestal and press F to take the lantern. Carry it east. |
| 1 (Beat 1) | Carry the lantern to the next pedestal and press F to place it. |
| 2 (Beat 2, Day bridge) | Be in Day for the glass bridge. Set the lantern down on the far island. |
| 3 (Beat 2, Night bridge) | Set the lantern down, press E, pick it up. Then cross the moon bridge. |
| 4 (Beat 3) | Set it down. Stand on the moon plate, press E, fetch the lantern, go. |
| 5 (Beat 4) | Set it down. Stand on the sun plate, press E, fetch the lantern, leap. |
| 6 (Beat 5, Day steps) | Set it down, press E, pick it up. Then hop the sun steps. |
| 7 (Beat 5, Night stones) | Set it down, press E, pick it up. Then leap the moon stones to the door. |

## 10. Art and audio notes

- **Mood:** a quiet working mine that wakes up as the lantern passes. Day is dim and dusty with gold shafts of sun; Night is the same mine glowing with crystals. The lantern is the warmest object in the world. Nothing scary.
- **Dark and glowing:** Rock (walls, floors) is a Both part, so it is `LunaraIndigo` in both worlds and the per-world lighting tints it. Day adds `SolaraEmber` timbers and gold light shafts (`DayOnly` decor) and the lantern's `PointLight`. Night adds crystals (`NightOnly` decor) glowing `LunaraCyan` and `LunaraViolet`. The lantern's own light makes the pedestal it sits on look "lit" in both worlds without any new script.
- **Landmarks:** the huge dark crystal at the start (seen from the spawn) and the glowing doorway `ExitPortal` (seen from `Floor_I5` at the end of Beat 4). A pair of wide stone doors `Gate_1` and `Gate_2` with a moon sigil (Gate_1) and a sun sigil (Gate_2) carved on the front, matching the plate colour each needs.
- **Colours (PLAN.md 3.5 only):** Day plates `SolaraGold`, Night plates `LunaraCyan`, both Neon when pressed. Glass bridges `SolaraTeal` with `SolaraGold` rails; moon bridges `LunaraStar` glass. Pedestals `SolaraCream` stone with a `SolaraGold` ring. Stones and steps `SolaraCream` (Day) and `LunaraViolet` (Night). `DeepDark` is a Both part and cannot change per world: make it a near-black `LunaraIndigo` fog and let the per-world lighting tint it.
- **Sounds (only those in PLAN.md 5.2, no new Sound objects):** `MusicDay`/`MusicNight` throughout; `SfxSwitchDay`/`SfxSwitchNight` on E; `SfxDenied` on a refused switch (including "Holding the lantern"); `SfxCheckpoint` when the lantern is placed (a new checkpoint); `SfxPlate` when a plate presses and when a gate starts to move; `SfxShard`; `SfxLevelDone`. Taking the lantern has no extra sound (the prompt press is enough).
- **Gate motion:** a stone door sinks into the floor in 1 s with a short ease; the lit sigil on the door stays gold or cyan while the signal is on.
- **Level end:** touching `ExitPortal` with the lantern plays `SfxLevelDone`, the portal glows `SolaraGold`, then after 2.5 s the team moves to Level 4.

## 11. Edge cases

| # | Situation | Result |
|---|---|---|
| L3-1 | Solo, echo holds a plate (Beat 3 or 4); a second player joins | Echo removed at once; the plate is released; the gate closes (it is not latched). The joiner spawns above the newest placed pedestal, in that pedestal's `StartWorld`, and the lantern stays with its holder. Toast "A Keeper joined! Echoes are off." (PLAN.md E5). If the old player was past the gate, nothing changes for them; if they were in the doorway, E16 applies |
| L3-2 | Duo: the plate holder leaves the server | Plate released; the gate closes. The holder, if already past the gate, is unaffected. If not, they continue solo and use their echo (E7) |
| L3-3 | Duo: the lantern holder leaves the server | Lantern returns to `LastPedestal` within 1 s (PLAN.md E9). The remaining player's checkpoint is unchanged and can take it there |
| L3-4 | Players at different checkpoints | Placing the lantern raises every player's checkpoint, so players normally share one. A player who joined later spawns at the existing player's checkpoint. If they do differ (for example one player is at `CP0_Pad` before any placement), each respawns at their own checkpoint. Either player touching `ExitPortal` with the lantern moves both after 2.5 s (E8) |
| L3-5 | Solo: the player falls with an echo holding a plate | The respawn world is the pedestal's `StartWorld` (P4 Day, P5 Night), never the echo's world, so the echo stays and the gate stays open. Falling with the Reset button removes the echo (PLAN.md 2.6) and the gate closes: cold start |
| L3-6 | Solo: holding the lantern, standing in a gate doorway when the echo is removed | The echo can only be removed by Reset, a respawn into its world, a new switch (impossible while holding) or a joiner. Each of those either moves the holder away or leaves the gate pushing them (E16); the worst case is a respawn at the newest pedestal |
| L3-7 | Both players press F on the same pedestal in the same frame | One gets the lantern; the other's request does nothing (PLAN.md 2.7) |
| L3-8 | The partner presses Reset while the holder is in the middle of a bridge | Only the partner moves. The lantern stays with its holder |
| L3-9 | The holder presses Reset | The lantern returns to `LastPedestal`, the holder reappears at their checkpoint, their echo is removed (PLAN.md 2.6) |
| L3-10 | Both players stand on the same plate | Counts as one press; the gate stays open until both step off |
| L3-11 | A player tries E at the cove with the lantern in hand | "Holding the lantern" flash, no switch. Place the lantern at P3 first |
| L3-12 | Solo, second mid-air switch before landing in the cove | Old echo removed, no new echo (E3). No effect on any plate (there are none in the cove) |
| L3-13 | Players reach the exit but the non-holder touches it first | Toast "Bring the lantern" for that player; the holder touching it completes the level |
| L3-14 | A player leaves the server while standing on a plate and the other player is solo | Same as L3-2 |
| L3-15 | The level exit is touched while an echo exists | `goToLevel` clears the echo; Level 4 starts with no echo (PLAN.md `goToLevel`) |
| L3-16 | Level Select picks Level 3 | `resetLevel(3)`: both gates close, the lantern goes back to P1, `LastPedestal` resets, everyone is at Order 0 |
| L3-17 | Solo takes the lantern at P4 without pressing the plate first, and walks to the closed gate | Blocked by `Gate_1`. The player cannot switch. They walk back to P4, place the lantern, and follow the steps. No softlock |

## 12. Done checks

1. Server start prints `[Shared] self-test ok` and no builder warnings for Level 3 (section 5 check): `Order` values 0 to 7 are unique, only `CP0_Pad` is a plain Checkpoint, no Pedestal is world-tagged, both Signals have one Plate and one Mover, `KillY` is present.
2. Beat 1: take at P1 sets `HoldingLantern` true; E 3 times gives 3 "Holding the lantern" flashes and `World` unchanged; placing at P2 sets `CheckpointOrder` to 2.
3. Beat 2 solo: place at P3, E, take; the player reaches I4 holding the lantern in Night; 5 of 5 crossings.
4. Beat 2 duo: A carries over the Day bridge, B presses E, A places at P3, B takes and crosses; `#workspace.Echoes:GetChildren() == 0` and no "Holding the lantern" flash appears.
5. Beat 3 solo: place at P4, stand on `PlateNight_1`, E: an echo is on the plate, `Gate_1` is at y -11 within 1.5 s and stays; the player takes the lantern and reaches I5 in Day.
6. Beat 3 duo: A on `PlateNight_1`, B hands off and crosses; `Gate_1` stays open while A is on the plate; after B places at P5, A presses Reset and arrives above P5 in Night within 2 s.
7. Beat 4 solo: place at P5, stand on `PlateDay_2`, E, take, cross the four gaps; a fall holding the lantern puts the lantern on P5 within 1 s and the gate stays open.
8. Beat 4 duo: B holds `PlateDay_2`, A (arrived by Reset) crosses with the lantern; B presses Reset after A places at P6 and arrives in Day.
9. Beat 5 solo: two E presses (at P6 and P7) and 0 respawns from P6 to the exit; `completeLevel` is called once.
10. Beat 5 duo: A and B pass the lantern at P6 and P7 with 0 "Holding the lantern" flashes; a non-holder touching `ExitPortal` gets "Bring the lantern" and no completion.
11. Wrong-world rule (PLAN.md 2.4 check): in a 2-player test, a Day player standing on `PlateNight_1` for 10 s leaves `Pressed == false` and `Gate_1` closed; a Night player standing on `PlateDay_2` does the same.
12. Lantern rules (PLAN.md 2.7 check): holding the lantern, E 3 times gives 3 "Holding the lantern" flashes and `World` unchanged; a fall holding the lantern puts it on `LastPedestal` within 1 s and `HoldingLantern` is false; E9: the holder leaves the server and the lantern is on `LastPedestal` within 1 s.
13. E11 (PLAN.md): solo places the lantern at P5, then falls from a Night stone while holding nothing: the player reappears at P5 (the lantern is where it was placed), no softlock.
14. Release rule: a partner stepping off a plate closes the gate within 1.5 s; the solo player's Reset closes it within 1.5 s; an echo kept by a respawn into the other world keeps the gate open.
15. Shard: the cove double hop gives `"L3"` in `Shards`; rejoining shows `Shards` containing `"L3"` and the shard is invisible to that player; the return hop works 8 of 10 times with the switch before 0.5 s.
16. Cold start: for each checkpoint in section 7, reset there in solo with no echo and reach the next one; 8 of 8 pass.
17. No cheat: 10 Night take-off-switch jumps cannot cross chasm 1, 2 or 3 or the stone and step chains, cannot clear `Gate_1` or `Gate_2` and cannot reach `Cap_Shard` from the cove floor.
18. **Full solo run:** from `CP0_Pad` to `ExitPortal` holding the lantern, with no Skip and no hint, in 10 minutes or less; the team arrives at Level 4 Order 0 within 3 s of the exit.
19. **Full duo run:** two players from `CP0_Pad` to `ExitPortal` with the lantern, in 8 minutes or less, using the catch-up Reset at least twice; both arrive at Level 4 Order 0 within 3 s of each other.

## Requests to the manager

None open. Resolved in PLAN.md: hint text in `Shared.Hints` (5.3, 5.4); half-sunk plates, non-solid pads and `DeepDark`, pedestal size, facing and respawn on its top (3.4, verify V23); `PromptRange` 10 (3.2, verify V29); catch-up by Reset after the lantern passes a non-latched gate is the rule (4.2 E18), so both gates stay unlatched; `LastPedestal` starts on the lowest Order and placing is forward-only (2.7); the echo survives a fall because each pedestal's `StartWorld` is the world that follows it (2.5, as designed); a Both floor counts as the player's current world for `lastGroundWorld` (2.5); Movers never trigger hazards (`onHazard`, 5.3) and gate pushes are verify item V11; origin is the floor top under `CP0_Pad` (3.4); signs are SurfaceGui scenery with fixed text naming F, X and tap (5.5).

## Change log, 14 November 2026 (measured jump numbers)

Numbers used: PLAN.md 3.1. Day: blocking wall 11, impossible gap 11, safe gap 6, climb 5, mid-air Day to Night safe 7. Night: blocking wall 18, impossible gap 20, safe gap 12, climb 11, mid-air Night to Day safe 10. Grey zones: heights Day 6 to 10, Night 12 to 17; gaps Day 7 to 10, Night 13 to 19. No puzzle, beat, part name, tag or attribute changed.

| What | Old | New | Why |
|---|---|---|---|
| Builder rule 6, wall height | walls to y 36 = gate top 20 + Night wall of 16 | y 36 for west wall, east wall and `Cave_WallS_1`; y 38 for `Cave_WallN` and `Cave_WallS_2` (the two beside the gates); 20 + 18 = 38. Also says the next highest place is a pedestal top, 4 + 18 = 22 | A wall only stops a Night jump at 18 or more. 16 above a gate top is the Night grey zone, so a player lifted by a rising gate could climb out |
| `Cave_WallN` size and position | 520, 48, 2 at 248, 12, -11 (top y 36) | 520, 50, 2 at 248, 13, -11 (top y 38) | Same as above. Still reaches down to y -12 |
| `Cave_WallS_2` size and position | 410, 48, 2 at 303, 12, 11 (top y 36) | 410, 50, 2 at 303, 13, 11 (top y 38) | Same as above. Still reaches down to y -12 |
| `Gate_1` note | 20 tall, above Day wall of 9 and Night wall of 16 | 20 tall, above Day blocking height 11 and Night blocking height 18 | Measured blocking heights. The gate (size, position, MoveOffset) is unchanged |
| Opening paragraph of section 6 | all figures from PLAN.md 3.1 formulas, verify in Studio until the ruler course | figures are the measured ones; only the Star Shard switch windows are still verify in Studio | The jump numbers have now been measured |
| Gap summary, chasms 1 to 3 | impossible Night gap 19, maximum jump 16.3 | impossible Night gap 20, longest jump 17.6 | Measured. 24 is still above 20 |
| Gap summary, stone chain | "stones are 10 deep so a full 16.3 jump still lands" | skipping a stone is a gap of 28 or more, above 20, so no stone can be skipped | The old sentence used the old jump length. The new sentence uses the impossible gap |
| Gap summary, three "whole chain" rows (70, 42, 52) | impossible gaps 11 and 19 | impossible gaps 11 and 20 | Measured. All three chains are still far above 20 |
| Gap summary, Gates row | wall that stops you Day 9, Night 16; best case 4 + 12.74 = 16.74 | Day 11, Night 18; highest Night ledge 16 from the floor, 16.5 from a plate top; pedestals are 26 or more studs from the gates, more than 17.6; gate 20 tall | Measured. The gate stays 20 tall: 20 is at least 18 and 19.5 above a plate top |
| Gap summary, new "Climbs" row | none | states that nothing in the route is climbed and no needed part has a top in a grey zone | Re-walk of every height against the new grey zones (floors 0, plates 0.5, pedestals 4, gates 20, walls 22 to 38) |
| Gap summary, Headroom row | needs 18 | needs about 20 (14.65 + 5; PLAN.md 3.4 still says 18) | Measured Night jump is 14.65. The roof is not solid, so nothing changes in the build |
| Beat 1, Numbers used | gate top y 20 plus the Night wall of 16, walls reach y 36 | Night blocking wall of 18, walls reach y 36, and y 38 beside the gates | Matches rule 6 |
| Beat 2, Numbers used | Night impossible gap 19 | Night impossible gap 20, and above the longest jump of any kind (17.6) | Measured |
| Beat 3, Numbers used | chasm 3 above 11 and 19 | above 11 and 20 | Measured |
| Beat 3, stuck or cheat (d) | gate 20 tall against a best case of 16.74 | gate 20 tall against blocking height 18; highest Night ledge 16 from the floor, 16.5 from a plate top; pedestals 26 or more studs away, more than 17.6 | Measured |
| Beat 4, solo step 5 | hang in the air about 1 s | about 1.1 s | Measured Night air time 1.10 s |
| Beat 4, Numbers used | full-speed jump 16.3; "a gap of 8 or more plus 10 reaches past 16.3" | full-speed jump 17.6; grey zone 13 to 19 never used; skipping a stone is 28 or more, above 20 | Measured. The old sentence compared a gap plus a stone with the old jump length |
| Beat 4, stuck or cheat (c) | walls reach y 36, 16 higher than the gate top | walls beside the gates reach y 38, 18 higher | Matches rule 6 |
| Beat 4, stuck or cheat (d) | take-off switch reaches 16.3 at most | 17.3 at most (17.6 with a plain Night jump) | Measured: switching at take-off gives 17.33 Day to Night |
| Star Shard, first hop window | switch 0.05 s to 0.45 s after take-off | 0.1 s to 0.45 s | With the higher jump a switch at 0.05 s flies about 15.9, past the 15 stud far edge of the cap. At 0.1 s it flies about 14.4 |
| Star Shard, return hop window | switch from take-off to about 0.65 s | from take-off to about 0.5 s | Measured: a switch at 0.51 s flew 14.67. Later than about 0.56 s flies past 15 studs |
| Star Shard, Numbers paragraph | distances 14.8 / 13.3 / 10.9 / 9.8 / 9.2 / 8.4 / 8.2 (first hop) and 8.2 to 15.0 (return), full Night jump 16.3 overshooting by 1.3 | first hop 14.4 / 11.9 / 10.1 / 9.1 / 8.9 / 8.7, full Night jump 17.3 overshooting by 2.3; return hop 8.7 / 10.2 / 11.5 / 12.6 / 13.6 / 14.5 / 14.67 (measured) / 15.0; Night jump with no switch 17.6. Also states the safe mid-air distances (7 and 10) | Worked out from the measured jump heights and checked against the two measured mid-air points (10.13 and 14.67). Gap 7 equals the Day to Night safe 7 |
| Star Shard, "why you cannot cheat it" | cap is 21 studs away, above 19; take-off switch flies at most 16.3 | above 20; at most 17.3 (17.6 with no switch) | Measured. 21 is still above 20 |
| Star Shard check and Done check 15 | return hops with the switch before 0.6 s | before 0.5 s | Matches the new return hop window |
| Section 4 switch-spot paragraph (reviewer) | "P4 and the Night plate are 34 or more from `DayBridge_2`"; "P6 is ... 10 from `Stone_3`" | P4 is 34 and the Night plate 20 from `DayBridge_2`; P6 is 18 from `Stone_3` | The old figures did not match the part table (centre to nearest edge, as the rest of the paragraph measures). Both are still far above the 2-stud switch-safe minimum, so no switch is refused |
