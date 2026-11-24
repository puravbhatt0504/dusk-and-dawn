# Level 2: Sleeping Sentries

Follows PLAN.md section 6 (template) exactly. Constants come from PLAN.md section 3. Words defined in PLAN.md (stud, world, tag, attribute, echo, signal, check) are used the same way here. This level only uses ideas taught in Level 1: the E switch, world-tagged parts, plates, the mid-air switch, and the echo. **Level origin** = the floor top directly under the centre of `CP0_Pad` (PLAN.md 3.4). East = +X, North = -Z, up = +Y. Part positions are the part's centre relative to the level origin. In the real map add `(600, 0, 0)` because Level 2 is built around X = 600 (PLAN.md 3.4).

## 1. Summary

New idea: **some dangers exist in only one world, and a lever in one world can move a path in the other.** Location: the Statue Gardens, a hedge maze of stone sentries on a floating island. Surprise: you press E and the whole sweeping garden of light beams falls asleep, but now the lawn is full of thorns; later you step on a sundial in Day and a bridge swings into place in Night. Beats: 5. Target time: **solo 6 to 8 minutes, duo 5 to 6 minutes** (first-time players).

## 2. Teaches

- Sentry beams are hazards in Day only; they sleep at Night: Beat 1.
- Thorns are hazards in Night only; walk over them in Day: Beat 2.
- Plan your switch: find a clear pocket (a switch-safe spot) between a Day hazard and a Night hazard: Beat 2.
- A plate in one world can move a bridge in the other world (cross-world lever): Beat 3 (Day plate, Night bridge) and Beat 4 (Night plate, Day bridge).
- Levers latch open, so the lever holder and the crosser can be the same player, or two players who clear each other's path: Beats 3 and 4.
- Chaining switches in a rhythm (Day, Night, Day) through alternating hazards: Beat 5.
- Optional: the high mid-air switch (jump high in Night, switch at the top, land on a Day-only balcony): Star Shard.

## 3. Layout

```
 Top-down. East = right (+X). North = up the page (-Z). 1 character = about 3 studs.
 All floors are y = 0 (top). Hedges are 18 tall (the three nook walls are 22). Chasms are 22 wide with a cloud sea 10 below.

 x:  0      24     62      82 P1  100      114        132         150     172        196     214     244
     BEAT 1: HALL          BEAT 2: THORNS+SENTRY    BEAT 3: SUNDIAL BRIDGE          BEAT 4: MOONDIAL BRIDGE
     [CP0]--S1-----[CP1]--=THORNS 1=--(P1)--S2--[CP2]--S3-----+brink  ~~chasm~~   [CP3]--S4--(Moondial)  brink ~~chasm~~
                                         |                     |                    asleep   Night plate       Day-only bridge
                                      [NOOK]                [ALCOVE]                                          appears in Day
                                      shard on an           Sundial plate
                                      11-high balcony       (Day only)
                                      (Day only)

 x:  244      256    276 P2  294    305 P3     314          334    344
     BEAT 5: ZIGZAG COURTYARD
     [CP4]--=THORNS 2=--(P2)--S5---[CP5]--=THORNS 3=--(safe)--[EXIT]
```

Beat numbers: 1 = Sleepy Hall (x -6..60), 2 = Thorn Garden (x 60..120), 3 = Sundial Bridge (x 120..172), 4 = Moondial Bridge (x 172..244), 5 = Zigzag Courtyard (x 244..350). `S1` to `S5` are sentries. `P1` to `P3` are switch pockets (clear floor with no hazard within 6 studs).

## 4. Parts list

Gaps are edge to edge. All Level 2 parts live in `Workspace.Levels.Level2`. Folder attributes: `LevelIndex=2`, `Title="Sleeping Sentries"`, `KillY=-50` (the cloud sea surface at y -10 is the lowest platform; minus 40).

Builder rules (the same as Level 1; PLAN.md 3.4): plates are half-sunk (plate centre y = floor top); checkpoint pads, thorn fields and the cloud sea are `CanCollide = false`; checkpoint pads have Orientation Y = -90 (face east); nothing you can stand on (`CanCollide = true`) other than `Floor_Nook` is within 12 studs of `ShardLedge`, and scenery there is `CanCollide = false` (a 2-tall prop next to the 11-high ledge would leave a climb of 9, which a Day jump reaches; 12 is above the Day impossible gap 11). Hedges are 18 tall, which stops a Night jump (the highest wall a Night jump gets onto is 16, and 17 fails; a wall that stops you is 18 or more; Day: 11 or more). The three nook walls are 22 tall, so that a player standing on `ShardLedge` (top y 11) cannot climb onto them in Day (22 minus 11 is 11, the Day blocking height).

| Name | Tags | Attributes | Size (X, Y, Z) | Position | World | Notes |
|---|---|---|---|---|---|---|
| Floor_Hall | none | none | 156, 2, 12 | 72, -1, 0 | Both | x -6..150, z -6..6, top y 0. Beats 1 to 3 |
| Floor_Dais | none | none | 12, 2, 12 | 144, -1, 12 | Both | x 138..150, z 6..18. The sundial alcove |
| Floor_Nook | none | none | 16, 2, 22 | 92, -1, -17 | Both | x 84..100, z -28..-6. The shard nook |
| Floor_I1 | none | none | 50, 2, 12 | 197, -1, 0 | Both | x 172..222. Beat 4 island |
| Floor_N2 | none | none | 106, 2, 12 | 297, -1, 0 | Both | x 244..350. Beat 5 |
| Hedge_W | none | none | 2, 18, 12 | -7, 9, 0 | Both | closes the start |
| Hedge_HallN1 | none | none | 90, 18, 2 | 39, 9, -7 | Both | x -6..84 north wall |
| Hedge_HallN2 | none | none | 50, 18, 2 | 125, 9, -7 | Both | x 100..150 (the gap x 84..100 is the nook opening) |
| Hedge_S1 | none | none | 144, 18, 2 | 66, 9, 7 | Both | x -6..138 south wall (the gap x 138..150 is the alcove opening) |
| Hedge_Nook_W / _E | none | none | 2, 22, 22 | 83, 11, -17 and 101, 11, -17 | Both | nook side walls, 22 tall (top y 22), 11 above the ledge top |
| Hedge_Nook_N | none | none | 18, 22, 2 | 92, 11, -29 | Both | nook back wall, 22 tall (top y 22), 11 above the ledge top |
| Hedge_Dais_W / _E | none | none | 2, 18, 12 | 137, 9, 12 and 151, 9, 12 | Both | alcove side walls |
| Hedge_Dais_S | none | none | 16, 18, 2 | 144, 9, 19 | Both | alcove back wall |
| Hedge_I1N / _I1S | none | none | 50, 18, 2 | 197, 9, -7 and 197, 9, 7 | Both | island walls |
| Hedge_N2N / _N2S | none | none | 106, 18, 2 | 297, 9, -7 and 297, 9, 7 | Both | courtyard walls |
| CloudSea | Hazard | none | 400, 1, 140 | 160, -10.5, 0 | Both | top y -10, x -40..360, `CanCollide = false`. A fall sends you to your checkpoint |
| CP0_Pad | Checkpoint | Order=0, StartWorld="Day" | 8, 1, 8 | 0, 0.5, 0 | Both | `SpawnLocation` on it, Neutral = true |
| CP1_Pad | Checkpoint | Order=1, StartWorld="Day" | 8, 1, 8 | 40, 0.5, 0 | Both | just after sentry S1 |
| CP2_Pad | Checkpoint | Order=2, StartWorld="Day" | 8, 1, 8 | 114, 0.5, 0 | Both | just after sentry S2 |
| CP3_Pad | Checkpoint | Order=3, StartWorld="Night" | 8, 1, 8 | 178, 0.5, 0 | Both | on island I1, you arrive from Bridge N in Night |
| CP4_Pad | Checkpoint | Order=4, StartWorld="Day" | 8, 1, 8 | 248, 0.5, 0 | Both | after Bridge D |
| CP5_Pad | Checkpoint | Order=5, StartWorld="Day" | 8, 1, 8 | 309, 0.5, 0 | Both | pocket P3 |
| ThornField_1 | Hazard, NightOnly | none | 20, 1, 12 | 72, 0.5, 0 | Night | x 62..82, z -6..6, top y 1. Cannot be jumped in Night (20 is the Night impossible gap, and a Night jump flies at most 17.6) |
| ThornField_2 | Hazard, NightOnly | none | 20, 1, 12 | 266, 0.5, 0 | Night | x 256..276 |
| ThornField_3 | Hazard, NightOnly | none | 20, 1, 12 | 324, 0.5, 0 | Night | x 314..334 |
| PlateSun | Plate, DayOnly | Signal="L2_Bridge" | 6, 1, 6 | 144, 0, 12 | Day | the sundial, top y 0.5, in the alcove |
| SundialBridge | Mover, NightOnly | Signal="L2_Bridge", MoveOffset=(0,14,0), TurnDegrees=90, MoveTime=3, Latch=true | 6, 1, 22 | rest: 161, -14.5, 0 (open: 161, -0.5, 0, turned 90 degrees so it lies along X) | Night | open: x 150..172, z -3..3, top y 0. Rests 4 studs under the cloud sea. Pivot = part centre |
| PlateMoon | Plate, NightOnly | Signal="L2_MoonBridge" | 6, 1, 6 | 214, 0, 0 | Night | the moondial, top y 0.5, x 211..217 |
| MoonBridge | Mover, DayOnly | Signal="L2_MoonBridge", MoveOffset=(0,14,0), TurnDegrees=90, MoveTime=3, Latch=true | 6, 1, 22 | rest: 233, -14.5, 0 (open: 233, -0.5, 0, turned 90 degrees) | Day | open: x 222..244, z -3..3, top y 0 |
| ShardLedge | DayOnly | none | 8, 2, 8 | 92, 10, -23 | Day | x 88..96, z -27..-19, top y 11 (the Day blocking height) |
| StarShard_L2 | StarShard, DayOnly | ShardId="L2" | 2, 2, 2 | 92, 13, -23 | Day | floats 1 stud above the ledge |
| MoonRing | none | none | 8, 0.2, 1 | 92, 0.1, -12 | Both | decor line on the nook floor marking where to take off. `CanCollide = false` |
| ExitPortal | Exit | NeedsLantern=false | 2, 8, 8 | 344, 4, 0 | Both | glowing doorway |
| Sundial_Decor / Moondial_Decor | none | none | 3, 6, 3 | 144, 3, 15.5 and 214, 3, 3 | Both | scenery gnomons, `CanCollide = false` |
| NPCs | see section 9 | | | | | Day NPCs are `DayOnly`, Night NPCs are `NightOnly`, all `CanCollide = false` |

### Sentry table

Each sentry is a stone statue (always visible) plus a `Sweeper` model. The statue is walk-through: `CanCollide = false`, `CanTouch = false`, `CanQuery = false` (PLAN.md Q16). A solid 6-tall statue next to an 18-tall hedge would let a Night player climb out of the hall (6 + 12 = 18). Inside the Sweeper model: `Pivot` (1 by 1 by 1, untagged, the PrimaryPart) and `Beam` (tags `Hazard` and `DayOnly`, size 2 by 2 by 10, `CanCollide = false`). Tags go on the `Beam` part, never on the whole Sweeper model, so the statue head stays visible at Night ("asleep"). At rest (angle 0) the beam points south (+Z) across the hall. The sweep angle is `(SweepDegrees / 2) × sin(2π × t / SweepTime)` (PLAN.md `startSweepers`). Beam height: 2 to 4 studs above the floor (centre y 3).

| Sentry | Statue (size 3, 6, 3) | Pivot position | Beam centre at rest | SweepDegrees | SweepTime | Danger zone along the hall |
|---|---|---|---|---|---|---|
| S1 | 24, 3, -4.5 | 24, 3, -3 | 24, 3, 2 | 120 | 8 | x 15..33 (slow, tutorial) |
| S2 | 100, 3, -4.5 | 100, 3, -3 | 100, 3, 2 | 120 | 6 | x 91..109 |
| S3 | 132, 3, -4.5 | 132, 3, -3 | 132, 3, 2 | 120 | 6 | x 123..141 |
| S4 | 196, 3, -4.5 | 196, 3, -3 | 196, 3, 2 | 120 | 6 | x 187..205 |
| S5 | 294, 3, -4.5 | 294, 3, -3 | 294, 3, 2 | 120 | 5 | x 285..303 |

The danger zone is where the beam can reach (10 studs long, up to 60 degrees each side, so up to 8.7 studs sideways, plus half the beam width). Checkpoint pads, switch pockets and the alcove are outside every danger zone (checked in the table in section 7). Moving through a danger zone in Day by timing the beam is possible (a skill route, allowed); the intended answer is to cross it in Night while the sentry sleeps.

## 5. Signals

Both movers are `Latch = true`, so they only ever open a path (PLAN.md 4.3, rule 3). The latch lasts until `resetLevel`, not until a respawn. A world-tagged Mover moves on the server for everyone; each player only sees and stands on it if they are in its world.

| Signal | Plates (with world) | Movers (with world, MoveOffset / TurnDegrees, Latch) | What it opens |
|---|---|---|---|
| `L2_Bridge` | `PlateSun` (Day) | `SundialBridge` (Night), MoveOffset (0, 14, 0), TurnDegrees 90, MoveTime 3, Latch true | A Night-only bridge over chasm 1 |
| `L2_MoonBridge` | `PlateMoon` (Night) | `MoonBridge` (Day), MoveOffset (0, 14, 0), TurnDegrees 90, MoveTime 3, Latch true | A Day-only bridge over chasm 2 |

Check: starting the server prints no builder warning for Level 2 (each Signal has one Plate and one Mover; unique `Order` 0 to 5; no world-tagged Pedestal; `KillY` present).

## 6. Beats

"Press E" = the switch key. All figures come from the numbers measured in Roblox Studio on 14 November 2026 (PLAN.md 3.1). The few that were worked out from those measurements (the shard hop timings in section 8) are marked **verify in Studio**. Each beat's "Reset path" bullet also lists how a player could get stuck or cheat, and what stops them. The sentry timing numbers (how long the beam is clear) are estimates: verify in Studio.

### Beat 1: Sleepy Hall (sentries sleep at Night)

- **Goal:** watch a sentry beam sweep, press E, and walk past the sleeping sentry. The first sentry is slow (`SweepTime` 8) and only costs a few seconds if it catches you.
- **Solo solution:**
  1. Start at `CP0_Pad` in Day. Walk east to x about 10 (clear of S1's danger zone, x 15 to 33). Watch the beam swing.
  2. Press E. You are in Night. The echo stands in Day at your feet (harmless: echoes never trigger hazards). The beam is gone and the statue sleeps.
  3. Walk east past S1 (x 15 to 33) in Night.
  4. Touch `CP1_Pad` (x 40, Order 1).
- **Duo solution:** each player does it on their own. A player left in Day sees the partner (an outline, in Night) walking safely through the beam. No echo.
- **Numbers used:** hall width 12 (path width 6 or more); hedges 18 tall (the highest wall a Night jump gets onto is 16, and 18 or more stops you; the statues are walk-through and nothing else in the hall can be stood on, so the hall cannot be left over the top); beam centre 3 above the floor, 2 studs thick (a Day jump rises 7.27, so a well-timed jump can clear it: a skill route); crossing S1's 18-stud danger zone takes about 1.1 s at 16 studs per second.
- **Reset path:** a beam hit sends you to CP0 in Day after a 0.3 s fade. Reset button: same. Cold start from CP0: yes.
  - Stuck or cheat: (a) Timing the beam in Day by hugging the south wall is allowed (the beam only reaches the south wall when it is within about 26 degrees of straight south; estimated clear time about 2 s per swing, verify in Studio). (b) Pressing E inside the danger zone is safe: the beam is Day-only, so in Night it does nothing. (c) Pressing E twice quickly: the second press is ignored for 0.5 s; you remain in Night. (d) Standing still in the beam's path in Night: nothing happens (server checks your world).
- **Check:** in Night, 5 of 5 walks through S1's zone give 0 respawns; in Day, walking straight through without timing gives at least 3 respawns in 5 tries; a Night player touching the beam 5 times is never sent to a checkpoint (PLAN.md 2.4 check).

### Beat 2: Thorn Garden (thorns grow only in Night)

- **Goal:** cross a thorn field in Day, switch in a clear pocket, then pass a second sentry in Night.
- **Solo solution:**
  1. From `CP1_Pad` (Day) walk east to `ThornField_1` (x 62 to 82). You see only grass in Day. Walk straight across (1.25 s).
  2. Stop in pocket P1 (x 84 to 89, clear of the thorns and of S2's zone). Press E. You are in Night; the thorns glow behind you. The echo stands in Day at your feet.
  3. Walk east through S2's zone (x 91 to 109) in Night.
  4. Touch `CP2_Pad` (x 114, Order 2).
- **Duo solution:** both players do the same. A player who arrives at CP1 in Night must press E before the thorns; the partner can press "Switch!" (callout) to remind them. No echo.
- **Numbers used:** thorn field 20 studs long: it equals the Night impossible gap (20), so it cannot be jumped in Night (a Night jump flies at most 17.6, and a switch at take-off gives 17.33). Pocket P1 is 6 studs usable (x 84 to 89). It is 2 studs from the thorns (x 82) and 2 studs before S2's zone (x 91).
- **Reset path:** thorn hit (in Night) sends you to CP1 in Day, where thorns are harmless. Beam hit sends you to CP1 too. Cold start from CP1: yes.
  - Stuck or cheat: (a) Pressing E inside the field in Day: the thorns appear under you and you respawn at CP1 (a lesson, a few seconds). (b) Jumping the field in Night: 17.6 < 20, you land in the thorns. (c) Night jump with a mid-air switch to Day at the top (travel 14.67) lands you inside the field in Day, where it is harmless: allowed (the signature move). (d) Wrong world at the pocket: if you press E twice you end in Day in front of S2; press E again.
- **Check:** in Day, 5 of 5 crossings of `ThornField_1` give 0 respawns; stepping into it in Night gives a respawn at Order 1 within 1 s; after pressing E at P1, 5 of 5 walks through S2 give 0 respawns.

### Beat 3: Sundial Bridge (a Day lever moves a Night path)

- **Goal:** step on the sundial (a Day-only plate in a side alcove) so the Night-only bridge swings across chasm 1, then cross it.
- **Solo solution:**
  1. From `CP2_Pad` (Day) stand in the pocket x 114 to 121 (S3's zone starts at x 123). Press E. You are in Night; the echo stands in Day.
  2. Walk east through S3's zone (x 123 to 141) in Night. Turn south into the alcove (x 138 to 150, z 6 to 18; the beam never reaches it).
  3. Inside the alcove press E. You are in Day; the echo stands in Night where you pressed. The sundial `PlateSun` appears at (144, 0, 12).
  4. Step on `PlateSun`. The signal turns on and stays on (Latch). Nothing visible changes in Day.
  5. Press E. You are in Night. `SundialBridge` is swinging in. Walk north then east to the brink (x 150). Wait about 3 s until the bridge is flat (top y 0).
  6. Cross east 22 studs to island I1 (x 172). Touch `CP3_Pad`.
- **Duo solution (they clear each other's path):**
  1. Both players press E in the pocket (x 114 to 121) and walk through S3's zone in Night. No echoes in duo.
  2. Player A enters the alcove, presses E (A is in Day), and steps on `PlateSun`. B stays at the brink in Night and watches the bridge swing in. B could not have pressed the sundial from Night, and A cannot cross the Night bridge from Day: each clears the other's path.
  3. A presses E (A in Night), walks to the brink, and both cross the bridge in Night. B may call "Switch!" to remind A.
- **Numbers used:** chasm 22 studs, above both impossible gaps (Day 11, Night 20), so no jump crosses it, even a take-off switch (17.33; a plain Night jump flies at most 17.6). The bridge deck is 22 long, 6 wide (path width 6 or more), flush with the floors at each end (an overlap z-fights, M28). It rests 4 studs under the cloud sea, so nobody can land on it before it rises. The alcove is outside S3's zone: the beam reaches the alcove row (z 6 or more) only when within about 26 degrees of straight south, which is x 136.4 or less, and the alcove starts at x 138.
- **Reset path:** a fall into `CloudSea` or a hit sends you to CP2 in Day. The latch survives respawns, so after the first success the sundial is never needed again until the level resets. Cold start from CP2 with the bridge not yet latched: yes (the steps above). Cold start with the bridge latched: switch to Night at the brink and cross.
  - Stuck or cheat: (a) Standing on `PlateSun` in Night: it is invisible and the server does not count it. (b) Pressing E while on the bridge: you switch to Day, the bridge vanishes, you fall to CP2; switch to Night at the brink and cross again. (c) Walking on the bridge before it is flat: it is under the sea; jumping onto it means falling into the sea. (d) Trying to jump chasm 1: see Numbers.
- **Check:** pressing `PlateSun` once (in Day) puts `SundialBridge` at y -0.5 within 3.5 s and it stays there after you leave the plate; a Day player at the brink sees nothing and falls; a Night player crosses 5 of 5; 5 Night jumps off the brink give 5 respawns at Order 2.

### Beat 4: Moondial Bridge (a Night lever moves a Day path)

- **Goal:** step on the moondial (a Night-only plate) so the Day-only bridge swings across chasm 2, then cross it in Day. This is Beat 3 reversed.
- **Solo solution:**
  1. Arrive on island I1 in Night (`CP3_Pad`, x 178, `StartWorld` Night). S4 is asleep.
  2. Walk east through S4's zone (x 187 to 205) in Night to `PlateMoon` (214, 0, 0). Step on it: the signal latches on.
  3. Press E. You are in Day; the echo stands in Night on the moondial (harmless). `MoonBridge` swings in over 3 s.
  4. Walk east to the brink (x 222), wait until it is flat, and cross 22 studs to the far bank (x 244). Touch `CP4_Pad`.
- **Duo solution (leapfrog):** in Beat 3 the Day player A opened the Night bridge for B. Here B (in Night) steps on `PlateMoon` and opens the Day bridge for A (in Day). Steps: both arrive on I1 in Night. B walks to `PlateMoon`. A walks through S4's zone in Night too (S4 is awake in Day), then presses E at the brink (A in Day). The Day bridge swings in. A crosses first and B presses E and follows.
- **Numbers used:** chasm 22 (same as Beat 3). `PlateMoon` is 5 studs from the brink and 6 studs after S4's zone (x 205). Standing on the moondial in Night and pressing E is safe: the destination (Day) has no solid part there.
- **Reset path:** a fall sends you to CP3 (Night, S4 asleep, moondial visible) or CP4 once touched. The latch survives. Cold start from CP3: yes. If the bridge is already latched, press E at the brink and cross.
  - Stuck or cheat: (a) Standing on `PlateMoon` in Day: not counted. (b) Pressing E on the Day bridge: you switch to Night, the bridge vanishes, you fall to CP3 in Night; walk to the brink, press E (Day), cross. (c) No echo is needed here; a duo's second player simply replaces it.
- **Check:** pressing `PlateMoon` once (in Night) puts `MoonBridge` at y -0.5 within 3.5 s and it stays; a Night player at the brink sees no bridge; a Day player crosses 5 of 5.

### Beat 5: Zigzag Courtyard (chain the switches)

- **Goal:** the twist: walk thorn, sentry, thorn in a rhythm of Day, Night, Day, switching in two pockets, and reach the exit.
- **Solo solution:**
  1. At `CP4_Pad` (Day, x 248) walk east across `ThornField_2` (x 256 to 276) in Day.
  2. In P2 (x 277 to 283) press E: Night. The echo stands in Day. Walk through S5's zone (x 285 to 303) in Night.
  3. Touch `CP5_Pad` (x 309). You are in Night. Press E: Day.
  4. Walk across `ThornField_3` (x 314 to 334) in Day, then to `ExitPortal` (x 344).
- **Duo solution:** both do the same; the players are not tied together. One may wait in P2 and call "Wait!" or "Switch!" so that both cross S5 together. No echo.
- **Numbers used:** thorn fields 20 (the Night impossible gap). Pocket P2 is 9 long (x 276 to 285): usable x 277 to 283, 2 studs from the thorns behind it and 2 from S5's zone. Pocket P3 (the `CP5_Pad`, x 305 to 313) is 2 studs after S5's zone (x 303) and 1 stud before `ThornField_3` (x 314), so stand at x 305 to 311 and switch there. `CP5`'s `StartWorld` is Day because the next hazard is thorns, which are harmless in Day.
- **Reset path:** a hit sends you to CP4 or CP5 in Day. Cold start from CP4: yes (the steps above). Cold start from CP5: yes (Day, thorns are harmless, walk to the exit).
  - Stuck or cheat: (a) Arriving at CP5 in Night and walking into the thorns: respawn at CP5 in Day, now safe. (b) Skipping the sentry in Day by timing: allowed (skill route). (c) Jumping a thorn field in Night: 17.6 < 20.
- **Check:** one solo run with exactly two E presses (P2 and CP5) from `CP4_Pad` to `ExitPortal` gives 0 respawns; touching `ExitPortal` calls `completeLevel` once.

## 7. Checkpoints

Respawn puts you 3 studs above the pad top, facing east. Checkpoint Order only goes up (PLAN.md 2.6). This level has no lantern, so there are no lantern rules. No pad overlaps a sentry danger zone (section 4): CP0 x -4..4 (S1 starts 15), CP1 x 36..44 (S1 ends 33), CP2 x 110..118 (S2 ends 109), CP3 x 174..182 (S4 starts 187), CP4 x 244..252, CP5 x 305..313 (S5 ends 303).

| Order | StartWorld | Position (pad centre) | Cold-start solo possible | Next checkpoint reachable |
|---|---|---|---|---|
| 0 (`CP0_Pad`) | Day | 0, 0.5, 0 | yes: press E before S1, walk through in Night | CP1 (Beat 1) |
| 1 (`CP1_Pad`) | Day | 40, 0.5, 0 | yes: thorns are harmless in Day; switch at P1 | CP2 (Beat 2) |
| 2 (`CP2_Pad`) | Day | 114, 0.5, 0 | yes: switch, alcove, sundial, bridge (or just the bridge if already latched) | CP3 across `SundialBridge` (Beat 3) |
| 3 (`CP3_Pad`) | Night | 178, 0.5, 0 | yes: S4 is asleep in Night; moondial is visible | CP4 across `MoonBridge` (Beat 4) |
| 4 (`CP4_Pad`) | Day | 248, 0.5, 0 | yes: thorns harmless in Day, switch at P2 | CP5 (Beat 5, first half) |
| 5 (`CP5_Pad`) | Day | 309, 0.5, 0 | yes: thorns harmless in Day, walk to the exit | `ExitPortal` (Beat 5, second half) |

Check: for each row, reset there with no echo, in solo, and reach the next row without help; 6 passes out of 6.

## 8. Star Shard

- **Part:** `StarShard_L2` (tags `StarShard`, `DayOnly`; `ShardId = "L2"`), a spinning star gem at (92, 13, -23) on `ShardLedge`, a Day-only balcony whose top is 11 studs above the nook floor. It is counted only for a player in Day.
- **The tricky switch (Night jump, Day landing):** jump high in Night, then switch to Day at the top, so you land on a balcony that does not exist in Night. This is the mirror of Level 1's hop (Day jump, switch to Night).
- **How to reach it:**
  1. Enter the nook through the opening in the north hedge (x 84 to 100), from pocket P1.
  2. Stand on the `MoonRing` line (z = -12) and press E so you are in Night. The balcony is invisible now but you saw it glowing in Day.
  3. Run north (toward -Z) and jump as you cross the line. Press E between 0.3 s and about 0.75 s after take-off (around the top of the jump, about 0.55 s, is easiest). You switch to Day and drop onto the ledge.
  4. Touch the shard. Step off the ledge (an 11-stud drop onto the nook floor; there is no fall damage in the default Roblox character: verify in Studio).
- **Numbers (worked out from the measured jump in PLAN.md 3.1, verify in Studio):** the ledge covers 7 to 15 studs from the line (z -19 to -27, 8 wide) and its top is 11 up. A Night jump rises 14.65, so it clears the ledge top by 3.6. Distance flown for a switch at: 0.25 s about 8.3; 0.3 s about 9.1; 0.4 s about 10.4; 0.55 s (apex) about 11.8; 0.7 s about 12.7; 0.75 s about 12.9. Anything from 0.3 s to 0.75 s lands on the ledge, with at least 2 studs to spare from its near edge. (For comparison, the flat-ground jump Night to Day is 14.67, safe 10: the ledge is higher than the take-off, so the same switch lands nearer.) Before about 0.25 s the Day arc is too low (a switch at 0.2 s lands 7.2 from the line, right on the edge) and you drop onto the south face and fall back. A switch after about 0.83 s is refused ("can't switch here") while you are over the ledge with your feet more than 0.7 below its top.
- **Why you cannot cheat it:** the ledge is 11 studs up, which is the Day blocking height. In Day a jump rises 7.27, and even the best-timed jump gets onto a ledge of only 9 (10 fails), so nobody climbs 11 in Day. In Night the ledge does not exist, so you cannot stand on it even though you can jump 14.65. Only a jump that rises in Night and lands in Day reaches it. The three nook hedges are 22 tall (11 above the ledge top), so a player standing on the ledge in Day cannot climb onto them either.
- **Solo echo:** the last ground you touched was the nook floor in Night (the world you leave), so the echo stands at your take-off spot in Night. It is harmless.
- **Why it is optional:** it is a side nook with no gate. A miss costs nothing: you land on the nook floor (an 11-stud drop is only a drop, not a hazard) and try again. In duo each player collects their own shard.
- **Check:** a player in Day touching `StarShard_L2` gets `"L2"` added to `Shards` and hears `SfxShard`; a Night player cannot see or collect it; 10 attempts with a switch around the top of the jump give at least 8 ledge landings; 10 attempts with no switch give 0; 10 Day jumps from the ledge top at the nook walls give 0 hedge-top landings.

## 9. NPC hints

NPCs are scenery models with a speech bubble (a BillboardGui, visible within 20 studs, no script). Sunfolk are `DayOnly` (statues at Night); Moonfolk are `NightOnly`. Maximum 80 characters per line. Position is the NPC's feet.

| Who | World | Position | Text |
|---|---|---|---|
| Pip (Sunfolk) | Day | 6, 1, 3 | Stone sentries watch the garden by day. Their beams send you back! |
| Luma (Moonfolk) | Night | 6, 1, 3 | Shh, the sentries sleep at night. Tiptoe past them. |
| Pip (Sunfolk) | Day | 52, 1, 3 | Thorns only grow under the moon. Walk through by day. |
| Luma (Moonfolk) | Night | 56, 1, -3 | Moon thorns are sharp! Switch to the sun before the thorn field. |
| Pip (Sunfolk) | Day | 86, 1, 3 | A balcony hides north of here. Too high to climb! |
| Luma (Moonfolk) | Night | 86, 1, -3 | Jump high in the moon, then press E at the top of the jump. |
| Luma (Moonfolk) | Night | 118, 1, -3 | The bridge ahead sleeps. The sundial in the alcove wakes it. |
| Pip (Sunfolk) | Day | 141, 1, 9 | Step on the sundial in the sun. A moon bridge will wake up! |
| Luma (Moonfolk) | Night | 180, 1, -3 | Moondial ahead! Stand on it, then switch to the sun. |
| Pip (Sunfolk) | Day | 182, 1, 3 | A sun bridge sleeps in the dark. The moondial wakes it. |
| Pip (Sunfolk) | Day | 279, 1, 3 | Sentries next! Switch to the moon and walk right past them. |
| Luma (Moonfolk) | Night | 307, 1, -3 | Thorns again! Switch back to the sun to cross them. |

**Hint text for the free hint and the paid hint.** The hint shows the other world's parts for 10 s (PLAN.md `HintSeconds`); the text is shown with it. The text is chosen by the player's current checkpoint Order (stored word for word in `Shared.Hints`, PLAN 5.3).

| Player's checkpoint Order | Hint text (max 80 characters) |
|---|---|
| 0 | Press E before the beam reaches you. Sentries sleep at night. |
| 1 | Thorns exist only in Night. Cross them in the sun, then switch. |
| 2 | Night to the alcove, Day to step on the sundial, Night to cross. |
| 3 | Step on the moondial at night, then switch to day to cross. |
| 4 | Sun over the thorns, moon past the sentry, then sun again. |
| 5 | Thorns are harmless in the sun. Press E, then run to the exit. |

## 10. Art and audio notes

- **Mood:** quiet, a little spooky, never scary: a moonlit statue park that is friendly by day. Sentries have round, sleepy stone faces.
- **Landmarks:** a giant sundial in the alcove (seen from the hall, so players know where to go); the balcony with the shard glowing above the nook; tall statues of sleeping Sunfolk along the hedges.
- **Colours (PLAN.md 3.5 only):** hedges `SolaraTeal`; statues and floors `SolaraCream`; sentry beams `SolaraGold` (Neon); sundial `SolaraEmber` with a `SolaraGold` plate; Sun bridge `SolaraGold`. Night: thorns `LunaraViolet` with `LunaraCyan` tips; moondial `LunaraCyan`; moon bridge `LunaraStar` glass; deep shadows `LunaraIndigo`. `CloudSea` is a Both part: use `SolaraCream` cloud material and let the per-world lighting tint it.
- **Sounds (only those in PLAN.md 5.2):** `MusicDay`/`MusicNight`; `SfxSwitchDay`/`SfxSwitchNight`; `SfxDenied` for a refused switch; `SfxPlate` when a plate presses and when a bridge starts to swing; `SfxCheckpoint`; `SfxShard`; `SfxLevelDone`. No sound on sentries (the tick sound is kept for the Level 5 clock).
- **Bridge motion:** the bridge swings and rises together over 3 s with a gentle ease; the deck is lit by a `LunaraCyan` or `SolaraGold` glow when flat so players can see it is ready.

## 11. Edge cases

| # | Situation | Result |
|---|---|---|
| L2-1 | Solo, echo standing inside a sentry beam or on thorns | Nothing: echoes never trigger hazards (PLAN.md 2.5). |
| L2-2 | Solo, the shard hop (Night jump, Day switch in the air) | Echo appears at the take-off spot in Night (last ground was in the world you left). Harmless. |
| L2-3 | Second player joins while the solo player is on island I1 or beyond | Echo removed. The joiner spawns at the existing player's checkpoint in that checkpoint's `StartWorld` (for CP3, in Night on I1, across the latched bridge). Toast "A Keeper joined! Echoes are off." |
| L2-4 | A player leaves mid-level | Nothing is held (all movers are latched), so nothing releases or closes. The remaining player continues with echo back on. |
| L2-5 | Players at different checkpoints, for example A at CP5 and B at CP2 | Allowed. Latched bridges are open for both. Either player touching `ExitPortal` moves both after 2.5 s. |
| L2-6 | Lantern holder leaves | Not applicable: Level 2 has no lantern and no pedestal. |
| L2-7 | Both players step on `PlateSun` | Counts as one press; the latch makes it permanent. |
| L2-8 | Player stands on the brink in Day while `SundialBridge` swings in | No push: the deck ends flush with the floor, and a switch there is not blocked (the box starts 0.7 above the floor). |
| L2-9 | Player falls into `CloudSea` while a Day echo exists | Respawn in Day removes a Day echo. A Night echo stays (it is in the other world). |
| L2-10 | A joiner arrives at CP2 (Day) while the solo player's echo held `PlateSun` | Echo removed. If the bridge was already latched it stays open. |
| L2-11 | Level Select picks Level 2 | `resetLevel(2)`: both bridges go back to rest and latches clear; everyone is at Order 0. |
| L2-12 | Player presses E in the nook at the take-off line twice quickly | Second press ignored for 0.5 s (cooldown); the player remains in Night. |

## 12. Done checks

1. Server start prints `[Shared] self-test ok` and no builder warning for Level 2 (section 5 check). The sentries sweep: `Beam` angle at `t = 0` is 0 and at `t = SweepTime / 4` is `SweepDegrees / 2`.
2. Beat 1: 5 of 5 Night walks through S1's zone give 0 respawns; at least 3 of 5 untimed Day walks give a respawn; a Night player touching the beam 5 times is never respawned.
3. Beat 2: 5 of 5 Day crossings of `ThornField_1` give 0 respawns; entering it in Night gives a respawn at Order 1 within 1 s; 5 of 5 Night walks through S2 give 0 respawns.
4. Beat 3 solo: sundial pressed in Day; `SundialBridge` reaches y -0.5 within 3.5 s and stays after leaving the plate; the player crosses in Night.
5. Beat 3 duo: A presses `PlateSun` in Day while B waits at the brink in Night; both cross in Night; `#workspace.Echoes:GetChildren() == 0`.
6. Beat 3 no-cheat: 10 Night take-off-switch jumps from the brink do not cross chasm 1.
7. Beat 4 solo: `PlateMoon` pressed in Night; `MoonBridge` reaches y -0.5 within 3.5 s; the player crosses in Day.
8. Beat 4 duo: B presses `PlateMoon` in Night, A (in Day) crosses first, then B follows.
9. Beat 5: one solo run from `CP4_Pad` to `ExitPortal` with two E presses and 0 respawns; stepping into either remaining thorn field in Night respawns the player at the nearest checkpoint.
10. Wrong-world rule: in a 2-player test, a Night player walking through the sentry beams and a Day player walking over the thorns 3 times each are never respawned (PLAN.md 2.4 check).
11. Latch: after `PlateSun` is pressed once, falling and respawning does not close `SundialBridge`; `resetLevel` (Level Select) does.
12. Shard: the ledge hop gives `"L2"` in `Shards`; rejoining shows `Shards` containing `"L2"` and the shard is invisible to that player.
13. Cold start: for each checkpoint in section 7, reset there in solo and reach the next one; 6 of 6 pass.
14. Hedge walls: 10 Night take-off jumps against the hall hedges never clear the 18-stud wall.
15. Pockets: pressing E at P1, at the pocket before S3, in the alcove, at P2 and at P3 is never refused ("can't switch here"), for a small and a large avatar.
16. **Full solo run:** from `CP0_Pad` to `ExitPortal`, no Skip and no hint, in 8 minutes or less; the team arrives at Level 3 Order 0 within 3 s of the exit.
17. **Full duo run:** two players from `CP0_Pad` to `ExitPortal` in 6 minutes or less; both arrive at Level 3 Order 0 within 3 s of each other.

## Requests to the manager

None open. Resolved in PLAN.md: hint text in `Shared.Hints` (5.3, 5.4); half-sunk plates and non-solid pads, thorns and sea (3.4); tags on parts inside a Sweeper and world-tagged Movers (5.5); `setMover` turns about the mover's own pivot and `startSweepers` swings in step by server time, so no `SweepPhase` (5.3); no fall damage on the 11-stud drop (verify V24); `StartWorld = "Night"` at CP3 is allowed (5.6).

## Change log, 14 November 2026 (measured jump numbers)

Why: the jump numbers were measured in Roblox Studio (PLAN.md 3.1) and the old ones were wrong. A Day jump rises 7.27 (not 6.37) and the best-timed Day jump gets onto a ledge of 9, so a 9-high ledge can no longer be called unclimbable in Day. Night rises 14.65 (not 12.74), the Night impossible gap is 20 (not 19), and a wall that stops a Night jump is 18 (the highest reachable is 16).

| What | Old value | New value | Why |
|---|---|---|---|
| `ShardLedge` height (section 4 row, layout sketch, section 8) | top y 9, centre y 8 | top y 11, centre y 10 | 9 is now reachable in Day, so it could be climbed without the switch. 11 is the Day blocking height |
| `StarShard_L2` position (section 4 row, section 8) | (92, 11, -23) | (92, 13, -23) | it floats 1 stud above the ledge top, which moved up 2 |
| `Hedge_Nook_W / _E` and `Hedge_Nook_N` height (section 4 rows, layout note, builder rules) | 18 tall, centre y 9 | 22 tall, centre y 11 | from the old ledge (9) an 18 wall was a 9 rise, which was the old Day blocking height. From the new ledge (11) it would be a 7 rise, which a Day player may climb. 22 gives a rise of 11 again |
| Builder rule about hedges (section 4) | "wall that stops you is 16 or more" | highest Night wall reached is 16, 18 or more stops you, Day 11 or more; nook walls 22 | measured numbers |
| Hall hedges, Beat 1 numbers | "above the Night wall that stops you, 16" | "the highest wall a Night jump gets onto is 16, and 18 or more stops you" | hedges stay 18 tall; only the reason changed |
| Beat 1 beam jump | "a Day jump apex of 6.37 can clear it only with perfect timing" | "a Day jump rises 7.27, so a well-timed jump can clear it" | measured Day jump height |
| Section 6 intro | figures come from the PLAN.md 3.1 formulas, verify until the ruler course | figures come from the numbers measured on 14 November 2026; only the shard hop timings are worked out and marked verify | the ruler course is done |
| `ThornField_1` note, Beat 2 numbers, Beat 5 numbers | "20 is above 19" | "20 is the Night impossible gap" | the Night impossible gap is now 20; the fields stay 20 long (20 is enough) |
| Beat 2 numbers and Beat 3 numbers, take-off switch flight | 16.3 | 17.33 (plain Night jump 17.6) | measured |
| Beat 2 cheat (b) and Beat 5 cheat (c), Night jump over thorns | 16.3 < 20 | 17.6 < 20 | measured longest Night jump |
| Beat 2 cheat (c), Night jump with switch to Day at the top | travel 13.9 | travel 14.67 | measured. It lands inside the 20-long field in Day, still harmless |
| Beat 3 numbers, chasm 22 against the impossible gaps | Day 11, Night 19 | Day 11, Night 20 | measured. 22 is still above both |
| Section 8 "Why you cannot cheat it" | ledge 9; Day climbs 5 with a 6.37 jump; Night jumps 12.74 | ledge 11 is the Day blocking height; Day jump rises 7.27 and the best reach is 9 (10 fails); Night jumps 14.65; nook hedges are 22 | measured, and the old claim was false for a 9 ledge |
| Section 8 hop timing (steps and numbers) | switch 0.2 s to 0.75 s, apex 0.51 s, distances 7.6 to 12.4, bump the side before 0.15 s, refused at or after 0.78 s | switch 0.3 s to 0.75 s, apex about 0.55 s, distances 8.3 to 12.9, too low before 0.25 s, refused after about 0.83 s | the ledge is 2 higher and the jump is measured; worked out from the measured jump, verify in Studio |
| Drop off the ledge (section 8 step 4 and "why optional", Requests to the manager) | 9-stud drop (and a stray "10-stud") | 11-stud drop | the ledge is 2 higher. PLAN.md V24 still says 9 |
| Section 8 check | no hedge test | added: 10 Day jumps from the ledge top at the nook walls give 0 hedge-top landings | new claim about the 22 walls |
| Builder rule about scenery near the ledge (section 4) (reviewer) | "scenery within 10 studs of the nook ledge is at most 2 studs tall or `CanCollide = false`" | nothing standable except `Floor_Nook` within 12 studs of `ShardLedge`; scenery there `CanCollide = false` | With the ledge at 11, a 2-tall prop leaves a climb of 9, which the best Day jump reaches, so the old allowance reopened the Day climb. Same fix as Level 1's `TallStep` rule. The nearest standable part today is the S2 statue, about 13 studs away |
| Sentry statues, section 4 sentry table and Beat 1 "Numbers used" (owner decision Q16, 15 November 2026) | solid statues, 6 tall | walk-through: `CanCollide = false`, `CanTouch = false`, `CanQuery = false` | A Night player could jump onto a statue (6), then onto the 18-tall hedge (a rise of 12), walk the hedge tops and skip Beat 3. The rarer route from `ShardLedge` onto the nook hedges is still open (PLAN.md Q16) |
