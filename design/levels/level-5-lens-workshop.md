# Level 5: Lens Workshop

Two places since 20 Nov 2026 (PLAN.md 2.15, M21).

Follows PLAN.md section 6 (template). Constants come from PLAN.md section 3; the Portal Lens rules are PLAN.md 2.14; the two places are PLAN.md 2.15. **Level origin** = the floor top under the centre of `CP0_Pad`. East = +X, North = -Z, up = +Y. Positions are part centres relative to the level origin; in the real map add `(2400, 0, 0)` (PLAN.md M18). All Level 5 parts live in `Workspace.Levels.Level5`. Words: **place** (everything one world has: the Day place "Solara meadow", the Night place "Lunara ruins"), **switch spot** (a spot where both places have ground and nothing solid is in the 2.3 box), **hop** (one jump between two Night stones). Written 19 Nov 2026 and rewritten 20 Nov 2026 without Studio: every number is worked out from PLAN.md 3.1, 2.14 and 2.15, nothing here has been played yet (**verify in Studio**).

## M24 island (24 Nov 2026)

The level is now an open island (PLAN.md 2.16, M24). Sections 3 to 8 below describe the old corridor build and are kept for history; where they differ, this section wins. Shared layout (hub, moat pair, site pads, towers, beacons, seal gates, exit, shard pillar): PLAN.md M24. Positions are relative to the level origin.

- **Hub.** Take the Lens; `Hub_Far` first, press E, then `Hub_Near`; walk through to the plain.
- **Site A.** `Stack_A` (NightOnly, 36 wide, top at y 0, centre (30, -37, -176)) is only there at night. Night portal on `Panel_A_Far` (on the stack), Day portal on `Panel_A_Near` (30, 0, -108); go through to the stack and press `PlateSeal_A` (Night, (30, 0, -166)) -> `L5_SealA`.
- **Site B.** `Cube_B` (Day, (264, 1.5, 104)). Portals on `Panel_B_Near` (280, 0, 88) and `Panel_B_Far` (332, 20, 88, on the mesa); carry the cube through into Night and set it on `PlateSeal_B` (Night, (348, 20, 72)) -> `L5_SealB`.
- **Site C.** `Emitter_C` (Night, (240, 0, -150)) shoots east at `Panel_C_Beam` (270, 0, -150); the beam leaves `Panel_C_Out` (300, 0, -190) north to `Receiver_C` (Day, (300, 0, -224)) -> `L5_SealC`.
- **Star Shard.** `StarShard_L5` on the ledge of `ShardPillar`: portals on `Panel_Shard_Low` and `Panel_Shard_High`.

## 1. Summary

New idea: **the Portal Lens.** Shoot a Day portal while in Day and a Night portal while in Night; walk into one and you come out of the other, in the other portal's world. Location: the Lens Workshop, seen as two places over the cloud sea: by day a sunny meadow of grass lawns, sandstone walls and wooden decks; by night the ruins of the workshop, slate stepping stones, marble slabs, broken basalt walls and a glass bridge. Every brass lens panel exists in one place only. Beats: 5. Target time: **solo 6 to 8 minutes, duo 5 to 6 minutes** (first-time players).

## 2. Teaches

- Take the Lens (it is in the Backpack on arrival), equip it with 1, shoot a brass lens wall; a pair on one floor: Beat 1. Each brass panel shows in one world only, so you shoot it in that world.
- A pair across a gap that no jump crosses: Beat 2.
- The portal you come out of decides your world: walk through into Night without pressing E, onto an island that only exists in Night: Beat 3.
- A cube carried through the pair changes world with you and holds a plate in its new world: Beat 4.
- A laser of one world goes through the pair and lights a receiver of the other: Beat 5.
- Optional: a portal high on a wall takes you where no jump reaches: Star Shard.

## 3. Layout

Two places over the same strip, x -8 to 302, corridor z -6..6. Every floor top is y 0. Chasm 1 is x 50..74 in both places; chasm 2 is x 130..154 (Night) and x 130..164 (Day). The cloud sea (Day) and the star sea (Night) top y -10. Brass lens panels (`PortalWall`, 8 wide, y 0..8) stand in the north wall (z -7, face +Z, "N") or the south wall (z 7, face -Z, "S") of the place they belong to, each with a header above.

```
 DAY PLACE "Solara meadow" (Grass lawns, Sandstone walls 18 tall, Brick headers, WoodPlanks decks)
 x:  -8  -6     12  20     34      50 ~~~~~ 74 78  86        116 124 130 ~~~~~~~ 164     180  190 200 ~~ 230 232  250   270 278    288 290 300
 N:   |  ###WallN_A1#[P1]##WallN_A2#        [P2B]###WallN_B1####[P3A](open)      ##C1#[P4A]#C2       |    ##E1##[R5]##E2##
      W  [========== Floor_A ==========]    [============ Floor_B =========]    [Landing_3][Floor_C1]  B  [======= Lawn_E =======]D  E  W
 S:   |   (open meadow edge)                (open)  [+++ Boardwalk_B +++]                               |    ##E1##[P5B]##E2##
          CP0 (x 0)        CP1 (x 36)              CP2 (x 92)                     CP3 (x 172)            CP4 (x 236)            Door_5 (289), ExitPortal (296)
          BEAT 1: BENCH    BEAT 2: ACROSS ->       BEAT 3 ->                      BEAT 4: CUBE (Cube_4)   BEAT 5: BEAM
 B = L5D_Barrier_4 (x 230..232, z -20..20). W = west and east end walls. Day has no ground at x 50..74, 130..164, 200..232.

 NIGHT PLACE "Lunara ruins" (Slate stones, Marble slabs, Basalt walls 18 to 30 tall, Marble headers, Glass bridge)
 x:  -7 -5  5 8  18 20  31 33 39 41  50 ~~~~~~~ 78        98  108 112   130 ~~ 154      180 188  200       226 229 252 ~~~~~~~~~~~ 290 292
 N:   |      (spire)           ##A1  [P2A]A2        ##B1[ShardWall+P_S]B2              C1[P3B]C2              ######G1######[P5A]G2
      W [S1] [S2] [ S3 ] [S4] [ S5 ]          [ Slab_B1 ][B2]  [ Slab_B3 ]    [ Island_N ][Walk][Dais][ Bridge_N ][Terrace_4]  (void)     B
 S:   |              A1[P1S]A2                                                                   C1[P4B]#######G1########(Emitter_5)
          CP0             CP1                     CP2  ShardLedge (y 20)                CP3   PlateNight_4      Gate_4 CP4
 B = L5N_Barrier_5 (x 290..292, z -20..20). Night has no ground at x 50..78, 130..154 and east of x 252.
```

Beat ranges: 1 = Bench (x -6..40), 2 = Across (x 40..92), 3 = Into Night (x 92..180), 4 = Cube (x 180..236), 5 = Beam (x 236..300).

How the places differ, in one line each:
- **Beat 1 and 2 (x -6..50):** Day is one wide lawn with a sandstone north wall; Night is five slate stepping stones with 2 to 3 stud hops and broken basalt pieces round the Night panels.
- **Floor B (x 74..130):** Day is a lawn with a long sandstone wall and a wooden viewing deck to the south; Night is three marble slabs (a 4-stud hop between the second and third) under the tall shard ruin.
- **Island and cube yard (x 154..200):** Night has the island, a granite walk and a marble dais with the plate; Day has no island, only a wooden landing round CP3 and the lawn with the sun cube.
- **Bridge and Beam (x 200..300):** Night has the glass bridge, the gate and a short granite terrace that ends at x 252; Day has no bridge, a brick barrier west of CP4 and a long lawn to the exit with its door.

## 4. Parts list

Folder attributes: `LevelIndex=5`, `Title="Lens Workshop"`, `KillY=-50` (sea top y -10 minus 40).

Builder rules: plates are half-sunk (centre y = floor top); checkpoint pads, the exit and both seas are `CanCollide = false`; pads face east. A lens panel (`PortalWall`, 8 x 8 x 2, y 0..8) has a header above it: Day headers 8 x 10 x 2 (y 8..18), Night headers 8 x 14 x 2 (y 8..22). Every wall of either place is at least 18 tall, so no jump reaches its top, also not with a switch in the air (the highest reach anywhere is the Night ledge 16, PLAN.md 3.1). Materials are set by BuildLevels (`mat` in `part`); the colours are PLAN.md 3.5 names. Kept parts (read by `L5Beats`, `M18Check` or `M21Check`) keep their name, size and position; only their world tag and look change.

### 4.1 Kept parts (mechanisms, checkpoints, the exit, the floors the checks read)

| Name | World | Material | Colour | Size (X, Y, Z) | Position | Tags | Attributes | Notes |
|---|---|---|---|---|---|---|---|---|
| Floor_A | Day | Grass | SolaraTeal | 56, 2, 12 | 22, -1, 0 | DayOnly | | kept; x -6..50 |
| Floor_B | Day | Grass | SolaraTeal | 56, 2, 12 | 102, -1, 0 | DayOnly | | kept; x 74..130 |
| Floor_C1 | Day | Grass | SolaraTeal | 20, 2, 12 | 190, -1, 0 | DayOnly | | kept; x 180..200. Day, because the Day cube rests on it (server physics, 2.14) |
| Island_N | Night | Slate | LunaraViolet | 26, 2, 12 | 167, -1, 0 | NightOnly | | kept; x 154..180 |
| Bridge_N | Night | Glass | LunaraCyan | 26, 2, 12 | 213, -1, 0 | NightOnly | | kept; x 200..226 |
| Panel_1 | Day | Metal | SolaraEmber | 8, 8, 2 | 16, 4, -7 | PortalWall, DayOnly | | N; Beat 1 |
| Panel_1S | Night | Metal | SolaraEmber | 8, 8, 2 | 26, 4, 7 | PortalWall, NightOnly | | S; Beat 1 |
| Panel_2A | Night | Metal | SolaraEmber | 8, 8, 2 | 44, 4, -7 | PortalWall, NightOnly | | N; Beat 2, near side |
| Panel_2B | Day | Metal | SolaraEmber | 8, 8, 2 | 82, 4, -7 | PortalWall, DayOnly | | N; Beat 2, far side |
| Panel_3A | Day | Metal | SolaraEmber | 8, 8, 2 | 120, 4, -7 | PortalWall, DayOnly | | N; Beat 3, Floor B |
| Panel_3B | Night | Metal | SolaraEmber | 8, 8, 2 | 162, 4, -7 | PortalWall, NightOnly | | N; Beat 3, on the island |
| Panel_4A | Day | Metal | SolaraEmber | 8, 8, 2 | 186, 4, -7 | PortalWall, DayOnly | | N; Beat 4 |
| Panel_4B | Night | Metal | SolaraEmber | 8, 8, 2 | 194, 4, 7 | PortalWall, NightOnly | | S; Beat 4 |
| Panel_5A | Night | Metal | SolaraEmber | 8, 8, 2 | 244, 4, -7 | PortalWall, NightOnly | | N; Beat 5, where the beam hits |
| Panel_5B | Day | Metal | SolaraEmber | 8, 8, 2 | 274, 4, 7 | PortalWall, DayOnly | | S; Beat 5, across from the receiver |
| Panel_S | Night | Metal | SolaraEmber | 8, 8, 2 | 102, 24, -7 | PortalWall, NightOnly | | y 20..28, shard |
| ShardWall | Night | Basalt | LunaraViolet | 8, 20, 2 | 102, 10, -7 | NightOnly | | under Panel_S, y 0..20 |
| ShardCap | Night | Basalt | LunaraViolet | 8, 2, 2 | 102, 29, -7 | NightOnly | | above Panel_S |
| ShardLedge | Night | Marble | LunaraStar | 8, 2, 6 | 102, 19, -3 | NightOnly | | x 98..106, z -6..0, top y 20 |
| StarShard_L5 | Night | Neon | LunaraStar | 2, 2, 2 | 102, 22, -3 | StarShard, NightOnly | ShardId="L5" | `CanCollide = false` |
| Cube_4 | Day | Metal (`DD_Cube`) | SolaraGold | 3, 3, 3 | 186, 1.5, 3 | Cube, DayOnly | | the sun cube, M20 look and light |
| PlateNight_4 | Night | SmoothPlastic | LunaraCyan | 6, 1, 6 | 194, 0, -2 | Plate, NightOnly | Signal="L5_Gate" | x 191..197, z -5..1, half-sunk in `L5N_Dais_C` |
| Gate_4 | Night | Marble | LunaraStar | 2, 18, 12 | 229, 9, 0 | Mover, NightOnly | Signal="L5_Gate", MoveOffset=(0,-20,0), MoveTime=1, Latch=false | open only while the plate is pressed |
| Emitter_5 | Night | Neon | LunaraViolet | 2, 2, 2 | 244, 3.5, 6.9 | LaserEmitter, NightOnly | | in `L5N_WallS_G1`, LookVector -Z (north) |
| Receiver_5 | Day | SmoothPlastic | SolaraGold | 8, 8, 2 | 274, 4, -7 | LaserReceiver, DayOnly | Signal="L5_Exit" | N, `L5D_Header_R5` above |
| Door_5 | Day | WoodPlanks | SolaraGold | 2, 18, 12 | 289, 9, 0 | Mover, DayOnly | Signal="L5_Exit", MoveOffset=(0,-20,0), MoveTime=2, Latch=true | |
| ExitPortal | Both | Neon | SolaraGold | 2, 8, 8 | 296, 4, 0 | Exit | NeedsLantern=false | `CanCollide = false`, Transparency 0.3 |
| CP0_Pad | Both | SmoothPlastic | SolaraGold | 8, 1, 8 | 0, 0.5, 0 | Checkpoint | Order=0, StartWorld="Day" | `CanCollide = false`, faces east |
| CP1_Pad | Both | SmoothPlastic | SolaraGold | 8, 1, 8 | 36, 0.5, 0 | Checkpoint | Order=1, StartWorld="Day" | |
| CP2_Pad | Both | SmoothPlastic | SolaraGold | 8, 1, 8 | 92, 0.5, 0 | Checkpoint | Order=2, StartWorld="Day" | |
| CP3_Pad | Both | SmoothPlastic | SolaraGold | 8, 1, 8 | 172, 0.5, 0 | Checkpoint | Order=3, StartWorld="Night" | |
| CP4_Pad | Both | SmoothPlastic | SolaraGold | 8, 1, 8 | 236, 0.5, 0 | Checkpoint | Order=4, StartWorld="Night" | |

Removed (were Both): `Floor_C2`, `Wall_W`, `Wall_E`, every `WallN` and `WallS` run, every `Header_*`, `Wall_RecvBack` (it closed the receiver's hole in a Both wall; the Night place has no wall there) and the Both `CloudSea` (now Day only, below).

### 4.2 Day place, "Solara meadow"

All `DayOnly`. Walls are 2 thick and 18 tall (y 0..18). The north wall of Floor B ends at x 124 (the east edge of `L5D_Header_3A`), 30 short of the island, on purpose (section 8).

| Name | World | Material | Colour | Size (X, Y, Z) | Position | Tags | Attributes | Notes |
|---|---|---|---|---|---|---|---|---|
| L5D_Boardwalk_B | Day | WoodPlanks | SolaraGold | 30, 1, 6 | 102, -0.5, 9 | DayOnly | | x 87..117, z 6..12, top 0; a viewing deck south of Floor B |
| L5D_Landing_3 | Day | WoodPlanks | SolaraGold | 16, 1, 10 | 172, -0.5, 0 | DayOnly | | x 164..180, z -5..5, top 0; Day ground at CP3 |
| L5D_Lawn_E | Day | Grass | SolaraTeal | 68, 2, 12 | 266, -1, 0 | DayOnly | | x 232..300 |
| L5D_WallW | Day | Sandstone | SolaraCream | 2, 18, 12 | -7, 9, 0 | DayOnly | | west end |
| L5D_WallE | Day | Sandstone | SolaraCream | 2, 18, 12 | 301, 9, 0 | DayOnly | | east end |
| L5D_WallN_A1 | Day | Sandstone | SolaraCream | 18, 18, 2 | 3, 9, -7 | DayOnly | | x -6..12 |
| L5D_WallN_A2 | Day | Sandstone | SolaraCream | 14, 18, 2 | 27, 9, -7 | DayOnly | | x 20..34; the plain wall of the Beat 1 check |
| L5D_WallN_B1 | Day | Sandstone | SolaraCream | 30, 18, 2 | 101, 9, -7 | DayOnly | | x 86..116 (in Night the shard ruin stands here) |
| L5D_WallN_C1 | Day | Sandstone | SolaraCream | 8, 18, 2 | 178, 9, -7 | DayOnly | | x 174..182 |
| L5D_WallN_C2 | Day | Sandstone | SolaraCream | 10, 18, 2 | 195, 9, -7 | DayOnly | | x 190..200 |
| L5D_Barrier_4 | Day | Brick | SolaraCream | 2, 18, 40 | 231, 9, 0 | DayOnly | | x 230..232, z -20..20, touching `Gate_4`'s east face (section 11) |
| L5D_WallN_E1 | Day | Sandstone | SolaraCream | 20, 18, 2 | 260, 9, -7 | DayOnly | | x 250..270 |
| L5D_WallN_E2 | Day | Sandstone | SolaraCream | 22, 18, 2 | 289, 9, -7 | DayOnly | | x 278..300, beside `Door_5` |
| L5D_WallS_E1 | Day | Sandstone | SolaraCream | 20, 18, 2 | 260, 9, 7 | DayOnly | | x 250..270 |
| L5D_WallS_E2 | Day | Sandstone | SolaraCream | 22, 18, 2 | 289, 9, 7 | DayOnly | | x 278..300, beside `Door_5` |
| L5D_Header_1 | Day | Brick | SolaraCream | 8, 10, 2 | 16, 13, -7 | DayOnly | | above Panel_1 |
| L5D_Header_2B | Day | Brick | SolaraCream | 8, 10, 2 | 82, 13, -7 | DayOnly | | above Panel_2B |
| L5D_Header_3A | Day | Brick | SolaraCream | 8, 10, 2 | 120, 13, -7 | DayOnly | | above Panel_3A |
| L5D_Header_4A | Day | Brick | SolaraCream | 8, 10, 2 | 186, 13, -7 | DayOnly | | above Panel_4A |
| L5D_Header_5B | Day | Brick | SolaraCream | 8, 10, 2 | 274, 13, 7 | DayOnly | | above Panel_5B |
| L5D_Header_R5 | Day | Brick | SolaraCream | 8, 10, 2 | 274, 13, -7 | DayOnly | | above Receiver_5 |
| CloudSea | Day | SmoothPlastic | SolaraCream | 400, 1, 140 | 150, -10.5, 0 | Hazard, DayOnly | | top y -10, `CanCollide = false`, Transparency 0.2 |

### 4.3 Night place, "Lunara ruins"

All `NightOnly`. Walls are 2 thick and 18 to 30 tall.

| Name | World | Material | Colour | Size (X, Y, Z) | Position | Tags | Attributes | Notes |
|---|---|---|---|---|---|---|---|---|
| L5N_Stone_1 | Night | Slate | LunaraIndigo | 10, 2, 8 | 0, -1, 0 | NightOnly | | x -5..5, z -4..4 (CP0) |
| L5N_Stone_2 | Night | Slate | LunaraIndigo | 10, 2, 7 | 13, -1, -0.5 | NightOnly | | x 8..18, z -4..3 |
| L5N_Stone_3 | Night | Slate | LunaraIndigo | 11, 2, 8 | 25.5, -1, 2 | NightOnly | | x 20..31, z -2..6 (in front of Panel_1S) |
| L5N_Stone_4 | Night | Slate | LunaraIndigo | 6, 2, 8 | 36, -1, -1 | NightOnly | | x 33..39, z -5..3 (CP1) |
| L5N_Stone_5 | Night | Slate | LunaraIndigo | 9, 2, 9 | 45.5, -1, -1.5 | NightOnly | | x 41..50, z -6..3 (in front of Panel_2A) |
| L5N_Slab_B1 | Night | Marble | LunaraStar | 20, 2, 10 | 88, -1, -1 | NightOnly | | x 78..98, z -6..4 (CP2) |
| L5N_Slab_B2 | Night | Marble | LunaraStar | 10, 2, 12 | 103, -1, 0 | NightOnly | | x 98..108, z -6..6, under ShardLedge; touches B1 |
| L5N_Slab_B3 | Night | Marble | LunaraStar | 18, 2, 10 | 121, -1, 1 | NightOnly | | x 112..130, z -4..6 |
| L5N_Walk_C | Night | Granite | LunaraIndigo | 8, 2, 8 | 184, -1, 0 | NightOnly | | x 180..188, z -4..4 |
| L5N_Dais_C | Night | Marble | LunaraStar | 12, 2, 12 | 194, -1, 0 | NightOnly | | x 188..200; holds PlateNight_4 |
| L5N_Terrace_4 | Night | Granite | LunaraIndigo | 26, 2, 12 | 239, -1, 0 | NightOnly | | x 226..252 (CP4), ends 36 short of Door_5 |
| L5N_WallW | Night | Basalt | LunaraViolet | 2, 24, 8 | -6, 12, 0 | NightOnly | | x -7..-5, z -4..4 |
| L5N_WallS_A1 | Night | Basalt | LunaraViolet | 8, 22, 2 | 18, 11, 7 | NightOnly | | x 14..22 |
| L5N_WallS_A2 | Night | Basalt | LunaraViolet | 4, 26, 2 | 32, 13, 7 | NightOnly | | x 30..34 |
| L5N_WallN_A1 | Night | Basalt | LunaraViolet | 4, 24, 2 | 38, 12, -7 | NightOnly | | x 36..40 |
| L5N_WallN_A2 | Night | Basalt | LunaraViolet | 2, 20, 2 | 49, 10, -7 | NightOnly | | x 48..50 |
| L5N_WallN_B1 | Night | Basalt | LunaraViolet | 6, 24, 2 | 95, 12, -7 | NightOnly | | x 92..98 |
| L5N_WallN_B2 | Night | Basalt | LunaraViolet | 4, 30, 2 | 108, 15, -7 | NightOnly | | x 106..110 |
| L5N_WallN_C1 | Night | Basalt | LunaraViolet | 4, 22, 2 | 156, 11, -7 | NightOnly | | x 154..158 |
| L5N_WallN_C2 | Night | Basalt | LunaraViolet | 6, 26, 2 | 169, 13, -7 | NightOnly | | x 166..172 |
| L5N_WallS_C1 | Night | Basalt | LunaraViolet | 4, 22, 2 | 188, 11, 7 | NightOnly | | x 186..190 |
| L5N_WallN_G1 | Night | Basalt | LunaraViolet | 40, 18, 2 | 220, 9, -7 | NightOnly | | x 200..240, along the bridge and past the gate |
| L5N_WallN_G2 | Night | Basalt | LunaraViolet | 4, 18, 2 | 250, 9, -7 | NightOnly | | x 248..252 |
| L5N_WallS_G1 | Night | Basalt | LunaraViolet | 54, 18, 2 | 225, 9, 7 | NightOnly | | x 198..252; Emitter_5 sits in it |
| L5N_Barrier_5 | Night | Basalt | LunaraViolet | 2, 24, 40 | 291, 12, 0 | NightOnly | | x 290..292, z -20..20, touching `Door_5`'s east face (section 11) |
| L5N_Spire_1 | Night | Basalt | LunaraViolet | 4, 32, 4 | 10, 6, -16 | NightOnly | | y -10..22, scenery out of reach |
| L5N_Spire_2 | Night | Basalt | LunaraViolet | 5, 40, 5 | 88, 10, -15 | NightOnly | | y -10..30 |
| L5N_Spire_3 | Night | Basalt | LunaraViolet | 4, 36, 4 | 212, 8, 16 | NightOnly | | y -10..26, south of the bridge |
| L5N_Spire_4 | Night | Basalt | LunaraViolet | 6, 44, 6 | 262, 12, -14 | NightOnly | | y -10..34, the landmark of Beat 5 |
| L5N_Header_1S | Night | Marble | LunaraStar | 8, 14, 2 | 26, 15, 7 | NightOnly | | above Panel_1S |
| L5N_Header_2A | Night | Marble | LunaraStar | 8, 14, 2 | 44, 15, -7 | NightOnly | | above Panel_2A |
| L5N_Header_3B | Night | Marble | LunaraStar | 8, 14, 2 | 162, 15, -7 | NightOnly | | above Panel_3B |
| L5N_Header_4B | Night | Marble | LunaraStar | 8, 14, 2 | 194, 15, 7 | NightOnly | | above Panel_4B |
| L5N_Header_5A | Night | Marble | LunaraStar | 8, 14, 2 | 244, 15, -7 | NightOnly | | above Panel_5A |
| L5N_StarSea | Night | SmoothPlastic | LunaraIndigo | 400, 1, 150 | 150, -10.5, 0 | Hazard, NightOnly | | top y -10, `CanCollide = false`, Transparency 0.2 |

No twins: checked row by row, no Day part has the size and position of a Night part (the two seas differ in Z, 140 and 150).

### 4.4 Switch spots

At each spot both places have ground with top y 0, so the 2.3 box (root 3 above the floor top, y 0.7..5.3, 2 wide and 1.2 deep, either way round) meets no floor. The distance is to the nearest solid part of either place that rises above y 0.7.

| Spot (x, z) | Why a switch is expected there | Day ground | Night ground | Why the 2.3 box is clear in both |
|---|---|---|---|---|
| 0, 0 | CP0 | Floor_A (Grass lawn) | L5N_Stone_1 (Slate) | end walls at x -6 (Day) and -5 (Night): 5 away |
| 16, 0 | Beat 1, E after the Day shot | Floor_A | L5N_Stone_2 | Panel_1 and Day walls at z -6 or beyond, Night wall at z 6: 5 away |
| 36, 0 | CP1; Beat 2, E between the shots | Floor_A | L5N_Stone_4 | L5N_WallN_A1 at z -6: 5 away |
| 42, 0 | Beat 2 run-up (L5Beats switches here) | Floor_A | L5N_Stone_5 | nearest wall z -6: 5 away |
| 82, -3.5 | Beat 2 arrival out of Panel_2B (L5Beats switches here) | Floor_B | L5N_Slab_B1 | Panel_2B face z -6: 1.9 away (Day, the world being left); no Night part within 6 |
| 92, 0 | CP2 | Floor_B | L5N_Slab_B1 | walls at z -6: 5 away |
| 120, 4 and 126, 0 | Star Shard shot and Beat 3 shots | Floor_B | L5N_Slab_B3 | walls at z -6: 9 and 5 away |
| 172, 0 | CP3 | L5D_Landing_3 (WoodPlanks) | Island_N (Slate) | L5N_WallN_C2 at z -6: 5 away |
| 184, -2 | Beat 4, E to see the cube | Floor_C1 | L5N_Walk_C (Granite) | Cube_4 (Day, z 1.5..4.5): 2.5 away; Panel_4A at z -6: 3 away |
| 186, -2 and 190, 0 | Beat 4 shots | Floor_C1 | L5N_Walk_C and L5N_Dais_C | PlateNight_4 top 0.5 is under the box bottom 0.7 |
| 236, 0 | CP4 | L5D_Lawn_E (Grass) | L5N_Terrace_4 (Granite) | L5D_Barrier_4 east face x 232: 4 away |
| 236, -3 | Beat 5 Latch check, E back to Night (L5Beats) | L5D_Lawn_E | L5N_Terrace_4 | L5N_WallN_G1 at z -6: 3 away; L5D_Barrier_4: 4 away |
| 240, 2 | Beat 5, E after the Night shot | L5D_Lawn_E | L5N_Terrace_4 | Emitter_5 front face z 5.9: 2.9 away |

## 5. Signals

| Signal | Plates (with world) | Movers (with world, MoveOffset / TurnDegrees, Latch) | What it opens |
|---|---|---|---|
| `L5_Gate` | `PlateNight_4` (Night) | `Gate_4` (Night), (0, -20, 0), Latch false | the way off the Night bridge, while something holds the plate |
| `L5_Exit` | `Receiver_5` (Day, a `LaserReceiver`: pressed while lit) | `Door_5` (Day), (0, -20, 0), Latch true | the exit |

Check: starting the server prints no builder warning for Level 5.

## 6. Beats

Day needs no jump anywhere in this level. Night hops are 2 to 4 studs (Night safe gap 12). No ledge is climbed (3.1 ledges are not used). Every hop is between floors of the same top y 0, so the next stone is always in view before the jump (M19).

### Beat 1: Bench (take the Lens)

- **Goal:** equip the Lens and make a first pair on one safe floor.
- **Solo solution:** 1. At CP0 press 1 (the Lens). 2. In Day, on the lawn `Floor_A`, click `Panel_1` (north): a gold Day portal. 3. Press E at x 16 (Night: you stand on `L5N_Stone_2`; the lawn is gone and the brass panel of the south ruin, `Panel_1S`, appears). 4. Hop to `L5N_Stone_3` (gap 2), click `Panel_1S`: a cyan Night portal. 5. Walk into the Night portal: you come out of the Day portal, in Day, on the lawn. 6. Walk to CP1 on the lawn. The echo is not needed.
- **Duo solution:** the same, each with their own pair; either may walk through the other's pair. A Day player and a Night player see different panels.
- **Numbers used:** panels 8 by 8 (the portal is 4 by 7, PLAN.md 2.14); shots under 20 studs (range 150). Night hops: Stone_1 to Stone_2 gap 3, Stone_2 to Stone_3 gap 2 (Night safe 12).
- **Reset path:** a missed hop drops you into the star sea: CP0 (Day). Cold start: yes.
- **Check:** a click on `Panel_1` in Day places a Day portal; a click on the plain Day wall beside it (`L5D_WallN_A2`, x 24) shows "Portals only stick to lens walls".

### Beat 2: Across

- **Goal:** cross chasm 1 by portal; no jump crosses it in either place.
- **Solo solution:** 1. At CP1 (Day, on the lawn) shoot `Panel_2B` across the chasm: Day portal. 2. Press E at CP1 (Night, on `L5N_Stone_4`), hop to `L5N_Stone_5` (gap 2), shoot `Panel_2A`: Night portal. 3. Walk into it: you come out on `Floor_B` in Day. 4. CP2 at x 92.
- **Duo solution:** one player makes the pair, both walk through it.
- **Numbers used:** the shot to 2B is about 47 studs. Chasm 1 in Day: `Floor_A` (x 50) to `Floor_B` (x 74) = 24 (Day impossible 11). In Night: `L5N_Stone_5` (x 50) to `L5N_Slab_B1` (x 78) = 28 (Night impossible 20). Across the places: Night stone to Day lawn 24, Day lawn to Night slab 28: a switch in the air only shortens a jump that started in Night (Night 17.6 is the longest flight there is).
- **Reset path:** a fall into either sea sends you to CP1 (Day); the portals stay (2.14). Cold start from CP1: yes.
- **Check:** a player at x 42 with no pair cannot reach Floor B by a run-up jump (5 in Day, 5 in Night, 0 arrivals); with the pair, 5 of 5 walks arrive on Floor B.

### Beat 3: Into Night

- **Goal:** reach the island. It exists only in Night, and you arrive in the world of the portal you come out of.
- **Solo solution:** 1. In Day on `Floor_B`, shoot `Panel_3A` (north): Day portal. 2. Press E (Night, on `L5N_Slab_B3`): the island and its ruin appear. Shoot `Panel_3B` on it: Night portal. 3. Press E (back to Day), walk into the Day portal: you come out on the island **in Night** without pressing E. CP3 (Night).
- **No wrong way round any more:** `Panel_3A` is Day only and `Panel_3B` is Night only, so the only pair is the right one. A Day shot toward the island hits nothing (there is no Day wall there).
- **Duo solution:** one pair is enough for both.
- **Numbers used:** the shot to 3B is about 37 studs. Chasm 2 in Night: `L5N_Slab_B3` (x 130) to `Island_N` (x 154) = 24 (impossible 20). In Day: `Floor_B` (x 130) to `L5D_Landing_3` (x 164) = 34. Night hop `L5N_Slab_B2` to `L5N_Slab_B3` gap 4 (on the way to the Night shot spot).
- **Reset path:** CP2 (Day) or CP3 (Night). Cold start: yes.
- **Check:** the pair (Day on `Panel_3A`, Night on `Panel_3B`) lands the player on the island with `World` "Night" (5 of 5); a Day shot at `Panel_3B` places no portal (5 of 5).

### Beat 4: Cube

- **Goal:** hold `PlateNight_4` with a cube while you walk the Night bridge and through `Gate_4`. The echo cannot do it: it would need you in Day, and the bridge is Night only. The cube starts in Day; only a portal turns it Night (you cannot press E while holding it).
- **Solo solution:** 1. Arrive from the island (Night) over `L5N_Walk_C`. Press E at x 184 (Day, on the lawn `Floor_C1`): the sun cube `Cube_4` appears. 2. Shoot `Panel_4A` (north) in Day; press E, shoot `Panel_4B` (south ruin) in Night from `L5N_Walk_C`; press E (Day). 3. F: pick up the cube. 4. Walk into the Day portal on 4A: you and the cube come out of 4B in Night on `L5N_Dais_C`, facing north, the cube over the plate. 5. F: put it down. The gate sinks. 6. Walk the glass bridge east through the gate onto `L5N_Terrace_4`. CP4.
- **Duo solution:** the same (one pair, one cube); or the Night player stands on the plate while the other crosses, then the cube does it for the second one.
- **Numbers used:** the exit spot is 3 out of 4B (z 3); a carried cube is 4 further (z -1), inside the plate (z -5..1, PlateMargin 1). In Day there is no bridge: `Floor_C1` (x 200) to `L5D_Lawn_E` (x 232) = 32 (Day impossible 11), and `L5D_Barrier_4` stands in the way. In Night the island, walk, dais, bridge and terrace touch end to end: no jump.
- **Reset path:** the cube falls off: below KillY it goes home in Day (2.14). Reset: CP3. Cold start from CP3: yes.
- **Check:** standing on the plate and leaving closes the gate behind you (Latch false); the cube carried through 4A lands on the plate and the gate stays down for 30 s.

### Beat 5: Beam

- **Goal:** the Night laser `Emitter_5` shines north onto `Panel_5A`. Send it through your pair onto the Day receiver: the door opens (latched).
- **Solo solution:** 1. In Night at CP4, shoot `Panel_5A` (where the beam hits). 2. Press E at x 240 (Day, on `L5D_Lawn_E`; the terrace and the ruin are gone, the sandstone walls appear). Walk east on the lawn, shoot `Panel_5B` (south, across from the receiver) in Day. 3. The beam comes out of 5B in Day and lights `Receiver_5`; `Door_5` sinks. 4. Walk to the exit on the lawn.
- **Duo solution:** the same; one pair is enough.
- **Numbers used:** a portal centre on 5A lies at x 242 to 246 (the 4-wide portal clamped into the 8-wide panel), so the beam hits it within 2 of its centre; it comes out of 5B mirrored, at x 270 to 278: inside the 8-wide receiver. Beam height 2.5 to 4.5 (the receiver is y 0..8). In Night the terrace ends at x 252: 36 short of `Door_5` (Night impossible 20), so Night never reaches the exit.
- **Reset path:** CP4 (Night). Cold start: yes.
- **Check:** with only one portal of the pair on the beam the receiver stays dark; with the pair `Lit` turns true within 0.5 s; then walk back to (236, 0, -3) in Day, press E and move the Night portal off 5A onto `Panel_4B` (the shot passes 0.9 west of the end of `L5N_WallS_G1` at x 198; `Gate_4` is down, the cube holds the plate): the beam ends on `Panel_5A`, the receiver goes dark within 1.3 s and the door stays open (Latch). Not the Day portal onto `Panel_4A`: `L5D_Barrier_4` stops every Day shot from the lawn going west, and 5B is the only Day panel east of it.

## 7. Checkpoints

| Order | StartWorld | Position | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 | Day | 0, 0.5, 0 | yes | yes (walk the lawn) |
| 1 | Day | 36, 0.5, 0 | yes | yes (Beat 2 pair) |
| 2 | Day | 92, 0.5, 0 | yes | yes (Beat 3 pair) |
| 3 | Night | 172, 0.5, 0 | yes | yes (Beat 4 cube) |
| 4 | Night | 236, 0.5, 0 | yes | yes (Beat 5 beam, then the exit) |

Every pad has ground in both places (section 4.4): you respawn on its StartWorld's ground and may switch on it at once.

## 8. Star Shard

- `StarShard_L5` (Night, `ShardId="L5"`) on `ShardLedge` (Night), 20 up the shard ruin north of Floor B. In Day the ruin is not there: a sandstone wall stands behind the lawn.
- **The trick:** a Night portal on `Panel_S` (y 20..28) and a Day portal at floor level on Floor B (`Panel_2B` or `Panel_3A`). Walking into the Day portal puts you out of `Panel_S` in Night at the same height in the portal: root about 22 to 24, on the ledge (top 20).
- **Why it is optional:** off the route, nothing behind it. Walk off the ledge (you land on `L5N_Slab_B2`) or walk back into the portal.
- **No way up by jumping:** every surface near the ledge in either place has top y 0, and every wall there is at least 18 tall (`L5D_WallN_B1` 18, `L5N_WallN_B1` 24, `L5N_WallN_B2` 30), so the highest reach, 16, never gets on a wall or the ledge.
- **From the ledge, on the wall tops:** a player on the ledge (top 20) reaches the tops of `L5N_WallN_B1` (24) and `L5N_WallN_B2` (30) with a Night jump, and lands on the Day north wall (`L5D_Header_2B`, `L5D_WallN_B1`, `L5D_Header_3A`, top 18, x 78..124) by pressing E at the ledge's north edge. Harmless: the Day wall top ends at x 124, and a Night jump from 18 up lands at most 22 further (1.37 s of flight at 16), x 146, short of the island (x 154); from the top of `L5N_WallN_B2` (30, x 110) it is 24, x 134. Any fall lands on Floor B, the slabs or the sea. This is why the Day wall has no piece at x 124..130 (with one, the jump from x 130 would fall 2 short of the island: too close).
- **Check:** a pair with one portal on `Panel_S` puts the player on the ledge (5 of 5); a Night jump from Floor B never reaches it (20 > 16).

## 9. NPC hints

| Who | World | Position | Text (max 80 characters) |
|---|---|---|---|
| Sunfolk tinker (Order 0) | Day | 4, 0, -4 (on Floor_A) | Press 1 for the Portal Gun. Click a brass wall. Each world has its own portal. |
| Moonfolk tinker (Order 1) | Night | 38, 0, -4 (on L5N_Stone_4) | Shoot the far brass wall, press E, shoot the near one, then walk in. |
| Sunfolk tinker (Order 2) | Day | 94, 0, -4 (on Floor_B) | You come out in the far portal's world. Put the Night one on the island. |
| Moonfolk tinker (Order 3) | Night | 174, 0, -4 (on Island_N) | Carry the sun cube through a portal. It turns Night. Set it on the plate. |
| Sunfolk tinker (Order 4) | Day | 238, 0, -4 (on L5D_Lawn_E) | Night portal where the beam hits, Day portal across from the receiver. |

One text serves both modes. These go into `Shared.Hints[5]`. All five texts are still true with the two places, and each tinker still stands on ground of its own world: `Shared.Hints` needs no change.

## 10. Art and audio notes

Mood: the same workshop seen twice. Landmark in both places: the brass panels (`Metal`, `SolaraEmber`), the only brass in the level, so a player learns "brass = lens wall". Each panel is in one place only; the panels of the other place are simply not there.

**Day, "Solara meadow".** Wide, warm and open: grass lawns (`Grass`, `SolaraTeal`), long sandstone walls (`Sandstone`, `SolaraCream`) with brick headers over the panels (`Brick`, `SolaraCream`), wooden decks (`WoodPlanks`, `SolaraGold`). The south side of Floor A and Floor B is an open meadow edge, the cloud sea below. No jumps at all. Decor (`Decor_Day`): sunflowers on the free lawn edges, kites over both chasms, a tree on the CP3 landing, a wooden rail along `L5D_Boardwalk_B`.

**Night, "Lunara ruins".** Taller, darker and sparser: slate stepping stones (`Slate`, `LunaraIndigo`), marble slabs and headers (`Marble`, `LunaraStar`), granite walks (`Granite`, `LunaraIndigo`), broken basalt wall pieces 18 to 30 tall and four basalt spires up to 44 tall (`Basalt`, `LunaraViolet`), the glass bridge (`Glass`, `LunaraCyan`). Decor (`Decor_Night`): glowing mushrooms on the slabs, crystal clusters at stone edges, faint cyan lights on the spire tops.

The Night beam is `LunaraViolet` Neon, the Day beam `SolaraEmber` (never gold: gold Neon is a hazard). No new sounds.

For the builder of `BuildDecor.luau`:
- Materials now come from BuildLevels (`mat`, section 4). The `Level5` entry of `MATERIALS` should keep only `{ "^Panel_", M.Metal }`; today's `"^Floor_"` (WoodPlanks), `"^Wall"`, `"^Header_"`, `"^Shard"` (Brick), `"^Gate_"` and `"^Door_"` (Wood) rules would overwrite the section 4 materials, and `"^Cube_"` (WoodPlanks) overwrites the M20 `Metal` cube.
- `portalLevel` puts its clouds in `Decor_Both`; M21Check counts those as Both parts outside the 2.15 list. Day clouds go in `Decor_Day` (SolaraCream) and Night mist banks in `Decor_Night` (LunaraIndigo), at different spots.

## 11. Edge cases

Unchanged: join mid-level (the newcomer gets the Lens and makes their own pair); a player leaves (their portals go, a cube they carried drops where it was); holding the cube you cannot press E but a portal works; portal travel never makes an echo and arriving in the echo's world removes it; a cube on the plate keeps the gate open for everyone until `resetLevel`; the beam never hurts.

Changed or new with the two places:
- **Switching where the other place has no ground:** you fall and respawn at your checkpoint (a few seconds, pillar 2). Examples: E on `L5D_Boardwalk_B`, on `L5D_Landing_3` west of x 164 area's island edge, or on `Floor_A` south of z 3 at x 0 to 18 (Night stones are narrower). Every spot a beat needs is in section 4.4.
- **A panel of the other world:** you cannot see or shoot it. A shot passes through the space where it would be (other-world parts are ignored, 2.14) and hits whatever of your world is behind, usually nothing.
- **Around `Gate_4` with a switch in the air:** `L5D_Barrier_4` (Day) touches the gate's east face, so a player crossing x 228..232 would have to be in Day for the gate and in Night for the barrier at the same moment: impossible. Going round the ends: the Night walls run x 198..252 on both sides (way round over 20), and the barrier is 40 wide (z -20..20). Switching inside the barrier is refused (2.3).
- **Around `Door_5` with a switch in the air:** the same with `L5N_Barrier_5` (Night) on the door's east face; Day walls run x 278..300 on both sides and end at `L5D_WallE`.
- **A Day player at CP4:** stands on the lawn east of the barrier; Floor C1 is 32 away behind it. The way back west is only in Night, over the bridge (the gate opens only with the plate held).
- **Portal exit push** (`PortalExitSpeed` 12): every Night exit spot has at least 3 studs of ground ahead (5 or more, except `ShardLedge`, 3 as before: `L5N_Stone_3` after 1S, `L5N_Stone_5` after 2A, `ShardLedge` after `Panel_S`, `Island_N` after 3B, `L5N_Dais_C` after 4B).
- **Duo across places:** a Day player and a Night player see different ground. A Night partner on the stones of Beat 1 is not on any floor the Day player sees; the outline (2.10) shows where they are.
- **The cube on the server:** the Day cube rests on `Floor_C1` (Day), the Night cube on `PlateNight_4` and `L5N_Dais_C` (Night), as the 2.14 collision groups need.

## 12. Done checks

1. Server start: no builder warning for Level 5.
2. Beats 1 to 5 checks above.
3. Star Shard check above.
4. `M18Check` (PLAN.md M18): Level 5 exists with `LevelIndex` 5, its five checkpoints, both Signals, a `Cube`, a `LaserEmitter`, a `LaserReceiver` and 11 lens walls.
5. `M21Check` (PLAN.md M21), Level5 lines: every part in a world, no twins, materials, pads are switch spots: all PASS.
6. `L5Beats` (src/tools) prints 0 failed (with the two line changes listed in the change log).
7. One full solo run from CP0 to the exit by hand, in under 10 minutes, walking every Night hop of Beats 1 to 3 once.
8. One full duo run by hand, one player in each place for Beats 1 and 2.

## Change log

- 19 Nov 2026: written (PLAN.md M18), without Studio.
- 20 Nov 2026: two places (PLAN.md 2.15, M21). Sections 1 to 4, 6 to 8, 10 to 12 rewritten. Kept names, sizes and positions: every mechanism, panel, pad, the exit, `Floor_A`, `Floor_B`, `Floor_C1`, `Island_N`, `Bridge_N`, the shard parts; each now carries one world tag. Removed the Both walls, headers, `Floor_C2` and `Wall_RecvBack`. Hints unchanged. Two `L5Beats` checks no longer fit, because every panel is now in one world: the Beat 3 reverse pair (a Day portal on `Panel_3B`) and the Beat 5 Latch check, which moved the Day portal onto `Panel_5A` (now Night only); it now moves the Night portal from 5A onto `Panel_4B`, shot from (236, 0, -3). Same day, checker pass: `L5D_WallN_B2` (x 124..130) removed, so the Day wall top reached from the shard ledge ends 30 short of the island (section 8); the Latch check no longer aims at `Panel_4A` (behind `L5D_Barrier_4`); exit-push numbers corrected.
