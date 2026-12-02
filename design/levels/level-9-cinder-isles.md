# Level 9: Cinder Isles

Wireframe contract, written 1 Dec 2026 without Studio. Nothing is built. Same rules and conventions as `level-8-mirage-mesas.md` (PLAN.md section 6, 2.16, jump numbers from 3.1). The exit vault is Level 8's section 4.2 at anchor `G = (392, 0, 215)`, Basalt.

**Level origin:** `(5700, 0, 0)` (Level 8's "Origins": Level 7 spans absolute x 3588..4659). Folder `Workspace.Levels.Level9`: `LevelIndex=9`, `Title="Cinder Isles"`, `KillY=-50`.

## 1. Summary

New idea: **ember plates (timers).** An ember plate stays pressed for a few seconds after you step off, so one player can hold two plates in the same world, or hold a plate while switching (which removes the echo). Location: a ring of cinder shelves round a caldera: by day the caldera is a cooled black crust you can walk on; by night it is lava that sends you back (Level 2's thorns rule, at island scale). Target time: **solo 15 to 20 minutes, duo 11 to 14.** No cubes in this level (a cube on an ember plate would hold it for ever).

## 2. Teaches

- An ember plate counts down after you leave it; no switching in the hub, so the timer is the only way out: Hub.
- Three plates, two worlds, one player: echo on one, timer on one, you on the last: Site A.
- The echo cannot hold a plate of your own world: two Day plates, a portal climb and a switch inside 6 seconds: Site B.
- A timed shutter on a beam, then mid-air switches across a raft and a floe: Site C.
- By day cross the caldera; never switch to Night over it: everywhere.

## 3. Layout

```
 Top-down. North up. x -36..440, z -272..272.
 z-272 [ R4 north shelf x -36..360  : C emitter, pair, ember plate ] raft floe [Islet_C: shutter, receiver, plate]
 z-210 [R3b west]  ( CALDERA x 80..340, z -210..40:        )  [ R5 east shelf x 340..436 ]
       [ Spire_A ]  ( Day: crust, walkable                 )  [  Plateau_B 30 high      ]
 z -40 [~trench~ ]  ( Night: lava hazard                    )  [  x 384..436 z -120..-40 ]
 z -10 [R3a west ]  (                                        )  [                         ]
 z  40 [================ R2 south shelf x -36..340 ================][                         ]
 z 150                 [neck, Gate_Hub]                                    bridge / stones
 z 190 [ HUB R1 x -36..60, no switching ]                       [ exit islet x 356..440: VAULT ]
 z 270
```

| Ground | x | z | top |
|---|---|---|---|
| R1 hub | -36..60 | 190..270 | 0 |
| Neck | 4..20 | 150..190 | 0 |
| R2 south shelf | -36..340 | 40..150 | 0 |
| R3a west shelf | -36..80 | -10..40 | 0 |
| R3b west shelf | -36..80 | -210..-40 | 0 |
| R4 north shelf | -36..360 | -272..-210 | 0 |
| R5 east shelf | 340..436 | -210..150 | 0 |
| Plateau_B | 384..436 | -120..-40 | 30 (drawn after R5; verify `sculpt` keeps the higher top where rectangles overlap) |
| Islet_C | 388..436 | -272..-230 | 0 |
| Exit islet | 356..440 | 180..250 | 0 |

The caldera (x 80..340, z -210..40) and the trench (x -36..80, z -40..-10) have no terrain: they are parts (below). `sculpt` style: `seed = 9`, `hill = 4`, `palette = CINDER` (new: ground Basalt, patchA Rock, patchB Ground, path Ground, coast Basalt, under Rock, bands {Basalt, Slate}, beach {Basalt, Rock}, no lake: `lake = nil`). No CrackedLava terrain anywhere: only hazard parts glow, so glowing always means "deadly at night" (the risk the owner saw on the Ember option of the Level 6 mockup).

## 4. Parts list

Helpers reused: `levelFolder`, `part`, `pad`, `plate`, `emitter`, `receiver`, `monolith`, `face`, `sites`, `ground`, `sculpt`, `dawnGate`, Level 8's `vault`. New: the `HoldTime` plate attribute (4.1). Colours: sites GOLD, TEAL, EMBER; ember plates EMBER with a GOLD rim; lava Neon EMBER.

| Name | Tags | Attributes | Size | Position | World | Notes |
|---|---|---|---|---|---|---|
| CP0_Pad | Checkpoint | Order 0, StartWorld Day | 8,1,8 | 12, 0.5, 240 | Both | |
| Zone_Hub | Zone | SwitchMode "NoSwitch" | 96,70,98 | 12, 25, 221 | Both | x -36..60, z 172..270; also refuses portals (2.14 allows only Normal and AutoFlip) |
| PlateFuse_Hub | Plate, DayOnly | Signal L9_Hub, HoldTime 6 | 6,1,6 | 12, 0, 216 | Day | |
| Gate_Hub | Mover | Signal L9_Hub, MoveOffset 0,-32,0, MoveTime 1, Latch false | 56,30,2 | 12, 15, 170 | Both | x -16..44: 20 past each side of the 16-wide neck, over water (the way round is 20, PLAN.md 6) |
| Crust_Caldera | DayOnly | | 260,2,250 | 210, -1, -85 | Day | Basalt, top 0 |
| Lava_Caldera | Hazard, NightOnly | | 260,1,250 | 210, -2.5, -85 | Night | Neon EMBER, CanCollide false |
| Crust_A | DayOnly | | 116,2,30 | 22, -1, -25 | Day | the trench |
| Lava_A | Hazard, NightOnly | | 116,1,30 | 22, -2.5, -25 | Night | |
| CP1_Pad | Checkpoint | Order 1, AnyOrder | 8,1,8 | 20, 0.5, 30 | Both | |
| CP2_Pad | Checkpoint | Order 2, AnyOrder | 8,1,8 | 360, 0.5, 0 | Both | |
| CP3_Pad | Checkpoint | Order 3, AnyOrder | 8,1,8 | 300, 0.5, -230 | Both | |
| Towers (`sites`) | | Signal L9_Seal<X> | | A -20,0,-180; B 420,0,120; C 428,0,-240 | Both | |
| Bridge_Exit | DayOnly | | 8,2,30 | 400, -1, 165 | Day | R5 to the exit islet |
| ExitStone1 / 2 | NightOnly | | 8,2,8 | 384,-1,159 / 384,-1,171 | Night | gaps 5, 4, 5 |
| **Site A, Fuse Run** | | | | | | |
| PlateA1 | Plate, DayOnly | Signal L9_SealA, HoldTime 12 | 6,1,6 | 60, 0, 20 | Day | R3a |
| Spire_A | | | 12,11,12 | 20, 5.5, -80 | Both | Basalt, top 11 (Night ledge 11; Day reach 9) |
| PlateA2 | Plate, NightOnly | Signal L9_SealA | 6,1,6 | 20, 11, -80 | Night | on the spire |
| PlateA3 | Plate, DayOnly | Signal L9_SealA | 6,1,6 | -10, 0, -120 | Day | R3b; 156 from A1 = 9.8 s at 16 |
| **Site B, Ember Lift** | | | | | | |
| PlateB1 | Plate, DayOnly | Signal L9_SealB, HoldTime 6 | 6,1,6 | 352, 0, -64 | Day | |
| B_Low | PortalWall (`monolith`) | | | base 366, 0, -80, facing -x | Both | |
| B_High | PortalWall (`monolith`, y 4) | | | base 392, 30, -80, facing -x | Both | panel y 34..42; its exit spot (x 387.5) is on the plateau. Seen from the shelf's west edge (x 340..346): the sight line clears B_Low (22.6 > 18 at x 367) and the cliff (33.7 > 30 at x 384) |
| PlateB2 | Plate, DayOnly | Signal L9_SealB | 6,1,6 | 420, 30, -80 | Day | on the plateau |
| **Site C, Lava Lamp** | | | | | | |
| Emitter_C | LaserEmitter, NightOnly | | `emitter` | base 240, 0, -236, facing +x | Night | |
| C_Catch | PortalWall (`monolith`) | | | base 280, 0, -236, facing -x | Both | |
| C_Throw | PortalWall (`monolith`) | | | base 320, 0, -262, facing +x | Both | out of it the beam runs east along z -262 over the sea |
| PlateFuse_C | Plate, DayOnly | Signal L9_ShutterC, HoldTime 10 | 6,1,6 | 350, 0, -250 | Day | R4's east end |
| Raft_C | DayOnly | | 8,2,8 | 368, -1, -250 | Day | WoodPlanks; 4 from R4 (x 360) |
| Floe_C | NightOnly | | 8,2,8 | 380, -1, -250 | Night | Basalt; 4 from the raft, 4 to the islet (x 388) |
| Shutter_C | Mover, DayOnly | Signal L9_ShutterC, MoveOffset 0,-16,0, MoveTime 0.5, Latch false | 2,14,12 | 396, 7, -262 | Day | Brick, blocks the Day beam |
| Receiver_C | LaserReceiver, DayOnly | Signal L9_SealC | `receiver` | base 420, 0, -262, facing -x | Day | |
| PlateSeal_C | Plate, DayOnly | Signal L9_SealC | 6,1,6 | 404, 0, -240 | Day | the seal needs it held while the receiver is lit |
| **Star Shard** | | | | | | |
| ShardColumn | NightOnly | | 6,6,6 | 210, 3, -85 | Night | Basalt, in the caldera centre |
| StarShard_L9 | StarShard, NightOnly | ShardId "L9" | 2,2,2 | 210, 7, -85 | Night | |
| **Exit** | Level 8's vault, Basalt | | | G = 392, 0, 215 | Both | |

Counts for `M18Check`: checkpoints 4, signals 5 (L9_Hub, L9_SealA/B/C, L9_ShutterC), cubes 0, emitters 1, receivers 1, PortalWalls 4, ember plates (HoldTime > 0) 4.

### 4.1 New mechanic: ember plates (the only new code in Level 9)

- Attribute `HoldTime` (number, seconds, default 0) on a `Plate`. A plate with HoldTime > 0 stays pressed until HoldTime seconds after the last body (player, echo) left it. Stepping on again restarts the full time. `resetLevel` clears every countdown.
- `GameServer.tickPlates`: keep `releasedAt[plate]`; a plate counts while a body is on it or `now - releasedAt[plate] < HoldTime`. About 10 lines.
- `WorldClient`: while counting, the plate blinks EMBER and plays one tick a second, a faster tick in the last 2 s; the HUD shows nothing new.
- Examples: HoldTime 6, step off at t = 10.0 -> pressed until 16.0, off at 16.1. Step back on at 14 and off at 15 -> pressed until 21.0. An echo on it -> pressed while the echo stands, then 6 s more.
- `BuildLevels.plate` gains an optional 7th argument `holdTime` (sets the attribute and the colour).

## 5. Signals

| Signal | Pressers (world) | Movers | Opens |
|---|---|---|---|
| L9_Hub | PlateFuse_Hub (Day, 6 s) | Gate_Hub (Both, 0,-32,0, no latch) | the neck, for 6 s |
| L9_SealA | PlateA1 (Day, 12 s), PlateA2 (Night), PlateA3 (Day) | Beacon_A, SealGate_A (latch) | |
| L9_SealB | PlateB1 (Day, 6 s), PlateB2 (Day) | Beacon_B, SealGate_B (latch) | |
| L9_ShutterC | PlateFuse_C (Day, 10 s) | Shutter_C (Day, 0,-16,0, no latch) | the beam's way to Receiver_C |
| L9_SealC | Receiver_C (Day), PlateSeal_C (Day) | Beacon_C, SealGate_C (latch) | |

## 6. Beats

### Hub: The fuse
- **Goal:** pass `Gate_Hub`. No switching in the hub, so no echo; no lens wall.
- **Solve:** step on the ember plate, step off, walk 46 studs through the neck (2.9 s at 16) inside its 6 s.
- **Duo:** one holds the plate, the other walks; then the first uses the timer.
- **Shortcut audit:** the hub's shores are 40 or more from other land (Night impossible 20); the gate overhangs the neck by 20 on each side; NoSwitch refuses portals too.
- **Check:** step off the plate at t -> the gate is down at t + 5.5 and back up by t + 7.5 (MoveTime 1).

### Site A (gold): Fuse Run
- **Goal:** A1 (Day, ember 12 s), A2 (Night, on the spire) and A3 (Day) pressed at once.
- **Solo:** switch to Night, jump onto `Spire_A` (11, a Night ledge) and stand on A2. Jump off toward A1's side and press E in the air: the echo stays on A2 in Night (your last ground), you land in Day. Stay in Day. Walk back over the trench crust to A1, step on and off, then walk to A3 (9.8 s of 12). Seal A latches.
- **Why all three tools:** the echo holds one plate and only while you stay in the other world; A1 and A3 are both Day, so the timer is the third hand.
- **Duo:** one on A2 in Night; the other A1 then A3.
- **Numbers:** spire top 11 (Night ledge 11, Day fails above 9); A1 to A3 156 studs, 9.8 s; the trench is 30 (Night impossible) and its crust is Day only.
- **Shortcut audit:** no cubes in Level 9; the spire is the only place A2 is; switching to Night on the trench drops you into lava.
- **Check:** echo on A2, player steps off A1 at t and reaches A3 at t + 10 -> seal A within 0.5 s; reaching A3 at t + 12.5 -> no seal.

### Site B (teal): Ember Lift
- **Goal:** B1 (Day, ember 6 s, at the foot) and B2 (Day, on the 30-high plateau) at once.
- **Solve:** from the shelf's west edge, in Day, Day portal on `B_High`. Press E, Night portal on `B_Low`. Press E (Day), step on B1, step off, press E (Night), walk into `B_Low`: out of `B_High` in Day on the plateau, 32 to B2 (about 3.7 s in all). Seal B latches.
- **Why not the echo:** both plates are Day; an echo only holds a plate of the world you left.
- **Duo:** one on each plate (the second player portals up).
- **Numbers:** plateau 30 (Night reach 16); B1 to B_Low's front 19.
- **Shortcut audit:** the plateau is reached only by portal; its only PortalWall is `B_High`; no cube.
- **Check:** portals set, a player on B2 and nobody on B1 for 7 s -> no seal; step off B1 at t, on B2 by t + 5 -> seal B.

### Site C (ember): Lava Lamp
- **Goal:** `Receiver_C` lit (needs `Shutter_C` down, so `PlateFuse_C` within 10 s) and `PlateSeal_C` pressed, together.
- **Solve:** Night portal on `C_Catch`, Day portal on `C_Throw`: the Day beam crosses the sea and stops on the shutter. In Day step on `PlateFuse_C` and off: the shutter sinks, the receiver lights. Jump onto `Raft_C` (4), jump and press E (Night) onto `Floe_C` (4), jump and press E (Day) onto the islet (4), stand on `PlateSeal_C` (about 5 s in all). Seal C latches.
- **Duo:** one holds the ember plate, the other crosses.
- **Numbers:** gaps 4 (mid-air safe 7 and 10); islet 28 from R4 and 20 from R5 (Night impossible 20).
- **Shortcut audit:** the receiver faces -x; the only beam that reaches it from the west comes out of `C_Throw`; the islet has no lens wall.
- **Check:** shutter up -> a Day ray from `C_Throw`'s panel along +x hits `Shutter_C` before `Receiver_C`; fuse at t, player on `PlateSeal_C` at t + 6 -> seal C; at t + 11 -> no seal.

### Exit
- As Level 8: all three seals, the passage opens, walk to the Dawn Gate.

## 7. Checkpoints

| Order | StartWorld | Position | Cold-start solo | Next reachable |
|---|---|---|---|---|
| 0 | Day | 12, 0.5, 240 | yes | yes |
| 1 (AnyOrder) | Day | 20, 0.5, 30 | yes | yes |
| 2 (AnyOrder) | Day | 360, 0.5, 0 | yes | yes |
| 3 (AnyOrder) | Day | 300, 0.5, -230 | yes | yes |

A respawn never lands over the caldera: every pad is on terrain (Both).

## 8. Star Shard

`ShardColumn` (Night only, 6 high) stands in the caldera centre. In Day walk to it on the crust (it is not there by day), jump beside it and press E at the top of the jump (feet near 7, above its top 6): you float down onto it in Night. Take the shard, press E to drop back onto the crust in Day. Switching to Night anywhere else over the caldera respawns you.

## 9. Hints (`Shared.Hints[9]`, each at most 160 characters)

| Order | Solo | Duo (if different) |
|---|---|---|
| 0 | No switching in the hub. Step on the ember plate: it stays on for 6 seconds after you leave. Run through the gate before it closes. | |
| 1 | Gold tower: moon plate on the rock first; jump off and press E mid-air. Then the sun plate, and run to the last sun plate within 12 seconds. | Gold tower: one of you holds the moon plate on the rock. The other steps on the sun plate and runs to the last one within 12 seconds. |
| 2 | Teal tower: Day portal on the cliff wall, Night portal on the low wall. Step off the sun plate, press E, walk in, reach the top plate in 6 s. | Teal tower: one of you on the low sun plate, the other portals up onto the high sun plate. |
| 3 | Ember tower: portal the night beam into day. Step off the ember plate, then raft, floe, islet with mid-air switches. Sun plate within 10 s. | Ember tower: portal the night beam into day. One of you holds the ember plate, the other hops to the islet's sun plate. |

## 10. Art and audio

Day: black cinder shelves under a hazy gold sky, a cooled crust caldera with steam vents (decor, `CanCollide` false). Night: the caldera glows ember, cyan stars above. Ember plates: a dark stone ring with a glowing EMBER core that shrinks as it counts. Sounds: the plate tick (one new sound, free from the Creator Store, M14 style). No purple.

## 11. Edge cases

- Switching to Night over the caldera or trench -> lava, respawn at your last pad. The blocking test does not stop it (lava is not solid, 2.9 rule).
- Two players on and off an ember plate -> the countdown starts when the last one leaves.
- `resetLevel` mid-countdown -> plate off at once, gate shut.
- Falling off the plateau -> you land on R5 (30 drop, no fall damage).

## 12. Done checks

1. No builder warning for Level 9; `M18Check` row { 4, 5, 0, 1, 1, 4 }; 4 plates with HoldTime > 0.
2. `Shared.selfTest` / a GameServer test hook: the three HoldTime examples in 4.1.
3. Vault checks 3 and 4 of Level 8, at G = (392, 0, 215).
4. Each site alone opens only its gate (6 orders).
5. Every part named `Lava_*` is `Hazard` and `NightOnly`, and has a `DayOnly` `Crust_*` of the same x/z footprint 1.5 above it; no terrain voxel above y -50 inside the caldera box.
6. Site checks in section 6.
7. Full solo run under 22 minutes; one duo run.

## Change log

- 1 Dec 2026: written as a wireframe (no build).
- 2 Dec 2026: approved by the owner with every suggested answer of the wireframe page (layouts 8-A, 9-A, 10-A; mirrors and ember plates allowed; site C is ember; origins 5000, 5700, 6400): PLAN.md M54.
