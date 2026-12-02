# Level 10: Dawnspire

Wireframe contract, written 1 Dec 2026 without Studio. Nothing is built. Same conventions as `level-8-mirage-mesas.md`. The exit vault is Level 8's section 4.2 at `G = (392, 0, -30)`, Granite, with `ExitPortal` `NeedsLantern = true`.

**Level origin:** `(6400, 0, 0)`. Folder `Workspace.Levels.Level10`: `LevelIndex=10`, `Title="Dawnspire"`, `KillY=-50`.

## 1. Summary

New idea: **none; the finale.** Every tool together, each site mixing two or three: the clock with portals and a timer (A), cube, echo, portal and timer as three hands (B), the Seesaw's jump-flip up a stair (C). The lantern from Levels 3 and 7 must be carried from the hub over a clock bridge to the vault, and only the holder opens the Dawn Gate. Location: pale granite terraces in a dawn haze by day, glassy marble at night. Target time: **solo 20 to 25 minutes, duo 14 to 18.**

## 2. Teaches (recaps, combined)

- The lantern: take it, the holder cannot switch or use portals, pedestals bank it: Hub, spine.
- The clock (AutoFlip) carries the holder across Day and Night planks: the clock bridge.
- Clock plus portals plus an ember plate: Site A.
- Three plates, two worlds, a chasm: cube, timer and you (the echo never survives a portal): Site B.
- Jump-flip (Linked zone) up a stair of alternating stones: Site C.

## 3. Layout

```
 Top-down. North up. x -36..440, z -272..272.
 z-272 [ R5 A: Clockwork Gallery (clock zone) ]           [ R7 north: Tower C, spire top ]
       [  Ledge_A1 ==night span== Ledge_A2   ]           [   S3 S4 S5 SPIRE  (Linked)  ]
 z-160 [  bridge | stones                    ]           [ R7b south: S1 S2 | R7e east  ]
 z-120 [ R2 west plain x -36..120 ]                      [ bridge | stones             ]
       [                          ]                      [ R3 east plain x 272..440: P13, VAULT ]
 z 100 [            P11 ]=D=rest=N=rest=D=[P12            ]   (clock bridge, AutoFlip)
 z 150 [ bridge | stones ]                               [ bridge | stones ]
 z 190 [ HUB R1: CP0, P10 (lantern) ]                     [ R6 B: west | chasm 24 | east ]
 z 270
```

| Ground | x | z | top |
|---|---|---|---|
| R1 hub | -36..60 | 190..270 | 0 |
| R2 west plain | -36..120 | -120..150 | 0 |
| R3 east plain | 272..440 | -120..150 | 0 |
| R5 site A | -36..200 | -272..-160 | 0 |
| R6w site B west | 300..360 | 180..272 | 0 |
| R6e site B east | 384..436 | 180..272 | 0 |
| R7b site C south | 260..436 | -200..-160 | 0 |
| R7e site C east strip | 380..436 | -236..-200 | 0 |
| R7n site C north | 260..436 | -272..-236 | 0 |

R2 and R3 are 152 apart: the clock bridge is the only link (both worlds use it, the clock alternating them), an exception to 2.16's "two routes" that the owner must accept (choice 6 on the page). `sculpt` style: `seed = 10`, `hill = 10`, `palette = DAWN` (new: ground Limestone, patchA Grass, patchB Pebble, path Cobblestone, coast Granite, under Limestone, bands {Granite, Marble}, beach {Granite, Sand}, lake Water), `lake = { V(40, 0, 40), 20 }`, `boulders = 20`.

## 4. Parts list

Helpers reused: `levelFolder`, `part`, `pad`, `pedestal`, the Level 3/7 lantern model, `plate` (with Level 9's `holdTime`), `cube`, `monolith`, `sites`, `ground`, `sculpt`, `dawnGate`, Level 7's `clock` (a small clock by each clock zone), Level 8's `vault`. New mechanics: none (it needs Level 8's vault and Level 9's ember plates built first).

| Name | Tags | Attributes | Size | Position | World | Notes |
|---|---|---|---|---|---|---|
| CP0_Pad | Checkpoint | Order 0, StartWorld Day | 8,1,8 | 12, 0.5, 250 | Both | |
| P10 | Pedestal | Order 10, StartWorld Day | 4,4,4 | 12, 2, 222 | Both | the lantern starts here |
| Lantern | Lantern (Model) | | | on P10 | Both | Level 7's lantern model |
| Bridge_Hub | DayOnly | | 8,2,40 | 12, -1, 170 | Day | WoodPlanks, z 150..190 |
| HubStone1..3 | NightOnly | | 8,2,8 | 40,-1,182 / 40,-1,170 / 40,-1,158 | Night | gaps 4 |
| P11 | Pedestal | Order 11, StartWorld Day | 4,4,4 | 112, 2, 100 | Both | west end of the clock bridge |
| Zone_Cw | Zone | SwitchMode "AutoFlip" | 184,70,40 | 196, 25, 100 | Both | x 104..288, z 80..120 |
| Cw_D1 | DayOnly | | 40,2,8 | 140, -1, 100 | Day | x 120..160 |
| Cw_Rest1 | | | 16,2,8 | 168, -1, 100 | Both | Granite rest stone |
| Cw_N1 | NightOnly | | 40,2,8 | 196, -1, 100 | Night | x 176..216 |
| Cw_Rest2 | | | 16,2,8 | 224, -1, 100 | Both | |
| Cw_D2 | DayOnly | | 40,2,8 | 252, -1, 100 | Day | x 232..272, meets R3 |
| Clock_Cw | FlipClock (Level 7 `clock`) | | across 16 | 196, 30, 70 | Both | north of the bridge, facing +z |
| P12 | Pedestal | Order 12, StartWorld Day | 4,4,4 | 284, 2, 100 | Both | east end, inside the zone |
| P13 | Pedestal | Order 13, StartWorld Day | 4,4,4 | 354, 2, -40 | Both | by the vault mouth (passage x 364..388, z -34..-26) |
| CP1_Pad / CP2_Pad / CP3_Pad | Checkpoint | Orders 1, 2, 3, AnyOrder | 8,1,8 | 60,0.5,-110 / 330,0.5,140 / 300,0.5,-112 | Both | |
| Towers (`sites`) | | Signal L10_Seal<X> | | A -20,0,-256; B 428,0,264; C 420,0,-262 | Both | GOLD, TEAL, EMBER |
| Bridge_A / StonesA1..3 | DayOnly / NightOnly | | 8,2,40 / 8,2,8 | 40,-1,-140 / 100,-1,-128, -140, -152 | | R2 to R5, gaps 4 |
| Bridge_B / StonesB1..2 | DayOnly / NightOnly | | 8,2,30 / 8,2,8 | 330,-1,165 / 316,-1,159, 171 | | R3 to R6w, gaps 5, 4, 5 |
| Bridge_C / StonesC1..3 | DayOnly / NightOnly | | 8,2,40 / 8,2,8 | 300,-1,-140 / 330,-1,-128, -140, -152 | | R3 to R7b |
| **Site A, Clockwork Gallery** | | | | | | |
| Zone_A | Zone | SwitchMode "AutoFlip" | 176,90,112 | 52, 35, -216 | Both | x -36..140, z -272..-160 |
| Ledge_A1 / Ledge_A2 | | | 16,20,16 | 40,10,-220 / 96,10,-220 | Both | Granite, top 20, 40 apart |
| Span_A | NightOnly | | 40,2,8 | 68, 19, -220 | Night | Marble, top 20 |
| A_Ground | PortalWall (`monolith`) | | | base 0, 0, -180, facing +x | Both | |
| A_Up | PortalWall (`monolith`, y 4) | | | base 40, 20, -222, facing +z | Both | panel y 24..32, exit spot z -218 on the ledge; seen from the ground at z -165 over the ledge edge (23.9 > 20) |
| PlateA1 | Plate, DayOnly | Signal L10_SealA, HoldTime 12 | 6,1,6 | 44, 20, -215 | Day | |
| PlateA2 | Plate, NightOnly | Signal L10_SealA | 6,1,6 | 96, 20, -220 | Night | |
| Clock_A | FlipClock | | across 10 | 68, 40, -250 | Both | |
| **Site B, Grand Lock** | | | | | | |
| B_W | PortalWall (`monolith`) | | | base 352, 0, 220, facing +x | Both | |
| B_E | PortalWall (`monolith`) | | | base 392, 0, 220, facing -x | Both | chasm x 360..384 (24) |
| Cube_B | Cube, NightOnly | | 3,3,3 | 340, 1.5, 256 | Night | west side |
| PlateB1 | Plate, DayOnly | Signal L10_SealB | 6,1,6 | 320, 0, 240 | Day | west |
| PlateB2 | Plate, NightOnly | Signal L10_SealB, HoldTime 8 | 6,1,6 | 420, 0, 200 | Night | east |
| PlateB3 | Plate, DayOnly | Signal L10_SealB | 6,1,6 | 420, 0, 250 | Day | east |
| **Site C, Seesaw Spire** | | | | | | |
| Zone_C | Zone | SwitchMode "Linked" | 80,80,54 | 320, 30, -223 | Both | x 280..360, z -250..-196 |
| S1 | NightOnly | | 8,2,8 | 300, 5, -210 | Night | top 6; 6 from R7b's edge (z -200) |
| S2 | DayOnly | | 8,2,8 | 300, 8, -222 | Day | top 9 |
| S3 | NightOnly | | 8,2,8 | 300, 14, -234 | Night | top 15 |
| S4 | DayOnly | | 8,2,8 | 312, 17, -234 | Day | top 18 |
| S5 | NightOnly | | 8,2,8 | 324, 23, -234 | Night | top 24 |
| Spire_C | | | 16,27,16 | 340, 13.5, -234 | Both | Granite, top 27 |
| PlateSeal_C | Plate, DayOnly | Signal L10_SealC | 6,1,6 | 340, 27, -234 | Day | |
| **Star Shard** | | | | | | |
| ShardPerch | DayOnly | | 6,2,6 | 196, 7, 86 | Day | top 8, 7 north of Cw_N1's edge |
| StarShard_L10 | StarShard, DayOnly | ShardId "L10" | 2,2,2 | 196, 10, 86 | Day | |
| **Exit** | Level 8's vault, Granite, ExitPortal NeedsLantern = true | | | G = 392, 0, -30 | Both | |

Counts for `M18Check`: checkpoints 4, pedestals 4, signals 3, cubes 1, emitters 0, receivers 0, PortalWalls 4, zones 3.

Builder rule (PLAN.md 2.6, "no normal checkpoints after the first pedestal") does not fit an island: here site pads (AnyOrder, 1..3) and pedestals (10..13) live together. Proposed amendment: on a level with `AnyOrder` pads, pedestals take Orders 10 and up and the rule is waived. With it, placing the lantern on P12 moves everyone to P12 (Order 12 > their pad), and touching a site pad afterwards still saves it (AnyOrder).

## 5. Signals

| Signal | Pressers (world) | Movers | Opens |
|---|---|---|---|
| L10_SealA | PlateA1 (Day, 12 s), PlateA2 (Night) | Beacon_A, SealGate_A (latch) | |
| L10_SealB | PlateB1 (Day), PlateB2 (Night, 8 s), PlateB3 (Day) | Beacon_B, SealGate_B (latch) | |
| L10_SealC | PlateSeal_C (Day) | Beacon_C, SealGate_C (latch) | |

## 6. Beats

### Spine: carry the lantern (any time; finishes the level)
- **Goal:** the lantern from P10 to the Dawn Gate, through the open vault passage.
- **Solo:** in Day take the lantern (F), walk `Bridge_Hub`, place it on P11. Inside the clock zone take it, wait on P11 for the day half, walk `Cw_D1` (2.5 s) to `Cw_Rest1`, wait for the night half, walk `Cw_N1` to `Cw_Rest2`, wait for day, walk `Cw_D2`, place on P12. Walk it to P13 over the plain. When all three seals are lit, take it through the passage into the Dawn Gate.
- **Duo:** the same; the free player can scout the clock.
- **Numbers:** each plank 40 long, 2.5 s of a 6 s window; rest stones 16 long.
- **Shortcut audit:** the exit needs the holder (`NeedsLantern`) and the passage; the holder cannot switch or use portals, so the lantern only travels on planks of the current phase.
- **Check:** holder on `Cw_N1` at a Night-to-Day flip -> falls, respawns at the last placed pedestal, the lantern is back on it within 1 s.

### Site A (gold): Clockwork Gallery
- **Goal:** PlateA1 (Day, ember 12 s, on Ledge_A1) and PlateA2 (Night, on Ledge_A2) at once. No echo in a clock zone; you cannot press E.
- **Solve:** during a Night half, shoot your Night portal on `A_Ground`; during a Day half, your Day portal on `A_Up`. In the next Night half walk into `A_Ground`: you come out on Ledge_A1 in Day and stay Day until the clock's next flip (`FlipHeld`). Step on PlateA1 and off. When the clock turns to Night, walk the night span (52 to PlateA2, 3.3 s). The wait is at most 6 s: 9.3 of 12. Seal A latches.
- **Duo:** one on each ledge.
- **Numbers:** ledges 20 high, 40 apart (impossible); the span exists only at Night.
- **Shortcut audit:** no lens wall on Ledge_A2; PlateA1 is Day and the span Night, so one world never presses both.
- **Check:** PlateA1 left at t, PlateA2 pressed at t + 11 -> seal; at t + 13 -> no seal.

### Site B (teal): Grand Lock
- **Goal:** PlateB1 (Day, west), PlateB2 (Night, east, ember 8 s), PlateB3 (Day, east) at once, across a 24 chasm.
- **Solo:** Night portal on `B_W`, Day portal on `B_E`. In Night carry the moon cube into `B_W`: you and the cube come out east in Day; set it on PlateB3. Press E, stand on PlateB2 (Night), step off, press E (Day), walk into `B_E`: you come out west in Night, the echo is gone and PlateB2's 8 s run. Press E (Day), walk 41 to PlateB1 (about 3.5 s). Seal B latches.
- **Why it is unique:** the night cube can only become a day cube on the east side (one trip through the pair), so it can only hold PlateB3; the echo never survives a portal trip (Level 6 rule), so PlateB2 is held by its timer.
- **Duo:** one on PlateB1; the other brings the cube across and stands on PlateB2.
- **Numbers:** chasm 24 (Night impossible 20).
- **Check:** cube on PlateB3, B2 left at t, player on B1 at t + 7 -> seal B; at t + 9 -> no seal.

### Site C (ember): Seesaw Spire
- **Goal:** reach PlateSeal_C (Day) on Spire_C, 27 high.
- **Solo:** in the Linked zone the key is off and every jump flips you (2.8). From R7b in Day, jump: you take off in Night onto S1 (rise 6, gap 6). Jump: Day onto S2 (rise 3, gap 4). Night onto S3 (6), Day onto S4 (3), Night onto S5 (6), Day onto the spire (3). You arrive by day on the plate. Seal C latches.
- **Duo:** paired, E swaps you both; each jumps onto a stone of their own world, then one presses E.
- **Numbers:** Night steps rise 6 (ledge 11) with gaps 4 to 6 (safe 12); Day steps rise 3 (ledge 5) with gaps 4 (safe 6). A Night jump flight covers 17.6, a Day one 8.8 (2.8).
- **Shortcut audit:** the spire is 27 (Night reach 16); portals are refused in a Linked zone and no lens wall stands there; Cube_B cannot climb (verify: jump-flip while holding a cube must be refused like the key, new V item; if it is not, the cube still cannot reach the plate, since a cube on a Day plate here needs a Day cube carried up six flips).
- **Check:** a solo player on PlateSeal_C has `World` "Day"; 6 jumps from R7b to the spire make 6 flips.

### Exit
- All three seals latched and the holder walks the passage -> level complete. A non-holder in the vault -> nothing.

## 7. Checkpoints

| Order | StartWorld | Position | Cold-start solo | Next reachable |
|---|---|---|---|---|
| 0 | Day | 12, 0.5, 250 | yes | yes |
| 1, 2, 3 (AnyOrder) | Day | as section 4 | yes | yes |
| 10..13 (pedestals, once the lantern is placed) | Day | as section 4 | yes | yes |

## 8. Star Shard

`ShardPerch` (Day only, top 8) floats 7 north of the night plank `Cw_N1`. Ride the flip: on `Cw_N1` near the end of a Night half, jump north; the clock turns you to Day in the air and you land on the perch. Optional; a miss is a fall into the sea.

## 9. Hints (`Shared.Hints[10]`, each at most 160 characters)

| Order | Solo | Duo (if different) |
|---|---|---|
| 0 | Take the lantern (F): only its holder opens the Dawn Gate. Light the gold, teal and ember seals, then carry it over the clock bridge. | |
| 1 | Gold tower: the clock picks your world. Portal onto the low ledge by day, step on the sun plate, then cross the night span within 12 s. | Gold tower: the clock picks your world. One of you on each ledge: portal up to the sun plate; the other crosses the night span. |
| 2 | Teal tower: moon cube through your Night portal onto the far sun plate. Moon plate holds 8 s: step off, E, portal back, stand on the near sun plate. | Teal tower: one of you on the near sun plate. The other brings the cube across onto the far sun plate, then stands on the moon plate. |
| 3 | Ember tower: every jump flips your world. Jump onto a stone of the other world each time. The ember plate waits on top, by day. | Ember tower: E swaps you both. Each jumps onto a stone of your own world, then one presses E. The ember plate waits on top, by day. |
| 10 | Carry the lantern over the sun bridge to the pedestal by the clock bridge. The holder cannot press E or use portals. | |
| 11 | Wait on the pedestal for the day half, then cross. Rest on the grey stones: the clock switches you, even with the lantern. | |
| 12 | Set the lantern on the pedestal by the vault. When all three seals are lit, carry it through the passage into the Dawn Gate. | |
| 13 | All three seals lit? Carry the lantern through the passage. Still dark ones: set the lantern down and go light them. | |

## 10. Art and audio

Day: pale granite terraces and cobbled paths in a gold dawn haze; the clock faces glint gold. Night: the same terraces as glassy marble, cyan stars. The vault is a granite hall with a glass roof; when the last seal lights, its passage glows gold. The finale reuses the sunrise (`playSunrise`) when the holder touches the gate. No purple.

## 11. Edge cases

- The holder falls off the clock bridge -> the lantern returns to the last placed pedestal (2.7); every player there is moved to it only if its Order is higher than theirs.
- Holder reaches P13 before the seals -> waits or places it; nothing else changes.
- Cube_B carried to site A and set on PlateA1 (after a portal trip it can be a day cube): a legal alternative solve.
- A player leaves while holding the lantern -> back to the last pedestal (2.7).

## 12. Done checks

1. No builder warning for Level 10; `M18Check` row as in section 4; `ExitPortal.NeedsLantern` true.
2. Vault checks 3 and 4 of Level 8 at G = (392, 0, -30); and with all three seals open, a non-holder touching ExitPortal 5 times does not end the level.
3. Each site alone opens only its own gate (6 orders); the run can be finished in any order of sites and lantern moves.
4. The clock bridge: every plank 40 long, every rest stone untagged, `Zone_Cw` covers P11, P12 and all planks.
5. Site checks in section 6.
6. The last level ends the run: `GameServer` follows the highest LevelIndex (10 once built), so the sunrise plays here.
7. Full solo run under 28 minutes; one duo run.

## Change log

- 1 Dec 2026: written as a wireframe (no build).
- 2 Dec 2026: approved by the owner with every suggested answer of the wireframe page (layouts 8-A, 9-A, 10-A; mirrors and ember plates allowed; site C is ember; origins 5000, 5700, 6400): PLAN.md M54.
