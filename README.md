<div align="center">

# Dusk & Dawn

**A first-person puzzle adventure on Roblox where you step between two worlds and shoot portals to solve them.**

[![Play on Roblox](https://img.shields.io/badge/Play%20on-Roblox-E2231A?style=for-the-badge&logo=roblox&logoColor=white)](https://www.roblox.com/games/83865672498083)
&nbsp;
![Luau](https://img.shields.io/badge/Luau-00A2FF?style=for-the-badge&logo=lua&logoColor=white)
&nbsp;
![Solo or Duo](https://img.shields.io/badge/Solo%20or%20Duo-1%E2%80%932%20players-F2B53A?style=for-the-badge)

<img src="assets/readme/lobby.jpg" alt="The lobby: a Day half in gold and a Night half in cyan, split by a path to the eclipse fountain" width="860">

</div>

---

## The idea

The eclipse over the Split Kingdom got stuck, and the sun and the moon each kept half the sky. You are a **Lantern Keeper** who can step between golden **Solara** (Day) and starlit **Lunara** (Night) at any moment. A bridge that exists in Day is empty air at Night, gravity is lighter under the moon, and every island is a puzzle that only makes sense when you use both halves.

Play **alone**, and an echo of you stays behind in the world you just left to hold a plate down. Play **with a friend**, and you split up across the two worlds and shout *"Switch!"* at the perfect moment.

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="assets/readme/level10.jpg" alt="Level 10, Dawnspire: a cobbled path across a grassy island toward distant stone towers"></td>
    <td width="50%"><img src="assets/readme/wardrobe.jpg" alt="The Wardrobe: a red portal gun skin in the preview, with flash and outline cosmetics below"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Dawnspire</b>, the final level</sub></td>
    <td align="center"><sub><b>The Wardrobe</b>: gun skins, flashes, outlines, trails</sub></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><img src="assets/readme/levels-menu.jpg" alt="The Menu's Levels tab listing all ten levels and the tutorial" width="70%"></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><sub><b>Ten levels</b> and a tutorial, from First Light to Dawnspire</sub></td>
  </tr>
</table>

## How it plays

| | |
|---|---|
| **Switch worlds** | Press `E` to flip between Day and Night instantly, even mid-jump. Your speed carries over and only gravity changes, so a Day jump can become a Night jump halfway through. |
| **Portal gun** | Shoot two linked portals onto lens walls and walk, jump, or carry a cube through them. Portals and the world switch work together. |
| **Cubes, lasers, mirrors** | Carry cubes onto plates, bend lasers with mirrors into receivers, and light all three seals to open the Dawn Gate. |
| **Ember plates** | An ember plate stays lit for only a few seconds after you step off, so you have to run your route against the clock. |
| **Echo (solo)** | When you switch, a ghost of you stays behind in the other world, still standing on whatever you left it on. |
| **Linked switching (duo)** | In some zones, one switch flips both players at once, so you have to time it together. |

### The levels

| # | Level | # | Level |
|---|---|---|---|
| 1 | First Light | 6 | Frost Isles |
| 2 | Sleeping Sentries | 7 | Eclipse Tower |
| 3 | The Relay | 8 | Mirage Mesas |
| 4 | Seesaw | 9 | Cinder Isles |
| 5 | Lens Workshop | 10 | Dawnspire |

Each level hides a Star Shard, and a full run is timed for the Solo and Duo leaderboards.

### Beyond the puzzles

- **PvP races**: random one-level races with a rating board.
- **Lobby**: a daily spin wheel, a Mythic Armory showcase where you can rent or craft any gun skin you walk up to, and live leaderboards.
- **Cosmetics**: 20+ portal gun skins (including six Mythic meshes with their own shot effects), crates, crafting with Dust, one-day rentals, lantern looks, flashes, outlines and trails.
- **Rewards**: daily login streaks, Sparks, Dawn Gems and a monthly VIP.
- **Plays anywhere**: PC, phone, tablet and controller, in first or third person.

### Controls

| Action | PC | Phone / tablet | Controller |
|---|---|---|---|
| Switch Day / Night | `E` | Switch button | `Y` |
| Shoot a portal | Click | Tap | `R2` |
| Take, place, carry | `F` | Tap the pop-up | `X` |
| Hint | `H` | Hint button | D-pad down |
| Back to checkpoint | `Backspace` | Reset button | `R1` |
| Menu | `M` | Menu button | D-pad up |
| First / third person | `V` | View button | `R3` |
| Free the mouse pointer | `Ctrl` | | |

## How it's built

About 11,000 lines of typed [Luau](https://luau.org), with the server as the authority on everything that matters.

```
src/
  server/   GameServer   run flow, levels, checkpoints, hazards, plates and signals
            Portals      portal placement and travel, lasers, mirrors, cubes
            Data         DataStore saves and the Solo/Duo/PvP leaderboards
            Shop         Robux products, Dawn Gems, skins, rentals, crates
            Rewards      login streaks, the spin wheel, Sparks, VIP
            Pvp          cross-server matchmaking with MemoryStore and MessagingService
  client/   WorldClient  hides and shows each world locally, the switch, the echo
            HUDClient    the HUD, the Menu, the Wardrobe, prompts, input on every device
  shared/   Shared       constants, cosmetics, prices and pure functions with self-tests
  tools/    Build*.luau  build every level, the lobby and the decor from code
            M*Check      47 in-Studio check scripts, one per milestone
            make_*.py    procedural meshes (portal gun, lanterns, Mythics, nature) and sound effects
design/     level documents, art and audio, monetization, cosmetics mockups
PLAN.md     the design contract: locked rules, constants and 56 milestones, each with its check
```

**A few decisions worth calling out:**

- **Two worlds, one server.** The server never hides anything. Each client hides the other world's parts locally, and the server checks every interaction against the player's authoritative `World` attribute. Switching feels instant on the client, and the server agrees or snaps the player back.
- **Levels are data.** Every level is built by `src/tools/BuildLevels.luau` from tagged parts and attributes (`DayOnly`, `NightOnly`, `Signal`, `HoldTime`, ...). Adding a puzzle beat means placing and tagging parts, not writing new code.
- **Never trust the client.** Currency, purchases, crates, rentals and rewards are all decided on the server. Receipts are recorded so a purchase is never granted twice, and a failed load is never saved, so a DataStore outage can't wipe progress.
- **Every milestone has a check that can fail.** `PLAN.md` writes each feature as a contract with concrete examples, and each one ends with a check script that prints `done: 0 failed`.

## Running it yourself

The game is built in Roblox Studio without Rojo. Source files are installed through Studio's Command Bar:

1. `python src/tools/check_luau.py . <out-dir>` checks every script and writes one `Install<Name>.lua` per script.
2. In a new Studio place, paste each `Install*.lua` into the Command Bar and run it. Then run `src/tools/SetupPlace.luau`, `BuildLevels.luau`, `BuildDecor.luau` and `BuildLobbyDecor.luau` the same way.
3. `python src/tools/fetch_textures.py` downloads the CC0 photo textures, which are kept out of the repo because of their size.

The full step-by-step checklist is in [`design/build-checklists.md`](design/build-checklists.md).

## Credits

- **Textures**: CC0 PBR sets from [ambientCG](https://ambientcg.com).
- **Music**: *Peaceful Pastures* by APM, licensed through the Roblox Creator Store.
- **Meshes and sound effects**: generated procedurally by the Python scripts in `src/tools`.

## License

© 2026. All rights reserved. The code is shared here to read and learn from. Please don't republish the game or its assets.
