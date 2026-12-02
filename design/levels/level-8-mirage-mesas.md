# Level 8: Mirage Mesas

Wireframe contract, written 1 Dec 2026 without Studio. Nothing is built. Follows PLAN.md section 6 and the open-island rules of 2.16; jump numbers are PLAN.md 3.1 (safe gap Day 6 / Night 12, impossible gap Day >= 11 / Night >= 20, ledge Day 5 / Night 11, wall that stops you Day >= 11 / Night >= 18). The page `levels-8-10-wireframes.html` draws this level; where they differ, this file wins.

**Level origin** (proposed, see "Origins" below): `(5000, 0, 0)`. East = +X, North = -Z, up = +Y. Positions are part centres relative to the origin. Folder `Workspace.Levels.Level8`: `LevelIndex=8`, `Title="Mirage Mesas"`, `KillY=-50`.

**Origins.** PLAN.md 3.4 puts level n at X = (n - 1) x 600, but Level 7 (the tower) really spans absolute x 3588 to 4659, so 4200 would overlap it. Proposed: Level 8 at 5000, Level 9 at 5700, Level 10 at 6400 (each island box x -40..440 keeps 220 or more studs of sea to the next, 2.16 asks 160).

## 1. Summary

New idea: **mirrors.** A beam that hits a mirror of its own world bounces off; a plate can turn a mirror. Location: a sandstone canyon by day, moonlit salt flats by night. Hub, three sites in any order (gold, teal, ember), exit vault. Target time: **solo 12 to 16 minutes, duo 9 to 12** (Level 7 is 14 to 18 but mostly recap; here every site is a new puzzle).

## 2. Teaches

- A mirror bounces a beam of its own world; a plate turns it 90 degrees: Hub (turn the night mirror with the echo).
- A portal pair changes a beam's world, then a mirror of the new world aims it: Site A.
- Two turning mirrors, one per side of a chasm, held by you and a cube; the echo cannot cross a portal: Site B.
- Mid-air switching onto a night islet, the echo holding the plate that turns a day mirror: Site C.

## 3. Layout

```
 Top-down, 1 char ~ 20 studs. North up. x -36..440, z -272..272.
 z-272 [ A: Heliograph (gold) ]        [ C: Mirage Stones (ember) ] TwC
       [ R6 x -36..120         ]  Islet [ R8 x 180..436           ]
 z-152 [  bridge  | stones     ]  N/D   [ bridge   | stones       ]
 z-120 [============ R5 plain x -36..316 ============]  stones/bridge  [ EXIT VAULT x 364..436 ]
       [                                           ]  ---------->   [ islet R9 x 356..440   ]
 z 40  [                                           ]  chasm 24 [ R7 B: Twin Turn x 340..436 ]
 z 140 [ butte |slot| butte ]  (buttes 40 high)
 z 184 [ HUB R1 x -36..60, CP0, night lamp, mirror, gate in the slot ]
 z 260
```

Ground rectangles (`ground(origin, x1, z1, x2, z2, top)`, top 0 unless given):

| Name | x | z | top | Notes |
|---|---|---|---|---|
| R1 hub | -36..60 | 184..260 | 0 | |
| R2 slot | 4..20 | 140..184 | 0 | the only way off the hub; `Gate_Hub` across it |
| R3 west butte | -36..4 | 140..184 | 40 | no jump reaches 40 |
| R4 east butte | 20..60 | 140..184 | 40 | |
| R5 plain | -36..316 | -120..140 | 0 | |
| R6 site A | -36..120 | -272..-152 | 0 | 32 of sea from the plain |
| R7 site B east | 340..436 | 40..200 | 0 | 24 chasm from the plain (impossible in both worlds) |
| R8 site C | 180..436 | -272..-150 | 0 | 30 of sea from the plain |
| R9 exit islet | 356..440 | -60..0 | 0 | 40 of sea from the plain |

`sculpt` style: `seed = 8`, `hill = 6`, `palette = CANYON` (new table like `FROST`: ground Sand, patchA Sandstone, patchB Salt, path Limestone, coast Sandstone, under Sandstone, bands {Sandstone, Rock}, beach {Sand, Rock}, lake Salt (a dry salt pan, walkable)), `lake = { V(150, 0, 20), 22 }`, `boulders = 20`, `paths` = hub slot to each pad and to the exit bridge. Butte tops (40) keep vertical sides: verify that the M24d cliff-top rounding (up to 8) leaves them at 32 or more.

## 4. Parts list

Builder helpers reused from `src/tools/BuildLevels.luau`: `levelFolder`, `part`, `pad`, `plate`, `cube`, `emitter`, `receiver`, `monolith` (with `lensTrim`), `face`, `sites` (towers and beacons), `ground`, `sculpt`, `dawnGate`. New: `mirror(folder, origin, name, base, facing, world, spec)` (section 4.1) and `vault(folder, origin, n, G, needsLantern)` (section 4.2, shared with Levels 9 and 10).

Colours: site A `GOLD`, site B `TEAL`, site C `EMBER` (no violet: owner rule, no purple on new things). Day lamps `EMBER`, Night lamps the existing Night lamp colour (Portals `LASER_COLOR`); no new purple part.

| Name | Tags | Attributes | Size | Position | World | Notes |
|---|---|---|---|---|---|---|
| CP0_Pad | Checkpoint | Order 0, StartWorld Day | 8,1,8 | 12, 0.5, 236 | Both | |
| Emitter_Hub | LaserEmitter, NightOnly | | `emitter` | base -24, 0, 208, facing +x | Night | beam along z 208, y 3.5 |
| Mirror_Hub | Mirror, Mover, NightOnly | Signal L8_HubTurn, TurnDegrees -90, MoveTime 1, Latch false | 8,8,1 | 44, 4, 208 | Night | rest facing (-1,0,1).Unit: beam goes south into the sea; turned facing (-1,0,-1).Unit: beam goes north |
| PlateTurn_Hub | Plate, DayOnly | Signal L8_HubTurn | `plate` | 0, 0, 220 | Day | |
| Receiver_Hub | LaserReceiver, NightOnly | Signal L8_Hub | `receiver` | base 44, 0, 188, facing +z | Night | |
| Gate_Hub | Mover | Signal L8_Hub, MoveOffset 0,-32,0, MoveTime 2, Latch true | 16,30,2 | 12, 15, 162 | Both | fills the slot x 4..20; buttes 40 each side |
| CP1_Pad | Checkpoint | Order 1, AnyOrder | 8,1,8 | 60, 0.5, -164 | Both | site A |
| CP2_Pad | Checkpoint | Order 2, AnyOrder | 8,1,8 | 296, 0.5, 120 | Both | site B (on the plain) |
| CP3_Pad | Checkpoint | Order 3, AnyOrder | 8,1,8 | 240, 0.5, -164 | Both | site C |
| Tower_A/B/C, TowerCap_, Beacon_ | (`sites`) | Signal L8_Seal<X> | | A -20,0,-256; B 420,0,56; C 420,0,-256 | Both | caps GOLD, TEAL, EMBER |
| Bridge_A | DayOnly | | 8,2,32 | 20, -1, -136 | Day | WoodPlanks; plain to R6 |
| StoneA1 / StoneA2 | NightOnly | | 8,2,8 | 100,-1,-130 / 100,-1,-142 | Night | Basalt; gaps 6, 4, 6 |
| Bridge_C | DayOnly | | 8,2,30 | 240, -1, -135 | Day | plain to R8 |
| StoneC1 / StoneC2 | NightOnly | | 8,2,8 | 300,-1,-129 / 300,-1,-141 | Night | gaps 5, 4, 5 |
| Bridge_Exit | DayOnly | | 40,2,8 | 336, -1, -30 | Day | plain (x 316) to islet (x 356) |
| ExitStone1 / 2 | NightOnly | | 8,2,8 | 328,-1,-30 / 344,-1,-30 | Night | gaps 8, 8, 8 |
| **Site A, Heliograph** | | | | | | |
| Emitter_A | LaserEmitter, DayOnly | | `emitter` | base 0, 0, -200, facing +x | Day | |
| A_Catch | PortalWall (`monolith`) | | | base 40, 0, -200, facing -x | Both | the day beam hits its panel |
| A_Throw | PortalWall (`monolith`) | | | base 60, 0, -240, facing +x | Both | a beam out of it runs east along z -240 |
| Mirror_A | Mirror, NightOnly | | 8,8,1 | 104, 4, -240 | Night | fixed, facing (-1,0,-1).Unit: east in, north out |
| Receiver_A | LaserReceiver, NightOnly | Signal L8_SealA | `receiver` | base 104, 0, -264, facing +z | Night | |
| **Site B, Twin Turn** | | | | | | |
| Emitter_B | LaserEmitter, DayOnly | | `emitter` | base 260, 0, 130, facing -z | Day | beam north along x 260 |
| Mirror_B1 | Mirror, Mover, DayOnly | Signal L8_TurnB1, TurnDegrees 90, Latch false | 8,8,1 | 260, 4, 80 | Day | rest facing (-1,0,1): west; turned (1,0,1): east across the chasm |
| PlateB1 | Plate, DayOnly | Signal L8_TurnB1 | `plate` | 284, 0, 100 | Day | plain side |
| Mirror_B2 | Mirror, Mover, DayOnly | Signal L8_TurnB2, TurnDegrees 90, Latch false | 8,8,1 | 380, 4, 80 | Day | rest facing (-1,0,-1): north to the sea; turned (-1,0,1): south |
| PlateB2 | Plate, NightOnly | Signal L8_TurnB2 | `plate` | 404, 0, 112 | Night | east side |
| Receiver_B | LaserReceiver, DayOnly | Signal L8_SealB | `receiver` | base 380, 0, 150, facing -z | Day | |
| B_West | PortalWall (`monolith`) | | | base 304, 0, 110, facing +x | Both | across the chasm from B_East |
| B_East | PortalWall (`monolith`) | | | base 352, 0, 110, facing -x | Both | |
| Cube_B | Cube, DayOnly | | 3,3,3 | 290, 1.5, 128 | Day | the only cube in Level 8 |
| **Site C, Mirage Stones** | | | | | | |
| Emitter_C | LaserEmitter, NightOnly | | `emitter` | base 200, 0, -190, facing +x | Night | |
| C_Catch | PortalWall (`monolith`) | | | base 240, 0, -190, facing -x | Both | |
| C_Throw | PortalWall (`monolith`) | | | base 260, 0, -220, facing +x | Both | |
| Mirror_C | Mirror, Mover, DayOnly | Signal L8_TurnC, TurnDegrees -90, Latch false | 8,8,1 | 320, 4, -220 | Day | rest facing (-1,0,1): south; turned (-1,0,-1): north |
| Receiver_C | LaserReceiver, DayOnly | Signal L8_SealC | `receiver` | base 320, 0, -262, facing +z | Day | |
| Raft_C | DayOnly | | 8,2,8 | 170, -1, -230 | Day | WoodPlanks; 6 from R8's west shore (x 180) |
| Islet_C | NightOnly | | 12,2,12 | 154, -1, -230 | Night | Basalt, x 148..160; 6 from the raft; 28 from R6 (x 120) |
| PlateTurn_C | Plate, NightOnly | Signal L8_TurnC | `plate` | 154, 0, -230 | Night | |
| **Star Shard** | | | | | | |
| ShardMesa | | | 16,30,16 | 150, 15, 60 | Both | Sandstone; top 30 |
| Shard_High / Shard_Low | PortalWall (`monolith`) | | | base 156,30,60 / 110,0,60, facing -x | Both | as `island()` on Level 5 |
| StarShard_L8 | StarShard | ShardId "L8" | 2,2,2 | 146, 32, 60 | Both | |
| **Exit** | | | | | | |
| Vault (all parts) | see 4.2 | | | G = 392, 0, -30 | Both | |

Counts for `M18Check`: checkpoints 4, signals 8 (L8_Hub, L8_HubTurn, L8_SealA/B/C, L8_TurnB1, L8_TurnB2, L8_TurnC), cubes 1, emitters 4, receivers 4, PortalWalls 8, mirrors 5.

### 4.1 New mechanic: the Mirror (the only new code in Level 8)

- Tag `Mirror` on a Part (8 x 8 x 1), `DayOnly` or `NightOnly` required (an untagged mirror is a builder error, like a cube). Not a PortalWall. Solid for players like any wall.
- In `Portals.tickLasers`: a beam of the mirror's world that hits its **front** face (the LookVector side) continues from the hit point in `Shared.reflect(d, n) = d - 2 * d:Dot(n) * n`, n = the mirror's LookVector. Hitting the back or an edge stops the beam. A beam of the other world passes through (2.14: other-world parts are not there). At most 4 portals and 4 mirrors per beam (8 bounces).
- A mirror may also be a `Mover` with `TurnDegrees` (existing attribute): the plate that holds its Signal turns it. The beam follows the mirror's current CFrame every `LaserHz` tick.
- `BuildLevels.mirror(folder, origin, name, base, facing, world, spec)`: a Glass part 8 x 8 x 1, Reflectance 0.6, centre `base + (0, 4, 0)`, face `facing`, a Metal frame like `lensTrim` (gold in Day, pewter in Night); `spec` adds Mover attributes.
- Examples: `Shared.reflect((1,0,0), (-1,0,-1).Unit) = (0,0,-1)`; `Shared.reflect((0,0,-1), (1,0,1).Unit) = (1,0,0)`; `Shared.reflect((1,0,0), (-1,0,1).Unit) = (0,0,1)`. A Night beam on a Day mirror: passes straight on.
- Turn sign, from `GameServer` (the Mover goal is `CFrame.Angles(0, rad(TurnDegrees), 0) * start.Rotation`): +90 turns a facing (x, 0, z) into (z, 0, -x), so (-1,0,1) -> (1,0,1) and (-1,0,-1) -> (-1,0,1); -90 turns (-1,0,1) -> (-1,0,-1). The hub and site C mirrors use -90, site B's use +90.

### 4.2 The exit vault (Levels 8, 9 and 10; replaces the open exit bridge)

The Level 5 report (the exit reached before every seal was lit) is not written down in PLAN.md, so the vault closes every way in at once: walking or jumping round the gates, a night jump or mid-air switch over them, a portal (or a fast fall into one, which flings you out of its partner), a cube to stand on, a fall from a hill, and a world switch through a one-world wall. Anchor `G`; all parts untagged (Both worlds, so no switch walks through them), CanCollide true, Slate (Level 9 Basalt, Level 10 Granite), none a PortalWall.

| Name | Size | Position (relative to G) | Notes |
|---|---|---|---|
| Vault_Floor | 48, 4, 36 | 20, -2, 0 | x -4..44, top y 0 |
| Vault_E | 4, 28, 36 | 42, 14, 0 | |
| Vault_N / Vault_S | 48, 28, 4 | 20, 14, -16 / 20, 14, 16 | |
| Vault_WN / Vault_WS | 4, 28, 14 | -2, 14, -11 / -2, 14, 11 | doorway z -4..4 between them |
| Vault_WTop | 4, 18, 8 | -2, 19, 0 | over the doorway (y 10..28) |
| Vault_Roof | 48, 2, 36 | 20, 29, 0 | Glass, Transparency 0.4, still solid: the Dawn Gate's sky beam shows through |
| Pass_Floor | 24, 2, 8 | -16, -1, 0 | x -28..-4 |
| Pass_N / Pass_S | 24, 14, 4 | -16, 7, -6 / -16, 7, 6 | |
| Pass_Roof | 24, 4, 16 | -16, 12, 0 | y 10..14: the passage is 8 wide, 10 high |
| SealGate_A / _B / _C | 2, 10, 8 | -22, 5, 0 / -16, 5, 0 / -10, 5, 0 | Mover, Signal L<n>_Seal<X>, MoveOffset 0,-12,0, MoveTime 2, Latch true. Each fills the passage (8 x 10) exactly |
| ExitPortal | 2, 8, 8 | 30, 4, 0 | Exit; `dawnGate` builds round it facing -x (no rotation) |

Interior x 0..40, y 0..28, z -14..14. Nothing inside but the Dawn Gate: no PortalWall, Checkpoint, Pedestal, Cube or Plate (Level 10's last pedestal stands outside the passage). `Beacon_<X>` stay on the towers. The old `Bridge_Exit` gates on the water are not built for Levels 8 to 10.

Why no shortcut: the only opening is the passage, 8 by 10, and three Both-world gates fill it. Walls 28 tall (Night reach 16), a solid roof, a 4-thick floor. A portal only opens on a PortalWall and you leave it 3 studs in front of the panel, so with no panel inside, no portal trip ends inside, however fast you fall into it. A switch never helps: the walls exist in both worlds.

## 5. Signals

| Signal | Pressers (world) | Movers (world, offset, latch) | Opens |
|---|---|---|---|
| L8_HubTurn | PlateTurn_Hub (Day) | Mirror_Hub (Night, turn -90, no latch) | aims the night beam at Receiver_Hub |
| L8_Hub | Receiver_Hub (Night) | Gate_Hub (Both, 0,-32,0, latch) | the slot off the hub |
| L8_TurnB1 | PlateB1 (Day) | Mirror_B1 (Day, turn 90) | sends the day beam east |
| L8_TurnB2 | PlateB2 (Night) | Mirror_B2 (Day, turn 90) | sends it south to Receiver_B |
| L8_TurnC | PlateTurn_C (Night) | Mirror_C (Day, turn -90) | sends the beam north to Receiver_C |
| L8_SealA | Receiver_A (Night) | Beacon_A, SealGate_A (latch) | |
| L8_SealB | Receiver_B (Day) | Beacon_B, SealGate_B (latch) | |
| L8_SealC | Receiver_C (Day) | Beacon_C, SealGate_C (latch) | |

## 6. Beats

### Beat 0 (hub): Turn the mirror
- **Goal:** open `Gate_Hub`. The night lamp hits `Mirror_Hub`, which throws the beam south into the sea.
- **Solo:** stand on `PlateTurn_Hub` in Day, press E. The echo holds the plate in Day, the night mirror turns, the night beam goes north into `Receiver_Hub`; the gate sinks and latches. Walk through the slot.
- **Duo:** one stands on the plate; the other is in Night (either can watch it).
- **Numbers:** slot 16 wide between 40-high buttes; gate 30 tall (Night reach 16). Plate to slot 58.
- **Shortcut audit:** the hub's other shores face open sea (60+ to other land), no PortalWall on the hub, gate fills the slot wall to wall.
- **Check:** with nobody on the plate, a Night ray from `Emitter_Hub` reflected by `Mirror_Hub` ends in the sea; with the plate held 2 s, `Receiver_Hub.Lit` and `Gate_Hub` 30 or more below its built y, and still there 10 s after the plate is left.

### Site A (gold): Heliograph
- **Goal:** light `Receiver_A` (Night) with the day lamp.
- **Solve:** in Day, Day portal on `A_Catch` (where the day beam lands). Press E, Night portal on `A_Throw`. The beam enters the Day portal and comes out of `A_Throw` in Night, east along z -240, hits the night `Mirror_A` and turns north into `Receiver_A`. Seal A latches.
- **Duo:** the same, or each player shoots one portal (a pair is per player, so one player shoots both).
- **Numbers:** none to jump; the beam runs at y 3.5, A_Throw's panel spans z -244..-236.
- **Shortcut audit:** the day beam passes through `Mirror_A` (other world); `Receiver_A` is Night and only a Night beam lights it; Level 8's only Night lamps are `Emitter_Hub` (enclosed by the hub, no panel there) and `Emitter_C` (its beam stops on `C_Catch` 150+ away). Swapping the portals (Night on A_Catch) does nothing: the day beam is not a Night beam.
- **Check:** no portals -> the Day beam ends on `Panel_A_Catch`; `ShootPortal` Day at A_Catch then Night at A_Throw -> within 1 s `Receiver_A.Lit` and toast `sealText("A","A")`.

### Site B (teal): Twin Turn
- **Goal:** both mirrors turned at the same moment: `PlateB1` (Day, plain) and `PlateB2` (Night, across the 24 chasm).
- **Solve (solo):** pick up the day cube `Cube_B`. Day portal on `B_West`, Night portal on `B_East` (press E between shots). Carry the cube into the Day portal: you and the cube come out on the east side in Night. Put the cube on `PlateB2`. Walk into the Night portal (`B_East`): back west, in Day. Stand on `PlateB1`. The beam goes north, east across the chasm, south into `Receiver_B`; seal B latches.
- **Why not the echo:** a portal trip always lands you in the echo's world and removes it (Level 6 rule). Only the cube can hold a plate across the chasm.
- **Duo:** one on each plate (the cube is optional).
- **Numbers:** chasm 24 (impossible: Night >= 20).
- **Shortcut audit:** `Receiver_B` faces -z; the only Day beam that reaches it is the one from `Mirror_B2` (no PortalWall faces it: `B_East` faces -x at z 110, the receiver is at z 150). Both mirrors are Movers without a latch, so the seal latches only while both plates are held.
- **Check:** PlateB1 alone -> beam ends north of R7 in the sea, receiver dark; PlateB2 alone -> beam goes west; cube on PlateB2 and a player on PlateB1 -> `Receiver_B.Lit` within 1 s.

### Site C (ember): Mirage Stones
- **Goal:** light `Receiver_C` (Day) from the night lamp, with `Mirror_C` turned by a Night plate on a Night islet.
- **Solve:** Night portal on `C_Catch`, Day portal on `C_Throw`: the beam comes out in Day heading east and hits `Mirror_C`, which still throws it south. Go to R8's west shore. In Day jump onto `Raft_C` (gap 6). Jump toward the islet, press E in the air (Day to Night mid-air, safe 7, gap 6), land on `Islet_C` and stand on `PlateTurn_C`. Jump back toward the raft and press E in the air: the echo stays on the plate in Night (your last ground), you land on the raft in Day. The mirror turns, the beam goes north into `Receiver_C`; seal C latches.
- **Duo:** one holds the plate at night; the other sets the pair.
- **Numbers:** shore to raft 6 (Day safe 6), raft to islet 6 (mid-air Day to Night safe 7, Night safe 12), islet to R6 28 (impossible).
- **Shortcut audit:** the islet exists only at Night and is the only place the plate is; the receiver is Day and lit only by a Day beam turned north by `Mirror_C`; `Emitter_A` (Day) stops on `A_Catch` 200 away.
- **Check:** pair set, nobody on the plate -> receiver dark; echo on `PlateTurn_C` -> `Receiver_C.Lit` within 1 s and stays lit while the echo stands.

### Exit
- All three seals latched -> the three gates are 12 below the passage floor; walk through the passage into the Dawn Gate.
- **Check:** see section 12, items 3 and 4.

## 7. Checkpoints

| Order | StartWorld | Position | Cold-start solo | Next reachable |
|---|---|---|---|---|
| 0 | Day | 12, 0.5, 236 | yes | yes (hub mirror) |
| 1 (AnyOrder) | Day | 60, 0.5, -164 | yes | yes |
| 2 (AnyOrder) | Day | 296, 0.5, 120 | yes (cube goes home on reset) | yes |
| 3 (AnyOrder) | Day | 240, 0.5, -164 | yes | yes |

## 8. Star Shard

`StarShard_L8` on `ShardMesa` (30 high): portal from `Shard_Low` to `Shard_High` as on Level 5. Optional, off the paths.

## 9. Hints (`Shared.Hints[8]`, each at most 160 characters)

| Order | Solo | Duo (if different) |
|---|---|---|
| 0 | Stand on the sun plate and press E: your echo turns the night mirror. The night beam lights the receiver and the canyon gate opens. | One of you stands on the sun plate. The night mirror turns, the beam lights the receiver and the canyon gate opens. |
| 1 | Gold tower: Day portal where the sun lamp hits, Night portal on the wall facing the moon mirror. The beam crosses into night and bounces onto the receiver. | |
| 2 | Teal tower: carry the sun cube (F) into your Day portal: it comes out a moon cube. Set it on the far plate, portal back, stand on the sun plate. | Teal tower: one of you on each plate, one each side of the gap. Both mirrors turn and the beam reaches the receiver. |
| 3 | Ember tower: portal the night beam into day. Hop the sun raft, press E mid-air onto the moon islet, step on its plate, then jump back and press E. | Ember tower: portal the night beam into day. One of you hops to the moon islet and stands on its plate. |

`Shared.sealText` (M40) names site C "violet"; Levels 8 to 10 call it "ember". Needed: a per-level colour name for C (`SEAL[8..10].C = "Ember"`), plus a `selfTest` assert `sealText("C","C")` on level 8 = "Ember seal lit! 1 of 3. ...".

## 10. Art and audio

Day: warm canyon, Sand and Sandstone, terracotta buttes, dry shrubs and cacti-like mesh bushes. Night: the same ground under moonlight reads as salt flats; mirrors glint cyan. Landmarks: the three towers and the two buttes framing the hub slot. Mirror frames gold (Day) or pewter (Night). No purple, no violet.

## 11. Edge cases

- A cube left on PlateB2 and the level reset -> cube home, mirror back at rest.
- A mirror turning while a beam crosses it -> the next laser tick redraws the beam; no flicker rule needed.
- A player standing in front of a mirror -> beams do not stop on players (2.14), so nothing changes.
- The echo on PlateTurn_C, then the player switches again anywhere -> the echo goes, the mirror turns back; the seal is already latched.

## 12. Done checks (an `M44Check`-style script can assert each)

1. Server start prints no builder warning for Level 8; `M18Check` row { 4 checkpoints, 8 signals, 1 cube, 4 emitters, 4 receivers, 8 PortalWalls } and 5 `Mirror` parts, each `DayOnly` or `NightOnly`.
2. `Shared.selfTest`: the three `Shared.reflect` examples in 4.1.
3. Vault sealed: with no seal lit, 26 rays (the 6 axes and 20 diagonals) of length 200 from `G + (30, 4, 0)` each hit a part named `Vault_*`, `Pass_*` or `SealGate_*` first; no part tagged PortalWall, Checkpoint, Pedestal, Cube or Plate has its centre inside x G-28..G+44, z G-18..G+18; every vault part and gate is untagged and CanCollide.
4. Exit stays shut until all sites: solve A and B only -> a ray from `G + (-34, 4, 0)` to `G + (30, 4, 0)` hits `SealGate_C`; solve C -> within 3 s every `SealGate_` is 10 or more below its built y and the ray hits nothing before the ExitPortal.
5. Each site solved alone opens only its own gate (A -> `SealGate_A` down, B and C up), in each of the 6 orders.
6. The hub: `Gate_Hub` is the only solid thing between R1 and R2 (a 16-wide ray grid across the slot at y 1..29 hits it), and R3 and R4 tops are 32 or more high on every 4-stud column within 4 of the slot.
7. Site checks in section 6 pass.
8. One full solo run by hand in under 18 minutes; one duo run.

## Change log

- 1 Dec 2026: written as a wireframe (no build), with the wireframe page `levels-8-10-wireframes.html`.
- 2 Dec 2026: approved by the owner with every suggested answer of the wireframe page (layouts 8-A, 9-A, 10-A; mirrors and ember plates allowed; site C is ember; origins 5000, 5700, 6400): PLAN.md M54.
