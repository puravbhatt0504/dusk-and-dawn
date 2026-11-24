# Art and Audio: Dusk & Dawn (working title)

Owner of this file: art/audio writer. `PLAN.md` wins wherever the two differ. All colours are hex codes from PLAN.md section 3.5 unless a section says otherwise. All lengths are in studs.

Words used here (PLAN.md has the rest):

- **Both part**: a part with no `DayOnly` or `NightOnly` tag. It looks the same in both worlds except for the world lighting.
- **Decor**: scenery that is only there to look good. Decor never changes how the player moves.
- **Preset**: one full set of lighting values. There are two: Solara (Day) and Lunara (Night).
- **Tween**: a smooth change of a value over time (TweenService).
- **Hex code**: a colour written as `#RRGGBB`. In Studio's Properties window you type the three numbers (0 to 255) shown next to each hex code in section 3.
- **Creator Store**: Roblox's free library of audio, models and images, opened from Studio's Toolbox.
- **Verify in Studio**: a guess that was not tested. Each one has an id `VA1`, `VA2`... in section 12, and a fallback if it is wrong.

---

## 1. Style rules

The look in one line: **chunky low-poly toy diorama**. Big simple shapes, flat colours, a glow where it matters, and two moods built from the same islands.

### 1.1 Shapes

| Rule | Value | Why |
|---|---|---|
| Building blocks | `Block`, `Wedge`, `CornerWedge`, `Cylinder`, `Ball` Parts only. No MeshParts you did not make yourself. | Beginner-buildable. No 3D modelling tool needed. |
| Smallest solid thing | 1 stud in its thinnest direction | Chunky look; reads on a phone. |
| Smallest decor thing | 0.5 stud thick. One exception: paper birds, kites and lantern paper may be 0.3 thick. | Paper look. |
| Snap | 1 stud for position, 0.5 for trim, 15 degrees for rotation | Same as PLAN.md 3.4. |
| Props are drawn big | A door is 8 tall, a lantern is 3, a mushroom is 4 to 10, the Level 1 sunflower is 30. An R15 avatar is about 5 tall. | Toy scale makes the avatar the hero. |
| Corners | No bevel, no rounded corners. Use a `Wedge` for slopes and roofs. | Cheap and consistent. |
| Colours per island | at most 4 from the palette in section 2 (plus `UiInk`-dark shadows come from lighting, not paint) | Keeps the two-palette identity. |
| Decals and Textures | Not used on level parts yet: surface detail comes from the built-in materials of 1.3 (M15). Uploaded textures wait for the owner (PLAN.md Q14 b). | Zero-budget, no uploads. |
| Shadows | `CastShadow = true` for parts with any side 4 or longer; `CastShadow = false` for parts whose longest side is under 2 | Phone speed. Verify VA9. |

### 1.2 Part conventions

Sizes of platforms, plates, checkpoints, pedestals, lantern, beams, KillY and level origin are in PLAN.md 3.4 and are not repeated here. Art adds these:

| Convention | Value |
|---|---|
| Every level part is `Anchored = true` | yes, no exceptions |
| Decor parts | `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, `Massless = true` |
| Decor grouping | One Model per island and world: `Decor_Day` (tagged `DayOnly`) and `Decor_Night` (tagged `NightOnly`). A tag on the Model covers every part inside (PLAN.md 2.1), so a beginner tags once. |
| Both-world scenery | One Model per island named `Decor_Both`, no tag |
| Naming | `<Island>_<What>_<Number>` such as `Dock_Plank_03`; decor Models as above |
| Level folder budget | at most 3,000 parts per `LevelN` folder (starting number, VA9) |
| Lights per level | at most 24 `PointLight` or `SpotLight` objects, all with `Shadows = false` (starting number, VA9) |
| Moving decor | only through the existing `Sweeper` tag (PLAN.md 5.5). Use it for swaying flowers, circling birds, drifting kites and whales. At most 8 decor Sweepers per level, `SweepTime` 6 or longer, and never a `Hazard` tag on decor. No new scripts. (VA10) |

Why decor never collides: PLAN.md 2.3 blocks a switch when a solid destination part overlaps the player. A decor mushroom that was solid would block switches for no reason a player can see.

### 1.3 Materials (Studio's built-in `Enum.Material` list only)

Rewritten 19 November 2026 for M15 (PLAN.md Q14, route a): the owner wants a richer look, so level parts use Roblox's detailed built-in materials (`MaterialService.Use2022Materials = true`). Nothing is uploaded. `src/tools/BuildDecor.luau` sets these on the level parts by name (its `MATERIALS` table is the exact list) and uses the same set for decor.

| Material | Use | Notes |
|---|---|---|
| `SmoothPlastic` | anything not listed below; plates, pads, pedestals' tops, zones | flat colour keeps the puzzle pieces easy to read |
| `Neon` | plates when pressed (the server sets this, PLAN.md 5.3 `tickPlates`), sentry beams, mushroom gills and spots, Night crystals, star river, lantern shades | the thing that blooms. Gold Neon means a hazard beam: decor glow is cream, cyan, violet or star |
| `Glass` | glass bridges, Sunwater, Day crystals | |
| `WoodPlanks` | docks, islands, Level 4 decks, the drawbridge and the Dawn Door | |
| `Wood` | rails, posts, pilings, gates, mine timbers, tree trunks | |
| `Limestone` | Level 1 door walls, windmill tower | |
| `Cobblestone` | Level 2 garden floors | |
| `LeafyGrass` | Level 2 hedges, tree canopies | |
| `Grass` | turf on decor islets | |
| `Marble` | statues, pedestals, Level 5 floors and ramps | |
| `Slate` | cave walls, stones, Level 4 walls and perch, rock under islands, cliffs | |
| `Pebble` | Level 3 cave floors | |
| `Sandstone` | Level 3 Day steps, Level 4 rim | |
| `Brick` | Level 5 ground-floor walls | |
| `Metal` | Level 5 gear floor, seesaw, stretches, bridges, runs and perch; gears, pillars, chain links, sundial | use with `SolaraGold` or `SolaraEmber` to read as brass |
| `Fabric` | sunflower petals and faces, kites, windmill sails | |

Still not used: `ForceField`, `Foil`, `DiamondPlate`, `Ice`, `Sand`, `Mud`, `CrackedLava`, `Asphalt`, `Pavement`. No Terrain is used anywhere; the sea and star rivers are Parts. Colours stay in the palette of section 2; the material adds only surface detail.

`MaterialService.Use2022Materials` is `true`. Scripts and the Command Bar can neither read nor set it: check it by eye in the Properties window (VA2).

### 1.4 Both parts and colour

A Both part cannot be recoloured when you switch; only the lighting changes (section 3). So:

- Walkable Both parts (docks, checkpoint pads, pedestals) are `SolaraCream` `#FFF4D6`. Under the Night preset the tint `#D8E4FF` and dim light turn it a soft blue-grey, which is what you want.
- Cave and canyon rock that exists in both worlds is `LunaraIndigo` `#2A2466`.
- All world flavour comes from the tagged decor Models: `Decor_Day` and `Decor_Night` stand on the same spots.

### 1.5 Free assets and safety

- Only free Creator Store audio and the Studio built-ins are used. No paid asset, no purchase of anything.
- Do **not** insert whole free Models from the Creator Store. A free Model can contain scripts that do bad things. If one is ever used, open it in the Explorer and delete every `Script`, `LocalScript` and `ModuleScript` inside it before it goes into `Workspace`.
- Audio and image assets are placed only by pasting the asset id the owner reads from the Creator Store page. This document never gives an id. Placeholders look like `ASSET_ID_MUSIC_DAY`.

Check 1 (style): open each `LevelN` folder, select 20 parts at random. Pass if for each part: Material is in the table above, the Color matches a PLAN.md 3.5 hex code, and (for decor) `CanCollide`, `CanTouch` and `CanQuery` are all false. Fail on the first miss.

---

## 2. Palette

All 13 codes are from PLAN.md 3.5. They are listed again with their art job.

| Name | Hex | R, G, B | Art job |
|---|---|---|---|
| `SolaraGold` | `#F2B53A` | 242, 181, 58 | main Day colour: petals, bridges, Day plates, sun disc |
| `SolaraTeal` | `#2BB3A3` | 43, 179, 163 | Day accent: hedges, sea, roofs |
| `SolaraCream` | `#FFF4D6` | 255, 244, 214 | Day light surfaces, all walkable Both parts, statues |
| `SolaraEmber` | `#E07A2E` | 224, 122, 46 | Day shadow colour, wood trim |
| `LunaraIndigo` | `#2A2466` | 42, 36, 102 | main Night colour, cave rock, deep shadow shapes |
| `LunaraCyan` | `#5CE1E6` | 92, 225, 230 | Night glow: mushrooms, crystals, Night plates, Night flash |
| `LunaraViolet` | `#6C4AB6` | 108, 74, 182 | Night secondary: mushroom caps, thorns, whales |
| `LunaraStar` | `#E8F0FF` | 232, 240, 255 | Night highlights: stars, moon, star river |
| `OutlineDay` | `#FFC83D` | 255, 200, 61 | Highlight on Day players and Day echoes |
| `OutlineNight` | `#4DA3FF` | 77, 163, 255 | Highlight on Night players and Night echoes |
| `DeniedRed` | `#FF5A5A` | 255, 90, 90 | "can't switch" flash only |
| `UiInk` | `#15171C` | 21, 23, 28 | UI panels, UI text on light, screen fade (graphite since M30b: owner, no purple in menus) |
| `UiPaper` | `#FFF8EC` | 255, 248, 236 | UI text on dark |

Extra colours that are allowed, and only here:

- The switch flash colours from PLAN.md 2.12: Day `#FFE9A8` (255, 233, 168) and Night `#5CE1E6` (the same as `LunaraCyan`).
- Cosmetic colours in section 10.
- Nothing else. No pure black and no pure white anywhere (the fade uses `UiInk`).

Text contrast (computed from the hex codes; WCAG ratio, 4.5 or more is the normal minimum for small text):

| Text on background | Ratio | Use |
|---|---|---|
| `UiPaper` on `UiInk` | 15.9 : 1 | all panel text |
| `UiInk` on `SolaraGold` | 9.1 : 1 | Day-coloured buttons |
| `UiInk` on `LunaraCyan` | 10.7 : 1 | Night-coloured buttons |
| `UiPaper` on `LunaraViolet` | 6.0 : 1 | "Wait!" callout |
| `UiPaper` on `LunaraIndigo` | 12.9 : 1 | spare |
| `OutlineDay` against `OutlineNight` | 1.7 : 1 | only 1.7, so the world is **never** shown by colour alone: the `WorldBadge` always carries the words DAY or NIGHT (section 9) |

Check 2 (palette): the ratios above are recomputed with any free contrast checker. Pass if each is within 0.1 of the table. Fail otherwise (a hex code was typed wrong).

---

## 3. Lighting presets

PLAN.md 3.6 gives the starting values and lets this document tune them. **No value was changed.** The values below are PLAN.md 3.6 exactly, written with Studio-ready RGB, plus the properties that never change.

### 3.1 Set once, never tweened (Studio Properties)

| Object | Property | Value |
|---|---|---|
| `Lighting` | `LightingStyle` | `Realistic` (M22, 24 Nov 2026; was `Technology = ShadowMap`, which this Studio no longer exposes to scripts; VA1 still tests a low-end phone) |
| `Lighting` | `GlobalShadows` | true |
| `Lighting` | `ShadowSoftness` | 0.2 |
| `Lighting` | `Ambient` | `#2A2840` = 42, 40, 64 (the colour of covered areas such as caves and under docks; one colour for both worlds) |
| `Lighting` | `EnvironmentDiffuseScale` / `EnvironmentSpecularScale` | 1 / 1 (M22, was 0.5 / 0.5) |
| `Lighting` | `ExposureCompensation` | 0 |
| `Atmosphere` | `Offset` | 0.25 |
| `Bloom` (BloomEffect) | `Enabled` | true |
| `ColorCorrection` | `Brightness` | 0 |
| `MaterialService` | `Use2022Materials` | true (M15) |

`Ambient` `#2A2840` is the one hex code here that is not in PLAN.md 3.5. It is a darker version of `LunaraIndigo` used only for unlit shadow areas. It is the reason Level 3's caves are dark in Day. PLAN.md 3.6 allows it for `Ambient` only, and 5.1 sets these fixed values once in Studio.

### 3.2 Tweened on every switch (0.4 s, `LightingTween`)

| Property | Day (Solara) | Day RGB | Night (Lunara) | Night RGB |
|---|---|---|---|---|
| `Lighting.ClockTime` | 14.5 | | 0 | |
| `Lighting.Brightness` | 2.5 | | 1.2 | |
| `Lighting.OutdoorAmbient` | `#B8A070` | 184, 160, 112 | `#3A3A8C` | 58, 58, 140 |
| `Atmosphere.Density` | 0.30 | | 0.35 | |
| `Atmosphere.Haze` | 1.0 | | 1.5 | |
| `Atmosphere.Glare` | 0.3 | | 0 | |
| `Atmosphere.Color` | `#FFE2A8` | 255, 226, 168 | `#4B3FA8` | 75, 63, 168 |
| `Atmosphere.Decay` | `#F2B53A` | 242, 181, 58 | `#2A2466` | 42, 36, 102 |
| `BloomEffect.Intensity` | 0.6 | | 1.0 | |
| `BloomEffect.Size` | 24 | | 32 | |
| `BloomEffect.Threshold` | 1.2 | | 0.9 | |
| `ColorCorrectionEffect.Saturation` | 0.15 | | 0.10 | |
| `ColorCorrectionEffect.Contrast` | 0.05 | | 0.10 | |
| `ColorCorrectionEffect.TintColor` | `#FFF4E0` | 255, 244, 224 | `#D8E4FF` | 216, 228, 255 |

Two exceptions to "tweened":

1. `ClockTime` is **set at once** at the first frame of the flash, not tweened. A tween from 14.5 to 0 passes through 6 (sunrise colours) and the flash is already fading (60% opaque at the start, clear at 0.3 s), so the tint would show. VA3. (PLAN.md 3.6 agrees.)
2. The sky cannot be tweened. At the first frame of the flash the client moves `ReplicatedStorage.Skies.DaySky` or `NightSky` into `Lighting` and removes the other one.

### 3.3 The two skies

| Property | `DaySky` | `NightSky` |
|---|---|---|
| `CelestialBodiesShown` | true | true |
| `SunAngularSize` | 28 | 21 |
| `MoonAngularSize` | 11 | 22 |
| `StarCount` | 0 | 3000 |
| `SkyboxBk, Dn, Ft, Lf, Rt, Up` | `ASSET_ID_SKY_DAY_*` (six faces from one free Creator Store sky) or leave the Studio default | `ASSET_ID_SKY_NIGHT_*` or leave the Studio default |
| `SunTextureId`, `MoonTextureId` | leave default | leave default |

If no free sky looks right, leave the six faces at Studio's default sky. The atmosphere and bloom carry the mood anyway. VA4.

### 3.4 Rules

- **One preset per world, for every level.** No level overrides lighting. Level mood comes from decor and local lights. (This keeps the switch code to one function.)
- The Level 5 sunrise is the one exception: `WorldClient.playSunrise` on `RunFinished` tweens `ClockTime` 5.5 to 14.5 over 4 s, after the server has set both players to Day (PLAN.md 5.3).
- Local lights: Day caves use no lights. Night glows use `PointLight`, `Range` 10 to 16, `Brightness` 1 to 2, colour `LunaraCyan` or `LunaraViolet`, `Shadows = false`. A light inside a `NightOnly` part is switched off in Day automatically (PLAN.md 2.1).

Check 3 (lighting): in Play mode print the 14 tweened values (section 3.2) 1 s after a switch to Day and 1 s after a switch to Night. Pass if every printed value equals the table, colours to within 1 on each RGB channel. Fail otherwise.

---

## 4. The five settings, in both worlds

Both worlds use the same island shapes. These are the decor lists. Each Model is a `Decor_Day` or `Decor_Night` Model (section 1.2). The level documents in `design/levels/` own positions; this table only says what to put there.

| Level | Day (Solara) | Night (Lunara) | Landmark | Both parts |
|---|---|---|---|---|
| 1 First Light, Sunflower Docks | `SolaraCream` docks, `SolaraEmber` posts and `WoodPlanks`, `SolaraTeal` sea (Both, `Transparency 0.3`), sunflowers with `SolaraGold` petals (the tall one is 30), a small windmill (blades on a decor `Sweeper`), paper birds on a slow `Sweeper` arc, kites, glass bridge `SolaraGold` `Glass` | same docks under dark light. Glowing mushrooms (`LunaraViolet` caps, `LunaraCyan` Neon spots), paper lanterns on posts (`Fabric`, `LunaraStar`), a river of stars (flat `LunaraStar` Neon strips 0.5 above the sea, `CanCollide` false), cracked bridge stubs glowing `LunaraCyan`, a sky whale far away, petals closed | `BigSunflower` (30 tall) seen from spawn; the glowing exit portal seen from the plaza | docks, sea, stairs |
| 2 Sleeping Sentries, Statue Gardens | 18-tall hedges (22 around the shard nook) `SolaraTeal`, statues `SolaraCream` `Marble`, round sleepy-faced stone sentries with `SolaraGold` Neon eyes and beams, a sundial `SolaraEmber` with a `SolaraGold` plate, a Sun bridge | sentries asleep: eyes become closed dark slits, no beams. Thorn fields `LunaraViolet` with `LunaraCyan` tips, a moondial `LunaraCyan`, a Moon bridge of `LunaraStar` `Glass`, fireflies (`LunaraCyan` particles) | a giant sundial in the alcove; sleeping Sunfolk statues along the hedges | hedge walls, floors, cloud sea (`SolaraCream`) |
| 3 The Relay, Lantern Mines | dark cave: `LunaraIndigo` `Slate` rock, **dull** `SolaraEmber` crystals with no light. Only the lantern, Both pedestal lamps and Day-only warm lamps (`SolaraGold`, `Range 12`) light the way | the same crystals now glow: `LunaraCyan` `Neon` crystals with a `PointLight` each (`Range 14`, `Brightness 1.5`), `LunaraViolet` mushrooms in the cracks, `LunaraStar` dust particles | pedestals with the lantern; a big crystal cluster at the exit | rock, pedestals, rails |
| 4 Seesaw, Chain Bridge Canyon | stones `SolaraGold` with `SolaraEmber` edge trim, `WoodPlanks` bridges, kites over the stones | stones `LunaraIndigo` with `LunaraCyan` Neon edge strips, mushrooms under the stones, a star river far below | a giant lantern, left half gold and right half blue, hanging over the Far Dock | docks, chains (a Beam, `LunaraStar`, only drawn while paired) |
| 5 Eclipse Tower | brass floors (`Metal`, `SolaraGold` and `SolaraEmber`), gears turning slowly (decor `Sweeper`), white cloud sea below (`SolaraCream`), the clock face lit gold | the same tower, indigo sky, a huge moon, gears `LunaraViolet`, windows glow `LunaraCyan`, the clock face lit blue | the giant clock `GreatClock_Dial`: right half `SolaraGold` (Day), left half `LunaraIndigo` (Night), matching the Level 5 document; the sun disc (`SunDisc`) used in the ending | floors, stairs, clock frame |

Per-level looks that the beats rely on (all must pass the checks in section 13):

- **Level 1**: the exit portal is `SolaraGold` Neon and gets brighter when the second plate is pressed (the plates are Neon only while pressed, PLAN.md 5.3).
- **Level 2**: a sentry must **look asleep** at Night. Rule: the awake head (with its Neon eyes) is inside the `Sweeper` and tagged `DayOnly`; a still, closed-eyed head is a separate `NightOnly` part in the same spot. Otherwise a head that keeps turning at Night looks awake. (If the level 2 document builds it differently, that document wins.)
- **Level 3**: crystals are the only Night light source apart from the lantern, so the player sees the route appear at Night. Count of lights stays within 24 (section 1.2). Rock is a Both part in `LunaraIndigo`; Day adds `SolaraEmber` timbers and gold shafts (Level 3 document section 10).
- **Level 4**: the chain Beam is `LunaraStar`, `Width0` and `Width1` both 0.4, no physics (PLAN.md 2.8).
- **Level 5 sunrise**: `SunDisc` rises over 3 s when `PlateDawn` is pressed (a Mover in the Level 5 document), and `playSunrise` brings the sun up in the sky when the run finishes (PLAN.md 5.3).

---

## 5. The switch effect, step by step

Time 0.00 is the frame the key press is accepted by the client (PLAN.md 2.2). Nothing waits for the server.

| Step | Starts | Lasts | What happens | Exact values |
|---|---|---|---|---|
| S0 | 0.00 | instant | Apply the world: toggle tagged parts, `workspace.Gravity` (196.2 or 98.1), swap the sky, set `ClockTime`, refresh other-player outlines, set `WorldBadge` text | order of work: parts first, then gravity, so a mid-air player never sees a half-switched world |
| S1 | 0.00 | 0.30 s | **Flash**: `Flash` frame, colour `#FFE9A8` when going into Day, `#5CE1E6` when going into Night | `BackgroundTransparency` 0.4 to 1, `Quad` `Out` |
| S2 | 0.00 | up to 0.8 s | **Chime**: play `SfxSwitchDay` or `SfxSwitchNight` from `TimePosition 0` | `Volume 0.7`, `PlaybackSpeed 1`; the sound file is 0.8 s long or shorter |
| S3 | 0.00 | 0.25 s | **Camera pulse**: `Camera.FieldOfView` | 70 to 76 over 0.10 s (`Quad` `Out`), then 76 to 70 over 0.15 s (`Quad` `In`). No shake, no roll. |
| S4 | 0.00 | 0.40 s | **Lighting tween** of the 13 properties in section 3.2 (all except `ClockTime`) | `Quad` `InOut` |
| S5 | 0.00 | 0.60 s | **Music crossfade**: the track you leave `Volume` 0.5 to 0, the track you enter 0 to 0.5 | `Linear`. The two are different tunes (8.4), so the fade is a short blend between them. |
| S6 | 0.30 | | flash gone | `Flash.BackgroundTransparency = 1` |
| S7 | 0.50 | | switch cooldown over (`SwitchCooldown`) | PLAN.md 3.2 |
| S8 | 0.60 | | everything finished | no tween is still running |

A new switch during S1 to S5 (the cooldown is 0.5 s but music takes 0.6 s): the new tweens start from the **current** values and replace the old ones on the same property. Effects never stack.

The **denied** version (PLAN.md 2.3), for a refused switch:

| Step | Starts | Lasts | What | Values |
|---|---|---|---|---|
| D1 | 0.00 | 0.20 s | red flash | `Flash` colour `#FF5A5A`, `BackgroundTransparency` 0.6 to 1, `Quad` `Out` |
| D2 | 0.00 | | soft thunk | `SfxDenied`, `Volume 0.4` |
| D3 | 0.00 | 1.00 s | reason text in `Denied` (for example "Can't switch here"); fades out over the last 0.2 s | |
| none | | | no chime, no FOV change, no lighting change, no music change, cooldown does not start | |

What other players see and hear when you switch: your outline appears or disappears (section 6). Nothing is played for them: no sound, no flash. In a Linked swap (PLAN.md 2.8) both players get the full S0 to S8.

Check 4 (timing): record Play mode at 60 frames per second (Windows Game Bar, Win+G, is free), press E once, count frames. Pass if: flash is fully clear by frame 18 after the press (0.30 s), FOV is back to 70 by frame 15 (0.25 s), music volumes are 0 and 0.5 by frame 36 (0.60 s). Fail if any is later by more than 3 frames.

Check 5 (no stacking): press E 4 times in 2 s, then wait 1 s. Pass if `MusicDay.Volume` and `MusicNight.Volume` are exactly 0.5 and 0 (or 0 and 0.5) and `Camera.FieldOfView` is 70. Fail otherwise.

---

## 6. Outline, other-world look and echo

All numbers come from PLAN.md 2.5 and 2.10. The art rules on top:

| Thing | Look | Exact values |
|---|---|---|
| A player in **your** world | normal avatar, no Highlight | `LocalTransparencyModifier` 0 on every body part |
| A player in the **other** world | see-through avatar plus a coloured outline | body parts `LocalTransparencyModifier` 0.75; a `Highlight`: `FillTransparency` 1 (0.8 with a tint, section 10), `OutlineTransparency` 0, `DepthMode` `AlwaysOnTop`, `OutlineColor` `#FFC83D` if they are in Day, `#4DA3FF` if they are in Night |
| The echo (solo only) | a still copy of you, half see-through, with the outline of **its** world | all parts `Transparency` 0.5 (or higher if already higher), `Anchored` true, `Highlight` same as above. It never has a face animation or idle motion. |
| Colours of avatar parts | never changed | the game is R15 only, so clothes, textures and skin stay as the player chose |

Reading it at a glance:

- Gold outline means "this body is in Day". Blue outline means "this body is in Night". Gold and blue are only 1.7 : 1 apart in brightness, so the outline is never the only clue: the `WorldBadge` words and the world's lighting always tell you which world YOU are in.
- The echo has a small name tag: a `BillboardGui`, `StudsOffset (0, 3.5, 0)`, `Size (0, 70, 0, 24)`, text "Echo", `TextSize` 16, `UiPaper` on `UiInk` at `BackgroundTransparency` 0.2, `AlwaysOnTop` false. (Optional polish, not planned: not in PLAN.md 5.3; build only if every milestone is done.)
- Echo polish, optional and only after the M12 check passes: fade in from `Transparency` 1 to 0.5 over 0.3 s when it appears. If not built, the echo simply appears. Nothing depends on it.

Limit: PLAN.md V5 says up to 31 Highlights at once. This game has at most 2 (one partner, or one echo; never both, because echoes do not exist in duo). Well under the limit.

Check 6 (outlines): 2-player test, player A in Day, player B in Night. Pass if on A's screen B has a blue outline and 0.75 transparency, and on B's screen A has a gold outline. After A and B both switch, the colours swap. A shirt's colour is the same in all four views. Fail otherwise.

Check 7 (echo look): solo, stand on a Day plate, press E. Pass if the echo has `Transparency` 0.5 on every part, a gold outline, and you can walk through it. Fail otherwise.

---

## 7. Characters and NPCs

NPCs are scenery (PLAN.md 5.5): a Model with a `BillboardGui` for the speech bubble, no script.

| Folk | World | Look | Recipe |
|---|---|---|---|
| Sunfolk (Pip in Level 1) | Day, tagged `DayOnly` on the Model | round, friendly, 5 studs tall, `SolaraCream` body, `SolaraGold` petal collar, `SolaraEmber` boots | 1 `Ball` head 2.4, 1 `Cylinder` body 2 by 2.6, petal collar of 8 flat `Wedge` parts, 2 small `Block` arms |
| Sunfolk asleep | Night, tagged `NightOnly` on a second Model at the same spot | the same shape as a statue, `Marble`, `LunaraIndigo` | duplicate the Day Model, recolour, remove the face |
| Moonfolk (Luma in Level 1) | Night, tagged `NightOnly` | 5 studs tall, `LunaraIndigo` body, `LunaraViolet` crescent hat, two `LunaraCyan` Neon eyes | same recipe; the crescent hat is two `Wedge` parts set tip to tip |

Speech bubble: `BillboardGui`, `Size (0, 280, 0, 64)`, `StudsOffset (0, 5, 0)`, `MaxDistance 20`, `AlwaysOnTop` false. Inside: a `TextLabel`, `UiPaper` text on `UiInk` background at 0.15 transparency, `TextSize` 18, one font (section 9), a `UICorner` of 12 px. At most 80 characters (PLAN.md section 6).

Check 8 (bubble): stand 19 studs from Pip: the bubble is readable at 1080p and on the phone emulator. At 21 studs it is not shown. Pass or fail.

---

## 8. Audio

### 8.1 Rules

- Every sound comes from the **Creator Store audio library, free to use** (opened from Studio's Toolbox, then the Audio filter). Never upload a song you do not own. Never use a sound from a game or a video. This document does not give asset ids and must never be given invented ones; placeholders are `ASSET_ID_*`.
- Before using a sound, open its Creator Store page and read who made it and the licence line. Write the page link in `design/build-checklists.md` next to the sound name. If a sound has no clear free licence, do not use it. (VA6.)
- Two music tracks: a calm Day tune and a different, darker Night tune (owner, 19 Nov 2026: "more creepy and dark"). Creepy means eerie and uneasy (slow piano, music box, low drones), never screams, jump scares or gore: the game is for all ages.
- All Sounds live in `SoundService` with the names in PLAN.md 5.2. They are not 3D (they are not inside a part), so `RollOffMode` is irrelevant.
- Loudness: music 0.5 when active; effects 0.4 to 0.9 as listed. The music must never hide a chime.

### 8.2 The sound list (names and count fixed by PLAN.md 5.2)

| Sound (in `SoundService`) | What it is for | Feel and length | `Volume` | `Looped` | Search words for the Creator Store | Asset id |
|---|---|---|---|---|---|---|
| `MusicDay` | the Solara tune | flute melody over fingerpicked guitar, major key, about 90 beats per minute, calm; a loop of 60 to 120 s that repeats without a click | 0.5 when active, 0 when not | true | "flute guitar loop", "folk adventure loop", "calm flute" | `ASSET_ID_MUSIC_DAY` |
| `MusicNight` | the Lunara tune: a different, darker track | creepy slow piano or music box over a low drone, minor key, no screams or sudden hits; a loop of 90 to 240 s | 0 when not active, 0.5 when active | true | "spooky", "dark ambient", "horror music box" | `ASSET_ID_MUSIC_NIGHT` |
| `SfxSwitchDay` | played when you enter Day | short bright bell with a rising feel, 0.5 to 0.8 s | 0.7 | false | "chime", "bell rise", "sparkle up" | `ASSET_ID_SFX_SWITCH_DAY` |
| `SfxSwitchNight` | played when you enter Night | short soft glassy chime, lower and softer than the Day one, 0.5 to 0.8 s | 0.7 | false | "chime soft", "glass bell down", "magic whoosh" | `ASSET_ID_SFX_SWITCH_NIGHT` |
| `SfxDenied` | refused switch | a muffled low "thunk", 0.2 to 0.3 s, never harsh | 0.4 | false | "soft thud", "muted knock" | `ASSET_ID_SFX_DENIED` |
| `SfxTick` | 1 s before each Level 5 auto-flip | a short clock tick, 0.1 s | 0.5 | false | "clock tick", "wood tick" | `ASSET_ID_SFX_TICK` |
| `SfxCheckpoint` | a new checkpoint is saved; also the soft sound when a hint opens (reuse) | warm two-note pling, 0.5 s | 0.6 | false | "checkpoint chime", "soft pling" | `ASSET_ID_SFX_CHECKPOINT` |
| `SfxPlate` | a plate presses; a gate or bridge starts to move (reuse) | wooden click plus a small stone slide, 0.4 s | 0.6 | false | "button click stone", "pressure plate" | `ASSET_ID_SFX_PLATE` |
| `SfxCallout` | a partner callout arrives | two quick friendly notes, 0.3 s, clearly different from `SfxCheckpoint` | 0.5 | false | "notification pop", "message chime" | `ASSET_ID_SFX_CALLOUT` |
| `SfxShard` | Star Shard collected | a sparkle that ends high, 0.8 s | 0.8 | false | "magic sparkle", "collect star" | `ASSET_ID_SFX_SHARD` |
| `SfxLevelDone` | a level ends; also the Level 5 sunrise | a short rising fanfare, 1.5 to 2.5 s | 0.9 | false | "level complete jingle", "success fanfare short", "sunrise birds" | `ASSET_ID_SFX_LEVEL_DONE` |

No sound is added for: partner switches, hints (reuses `SfxCheckpoint`), menu buttons (silent), purchases (Roblox plays its own), the echo appearing. Silence is a style choice: it keeps the switch chime special.

Mix rule: the chime is at most 0.8 s long and the cooldown is 0.5 s, so at most two chimes overlap.

### 8.3 Music fallback if the owner finds only one tune (PLAN.md Q2 default)

Not used since 19 Nov 2026 (Night has its own track); kept in case a single-track setup is needed again.

Use one free track for `MusicDay`. For `MusicNight` use **the same asset id** with these child effects (starting values, tune by ear, VA5):

| Child of `MusicNight` | Property | Value |
|---|---|---|
| `PitchShiftSoundEffect` | `Octave` | 2 (one octave up, tempo unchanged, so the tune stays in step) |
| `EqualizerSoundEffect` | `LowGain` / `MidGain` / `HighGain` | -12 / -4 / 4 |
| `ReverbSoundEffect` | `DecayTime` / `DryLevel` / `WetLevel` | 3.5 / -4 / 0 |

`MusicNight.PlaybackSpeed` stays 1. If `PitchShiftSoundEffect` changes the length or speed, use `Octave` 1 (no shift) and let the equaliser and reverb alone make the difference.

### 8.4 Two tracks, each on its own (PLAN.md 2.12)

Both play from the first frame the player spawns and loop on their own; only their volumes change. They are different tunes of different lengths, so nothing keeps them in step (until 19 Nov 2026 the Night track was a second mix of the Day tune and was kept in step).

Check 9 (audio): (a) both `TimeLength` values are above 0 (the files load); (b) after 20 switches both tracks are still playing, the active one at `Volume` 0.5 and the other at 0 (PLAN.md 2.12); (c) no Sound in the list above has a `SoundId` that is empty; (d) every Sound's Creator Store link is written in the checklist. Any miss is a fail.

---

## 9. User interface

### 9.1 Rules

| Rule | Value |
|---|---|
| Font | `Enum.Font.FredokaOne` on **every** TextLabel, TextButton and TextBox. If it is missing in Studio's font list use `Enum.Font.GothamBold` for **all** of them (PLAN.md V18). Never mix. |
| Text size | titles 32, big numbers 28, body and buttons 20, small notes 16. Nothing below 16. |
| Panels | `UiInk` `#15171C`, `BackgroundTransparency` 0.15, `UICorner` 12 px, `UIStroke` 2 px `UiPaper` at transparency 0.7 |
| Text | `UiPaper` on dark; `UiInk` on gold or cyan buttons (ratios in section 2) |
| Buttons | at least 44 by 44 px; the touch layout uses 48 by 48 as a minimum |
| Day-flavoured button | `SolaraGold` background, `UiInk` text. Night-flavoured: `LunaraCyan` background, `UiInk` text |
| Colour is never the only signal | a locked item says "Locked", an owned pass says "Owned" |
| Safe area | every element sits at least 8 px inside the screen edges. `HUD` has `IgnoreGuiInset = true` (PLAN.md 5.2), so the Roblox top bar (about 58 px tall) is **under** our UI: no element is placed in the top 64 px except the centre cluster (see 9.2) |
| Gamepad menu | `Selectable = true` on Menu buttons only; the selection outline is a 3 px `UIStroke` `OutlineDay` |

### 9.2 HUD elements (names are from PLAN.md 5.2, sizes are Offset pixels)

Layout is the same on keyboard, touch and gamepad except where the table says so. Anchor and position are `AnchorPoint` and `Position`.

| Element | Anchor | Position (scale, offset) | Size | Look | Visible when |
|---|---|---|---|---|---|
| `Flash` | (0,0) | (0,0, 0,0) | (1,0, 1,0) | colour per section 5; `Active = false`, `ZIndex` 50 | always, mostly transparent |
| `Fade` | (0,0) | (0,0, 0,0) | (1,0, 1,0) | `UiInk`, `ZIndex` 60 | while respawning (0.3 s out, 0.3 s in) and at game start (1.5 s clear) |
| `WorldBadge` | (1,0) | (0.5,-4, 0,8) | (0,112, 0,36) | an `ImageLabel` with no image: `BackgroundColor3` `SolaraGold` with text DAY (UiInk), or `LunaraCyan` with text NIGHT (UiInk); fully round (`UICorner` 1,0); a child `TextLabel` holds the word | always |
| `Timer` | (0,0) | (0.5,4, 0,8) | (0,120, 0,36) | `UiPaper` on `UiInk`, text size 28, text like "1:23.45" | during a run (Level 1 start to finish) |
| `MenuButton` | (1,0) | (1,-16, 0,72) | (0,88, 0,44) | `UiInk` panel, text "Menu" | always |
| `HintButton` | (1,0) | (1,-16, 0,124) | (0,88, 0,44) | text "Hint" while a free hint remains; "Hint R$10" after it is used; never blinks or pulses | always |
| `ResetButton` | (1,0) | (1,-16, 0,176) | (0,88, 0,44) | text "Reset" (top-right and always visible, PLAN.md 4.3) | always |
| `CalloutSwitch`, `CalloutWait` | see the next table | | | | duo only |
| `CalloutBanner` | (0.5,0) | (0.5,0, 0,124) | (0,320, 0,52) | "Switch!" on `SolaraGold` with `UiInk` text; "Wait!" on `LunaraViolet` with `UiPaper` text; text "Name: Switch!" using the partner's display name cut to 14 characters; text size 24 | 2 s after a callout (PLAN.md 2.11) |
| `Toast` | (0.5,0) | (0.5,0, 0,72) | (0,420, 0,44) | panel look; fades in 0.2 s, stays 3 s (a hint text stays its 10 s), fades out 0.3 s | on `Notify("Toast")` and `Notify("Hint")` |
| `Denied` | (0.5,0.5) | (0.5,0, 0.62,0) | (0,360, 0,44) | panel look, text size 24 | 1 s after a refused switch |
| `ControlNote` | (0.5,0) | (0.5,0, 0,48) | (0,360, 0,20) | `UiPaper` text size 16 on `UiInk` at `BackgroundTransparency` 0.4; text per device in 9.3 | 20 s after each level start |

The two callout buttons (duo only; hidden in solo, PLAN.md 2.11) sit bottom centre so they never cover the thumbstick or jump button on phones:

| Element | Anchor | Position | Size | Look | Keyboard / gamepad label |
|---|---|---|---|---|---|
| `CalloutSwitch` | (1,1) | (0.5,-6, 1,-16) | (0,100, 0,44) | `SolaraGold`, `UiInk` text "Switch!" | "Switch! [Q]" / "Switch! (Left)" |
| `CalloutWait` | (0,1) | (0.5,6, 1,-16) | (0,100, 0,44) | `LunaraViolet`, `UiPaper` text "Wait!" | "Wait! [R]" / "Wait! (Right)" |

The label shows the key only on keyboard and gamepad. On touch the buttons say just "Switch!" and "Wait!".

### 9.3 Switch button by input device

| Device | How the player switches | Where it is |
|---|---|---|
| Keyboard | `E` | no on-screen button; `HUD.ControlNote` (`TextSize` 16, `UiPaper`) shows "E: switch worlds   F: lantern" for 20 s at each level start (`HUDClient.showControlNote`, PLAN.md 5.3) |
| Gamepad | `ButtonY` | no on-screen button; `ControlNote` shows "Y = E: switch worlds   X = F: lantern", so NPC and hint text can say E and F everywhere |
| Touch | an on-screen button made by `ContextActionService`, title "Switch", about 80 by 80 px | starting position above and left of the jump button: `UDim2.new(1, -200, 1, -150)`. It must not overlap the jump button on a 667 by 375 phone. Adjust until it does not. VA7. |

The Lantern pedestal prompt (PLAN.md 2.7) is `F` on keyboard, `ButtonX` on gamepad, tap on touch.

On touch, `ControlNote` shows "Switch button = E   Tap a pedestal = F".

Keys for the rest of the HUD (PLAN.md 5.3 HUDClient keys row; verify with V12):

| Action | Keyboard | Gamepad |
|---|---|---|
| Open or close Menu | `M` | `DPadUp` |
| Hint | `H` | `DPadDown` |
| Reset | `Backspace` | `ButtonR1` |

### 9.4 The Menu (`HUD.Menu`)

`Menu` is a panel: `AnchorPoint (0.5, 0.5)`, `Position (0.5,0, 0.5,0)`, `Size (0.9,0, 0.85,0)` with a `UISizeConstraint` `MaxSize (640, 420)`. It fades in over 0.15 s. A title "Menu" (size 32) is at the top left. `CloseButton` is top right, 44 by 44, text "X". Three tab buttons sit under the title: `TabLevels`, `TabShop`, `TabWardrobe`, each 120 by 40 (PLAN.md 5.2). The selected tab is `SolaraGold` with `UiInk` text; the others are plain panels.

| Frame | Contents |
|---|---|
| `Levels` | `Level1` to `Level5`, five `TextButton`s, each 96 by 64 with the level number (size 28) and the title (size 16) below it ("First Light", "Sleeping Sentries", "The Relay", "Seesaw", "Eclipse Tower"). Levels above `LevelReached` have `BackgroundTransparency` 0.6 and an extra line "Locked". `SkipButton` below them, 280 by 44, `SolaraGold`, shown only after `SkipShowAfter` (180 s). Its text is "Skip level R$35". In duo: "Skip for both R$35". Under the button, a size 16 note: "Try a free hint first. Skipped runs are not ranked." |
| `Shop` | four rows named by pass key: `FlashPack`, `OutlineTints`, `Trails`, `LanternSkins`. A row is 56 tall: name (size 20), one line of what it gives (size 16), and a button (88 by 40) with the price "R$99", or "Owned" with the button disabled. Pressing the price button opens Roblox's own purchase window; nothing is bought without the player pressing it. |
| `Wardrobe` | four rows `Flash`, `Outline`, `Trail`, `Lantern`. Each row is a sideways list of 44 by 44 swatches (section 10). The equipped one has a 3 px `UiPaper` stroke. A locked swatch is dimmed and a size 16 line under the row says how to unlock it, for example "2 Star Shards" or "Outline Tints pass". A locked pass swatch is a plain button that switches to the `Shop` tab; it does not open a purchase window by itself. |

### 9.5 The Finish frame (`HUD.Finish`)

Shown by `RunFinished`. `Size (0,420, 0,300)`, centred, panel look. `TimeLabel` size 56 (for example "12:34.56"). `RankLabel` size 24: "Ranked" in `SolaraGold`, or "Unranked" in `UiPaper`. A line "The sun is back!" above the time (Level 5 document, size 32). `AgainButton` 240 by 52, `SolaraGold`, text "Play again". **No** purchase button, no Skip, no Shop link on this frame.

Background of the Finish moment: the sunrise from `playSunrise` (ClockTime 5.5 to 14.5 over 4 s), ending on the Day preset.

### 9.6 Leaderboard boards (`Workspace.Boards`)

Two Parts, `SoloBoard` and `DuoBoard`, each `Size (16, 10, 1)` with a `SurfaceGui` on the front face. Panel look, title "Solo Top 10" or "Duo Top 10" (size 32), then ten rows: rank, name, time (size 20, columns at 10%, 55%, 35% of the width). Time text uses `Shared.formatTime`. Boards are Both parts. Place them beside the Level 1 plaza, off the walking path and out of the first minute's view (the first minute belongs to the Level 1 document).

Check 10 (UI layout): in Studio's Test tab choose Device Emulator and test 667 by 375 phone, 1024 by 768 tablet, and 1920 by 1080 desktop. Pass if on each size: no HUD element overlaps another; no element is cut off at an edge; the touch Switch button and the Jump button do not overlap; every button is at least 44 by 44 px; all text is `FredokaOne` (or all `GothamBold`). Fail on any overlap.

Check 11 (gamepad): with a controller, open the Menu and reach `Level1`, `SkipButton` (if shown), a Shop price, a Wardrobe swatch and `CloseButton` using only the stick and `ButtonA`. Pass if every one is reachable and closing returns control to the character.

---

## 10. Cosmetics (look only; unlock rules are in `design/monetization.md`)

All templates live in `ReplicatedStorage.Cosmetics` (PLAN.md 5.2), one child per id. A cosmetic is **never** allowed to: hide or recolour the gold/blue outline, change the size of a hitbox, change any light `Range`, `Brightness` or `Shadows` on the lantern, or cover the character's face.

| Id | Slot | Unlock | Look |
|---|---|---|---|
| `Default` | all | free | plain flash, plain outline, no trail, plain lantern |
| `FlashStarburst` | Flash | 4 Star Shards | a burst of 24 sparkles from the character at the switch: `Speed` 18 to 26, `Lifetime` 0.4 to 0.6 s, `Size` 1.2 to 0, in the world's flash colour |
| `FlashPetals` | Flash | pass `FlashPack` | 30 petal particles in `SolaraGold` and `SolaraCream`, `Speed` 6 to 12, `Lifetime` 0.6 s |
| `FlashStardust` | Flash | pass `FlashPack` | 40 dust particles in `LunaraStar` and `LunaraCyan`, `Speed` 8 to 14, `Lifetime` 0.6 s |
| `FlashRipple` | Flash | pass `FlashPack` | 3 big soft rings: `Size` 2 growing to 10, transparency 0.4 to 1, `Lifetime` 0.4 s |
| `OutlineRose` | Outline | 2 Star Shards | inner tint `#FF8FB8` (255, 143, 184), `FillTransparency` 0.8 |
| `OutlineMint` | Outline | pass `OutlineTints` | inner tint `#8FF0C0` (143, 240, 192) |
| `OutlineLilac` | Outline | pass `OutlineTints` | inner tint `#C9A8FF` (201, 168, 255) |
| `OutlineCoral` | Outline | pass `OutlineTints` | inner tint `#FF9C7A` (255, 156, 122) |
| `OutlineSnow` | Outline | pass `OutlineTints` | inner tint `#E8F0FF` (`LunaraStar`, 232, 240, 255; not pure white, which is not in the palette) |
| `TrailSunribbon` | Trail | pass `Trails` | `Trail`: gold to ember, `Color` `#F2B53A` to `#E07A2E` |
| `TrailMoondust` | Trail | pass `Trails` | cyan to violet, `#5CE1E6` to `#6C4AB6` |
| `TrailPetals` | Trail | pass `Trails` | gold to cream, `#F2B53A` to `#FFF4D6` |
| `TrailStarlight` | Trail | pass `Trails` | star to cyan, `#E8F0FF` to `#5CE1E6` |
| `LanternMoonglass` | Lantern | 5 Star Shards | `Glass` body in `LunaraStar`, `Transparency` 0.3, cyan flame |
| `LanternPaper` | Lantern | pass `LanternSkins` | `Fabric` shade `SolaraCream`, `SolaraEmber` frame |
| `LanternSunflower` | Lantern | pass `LanternSkins` | a ring of `SolaraGold` petals around a `SolaraEmber` core |
| `LanternClockwork` | Lantern | pass `LanternSkins` | `Metal` frame `SolaraGold`, two tiny gears that do not move |

Trail settings for all four trails: attachments on `HumanoidRootPart` at `(0, 0.6, 0)` and `(0, -0.6, 0)`; `Lifetime` 0.6; `MinLength` 0.1; `FaceCamera` true; `WidthScale` 1 to 0; `Transparency` 0.3 to 1; `LightEmission` 0.4. Lantern skins are the same size as the default lantern (about 2 by 3 by 2).

A flash cosmetic is seen by its owner only, because the flash is on their own screen (PLAN.md 2.2). A trail and an outline tint are seen by everyone (the flash stays owner-only; nothing is sent to the partner).

Check 12 (cosmetics): equip each id in turn. Pass if for all 17 ids: the gold or blue outline is still visible, the lantern `PointLight` values are unchanged, and nothing blocks the character's face. Fail on the first miss. 

---

## 11. Game icon and thumbnails

All pictures are made with free tools only (Windows Snipping Tool, Win+Shift+S, plus a free editor such as Photopea, GIMP or Canva's free plan; read each tool's licence). They use only screenshots of the game and shapes drawn by the owner. The sizes below are what Roblox asks for; verify on the Creator Dashboard (VA8).

### 11.1 Game icon (512 by 512 pixels)

The brief: a gold character and a blue character, split down the middle.

| Item | Value |
|---|---|
| Canvas | 512 by 512 |
| Left half (x 0 to 255) | `SolaraGold` sky `#F2B53A` fading down to `SolaraCream` `#FFF4D6`; a sun disc `#FFE9A8`, radius 48, centre (110, 110) |
| Right half (x 256 to 511) | `LunaraIndigo` `#2A2466` fading down to `LunaraViolet` `#6C4AB6`; a moon `#E8F0FF`, radius 48, centre (402, 110); 12 small `#E8F0FF` stars, radius 3 to 6 |
| Seam | a vertical line at x 254 to 258, `UiPaper` `#FFF8EC` |
| Ground | a flat strip, y 380 to 512, left `SolaraEmber` `#E07A2E`, right `LunaraIndigo` darkened by drawing a 40% black on top |
| Characters | the same pose on both sides, each 260 tall, feet on y 380: left centred at x 140 with a 6 px `OutlineDay` `#FFC83D` outline; right centred at x 372 with a 6 px `OutlineNight` `#4DA3FF` outline. The body is the plain R15 avatar from a Studio screenshot (the owner's own avatar), cut out. |
| Lantern | small, held between them at (256, 330) so it straddles the seam: left half `SolaraGold`, right half `LunaraCyan` |
| Text | none |
| Safe area | keep all important shapes inside x 40 to 472 and y 40 to 472 because the icon is cropped to a rounded square in some places |

Check 13a (icon): view the finished icon at 512, 150 and 64 pixels wide. Pass if at 64 px you can still tell there are two characters and that the left is warm and the right is cool. Fail otherwise.

### 11.2 Thumbnails (1920 by 1080 pixels, 16:9)

Real game screenshots, no text except the title on the first one. Six pictures:

| # | Shows | How to take it |
|---|---|---|
| T1 | **The split.** The same view of the Level 1 dock; the left half is Day, the right half is Night, a thin `UiPaper` seam between | Play, stand still, screenshot in Day, press E, screenshot again from the same spot, join the left half of one with the right half of the other. Title "Dusk & Dawn" in the sky, `FredokaOne`-like font (any free rounded font), `UiPaper` with a `UiInk` shadow |
| T2 | **The mid-air switch.** The player at the top of a jump, the flash starting | freeze with a screenshot during a jump + switch |
| T3 | **Solo and the echo.** The player at a gate, the gold-outlined echo standing on a plate | solo Play, Level 1 end |
| T4 | **Duo.** Two players on one island, one with a blue outline | 2-player test (Test tab, Clients and Servers), take the screenshot on one window |
| T5 | **Eclipse Tower clock.** The giant clock, half gold half indigo | Level 5, top section |
| T6 | **The sunrise.** The ending, the sun over the clouds | Level 5 ending |

Rules: no HUD in the picture (crop it out); no purchase buttons; no Robux amount; no real people; nothing that is not in the game.

Check 13b (thumbnails): all six are 1920 by 1080. Pass if the T1 left and right halves line up with no visible join other than the seam, and each picture is readable when shrunk to 256 pixels wide. Fail otherwise.

---

## 12. Things to verify (art and audio)

Each item: what to check, what to do if wrong. These are in addition to PLAN.md section 9.1.

| # | Verify | If wrong |
|---|---|---|
| VA1 | `Lighting.Technology = ShadowMap` looks fine and runs smoothly on a low-end phone (device emulator is not enough; test a real phone) | Use `Compatibility`; drop shadows on small parts |
| VA2 | `MaterialService.Use2022Materials = true` is ticked (seen in Properties, 19 Nov 2026) and the materials of 1.3 run smoothly on a low-end phone | untick it for the older, cheaper materials; the table of 1.3 still applies |
| VA3 | Setting `ClockTime` instantly under the flash looks better than tweening it | tween it and accept a brief sunrise tint |
| VA4 | A free sky from the Creator Store exists that fits both worlds, or Studio's default sky looks acceptable with the atmosphere | pick another; keep default faces |
| VA5 | `PitchShiftSoundEffect.Octave = 2` keeps the same length and tempo | use `Octave` 1 and rely on equaliser and reverb |
| VA6 | Creator Store audio licence terms, and the number of free audio uploads, allow the chosen sounds in a published game (PLAN.md V20) | replace the sound |
| VA7 | The touch Switch button position does not overlap the jump button on 667 by 375, 812 by 375 and 1024 by 768 | adjust the position |
| VA8 | Icon and thumbnail sizes and rules on the Creator Dashboard | follow the dashboard |
| VA9 | Part, light and shadow budgets (3,000 parts per level, 24 lights, `CastShadow` rule) run at a steady frame rate on a real phone. View, then Stats in Studio shows frame time | lower the numbers in section 1.2 |
| VA10 | A decor `Sweeper` sways smoothly for a client far from the server and 8 per level is affordable (PLAN.md V11) | fewer, or make the decor static |
| VA11 | `Enum.Font.FredokaOne` exists (PLAN.md V18) | `GothamBold` everywhere |
| VA12 | The `ImageLabel` named `WorldBadge` with no image and a `BackgroundColor3` draws as a coloured pill | add a `Frame` child as the pill |
| VA13 | The `Highlight` sits correctly on a character whose parts have `LocalTransparencyModifier` 0.75 (PLAN.md V5) | `FillTransparency` 0.9 or use 0.6 body transparency |

---

## 13. Checks that can pass or fail (summary)

Run these in order at milestone M12. A check passes only if every part passes.

1. **Style (Check 1):** 20 random parts per level obey material, colour and decor-collision rules.
2. **Palette (Check 2):** contrast ratios match section 2.
3. **Lighting (Check 3):** printed tween values equal section 3.2 in both worlds.
4. **Switch timing (Check 4):** flash clear by 0.30 s, FOV back by 0.25 s, music settled by 0.60 s (3 frame tolerance).
5. **No stacking (Check 5):** after 4 switches in 2 s, volumes are exactly 0.5/0, FOV is 70.
6. **Denied effect:** stand inside a `NightOnly` block in Day and press E. Pass if a red flash lasts 0.2 s, `SfxDenied` plays, the text shows for 1 s, no chime plays, the music does not change, and `Camera.FieldOfView` stays 70.
7. **Outlines (Check 6)** and **echo (Check 7)** pass.
8. **Both parts (Section 1.4):** walk a full Level 1 in Day, then in Night. Pass if no walkable Both part looks wrong (too dark to read the edge) in either world.
9. **NPC bubbles (Check 8)** pass.
10. **Audio (Check 9)** passes.
11. **UI layout (Check 10)** passes on three screen sizes; **gamepad (Check 11)** passes.
12. **Cosmetics (Check 12)** passes for 17 ids.
13. **Icon (Check 13a)** and **thumbnails (Check 13b)** pass.
14. **First-minute look:** a person who has never seen the game plays Level 1 for 60 seconds. Pass if, asked afterwards, they say there were two worlds and name one thing that was only in one of them. Fail otherwise.
15. **Scripts clean:** type `Script` in the Explorer's filter box. Pass if the only matches are the 6 scripts in PLAN.md 5.3. Fail if a script came in with a free asset.
16. **Asset ids:** every `ASSET_ID_*` placeholder in this file has been replaced in Studio by a number, and each number's Creator Store page is recorded in `design/build-checklists.md`.

---

## 14. Requests to the manager

None open. Resolved in PLAN.md: `ClockTime` set at once under the flash (3.6, R-A1); Level 5 sunrise by `finishRun` and `playSunrise` (5.3, R-A2); fixed lighting values including `Ambient #2A2840` in 5.1 (R-A3); the Level 3 document exists and its rock colour matches section 4 (R-A4); echo name tag not planned (R-A5); menu stays silent (R-A6); `ControlNote` per device at every level start, NPC text keeps E and F (5.2, 5.3, R-A7); Menu, Hint and Reset keys in the HUDClient keys row, verify V12 (R-A8); Menu tab buttons in 5.2 (R-A9); flash cosmetic owner-only (R-A10); hand glow and tick in `spinClocks` (5.3, R-A11); no bird call needed, the Level 5 document does not ask for one (R-A12); `introFade` with the title toast (5.3, R-A13).
