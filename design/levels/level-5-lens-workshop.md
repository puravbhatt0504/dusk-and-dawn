# Level 5: Lens Workshop

Follows PLAN.md section 6 (template). Constants come from PLAN.md section 3; the Portal Lens rules are PLAN.md 2.14. **Level origin** = the floor top under the centre of `CP0_Pad`. East = +X, North = -Z, up = +Y. Positions are part centres relative to the level origin; in the real map add `(2400, 0, 0)` (PLAN.md M18). All Level 5 parts live in `Workspace.Levels.Level5`. Written 19 Nov 2026 without Studio: every number is worked out from PLAN.md 3.1 and 2.14, nothing here has been played yet (**verify in Studio**).

## 1. Summary

New idea: **the Portal Lens.** Shoot a Day portal while in Day and a Night portal while in Night; walk into one and you come out of the other, in the other portal's world. Location: the Lens Workshop, a brass-and-glass workshop hall on floating floors over the cloud sea. Beats: 5. Target time: **solo 6 to 8 minutes, duo 5 to 6 minutes** (first-time players).

## 2. Teaches

- Take the Lens (it is in the Backpack on arrival), equip it with 1, shoot a brass lens wall; a pair on one floor: Beat 1.
- A pair across a gap that no jump crosses: Beat 2.
- The portal you come out of decides your world: walk through into Night without pressing E: Beat 3.
- A cube carried through the pair changes world with you and holds a plate in its new world: Beat 4.
- A laser of one world goes through the pair and lights a receiver of the other: Beat 5.
- Optional: a portal high on a wall takes you where no jump reaches: Star Shard.

## 3. Layout

```
 Top-down. East = right (+X). North = up the page (-Z). Floors top y 0, corridor z -6..6.
 Walls 18 tall (Both). Brass lens panels (PortalWall) are 8 wide, y 0..8, set into the walls.
 Chasms are 24 wide over the cloud sea (top y -10).

 x: -6   12..20  22..30 36   40..48  50 ~~~~ 74 78..86 92 98..106  116..124 130 ~~~~ 154 158..166 172 180
    [W] [P1 N]  [P1S S] CP1  [P2A N]   chasm 1   [P2B N] CP2 [ledge N]  [P3A N]   chasm 2  [P3B N]  CP3
    CP0  BEAT 1: BENCH        BEAT 2: ACROSS     |    floor B (Both)     BEAT 3     | island N (Night only)

 x: 180  182..190 190..198 194 200 ~~~~~~~~ 226 229 236 240..248 244  270..278 289 296 300
    | [P4A N]  [P4B S]  plate  Night bridge   gate CP4 [P5A N] emitter [P5B S]  door EXIT [E]
    |  floor C1 (Both)    (N)   (Night only)  |  floor C2 (Both)  (S, N)  [receiver N]
       BEAT 4: CUBE                               BEAT 5: BEAM
```

Beat ranges: 1 = Bench (x -6..40), 2 = Across (x 40..92), 3 = Into Night (x 92..180), 4 = Cube (x 180..236), 5 = Beam (x 236..300). "N" = in the north wall (face +Z), "S" = in the south wall (face -Z).

## 4. Parts list

Folder attributes: `LevelIndex=5`, `Title="Lens Workshop"`, `KillY=-50` (the cloud sea top y -10 minus 40).

Builder rules: plates are half-sunk (centre y = floor top); checkpoint pads and the cloud sea are `CanCollide = false`; pads face east. Walls are 18 tall, which stops a Night jump (PLAN.md 3.1). A lens panel replaces an 8-wide piece of a wall: the panel (`PortalWall`, 8 x 8 x 2, y 0..8) plus a plain header above it (8 x 10 x 2, y 8..18), so the wall line stays 18 tall and flat (nothing to climb). A panel 8 tall puts every portal's centre at y 3.5 to 4.5, so a standing player (root y 3) always walks into it. Panel colour `SolaraEmber` (brass).

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| Floor_A | none | none | 56, 2, 12 | 22, -1, 0 | Both | x -6..50 |
| Floor_B | none | none | 56, 2, 12 | 102, -1, 0 | Both | x 74..130. Chasm 1 (x 50..74) is 24: the Night impossible gap is 20 |
| Island_N | NightOnly | none | 26, 2, 12 | 167, -1, 0 | Night | x 154..180. Chasm 2 (x 130..154) is 24 |
| Floor_C1 | none | none | 20, 2, 12 | 190, -1, 0 | Both | x 180..200 |
| Bridge_N | NightOnly | none | 26, 2, 12 | 213, -1, 0 | Night | x 200..226: Day players fall (26 > 11) |
| Floor_C2 | none | none | 74, 2, 12 | 263, -1, 0 | Both | x 226..300 |
| Wall_W / Wall_E | none | none | 2, 18, 12 | -7, 9, 0 and 301, 9, 0 | Both | the two ends |
| WallN_* / WallS_* | none | none | runs of 2-thick, 18-tall wall | z -7 (north), z 7 (south) | Both | along every floor, split for the panels below. Island walls float over the void (Both: a Day player never gets there) |
| Panel_1 / Panel_1S | PortalWall | none | 8, 8, 2 | 16, 4, -7 and 26, 4, 7 | Both | Beat 1 practice pair |
| Panel_2A / Panel_2B | PortalWall | none | 8, 8, 2 | 44, 4, -7 and 82, 4, -7 | Both | Beat 2 |
| Panel_3A / Panel_3B | PortalWall | none | 8, 8, 2 | 120, 4, -7 and 162, 4, -7 | Both | Beat 3. 3B stands on the Night island |
| Panel_4A / Panel_4B | PortalWall | none | 8, 8, 2 | 186, 4, -7 and 194, 4, 7 | Both | Beat 4 |
| Panel_5A / Panel_5B | PortalWall | none | 8, 8, 2 | 244, 4, -7 and 274, 4, 7 | Both | Beat 5 |
| Header_* | none | none | 8, 10, 2 | above each panel, y 13 | Both | |
| CloudSea | Hazard | none | 400, 1, 140 | 150, -10.5, 0 | Both | top y -10, `CanCollide = false` |
| CP0_Pad .. CP4_Pad | Checkpoint | Order 0..4, StartWorld see section 7 | 8, 1, 8 | x 0, 36, 92, 172, 236; y 0.5; z 0 | Both | |
| Cube_4 | Cube, DayOnly | none | 3, 3, 3 | 186, 1.5, 3 | Day | the sun cube |
| PlateNight_4 | Plate, NightOnly | Signal="L5_Gate" | 6, 1, 6 | 194, 0, -2 | Night | x 191..197, z -5..1: where a carried cube lands after Panel_4B |
| Gate_4 | Mover | Signal="L5_Gate", MoveOffset=(0,-20,0), MoveTime=1, Latch=false | 2, 18, 12 | 229, 9, 0 | Both | open only while the plate is pressed |
| Emitter_5 | LaserEmitter, NightOnly | none | 2, 2, 2 | 244, 3.5, 6.9 | Night | in the south wall, LookVector -Z (north) |
| Receiver_5 | LaserReceiver, DayOnly | Signal="L5_Exit" | 8, 8, 2 | 274, 4, -7 | Day | in the north wall, header above; `Wall_RecvBack` (8, 8, 2) at (274, 4, -9) behind it closes the hole in Night |
| Door_5 | Mover | Signal="L5_Exit", MoveOffset=(0,-20,0), MoveTime=2, Latch=true | 2, 18, 12 | 289, 9, 0 | Both | |
| ExitPortal | Exit | NeedsLantern=false | 2, 8, 8 | 296, 4, 0 | Both | |
| ShardWall | none | none | 8, 20, 2 | 102, 10, -7 | Both | the north wall at x 98..106 is 30 tall: this, then the panel, then a cap (8, 2, 2) at y 29 |
| Panel_S | PortalWall | none | 8, 8, 2 | 102, 24, -7 | Both | y 20..28 |
| ShardLedge | none | none | 8, 2, 6 | 102, 19, -3 | Both | x 98..106, z -6..0, top y 20 (above the Night reach 16) |
| StarShard_L5 | StarShard | ShardId="L5" | 2, 2, 2 | 102, 22, -3 | Both | |

## 5. Signals

| Signal | Plates (with world) | Movers (with world, MoveOffset / TurnDegrees, Latch) | What it opens |
|---|---|---|---|
| `L5_Gate` | `PlateNight_4` (Night) | `Gate_4` (Both), (0, -20, 0), Latch false | the way off the Night bridge, while something holds the plate |
| `L5_Exit` | `Receiver_5` (Day, a `LaserReceiver`: pressed while lit) | `Door_5` (Both), (0, -20, 0), Latch true | the exit |

Check: starting the server prints no builder warning for Level 5.

## 6. Beats

### Beat 1: Bench (take the Lens)

- **Goal:** equip the Lens and make a first pair on one safe floor.
- **Solo solution:** 1. At CP0 press 1 (the Lens). 2. In Day, click `Panel_1` (north): a gold Day portal. 3. Press E, click `Panel_1S` (south): a cyan Night portal. 4. Walk into the Night portal: you come out of the Day portal, in Day. Nothing blocks the way on: this beat is practice.
- **Duo solution:** the same, each with their own pair; either may walk through the other's pair.
- **Numbers used:** panels 8 by 8 (the portal is 4 by 7, PLAN.md 2.14); shots from the corridor are under 20 studs (range 150).
- **Reset path:** nothing can go wrong; CP0 cold start: yes.
- **Check:** a click on `Panel_1` in Day places a Day portal; a click on the plain wall beside it shows "Portals only stick to lens walls".

### Beat 2: Across

- **Goal:** cross chasm 1 (24 wide: no Day or Night jump, impossible gaps 11 and 20) by portal.
- **Solo solution:** 1. From CP1 (x 36) shoot `Panel_2B` across the chasm (any world). 2. Press E, shoot `Panel_2A` (the other world). 3. Walk into `Panel_2A`'s portal (it is of your world now): you come out on Floor B. 4. CP2 at x 92.
- **Duo solution:** one player makes the pair, both walk through it.
- **Numbers used:** the shot to 2B is about 40 studs. Floor B is Both, so either world on either side works.
- **Reset path:** a fall into the cloud sea sends you to CP1; the portals stay (2.14), so you walk straight back in. Cold start from CP1: yes.
- **Check:** a player in Floor A with no pair cannot reach Floor B (10 tries, 0 arrivals); with the pair, 5 of 5 walks arrive on Floor B.

### Beat 3: Into Night

- **Goal:** reach the Night-only island. You arrive in the world of the portal you come out of.
- **Solo solution:** 1. In Day, shoot `Panel_3A` (Floor B, north): Day portal. 2. Press E: the island appears. Shoot `Panel_3B` on it: Night portal. 3. Press E (back to Day), walk into the Day portal: you come out on the island **in Night** without pressing E. CP3 (Night).
- **Wrong way round:** a Day portal on the island and a Night one on Floor B puts you on the island in Day, where it does not exist: you fall and respawn at CP2. Shoot again.
- **Duo solution:** one pair is enough for both.
- **Numbers used:** the shot to 3B is about 45 studs over chasm 2 (24).
- **Reset path:** CP2 (Day) or CP3 (Night). Cold start: yes.
- **Check:** the Day-portal-on-Floor-B pair lands the player on the island with `World` "Night" (5 of 5); the reverse pair drops them (5 of 5 respawns at CP2).

### Beat 4: Cube

- **Goal:** hold `PlateNight_4` with a cube while you walk the Night bridge and through `Gate_4`. The echo cannot do it: it would need you in Day, and the bridge is Night only. The cube starts in Day; only a portal turns it Night (you cannot press E while holding it).
- **Solo solution:** 1. Arrive from the island (Night). Press E (Day): the sun cube `Cube_4` appears. 2. Shoot `Panel_4A` (north) in Day; press E, shoot `Panel_4B` (south) in Night; press E (Day). 3. F: pick up the cube. 4. Walk into the Day portal on 4A: you and the cube come out of 4B in Night, facing north, the cube over the plate. 5. F: put it down. The gate sinks. 6. Walk the Night bridge east through the gate. CP4.
- **Duo solution:** the same (one pair, one cube); or the Night player stands on the plate while the other crosses, then the cube does it for the second one.
- **Numbers used:** the exit spot is 3.5 out of 4B (z 2.5); a carried cube is 4 further (z -1.5), inside the plate (z -5..1, PlateMargin 1). The bridge is 26 (Day impossible 11).
- **Reset path:** the cube falls off: below KillY it goes home in Day (2.14). Reset: CP3. Cold start from CP3: yes.
- **Check:** standing on the plate and leaving closes the gate behind you (Latch false); the cube carried through 4A lands on the plate and the gate stays down for 30 s.

### Beat 5: Beam

- **Goal:** the Night laser `Emitter_5` shines north onto `Panel_5A`. Send it through your pair onto the Day receiver: the door opens (latched).
- **Solo solution:** 1. In Night, shoot `Panel_5A` (where the beam hits). 2. Press E, shoot `Panel_5B` (south, across from the receiver) in Day. 3. The beam comes out of 5B in Day and lights `Receiver_5`; `Door_5` sinks. 4. Walk to the exit.
- **Duo solution:** the same; one pair is enough.
- **Numbers used:** a portal centre on 5A lies at x 242 to 246 (the 4-wide portal clamped into the 8-wide panel), so the beam hits it within 2 of its centre; it comes out of 5B mirrored, at x 270 to 278: inside the 8-wide receiver. Beam height 2.5 to 4.5 (the receiver is y 0..8).
- **Reset path:** CP4 (Night). Cold start: yes.
- **Check:** with only one portal the receiver stays dark; with the pair `Lit` turns true within 0.5 s and the door stays open after the portals are cleared (Latch).

## 7. Checkpoints

| Order | StartWorld | Position | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 | Day | 0, 0.5, 0 | yes | yes (walk) |
| 1 | Day | 36, 0.5, 0 | yes | yes (Beat 2 pair) |
| 2 | Day | 92, 0.5, 0 | yes | yes (Beat 3 pair) |
| 3 | Night | 172, 0.5, 0 | yes | yes (Beat 4 cube) |
| 4 | Night | 236, 0.5, 0 | yes | yes (Beat 5 beam, then the exit) |

## 8. Star Shard

- `StarShard_L5` (Both, `ShardId="L5"`) on `ShardLedge`, 20 up the north wall of Floor B.
- **The trick:** a portal on `Panel_S` (y 20..28) and its pair at floor level. Walking into the floor portal puts you out of `Panel_S` at the same height in the portal: root about 22 to 24, on the ledge (top 20).
- **Why it is optional:** off the route, nothing behind it. Walk off the ledge to get down.
- **Check:** a pair with one portal on `Panel_S` puts the player on the ledge (5 of 5); a Night jump from Floor B never reaches it (20 > 16).

## 9. NPC hints

| Who | World | Position | Text (max 80 characters) |
|---|---|---|---|
| Sunfolk tinker (Order 0) | Day | 4, 0, -4 | Press 1 for the Lens. Click a brass wall. Each world has its own portal. |
| Moonfolk tinker (Order 1) | Night | 38, 0, -4 | Shoot the far brass wall, press E, shoot the near one, then walk in. |
| Sunfolk tinker (Order 2) | Day | 94, 0, -4 | You come out in the far portal's world. Put the Night one on the island. |
| Moonfolk tinker (Order 3) | Night | 174, 0, -4 | Carry the sun cube through a portal. It turns Night. Set it on the plate. |
| Sunfolk tinker (Order 4) | Day | 238, 0, -4 | Night portal where the beam hits, Day portal across from the receiver. |

One text serves both modes. These go into `Shared.Hints[5]`.

## 10. Art and audio notes

Mood: a warm workshop at dusk. Landmark: the brass panels (`SolaraEmber`), the only brass in the level, so a player learns "brass = lens wall". Floors `SolaraCream`, walls `LunaraIndigo` in Night decor and `SolaraTeal` hedges in Day decor (BuildDecor). The Night beam is `LunaraViolet` Neon, the Day beam `SolaraEmber` (never gold: gold Neon is a hazard). No new sounds.

## 11. Edge cases

- Join mid-level: the newcomer gets the Lens (level 5 or higher) and makes their own pair.
- A player leaves: their portals go (2.14); a cube they carried drops where it was.
- Holding the cube you cannot press E ("Holding a cube"); walking into a portal works.
- The echo: portal travel never makes one; arriving in the echo's world removes it.
- A cube left on the plate keeps the gate open for everyone; `resetLevel` sends it home.
- The beam never hurts; standing in it does nothing.

## 12. Done checks

1. Server start: no builder warning for Level 5.
2. Beats 1 to 5 checks above.
3. Star Shard check above.
4. `M18Check` (PLAN.md M18): Level 5 exists with `LevelIndex` 5, its five checkpoints, both Signals, a `Cube`, a `LaserEmitter` and a `LaserReceiver`.
5. One full solo run from CP0 to the exit by hand, in under 10 minutes.
6. One full duo run by hand.

## Change log

- 19 Nov 2026: written (PLAN.md M18), without Studio.
