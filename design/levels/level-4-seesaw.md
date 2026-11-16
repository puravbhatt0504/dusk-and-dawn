# Level 4: Seesaw

Follows PLAN.md section 6 (template) exactly. Constants come from PLAN.md section 3; rules from sections 2.8 (linked switching), 4.2 and 4.3. Words defined in PLAN.md (stud, world, tag, attribute, echo, signal, check) are used the same way here. New words: **jump-flip** (solo rule: every jump flips your world, PLAN.md 2.8), **pair** (two players inside the Linked zone at once; either player's key swaps both), **hop** (one jump from one stone to the next), **lane** (a row of stones; this level has a north lane and a south lane), **lamp** (a floating marker light, scenery only).

**Level origin** = the centre of the top surface of `L4_StartDeck`. East = +X (the direction of travel), North = -Z, up = +Y. Positions are part centres relative to the origin. In the real map add `(1800, 0, 0)` because Level 4 is built around X = 1800 (PLAN.md 3.4).

## 1. Summary

New idea: **linked switching**. Duo: the two players are chained to opposite worlds and either player's key swaps both. Solo: there is no key; **every jump flips your world** (jump-flip), so you take turns between a short Day jump and a floaty Night jump. Location: Chain Bridge Canyon, floating stone docks joined by old chains. Surprise: the stone you are standing on is the one that disappears when you jump, and the stone you land on only exists in the world you just jumped into. Beats: 5. Target first-time time: **solo 7 to 9 minutes, duo 6 to 8 minutes** (the Star Shard adds about 1.5 minutes).

## 2. Teaches

- Jump-flip (solo) and the chain (duo): the world changes at take-off, so the whole jump uses the new world's gravity: Beat 1 (no risk), Beat 2.
- Read the lamps: the next stone is the one whose lamp colour is the OTHER world (gold lamp = Day stone, cyan lamp = Night stone): Beat 2.
- Short jump (Day, about 9 studs far) and floaty jump (Night, about 17 studs far) take turns; use the floaty one for tall ledges and wide gaps: Beat 1 (Rim), Beat 5 (leap).
- Duo: split into two lanes, and swap with E right after you jump: Beat 2 (swap on Both floors only for the Rim and the Hall).
- Rising stones: Beat 3.
- Walls that exist in only one world: you see a wall, you jump once in the pocket, it fades (solo); in duo the swap clears a path for one player and blocks the other, so you leapfrog: Beat 4.
- Take turns across a gap only a Night flight can cross: Beat 5.
- Optional: the three-flip Star Shard loop: Beat 3.

## 3. Layout

```
 Top-down, not to scale. East = right (+X). North = up the page (-Z).
 B = Both worlds, D = Day-only stone, N = Night-only stone, W = L4_RimWall (the 11-tall wall in front of the Rim).
 North lane z = -9, south lane z = +9. The Perch and the Return stone are at z = +23..+35 (south of Dock3).

            Beat 2 stones (x 62..130)       Beat 3 stones (x 154..222)
 north lane            N1 D2 N3 D4                     N1 D2 N3 D4
 centre    [Deck]-[Plank]-[Dock1]|W|Rim|   [Dock2]              [Dock3]===[ Hall: W1(D) W2(N) W3(D) W4(N) ]===[Dock4] ~~gap 12~~ [FarDock][Exit]
 south lane            D1 N2 D3 N4                     D1 N2 D3 N4        |
                                                                        [Perch N] [Return D]   (south of Dock3, Beat 3 side trip)

 Checkpoints:  CP0 Deck    CP1 Rim    CP2 Dock2    CP3 Dock3    CP4 Dock4
 x:            0           56         142          238          340
 Zone:         outside |<========= Linked zone, x 30..394 =====================================================>|
 Beats:        Beat 1 = Dock1 + Rim (x 26..62) | Beat 2 = x 62..130 | Beat 3 = x 154..222 | Beat 4 = Hall x 254..332 | Beat 5 = gap x 356..368
```

Side view (heights are top surfaces):

```
 y 23                                        Dock3 ======= Hall (walls 18 tall) ======= Dock4  ~gap 12~  FarDock
 y 20                                  L4/R4 (top 20)
 y 17                              L3/R3
 y 14                          L2/R2
 y 11  RimWall (x 46..50) L1/R1
 y  8       Rim  Beat 2 flat stones (top 8)  Dock2
 y  0  Deck Dock1
 y -10 ~~~~~~~~~~~~~~~~~~~~ CloudSea (Hazard, top -10) ~~~~~~~~~~~~~~~~~~~~
 y -50 KillY
```

## 4. Parts list

All Level 4 parts live in `Workspace.Levels.Level4`. Folder attributes: `LevelIndex=4`, `Title="Seesaw"`, `KillY=-50` (the lowest part top is the `L4_CloudSea` hazard at y -10, minus 40, PLAN.md 3.4).

Builder rules (same as Level 2, PLAN.md 3.4): checkpoint pads and `CloudSea` are `CanCollide = false`; checkpoint pads have Orientation Y = -90 (face east); lamps and chains are `CanCollide = false`, `CanQuery = false`; zone parts have Transparency 1 and `CanCollide = false`. Colours: Day-only stones `SolaraGold` with `SolaraEmber` edges; Night-only stones `LunaraIndigo` with `LunaraCyan` glowing edges; Both parts `SolaraCream`.

### 4.1 Fixed parts

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| L4_StartDeck | none | none | 20, 2, 20 | 0, -1, 0 | Both | x -10..10, top 0. Outside the zone: E works here |
| CP0_Pad | Checkpoint | Order=0, StartWorld="Day" | 8, 1, 8 | 0, 0.5, 0 | Both | `SpawnLocation` (Neutral = true) sits on it |
| L4_Plank | none | none | 16, 2, 8 | 18, -1, 0 | Both | x 10..26 |
| L4_Dock1 | none | none | 24, 2, 24 | 38, -1, 0 | Both | x 26..50, z -12..12. Big flat floor: nothing here can drop you |
| L4_RimWall | none | none | 4, 13, 40 | 48, 4.5, 0 | Both | x 46..50, y -2..11, z -20..20, top 11. Stands on Dock1's east end and touches the Rim's west face, so Dock1 meets an **11-stud wall**: the Day blocking height and the Night required-climb limit (PLAN.md 3.1). 8 studs wider than the dock on each side, so the way around it (8 out, 4 along, 8 back) is 20 or more, above the Day impossible gap 11 |
| L4_Rim | none | none | 12, 10, 24 | 56, 3, 0 | Both | x 50..62, y -2..8, top 8. A solid block behind `L4_RimWall`; its 8-stud west face is fully covered by the wall, so no 8-tall face is reachable from Dock1. It is the launch edge (x 62) for Beat 2. "The Rim" in this document means the wall and this block together |
| CP1_Pad | Checkpoint | Order=1, StartWorld="Day" | 8, 1, 8 | 56, 8.5, 0 | Both | on the Rim top |
| L4_Zone | Zone | SwitchMode="Linked" | 364, 72, 100 | 212, 24, 0 | none | x 30..394, y -12..60, z -50..50. Starts 4 studs into Dock1; covers every beat and the perch |
| L4_CloudSea | Hazard | none | 520, 1, 160 | 190, -10.5, 0 | Both | top y -10, x -70..450. A fall sends you to your checkpoint within about 1 s |
| L4_Dock2 | none | none | 24, 2, 24 | 142, 7, 0 | Both | x 130..154, top 8 |
| CP2_Pad | Checkpoint | Order=2, StartWorld="Day" | 8, 1, 8 | 142, 8.5, 0 | Both | |
| L4_Dock3 | none | none | 32, 2, 24 | 238, 22, 0 | Both | x 222..254, z -12..12, top 23 |
| CP3_Pad | Checkpoint | Order=3, StartWorld="Day" | 8, 1, 8 | 238, 23.5, 0 | Both | |
| L4_Perch | NightOnly | none | 12, 2, 12 | 230, 22, 29 | Night | x 224..236, z 23..35, top 23. Gap from Dock3's south edge (z 12): **11** (the Day impossible gap, PLAN.md 3.1; Day reach is 8.8) |
| L4_PerchReturn | DayOnly | none | 10, 2, 6 | 245, 22, 26 | Day | x 240..250, z 23..29, top 23. Gap from the Perch: **4**; gap to Dock3: **11** |
| StarShard_L4 | StarShard, NightOnly | ShardId="L4" | 2, 2, 2 | 230, 25, 29 | Night | floats 1 stud above the Perch; `CanCollide = false` |
| L4_Hall | none | none | 78, 2, 8 | 293, 22, 0 | Both | x 254..332, z -4..4, top 23. Void on both sides |
| L4_Wall1 | DayOnly | none | 4, 18, 24 | 264, 32, 0 | Day | x 262..266, y 23..41, z -12..12 (8 studs wider than the floor each side, so no jump can steer around it) |
| L4_Wall2 | NightOnly | none | 4, 18, 24 | 280, 32, 0 | Night | x 278..282 |
| L4_Wall3 | DayOnly | none | 4, 18, 24 | 296, 32, 0 | Day | x 294..298 |
| L4_Wall4 | NightOnly | none | 4, 18, 24 | 312, 32, 0 | Night | x 310..314 |
| L4_Dock4 | none | none | 24, 2, 24 | 344, 22, 0 | Both | x 332..356, top 23 |
| CP4_Pad | Checkpoint | Order=4, StartWorld="Day" | 8, 1, 8 | 340, 23.5, 0 | Both | |
| L4_FarDock | none | none | 24, 2, 24 | 380, 22, 0 | Both | x 368..392, top 23. Gap from Dock4: **12** |
| L4_Exit | Exit | NeedsLantern=false | 2, 8, 8 | 386, 27, 0 | Both | glowing doorway on the Far Dock |
| Lamp_* | none | none | 1.5, 1.5, 1.5 | 7 studs above each stone's top, see 4.3 | Both | one per lane stone (16), the Perch and the Return stone (18 lamps) |
| Chain_* | none | none | 1, 1, 60 | scenery | Both | long decorative chains slanting between docks; `CanCollide = false`. Never in a jump path |
| NPCs | see section 9 | | | | | Sunfolk `DayOnly`, Moonfolk `NightOnly`, all `CanCollide = false` |

### 4.2 Lane stones

Two stone sizes only. **Night stone** (landing in Night): 12 x 2 x 8, tag `NightOnly`. **Day stone** (landing in Day): 10 x 2 x 6, tag `DayOnly`. Gaps are edge to edge. North lane z = -9, south lane z = +9. Y is the centre (top minus 1). Rule of the whole level: **in each lane the stones alternate Day, Night, Day, Night, and the two lanes are opposite at every step**, so a jump-flip (solo) or a swap+jump (duo) always lands on the next stone.

Beat 2 (flat, tops at y 8; launch edge = Rim east edge x 62):

| Name | World | Centre (x, y, z) | x range | Gap before it |
|---|---|---|---|---|
| L4_B2_L1 | Night | 74, 7, -9 | 68..80 | 6 (from Rim) |
| L4_B2_L2 | Day | 89, 7, -9 | 84..94 | 4 |
| L4_B2_L3 | Night | 106, 7, -9 | 100..112 | 6 |
| L4_B2_L4 | Day | 121, 7, -9 | 116..126 | 4 |
| L4_B2_R1 | Day | 71, 7, 9 | 66..76 | 4 (from Rim) |
| L4_B2_R2 | Night | 88, 7, 9 | 82..94 | 6 |
| L4_B2_R3 | Day | 103, 7, 9 | 98..108 | 4 |
| L4_B2_R4 | Night | 120, 7, 9 | 114..126 | 6 |

Both lanes end at x 126; Dock2 starts at x 130 (gap 4 from either lane).

Beat 3 (rising 3 per hop; launch edge = Dock2 east edge x 154, top 8):

| Name | World | Centre (x, y, z) | x range | Top y | Gap before it |
|---|---|---|---|---|---|
| L4_B3_L1 | Night | 166, 10, -9 | 160..172 | 11 | 6 |
| L4_B3_L2 | Day | 181, 13, -9 | 176..186 | 14 | 4 |
| L4_B3_L3 | Night | 198, 16, -9 | 192..204 | 17 | 6 |
| L4_B3_L4 | Day | 213, 19, -9 | 208..218 | 20 | 4 |
| L4_B3_R1 | Day | 163, 10, 9 | 158..168 | 11 | 4 |
| L4_B3_R2 | Night | 180, 13, 9 | 174..186 | 14 | 6 |
| L4_B3_R3 | Day | 195, 16, 9 | 190..200 | 17 | 4 |
| L4_B3_R4 | Night | 212, 19, 9 | 206..218 | 20 | 6 |

Both lanes end at x 218 (top 20); Dock3 starts at x 222 (top 23, rise 3, gap 4).

### 4.3 Lamps

Lamps are scenery in **Both** worlds so a player can see where the stones of the other world are. One lamp floats 7 studs above each stone's top surface, centred on the stone: `Lamp_<stone name>`, a Neon sphere 1.5 studs across, colour `SolaraGold` above a Day stone and `LunaraCyan` above a Night stone. The Perch lamp has a small star shape beside it (decor). Lamps never block: `CanCollide = false`, `CanQuery = false`, so they are never counted by the blocking test (PLAN.md 2.3). Example: `Lamp_L4_B2_L1` at (74, 15, -9), cyan.

## 5. Signals

None. Level 4 has no `Plate` and no `Mover`; the whole puzzle is the switching rule. (PLAN.md 5.6 builder errors for unmatched signals cannot occur.)

Check: starting the server prints no builder warning for Level 4 (unique `Order` 0 to 4; no world-tagged `Pedestal`; `KillY` present; one `Zone` with `SwitchMode="Linked"`).

## 6. Beats

"E" = the switch key. "Free player" = any player (nobody holds a lantern here). The flat flights come from the measured numbers in PLAN.md 3.1 (14 November 2026): jump height 7.27 Day and 14.65 Night, longest flat flight 8.8 Day and 17.6 Night (perfect jump from the edge), mid-air swap at the top 10.13 (Day to Night) and 14.67 (Night to Day). The rising (+3 up) and swap-at-0.1 s, 0.2 s and 0.35 s figures are **computed** from the take-off speed those measurements imply (about 53.5 studs per second, PLAN.md 3.1); that model matches the measured Night to Day swap within 0.1 and runs 0.8 high for Day to Night, so the Day to Night figures below are the computed ones minus 0.8. **Verify in Studio** with the Seesaw ruler below.

**Hop numbers used by every beat** (flat unless noted; distances are how far the character travels sideways from take-off to landing at full running speed):

| Hop | How it happens | Travel | Stone window (from the take-off edge) |
|---|---|---|---|
| Solo, landing in Day | jump-flip at take-off, Day flight | 8.8 flat; 7.7 if +3 up | Day stone: gap 4, 10 deep = **4..14** |
| Solo, landing in Night | jump-flip at take-off, Night flight | 17.6 flat; 16.5 if +3 up | Night stone: gap 6, 12 deep = **6..18** |
| Duo, Night to Day (press E 0.1 s / 0.2 s / 0.35 s after take-off) | swap in the air | 10.2 / 11.5 / 13.1 flat; 9.4 / 10.7 / 12.4 if +3 up | **4..14** |
| Duo, Day to Night (press E 0.1 s / 0.2 s / 0.35 s after take-off) | swap in the air | 13.6 / 11.1 / 8.7 flat; 12.5 / 9.7 / 7.4 if +3 up | **6..18** |

Gaps against the safe numbers (PLAN.md 3.1): a Day-landing gap is 4 (Day safe 6; Night to Day swap safe 10) and a Night-landing gap is 6 (Night safe 12; Day to Night swap safe 7), so every hop asks for less than the safe figure of its own kind.

Why one geometry serves both modes: a solo take-off flip is the earliest possible swap, a duo "jump, then E" is a little later (0.1 s to 0.35 s counting the partner's network delay), and every value from 7.4 to 17.6 stays inside the stone windows. Two margins are thin and are the reason for the ruler: a Night landing at 17.6 leaves 0.4 studs of a 12-deep Night stone, and a Night to Day swap pressed later than about 0.4 s flies past the end of a 10-deep Day stone (13.1 at 0.35 s, 14.1 at 0.45 s, window ends at 14), which is why the timing rule says press as soon as your feet leave the ground. **Seesaw ruler (measurement check, add to V2):** from a Both pad, do 10 solo jump-flips in each direction and 10 duo swaps at about 0.1 s and 0.3 s; the average travel must be within 1 stud of the table, otherwise change the stone sizes (not the gaps) and update this table.

Press-timing rule for duo (used in Beats 2, 3 and the shard): **jump first, then press E as soon as your feet leave the ground.** Pressing E before you jump drops you, because the stone you stand on only exists in your old world.

### Beat 1: The Rim (no risk)

- **Goal:** find out that the jump changes your world, and that the floaty Night jump climbs an 11-stud wall (`L4_RimWall`) that the Day jump cannot. A failed jump only drops you back onto the Dock. This is the safe place to learn.
- **Solo solution:**
  1. Start at `CP0_Pad` in Day, outside the zone. Press E once (it works here; an echo appears and does nothing). Walk east over `L4_Plank`.
  2. At x 30 you enter the zone. Toast: "Jump to switch". Walk to the wall (`L4_RimWall`, x 46; stand at x about 43).
  3. Look at the `WorldBadge`. Jump in place on the Dock: the badge flips, the lighting changes (the Dock is Both, so nothing falls away).
  4. When the badge says **Day**, face the wall and jump while holding forward: you are in Night at take-off, rise past 11 studs and land on top of the wall (top 11, 4 deep) or just beyond it on the Rim (top 8). If the badge says Night, the jump flips you to Day, you bump the wall and drop back; jump again (Day to Night) and you climb. At most two jumps.
  5. Walk onto the Rim (a 3-stud step down from the wall top, which is nothing) and touch `CP1_Pad`.
- **Duo solution:**
  1. Both players walk in. When the second player enters the zone the server flips the later one if both are in the same world (PLAN.md 2.8); a chain appears between them and the badges differ. Call the Night player B and the Day player A.
  2. B jumps at the wall and lands on top of it or on the Rim, then walks onto the Rim (a jump does not flip a pair, so B keeps Night gravity).
  3. A calls "Switch!"; anyone presses E while B stands on the Rim (Both floor) and A on the Dock (Both floor). A is now Night, B is Day.
  4. A jumps at the wall and lands on top of it or on the Rim. Both touch `CP1_Pad`.
- **Numbers used:** `L4_RimWall` is 11 tall above Dock1's floor (PLAN.md 3.1). Day: the highest ledge a Day jump can get onto is 9 and 10 already fails, so 11 blocks, and 11 is the Day blocking height. Night: 11 is the most a level may require you to climb, and the Night jump (height 14.65, highest ledge 16) gets onto 11 from every run-up that was measured. The Rim behind the wall is 8, a height Day players sometimes manage (grey zone 6 to 10), so the design never lets a Day player stand in front of it: the wall covers its whole west face and the way around the wall is 20 or more studs, over the Day impossible gap 11. The wall top is 4 deep and the Rim top is 12 deep.
- **Reset path:** `CP0_Pad`, Day. Falling off the Dock sides goes to `CloudSea` (back to `CP0_Pad`). Cold start from `CP0_Pad` (no echo): yes, as in step 4.
  - Stuck or cheat: (a) Pressing E on Dock1 solo shows "Jump to switch" and does nothing. (b) Climbing in Day: impossible (the wall is 11, the Day blocking height; the way around it is 20 or more, over the Day impossible gap 11). (c) Flying over the wall and the Rim straight to Beat 2's stones from Dock1's last open floor (x 46): the nearest stone, `L4_B2_R1`, starts 20 studs away (x 66) and `L4_B2_L1` 22 studs away, both 8 studs higher. The longest any jump travels while landing 8 up is about 14.6 (Night, apex 14.65, fall 6.65 at moon gravity), so it falls short by more than 5 (and R1 is a Day stone, invisible to a Night jumper). Verify in Studio (add to the Seesaw ruler). From the wall top a perfect Night jump just reaches the first Night stone (about 18.4 against a stone that starts 18 away); that only skips the walk across the Rim, is never needed, and a miss costs one respawn at `CP0_Pad`. (d) In duo, nobody is stuck: any player can press E to swap, and a swap on Both floors is never blocked.
  - Hint text: section 9, Order 0.
- **Check:** solo: 10 jumps at the wall with the badge on Day before the jump give 10 landings on the wall top or the Rim; 10 jumps with the badge on Night give 0 landings. Duo: after B climbs and E is pressed once, A climbs; `A.World ~= B.World` before and after the press.

### Beat 2: The Seesaw Stones (flat)

- **Goal:** hop along four stones in one lane to `L4_Dock2`. Each hop flips your world; the next stone is always the one with the other colour of lamp.
- **Solo solution:**
  1. Stand on the Rim near its east edge (x 62) after touching `CP1_Pad`. Look at the lamps: a cyan lamp ahead-north (L1, gap 6) and a gold lamp ahead-south (R1, gap 4).
  2. If the badge says **Day**, you will be Night after the jump: jump toward the cyan lamp (`L4_B2_L1`, north lane). If the badge says **Night**, jump toward the gold lamp (`L4_B2_R1`, south lane).
  3. On the stone, repeat: jump toward the next lamp that is the other colour from the one under you. North lane: L1 (Night) to L2 (Day) to L3 (Night) to L4 (Day) to Dock2. South lane: R1 (Day) to R2 (Night) to R3 (Day) to R4 (Night) to Dock2.
  4. Land on Dock2 and touch `CP2_Pad`. There is no echo (PLAN.md 2.8).
- **Duo solution:** (5 hops, one swap each)
  1. Both stand on the Rim edge. A (Day) takes the north lane (A will be Night after the first swap, and the first north stone is Night). B (Night) takes the south lane (B will be Day, first south stone is Day).
  2. Hop 1: A or B calls "Switch!". Both jump. As soon as their feet leave the ground, one player presses E; both swap. A lands on `L4_B2_L1`, B on `L4_B2_R1`.
  3. Hops 2 to 5: repeat "jump, then E". A goes L2, L3, L4, Dock2; B goes R2, R3, R4, Dock2.
  4. If you press E while the partner is standing still on a stone, the partner falls. Say "Wait!" if someone is not ready.
- **Numbers used:** Day-landing gap 4 (safe 6); Night-landing gap 6 (safe 12); tops all at y 8 (the Rim and Dock2 tops are 8 too, so every hop is flat); lanes 10 studs apart (the two lanes never touch). Windows and travel in the hop table above. Headroom: nothing overhead (Night needs 18).
- **Reset path:** a fall lands in `CloudSea` and sends you to `CP1_Pad` (Day, Rim). Cold start from `CP1_Pad`: yes (jump from the Rim edge in Day). In duo, a respawn puts you in the world opposite your partner's (PLAN.md 3.3).
  - Stuck or cheat: (a) Jumping toward a stone of your current world: it vanishes as you take off and you fall; the lamp colour rule prevents this. (b) Skipping stones: in solo every jump changes your world, so the only stone you can land on is the next one. In duo a player who does not swap flies the full flight of their own world (Day 8.8, Night 17.6), and the next stone of that world starts 20 or more studs from the edge (Night impossible gap 20; Day stones start 22 away against the Day impossible gap 11), so it cannot be reached. One exception, never needed: from `L4_B2_L3` (Night) the gap to Dock2 is 18, in the Night grey zone (13 to 19), so a perfect Night jump with no swap may skip `L4_B2_L4`; that only saves a hop and breaks nothing. Jumping across to the other lane is possible when the stone there is of the new world, and is harmless (the lane order is the same). (c) Walking: there is no floor between stones. (d) A swap blocked: not possible here (no tall solid parts near the stones).
  - Hint text: section 9, Order 1.
- **Check:** solo: 3 of 3 crossings of the north lane and 3 of 3 of the south lane from `CP1_Pad` with 0 respawns; the hand-placed jump-flip count equals the hop count (5). Duo: 3 of 3 crossings with both players in different lanes; `A.World ~= B.World` after every swap.

### Beat 3: The Stairs (rising) and the Perch

- **Goal:** the same hops, but every stone is 3 studs higher than the one before. Optional side trip: the Star Shard (section 8).
- **Solo solution:**
  1. From `CP2_Pad` (Day) walk to the Dock2 east edge (x 154). Jump toward the cyan lamp (`L4_B3_L1`, gap 6, top 11).
  2. Repeat as in Beat 2 along either lane: L1, L2, L3, L4 (tops 11, 14, 17, 20) or R1 to R4. The last hop reaches Dock3 (top 23, gap 4).
  3. Touch `CP3_Pad`. No echo.
- **Duo solution:** same as Beat 2: A in the north lane, B in the south lane, "jump, then E" on every hop (5 hops).
- **Numbers used:** rise 3 per hop (Day climb limit 5, Night climb limit 11). Day-landing gap 4 and Night-landing gap 6 are the same as Beat 2; the table above gives the +3 travel: Day 7.7 to 12.4, Night 7.4 to 16.5, all inside the windows 4..14 and 6..18. Headroom: nothing overhead.
- **Reset path:** a fall goes to `CP2_Pad` (Day). Cold start from `CP2_Pad`: yes. The drop from stone to `CloudSea` is 21 to 30 studs (stone tops 11 to 20 above the sea top at y -10; under 1 s).
  - Stuck or cheat: (a) Going back down: you can hop down the stones, never required. (b) Skipping Beat 3 with a Night jump from Dock2 (top 8) to Dock3 (top 23): the gap is 68, far above the Night impossible gap 20. (The rise of 15 is in the Night grey zone, 12 to 17, so the design relies on the gap only.) (c) Jumping onto the other lane's stone: a stone of the wrong world is invisible and you fall (reset).
  - Hint text: section 9, Order 2.
- **Check:** solo: 3 of 3 crossings from `CP2_Pad` to `CP3_Pad` with 0 respawns in each lane; duo: 3 of 3 with 0 respawns. A Night jump from Dock2 aimed at Dock3 never lands (10 tries, 0 landings).

### Beat 4: The Turnstile Hall (walls that exist in one world)

- **Goal:** pass four walls that each exist in only one world. Walls are 18 tall, so you cannot jump them; you can only walk through them while they are invisible to you.
- **Solo solution:** rule: **if you see a wall, jump once.**
  1. Start at `CP3_Pad` in Day. Walk east into the Hall. Wall 1 (Day-only, gold) blocks you. Stand in the pocket before it (x 254 to 260, at least 2 studs from the wall), jump in place: you flip to Night and Wall 1 fades.
  2. Walk through Wall 1's place into pocket 1 (x 266..278). Wall 2 (Night-only, violet) is now in front of you. Stand in the middle of the pocket (x about 272) and jump: you flip to Day; Wall 2 fades; Wall 1 reappears behind you.
  3. Walk through Wall 2 to pocket 2 (x 282..294); Wall 3 is Day-only: jump (to Night). Walk through Wall 3 to pocket 3 (x 298..310); Wall 4 is Night-only: jump (to Day). Walk through Wall 4 to pocket 4 (x 314..332) and on to Dock4.
  4. Touch `CP4_Pad`. Four jumps in total. No echo.
- **Duo solution:** (leapfrog, four swaps)
  1. A and B are in opposite worlds. B (Night) walks through Wall 1's place into pocket 1; A (Day) is stopped by it.
  2. B calls "Switch!". Anyone presses E (both stand in pockets, not inside a wall). A is now Night and walks through Wall 1 into pocket 1; B is now Day and walks through Wall 2's place into pocket 2.
  3. Press E again: A becomes Day and walks through Wall 2 into pocket 2; B becomes Night and walks through Wall 3's place into pocket 3.
  4. Press E again: A becomes Night and passes Wall 3; B becomes Day and passes Wall 4 to pocket 4. Press E a fourth time: A becomes Day and passes Wall 4. Both reach Dock4.
  5. If a player stands inside a wall's place when someone presses E, the swap is blocked for both ("Can't switch here"); step out and call again.
- **Numbers used:** walls 18 tall (the wall that stops you is 18 or more in Night and 11 or more in Day, PLAN.md 3.1: the highest ledge a Night jump gets onto is 16, so 18 blocks), 4 thick, 24 wide against a floor 8 wide, so there is no way over, and a way around in the air (out from the floor edge past z 12, 4 along the wall, and back: 8 + 4 + 8) is 20 studs or more, the Night impossible gap and more than the Night flight of 17.6 (PLAN.md section 6). Pockets are 12 studs long, so the middle is 6 studs from either wall (switch-safe spot needs 2). Hall length 78 (about 5 s of walking).
- **Reset path:** a fall off the Hall sides goes to `CP3_Pad`. Cold start from `CP3_Pad` (Day, no echo): yes (jump once at the pocket). Never trapped by a wall: a blocked jump still happens, so you can step out of a wall's place and try again.
  - Stuck or cheat: (a) Pressing E solo: "Jump to switch". (b) Jumping the walls: 18 tall, Night jump height 14.65 and highest ledge reached 16, and a mid-air swap never beats a full Night jump. (c) Jumping while standing in a wall's place: you are inside a wall that would exist in the destination world, so the flip is refused ("Can't switch here") but the jump happens; step out of the wall's place and jump again. (d) In duo, one player is always in the wrong world for the next wall; a swap fixes it, so the pair can never both be stuck.
  - Hint text: section 9, Order 3.
- **Check:** solo: 3 of 3 runs from `CP3_Pad` to `CP4_Pad` with exactly 4 jump-flips and 0 respawns. Duo: 3 of 3 runs with exactly 4 swaps. Standing inside Wall 1's place in Night and pressing E in a pair gives a "Can't switch here" flash on both screens and no world change.

### Beat 5: The Night Leap (twist)

- **Goal:** cross a 12-stud gap that only a Night flight can cross, then step through the exit.
- **Solo solution:**
  1. From `CP4_Pad` (Day) walk to the Dock4 east edge (x 356). Check the badge: it must say **Day**. If it says Night, jump in place once (the dock is Both).
  2. Run at the gap and jump from the very edge: you flip to Night and fly up to 17.6 studs, landing on `L4_FarDock`. If you jumped from Night you flip to Day, fly only 8.8, and fall (reset: you come back in Day, and the next jump is the right one).
  3. Walk into `L4_Exit`.
- **Duo solution:** (turns, one swap)
  1. A (Day) and B (Night). B jumps from the Dock4 edge: B is already in Night, a jump does not flip a pair, so B flies 17.6 and lands on `L4_FarDock`.
  2. A calls "Switch!". Anyone presses E: A becomes Night, B becomes Day (on the Far Dock, Both, so nothing falls away).
  3. A jumps from the edge and lands on the Far Dock. Either player walks into `L4_Exit`.
- **Numbers used:** gap 12 = Night safe maximum and above the Day impossible 11 (PLAN.md 3.1), so no Day jump can cross. Night flight 17.6; the Far Dock is 24 deep (landing zone 12..36 studs from the edge). A Night jump with a swap to Day at the top (duo) travels 14.67, which also lands on the Far Dock (12..36), though the design does not rely on it (the Night to Day swap safe distance is 10, below the gap). A Day jump with a swap to Night only at the top travels 10.13 and falls short (gap 12); the swap has to come at take-off, which is what both solutions do.
- **Reset path:** a fall goes to `CP4_Pad` in Day (solo: the next jump is a correct Night flight). Cold start from `CP4_Pad`: yes.
  - Stuck or cheat: (a) A Day jump cannot cross 12 (the longest Day flight is 8.8, and 12 is above the Day impossible gap 11). (b) Walking: no floor in the gap. (c) A duo player alone on Dock4 while the partner is on the Far Dock: both still in the pair (Far Dock is in the zone); A needs Night, so the partner presses E. If the partner left the server, A is solo and uses jump-flip.
  - Hint text: section 9, Order 4.
- **Check:** solo: 10 jumps from Dock4 with the badge on Day before the jump give at least 8 landings on the Far Dock; 10 jumps with the badge on Night give 0. Duo: the Night player crosses first, then one E press lets the other cross. Touching `L4_Exit` calls `completeLevel` once.

## 7. Checkpoints

Respawn puts you 3 studs above the pad top, facing east, in the pad's `StartWorld`; inside a pair, in the world opposite your partner's (PLAN.md 3.3). This level has no lantern.

| Order | StartWorld | Position (pad centre) | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 (`CP0_Pad`) | Day | 0, 0.5, 0 | yes: walk in, jump at the Rim (second jump at worst) | CP1 (Beat 1) |
| 1 (`CP1_Pad`) | Day | 56, 8.5, 0 | yes: jump from the Rim edge in Day toward the cyan lamp | CP2 (Beat 2) |
| 2 (`CP2_Pad`) | Day | 142, 8.5, 0 | yes: same, with rising stones | CP3 (Beat 3) |
| 3 (`CP3_Pad`) | Day | 238, 23.5, 0 | yes: see a wall, jump once | CP4 (Beat 4) |
| 4 (`CP4_Pad`) | Day | 340, 23.5, 0 | yes: Day to Night flight crosses the gap | `L4_Exit` (Beat 5) |

Check: for each row, reset there with no echo, in solo, and reach the next row without help; 5 passes out of 5.

## 8. Star Shard

- **Part:** `StarShard_L4` (tags `StarShard`, `NightOnly`; `ShardId="L4"`) at (230, 25, 29), floating above `L4_Perch`, a Night-only stone 11 studs south of Dock3. Only a Night player can see or collect it. Its lamp (cyan, with a star beside it) is visible from Dock3 in both worlds, so players know something is there.
- **The tricky switch (three flips with the right start):**
  1. On Dock3 make the badge say **Day** (jump in place until it does; the dock is Both). Walk to the south edge (z about 11, x about 230) and jump south: Day to Night, Night flight 17.6, landing on the Perch (window 11..23 studs from the edge).
  2. Touch the shard. On the Perch (Night) face east and jump: Night to Day, Day flight 8.8, landing on `L4_PerchReturn` (gap 4, window 4..14).
  3. On the Return stone (Day) face north and jump: Day to Night, Night flight 17.6 over a gap of 11, landing on Dock3 (about 6 studs inside its south edge).
- **Duo:** each player collects their own shard, and nobody needs the Return stone. Both on Dock3, A in Day, B in Night: (1) B jumps south to the Perch (a pair keeps its worlds when jumping) and touches the shard. (2) B jumps north back to Dock3 with no swap: gap 11, inside the Night safe gap of 12. (3) Either presses E on Dock3: A is now Night, B Day. (4) A does steps 1 and 2. A miss only costs a respawn at `CP3_Pad`; the shard is saved the moment it is touched.
- **Numbers (verify in Studio):** Day jump (8.8) cannot reach the Perch (gap 11, Day impossible gap is 11 or more); that is why the Perch is a Night target. In duo the way back is a Night jump to Dock3 (gap 11, Night safe gap 12), so no timed swap is needed.
- **Why it is optional:** the Perch is off the route. Missing costs nothing but a respawn at `CP3_Pad`; the shard, once touched, is saved immediately (PLAN.md `onShard`).
- **Check:** a Night player touching `StarShard_L4` gets `"L4"` in `Shards` and hears `SfxShard`; a Day player cannot see or collect it; 10 attempts from Dock3 with the badge on Day give at least 8 Perch landings; 10 attempts with the badge on Night give 0.

## 9. NPC hints

NPCs are scenery models with a speech bubble (BillboardGui, visible within 20 studs, no script). Sunfolk are `DayOnly` (statues at Night); Moonfolk are `NightOnly`. Maximum 80 characters per line. Position is the NPC's feet (x, y, z).

| Who | World | Position | Text |
|---|---|---|---|
| Pip (Sunfolk) | Day | 4, 0, 6 | Welcome to Chain Bridge Canyon! Press E here to try the switch. |
| Luma (Moonfolk) | Night | 4, 0, -6 | Past the plank, jumping does the switching for you. |
| Pip (Sunfolk) | Day | 44, 0, 8 | Sun jumps are short. Moon jumps float. The Rim needs a floaty one! |
| Luma (Moonfolk) | Night | 44, 0, -8 | Look at your badge. Jump once, then once more if you need to. |
| Luma (Moonfolk) | Night | 58, 8, -4 | Gold lamp means a sun stone. Cyan lamp means a moon stone. |
| Pip (Sunfolk) | Day | 58, 8, 4 | Jump toward the lamp that is NOT your colour. |
| Pip (Sunfolk) | Day | 144, 8, 8 | Stairs now! Same rule, but each step is higher. |
| Luma (Moonfolk) | Night | 232, 23, -8 | A moon stone hides south of here. Only a floaty jump reaches it. |
| Pip (Sunfolk) | Day | 258, 23, 3 | See a wall? Jump once and it fades. Then walk right through! |
| Luma (Moonfolk) | Night | 342, 23, -6 | Twelve steps is too far for the sun. Jump from the sun and fly! |

**Hint text for the free hint and the paid hint.** The hint shows the other world's parts for 10 s (PLAN.md `HintSeconds`); here that means the stones of the other lane and the walls of the other world appear as ghosts. The text is shown with it and is chosen by the player's current checkpoint Order (stored word for word in `Shared.Hints`, PLAN 5.3). Duo uses the second column when `Mode` is `"Duo"`.

| Player's checkpoint Order | Hint text, solo (max 80 characters) | Hint text, duo (max 80 characters) |
|---|---|---|
| 0 | Jump flips your world. A Night jump is floaty and can climb the Rim. | Night player jumps the Rim, then press E and the other one climbs. |
| 1 | Jump toward the lamp whose colour is NOT the stone you stand on. | Pick different lanes. Jump, then press E at take-off. |
| 2 | Stairs rise 3 each. Same lamp rule: jump toward the other colour. | Jump first, then press E. Pressing E too early drops you! |
| 3 | If you see a wall, jump once in the pocket and it fades. | Press E when both stand in pockets. Each swap clears one wall. |
| 4 | Stand in Day, then jump. The Night flight crosses the gap. | The Night player jumps first. Then press E for the other. |

## 10. Art and audio notes

- **Mood:** airy and a little wobbly, like a rope bridge swinging in the wind; friendly, never scary. The canyon is a ring of broken stone docks held by long iron chains, with cloud sea far below.
- **Landmarks:** a huge chain bridge hanging broken across the whole canyon (decor, Both, never in a jump path); the Rim as a carved stone arch (the tall `L4_RimWall` in front, the lower Rim block behind it); gold and cyan lamps floating over every stone so the route reads at a glance; the Hall's four walls as tall gold and violet banners of stone.
- **Colours (PLAN.md 3.5 only):** Day stones `SolaraGold` with `SolaraEmber` edge trim; Night stones `LunaraIndigo` with `LunaraCyan` glow; Both docks `SolaraCream`; Day walls `SolaraTeal`; Night walls `LunaraViolet`; lamps `SolaraGold` / `LunaraCyan`; chains `UiInk` with `SolaraCream` highlights; cloud sea `SolaraCream` tinted by the per-world lighting.
- **Pair chain:** while paired, a thin Beam (cosmetic, no physics) joins the two characters; colour `LunaraStar` (art-audio.md).
- **Sounds (only those in PLAN.md 5.2):** `SfxSwitchDay` / `SfxSwitchNight` on every flip (including each jump-flip, so the sound becomes the rhythm of the level); `SfxDenied` for "Jump to switch" and "Can't switch here"; `SfxCheckpoint`; `SfxShard`; `SfxLevelDone`. Keep the music crossfade at 0.6 s even for rapid flips (PLAN.md 2.12).
- **Camera:** the +6 field-of-view pulse on every flip is part of the feel; no extra effects.

## 11. Edge cases

| # | Situation | Result |
|---|---|---|
| L4-1 | Solo presses E inside the zone | Nothing switches; flash "Jump to switch" (PLAN.md 2.8). |
| L4-2 | Solo presses E on the Start Deck or Plank (outside the zone), then walks in | Normal switch; an echo is made and does nothing (no plates in this level). Entering the zone leaves the echo where it is (PLAN.md 2.5); a respawn in its world removes it. |
| L4-3 | Second player joins while the solo player is mid-lane at, say, CP2 | Echo (if any) removed; toast "A Keeper joined! Echoes are off." The joiner spawns on Dock2 at `CP2_Pad` in Day (the checkpoint's `StartWorld`). When both are in the zone, if both are in Day the server flips the joiner, never the player already in the zone (PLAN.md 2.8). The first player's world and jumps are unchanged. |
| L4-4 | Joiner arrives and the first player is standing on a Day stone in Day | The joiner is flipped to Night on the Dock (Both). The first player is not flipped, so nothing falls. |
| L4-5 | A player leaves while the pair is mid-hop | The remaining player becomes jump-flip at once (PLAN.md E7). If they are in mid-air nothing changes; on landing the next jump flips them. Their world stays whatever it was, and since stones alternate, the next stone matches. |
| L4-6 | Duo, one player presses E while the partner stands on a lane stone | Both swap; the partner's stone vanishes and they fall to the sea and respawn at their checkpoint. Intended funny moment; the "Wait!" button exists for this. |
| L4-7 | Duo, both press E within 0.5 s | First swaps both; the second is inside the shared cooldown and ignored (PLAN.md E13). |
| L4-8 | Duo swap blocked because one player stands inside a wall's place | Neither switches; both get "Can't switch here"; the server retries nothing (a player key press only). |
| L4-9 | Players at different checkpoints, for example A at CP2 and B at CP4 | Allowed (PLAN.md E8). Both are in the zone so they stay paired: a swap flips both. Each respawns at their own checkpoint in the world opposite the partner's. Either touching `L4_Exit` ends the level for both. |
| L4-10 | Duo, B falls and respawns while A is mid-hop | B arrives in the world opposite A's, on a Both dock. A's hop is unchanged. |
| L4-11 | Jump-flip blocked (the destination world has a solid part overlapping the box) | The jump happens, the flip does not, flash "Can't switch here". Only possible near the Hall walls. |
| L4-12 | Solo player on a Day stone walks off the edge without jumping | No flip; they fall in Day, `CloudSea` sends them to the checkpoint. |
| L4-13 | Level Select chooses Level 4 | `resetLevel(4)`: no movers or latches; everyone at `CP0_Pad`. |
| L4-14 | Mobile auto-jump | Auto-jump would flip the world without the player pressing jump. Prevented by `StarterPlayer.AutoJumpEnabled = false` (PLAN.md 5.1, verify V25). |

## 12. Done checks

1. Server start prints `[Shared] self-test ok` and no builder warning for Level 4 (section 5 check).
2. Solo jump-flip: standing on `L4_Dock1`, 10 jumps give exactly 10 world flips (PLAN.md 2.8 check) and `#workspace.Echoes:GetChildren() == 0` after each.
3. Pair swap: 2-player test in the zone, A presses E 5 times 0.6 s apart: after each press `A.World ~= B.World` and both changed (PLAN.md 2.8 check).
4. Beat 1 solo: 10 jumps at `L4_RimWall` with the badge on Day before the jump give 10 landings on the wall top or the Rim; badge on Night gives 0. 10 Night jumps from Dock1's last open floor (x 46) aimed at `L4_B2_R1` or `L4_B2_L1` never land on either (they must fall short, section 6 Beat 1 stuck-or-cheat (c)).
5. Beat 1 duo: B climbs, E pressed once, A climbs; 3 of 3 runs.
6. Beat 2 solo: 3 of 3 north-lane and 3 of 3 south-lane crossings from `CP1_Pad` to `CP2_Pad` with 0 respawns.
7. Beat 2 duo: 3 of 3 crossings in separate lanes with 0 respawns, using "jump, then E" within 0.35 s.
8. Beat 3 solo and duo: 3 of 3 crossings each from `CP2_Pad` to `CP3_Pad` with 0 respawns; a Night jump from Dock2 aimed at Dock3 never lands (10 tries).
9. Beat 4 solo: `CP3_Pad` to `CP4_Pad` with exactly 4 jump-flips and 0 respawns; 10 Night jumps against Wall 1 never clear its top.
10. Beat 4 duo: exactly 4 swaps, 0 respawns; swapping while standing inside Wall 1's place is refused for both players.
11. Beat 5 solo: 10 jumps from Dock4 with the badge on Day give at least 8 landings; with the badge on Night, 0. Beat 5 duo: the Night player crosses without a swap, the other crosses after one E.
12. Shard: the three-hop loop gives `"L4"` in `Shards`; rejoining shows `"L4"` and the shard is invisible to that player (PLAN.md 5.7 check).
13. Seesaw ruler (section 6) averages are within 1 stud of the hop table; otherwise update the table and the stone sizes.
14. Cold start: for each checkpoint in section 7, reset there in solo and reach the next one; 5 of 5 pass.
15. Leave/join: a partner leaving in the zone makes the remaining player jump-flip within 0.3 s; a joiner into the zone is flipped, not the player already there (L4-3, L4-5).
16. **Full solo run:** from `CP0_Pad` to `L4_Exit`, no Skip and no hint, in 9 minutes or less; the team arrives at Level 5 Order 0 within 3 s.
17. **Full duo run:** two players from `CP0_Pad` to `L4_Exit` in 8 minutes or less; both arrive at Level 5 Order 0 within 3 s of each other.

## Requests to the manager

None open. Resolved in PLAN.md: hint text by Order and `Mode` in `Shared.Hints` (5.3, 5.4); non-solid pads and sea (3.4); the partner flips only when the server sets `World`, and the Seesaw ruler is run in M8 (2.8, 3.1, verify V28); `AutoJumpEnabled = false` (5.1, verify V25); one jump-flip per take-off (2.8, verify V7); non-solid lamps, chains and NPCs never block (2.3, 5.5); falling below the zone breaks the pair and respawning inside re-forms it (2.8).

## Change log, 14 November 2026 (measured jump numbers)

PLAN.md 3.1 now holds the measured numbers (Day jump 7.27, Night 14.65; longest flat flight 8.8 and 17.6; Day blocking height 11, Night 18; Day impossible gap 11, Night 20). This table lists every part and sentence of this file that changed because of them. Nothing else changed: puzzles, beats, part names, tags and attributes are the same, and one part was added.

| What | Old value | New value | Why |
|---|---|---|---|
| Part `L4_RimWall` (section 4.1) | did not exist | Both, size 4, 13, 40 at (48, 4.5, 0): x 46..50, y -2..11, z -20..20, top 11 | The 8-tall Rim no longer stops a Day player (Day gets onto 8; grey zone 6 to 10). The wall must be exactly 11: the Day blocking height and the most a Night jump may be required to climb. Putting it in front of the Rim, instead of raising the Rim to 11, keeps the Rim top, `CP1_Pad`, every Beat 2 stone and Dock2 at y 8, so no other row changes and no hop becomes a 3-stud drop (a Night drop of 3 flies about 18.4 and would overshoot the 12-deep first Night stone) |
| `L4_Rim` notes | "an 8-stud wall face on Dock1's side" | block behind the wall, west face fully covered, still the launch edge x 62; "the Rim" means wall plus block | The Rim's 8-stud face is no longer what blocks Day players |
| Beat 1 goal, solo steps 2, 4, 5, duo steps 2 and 4, check | climb the Rim wall at x about 48, land on the Rim | climb `L4_RimWall` (stand at x about 43), land on its top or on the Rim, then walk onto the Rim and `CP1_Pad` | The wall is now the thing that is climbed |
| Beat 1 numbers | Rim 8 tall; Day highest ledge 5 and jump 6.37, so 8 cannot be climbed; Night highest 11, jump 12.74 | wall 11 tall; Day gets onto 9 at most and 10 fails, so 11 blocks (the Day blocking height); Night required climb 11, highest reachable 16, jump 14.65; the Rim 8 is never in front of a Day player (wall cover, way around 20 or more against the Day impossible gap 11) | Old reasoning used the old jump numbers and a grey-zone height |
| Beat 1 stuck-or-cheat (b) | "Climbing in Day: impossible (8 > 5)" | impossible: wall 11 is the Day blocking height, way around 20 or more | Day climbs 8 easily; 11 is the blocking figure |
| Beat 1 stuck-or-cheat (c) and Done check 4 | nearest stone 16 studs from Dock1's edge (x 50); Night flight landing 8 up about 13.1, apex 12.74 | last open floor x 46; nearest stones 20 (`R1`, a Day stone) and 22 (`L1`) away; longest flight landing 8 up about 14.6, apex 14.65; fall short by more than 5. Added: a perfect Night jump from the wall top just reaches `L1` (about 18.4 against 18), harmless and never needed | The wall now sits on Dock1's east end, and the Night numbers changed |
| Section 6 opening sentence | "come from the PLAN.md 3.1 formulas" | measured flat flights; rising and timed-swap figures computed from take-off speed about 53.5 and checked against the two measured swaps | The formulas under-read by about 14% (PLAN.md 3.1) |
| Hop table, solo | Day 8.15 flat, 7.05 if +3 up; Night 16.3 flat, 15.3 if +3 up | Day 8.8 / 7.7; Night 17.6 / 16.5 | Measured flights; +3 up recomputed |
| Hop table, duo Night to Day | 9.6 / 10.9 / 12.5 flat; 11.8 if +3 up at 0.35 s | 10.2 / 11.5 / 13.1 flat; 9.4 / 10.7 / 12.4 if +3 up | Recomputed; matches the measured 14.67 swap at the top within 0.1 |
| Hop table, duo Day to Night | 13.3 / 10.9 / 8.7 flat; 12.0 / 9.3 / 7.3 if +3 up | 13.6 / 11.1 / 8.7 flat; 12.5 / 9.7 / 7.4 if +3 up | Recomputed, then 0.8 taken off because the measured swap at the top (10.13) came out 0.8 under the computed figure |
| Hop table, notes below it | "every value from 7.3 to 16.3 stays inside the stone windows" | "7.4 to 17.6"; added the gap-against-safe-number sentence (4 and 6 against safe 10 and 7) and the two thin margins (Night landing leaves 0.4; a Night to Day swap later than about 0.4 s overshoots a Day stone) | New numbers, and the margins shrank |
| Beat 2 numbers: "tops all at y 8" | tops all at y 8 | same, plus "the Rim and Dock2 are 8 too, so every hop is flat" | Makes the flat-hop assumption explicit after the wall change |
| Beat 2 stuck-or-cheat (b) | longest flight 16.3, stone after next starts 20 or more (window ends at 18), cannot skip | solo cannot skip; duo no-swap flights 8.8 and 17.6 against 22 (Day) and 20 (Night impossible gap); one exception stated: `L3` to Dock2 is 18, a Night grey-zone gap, harmless and never needed | The old claim was false for `L3` to Dock2 (18, not 20) and the figures changed |
| Beat 3 numbers | +3 travel Day 7.05 to 11.8, Night 7.3 to 15.3 | Day 7.7 to 12.4, Night 7.4 to 16.5 | Hop table |
| Beat 3 reset path | drop to `CloudSea` 26 to 30 studs | 21 to 30 studs | Stone tops 11 to 20 above the sea top at y -10 give 21 to 30; the old figure disagreed with the part tables |
| Beat 3 stuck-or-cheat (b) | "rise 15 is above the Night climb limit 11, and the gap is 68" | the gap 68 against the Night impossible gap 20; the rise of 15 is named as a grey-zone height the design does not rely on | Night gets onto 16, so a rise of 15 is not blocked |
| Beat 4 numbers | wall that stops you 16 in Night and 9 in Day; way around over 20 against the Night flight 16.3 | 18 in Night (highest reachable 16) and 11 in Day; way around 8 + 4 + 8 = 20 or more (the Night impossible gap) against the Night flight 17.6. Walls stay 18 tall | PLAN.md 3.1 blocking heights and measured flight |
| Beat 4 stuck-or-cheat (b) | Night jump height 12.74 | Night jump height 14.65 and highest ledge 16 | Measured |
| Beat 5 solo steps and duo step 1 | Night flight 16.3, Day flight 8.15 | 17.6 and 8.8 | Measured |
| Beat 5 numbers | Night swap-at-top 13.9; Day swap-at-top 9.8 falls short | 14.67 (noted as not relied on, because the swap safe distance 10 is below the gap 12); 10.13 falls short, swap must come at take-off | Measured swap numbers and the safe swap figures |
| Beat 5 stuck-or-cheat (a) | 8.15 + take-off tolerance < 11 | longest Day flight 8.8, gap 12 above the Day impossible gap 11 | Measured |
| Section 8 shard steps 1 to 3 and numbers | Night flight 16.3, Day flight 8.15, lands about 5 studs inside Dock3 | 17.6, 8.8, about 6 studs inside (17.6 minus the gap 11) | Measured |
| `L4_Perch` notes | Day reach is 8.15 | Day reach is 8.8 (gap 11 still equals the Day impossible gap) | Measured |
| Section 2 teaches | Day 8 studs far, Night 16 studs far | about 9 and about 17 | Measured |
| Layout legend, top-down sketch and side view | no wall | `W` / `RimWall (x 46..50)` added | New part |
| Section 10 landmark | the Rim as a carved stone arch | the arch is the tall wall in front with the lower Rim block behind it | New part |
