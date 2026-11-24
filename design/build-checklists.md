# Build checklists: Dusk & Dawn

Plain-words guide. Build one thing, test it, then tick its box. A box is ticked only when the check next to it passes. If a check fails, the item is not done.

How to read a part line:
`name | tags | attributes | size (X x Y x Z) | position (X, Y, Z) | world`
- **Tags** go on the part in Studio's Tag Editor. **Attributes** go in the Properties window under "Attributes".
- "none" means no tag and no attribute.
- **Both** means the part is there in both worlds. **Day** and **Night** mean the part is only there in that world.
- Positions are the centre of the part, relative to the level origin. Real map position = level origin + these numbers (Level 1 origin X 0, Level 2 X 600, Level 3 X 1200, Level 4 X 1800, Level 5 X 2400).
- NPC lines and hint text are copied word for word from each level document, section 9 (NPCs and hint table).

Sections in this file:
1. Build checklists, Levels 1 to 5 (parts by beat, then NPCs, checkpoints, Star Shard, done checks)
2. Test matrix (one row per beat, 26 rows)
3. Glossary (every tag and attribute in PLAN.md)
4. Install, settings and before publish (the 6 scripts, Studio settings, every PLAN.md check, verify items)

Note on grouping: Level 1 and Level 3 tables are already grouped by beat. Levels 2, 4 and 5 do not have beat headings in their tables, so each part is placed under the beat it serves, using the beat text. A checkpoint pad sits under the beat that ends on it.

---

## 1. Build checklists

### Level 1: First Light (Sunflower Docks)

Folder: `Workspace.Levels.Level1` with attributes `LevelIndex` = 1, `Title` = "First Light", `KillY` = -50 (the `Sunwater` sea top is y -10, so -50 is 40 below it, PLAN.md 3.4).

- [ ] Folder Level1 | attributes LevelIndex=1, Title="First Light", KillY=-50

**Beat 1: Dock and Tall Step**
- [ ] DockMain | none | none | 30 x 2 x 16 | 11, -1, 0 | Both
- [ ] CP0_Pad | tag Checkpoint | Order=0, StartWorld="Day" | 8 x 1 x 8 | 0, 0.5, 0 | Both (SpawnLocation sits on it, Neutral = true)
- [ ] DockRail_N | none | none | 8 x 2 x 1 | 0, 1, -7.5 | Both (x -4..4, ends 12 studs from the TallStep face)
- [ ] DockRail_S | none | none | 8 x 2 x 1 | 0, 1, 7.5 | Both (x -4..4)
- [ ] DockRail_W | none | none | 1 x 2 x 16 | -3.5, 1, 0 | Both
- [ ] TallStep | none | none | 10 x 11 x 16 | 21, 5.5, 0 | Both (top y 11; nothing standable except DockMain within 12 studs of its face at x 16)
- [ ] NightShroom_1 | tag NightOnly | none | 2 x 3 x 2 | 10, 1.5, -3 | Night (CanCollide false)
- [ ] NightShroom_2 | tag NightOnly | none | 2 x 3 x 2 | 12, 1.5, 0 | Night (CanCollide false)
- [ ] NightShroom_3 | tag NightOnly | none | 2 x 3 x 2 | 14, 1.5, 3 | Night (CanCollide false)
- [ ] CP1_Pad | tag Checkpoint | Order=1, StartWorld="Day" | 8 x 1 x 8 | 20, 11.5, 0 | Both (on TallStep, CanCollide false)

**Beat 2: Glass Bridge**
- [ ] GlassBridge | tag DayOnly | none | 20 x 1 x 6 | 36, 10.5, 0 | Day
- [ ] BridgeGlassRail_N | tag DayOnly | none | 20 x 2 x 0.5 | 36, 12, -3.25 | Day (decor, CanCollide false)
- [ ] BridgeGlassRail_S | tag DayOnly | none | 20 x 2 x 0.5 | 36, 12, 3.25 | Day (decor, CanCollide false)
- [ ] BrokenStub_W | tag NightOnly | none | 4 x 1 x 6 | 28, 10.5, 0 | Night (CanCollide false)
- [ ] BrokenStub_E | tag NightOnly | none | 4 x 1 x 6 | 44, 10.5, 0 | Night (CanCollide false)
- [ ] SunIsland | none | none | 20 x 2 x 16 | 56, 10, 0 | Both
- [ ] CP2_Pad | tag Checkpoint | Order=2, StartWorld="Day" | 8 x 1 x 8 | 50, 11.5, 0 | Both (CanCollide false)
- [ ] Sunwater | tag Hazard | none | 250 x 1 x 80 | 105, -10.5, 0 | Both (CanCollide false, CanTouch true; top at y -10)

**Beat 3: Petal Hop**
- [ ] Petal_1 | tag DayOnly | none | 4 x 2 x 4 | 72, 10, 0 | Day
- [ ] Petal_2 | tag DayOnly | none | 4 x 2 x 4 | 82, 10, 0 | Day
- [ ] Petal_3 | tag DayOnly | none | 4 x 2 x 4 | 92, 10, 0 | Day
- [ ] PetalBud_1 | tag NightOnly | none | 3 x 3 x 3 | 72, 12.5, 0 | Night (CanCollide false)
- [ ] PetalBud_2 | tag NightOnly | none | 3 x 3 x 3 | 82, 12.5, 0 | Night (CanCollide false)
- [ ] PetalBud_3 | tag NightOnly | none | 3 x 3 x 3 | 92, 12.5, 0 | Night (CanCollide false)
- [ ] MoonCap_Route | tag NightOnly | none | 8 x 2 x 8 | 105, 10, 0 | Night
- [ ] MoonCap_Shard | tag NightOnly | none | 8 x 2 x 8 | 92, 10, -13 | Night
- [ ] StarShard_L1 | tags StarShard, NightOnly | ShardId="L1" | 2 x 2 x 2 | 92, 13, -13 | Night (floats 1 above MoonCap_Shard, CanCollide false)
- [ ] BigSunflower | none | none | 6 x 30 x 6 | 82, 15, 24 | Both (scenery, CanCollide false)

**Beat 4: Twin Plates**
- [ ] Plaza | none | none | 24 x 2 x 24 | 125, 10, 0 | Both
- [ ] CP3_Pad | tag Checkpoint | Order=3, StartWorld="Day" | 8 x 1 x 8 | 118, 11.5, 0 | Both (CanCollide false)
- [ ] PlateGate_Day | tags Plate, DayOnly | Signal="L1_Gate" | 6 x 1 x 6 | 127, 11, -6 | Day (half-sunk, top 11.5)
- [ ] PlateGate_Night | tags Plate, NightOnly | Signal="L1_Gate" | 6 x 1 x 6 | 127, 11, 6 | Night (half-sunk, top 11.5)
- [ ] Drawbridge | tag Mover | Signal="L1_Gate", MoveOffset=(0,25,0), MoveTime=2, Latch=true | 20 x 1 x 8 | rest 147, -14.5, 0 (open 147, 10.5, 0) | Both

**Beat 5: Dawn Door**
- [ ] DawnIsle | none | none | 24 x 2 x 24 | 169, 10, 0 | Both
- [ ] CP4_Pad | tag Checkpoint | Order=4, StartWorld="Day" | 8 x 1 x 8 | 162, 11.5, 0 | Both (CanCollide false)
- [ ] SunPetal_Plate | tag DayOnly | none | 6 x 2 x 6 | 190, 10, -9 | Day
- [ ] PlateExit_Day | tags Plate, DayOnly | Signal="L1_Exit" | 6 x 1 x 6 | 190, 11, -9 | Day (on SunPetal_Plate, top 11.5)
- [ ] MoonCap_Plate | tag NightOnly | none | 8 x 2 x 8 | 191, 10, 5 | Night
- [ ] PlateExit_Night | tags Plate, NightOnly | Signal="L1_Exit" | 6 x 1 x 6 | 191, 11, 5 | Night (on MoonCap_Plate, top 11.5)
- [ ] DoorStep | none | none | 10 x 2 x 10 | 210, 10, 0 | Both
- [ ] DawnDoor | tag Mover | Signal="L1_Exit", MoveOffset=(0,18,0), MoveTime=1.5, Latch=true | 1 x 18 x 10 | closed 211, 20, 0 (open bottom at y 29) | Both
- [ ] DoorWall_N | none | none | 1 x 18 x 10 | 211, 20, -10 | Both
- [ ] DoorWall_S | none | none | 1 x 18 x 10 | 211, 20, 10 | Both
- [ ] ExitPortal | tag Exit | NeedsLantern=false | 2 x 8 x 8 | 213.5, 15, 0 | Both

**NPCs (scenery, no script, CanCollide false, BillboardGui visible within 20 studs)**
- [ ] Pip (Sunfolk) | DayOnly | feet 4, 1, 4 | "Hello, Keeper! Press E to peek at the night side."
- [ ] Luma (Moonfolk) | NightOnly | feet 6, 1, -4 | "So floaty! Hop up the big step while the moon is out."
- [ ] Pip (Sunfolk) | DayOnly | feet 23, 12, 4 | "Glass bridges love the sun. Moonlight makes them shy."
- [ ] Luma (Moonfolk) | NightOnly | feet 23, 12, -4 | "The bridge is asleep. Press E to wake it up."
- [ ] Pip (Sunfolk) | DayOnly | feet 58, 12, 4 | "Petals love the sun. Jump, then press E in mid-air!"
- [ ] Luma (Moonfolk) | NightOnly | feet 58, 12, -4 | "Something shiny sleeps north of the third petal."
- [ ] Pip (Sunfolk) | DayOnly | feet 120, 12, 8 | "One plate loves the sun. The other loves the moon."
- [ ] Luma (Moonfolk) | NightOnly | feet 120, 12, -8 | "Stand on one, press E, then run to the other one."
- [ ] Pip (Sunfolk) | DayOnly | feet 163, 12, 6 | "Two plates, two worlds. One of you holds the sun."
- [ ] Luma (Moonfolk) | NightOnly | feet 163, 12, -6 | "Alone? Jump off the sun plate, then press E in the air."

**Checkpoints (cold start, solo, 5 of 5 runs each)**
- [ ] Order 0, CP0_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 1, CP1_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 2, CP2_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 3, CP3_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 4, CP4_Pad (Day): reset here, solo, cold start, reach ExitPortal: [ ] pass [ ] fail

**Star Shard**
- [ ] StarShard_L1 (Night only, behind the petal hop): a Night player touches it and gets "L1" in Shards and hears SfxShard. A Day player cannot see it. Touching it again does nothing. [ ] pass [ ] fail

**Done checks**
- [ ] Full solo run, spawn to ExitPortal, no Skip, no hint, 5 minutes or less. [ ] pass [ ] fail
- [ ] Full duo run, two players, 4 minutes or less. [ ] pass [ ] fail

---

### Level 2: Sleeping Sentries (Statue Gardens)

Folder: `Workspace.Levels.Level2` with attributes `LevelIndex` = 2, `Title` = "Sleeping Sentries", `KillY` = -50 (level document value; the cloud sea top is y -10, so -50 is 40 below it).

- [ ] Folder Level2 | attributes LevelIndex=2, Title="Sleeping Sentries", KillY=-50

**Whole level: floors, hedges, sea**
- [ ] Floor_Hall | none | none | 156 x 2 x 12 | 72, -1, 0 | Both
- [ ] Floor_Dais | none | none | 12 x 2 x 12 | 144, -1, 12 | Both (sundial alcove)
- [ ] Floor_Nook | none | none | 16 x 2 x 22 | 92, -1, -17 | Both (shard nook)
- [ ] Floor_I1 | none | none | 50 x 2 x 12 | 197, -1, 0 | Both
- [ ] Floor_N2 | none | none | 106 x 2 x 12 | 297, -1, 0 | Both
- [ ] Hedge_W | none | none | 2 x 18 x 12 | -7, 9, 0 | Both
- [ ] Hedge_HallN1 | none | none | 90 x 18 x 2 | 39, 9, -7 | Both
- [ ] Hedge_HallN2 | none | none | 50 x 18 x 2 | 125, 9, -7 | Both
- [ ] Hedge_S1 | none | none | 144 x 18 x 2 | 66, 9, 7 | Both
- [ ] Hedge_Nook_W | none | none | 2 x 22 x 22 | 83, 11, -17 | Both (22 tall, 11 above the ledge top)
- [ ] Hedge_Nook_E | none | none | 2 x 22 x 22 | 101, 11, -17 | Both (22 tall)
- [ ] Hedge_Nook_N | none | none | 18 x 22 x 2 | 92, 11, -29 | Both (22 tall)
- [ ] Hedge_Dais_W | none | none | 2 x 18 x 12 | 137, 9, 12 | Both
- [ ] Hedge_Dais_E | none | none | 2 x 18 x 12 | 151, 9, 12 | Both
- [ ] Hedge_Dais_S | none | none | 16 x 18 x 2 | 144, 9, 19 | Both
- [ ] Hedge_I1N | none | none | 50 x 18 x 2 | 197, 9, -7 | Both
- [ ] Hedge_I1S | none | none | 50 x 18 x 2 | 197, 9, 7 | Both
- [ ] Hedge_N2N | none | none | 106 x 18 x 2 | 297, 9, -7 | Both
- [ ] Hedge_N2S | none | none | 106 x 18 x 2 | 297, 9, 7 | Both
- [ ] CloudSea | tag Hazard | none | 400 x 1 x 140 | 160, -10.5, 0 | Both (CanCollide false, top y -10)

**Beat 1: Sleepy Hall**
- [ ] S1 statue | none | none | 3 x 6 x 3 | 24, 3, -4.5 | Both (always visible) | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] S1 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=8; PrimaryPart Pivot (1 x 1 x 1, untagged) at 24, 3, -3 | Both
- [ ] S1 Beam (inside the Sweeper) | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 24, 3, 2 | Day (CanCollide false)
- [ ] CP0_Pad | tag Checkpoint | Order=0, StartWorld="Day" | 8 x 1 x 8 | 0, 0.5, 0 | Both (SpawnLocation on it, Neutral = true)
- [ ] CP1_Pad | tag Checkpoint | Order=1, StartWorld="Day" | 8 x 1 x 8 | 40, 0.5, 0 | Both

**Beat 2: Thorn Garden**
- [ ] ThornField_1 | tags Hazard, NightOnly | none | 20 x 1 x 12 | 72, 0.5, 0 | Night (CanCollide false)
- [ ] S2 statue | none | none | 3 x 6 x 3 | 100, 3, -4.5 | Both | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] S2 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=6; PrimaryPart Pivot at 100, 3, -3 | Both
- [ ] S2 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 100, 3, 2 | Day (CanCollide false)
- [ ] CP2_Pad | tag Checkpoint | Order=2, StartWorld="Day" | 8 x 1 x 8 | 114, 0.5, 0 | Both

**Beat 3: Sundial Bridge**
- [ ] S3 statue | none | none | 3 x 6 x 3 | 132, 3, -4.5 | Both | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] S3 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=6; PrimaryPart Pivot at 132, 3, -3 | Both
- [ ] S3 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 132, 3, 2 | Day (CanCollide false)
- [ ] CP3_Pad | tag Checkpoint | Order=3, StartWorld="Night" | 8 x 1 x 8 | 178, 0.5, 0 | Both (island I1, CanCollide false)
- [ ] PlateSun | tags Plate, DayOnly | Signal="L2_Bridge" | 6 x 1 x 6 | 144, 0, 12 | Day (half-sunk, top 0.5)
- [ ] SundialBridge | tags Mover, NightOnly | Signal="L2_Bridge", MoveOffset=(0,14,0), TurnDegrees=90, MoveTime=3, Latch=true | 6 x 1 x 22 | rest 161, -14.5, 0 (open 161, -0.5, 0 lying along X) | Night
- [ ] Sundial_Decor | none | none | 3 x 6 x 3 | 144, 3, 15.5 | Both (decor, CanCollide false)

**Beat 4: Moondial Bridge**
- [ ] S4 statue | none | none | 3 x 6 x 3 | 196, 3, -4.5 | Both | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] S4 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=6; PrimaryPart Pivot at 196, 3, -3 | Both
- [ ] S4 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 196, 3, 2 | Day (CanCollide false)
- [ ] CP4_Pad | tag Checkpoint | Order=4, StartWorld="Day" | 8 x 1 x 8 | 248, 0.5, 0 | Both
- [ ] PlateMoon | tags Plate, NightOnly | Signal="L2_MoonBridge" | 6 x 1 x 6 | 214, 0, 0 | Night (half-sunk, top 0.5)
- [ ] MoonBridge | tags Mover, DayOnly | Signal="L2_MoonBridge", MoveOffset=(0,14,0), TurnDegrees=90, MoveTime=3, Latch=true | 6 x 1 x 22 | rest 233, -14.5, 0 (open 233, -0.5, 0 lying along X) | Day
- [ ] Moondial_Decor | none | none | 3 x 6 x 3 | 214, 3, 3 | Both (decor, CanCollide false)

**Beat 5: Zigzag Courtyard**
- [ ] ThornField_2 | tags Hazard, NightOnly | none | 20 x 1 x 12 | 266, 0.5, 0 | Night (CanCollide false)
- [ ] S5 statue | none | none | 3 x 6 x 3 | 294, 3, -4.5 | Both | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] S5 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=5; PrimaryPart Pivot at 294, 3, -3 | Both
- [ ] S5 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 294, 3, 2 | Day (CanCollide false)
- [ ] CP5_Pad | tag Checkpoint | Order=5, StartWorld="Day" | 8 x 1 x 8 | 309, 0.5, 0 | Both
- [ ] ThornField_3 | tags Hazard, NightOnly | none | 20 x 1 x 12 | 324, 0.5, 0 | Night (CanCollide false)
- [ ] ExitPortal | tag Exit | NeedsLantern=false | 2 x 8 x 8 | 344, 4, 0 | Both

**Star Shard nook (optional side trip)**
- [ ] ShardLedge | tag DayOnly | none | 8 x 2 x 8 | 92, 10, -23 | Day (top y 11; nothing standable except Floor_Nook within 12 studs)
- [ ] StarShard_L2 | tags StarShard, DayOnly | ShardId="L2" | 2 x 2 x 2 | 92, 13, -23 | Day (floats 1 above ledge, CanCollide false)
- [ ] MoonRing | none | none | 8 x 0.2 x 1 | 92, 0.1, -12 | Both (take-off line, CanCollide false)

**NPCs (scenery, no script, CanCollide false, BillboardGui visible within 20 studs)**
- [ ] Pip (Sunfolk) | DayOnly | feet 6, 1, 3 | "Stone sentries watch the garden by day. Their beams send you back!"
- [ ] Luma (Moonfolk) | NightOnly | feet 6, 1, 3 | "Shh, the sentries sleep at night. Tiptoe past them."
- [ ] Pip (Sunfolk) | DayOnly | feet 52, 1, 3 | "Thorns only grow under the moon. Walk through by day."
- [ ] Luma (Moonfolk) | NightOnly | feet 56, 1, -3 | "Moon thorns are sharp! Switch to the sun before the thorn field."
- [ ] Pip (Sunfolk) | DayOnly | feet 86, 1, 3 | "A balcony hides north of here. Too high to climb!"
- [ ] Luma (Moonfolk) | NightOnly | feet 86, 1, -3 | "Jump high in the moon, then press E at the top of the jump."
- [ ] Luma (Moonfolk) | NightOnly | feet 118, 1, -3 | "The bridge ahead sleeps. The sundial in the alcove wakes it."
- [ ] Pip (Sunfolk) | DayOnly | feet 141, 1, 9 | "Step on the sundial in the sun. A moon bridge will wake up!"
- [ ] Luma (Moonfolk) | NightOnly | feet 180, 1, -3 | "Moondial ahead! Stand on it, then switch to the sun."
- [ ] Pip (Sunfolk) | DayOnly | feet 182, 1, 3 | "A sun bridge sleeps in the dark. The moondial wakes it."
- [ ] Pip (Sunfolk) | DayOnly | feet 279, 1, 3 | "Sentries next! Switch to the moon and walk right past them."
- [ ] Luma (Moonfolk) | NightOnly | feet 307, 1, -3 | "Thorns again! Switch back to the sun to cross them."

**Checkpoints (cold start, solo, 6 of 6 rows)**
- [ ] Order 0, CP0_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 1, CP1_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 2, CP2_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 3, CP3_Pad (Night): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 4, CP4_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 5, CP5_Pad (Day): reset here, solo, cold start, reach ExitPortal: [ ] pass [ ] fail

**Star Shard**
- [ ] StarShard_L2 (Day only, on ShardLedge): a Day player touches it and gets "L2" in Shards and hears SfxShard. A Night player cannot see or collect it. Route and timing: see the Star Shard section of level-2-sleeping-sentries.md. [ ] pass [ ] fail

**Done checks**
- [ ] Full solo run, CP0_Pad to ExitPortal, no Skip, no hint, 8 minutes or less (doc target 6 to 8). [ ] pass [ ] fail
- [ ] Full duo run, 6 minutes or less (doc target 5 to 6). [ ] pass [ ] fail

---

### Level 3: The Relay (Lantern Mines)

Folder: `Workspace.Levels.Level3` with attributes `LevelIndex` = 3, `Title` = "The Relay", `KillY` = -52.

- [ ] Folder Level3 | attributes LevelIndex=3, Title="The Relay", KillY=-52

**Shared: cave walls, sea, decor**
- [ ] Cave_WallW | none | none | 2 x 48 x 24 | -11, 12, 0 | Both (y -12 to 36)
- [ ] Cave_WallN | none | none | 520 x 50 x 2 | 248, 13, -11 | Both (y -12 to 38, 18 above a closed gate top)
- [ ] Cave_WallS_1 | none | none | 86 x 48 x 2 | 31, 12, 11 | Both
- [ ] Cave_WallS_2 | none | none | 410 x 50 x 2 | 303, 13, 11 | Both (y -12 to 38)
- [ ] Cave_WallE | none | none | 2 x 48 x 24 | 507, 12, 0 | Both
- [ ] DeepDark | tag Hazard | none | 600 x 1 x 200 | 250, -12.5, 30 | Both (CanCollide false, top y -12)
- [ ] Decor_CrystalsNight | tag NightOnly (on a Model) | none | various | along both walls, y 0 to 6 | Night (CanCollide false)
- [ ] Decor_ShaftsDay | tag DayOnly (on a Model) | none | various | along both walls | Day (CanCollide false)

**Beat 1: Lantern Hall**
- [ ] Floor_B1 | none | none | 54 x 2 x 20 | 17, -1, 0 | Both
- [ ] CP0_Pad | tag Checkpoint | Order=0, StartWorld="Day" | 8 x 1 x 8 | 0, 0.5, 0 | Both (SpawnLocation on it, Neutral = true)
- [ ] P1 | tag Pedestal | Order=1, StartWorld="Day" | 4 x 4 x 4 | 14, 2, -6 | Both (lantern starts here)
- [ ] Lantern | tag Lantern (Model with PrimaryPart and a warm PointLight) | none | about 2 x 3 x 2 | 14, 5.5, -6 | Both
- [ ] P2 | tag Pedestal | Order=2, StartWorld="Day" | 4 x 4 x 4 | 38, 2, -6 | Both
- [ ] Sign_Lantern | none | none | 8 x 4 x 0.5 | 6, 3, -9.75 | Both (SurfaceGui text: "F or X button or tap: take or place the lantern. You cannot press E while you hold it.", CanCollide false)

**Beat 2: Hand-off**
- [ ] DayBridge_1 | tag DayOnly | none | 28 x 2 x 8 | 56, -1, 0 | Day
- [ ] Floor_I3 | none | none | 36 x 2 x 20 | 86, -1, 0 | Both
- [ ] P3 | tag Pedestal | Order=3, StartWorld="Night" | 4 x 4 x 4 | 86, 2, -6 | Both
- [ ] NightBridge_1 | tag NightOnly | none | 28 x 2 x 8 | 116, -1, 0 | Night

**Beat 3: Held Gate 1**
- [ ] Floor_I4 | none | none | 44 x 2 x 20 | 150, -1, 0 | Both
- [ ] P4 | tag Pedestal | Order=4, StartWorld="Day" | 4 x 4 x 4 | 136, 2, -6 | Both
- [ ] PlateNight_1 | tags Plate, NightOnly | Signal="L3_Gate1" | 6 x 1 x 6 | 150, 0, 6 | Night (half-sunk, top 0.5)
- [ ] Gate_1 | tag Mover | Signal="L3_Gate1", MoveOffset=(0,-21,0), MoveTime=1 (Latch default false) | 4 x 20 x 22 | closed 166, 10, 0 (open 166, -11, 0) | Both
- [ ] Sign_Gate1 | none | none | 8 x 4 x 0.5 | 160, 3, -9.75 | Both (text: "This door is open only while the moon plate is pressed.", CanCollide false)
- [ ] DayBridge_2 | tag DayOnly | none | 28 x 2 x 8 | 184, -1, 0 | Day

**Beat 4: Stepping Stones**
- [ ] Floor_I5 | none | none | 44 x 2 x 20 | 218, -1, 0 | Both
- [ ] P5 | tag Pedestal | Order=5, StartWorld="Night" | 4 x 4 x 4 | 204, 2, -6 | Both
- [ ] PlateDay_2 | tags Plate, DayOnly | Signal="L3_Gate2" | 6 x 1 x 6 | 218, 0, 6 | Day (half-sunk, top 0.5)
- [ ] Gate_2 | tag Mover | Signal="L3_Gate2", MoveOffset=(0,-21,0), MoveTime=1 (Latch default false) | 4 x 20 x 22 | closed 234, 10, 0 (open 234, -11, 0) | Both
- [ ] Sign_Gate2 | none | none | 8 x 4 x 0.5 | 226, 3, -9.75 | Both (text: "This door is open only while the sun plate is pressed.", CanCollide false)
- [ ] Stone_1 | tag NightOnly | none | 10 x 2 x 8 | 253, -1, 0 | Night
- [ ] Stone_2 | tag NightOnly | none | 10 x 2 x 8 | 273, -1, 0 | Night
- [ ] Stone_3 | tag NightOnly | none | 10 x 2 x 8 | 295, -1, 0 | Night

**Beat 5: Relay Run**
- [ ] Floor_I6 | none | none | 40 x 2 x 20 | 330, -1, 0 | Both
- [ ] P6 | tag Pedestal | Order=6, StartWorld="Day" | 4 x 4 x 4 | 318, 2, -6 | Both
- [ ] DayStep_1 | tag DayOnly | none | 6 x 2 x 6 | 359, -1, 0 | Day
- [ ] DayStep_2 | tag DayOnly | none | 6 x 2 x 6 | 371, -1, 0 | Day
- [ ] DayStep_3 | tag DayOnly | none | 6 x 2 x 6 | 383, -1, 0 | Day
- [ ] Floor_I7 | none | none | 34 x 2 x 20 | 409, -1, 0 | Both
- [ ] P7 | tag Pedestal | Order=7, StartWorld="Night" | 4 x 4 x 4 | 400, 2, -6 | Both
- [ ] NightStone_1 | tag NightOnly | none | 10 x 2 x 8 | 441, -1, 0 | Night
- [ ] NightStone_2 | tag NightOnly | none | 10 x 2 x 8 | 463, -1, 0 | Night
- [ ] Floor_I8 | none | none | 28 x 2 x 20 | 492, -1, 0 | Both
- [ ] ExitPortal | tag Exit | NeedsLantern=true | 2 x 8 x 8 | 498, 4, 0 | Both

**Star Shard cove (south of I3)**
- [ ] Floor_Cove | none | none | 24 x 2 x 12 | 86, -1, 16 | Both
- [ ] TP_Shard | tag DayOnly | none | 8 x 2 x 8 | 86, -1, 32 | Day
- [ ] Cap_Shard | tag NightOnly | none | 8 x 2 x 8 | 86, -1, 47 | Night
- [ ] StarShard_L3 | tags StarShard, NightOnly | ShardId="L3" | 2 x 2 x 2 | 86, 2, 47 | Night (floats 1 above Cap_Shard, CanCollide false)
- [ ] Cove_WallW | none | none | 2 x 34 x 44 | 73, 5, 32 | Both
- [ ] Cove_WallE | none | none | 2 x 34 x 44 | 99, 5, 32 | Both
- [ ] Cove_WallBack | none | none | 28 x 34 x 2 | 86, 5, 53 | Both

**NPCs (scenery, no script, CanCollide false, BillboardGui visible within 20 studs)**
- [ ] Pip (Sunfolk) | DayOnly | feet 6, 0, 4 | "Hi, Keeper! Press F at a pedestal to pick up the lantern."
- [ ] Luma (Moonfolk) | NightOnly | feet 6, 0, 4 | "The lantern is heavy. You cannot switch worlds while you hold it."
- [ ] Pip (Sunfolk) | DayOnly | feet 40, 0, 4 | "Set the lantern on a pedestal to save your place for everyone."
- [ ] Luma (Moonfolk) | NightOnly | feet 40, 0, 4 | "Glass bridges are for the sun. Moon bridges are for the night."
- [ ] Pip (Sunfolk) | DayOnly | feet 80, 0, -6 | "Put the lantern down, press E, pick it up. That is the trick!"
- [ ] Luma (Moonfolk) | NightOnly | feet 92, 0, -6 | "Pass the lantern at a pedestal. Nobody has to switch while holding it."
- [ ] Pip (Sunfolk) | DayOnly | feet 80, 0, 6 | "Hop to the sun step, hop again, and press E in the air."
- [ ] Luma (Moonfolk) | NightOnly | feet 86, 0, 8 | "A secret room! Put the lantern down first. Mid-air switches need free hands."
- [ ] Luma (Moonfolk) | NightOnly | feet 134, 0, 4 | "A stuck door! A moon plate opens it. Stand on it, then press E."
- [ ] Pip (Sunfolk) | DayOnly | feet 156, 0, 4 | "The door stays open only while someone stands on the plate."
- [ ] Pip (Sunfolk) | DayOnly | feet 206, 0, 4 | "Your echo can hold the sun plate while you carry the light."
- [ ] Luma (Moonfolk) | NightOnly | feet 224, 0, 4 | "Friend holding the door? Set the lantern down, then they press Reset."
- [ ] Luma (Moonfolk) | NightOnly | feet 316, 0, 4 | "Down, switch, up. Down, switch, up. You are getting good at this!"
- [ ] Pip (Sunfolk) | DayOnly | feet 396, 0, 4 | "Last stretch! Set it down and pick it up in the moon."
- [ ] Luma (Moonfolk) | NightOnly | feet 424, 0, 4 | "The moon stones are far apart, but you float. Run and jump!"
- [ ] Pip (Sunfolk) | DayOnly | feet 484, 0, 4 | "Carry the light to the glowing door, Keeper!"

**Checkpoints (cold start, solo, no echo, lantern on that pedestal; 8 of 8 rows)**
- [ ] Order 0, CP0_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 1, P1 (Day, only after the lantern is placed back on it): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 2, P2 (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 3, P3 (Night): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 4, P4 (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 5, P5 (Night): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 6, P6 (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 7, P7 (Night): reset here, solo, cold start, reach ExitPortal: [ ] pass [ ] fail

**Star Shard**
- [ ] StarShard_L3 (Night only, cove double hop): a Night player touches it and gets "L3" in Shards and hears SfxShard. A Day player cannot see it. Route and timing: see the Star Shard section of level-3-the-relay.md. [ ] pass [ ] fail

**Done checks**
- [ ] Full solo run holding the lantern, CP0_Pad to ExitPortal, no Skip, no hint, 10 minutes or less. [ ] pass [ ] fail
- [ ] Full duo run with the lantern, 8 minutes or less, catch-up Reset used at least twice. [ ] pass [ ] fail

---

### Level 4: Seesaw (Chain Bridge Canyon)

Folder: `Workspace.Levels.Level4` with attributes `LevelIndex` = 4, `Title` = "Seesaw", `KillY` = -50 (the `L4_CloudSea` top is y -10, so -50 is 40 below it, PLAN.md 3.4).

- [ ] Folder Level4 | attributes LevelIndex=4, Title="Seesaw", KillY=-50

**Whole level: zone, sea, chains**
- [ ] L4_Zone | tag Zone | SwitchMode="Linked" | 364 x 72 x 100 | 212, 24, 0 | none (Transparency 1, CanCollide false; covers x 30 to 394, y -12 to 60)
- [ ] L4_CloudSea | tag Hazard | none | 520 x 1 x 160 | 190, -10.5, 0 | Both (CanCollide false, top y -10)
- [ ] Chain_* decor models | none | none | 1 x 1 x 60 (long) | scenery | Both (CanCollide false, never in a jump path)

**Beat 1: The Rim**
- [ ] L4_StartDeck | none | none | 20 x 2 x 20 | 0, -1, 0 | Both
- [ ] CP0_Pad | tag Checkpoint | Order=0, StartWorld="Day" | 8 x 1 x 8 | 0, 0.5, 0 | Both (SpawnLocation on it, Neutral = true)
- [ ] L4_Plank | none | none | 16 x 2 x 8 | 18, -1, 0 | Both
- [ ] L4_Dock1 | none | none | 24 x 2 x 24 | 38, -1, 0 | Both
- [ ] L4_RimWall | none | none | 4 x 13 x 40 | 48, 4.5, 0 | Both (x 46..50, z -20..20, top y 11: the wall that is climbed in Night and blocks Day)
- [ ] L4_Rim | none | none | 12 x 10 x 24 | 56, 3, 0 | Both (top y 8, behind L4_RimWall, west face fully covered)
- [ ] CP1_Pad | tag Checkpoint | Order=1, StartWorld="Day" | 8 x 1 x 8 | 56, 8.5, 0 | Both (on the Rim top)

**Beat 2: The Seesaw Stones (north lane and south lane)**
- [ ] L4_Dock2 | none | none | 24 x 2 x 24 | 142, 7, 0 | Both (top y 8)
- [ ] CP2_Pad | tag Checkpoint | Order=2, StartWorld="Day" | 8 x 1 x 8 | 142, 8.5, 0 | Both
- [ ] L4_B2_L1 | tag NightOnly | none | 12 x 2 x 8 | 74, 7, -9 | Night (top y 8)
- [ ] L4_B2_L2 | tag DayOnly | none | 10 x 2 x 6 | 89, 7, -9 | Day
- [ ] L4_B2_L3 | tag NightOnly | none | 12 x 2 x 8 | 106, 7, -9 | Night
- [ ] L4_B2_L4 | tag DayOnly | none | 10 x 2 x 6 | 121, 7, -9 | Day
- [ ] L4_B2_R1 | tag DayOnly | none | 10 x 2 x 6 | 71, 7, 9 | Day
- [ ] L4_B2_R2 | tag NightOnly | none | 12 x 2 x 8 | 88, 7, 9 | Night
- [ ] L4_B2_R3 | tag DayOnly | none | 10 x 2 x 6 | 103, 7, 9 | Day
- [ ] L4_B2_R4 | tag NightOnly | none | 12 x 2 x 8 | 120, 7, 9 | Night
- [ ] Lamp_L4_B2_L1 | none | none | 1.5 sphere, Neon | 74, 15, -9 | Both (cyan, CanCollide false, CanQuery false)
- [ ] Lamp_L4_B2_L2 | none | none | 1.5 sphere, Neon | 89, 14, -9 | Both (gold)
- [ ] Lamp_L4_B2_L3 | none | none | 1.5 sphere, Neon | 106, 15, -9 | Both (cyan)
- [ ] Lamp_L4_B2_L4 | none | none | 1.5 sphere, Neon | 121, 14, -9 | Both (gold)
- [ ] Lamp_L4_B2_R1 | none | none | 1.5 sphere, Neon | 71, 14, 9 | Both (gold)
- [ ] Lamp_L4_B2_R2 | none | none | 1.5 sphere, Neon | 88, 15, 9 | Both (cyan)
- [ ] Lamp_L4_B2_R3 | none | none | 1.5 sphere, Neon | 103, 14, 9 | Both (gold)
- [ ] Lamp_L4_B2_R4 | none | none | 1.5 sphere, Neon | 120, 15, 9 | Both (cyan)

**Beat 3: The Stairs (rising) and the Perch**
- [ ] L4_Dock3 | none | none | 32 x 2 x 24 | 238, 22, 0 | Both (top y 23)
- [ ] CP3_Pad | tag Checkpoint | Order=3, StartWorld="Day" | 8 x 1 x 8 | 238, 23.5, 0 | Both
- [ ] L4_B3_L1 | tag NightOnly | none | 12 x 2 x 8 | 166, 10, -9 | Night (top y 11)
- [ ] L4_B3_L2 | tag DayOnly | none | 10 x 2 x 6 | 181, 13, -9 | Day (top y 14)
- [ ] L4_B3_L3 | tag NightOnly | none | 12 x 2 x 8 | 198, 16, -9 | Night (top y 17)
- [ ] L4_B3_L4 | tag DayOnly | none | 10 x 2 x 6 | 213, 19, -9 | Day (top y 20)
- [ ] L4_B3_R1 | tag DayOnly | none | 10 x 2 x 6 | 163, 10, 9 | Day (top y 11)
- [ ] L4_B3_R2 | tag NightOnly | none | 12 x 2 x 8 | 180, 13, 9 | Night (top y 14)
- [ ] L4_B3_R3 | tag DayOnly | none | 10 x 2 x 6 | 195, 16, 9 | Day (top y 17)
- [ ] L4_B3_R4 | tag NightOnly | none | 12 x 2 x 8 | 212, 19, 9 | Night (top y 20)
- [ ] Lamp_L4_B3_L1 | none | none | 1.5 sphere, Neon | 166, 17, -9 | Both (cyan)
- [ ] Lamp_L4_B3_L2 | none | none | 1.5 sphere, Neon | 181, 20, -9 | Both (gold)
- [ ] Lamp_L4_B3_L3 | none | none | 1.5 sphere, Neon | 198, 23, -9 | Both (cyan)
- [ ] Lamp_L4_B3_L4 | none | none | 1.5 sphere, Neon | 213, 26, -9 | Both (gold)
- [ ] Lamp_L4_B3_R1 | none | none | 1.5 sphere, Neon | 163, 17, 9 | Both (gold)
- [ ] Lamp_L4_B3_R2 | none | none | 1.5 sphere, Neon | 180, 20, 9 | Both (cyan)
- [ ] Lamp_L4_B3_R3 | none | none | 1.5 sphere, Neon | 195, 23, 9 | Both (gold)
- [ ] Lamp_L4_B3_R4 | none | none | 1.5 sphere, Neon | 212, 26, 9 | Both (cyan)
- [ ] L4_Perch | tag NightOnly | none | 12 x 2 x 12 | 230, 22, 29 | Night (top y 23; gap 11 from Dock3)
- [ ] L4_PerchReturn | tag DayOnly | none | 10 x 2 x 6 | 245, 22, 26 | Day (top y 23; gap 4 from Perch)
- [ ] Lamp_L4_Perch | none | none | 1.5 sphere, Neon | 230, 30, 29 | Both (cyan, with a small star beside it)
- [ ] Lamp_L4_PerchReturn | none | none | 1.5 sphere, Neon | 245, 30, 26 | Both (gold)

**Beat 4: The Turnstile Hall (walls that exist in one world)**
- [ ] L4_Hall | none | none | 78 x 2 x 8 | 293, 22, 0 | Both (top y 23, void on both sides)
- [ ] L4_Wall1 | tag DayOnly | none | 4 x 18 x 24 | 264, 32, 0 | Day (z -12 to 12)
- [ ] L4_Wall2 | tag NightOnly | none | 4 x 18 x 24 | 280, 32, 0 | Night
- [ ] L4_Wall3 | tag DayOnly | none | 4 x 18 x 24 | 296, 32, 0 | Day
- [ ] L4_Wall4 | tag NightOnly | none | 4 x 18 x 24 | 312, 32, 0 | Night
- [ ] L4_Dock4 | none | none | 24 x 2 x 24 | 344, 22, 0 | Both (top y 23)
- [ ] CP4_Pad | tag Checkpoint | Order=4, StartWorld="Day" | 8 x 1 x 8 | 340, 23.5, 0 | Both

**Beat 5: The Night Leap**
- [ ] L4_FarDock | none | none | 24 x 2 x 24 | 380, 22, 0 | Both (top y 23, gap 12 from Dock4)
- [ ] L4_Exit | tag Exit | NeedsLantern=false | 2 x 8 x 8 | 386, 27, 0 | Both (glowing doorway)

**NPCs (scenery, no script, CanCollide false, BillboardGui visible within 20 studs)**
- [ ] Pip (Sunfolk) | DayOnly | feet 4, 0, 6 | "Welcome to Chain Bridge Canyon! Press E here to try the switch."
- [ ] Luma (Moonfolk) | NightOnly | feet 4, 0, -6 | "Past the plank, jumping does the switching for you."
- [ ] Pip (Sunfolk) | DayOnly | feet 44, 0, 8 | "Sun jumps are short. Moon jumps float. The Rim needs a floaty one!"
- [ ] Luma (Moonfolk) | NightOnly | feet 44, 0, -8 | "Look at your badge. Jump once, then once more if you need to."
- [ ] Luma (Moonfolk) | NightOnly | feet 58, 8, -4 | "Gold lamp means a sun stone. Cyan lamp means a moon stone."
- [ ] Pip (Sunfolk) | DayOnly | feet 58, 8, 4 | "Jump toward the lamp that is NOT your colour."
- [ ] Pip (Sunfolk) | DayOnly | feet 144, 8, 8 | "Stairs now! Same rule, but each step is higher."
- [ ] Luma (Moonfolk) | NightOnly | feet 232, 23, -8 | "A moon stone hides south of here. Only a floaty jump reaches it."
- [ ] Pip (Sunfolk) | DayOnly | feet 258, 23, 3 | "See a wall? Jump once and it fades. Then walk right through!"
- [ ] Luma (Moonfolk) | NightOnly | feet 342, 23, -6 | "Twelve steps is too far for the sun. Jump from the sun and fly!"

**Checkpoints (cold start, solo, no echo, 5 of 5 rows)**
- [ ] Order 0, CP0_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 1, CP1_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 2, CP2_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 3, CP3_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 4, CP4_Pad (Day): reset here, solo, cold start, reach L4_Exit: [ ] pass [ ] fail

**Star Shard**
- [ ] StarShard_L4 (Night only, on L4_Perch): a Night player touches it and gets "L4" in Shards and hears SfxShard. A Day player cannot see it. Route solo: Perch to L4_PerchReturn to Dock3. Route duo: a Night player jumps Dock3 to Perch and back to Dock3 with no swap, then the pair swaps and the other player does the same. Timing: see the Star Shard section of level-4-seesaw.md. [ ] pass [ ] fail

**Done checks**
- [ ] Full solo run, CP0_Pad to L4_Exit, no Skip, no hint, 9 minutes or less. [ ] pass [ ] fail
- [ ] Full duo run, 8 minutes or less. [ ] pass [ ] fail

---

### Levels 5 and 6: Lens Workshop and Mirror Works (M18)

Built by `src/tools/BuildLevels.luau` from section 4 of `design/levels/level-5-lens-workshop.md` (folder `Level5`, X = 2400) and `design/levels/level-6-mirror-works.md` (folder `Level6`, X = 3000); the parts lists there are the checklists. Check by `src/tools/M18Check.luau`.

- [ ] Folder Level5 | LevelIndex=5, Title="Lens Workshop", KillY=-50 | 5 checkpoints, 11 PortalWall, 1 Cube, 1 LaserEmitter, 1 LaserReceiver, StarShard_L5
- [ ] Folder Level6 | LevelIndex=6, Title="Mirror Works", KillY=-50 | 4 checkpoints, 7 PortalWall, 1 Cube, 1 LaserEmitter, 1 LaserReceiver, StarShard_L6

### Level 7: Eclipse Tower (Level 5 until M18)

Since M18 the tower is Level 7: folder `Workspace.Levels.Level7`, `LevelIndex` = 7, built around X = 3600, shard `StarShard_L7` with `ShardId` = "L7". Every row below keeps its `L5_` name and its position relative to the level origin. Attributes: `Title` = "Eclipse Tower", `KillY` = -40 (Floor 1 top is y 0, so -40 is 40 below it, PLAN.md 3.4).

- [ ] Folder Level7 | attributes LevelIndex=7, Title="Eclipse Tower", KillY=-40

**Beat 1: Sentry Gallery (floor 1)**
- [ ] L5_G1_Floor | none | none | 120 x 2 x 12 | 50, -1, 0 | Both (top y 0)
- [ ] L5_G1_WallN | none | none | 120 x 18 x 2 | 50, 9, -7 | Both
- [ ] L5_G1_WallS | none | none | 120 x 18 x 2 | 50, 9, 7 | Both
- [ ] L5_G1_WallW | none | none | 2 x 18 x 12 | -11, 9, 0 | Both
- [ ] CP0_Pad | tag Checkpoint | Order=0, StartWorld="Day" | 8 x 1 x 8 | 0, 0.5, 0 | Both (SpawnLocation on it, Neutral = true)
- [ ] L5_Sentry1 statue | none | none | 3 x 6 x 3 | 24, 3, -4.5 | Both | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] L5_Sentry1 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=8; PrimaryPart Pivot at 24, 3, -3 | Both
- [ ] L5_Sentry1 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 24, 3, 2 | Day (CanCollide false)
- [ ] L5_Sentry2 statue | none | none | 3 x 6 x 3 | 90, 3, -4.5 | Both | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] L5_Sentry2 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=6; PrimaryPart Pivot at 90, 3, -3 | Both
- [ ] L5_Sentry2 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 90, 3, 2 | Day (CanCollide false)
- [ ] CP1_Pad | tag Checkpoint | Order=1, StartWorld="Day" | 8 x 1 x 8 | 40, 0.5, 0 | Both (pocket P1, x 34 to 46)
- [ ] L5_ThornField_G1 | tags Hazard, NightOnly | none | 20 x 1 x 12 | 58, 0.5, 0 | Night (CanCollide false)
- [ ] L5_Ramp1 (WedgePart) | none | none | 12 x 20 x 40, Orientation Y = 90 so the high end is east (PLAN.md 3.4, verify V26) | 130, 10, 0 | Both
- [ ] CP2_Pad | tag Checkpoint | Order=2, StartWorld="Day" | 8 x 1 x 8 | 158, 20.5, 0 | Both (top of ramp 1, before the first pedestal)

**Beat 2: Relay Works (floor 2)**
- [ ] L5_F2_Landing | none | none | 30 x 2 x 12 | 165, 19, 0 | Both (top y 20)
- [ ] PED_A | tag Pedestal | Order=3, StartWorld="Day" | 4 x 4 x 4 | 172, 22, 0 | Both
- [ ] L5_Lantern | tag Lantern (Model) | none | 2 x 3 x 2 | 172, 25.5, 0 | Both
- [ ] L5_F2_StretchA | tag DayOnly | none | 32 x 2 x 8 | 196, 19, 0 | Day
- [ ] L5_F2_IslandB | none | none | 24 x 2 x 24 | 224, 19, 0 | Both
- [ ] PED_B | tag Pedestal | Order=4, StartWorld="Day" | 4 x 4 x 4 | 230, 22, 0 | Both
- [ ] PlateRelay | tags Plate, DayOnly | Signal="L5_RelayGate" | 6 x 1 x 6 | 221, 20, 8 | Day (half-sunk, top 20.5)
- [ ] GateRelay | tag Mover, NightOnly | Signal="L5_RelayGate", MoveOffset=(0,-20,0), MoveTime=1.5, Latch=false | 4 x 18 x 32 | closed 240, 29, 0 (open 240, 9, 0) | Night
- [ ] L5_F2_StretchB | tag NightOnly | none | 32 x 2 x 8 | 252, 19, 0 | Night
- [ ] L5_F2_IslandC | none | none | 24 x 2 x 24 | 280, 19, 0 | Both
- [ ] PED_C | tag Pedestal | Order=5, StartWorld="Night" | 4 x 4 x 4 | 276, 22, 0 | Both

**Beat 3: Seesaw Gears (linked zone)**
- [ ] L5_Zone_Linked | tag Zone | SwitchMode="Linked" | 84 x 60 x 100 | 330, 30, 0 | none (Transparency 1, CanCollide false; x 288 to 372)
- [ ] L5_Seesaw_L1 | tag NightOnly | none | 12 x 2 x 8 | 304, 19, -9 | Night (top y 20)
- [ ] L5_Seesaw_L2 | tag DayOnly | none | 10 x 2 x 6 | 319, 19, -9 | Day
- [ ] L5_Seesaw_L3 | tag NightOnly | none | 12 x 2 x 8 | 336, 19, -9 | Night
- [ ] L5_Seesaw_R1 | tag DayOnly | none | 10 x 2 x 6 | 301, 19, 9 | Day
- [ ] L5_Seesaw_R2 | tag NightOnly | none | 12 x 2 x 8 | 318, 19, 9 | Night
- [ ] L5_Seesaw_R3 | tag DayOnly | none | 10 x 2 x 6 | 334, 19, 9 | Day (x 329..339, gap 7 to Island D)
- [ ] Lamp_L5_Seesaw_L1 | none | none | 1.5 sphere, Neon | 304, 26, -9 | Both (cyan)
- [ ] Lamp_L5_Seesaw_L2 | none | none | 1.5 sphere, Neon | 319, 26, -9 | Both (gold)
- [ ] Lamp_L5_Seesaw_L3 | none | none | 1.5 sphere, Neon | 336, 26, -9 | Both (cyan)
- [ ] Lamp_L5_Seesaw_R1 | none | none | 1.5 sphere, Neon | 301, 26, 9 | Both (gold)
- [ ] Lamp_L5_Seesaw_R2 | none | none | 1.5 sphere, Neon | 318, 26, 9 | Both (cyan)
- [ ] Lamp_L5_Seesaw_R3 | none | none | 1.5 sphere, Neon | 334, 26, 9 | Both (gold)
- [ ] L5_IslandD | none | none | 24 x 2 x 24 | 358, 19, 0 | Both (top y 20)
- [ ] PED_D | tag Pedestal | Order=6, StartWorld="Day" | 4 x 4 x 4 | 364, 22, 0 | Both (inside the linked zone)

**Beat 4: The Great Clock (AutoFlip zone)**
- [ ] L5_Ramp2 (WedgePart) | none | none | 12 x 20 x 40, Orientation Y = 90 so the high end is east (PLAN.md 3.4, verify V26) | 390, 30, 0 | Both (rises 20 to 40)
- [ ] L5_Zone_Auto | tag Zone | SwitchMode="AutoFlip" | 392 x 76 x 120 | 606, 62, 0 | none (x 410 to 802, y 24 to 100, z -60 to 60; covers Beats 4 to 6 and the Gear Floor)
- [ ] L5_K0 | none | none | 40 x 8 x 24 | 430, 36, 0 | Both (top y 40)
- [ ] L5_GearFloor | tag Hazard | none | 160 x 2 x 57 | 490, 31, -16.5 | Both (top y 32, CanCollide false; a fall here respawns you)
- [ ] L5_K1 | none | none | 24 x 8 x 24 | 494, 36, 0 | Both
- [ ] L5_K2 | none | none | 24 x 8 x 24 | 550, 36, 0 | Both
- [ ] L5_BridgeD | tag DayOnly | none | 32 x 2 x 8 | 466, 39, 0 | Day (top y 40)
- [ ] L5_BridgeN | tag NightOnly | none | 32 x 2 x 8 | 522, 39, 0 | Night (top y 40)
- [ ] PED_E | tag Pedestal | Order=7, StartWorld="Day" | 4 x 4 x 4 | 436, 42, 6 | Both (on K0)
- [ ] PED_F | tag Pedestal | Order=8, StartWorld="Day" | 4 x 4 x 4 | 494, 42, 6 | Both (on K1)
- [ ] PED_G | tag Pedestal | Order=9, StartWorld="Day" | 4 x 4 x 4 | 550, 42, 6 | Both (on K2)
- [ ] GreatClock_Dial | none | none | 48 across, 4 thick | 560, 95, -60 | Both (static, faces +Z; right half gold, left half indigo)
- [ ] GreatClock_Hand | tag FlipClock | none | hand 22 long (PrimaryPart Pivot on dial centre) | 560, 95, -58 | Both (turns only; the dial is a separate model)
- [ ] MiniClock_E | tag FlipClock | none | 8 across | beside PED_E, 10 above floor, 12 north | Both
- [ ] MiniClock_F | tag FlipClock | none | 8 across | beside PED_F, 10 above floor, 12 north | Both
- [ ] MiniClock_G | tag FlipClock | none | 8 across | beside PED_G, 10 above floor, 12 north | Both

**Beat 5: Clockwork Climb**
- [ ] L5_RunD1 | tag DayOnly | none | 10 x 2 x 8 | 571, 42, 0 | Day (top y 43)
- [ ] L5_RunD2 | tag DayOnly | none | 10 x 2 x 8 | 585, 45, 0 | Day (top y 46)
- [ ] L5_R1 | none | none | 24 x 2 x 24 | 606, 48, 0 | Both (top y 49)
- [ ] PED_H | tag Pedestal | Order=10, StartWorld="Day" | 4 x 4 x 4 | 606, 51, 6 | Both (on R1)
- [ ] L5_RunN1 | tag NightOnly | none | 12 x 2 x 8 | 634, 53, 0 | Night (top y 54)
- [ ] L5_R2 | none | none | 24 x 2 x 24 | 662, 58, 0 | Both (top y 59)
- [ ] PED_I | tag Pedestal | Order=11, StartWorld="Day" | 4 x 4 x 4 | 662, 61, 6 | Both (on R2)
- [ ] MiniClock_H | tag FlipClock | none | 8 across | beside PED_H, 10 above floor, 12 north | Both
- [ ] MiniClock_I | tag FlipClock | none | 8 across | beside PED_I, 10 above floor, 12 north | Both

**Beat 6: The Last Minute and the Sunrise**
- [ ] L5_C1_Floor | none | none | 48 x 2 x 8 | 698, 58, 0 | Both (top y 59)
- [ ] L5_Sentry3 statue | none | none | 3 x 6 x 3 | 690, 62, -5.5 | Both (outside the floor edge, as the doc says) | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] L5_Sentry3 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=6; PrimaryPart Pivot at 690, 62, -4 | Both
- [ ] L5_Sentry3 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 690, 62, 1 | Day (CanCollide false)
- [ ] L5_Sentry4 statue | none | none | 3 x 6 x 3 | 706, 62, -5.5 | Both | walk-through: CanCollide, CanTouch, CanQuery all false (PLAN.md Q16)
- [ ] L5_Sentry4 Sweeper model | tag Sweeper | SweepDegrees=120, SweepTime=5; PrimaryPart Pivot at 706, 62, -4 | Both
- [ ] L5_Sentry4 Beam | tags Hazard, DayOnly | none | 2 x 2 x 10 | centre 706, 62, 1 | Day (CanCollide false)
- [ ] L5_Q1 | none | none | 16 x 2 x 16 | 730, 58, 0 | Both (top y 59)
- [ ] PED_J | tag Pedestal | Order=12, StartWorld="Day" | 4 x 4 x 4 | 730, 61, 5 | Both (on Q1)
- [ ] L5_C2_Floor | none | none | 48 x 2 x 8 | 762, 58, 0 | Both
- [ ] L5_ThornField_C2 | tags Hazard, NightOnly | none | 34 x 1 x 8 | 762, 59.5, 0 | Night (CanCollide false)
- [ ] L5_Q2 | none | none | 16 x 2 x 16 | 794, 58, 0 | Both
- [ ] PED_K | tag Pedestal | Order=13, StartWorld="Day" | 4 x 4 x 4 | 794, 61, 5 | Both (on Q2)
- [ ] L5_Ramp3 (WedgePart) | none | none | 12 x 20 x 40, Orientation Y = 90 so the high end is east (PLAN.md 3.4, verify V26) | 822, 69, 0 | Both (rises 59 to 79, outside AutoFlip zone)
- [ ] L5_Altar | none | none | 24 x 2 x 24 | 854, 78, 0 | Both (top y 79)
- [ ] PlateDawn | tag Plate | Signal="L5_Dawn" | 6 x 1 x 6 | 850, 79, 0 | Both (half-sunk, top 79.5)
- [ ] SunDisc | tag Mover | Signal="L5_Dawn", MoveOffset=(0,90,0), MoveTime=3, Latch=true | 60 x 60 x 60 (Ball, Neon, SolaraGold) | rest 960, 20, 0 (open 960, 110, 0) | Both (CanCollide false)
- [ ] EclipseLamp | tag Exit | NeedsLantern=true | 2 x 8 x 8 | 862, 83, 0 | Both (glowing ring doorway)
- [ ] MiniClock_Q1 | tag FlipClock | none | 8 across | beside Q1 pedestal, 10 above floor, 12 north | Both
- [ ] MiniClock_Q2 | tag FlipClock | none | 8 across | beside Q2 pedestal, 10 above floor, 12 north | Both

**Star Shard (ride the flip, Beat 4 area)**
- [ ] L5_Perch | tag DayOnly | none | 12 x 2 x 12 | 494, 39, -29 | Day (top y 40, gap 11 north of K1)
- [ ] StarShard_L5 | tags StarShard, DayOnly | ShardId="L5" | 2 x 2 x 2 | 494, 42, -29 | Day (floats 1 above Perch, CanCollide false)
- [ ] Lamp_L5_Perch | none | none | 1.5 sphere, Neon | 494, 46, -29 | Both (gold)

**NPCs (scenery, no script, CanCollide false, BillboardGui visible within 20 studs)**
- [ ] Pip (Sunfolk) | DayOnly | feet 6, 0, 3 | "The tower is tall! Sentries first. They only watch by day."
- [ ] Luma (Moonfolk) | NightOnly | feet 6, 0, -3 | "Thorns grow by night. Cross them by day."
- [ ] Pip (Sunfolk) | DayOnly | feet 154, 20, 3 | "Take the lantern with F. Keepers cannot switch while they hold it."
- [ ] Luma (Moonfolk) | NightOnly | feet 226, 20, -6 | "Stand on the sun plate, press E, and the echo holds the gate."
- [ ] Pip (Sunfolk) | DayOnly | feet 216, 20, 6 | "A friend can hold the plate instead of the echo!"
- [ ] Luma (Moonfolk) | NightOnly | feet 286, 20, -6 | "Jump to swap worlds. The lantern comes with you." (on Island C)
- [ ] Pip (Sunfolk) | DayOnly | feet 286, 20, 6 | "The holder cannot press E. Their partner presses it for both!" (on Island C)
- [ ] Pip (Sunfolk) | DayOnly | feet 414, 40, 3 | "The great clock! Gold half is day, blue half is night."
- [ ] Luma (Moonfolk) | NightOnly | feet 414, 40, -3 | "Listen for the tick. The world changes one second later."
- [ ] Pip (Sunfolk) | DayOnly | feet 444, 40, 3 | "Bridges appear only when their world is awake. Wait for the hand."
- [ ] Luma (Moonfolk) | NightOnly | feet 492, 40, 9 | "A golden perch hides north. Jump on the tick and ride the change!"
- [ ] Pip (Sunfolk) | DayOnly | feet 604, 49, -4 | "Run when the world changes. You have about three seconds."
- [ ] Luma (Moonfolk) | NightOnly | feet 660, 59, -4 | "Rest on each pad. Put the lantern down and breathe."
- [ ] Pip (Sunfolk) | DayOnly | feet 728, 59, -4 | "Sentries wake by day. Cross while they sleep."
- [ ] Luma (Moonfolk) | NightOnly | feet 736, 59, 4 | "Thorns wake by night. Cross while they sleep."
- [ ] Pip (Sunfolk) | DayOnly | feet 846, 79, -6 | "Almost there! Step on the golden plate, then touch the Eclipse Lamp."

**Checkpoints (cold start, solo, with the lantern on that pedestal; 14 of 14 rows)**
- [ ] Order 0, CP0_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 1, CP1_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 2, CP2_Pad (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 3, PED_A (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 4, PED_B (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 5, PED_C (Night): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 6, PED_D (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 7, PED_E (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 8, PED_F (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 9, PED_G (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 10, PED_H (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 11, PED_I (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 12, PED_J (Day): reset here, solo, cold start, reach next checkpoint: [ ] pass [ ] fail
- [ ] Order 13, PED_K (Day): reset here, solo, cold start, reach EclipseLamp: [ ] pass [ ] fail

**Star Shard**
- [ ] StarShard_L5 (Day only, on L5_Perch): ride the flip. Route and timing: see the Star Shard section of level-5-eclipse-tower.md. A Day player touching it gets "L5" in Shards and hears SfxShard. A Night player cannot see it. [ ] pass [ ] fail

**Done checks**
- [ ] Full solo run, CP0_Pad to touching EclipseLamp, no Skip, no hint, 18 minutes or less; sunrise plays and the time shows. [ ] pass [ ] fail
- [ ] Full duo run, 14 minutes or less; sunrise plays. [ ] pass [ ] fail

---

## 2. Test matrix

Each row is one beat. Tick the three columns only after the run is done. "Cannot get stuck" means a player who fails can always reach a reset path and try again. The hint text is copied from the hint table of that level's document (section 9), chosen by the player's checkpoint Order. The Solo and Duo columns of the hint table are shown as "Solo:" and "Duo:" where the document has both.

| Level | Beat | Solo passes | Duo passes | Cannot get stuck | Hint text (checkpoint Order) |
|---|---|---|---|---|---|
| 1 | 1 Dock and Tall Step | [ ] | [ ] | [ ] | Order 0: "Press E. Night jumps go higher. Climb the big stone step." |
| 1 | 2 Glass Bridge | [ ] | [ ] | [ ] | Order 1: "The glass bridge only exists in Day. Press E to bring it back." |
| 1 | 3 Petal Hop | [ ] | [ ] | [ ] | Order 2: "Jump from the last petal and press E in the air." |
| 1 | 4 Twin Plates | [ ] | [ ] | [ ] | Order 3: "Stand on the sun plate, press E, then run to the moon plate." |
| 1 | 5 Dawn Door | [ ] | [ ] | [ ] | Order 4: "Jump off the sun petal and press E in the air to reach the moon cap." |
| 2 | 1 Sleepy Hall | [ ] | [ ] | [ ] | Order 0: "Press E before the beam reaches you. Sentries sleep at night." |
| 2 | 2 Thorn Garden | [ ] | [ ] | [ ] | Order 1: "Thorns exist only in Night. Cross them in the sun, then switch." |
| 2 | 3 Sundial Bridge | [ ] | [ ] | [ ] | Order 2: "Night to the alcove, Day to step on the sundial, Night to cross." |
| 2 | 4 Moondial Bridge | [ ] | [ ] | [ ] | Order 3: "Step on the moondial at night, then switch to day to cross." |
| 2 | 5 Zigzag Courtyard | [ ] | [ ] | [ ] | Order 4: "Sun over the thorns, moon past the sentry, then sun again." Order 5: "Thorns are harmless in the sun. Press E, then run to the exit." |
| 3 | 1 Lantern Hall | [ ] | [ ] | [ ] | Order 0: "Go to the pedestal and press F to take the lantern. Carry it east." Order 1: "Carry the lantern to the next pedestal and press F to place it." |
| 3 | 2 Hand-off | [ ] | [ ] | [ ] | Order 2: "Be in Day for the glass bridge. Set the lantern down on the far island." Order 3: "Set the lantern down, press E, pick it up. Then cross the moon bridge." |
| 3 | 3 Held Gate 1 | [ ] | [ ] | [ ] | Order 4: "Set it down. Stand on the moon plate, press E, fetch the lantern, go." |
| 3 | 4 Stepping Stones | [ ] | [ ] | [ ] | Order 5: "Set it down. Stand on the sun plate, press E, fetch the lantern, leap." |
| 3 | 5 Relay Run | [ ] | [ ] | [ ] | Order 6: "Set it down, press E, pick it up. Then hop the sun steps." Order 7: "Set it down, press E, pick it up. Then leap the moon stones to the door." |
| 4 | 1 The Rim | [ ] | [ ] | [ ] | Order 0. Solo: "Jump flips your world. A Night jump is floaty and can climb the Rim." Duo: "Night player jumps the Rim, then press E and the other one climbs." |
| 4 | 2 The Seesaw Stones | [ ] | [ ] | [ ] | Order 1. Solo: "Jump toward the lamp whose colour is NOT the stone you stand on." Duo: "Pick different lanes. Jump, then press E at take-off." |
| 4 | 3 The Stairs and the Perch | [ ] | [ ] | [ ] | Order 2. Solo: "Stairs rise 3 each. Same lamp rule: jump toward the other colour." Duo: "Jump first, then press E. Pressing E too early drops you!" |
| 4 | 4 The Turnstile Hall | [ ] | [ ] | [ ] | Order 3. Solo: "If you see a wall, jump once in the pocket and it fades." Duo: "Press E when both stand in pockets. Each swap clears one wall." |
| 4 | 5 The Night Leap | [ ] | [ ] | [ ] | Order 4. Solo: "Stand in Day, then jump. The Night flight crosses the gap." Duo: "The Night player jumps first. Then press E for the other." |
| 5 | 1 Sentry Gallery | [ ] | [ ] | [ ] | Orders 0 to 2 (doc: Beat 1). Order 0. Solo: "Sentries sleep at night; thorns only grow at night. Switch in the pockets." Duo: "Same rules as before. Each of you switches in the pockets." Order 1. Solo: "Thorns are harmless by day. Cross them in the sun, pass sentries by moon." Duo: "Thorns are harmless by day. Switch before each hazard." Order 2. Solo: "Take the lantern from the first pedestal with F. Day path first." Duo: "Take the lantern with F. The holder cannot press E." |
| 5 | 2 Relay Works | [ ] | [ ] | [ ] | Orders 3 and 4 (doc: Beat 2). Order 3, solo and duo: "Carry the lantern over the sun bridge to the next pedestal." Order 4. Solo: "Place the lantern, stand on the plate, press E, then walk back for it." Duo: "One of you stands on the plate. The other carries the lantern through." |
| 5 | 3 Seesaw Gears | [ ] | [ ] | [ ] | Orders 5 and 6 (doc: Beat 3). Order 5. Solo: "Jump toward the lamp of the other colour. The lantern jumps with you." Duo: "The lantern holder cannot press E. The other player swaps you both." Order 6. Solo: "Up the ramp is the great clock. It flips the world every 6 seconds." Duo: "Up the ramp is the great clock. It flips the world for both of you." |
| 5 | 4 The Great Clock | [ ] | [ ] | [ ] | Orders 7 and 8 (doc: Beat 4). Solo: "Wait for the right half of the clock, then cross. Rest on each pedestal." Duo: "Wait for the right half of the clock, then cross together." |
| 5 | 5 Clockwork Climb | [ ] | [ ] | [ ] | Orders 9 and 10 (doc: Beat 5). Solo: "Start the moment the world changes. Each run takes about 3 seconds." Duo: "Start the moment the world changes. Call "Wait!" if you are not ready." |
| 5 | 6 The Last Minute and the Sunrise | [ ] | [ ] | [ ] | Orders 11 to 13 (doc: Beat 6). Orders 11 and 12. Solo: "Run between pads. Sentries sleep at night; thorns sleep by day." Duo: "Run between pads together. Sentries sleep at night; thorns by day." Order 13. Solo: "Carry the lantern up the ramp and touch the Eclipse Lamp." Duo: "The lantern holder touches the Eclipse Lamp. Step on the plate first." |

---

## 3. Glossary

Plain meanings of every tag and attribute in PLAN.md (sections 5.5 and 5.6), plus the server-set names a builder should never type by hand (section 5.4).

**Tags** (put them on a part with the Tag Editor)

| Tag | Put it on | Plain meaning |
|---|---|---|
| `DayOnly` | Part or Model | The part exists and is solid only for players in Day. Other players fall through it. |
| `NightOnly` | Part or Model | The part exists and is solid only for players in Night. |
| `Plate` | Part, 6 x 1 x 6 | A floor pad that counts as pressed while a player (or their echo) in the matching world stands on it. Place it half-sunk: centre at floor height. |
| `Mover` | Part or Model (anchored) | A bridge, gate or door that moves to its offset while its Signal is on. |
| `Sweeper` | Model with a PrimaryPart | A part that swings back and forth around its PrimaryPart, like a sentry's arm. |
| `Hazard` | Part | Sends a player to their checkpoint if the part exists in that player's world. |
| `Checkpoint` | Part, 8 x 1 x 8 | A pad that saves your place, but only if its Order is higher than yours. |
| `Pedestal` | Part, 4 x 4 x 4, always Both | Where the lantern is set down and picked up. In lantern levels it is also a checkpoint. |
| `Lantern` | Model, one per lantern level | The lantern you carry. It starts on the lowest-Order pedestal. |
| `Exit` | Part | Touching it ends the level. If NeedsLantern is true, only the lantern holder counts. |
| `StarShard` | Part or Model | A hidden collectible. Each player can collect it once. |
| `Zone` | Invisible Part, CanCollide false, Transparency 1 | An invisible box that sets the switching rule inside it (SwitchMode). |
| `FlipClock` | Model with a PrimaryPart (the hand pivot) | A clock hand that the game turns to show the auto-flip phase. |

**Attributes** (builder attributes, set in the Properties window)

| Attribute | On | Type and default | Plain meaning |
|---|---|---|---|
| `LevelIndex` | Level folder | number 1 to 5, required | Which level this folder is. |
| `Title` | Level folder | text, required | The level's name shown to players. |
| `KillY` | Level folder | number, required | Height below which a player is respawned. 40 below the lowest part top, counting a hazard sea (PLAN.md 3.4). |
| `Signal` | Plate, Mover | text, required | A name that links plates to the movers they control. Written as `L<n>_<Name>`. |
| `MoveOffset` | Mover | Vector3, default (0,0,0) | How far the mover moves, in studs, when its signal is on. |
| `TurnDegrees` | Mover | number, default 0 | How far the mover turns around the Y axis when its signal is on. |
| `MoveTime` | Mover | seconds, default 1 | How long the move takes. |
| `Latch` | Mover | true or false, default false | Once on, it stays on until the level is reset. Only use it to open a path. |
| `SweepDegrees` | Sweeper | number, default 90 | Total angle the Sweeper swings. |
| `SweepTime` | Sweeper | seconds, default 4 | Time for one full back-and-forth swing. |
| `Order` | Checkpoint, Pedestal | whole number, unique per level, 0 = level start | The checkpoint's rank. You only move forward to higher numbers. |
| `StartWorld` | Checkpoint, Pedestal | "Day" or "Night", default "Day" | The world a player is put into when they respawn here. |
| `NeedsLantern` | Exit | true or false, default false | If true, only the lantern holder can finish the level here. |
| `ShardId` | StarShard | "L1" to "L5" | Which level's Star Shard this is. |
| `SwitchMode` | Zone | "Linked", "AutoFlip" or "NoSwitch" | The switching rule inside the zone. |

**Server-set names** (the game sets these; do not type them by hand)

| Name | Where | Plain meaning |
|---|---|---|
| `World` | Player, echo model | The player's or echo's current world ("Day" or "Night"). |
| `SwitchMode` | Player | Current switching rule for that player: Normal, Linked, JumpFlip, AutoFlip or NoSwitch. |
| `HoldingLantern` | Player | True while the player holds the lantern. |
| `CheckpointOrder` | Player | The player's current checkpoint Order. |
| `FreeHints` | Player | 1 while the free hint for this level is unused, 0 after. |
| `Shards` | Player | Text list of collected shards, for example "L1,L3". |
| `LevelReached` | Player | Highest level the player has unlocked. |
| `Pressed` | Plate | True while a player or echo in the matching world is on the plate. |
| `OwnerUserId` | Echo model | Who the echo belongs to. |
| `Mode` | ReplicatedStorage | "Solo" with one player, "Duo" with two. |
| `Level` | ReplicatedStorage | Current level, 1 to 5. |
| `LevelStart`, `RunStart` | ReplicatedStorage | Server times for the level and the run. |
| `RunRanked` | ReplicatedStorage | True while the run can go on the leaderboard. |

---

## 4. Install, settings and before publish

Tick each box only when its check passes. PLAN.md milestone M12 is done only when every box in this section is ticked.

### 4.1 Install the 7 scripts (PLAN.md 5.3; `Portals` since M16)

Create the object in Studio at the Explorer location, with the exact name and type, open it, select all, paste the file's contents.

- [ ] `src/shared/Shared.luau` -> ReplicatedStorage.Shared (ModuleScript). Check: Play prints `[Shared] self-test ok`.
- [ ] `src/server/GameServer.server.luau` -> ServerScriptService.GameServer (Script). Check: Play prints no red error in the Output window.
- [ ] `src/server/Data.luau` -> ServerScriptService.Data (ModuleScript). Check: join, collect a shard, leave, rejoin: the shard is still collected (PLAN.md 5.7).
- [ ] `src/server/Shop.luau` -> ServerScriptService.Shop (ModuleScript). Check: monetization.md section 11 check 1 passes.
- [ ] `src/server/Portals.luau` -> ServerScriptService.Portals (ModuleScript). Check: `M16Check` and `M17Check` pass.
- [ ] `src/client/WorldClient.client.luau` -> StarterPlayer.StarterPlayerScripts.WorldClient (LocalScript). Check: pressing E changes the badge and the lighting.
- [ ] `src/client/HUDClient.client.luau` -> StarterGui.HUD.HUDClient (LocalScript). Check: the HUD shows `WorldBadge`, `MenuButton`, `HintButton` and `ResetButton`.
- [ ] Script count. Check: type `Script` in the Explorer filter box: exactly these 7 match (art-audio.md section 13 item 15).

### 4.2 Studio settings (PLAN.md 5.1)

- [ ] Avatar type R15 only
- [ ] Max players 12 (M29: lobby servers hold 12; a run server only ever gets its 1 or 2 teleported players)
- [ ] Studio Access to API Services On
- [ ] Private servers On, price Free
- [ ] `Workspace.StreamingEnabled` false; `Workspace.Gravity` 196.2
- [ ] `StarterPlayer`: CharacterUseJumpPower true, CharacterJumpPower 50, CharacterWalkSpeed 16
- [ ] `StarterPlayer.AutoJumpEnabled` false (verify V25)
- [ ] Lighting, Atmosphere, Bloom, ColorCorrection, MaterialService fixed values equal art-audio.md 3.1 (read each in the Properties window)
- [ ] `Players.RespawnTime` 1 (verify V22)
- [ ] Collision group `Characters` does not collide with `Characters`

Check for 4.2: open each setting and compare with PLAN.md 5.1 line by line. Fail on any difference.

### 4.3 Every check in PLAN.md

- [ ] 2.1 worlds  - [ ] 2.2 switch cooldown  - [ ] 2.3 blocking  - [ ] 2.4 server world  - [ ] 2.5 echo
- [ ] 2.6 hazards  - [ ] 2.7 lantern  - [ ] 2.8 linked  - [ ] 2.9 auto-flip  - [ ] 2.10 outlines
- [ ] 2.11 callouts  - [ ] 2.12 music
- [ ] 3 constants print matches PLAN.md section 3
- [ ] 4.3 every checkpoint has a cold-start line in section 1 of this file, and each is ticked
- [ ] 5.6 a deliberately broken test part gives exactly one builder warning
- [ ] 5.7 saved data survives a rejoin
- [ ] 5.8 a run with a Skip shows "Unranked" and leaves the board unchanged
- [ ] M1  - [ ] M2  - [ ] M3  - [ ] M4  - [ ] M5  - [ ] M6
- [ ] M7  - [ ] M8  - [ ] M9  - [ ] M10  - [ ] M11  - [ ] M12 (all other boxes in this section ticked first)
- [ ] M13 Mischief and extras (after M12): the PLAN.md 2.13 check and the M13 check both pass

### 4.4 Other documents' checks

- [ ] art-audio.md section 13, items 1 to 16, all pass
- [ ] monetization.md section 11, checks 1 to 16, all pass
- [ ] Every level document section 12 (done checks) pass, Levels 1 to 5

### 4.5 Verify items recorded

Write the date and the answer for each item. A blank answer fails this box. If an answer changes a number, follow the "If wrong" column where the item is listed.

| Items | Listed in | Date | Answer |
|---|---|---|---|
| V1 to V29 | PLAN.md 9.1 | | |
| VA1 to VA13 | art-audio.md section 12 | | |
| MV1 to MV17 | monetization.md section 10 | | |
| Q1 to Q11 answered by the owner (or default used) | PLAN.md 9.2 | | |

- [ ] Every row above has a date and an answer for each item

### 4.5b Audio links (art-audio.md Check 9 d)

| Sound | Asset | Creator Store link | Length |
|---|---|---|---|
| `MusicDay` | Peaceful Pastures (a), APMOfficial, free | https://create.roblox.com/store/asset/9043424065 | 160.392 s |
| `MusicNight` | SPOOKY PLACE, Myuu (Horror Collection), DistrokidOfficial, free | https://create.roblox.com/store/asset/139332710701596 | 148 s |
| backup for `MusicNight` | FEELING UNEASY, Myuu (Horror Collection, Vol. 2), DistrokidOfficial, free | https://create.roblox.com/store/asset/117508801974613 | 156 s |

Night was changed to a different, creepier track on 19 Nov 2026 at the owner's request (PLAN.md 2.12, M14 status); the two now loop each on its own (art-audio 8.4). The owner listens and keeps it or takes the backup.

### 4.5c Textures (PLAN.md M20 and M22; the owner does this, or the agent when the owner asks, as on 24 Nov)

- [ ] The images are already in `assets/textures/`: 4 procedural `cube_*.png` (`python -I src/tools/make_textures.py`, M20) and 53 CC0 photo `*.jpg` maps for 17 materials (`python -I src/tools/fetch_textures.py <a scratch folder outside the repo>`, M22). The `lens_*.png` files are no longer used.
- [ ] In Studio: Window, Asset Manager, Bulk Import, pick the 4 `cube_*.png` and the 53 `*.jpg` files. Each becomes an Image.
- [ ] In the Asset Manager, right-click each image, Copy ID, and put the number into its row of the `TEXTURES` table in `src/tools/SetupPlace.luau`: the columns are ColorMap (`<material>_color`), NormalMap (`_normal`), RoughnessMap (`_roughness`) and MetalnessMap (`_metalness`, only `woodplanks` and `metal` have one; leave 0 for the rest). `DD_Cube` takes the four `cube_` files. Or send the ids to the test agent, who fills them in.
- [ ] Run `SetupPlace` again (Command Bar, edit mode), then `M20Check` and `M22Check` in Play: the texture lines say PASS instead of SKIP.

### 4.5d Portal gun mesh (PLAN.md M23; the owner does this)

- [ ] `python -I src/tools/make_gun.py` writes `assets/models/portal_gun.obj` and `.mtl`.
- [ ] In Studio: File, Import 3D, pick `assets/models/portal_gun.obj`. In the importer: File Dimensions in studs, keep the parts separate (one Model of MeshParts), Import.
- [ ] Rename the new Model to `PortalGunMesh` and drag it into `ServerStorage` (Explorer).
- [ ] Run `SetupPlace` again: the Lens tool is rebuilt from the mesh. `M23Check` in Play: the mesh line says PASS instead of SKIP.
- [ ] Sounds: `python -I src/tools/make_sfx.py` writes 3 WAVs to `assets/audio/`. Bulk Import them in the Asset Manager (Audio), copy each id into the `SFX` table in `SetupPlace.luau`, and run `SetupPlace` again.

### 4.6 Before publish

- [ ] Every `ASSET_ID_*`, `PRODUCT_ID_*` and `PASS_ID_*` placeholder replaced (monetization.md check 2, art-audio.md section 13 item 16)
- [ ] Icon and thumbnails uploaded (art-audio.md section 11)
- [ ] Store page text pasted (monetization.md section 9)
- [ ] A friend who has never seen the game finishes Level 1 without being told anything
- [ ] Publish to Roblox; join the live game once from another device and finish Level 1
