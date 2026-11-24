# Level 6: Mirror Works

Follows PLAN.md section 6 (template). Constants come from PLAN.md section 3; the Portal Lens rules are PLAN.md 2.14. **Level origin** = the floor top under the centre of `CP0_Pad`. East = +X, North = -Z, up = +Y. Positions are part centres relative to the level origin; in the real map add `(3000, 0, 0)` (PLAN.md M18). All Level 6 parts live in `Workspace.Levels.Level6`. Written 19 Nov 2026 without Studio: every number is worked out from PLAN.md 3.1 and 2.14, nothing here has been played yet (**verify in Studio**).

## M24 island (24 Nov 2026)

The level is now an open island (PLAN.md 2.16, M24). Sections 3 to 8 below describe the old corridor build and are kept for history; where they differ, this section wins. Shared layout (hub, moat pair, site pads, towers, beacons, seal gates, exit, shard pillar): PLAN.md M24. Positions are relative to the level origin.

- **Hub.** As Level 5.
- **Site A.** A plateau x -36..80 z -252..-152 over a 32 gap; portal pair `A_Near` (20, 0, -110) and `A_Far` (20, 0, -172). On the plateau stand on `PlateHold_A` (Day, (56, 0, -200)), press E: the echo holds `Gate_A` (on `L6_HoldA`, not latched) down while you cross `Bridge_A` in Night to `PlateSeal_A` (Night, (120, 0, -220)) on the islet -> `L6_SealA`.
- **Site B.** `Cube_B` (Night, (264, 1.5, 104)) on `PlateSeal_B1` (Night, (250, 0, 120)); then portal from `B_Near` up to `B_Far` on the mesa and stand on `PlateSeal_B2` (Day, (348, 20, 72)). Both together -> `L6_SealB`.
- **Site C.** Level 5's beam layout, plus `PlateSeal_C` (Night, (226, 0, -176)): the echo holds the plate while the beam lights `Receiver_C` -> `L6_SealC`.
- **Star Shard.** As Level 5 (`StarShard_L6`).

## 1. Summary

New idea: **portals meet the echo.** The echo holds a plate while you walk on, as in Levels 1 to 3, but a portal trip always lands you in the echo's world and sends it away, so across a portal a cube has to do the echo's job. Location: the Mirror Works, a glass foundry on floating floors. Beats: 3. Target time: **solo 5 to 7 minutes, duo 3 to 5 minutes** (duo needs no echo or cube: one player holds a plate).

## 2. Teaches

- Portal first, then the echo: cross by portal and let the echo hold a plate: Beat 1.
- A portal sends the echo away (you always arrive in its world); a cube stays: Beat 2.
- A beam through the pair and a plate held by the echo, together: Beat 3.
- Optional: a Night-only lens panel up high: Star Shard.

## 3. Layout

```
 Top-down. East = right (+X). North = up the page (-Z). Floors top y 0, corridor z -6..6.
 Walls 18 tall (Both). Lens panels (PortalWall) 8 wide, y 0..8, set into the walls.
 Chasms 24 wide over the cloud sea (top y -10).

 x: -6   28..36 40 ~~~~ 64 68..76 78  86   101 108 120 130  140..148 150 ~~~~ 174 178..186 192 198 211 216 222 236 244 249 256 260
    [W] [P1A N]  chasm 1  [P1B N] CP1 sun gate CP2 cube moon [P2A N]    chasm 2  [P2B N] sun shard gate CP3 P3A P3B moon door EXIT [E]
    CP0  floor A          |  floor B (Both)  plate         plate        |  floor C (Both) plate ledge         emitter(S) plate
                                                                                              receiver(N)
    BEAT 1: PORTAL, THEN ECHO           BEAT 2: CUBE STAND-IN                 BEAT 3: BEAM AND ECHO
```

Beat ranges: 1 = x -6..104, 2 = x 104..212, 3 = x 212..260.

## 4. Parts list

Folder attributes: `LevelIndex=6`, `Title="Mirror Works"`, `KillY=-50`.

Builder rules: as Level 5 (`level-5-lens-workshop.md` section 4): plates half-sunk, pads and the cloud sea walk-through, walls 18 tall, each lens panel is a `PortalWall` 8 x 8 x 2 (y 0..8) with a plain 8 x 10 x 2 header above it. Panel colour `SolaraEmber`.

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| Floor_A | none | none | 46, 2, 12 | 17, -1, 0 | Both | x -6..40 |
| Floor_B | none | none | 86, 2, 12 | 107, -1, 0 | Both | x 64..150. Chasm 1 (x 40..64) is 24 |
| Floor_C | none | none | 86, 2, 12 | 217, -1, 0 | Both | x 174..260. Chasm 2 (x 150..174) is 24 |
| Wall_W / Wall_E | none | none | 2, 18, 12 | -7, 9, 0 and 261, 9, 0 | Both | |
| WallN_* / WallS_* | none | none | runs of 2-thick, 18-tall wall | z -7, z 7 | Both | split for the panels |
| Panel_1A / Panel_1B | PortalWall | none | 8, 8, 2 | 32, 4, -7 and 72, 4, -7 | Both | Beat 1 |
| PlateDay_1 | Plate, DayOnly | Signal="L6_Hold" | 6, 1, 6 | 86, 0, 0 | Day | |
| Gate_1 | Mover | Signal="L6_Hold", MoveOffset=(0,-20,0), MoveTime=1, Latch=false | 2, 18, 12 | 101, 9, 0 | Both | 15 from the plate |
| Cube_2 | Cube, NightOnly | none | 3, 3, 3 | 120, 1.5, 3 | Night | the moon cube |
| PlateNight_2 | Plate, NightOnly | Signal="L6_Twin" | 6, 1, 6 | 130, 0, 0 | Night | |
| Panel_2A / Panel_2B | PortalWall | none | 8, 8, 2 | 144, 4, -7 and 182, 4, -7 | Both | Beat 2 |
| PlateDay_2 | Plate, DayOnly | Signal="L6_Twin" | 6, 1, 6 | 192, 0, 0 | Day | |
| Gate_2 | Mover | Signal="L6_Twin", MoveOffset=(0,-20,0), MoveTime=2, Latch=true | 2, 18, 12 | 211, 9, 0 | Both | both twin plates at once |
| Panel_3A / Panel_3B | PortalWall | none | 8, 8, 2 | 222, 4, -7 and 236, 4, 7 | Both | Beat 3 |
| Emitter_3 | LaserEmitter, NightOnly | none | 2, 2, 2 | 222, 3.5, 6.9 | Night | in the south wall, LookVector -Z |
| Receiver_3 | LaserReceiver, DayOnly | Signal="L6_Exit" | 8, 8, 2 | 236, 4, -7 | Day | in the north wall; `Wall_RecvBack` (8, 8, 2) at (236, 4, -9) behind it |
| PlateNight_3 | Plate, NightOnly | Signal="L6_Exit" | 6, 1, 6 | 244, 0, 0 | Night | |
| Door_3 | Mover | Signal="L6_Exit", MoveOffset=(0,-20,0), MoveTime=1, Latch=false | 2, 18, 12 | 249, 9, 0 | Both | open while lit and pressed |
| ExitPortal | Exit | NeedsLantern=false | 2, 8, 8 | 256, 4, 0 | Both | |
| CloudSea | Hazard | none | 360, 1, 140 | 127, -10.5, 0 | Both | top y -10, `CanCollide = false` |
| CP0_Pad .. CP3_Pad | Checkpoint | Order 0..3, StartWorld see section 7 | 8, 1, 8 | x 0, 78, 108, 216; y 0.5; z 0 | Both | |
| ShardWall | none | none | 8, 20, 2 | 198, 10, -7 | Both | the north wall at x 194..202 is 30 tall: this, the panel, a cap (8, 2, 2) at y 29 |
| Panel_S | PortalWall, NightOnly | none | 8, 8, 2 | 198, 24, -7 | Night | y 20..28 |
| ShardLedge | NightOnly | none | 8, 2, 6 | 198, 19, -3 | Night | x 194..202, z -6..0, top y 20 |
| StarShard_L6 | StarShard, NightOnly | ShardId="L6" | 2, 2, 2 | 198, 22, -3 | Night | |

## 5. Signals

| Signal | Plates (with world) | Movers (with world, MoveOffset / TurnDegrees, Latch) | What it opens |
|---|---|---|---|
| `L6_Hold` | `PlateDay_1` (Day) | `Gate_1` (Both), (0, -20, 0), Latch false | Beat 1 gate, while held |
| `L6_Twin` | `PlateNight_2` (Night), `PlateDay_2` (Day) | `Gate_2` (Both), (0, -20, 0), Latch true | Beat 2 gate, once both are held together |
| `L6_Exit` | `Receiver_3` (Day, lit), `PlateNight_3` (Night) | `Door_3` (Both), (0, -20, 0), Latch false | the exit, while lit and held |

Check: starting the server prints no builder warning for Level 6.

## 6. Beats

### Beat 1: Portal, then echo

- **Goal:** cross chasm 1 by portal, then pass `Gate_1`, which is open only while `PlateDay_1` is pressed.
- **Solo solution:** 1. Pair on `Panel_1A` and `Panel_1B` (one in each world), walk through to Floor B. 2. In Day, stand on `PlateDay_1`. 3. Press E: the echo stays on the plate in Day, the gate sinks, you are in Night. 4. Walk east through the gate (15 studs). CP2.
- **Duo solution:** one player stands on the plate in Day, the other walks through; the first then uses the echo the same way.
- **Numbers used:** chasm 24 (impossible both worlds); plate to gate 15 (no echo distance limit applies to plates).
- **Reset path:** CP1 (Day). The echo goes when you respawn in its world (2.5). Cold start: yes.
- **Check:** leaving the plate without pressing E closes the gate; with the echo on it the gate stays down for 30 s.

### Beat 2: Cube stand-in

- **Goal:** hold `PlateNight_2` (Floor B) and `PlateDay_2` (Floor C, across chasm 2) at the same time. `Gate_2` latches.
- **Why not the echo:** an echo is left in the world you leave. To reach Floor C you walk into a portal of your own world, and you always come out in the other world, the echo's: it is sent away (2.14). So the echo can never hold a plate across a portal trip.
- **Solo solution:** 1. In Night, pick up the moon cube `Cube_2` (F) and set it on `PlateNight_2` (F). 2. Pair on `Panel_2A` and `Panel_2B`; walk through to Floor C. 3. Be in Day (press E if you came out in Night) and stand on `PlateDay_2`. The gate sinks and stays down. CP3.
- **Duo solution:** the Night player stands on `PlateNight_2`; the other portals over and stands on `PlateDay_2`. Then both walk through the pair.
- **Numbers used:** cube 10 studs from its plate; chasm 24.
- **Reset path:** CP2 (Night). The cube below KillY goes home. Cold start: yes.
- **Check:** echo on `PlateNight_2`, then a walk through the pair: the echo is gone on arrival and the gate stays shut (5 of 5); cube on `PlateNight_2` and the player on `PlateDay_2`: the gate sinks within 0.5 s and stays down after both leave.

### Beat 3: Beam and echo

- **Goal:** `Door_3` is open only while `Receiver_3` is lit **and** `PlateNight_3` is pressed.
- **Solo solution:** 1. In Night, shoot `Panel_3A` (where the Night beam from `Emitter_3` hits). 2. Press E, shoot `Panel_3B` in Day: the beam comes out in Day and lights the receiver. 3. Press E (Night), stand on `PlateNight_3`, press E: the echo holds it in Night, you are in Day, the door sinks. 4. Walk into the exit (7 studs).
- **Duo solution:** make the beam pair; one player stands on the plate in Night, the other walks out. The exit ends the level for both.
- **Numbers used:** 3A portal centre at x 220 to 224, the beam within 2 of it; out of 3B mirrored at x 232 to 240: inside the 8-wide receiver. The Night cube from Beat 2 may also hold the plate (it does not block the Day beam).
- **Reset path:** CP3 (Day). Cold start: yes.
- **Check:** lit without the plate: the door stays shut; plate without the beam: shut; both: open within 0.5 s.

## 7. Checkpoints

| Order | StartWorld | Position | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 | Day | 0, 0.5, 0 | yes | yes (Beat 1 pair) |
| 1 | Day | 78, 0.5, 0 | yes | yes (echo on the plate) |
| 2 | Night | 108, 0.5, 0 | yes | yes (cube and pair) |
| 3 | Day | 216, 0.5, 0 | yes | yes (beam, echo, exit) |

## 8. Star Shard

- `StarShard_L6` (Night only, `ShardId="L6"`) on the Night-only `ShardLedge`, 20 up the north wall of Floor C.
- **The trick:** `Panel_S` exists only in Night, so its portal is a Night portal; the floor portal of the pair must be the Day one. Walk into the Day portal: you come out of `Panel_S` in Night, onto the Night ledge.
- **Why it is optional:** off the route; walk off the ledge to get down.
- **Check:** in Day a shot at `Panel_S` passes through it (it does not exist in Day) and shows "Portals only stick to lens walls"; the Day-floor, Night-high pair puts the player on the ledge in Night (5 of 5).

## 9. NPC hints

| Who | World | Position | Text (max 80 characters) |
|---|---|---|---|
| Sunfolk glassblower (Order 0) | Day | 4, 0, -4 | Cross by portal. Then stand on the sun plate and press E: your echo holds it. |
| Sunfolk glassblower (Order 1), Solo | Day | 80, 0, -4 | Stand on the sun plate and press E. Your echo holds it while you pass. |
| Sunfolk glassblower (Order 1), Duo | Day | 80, 0, -4 | One of you holds the sun plate while the other walks through. |
| Moonfolk glassblower (Order 2), Solo | Night | 110, 0, -4 | Portals send your echo away. A cube stays: set it on the moon plate. |
| Moonfolk glassblower (Order 2), Duo | Night | 110, 0, -4 | One stays on the moon plate. The other portals over to the sun plate. |
| Sunfolk glassblower (Order 3), Solo | Day | 218, 0, -4 | Send the beam through your pair. Then let your echo hold the moon plate. |
| Sunfolk glassblower (Order 3), Duo | Day | 218, 0, -4 | Make the beam pair. One holds the moon plate, the other walks out. |

These go into `Shared.Hints[6]`.

## 10. Art and audio notes

Mood: a glass foundry at night, mirrors everywhere. Landmark: the brass lens panels (`SolaraEmber`) again; glass decor (`Glass` material, `LunaraStar`) on the walls. Beams as in Level 5. No new sounds.

## 11. Edge cases

- The echo and portals: arriving in the echo's world removes it (2.5); the hint says so.
- A cube on `PlateNight_2` before the latch: pick it up again and the plate is released (the gate only latches with both plates held).
- `Door_3` is not latched: a beam broken by a cube, or the echo removed, shuts it. The exit is 7 past it.
- A player leaves while holding the cube: it drops where they were.

## 12. Done checks

1. Server start: no builder warning for Level 6.
2. Beats 1 to 3 checks above.
3. Star Shard check above.
4. `M18Check`: Level 6 exists with `LevelIndex` 6, four checkpoints, three Signals, a `Cube`, a `LaserEmitter`, a `LaserReceiver`.
5. One full solo run by hand, in under 8 minutes.
6. One full duo run by hand.

## Change log

- 19 Nov 2026: written (PLAN.md M18), without Studio.
