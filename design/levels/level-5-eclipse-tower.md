# Level 5: Eclipse Tower

**Since 19 Nov 2026 (PLAN.md M18) this is Level 7**, the last level: folder `Level7`, `LevelIndex` 7, built around X = 3600, Star Shard `ShardId="L7"` (part `StarShard_L7`). The file name and the part names (`L5_...`) are kept, so the numbers below still read "Level 5"; positions are relative to the origin as before. Section 8: the shard also has a lens-wall way (PLAN.md Q19).

Follows PLAN.md section 6 (template) exactly. Constants come from PLAN.md section 3; rules from sections 2.7 (lantern), 2.8 (linked switching), 2.9 (auto-flip), 4.2 and 4.3. Words defined in PLAN.md (stud, world, tag, attribute, echo, signal, check, pedestal, jump-flip, pair) are used the same way here. New words: **phase** (which world the clock says it is: Day for 6 seconds, then Night for 6 seconds, forever); **window** (one 6-second phase); **rest pad** (a Both island with a pedestal where you can stand safely at any phase); **dash** (a run from one rest pad to the next that must fit inside one window).

**Level origin** = the floor top directly under the centre of the start pad `CP0_Pad` (PLAN.md 3.4). East = +X (the direction of travel), North = -Z, up = +Y. Positions are part centres relative to the origin. In the real map add `(2400, 0, 0)` because Level 5 is built around X = 2400 (PLAN.md 3.4). The tower is built as one long climb to the east that gains 79 studs of height with three ramps and two stone runs.

## 1. Summary

New idea: **the clock decides.** In the top section the world flips for everyone every 6 seconds on a giant visible clock, and nobody controls it. Location: the Eclipse Tower, a clockwork climb above the clouds. The lower floors recap the three earlier ideas in one short puzzle each (Beat 1 sentries and one-world hazards, Beat 2 the lantern relay, Beat 3 the Seesaw); Beat 4 introduces the clock with low risk; Beats 5 and 6 test it; the ending carries the lantern to the Eclipse Lamp and the sun rises. Surprise: the thing you used to do with a key is now done *for* you, and the skill becomes timing your run to the tick. Beats: 6 (Beats 1 to 3 are quick recaps of about 1.5 to 3 minutes each). Target first-time time: **solo 14 to 18 minutes, duo 10 to 14 minutes** (the Star Shard adds about 1 minute).

## 2. Teaches

- Recap: sentry beams exist in Day only, thorns in Night only; switch in a clear pocket: Beat 1 (Level 2).
- Recap: the lantern holder cannot switch; pedestals are the hand-off and checkpoint points; the free player or the echo holds a plate that opens a gate: Beat 2 (Level 3).
- Recap: the Seesaw with a lantern: the holder cannot press E, so solo jump-flip does it and in duo the other player presses E for both: Beat 3 (Level 4).
- The clock: read the giant clock, hear the tick 1 second before a flip, and know that the world is the same for both players: Beat 4.
- Wait on a rest pad, then dash while your world's path exists: Beat 4 (bridges), Beat 5 (stone runs), Beat 6 (sentries and thorns).
- Place the lantern on every rest pad to bank progress: Beats 4 to 6.
- Optional: ride a flip in mid-air to land on a Day-only perch: Star Shard (Beat 4 area).
- The ending: the holder touches the Eclipse Lamp and the sun rises: Beat 6.

## 3. Layout

```
 Top-down strip, not to scale. East = right (+X). North = up the page (-Z). Each row is one floor, reading left to right.
 B = Both worlds, D = Day only, N = Night only. ped = pedestal. ^ = ramp up (20 studs).

 FLOOR 1  Beat 1 (y 0):    [CP0]--S1(D beam)--[CP1 pocket P1]--=thorns(N)=--[P2]--S2(D beam)--^ ramp 1 -->
 FLOOR 2  Beat 2 (y 20):   [CP2][pedA]==StretchA(D)==[Island B: pedB, plate(D)]|gate(N)|==StretchB(N)==[Island C: pedC]
 FLOOR 3  Beat 3 (y 20):   Island C -- Linked zone: north lane N D N / south lane D N D -- [Island D: pedD] -- ^ ramp 2 -->
 FLOOR 4  Beat 4 (y 40):   [Dais K0: pedE]==Bridge(D)==[Dais K1: pedF]==Bridge(N)==[Dais K2: pedG]     (Gear Floor hazard y 32 below)
                                         \--(Perch D, north of K1: Star Shard)
 FLOOR 5  Beat 5 (y 43..59): [K2]-D-D-[Rest pad R1: pedH]-----N-----[Rest pad R2: pedI]      (Day run, then Night run)
 FLOOR 6  Beat 6 (y 59):   [R2]==Corridor C1: sentries (D)==[Q1: pedJ]==Corridor C2: thorns (N)==[Q2: pedK]-- ^ ramp 3 -->
 SUMMIT   (y 79):          Altar: PlateDawn, Eclipse Lamp (Exit, needs the lantern). SunDisc rises behind it.

 Zones:  Linked zone x 288..372 (Beat 3).   AutoFlip zone x 410..802 (Beats 4 to 6).   Outside both: Beats 1, 2, ramps, summit.
 The Great Clock hangs north of Beat 4 at (560, 95, -60); small clocks stand beside the rest pads.
```

Side view (heights are top surfaces):

```
 y 79                                                                                         Altar + Exit
 y 59                                                         R2 ===C1=== Q1 ===C2=== Q2 ===ramp 3===/
 y 54                                                  N1
 y 49                                    R1
 y 40                  K0 ==D== K1 ==N== K2 (S1 43, S2 46)
 y 32   Gear Floor under Beat 4 (hazard: a fall respawns you)
 y 20   F2: pedA..pedC   F3: seesaw   island D   ramp 2 ---/
 y  0   F1: sentries and thorns   ramp 1 ---/
 y -40  KillY
```

## 4. Parts list

All Level 5 parts live in `Workspace.Levels.Level5`. Folder attributes: `LevelIndex=5`, `Title="Eclipse Tower"`, `KillY=-40` (the lowest part top is Floor 1 at y 0, minus 40, PLAN.md 3.4).

Builder rules (same as Levels 2 and 4): plates are half-sunk (plate centre y = floor top); checkpoint pads are `CanCollide = false` with Orientation Y = -90 (face east); thorn fields are `CanCollide = false`; zone parts have Transparency 1 and `CanCollide = false`; lamps, clock parts and decor are `CanCollide = false` unless noted. **Lantern rule (PLAN.md 2.7): the plain checkpoints are `CP0`, `CP1` and `CP2`, and all three are before the first pedestal (`PED_A`).** Every pedestal and rest pad is `Both` (never world-tagged). Colours: Day-only parts `SolaraGold` (stones) or `SolaraTeal` (bridges), Night-only parts `LunaraIndigo` with `LunaraCyan` glow (stones) or `LunaraViolet` (walls, thorns), Both parts `SolaraCream`, clockwork brass `SolaraEmber`.

### 4.1 Floors 1 to 3 (Beats 1 to 3)

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| L5_G1_Floor | none | none | 120, 2, 12 | 50, -1, 0 | Both | x -10..110, top 0 |
| L5_G1_WallN / _S | none | none | 120, 18, 2 | 50, 9, -7 and 50, 9, 7 | Both | 18 tall: the highest ledge a Night jump reaches is 16 (17 fails), so 18 blocks (PLAN.md 3.1; holds for the locked standard avatar) |
| L5_G1_WallW | none | none | 2, 18, 12 | -11, 9, 0 | Both | closes the start |
| CP0_Pad | Checkpoint | Order=0, StartWorld="Day" | 8, 1, 8 | 0, 0.5, 0 | Both | `SpawnLocation` (Neutral = true) sits on it |
| CP1_Pad | Checkpoint | Order=1, StartWorld="Day" | 8, 1, 8 | 40, 0.5, 0 | Both | in pocket P1 (x 34..46) |
| L5_ThornField_G1 | Hazard, NightOnly | none | 20, 1, 12 | 58, 0.5, 0 | Night | x 48..68. 20 is the Night impossible gap (the longest Night jump is 17.6) |
| L5_Ramp1 | none | none | 12, 20, 40 | 130, 10, 0 | Both | a WedgePart, rotated about Y so the high end is east (PLAN.md 3.4, try Orientation Y = 90, verify V26): x 110..150, rises from y 0 to y 20 (about 27 degrees; verify in Studio it can be walked) |
| L5_F2_Landing | none | none | 30, 2, 12 | 165, 19, 0 | Both | x 150..180, top 20 |
| CP2_Pad | Checkpoint | Order=2, StartWorld="Day" | 8, 1, 8 | 158, 20.5, 0 | Both | top of ramp 1, before the first pedestal |
| PED_A | Pedestal | Order=3, StartWorld="Day" | 4, 4, 4 | 172, 22, 0 | Both | the lantern starts here (lowest pedestal Order) |
| L5_Lantern | Lantern | none | 2, 3, 2 | 172, 25.5, 0 | Both | a Model, one per lantern level |
| L5_F2_StretchA | DayOnly | none | 32, 2, 8 | 196, 19, 0 | Day | x 180..212, top 20 |
| L5_F2_IslandB | none | none | 24, 2, 24 | 224, 19, 0 | Both | x 212..236 |
| PED_B | Pedestal | Order=4, StartWorld="Day" | 4, 4, 4 | 230, 22, 0 | Both | x 228..232 |
| PlateRelay | Plate, DayOnly | Signal="L5_RelayGate" | 6, 1, 6 | 221, 20, 8 | Day | x 218..224, z 5..11; reachable on foot from `PED_B` in both worlds (the island floor is Both) |
| GateRelay | Mover, NightOnly | Signal="L5_RelayGate", MoveOffset=(0,-20,0), MoveTime=1.5, Latch=false | 4, 18, 32 | rest: 240, 29, 0 | Night | x 238..242, z -16..16, rests on Stretch B (bottom y 20); open: top y 18, below the floor. 32 wide so a Night jump cannot steer around it. 18 tall is the Night blocking height (highest ledge reached is 16) |
| L5_F2_StretchB | NightOnly | none | 32, 2, 8 | 252, 19, 0 | Night | x 236..268, top 20 |
| L5_F2_IslandC | none | none | 24, 2, 24 | 280, 19, 0 | Both | x 268..292 |
| PED_C | Pedestal | Order=5, StartWorld="Night" | 4, 4, 4 | 276, 22, 0 | Both | outside the Linked zone (zone starts at x 288) |
| L5_Zone_Linked | Zone | SwitchMode="Linked" | 84, 60, 100 | 330, 30, 0 | none | x 288..372, y 0..60, z -50..50 |
| L5_IslandD | none | none | 24, 2, 24 | 358, 19, 0 | Both | x 346..370, top 20 |
| PED_D | Pedestal | Order=6, StartWorld="Day" | 4, 4, 4 | 364, 22, 0 | Both | inside the Linked zone |
| L5_Ramp2 | none | none | 12, 20, 40 | 390, 30, 0 | Both | WedgePart, rotated about Y so the high end is east (as Ramp 1), x 370..410, rises from y 20 to y 40 |

Sentries (Beat 1). In this document S1, S2 (Beat 1) and S3, S4 (Beat 6) are short names for `L5_Sentry1` to `L5_Sentry4`. Each is a stone statue (always visible, size 3, 6, 3; walk-through: `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, PLAN.md Q16, so nobody can stand on one to climb a wall or to sit above a beam) plus a `Sweeper` model with an untagged `Pivot` (1, 1, 1, the PrimaryPart) and a `Beam` (tags `Hazard`, `DayOnly`; size 2, 2, 10; `CanCollide = false`). Tags go on the `Beam`, never on the whole model, so the statue stays visible at Night ("asleep"). At rest the beam points south (+Z). Same builder rules as Level 2.

| Sentry | Statue | Pivot | Beam centre at rest | SweepDegrees | SweepTime | Danger zone (x) |
|---|---|---|---|---|---|---|
| L5_Sentry1 (S1) | 24, 3, -4.5 | 24, 3, -3 | 24, 3, 2 | 120 | 8 | 15..33 |
| L5_Sentry2 (S2) | 90, 3, -4.5 | 90, 3, -3 | 90, 3, 2 | 120 | 6 | 81..99 |

Seesaw stones (Beat 3). Same two sizes as Level 4: **Night stone** 12 x 2 x 8 (`NightOnly`), **Day stone** 10 x 2 x 6 (`DayOnly`). North lane z = -9, south lane z = +9, tops at y 20 (centre y 19). Launch edge = Island C east edge x 292. Lanes are opposite at every step.

| Name | World | Centre (x, y, z) | x range | Gap before it |
|---|---|---|---|---|
| L5_Seesaw_L1 | Night | 304, 19, -9 | 298..310 | 6 (from Island C) |
| L5_Seesaw_L2 | Day | 319, 19, -9 | 314..324 | 4 |
| L5_Seesaw_L3 | Night | 336, 19, -9 | 330..342 | 6 |
| L5_Seesaw_R1 | Day | 301, 19, 9 | 296..306 | 4 (from Island C) |
| L5_Seesaw_R2 | Night | 318, 19, 9 | 312..324 | 6 |
| L5_Seesaw_R3 | Day | 334, 19, 9 | 329..339 | 5 |

Island D starts at x 346: gap 4 from `L5_Seesaw_L3` (Night stone, you jump to Day) and gap 7 from `L5_Seesaw_R3` (Day stone, you jump to Night; 7 is the most a Day-to-Night mid-air swap may be asked to cross, PLAN.md 3.1). Lamps: as in Level 4 section 4.3, one `Lamp_*` per stone (gold over a Day stone, cyan over a Night stone), 7 studs above the top, Both, `CanCollide = false`.

### 4.2 Top section (Beats 4 to 6)

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| L5_Zone_Auto | Zone | SwitchMode="AutoFlip" | 392, 76, 120 | 606, 62, 0 | none | x 410..802, y 24..100, z -60..60. Covers Beats 4 to 6 and the Gear Floor |
| L5_K0 | none | none | 40, 8, 24 | 430, 36, 0 | Both | clock hall dais, x 410..450, y 32..40, top 40. Ramp 2 meets its west face |
| L5_GearFloor | Hazard | none | 160, 2, 57 | 490, 31, -16.5 | Both | x 410..570, z -45..12, top 32. `CanCollide = false` (PLAN.md 3.4). A fall in Beat 4 touches it and respawns you at the newest placed pedestal. It is a hazard, not a floor, so nobody can walk under the bridges and skip them |
| L5_K1 | none | none | 24, 8, 24 | 494, 36, 0 | Both | x 482..506 |
| L5_K2 | none | none | 24, 8, 24 | 550, 36, 0 | Both | x 538..562 |
| L5_BridgeD | DayOnly | none | 32, 2, 8 | 466, 39, 0 | Day | x 450..482, top 40 |
| L5_BridgeN | NightOnly | none | 32, 2, 8 | 522, 39, 0 | Night | x 506..538, top 40 |
| PED_E | Pedestal | Order=7, StartWorld="Day" | 4, 4, 4 | 436, 42, 6 | Both | on K0 |
| PED_F | Pedestal | Order=8, StartWorld="Day" | 4, 4, 4 | 494, 42, 6 | Both | on K1 |
| PED_G | Pedestal | Order=9, StartWorld="Day" | 4, 4, 4 | 550, 42, 6 | Both | on K2 |
| L5_Perch | DayOnly | none | 12, 2, 12 | 494, 39, -29 | Day | x 488..500, z -35..-23, top 40. Gap from K1's north edge (z -12): **11**, the Day impossible gap (the longest Day jump is 8.8) |
| StarShard_L5 | StarShard, DayOnly | ShardId="L5" | 2, 2, 2 | 494, 42, -29 | Day | floats 1 stud above the Perch; `CanCollide = false` |
| L5_RunD1 | DayOnly | none | 10, 2, 8 | 571, 42, 0 | Day | Day run stone 1, x 566..576, top 43 |
| L5_RunD2 | DayOnly | none | 10, 2, 8 | 585, 45, 0 | Day | x 580..590, top 46 |
| L5_R1 | none | none | 24, 2, 24 | 606, 48, 0 | Both | rest pad 1, x 594..618, top 49 |
| PED_H | Pedestal | Order=10, StartWorld="Day" | 4, 4, 4 | 606, 51, 6 | Both | on R1 |
| L5_RunN1 | NightOnly | none | 12, 2, 8 | 634, 53, 0 | Night | Night run stone, x 628..640, top 54 |
| L5_R2 | none | none | 24, 2, 24 | 662, 58, 0 | Both | rest pad 2, x 650..674, top 59 |
| PED_I | Pedestal | Order=11, StartWorld="Day" | 4, 4, 4 | 662, 61, 6 | Both | on R2 |
| L5_C1_Floor | none | none | 48, 2, 8 | 698, 58, 0 | Both | corridor 1, x 674..722, top 59 |
| L5_Sentry3, L5_Sentry4 | Sweeper models | see the sentry table below | | statues at x 690 and 706 | Beam is Day | each is a statue (Both) plus a `Sweeper` model whose `Beam` is `DayOnly` |
| L5_Q1 | none | none | 16, 2, 16 | 730, 58, 0 | Both | rest pad, x 722..738 |
| PED_J | Pedestal | Order=12, StartWorld="Day" | 4, 4, 4 | 730, 61, 5 | Both | on Q1 |
| L5_C2_Floor | none | none | 48, 2, 8 | 762, 58, 0 | Both | corridor 2, x 738..786 |
| L5_ThornField_C2 | Hazard, NightOnly | none | 34, 1, 8 | 762, 59.5, 0 | Night | x 745..779 |
| L5_Q2 | none | none | 16, 2, 16 | 794, 58, 0 | Both | rest pad, x 786..802 |
| PED_K | Pedestal | Order=13, StartWorld="Day" | 4, 4, 4 | 794, 61, 5 | Both | on Q2 |
| L5_Ramp3 | none | none | 12, 20, 40 | 822, 69, 0 | Both | WedgePart, rotated about Y so the high end is east (as Ramp 1), x 802..842, rises from y 59 to y 79; outside the AutoFlip zone |
| L5_Altar | none | none | 24, 2, 24 | 854, 78, 0 | Both | x 842..866, top 79 |
| PlateDawn | Plate | Signal="L5_Dawn" | 6, 1, 6 | 850, 79, 0 | Both | x 847..853 |
| SunDisc | Mover | Signal="L5_Dawn", MoveOffset=(0,90,0), MoveTime=3, Latch=true | 60, 60, 60 (Ball) | rest: 960, 20, 0 | Both | `Neon`, `SolaraGold`; below the horizon at rest, 90 studs up when open. `CanCollide = false` |
| EclipseLamp | Exit | NeedsLantern=true | 2, 8, 8 | 862, 83, 0 | Both | a glowing ring doorway at the east edge of the Altar |

Sentries in Beat 6 (S3 and S4; same model layout as Beat 1; the corridor is only 8 wide so the statue stands outside the floor edge):

| Sentry | Statue | Pivot | Beam centre at rest | SweepDegrees | SweepTime | Danger zone (x) |
|---|---|---|---|---|---|---|
| L5_Sentry3 (S3) | 690, 62, -5.5 | 690, 62, -4 | 690, 62, 1 | 120 | 6 | 681..699 |
| L5_Sentry4 (S4) | 706, 62, -5.5 | 706, 62, -4 | 706, 62, 1 | 120 | 5 | 697..715 |

### 4.3 The clocks

| Name | Tags | Attributes | Size | Position | World | Notes |
|---|---|---|---|---|---|---|
| GreatClock_Dial | none | none | 48 across, 4 thick | 560, 95, -60 | Both | static, faces +Z (towards the path). Right half gold (Day), left half indigo (Night), twelve brass teeth. Never inside a jump path |
| GreatClock_Hand | FlipClock | none | hand 22 long | 560, 95, -58 | Both | a Model whose PrimaryPart `Pivot` is on the dial centre. Contains only the turning parts (hand, counterweight); the dial is a separate model |
| MiniClock_E, _F, _G, _H, _I, _Q1, _Q2 | FlipClock | none | 8 across | beside each rest pad's pedestal, 10 studs above the floor and 12 studs north | Both | small copies so the clock is readable from any pad on a phone screen |

Builder note for the hand: angle 0 means the hand points straight up; at `(t % 12) / 12 x 360` degrees the hand has turned clockwise as seen from in front of the dial. So the right half of the dial (0 to 180 degrees) is Day and the left half (180 to 360) is Night. `spinClocks` does this (PLAN.md 5.3, verify V27).

## 5. Signals

| Signal | Plates (with world) | Movers (with world, MoveOffset / TurnDegrees, Latch) | What it opens |
|---|---|---|---|
| `L5_RelayGate` | `PlateRelay` (Day) | `GateRelay` (Night), MoveOffset (0, -20, 0), TurnDegrees 0, MoveTime 1.5, Latch false | Lets the holder through at the start of Stretch B, only while someone or the echo stands on the plate |
| `L5_Dawn` | `PlateDawn` (Both) | `SunDisc` (Both), MoveOffset (0, 90, 0), TurnDegrees 0, MoveTime 3, Latch true | Raises the sun for the ending; latched so it stays up until the level resets |

Check: starting the server prints no builder warning for Level 5 (each Signal has one Plate and one Mover; `Order` values 0 to 13 are unique; no world-tagged `Pedestal`; no plain `Checkpoint` after `PED_A`; `KillY` present; one `Lantern`).

## 6. Beats

"E" = the switch key. "Holder" = the player carrying the lantern. "Free player" = the other player. All timing figures use WalkSpeed 16 and the jump numbers measured in Roblox Studio on 14 November 2026 (PLAN.md 3.1); the timing checks in section 12 confirm them in the built level.

**Clock rules used by Beats 4 to 6** (PLAN.md 2.9): phase is Day when `floor(serverTime / 6)` is even, Night when odd. A tick sounds 1.0 s before every flip. Everyone inside the AutoFlip zone is in the same world at the same time, so in this section the pair never has opposite worlds. If you are standing where the next world's solid part would be, your flip waits (flash) until you move.

**Dash budget table** (time to cross = length / 16; latest safe start = 6 - time - 0.5 s margin, counted from the moment the phase starts):

| Dash | Needs | Length (studs) | Time | Latest start after phase starts |
|---|---|---|---|---|
| Bridge (Beat 4) | Day for `L5_BridgeD`, Night for `L5_BridgeN` | 32 | 2.0 s | 3.5 s |
| Day run (Beat 5): K2 edge to R1 over 2 stones | Day | 32 plus 3 jumps | about 2.6 s | 2.9 s |
| Night run (Beat 5): R1 edge to R2 over 1 stone | Night | 32 plus 2 flights | about 2.5 s | 3.0 s |
| Sentry corridor C1 (Beat 6): danger x 681..715 | Night | 34 | 2.1 s | 3.4 s |
| Thorn corridor C2 (Beat 6): danger x 745..779 | Day | 34 | 2.1 s | 3.4 s |

### Beat 1: Sentry Gallery (recap of Level 2)

- **Goal:** pass a sentry in Night and a thorn field in Day, as in Level 2. No lantern yet, so this floor has ordinary checkpoints.
- **Solo solution:**
  1. Start at `CP0_Pad` in Day. Walk to x about 10 (before S1's danger zone 15..33). Press E: you are in Night; S1's beam is gone. The echo stands in Day at your feet (harmless).
  2. Walk through S1's zone in Night to pocket P1 (x 34..46) and touch `CP1_Pad`. Thorns are next and exist only in Night: press E: you are in Day.
  3. Walk across `L5_ThornField_G1` (x 48..68) in Day. In pocket P2 (x 70..79) press E: you are in Night.
  4. Walk through S2's zone (x 81..99) in Night and on up `L5_Ramp1`.
- **Duo solution:** each player does the same independently; there are no plates, so nothing depends on the partner. A player left in Day sees the partner walking through the beam as a blue outline. No echo.
- **Numbers used:** thorn field 20 long (the Night impossible gap is 20; the longest Night jump is 17.6) so it cannot be jumped in Night; walls 18 tall (the highest ledge a Night jump reaches is 16 and 17 fails, so 18 blocks; Day blocks at 11); pockets P1 and P2 are outside every danger zone (S1 ends x 33, thorns start x 48, thorns end x 68, S2 starts x 81) and each is 2 or more studs from the nearest hazard.
- **Reset path:** a beam or thorn hit sends you to `CP0_Pad` or `CP1_Pad` in Day after a 0.3 s fade. Cold start (no echo): yes; pockets are clear and E works.
  - Stuck or cheat: (a) Timing the beam in Day is allowed (skill route). (b) Pressing E inside the thorns in Day: you respawn at `CP1_Pad`. (c) Jumping the thorns in Night: 17.6 < 20, you land in them. (d) Pressing E twice quickly: the second press is ignored for 0.5 s.
  - Hint text: section 9, Orders 0 to 2.
- **Check:** 5 of 5 solo runs from `CP0_Pad` to the top of ramp 1 with exactly 3 E presses give 0 respawns; touching the beam in Night 5 times gives 0 respawns (PLAN.md 2.4 check).

### Beat 2: Relay Works (recap of Level 3)

- **Goal:** carry the lantern over a Day-only stretch, then open a Night-only gate by standing on a Day-only plate (the free player or the echo holds it), and carry the lantern through.
- **Solo solution:**
  1. From `CP2_Pad` press E to be in Day if you are in Night (you are, after Beat 1), then walk to `PED_A` and press F ("Take lantern"). You cannot press E while holding it (flash "Holding the lantern").
  2. Walk along `L5_F2_StretchA` (Day-only, x 180..212) to Island B. Press F on `PED_B` ("Place lantern"). `PED_B` is now your checkpoint.
  3. Walk to `PlateRelay` (x 218..224) and stand on it in Day. Press E: you are in Night and **the echo stands on the plate in Day**; the plate is pressed and `GateRelay` sinks (1.5 s).
  4. Walk back to `PED_B` (the island floor is Both), press F to take the lantern, and carry it through the open gate along `L5_F2_StretchB` (Night-only, x 236..268) to Island C. Press F on `PED_C`.
- **Duo solution:**
  1. A (holder) carries the lantern along Stretch A (Day) and places it on `PED_B`. B stands on `PlateRelay` in Day; the plate is pressed and the gate opens.
  2. A presses E (not holding): A is in Night. A takes the lantern and walks through the gate along Stretch B to `PED_C`, and places it.
  3. B waits on the plate until A is past x 245 (call "Wait!" if needed), then presses Reset: B arrives at `PED_C` (the new checkpoint) at once.
- **Numbers used:** Stretch A and Stretch B are 32 long (the impossible gap is 20 in Night and 11 in Day, so neither can be jumped in the wrong world); the gate is 18 tall (the highest ledge a Night jump reaches is 16, so 18 blocks) and 32 wide on a floor 8 wide, so there is no way over it, and a way around in the air (from Island B's corner at z 12 out past the gate end at z 16 and back onto Stretch B, about 5 + 6 + 12 = 23 studs of travel counting the body width) is longer than 20, the Night impossible gap; the plate is about 12 studs (centre to centre) from `PED_B`, reachable on foot in Day and in Night.
- **Reset path:** a fall on Stretch A or B sends the holder to the newest placed pedestal (`PED_A` or `PED_B`) and the lantern goes back to it. Pressing Reset does the same and removes the echo (the gate closes; go back to step 3). Cold start from `PED_B` (lantern on it, no echo, gate closed): yes (steps 3 and 4). Cold start from `PED_A`: yes.
  - Stuck or cheat: (a) Walking Stretch B in Day: it does not exist, you fall, lantern returns to `PED_B`. (b) Pressing E twice on the plate: the echo is replaced and the gate closes; step back onto the plate and press E again. (c) Standing in the gate's doorway when it closes: it pushes you (PLAN.md E16); stay out of x 238..242 until the plate is held. (d) The holder tries to cross before the gate opens: the wall is in the way.
  - Hint text: section 9, Orders 3 to 4.
- **Check:** solo: 3 of 3 runs from `PED_B` (cold start) to `PED_C` with 0 respawns; `PlateRelay.Pressed` is true while the echo stands on it and false within 0.2 s of Reset. Duo: B holds the plate, A crosses, `#workspace.Echoes:GetChildren() == 0`.

### Beat 3: Seesaw Gears (recap of Level 4, with the lantern)

- **Goal:** take the lantern across three alternating stones. The holder cannot press E, but jump-flip (solo) and the partner's key (duo) both still flip the holder (PLAN.md 2.7).
- **Solo solution:**
  1. At `PED_C` press F to take the lantern. Walk to Island C's east edge (x 292). You are in the Linked zone: E shows "Jump to switch".
  2. Look at the badge. If it says **Day**, you will be Night after the jump: jump toward the cyan lamp (`L5_Seesaw_L1`, north lane, gap 6). If it says Night, jump toward the gold lamp (`L5_Seesaw_R1`, south lane, gap 4).
  3. Jump toward the lamp whose colour is not the stone under you: L1, L2, L3 (north) or R1, R2, R3 (south), then Island D (gap 4 from L3, gap 7 from R3). Press F on `PED_D`.
  No echo is made (PLAN.md 2.8).
- **Duo solution:**
  1. A is the holder and takes the lantern at `PED_C`. When both are inside the zone they are paired and in opposite worlds. A presses E only to see "Holding the lantern"; only B's key counts.
  2. The Day player takes the north lane, the Night player the south lane (as in Level 4). On every hop both jump and **B presses E as soon as their feet leave the ground**. A is flipped by B's press (PLAN.md 2.8 example).
  3. Four hops (three stones and the island). A places the lantern on `PED_D`.
- **Numbers used:** the same stone sizes as Level 4. Day-landing gaps are 4 (5 for `L5_Seesaw_R3`) and Night-landing gaps are 6, all inside the safe gaps (6 Day, 12 Night) and inside the mid-air limits (7 Day to Night, 10 Night to Day). Windows: Day stone 4..14 (R3 5..15), Night stone 6..18. Solo: the jump-flip happens at take-off, so the flight is a full flight of the new world, Day 8.5 and Night 17.3 (PLAN.md 3.1). Duo: the swap comes 0.1 s to 0.35 s after take-off; computed from the measured jump, Day to Night travels about 8.7 to 13.6 and Night to Day about 10.2 to 13.1 (the Level 4 section 6 hop table; verify in the Seesaw ruler). Every flight is inside its window. The last hop from `L5_Seesaw_R3` to Island D is a Night flight over a gap of 7 (was 8): in duo it is a Day-to-Night swap, so 7 is the most it may ask, and the swap travels at least 8.7. Tops are all at y 20, so there is no rise.
- **Reset path:** a fall sends the holder to `PED_C`, the lantern goes back to it, and the free player goes to `PED_C` too (their checkpoint). Cold start from `PED_C` (StartWorld Night, lantern on it): yes. From `PED_D`: yes (the next beat starts with the ramp).
  - Stuck or cheat: (a) Pressing E while holding: refused. (b) Jumping toward a stone of your own world: it vanishes and you fall. (c) A duo player alone in the zone (partner still on Island C, outside it) is in jump-flip mode, so E shows "Jump to switch" until the partner enters. (d) Skipping stones: the longest flight is 17.6 and the stone after the next in a lane (or `L5_Seesaw_R2` from Island C) is 20 or more studs away, the Night impossible gap.
  - Hint text: section 9, Orders 5 to 6.
- **Check:** solo: 3 of 3 crossings from `PED_C` to `PED_D` holding the lantern with 0 respawns and exactly 4 jump-flips. Duo: A pressing E 3 times gives 3 "Holding the lantern" flashes and no change; B pressing E flips both.

### Beat 4: The Great Clock (the new idea, low risk)

- **Goal:** meet the clock. Two 32-stud bridges appear and disappear on the clock; cross each while it exists. Falling costs little: you drop 8 studs onto the Gear Floor hazard and respawn at the newest placed pedestal (about 1 s).
- **Solo solution:**
  1. At `PED_D` take the lantern (F) and walk `L5_Ramp2` up to the Clock Hall dais `L5_K0` (y 40). At x 410 you enter the AutoFlip zone: toast "The clock decides", and you are set to the current phase at once.
  2. Place the lantern on `PED_E` (do it: a fall returns the lantern to the newest placed pedestal). Look at the clock: the hand on the gold right half means Day.
  3. When the hand enters the gold half (Day), take the lantern and walk onto `L5_BridgeD` within 3.5 s of the Day starting. It exists only in Day. Cross it to K1 and place the lantern on `PED_F`.
  4. Wait for the hand to enter the blue left half (Night). Within 3.5 s of Night starting, cross `L5_BridgeN` to K2 and place the lantern on `PED_G`.
- **Duo solution:** both players are always in the same world here. Both cross together (or the free player crosses first and calls "Wait!" / "Switch!" to say it is safe). Only one needs to carry the lantern; hand-offs happen at the pedestals (any player within range can take it).
- **Numbers used:** bridges 32 long (2.0 s to walk); window 6 s; latest start 3.5 s (section 6 dash table). The tick sounds 1.0 s before each flip. The Gear Floor hazard is 8 below the bridges. The blocking test cannot refuse a flip on a bridge (nothing tall overlaps it).
- **Reset path:** a bridge vanishing under you drops you onto the `L5_GearFloor` hazard: you respawn at the newest placed pedestal and a held lantern goes back onto it (PLAN.md 2.7). Cold start from `PED_E`, `PED_F` or `PED_G`: yes (wait for the right phase, cross). Pressing Reset sends you to the newest placed pedestal.
  - Stuck or cheat: (a) Jumping the 32-stud gap: far above the Night impossible gap (20). (b) Dropping down to walk under the bridges: the Gear Floor is a hazard, so this respawns you; there is no stair and no floor under Beat 4. (c) Stepping onto a bridge in the last second: you fall at the flip and respawn at the pedestal; only time is lost.
  - Hint text: section 9, Orders 7 to 8.
- **Check:** 5 of 5 solo runs from `PED_E` to `PED_G` with the lantern, each started within 3.5 s of the right phase, give 0 respawns and the hand angle at each flip is within 3 degrees of a multiple of 180 (PLAN.md 2.9 check).

### Beat 5: Clockwork Climb (stone runs)

- **Goal:** two dashes that climb: a Day run over two Day-only stones to a rest pad, then a Night run over one Night-only stone to the next rest pad.
- **Solo solution:**
  1. At K2 press F on `PED_G` to place the lantern (banks progress). Wait for Day. In the last second before the Day starts, take the lantern (F).
  2. Within 2.9 s of Day starting, jump from K2's east edge (x 562) onto `L5_RunD1`, then `L5_RunD2`, then `L5_R1` (gaps 4, 4, 4; each stone 3 higher). Place the lantern on `PED_H`.
  3. Wait for Night. Within 3.0 s of Night starting, take the lantern, jump from R1's east edge (x 618) onto `L5_RunN1` (gap 10, up 5), then onto `L5_R2` (gap 10, up 5). Place the lantern on `PED_I`.
- **Duo solution:** both players run the same dash at the same moment (they share the world). The free player runs first to show the way, or the pair splits the pedestal work: one takes the lantern and runs, the other places nothing. If the holder falls, the lantern returns to the last pedestal and the free player can bring it back from there.
- **Numbers used:** Day-landing gap 4 (safe 6), climb 3 (limit 5), stone 10 deep so a Day flight of about 7.7 (a climb of 3) lands inside the window 4..14; Night-landing gap 10 (safe 12), climb 5 (limit 11), stone 12 deep: window 10..22, flight about 15.8 with a climb of 5. K2 to R1 and R1 to R2 are 32 studs from edge to edge: cannot be jumped in the wrong world (the impossible gap is 20 in Night and 11 in Day).
- **Reset path:** a fall goes to KillY (about 2 s), then to the newest placed pedestal with the lantern returned. Always place the lantern on each rest pad. Cold start from `PED_G`, `PED_H`, `PED_I`: yes (wait for the phase, dash).
  - Stuck or cheat: (a) Starting a run late: the stones vanish under you; you fall (reset costs about 8 s). (b) Standing on a stone when it vanishes: same. (c) The Night stone is invisible in Day, so from R1 in Day jumping east just falls. (d) Skipping the run: not possible (32 studs).
  - Hint text: section 9, Orders 9 to 10.
- **Check:** 5 of 5 Day runs started within 1.5 s of Day starting give 0 respawns; 5 of 5 Night runs started within 1.5 s of Night starting give 0 respawns; starting a Day run at 4.5 s after Day starts gives at least 3 respawns out of 5.

### Beat 6: The Last Minute (twist) and the Sunrise

- **Goal:** two corridors whose dangers swap on the clock: sentries (Day-only beams) and thorns (Night-only). Cross the sentry corridor in Night, the thorn corridor in Day, then carry the lantern up to the Eclipse Lamp.
- **Solo solution:**
  1. At `PED_I` (R2) place the lantern. Wait for Night. Up to 0.4 s before Night starts you may take the lantern and begin walking; you must not enter the danger zone (x 681) until Night. Within 3.4 s of Night starting, run through corridor C1 (x 674..722) past both sentries to rest pad Q1 (x 722..738). Place the lantern on `PED_J`.
  2. Wait for Day (the sentries wake up behind you, but Q1 is outside their zones). Take the lantern. Within 3.4 s of Day starting, run through corridor C2 (x 738..786), where the thorns do not exist in Day, to Q2 (x 786..802). Place the lantern on `PED_K`.
  3. Take the lantern and walk `L5_Ramp3` (outside the AutoFlip zone, so the world stops flipping) to the Altar. Step on `PlateDawn` (x 847..853): `SunDisc` rises over 3 s. Walk into `EclipseLamp` (x 862) holding the lantern: `completeLevel`.
- **Duo solution:**
  1. Both players cross C1 in the same Night window, one carrying the lantern. If the holder is too slow the free player calls "Wait!" and both stay on the pad.
  2. Both cross C2 in the next Day window. The free player can stand on the ramp end and call "Switch!" when the holder starts the run.
  3. Both walk up ramp 3. Either player may step on `PlateDawn`; only the holder's touch of `EclipseLamp` ends the run (a free player touching it sees "Bring the lantern"). Both are then moved on (the run ends; PLAN.md `completeLevel`).
- **Numbers used:** sentry danger union x 681..715 (34 studs, 2.1 s); thorn field x 745..779 (34 studs, 2.1 s; longer than the Night impossible gap 20, so it cannot be jumped when it exists); both corridors are Both floors 8 wide with walls of void on both sides; every rest pad edge is 7 studs clear of the nearest danger zone (R2 edge x 674 to the sentry zone at x 681; the sentry zone ends at x 715 and Q1 starts at x 722; Q1 ends at x 738 and the thorns start at x 745; the thorns end at x 779 and Q2 starts at x 786); latest start 3.4 s.
- **Reset path:** a beam or thorn hit returns the lantern to the newest placed pedestal and puts the player there (about 3 s). Pressing Reset does the same. Cold start from `PED_I`, `PED_J`, `PED_K`: yes (wait for the right phase, dash). A fall from ramp 3 goes to `PED_K`.
  - Stuck or cheat: (a) Standing in a danger zone at the flip: you are hit (the flip cannot be refused for hazards) and respawn at the pedestal. (b) Walking the sentry corridor in Day by timing the beam: allowed (skill route). (c) Placing nothing: the lantern returns to the last pedestal you used; the harm is time only. (d) A non-holder touching the lamp: "Bring the lantern", no effect. (e) `PlateDawn` pressed before the holder arrives: harmless, the sun rises and stays up.
  - Hint text: section 9, Orders 11 to 13.
- **Check:** 5 of 5 solo dashes through C1 started within 2 s of Night starting give 0 respawns; 5 of 5 through C2 started within 2 s of Day starting give 0 respawns; touching `EclipseLamp` while holding the lantern calls `completeLevel` once, `SunDisc` is at y 110 within 3.5 s of `PlateDawn` being pressed, and the Finish frame shows the run time.

## 7. Checkpoints

Respawn puts you 3 studs above the pad or pedestal top, facing east, in its `StartWorld`. Checkpoints `CP0` to `CP2` are plain pads. From `PED_A` on, **pedestals are the checkpoints**: a pedestal becomes your checkpoint (for both players) when the lantern is placed on it, and respawning there puts the lantern on that pedestal too (PLAN.md 2.7, 3.3, 4.2 E11). Inside the AutoFlip zone your world is set to the phase a moment after you arrive.

| Order | StartWorld | Position (pad or pedestal centre) | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 (`CP0_Pad`) | Day | 0, 0.5, 0 | yes: E before S1, pocket switches | CP1 |
| 1 (`CP1_Pad`) | Day | 40, 0.5, 0 | yes: thorns harmless in Day, switch at P2 | CP2 across ramp 1 |
| 2 (`CP2_Pad`) | Day | 158, 20.5, 0 | yes: take the lantern at `PED_A` | PED_A, then PED_B |
| 3 (`PED_A`) | Day | 172, 22, 0 | yes: carry over Stretch A (Day) | PED_B |
| 4 (`PED_B`) | Day | 230, 22, 0 | yes: plate, E, back, lantern through the gate (echo is made fresh) | PED_C |
| 5 (`PED_C`) | Night | 276, 22, 0 | yes: jump-flip across the stones | PED_D |
| 6 (`PED_D`) | Day | 364, 22, 0 | yes: ramp 2 to the Clock Hall | PED_E (cross happens at Beat 4) |
| 7 (`PED_E`) | Day | 436, 42, 6 | yes: wait for Day, cross the bridge | PED_F |
| 8 (`PED_F`) | Day | 494, 42, 6 | yes: wait for Night, cross the bridge | PED_G |
| 9 (`PED_G`) | Day | 550, 42, 6 | yes: Day run | PED_H |
| 10 (`PED_H`) | Day | 606, 51, 6 | yes: Night run | PED_I |
| 11 (`PED_I`) | Day | 662, 61, 6 | yes: Night dash through C1 | PED_J |
| 12 (`PED_J`) | Day | 730, 61, 5 | yes: Day dash through C2 | PED_K |
| 13 (`PED_K`) | Day | 794, 61, 5 | yes: ramp 3, plate, lamp | `EclipseLamp` |

Check: for each row, reset there with no echo, in solo, with the lantern on that pedestal, and reach the next row without help; 14 passes out of 14.

## 8. Star Shard

- **Part:** `StarShard_L5` (tags `StarShard`, `DayOnly`; `ShardId="L5"`) at (494, 42, -29) on `L5_Perch`, a Day-only stone 11 studs north of the K1 dais. It is counted only for a player in Day. Its gold lamp is visible in both worlds.
- **The tricky switch (ride the flip):** jump from Night into Day *in the air*, on the clock's flip. In Night the Perch does not exist; in Day it exists but is 11 studs away, which a Day jump (8.8 at most) cannot cross (the Day impossible gap is 11). Only a jump that starts in Night and is carried across the flip lands on it.
  1. Place the lantern on `PED_F` first (the lantern is not needed).
  2. Stand on K1's north edge (z about -11, x about 494) during a Night window and wait for the tick (1.0 s before the flip to Day).
  3. Jump north **0.1 to 0.8 s after the tick**, holding forward. You take off in Night (long flight), the clock turns you to Day in mid-air, and you land on the Perch. Touch the shard.
  4. The Perch vanishes at the next flip (Day to Night, up to 6 s later): you fall onto the Gear Floor hazard and respawn at `PED_F`. The shard is already saved.
- **Numbers (computed from PLAN.md 3.1, verify in Studio):** the Perch covers 11 to 23 studs from the edge. Travel for a jump started x seconds before the flip (Night then Day): 0.2 s about 11.5 (only just on the edge), 0.25 s about 12.1, 0.35 s about 13.2, 0.5 s about 14.5 (the measured Night-to-Day switch near the top of the jump is 14.67), 0.9 s about 17.1. So the window is x from about 0.25 s to 0.9 s before the flip, that is, from 0.1 s to 0.75 s after the tick; every landing in it is inside the Perch (11 to 23). The shard is optional, so the limits for steps a player must do do not apply; a swap near the top of the jump (about 14.5) is the middle of the window. A Day jump alone: 8.8 at most. A Night jump alone, with no flip before landing: lands in the void.
- **Duo:** both players share the world, so both can ride the same flip together; each collects their own shard.
- **Why it is optional:** it is a side stone off the route and nothing is behind it. A miss drops you onto the Gear Floor hazard and costs a respawn at `PED_F`.
- **Check:** a Day player touching `StarShard_L5` gets `"L5"` in `Shards` and hears `SfxShard`; a Night player cannot see or collect it; 10 attempts with the jump 0.1 to 0.75 s after the tick give at least 7 Perch landings; 10 attempts in the middle of a Day or Night window (no flip during the flight) give 0.

- **Lens-wall way (M18, PLAN.md Q19 answered 19 Nov 2026: portals work in the clock zone).**
  - **Parts:** `L5_PerchLens` (tag `PortalWall`, Both, 8 x 8 x 2 at (494, 44, -36), its south face at z -35 looks at K1) on the north edge of the Perch, header `L5_LensHeaderP` (8 x 10 x 2) at (494, 53, -36). `L5_DaisLens` (`PortalWall`, Both, 8 x 8 x 2 at (502, 44, -11), south face at z -10) on K1's north-east corner (x 498..506), header `L5_LensHeaderD` at (502, 53, -11). Both are 18 tall (top y 58), so neither is a step up to anything; the ride-the-flip take-off (x about 494) stays clear. Brass (Metal) like every lens panel.
  - **Way:** in a Day window, from K1 (x about 494) shoot `L5_PerchLens`: a Day portal (the Perch exists only in Day). Wait for the flip; in Night shoot `L5_DaisLens`. Walk north into the Night portal: you come out of the Perch portal in Day, 3.5 studs out (z about -31.5, on the Perch), and touch the shard.
  - **Rule (PLAN.md 2.14):** a portal trip in the clock zone sets attribute `FlipHeld` to the phase number (`floor(serverTime / FlipInterval)`); `tickAutoFlip` leaves that player alone until the phase number changes. So a Night-window trip keeps you in Day for the rest of that window; the flip to Day then agrees with you, and the Perch drops you at the flip after that (up to 12 s on the Perch).
  - **Check:** M18Check "Level7 lens walls" passes (2 `PortalWall` parts). By hand: the way above gives `"L7"` in `Shards`; standing on the Perch after the trip you stay in Day through the next flip to Day and fall at the flip to Night; the ride-the-flip way still works with the walls built.

## 9. NPC hints

NPCs are scenery models with a speech bubble (BillboardGui, visible within 20 studs, no script). Sunfolk are `DayOnly` (statues at Night); Moonfolk are `NightOnly`. In the AutoFlip zone only the NPC of the current phase is awake, which is part of the clock's feel. Maximum 80 characters per line. Position is the NPC's feet (x, y, z).

| Who | World | Position | Text |
|---|---|---|---|
| Pip (Sunfolk) | Day | 6, 0, 3 | The tower is tall! Sentries first. They only watch by day. |
| Luma (Moonfolk) | Night | 6, 0, -3 | Thorns grow by night. Cross them by day. |
| Pip (Sunfolk) | Day | 154, 20, 3 | Take the lantern with F. Keepers cannot switch while they hold it. |
| Luma (Moonfolk) | Night | 226, 20, -6 | Stand on the sun plate, press E, and the echo holds the gate. |
| Pip (Sunfolk) | Day | 216, 20, 6 | A friend can hold the plate instead of the echo! |
| Luma (Moonfolk) | Night | 286, 20, -6 | Jump to swap worlds. The lantern comes with you. |
| Pip (Sunfolk) | Day | 286, 20, 6 | The holder cannot press E. Their partner presses it for both! |
| Pip (Sunfolk) | Day | 414, 40, 3 | The great clock! Gold half is day, blue half is night. |
| Luma (Moonfolk) | Night | 414, 40, -3 | Listen for the tick. The world changes one second later. |
| Pip (Sunfolk) | Day | 444, 40, 3 | Bridges appear only when their world is awake. Wait for the hand. |
| Luma (Moonfolk) | Night | 492, 40, 9 | A golden perch hides north. Jump on the tick and ride the change! |
| Pip (Sunfolk) | Day | 604, 49, -4 | Run when the world changes. You have about three seconds. |
| Luma (Moonfolk) | Night | 660, 59, -4 | Rest on each pad. Put the lantern down and breathe. |
| Pip (Sunfolk) | Day | 728, 59, -4 | Sentries wake by day. Cross while they sleep. |
| Luma (Moonfolk) | Night | 736, 59, 4 | Thorns wake by night. Cross while they sleep. |
| Pip (Sunfolk) | Day | 846, 79, -6 | Almost there! Step on the golden plate, then touch the Eclipse Lamp. |

**Hint text for the free hint and the paid hint.** The hint shows the other world's parts for 10 s (PLAN.md `HintSeconds`); in the AutoFlip zone that is the world which is not currently awake. The text is shown with it and is chosen by the player's current checkpoint Order (stored word for word in `Shared.Hints`, PLAN 5.3). Duo uses the second column when `Mode` is `"Duo"`.

| Player's checkpoint Order | Hint text, solo (max 80 characters) | Hint text, duo (max 80 characters) |
|---|---|---|
| 0 | Sentries sleep at night; thorns only grow at night. Switch in the pockets. | Same rules as before. Each of you switches in the pockets. |
| 1 | Thorns are harmless by day. Cross them in the sun, pass sentries by moon. | Thorns are harmless by day. Switch before each hazard. |
| 2 | Take the lantern from the first pedestal with F. Day path first. | Take the lantern with F. The holder cannot press E. |
| 3 | Carry the lantern over the sun bridge to the next pedestal. | Carry the lantern over the sun bridge to the next pedestal. |
| 4 | Place the lantern, stand on the plate, press E, then walk back for it. | One of you stands on the plate. The other carries the lantern through. |
| 5 | Jump toward the lamp of the other colour. The lantern jumps with you. | The lantern holder cannot press E. The other player swaps you both. |
| 6 | Up the ramp is the great clock. It flips the world every 6 seconds. | Up the ramp is the great clock. It flips the world for both of you. |
| 7, 8 | Wait for the right half of the clock, then cross. Rest on each pedestal. | Wait for the right half of the clock, then cross together. |
| 9, 10 | Start the moment the world changes. Each run takes about 3 seconds. | Start the moment the world changes. Call "Wait!" if you are not ready. |
| 11, 12 | Run between pads. Sentries sleep at night; thorns sleep by day. | Run between pads together. Sentries sleep at night; thorns by day. |
| 13 | Carry the lantern up the ramp and touch the Eclipse Lamp. | The lantern holder touches the Eclipse Lamp. Step on the plate first. |

## 10. Art and audio notes

- **Mood:** grand and warm, a little ticking and tense but never scary. The player climbs a giant clockwork tower above a sea of clouds: brass gears the size of houses turn slowly behind the path, the Great Clock hangs on a tower wall, and the sky behind it is a half-eclipsed sun and moon, one on each side. The ending is relief: the sun comes up.
- **Landmarks:** the Great Clock (visible from the whole top section); gold-and-indigo split eclipse in the sky; each rest pad with a small brass clock; the Eclipse Lamp, a tall ring of dark metal that fills with gold light when the holder touches it.
- **Colours (PLAN.md 3.5 only):** Day-only parts `SolaraGold` and `SolaraTeal`, Night-only parts `LunaraIndigo` and `LunaraViolet` with `LunaraCyan` glow; rest pads and ramps `SolaraCream`; gear and clock brass `SolaraEmber`; clock dial right half `SolaraGold`, left half `LunaraIndigo`; hand `LunaraStar`; sentry beams `SolaraGold` (Neon); thorns `LunaraViolet` with `LunaraCyan` tips; sunrise disc `SolaraGold`.
- **Sounds (only those in PLAN.md 5.2):** `SfxTick` 1.0 s before every flip in the AutoFlip zone (the hand also glows); `SfxSwitchDay` / `SfxSwitchNight` on each flip (the clock's flips use the same chime, quietly); `SfxDenied` for "The clock decides" and "Holding the lantern"; `SfxPlate` for the relay plate and `PlateDawn`; `SfxCheckpoint` when a pedestal accepts the lantern; `SfxShard`; `SfxLevelDone` at the lamp. `MusicDay` / `MusicNight` keep crossfading with each flip (PLAN.md 2.12).
- **Sunrise:** `SunDisc` rises behind the Altar (3 s); on `RunFinished` the server has already set both players to Day (`finishRun`), the client runs `playSunrise` (ClockTime 5.5 to 14.5 over 4 s) and fades the Finish frame in (PLAN.md 5.3). `PlateDawn` and `SunDisc` are a bonus on top. The Finish frame shows the run time (`Shared.formatTime`) and "Ranked" or "Unranked".

## 11. Edge cases

| # | Situation | Result |
|---|---|---|
| L5-1 | Solo made an echo in Beat 2, then walks on | The echo stays where it stood (PLAN.md 2.5) and is replaced or removed at the next switch or Reset. No later plate exists that an echo could press except `PlateDawn` (Both); an echo (Day) standing on it would press it, which only raises the sun. |
| L5-2 | A second player joins while the solo player's echo holds `PlateRelay` | Echo removed (PLAN.md E5); the gate closes. If the holder is still in the doorway x 238..242, the gate pushes them (PLAN.md E16). The joiner spawns at the newest placed pedestal in its `StartWorld`. Toast "A Keeper joined! Echoes are off." |
| L5-3 | The partner holding `PlateRelay` leaves | The plate is released and the gate closes (PLAN.md E7). If the holder is past x 242 nothing happens; if not, the remaining player makes an echo to hold it again. |
| L5-4 | The lantern holder leaves the server | The lantern returns to `LastPedestal` within 1 s (PLAN.md E9). Pedestal checkpoints are unchanged. The remaining player continues solo. |
| L5-5 | The holder is hit by a beam or thorns, or falls | The lantern returns to `LastPedestal` and the holder respawns there (PLAN.md E10); toast "The lantern returned to its pedestal". The partner is not moved. |
| L5-6 | The free player presses Reset | Goes to the newest placed pedestal. If they were holding a plate the gate closes. Used on purpose in duo to catch up (Beat 2). |
| L5-7 | A duo player is in the AutoFlip zone before the other | The second to enter is set to the current phase at once (PLAN.md 2.9). Both are then always in the same world until one leaves the zone. |
| L5-8 | A flip would put a player inside a solid part of the next world | Nothing in the AutoFlip zone is tall enough to overlap a standing player (stones and bridges are 2 thick), so a flip is never refused on the route. If the Studio test shows otherwise, move the part (section 12 check). |
| L5-9 | Client and server clocks differ by up to 0.1 s (V9) | Flips appear within 0.25 s of the multiple of 6 s (PLAN.md 2.9 check); every dash keeps 0.5 s margin. |
| L5-10 | Duo, B stands on `PlateRelay` and presses E (outside any zone) | B leaves Day, so the Day-only plate is released and `GateRelay` closes. Call "Wait!" before pressing E while holding a plate for the partner. |
| L5-11 | A non-holder touches `EclipseLamp` | Toast "Bring the lantern"; nothing else. |
| L5-12 | Level Select picks Level 5 | `resetLevel(5)`: lantern to `PED_A`, `LastPedestal` reset, `GateRelay` closed, `SunDisc` back to rest, latches cleared; everyone at `CP0_Pad`. The run is unranked unless Level 1 was chosen (PLAN.md E14). |
| L5-13 | A Skip is bought on Level 5 | `finishRun()` shows the ending as "Skipped" (PLAN.md `skipLevel`); the run is unranked. |
| L5-14 | A joiner arrives while the pair is on ramp 3 or the Altar | The joiner spawns at `PED_K` (the newest placed pedestal) in the AutoFlip zone and is set to the current phase. |
| L5-15 | The holder leaves the AutoFlip zone down ramp 3 backwards | They are set to the world they had; nothing is forced. They can return to the zone and are flipped to the phase on entry. |

## 12. Done checks

1. Server start prints `[Shared] self-test ok` and no builder warning for Level 5 (section 5 check).
2. Clock: standing still in the AutoFlip zone on a Both pad for 60 s gives exactly 10 flips, each within 0.25 s of a multiple of 6 s of server time (PLAN.md 2.9 check); pressing E there shows "The clock decides" and changes nothing; `#workspace.Echoes:GetChildren() == 0` throughout.
3. Clock hand: at `serverTime % 12` equal to 0, 3, 6 and 9 the `GreatClock_Hand` angle is 0, 90, 180 and 270 degrees (within 3 degrees); the tick plays 1.0 s before each flip.
4. Beat 1: 5 of 5 solo runs from `CP0_Pad` to the top of ramp 1 with 3 E presses give 0 respawns; a Night player touching a beam 5 times is never respawned.
5. Beat 2 solo: the echo holds `PlateRelay` and `GateRelay` is open (y 9 within 1.7 s); Reset closes it; 3 of 3 cold-start runs from `PED_B` reach `PED_C`.
6. Beat 2 duo: B holds the plate, A crosses and places the lantern on `PED_C`; B's Reset puts B at `PED_C`.
7. Lantern: while holding the lantern 3 E presses give 3 "Holding the lantern" flashes and no change; hitting a hazard returns the lantern to `LastPedestal` within 1 s with `HoldingLantern` false (PLAN.md 2.7 check); both players placing in the same frame gives the lantern to one only.
8. Beat 3 solo: 3 of 3 crossings from `PED_C` to `PED_D` holding the lantern with exactly 4 jump-flips and 0 respawns. Beat 3 duo: the holder's E is refused, the partner's E flips both, 3 of 3 crossings.
9. Beat 4: 5 of 5 solo crossings of each bridge started within 3.5 s of the phase give 0 respawns; a bridge walked at 5.5 s after its phase starts drops the player onto the Gear Floor hazard, who respawns at the newest placed pedestal with the lantern back on it.
10. Beat 5: Day run and Night run 5 of 5 each, started within 1.5 s of the phase, 0 respawns.
11. Beat 6: dash through C1 in Night and C2 in Day, 5 of 5 each, 0 respawns; standing in the C1 danger zone when Day starts always respawns the player at the newest pedestal.
12. Blocking: during a full dash of Beats 4 to 6 no flip is ever refused (print refusals; expect 0).
13. Sunrise: touching `PlateDawn` raises `SunDisc` to y 110 within 3.5 s and it stays up after the player leaves; `completeLevel` is called once when the holder touches `EclipseLamp`; the Finish frame shows the run time and "Ranked" or "Unranked".
14. Shard: the ride-the-flip jump gives `"L5"` in `Shards`; rejoining shows `"L5"` and the shard is invisible to that player (PLAN.md 5.7 check).
15. Cold start: for each checkpoint in section 7, reset there in solo with the lantern on it and reach the next one; 14 of 14 pass.
16. Leave and join: lantern holder leaves, lantern returns within 1 s (E9); joiner into the AutoFlip zone is set to the phase at once.
17. **Full solo run:** from `CP0_Pad` to touching `EclipseLamp`, no Skip and no hint, in 18 minutes or less; the sunrise plays and the time shows.
18. **Full duo run:** two players from `CP0_Pad` to `EclipseLamp` in 14 minutes or less; the sunrise plays and the time shows "Unranked" if the mode changed during the run.

## Requests to the manager

None open. Resolved in PLAN.md: hint text by Order and `Mode` in `Shared.Hints` (5.3, 5.4); FlipClock turning in `spinClocks` (5.3, verify V27); sunrise by `finishRun` setting Day plus `playSunrise` (5.3); `LastPedestal` starts on `PED_A` and `CP2` covers the time before the first placement (2.7); leaving a Linked zone keeps your world, Reset is allowed at any time and is the duo catch-up (2.8, 4.2 E18); the echo stays when the lantern is taken or placed (2.5); only solid parts refuse a flip, hazards never do (2.9). The two sentries keep different `SweepTime` values (6 and 5); the Beat 6 check (5 of 5 dashes) decides, and if it fails set both to 6. Ramp slope is verify item V26.

## Change log, 14 November 2026 (measured jump numbers)

Numbers used: PLAN.md 3.1 as measured on 14 November 2026 (jump 7.27 Day, 14.65 Night; longest jump 8.8 and 17.6; impossible gap 11 and 20; highest ledge reached 9 and 16; blocking height 11 and 18; mid-air swap safe 7 Day to Night and 10 Night to Day). Nothing in this level sits in a grey zone (Day heights 6 to 10, Night 12 to 17, Day gaps 7 to 10, Night gaps 13 to 19).

| What | Old | New | Why |
|---|---|---|---|
| `L5_Seesaw_R3` centre, x range, gap before it (section 4.1 table) | 333, 328..338, gap 4 | 334, 329..339, gap 5 | The gap from R3 to Island D was 8. In duo the Day player crosses it with a Day-to-Night mid-air swap, and a level may only ask 7 of that. R3 moves 1 stud east so that gap is 7. Its gap from R2 becomes 5 (Day landing, safe 6, mid-air Night to Day limit 10). Island D, L3 and every other stone stay where they were. |
| Island D gap text under the Seesaw table (section 4.1) | gap 8 from R3 | gap 7 from R3 | Same change. The gap from L3 stays 4. |
| Beat 3 solution step 3 (section 6) | gap 8 from R3 | gap 7 from R3 | Same change. |
| Beat 3 "Numbers used" (section 6) | solo Day flight 8.15, Night flight 16.3; duo swap 7.3 to 13.3; last hop gap 8 | Day 8.5, Night 17.3; duo swap Day to Night about 9.5 to 14.4, Night to Day about 10.2 to 13.2; windows 4..14 (R3 5..15) and 6..18; last hop gap 7; all gaps checked against safe gaps and mid-air limits | Old numbers replaced by the measured ones. Swap ranges are computed from the measured jump (they match the measured 10.13 and 14.67), not measured directly. |
| Beat 3 stuck-or-cheat (d), skipping stones | longest flight 16.3, next stone 20 or more away | longest flight 17.6, next stone (and `L5_Seesaw_R2` from Island C) 20 or more away, the Night impossible gap | Measured longest Night jump is 17.6. Every skip distance rechecked: 20 (L1 to L3), 22 (L2 to D), 23 (R1 to R3, was 22), 22 (R2 to D), 20 (C to R2). |
| `L5_G1_WallN / _S` note (section 4.1) | "18 tall stops a Night jump (16 or more)" | 18 tall: highest Night ledge reached is 16 (17 fails), so 18 blocks | Wall stays 18; only the explanation changes. Holds for the locked standard avatar. |
| Beat 1 "Numbers used" (section 6) | thorn field above the Night impossible gap 19; walls "Night wall that stops you, 16" | thorn field is the Night impossible gap 20, longest Night jump 17.6; walls 18 block because 16 is the highest reached; Day blocks at 11 | Measured numbers. Thorn field was already 20 long, so no part changes. |
| `L5_ThornField_G1` note (section 4.1) | "20 is above the Night impossible gap (19)" | "20 is the Night impossible gap (the longest Night jump is 17.6)" | The Night impossible gap is now 20, so 20 is exactly enough. |
| Beat 1 stuck-or-cheat (c) | Night jump 16.3 < 20 | 17.6 < 20 | Measured Night jump. |
| Beat 2 "Numbers used", Stretches A and B (section 6) | gap above 19 in Night, above 11 in Day | impossible gap 20 in Night, 11 in Day (both are 32) | Night impossible gap is 20. |
| Beat 2 "Numbers used", the gate (section 6) | gate 18 tall, "Night wall that stops you is 16 or more"; way around longer than 19 | gate 18 tall because the highest Night ledge reached is 16; way around longer than 20 (the figure was corrected by the reviewer, see the last rows) | Measured numbers. Gate size and position unchanged. |
| `GateRelay` note (section 4.1) | no height reason | added: 18 tall is the Night blocking height (highest ledge reached is 16) | So the reason is stated where the part is. |
| Beat 4 stuck-or-cheat (a) | 32-stud gap far above the Night impossible gap (19) | far above the Night impossible gap (20) | Night impossible gap is 20. |
| Beat 5 "Numbers used" (section 6) | Day flight 7.05 (climb 3); Night flight about 14.5 (climb 5); 32 studs above 19 in Night and 11 in Day | Day flight about 7.7 (climb 3) inside window 4..14; Night flight about 15.8 (climb 5) inside window 10..22; 32 studs against 20 in Night and 11 in Day | Measured jump. Gaps 4 and 10 and climbs 3 and 5 are unchanged and still inside the safe gaps (6 and 12) and required climbs (5 and 11). |
| Beat 6 "Numbers used" (section 6) | thorn field longer than the Night impossible gap 19 | longer than 20 (it is 34) | Night impossible gap is 20. |
| `L5_Perch` note (section 4.2) | gap 11 | gap 11, the Day impossible gap (longest Day jump 8.8) | Day impossible gap is 11, so 11 is exactly enough. No size change. |
| Star Shard, tricky switch (section 8) | Day jump 8.15 cannot cross | Day jump 8.8 at most cannot cross (Day impossible gap 11) | Measured numbers. |
| Star Shard, numbers (section 8) | 0.2 s about 10.9 (just short), 0.35 s about 12.5, 0.5 s about 13.9, 0.9 s about 16.1; Day jump alone 8.15 | 0.2 s about 11.5, 0.25 s about 12.1, 0.35 s about 13.2, 0.5 s about 14.5, 0.9 s about 17.1; Day jump alone 8.8 at most. Window unchanged: 0.25 s to 0.9 s before the flip (0.1 s to 0.75 s after the tick) | Recomputed from the measured jump. Every landing in the window is inside the Perch (11 to 23). The shard is optional, so the limits for required steps do not apply. |
| Section 6 opening paragraph | timing from the "PLAN.md 3.1 flight formulas", verify until ruler course | timing from the numbers measured on 14 November 2026 | The ruler course has been done. |
| Beat 3 "Numbers used", duo swap travel (reviewer) | Day to Night about 9.5 to 14.4, Night to Day about 10.2 to 13.2; swap travels at least 9.5 | Day to Night about 8.7 to 13.6, Night to Day about 10.2 to 13.1, the Level 4 section 6 hop table; at least 8.7 | The uncorrected model gives 10.9 at the top of the jump against the measured 10.13, so Level 4 takes 0.8 off every Day to Night figure. Level 5 reuses Level 4's stones and ruler, so it uses the same figures. Still at least the gap of 7 and inside every window |
| Beat 2 "Numbers used", gate way around and plate distance (reviewer) | way around "about 12 + 4 + 12 = 28"; plate "9 studs from `PED_B`" | about 5 + 6 + 12 = 23 from Island B's corner (z 12); plate about 12 studs centre to centre from `PED_B` | Island B is 24 wide, so a jump can start at z 12, 4 from the gate end, not at Stretch B's edge (z 4). 23 is still above 20 and 17.6. `PlateRelay` (221, 8) and `PED_B` (230, 0) are 12 apart, not 9 |
| Sentry statues, section 4 (owner decision Q16, 15 November 2026) | solid statues, 6 tall | walk-through: `CanCollide = false`, `CanTouch = false`, `CanQuery = false` | Same rule as Level 2. Stops players standing on a statue to reach the Beat 1 walls or to sit above the beam in the Beat 6 corridor |
