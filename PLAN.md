# PLAN.md: Dusk & Dawn (working title)

This file is the source of truth. The level, art/audio, monetization and checklist documents must not contradict it. If one of them needs a change here, write the change as an open question in section 9 instead of quietly doing something different.

Words used throughout:

- **Stud**: the Roblox unit of length. All lengths here are in studs.
- **World**: either `Day` (Solara) or `Night` (Lunara). Every player is in exactly one world at a time.
- **Server**: the Roblox computer that runs the game for everyone. **Client**: one player's own device.
- **Authoritative**: the server's copy of a value is the one that counts. The client may show a value early, but the server decides.
- **Tag**: a label added to a part with Studio's Tag Editor (CollectionService). **Attribute**: a named value added to a part in the Properties window under "Attributes".
- **Echo**: the translucent copy of a solo player that stays behind in the world they just left.
- **Signal**: a name (text) that links plates to the things they move. When every plate with that name is pressed, the signal is "on".
- **Check:** at the end of an item, a test that can fail. If the check fails, the item is not done.

---

## 1. Vision

The eclipse over the Split Kingdom got stuck, and the sun and the moon each kept half the sky. You are a Lantern Keeper who can step between golden Solara and starlit Lunara at will, and every island is a puzzle that only makes sense when you use both halves. Alone, you leave an echo of yourself behind to hold the door; with a friend, you split up across the two worlds and shout "Switch!" at the perfect moment. Climb to the Eclipse Tower, carry the last lantern to the top, and watch the sun rise again.

Design pillars (when two ideas conflict, the higher pillar wins):

1. **The switch is the game.** Every beat is about when and where to switch. Nothing is added that does not use the switch.
2. **Never stuck, never punished.** Hazards cost a few seconds, not progress. Every place has a reset path. Nobody is stuck behind a paywall.
3. **Solo is complete, duo is a party.** Every puzzle is solvable by one player plus their echo. A friend replaces the echo and makes it faster and funnier.
4. **Premium in the first minute.** One chunky low-poly style, two strong palettes, a switch that feels great (flash, chime, camera pulse, music crossfade).
5. **Beginner-buildable.** Levels are built by placing parts and tagging them. No level needs new code.

---

## 2. Locked rules

Each rule has examples (`situation -> result`), edge cases, and a check. "Solid" means a player can stand on it and cannot walk through it.

### 2.1 Worlds and parts

- A part tagged `DayOnly` is visible and solid only for players currently in Day. A part tagged `NightOnly` is visible and solid only for players in Night. A part with neither tag is in **Both** worlds.
- A tag on a Model applies to every part inside it.
- Hiding is done on each client, locally. Hidden means: Transparency 1, CanCollide false, CanTouch false, and any Decal, Texture, ParticleEmitter, Beam, light, BillboardGui, SurfaceGui and ProximityPrompt inside it is turned off. `CanQuery` is left as built: the blocking test (2.3) finds the destination world's parts, which are hidden at that moment, with `GetPartBoundsInBox`, and that query skips any part whose CanQuery is false. Setting it false on hidden parts would make blocking never trigger (verify V6).
- The server never hides anything. On the server every part is visible and solid (trap (a)). So every server-side interaction checks the player's authoritative world (section 2.4).

Examples:
- Player A in Day, player B in Night, bridge tagged `DayOnly` -> A sees and walks on the bridge; B sees nothing there and falls through.
- Part tagged both `DayOnly` and `NightOnly` -> builder mistake; the code treats it as `Day` and prints a warning `"[World] part X has both tags"` in the Output window.
- Untagged part inside a Model tagged `NightOnly` -> `Night`.

Check: in a 2-player Studio test (Test tab -> Clients and Servers -> 2 players), with player 1 in Day and player 2 in Night, a `DayOnly` part is visible on player 1's window and invisible on player 2's window at the same time, and player 2 falls through it.

### 2.2 The switch

- Inputs: keyboard `E`, gamepad `ButtonY`, and a touch button (created by ContextActionService). All three call the same function.
- On a switch: the world flips, gravity changes (section 3.1), the lighting changes, the music crossfades, and the player sees a flash, hears a chime and gets a small camera pulse (camera field of view 70 -> 76 -> 70 over 0.25 s).
- Switching mid-air is allowed. Your speed is kept; only gravity changes. This is the signature move.
- Cooldown: 0.5 s between switches by key.
- The client switches at once (so it feels instant), then tells the server. The server either agrees (sets the player's `World` attribute) or refuses and the client snaps back.

Examples:
- In Day, standing still, press E -> you are in Night within one frame; server attribute `World` becomes `"Night"` within about 0.2 s.
- Press E twice within 0.3 s -> first press switches; second press does nothing (no flash, no sound) because of the cooldown.
- Jump in Day, press E at the top of the jump -> you fall slower (Night gravity) and land further away.
- Holding the lantern, press E -> refused, "can't switch" flash with text "Holding the lantern".

Check: pressing E 10 times quickly in 2 seconds produces at most 4 switches (2 s / 0.5 s cooldown), counted in the Output window by a print in the server's switch function.

### 2.3 Blocking

- Before switching, the client tests a box around the character against solid parts of the **destination** world. If anything solid overlaps, the switch is refused with a small "can't switch here" flash (red-tinted 0.2 s flash plus a soft "thunk" sound). Nothing else happens; the world does not change and the cooldown does not start.
- Box: size `(2, 4.6, 1.2)` studs, centred on the HumanoidRootPart (the invisible centre block of every character). This box starts about 0.7 studs above the floor so the floor you stand on never blocks you. Mark: **verify in Studio** (section 9).
- Only parts inside `Workspace.Levels` are tested. Players, echoes and the lantern never block.
- A part counts as solid if its CanCollide was true when the level was built (the client remembers the original value before hiding anything).

Examples:
- In Day, standing where a `NightOnly` wall is -> press E -> refused, "can't switch here".
- In Day, standing on a `DayOnly` platform with empty air below in Night -> press E -> allowed; you fall.
- In Day, a `NightOnly` platform top is exactly at your feet level -> allowed (box starts 0.7 above the feet).
- In Day, a `NightOnly` part with CanCollide false (for example a glowing mushroom cap meant to be decoration) overlaps you -> allowed.

Check: stand inside the volume of a `NightOnly` 8x10x8 block while in Day, press E 5 times -> 5 "can't switch here" flashes, `World` attribute stays `"Day"` on the server.

### 2.4 Authoritative world on the server

- The server stores each player's world in the player attribute `World` (`"Day"` or `"Night"`). Only the server writes it.
- Every server interaction asks "does this thing exist in this player's world?" using `Shared.visibleIn(thing, world)`:
  - Plates, hazards, checkpoints, exits and star shards count a player only if `visibleIn` is true.
  - The echo counts for the world stored on the echo (attribute `World` on the echo model).
- Pedestals and the lantern are always Both (builder rule) so anyone can use them.

Examples:
- Player in Night touches a `DayOnly` hazard (the server still sees it as solid and touchable) -> nothing happens.
- Echo standing in Day on a `DayOnly` plate -> plate is pressed.
- Echo standing in Day on a `NightOnly` plate -> not pressed.

Check: in a 2-player test, player in Night walks through a `DayOnly` hazard (it is invisible to them) 3 times -> they are never sent to a checkpoint.

### 2.5 The echo (solo mode only)

- When a solo player switches, the server removes any old echo, then may create a new echo in the world just left.
- The echo appears at the **last spot where the player stood on solid ground**, but only if that ground was in the world being left. Otherwise no echo is made.
  - The client tracks `lastGroundCFrame` and `lastGroundWorld` every frame while the character's FloorMaterial is not Air, and sends them with the switch request (the values from before the switch). `lastGroundWorld` is the player's own world on that frame, so a Both floor counts as the world you were standing in. Example: standing on a Both floor in Day, press E -> `lastGroundWorld = "Day"`, echo on that floor in Day.
  - The server uses that spot only if it is within 40 studs of the player's current position; otherwise it uses the player's current position.
- The echo is a copy of the player's avatar, frozen in a standing pose: all parts Anchored, CanCollide false, CanTouch false, CanQuery false, Transparency 0.5 (or higher if a part was already more transparent), plus a Highlight outline in its world's colour. It never blocks anyone and never triggers hazards.
- The echo presses plates exactly like a player in its world would (same box test, section 3.4).
- Only one echo exists at a time.
- The echo is removed when: the player switches again (replaced), presses Reset, the team changes level, the server becomes duo (a second player joins), or the player respawns into the echo's world.
- No new echo is made inside a zone with `SwitchMode` `"Linked"` or `"AutoFlip"`, or for a forced flip (jump-flip or auto-flip). An echo made before entering such a zone stays where it is.
- No echoes ever exist in duo mode.

Examples:
- Solo, standing on a Day plate, press E -> you go to Night; an echo appears on the Day plate; the plate is pressed.
- Solo, stand on a Day plate, jump, switch at the top of the jump -> echo appears on the plate (last ground was the plate, in Day, the world being left).
- Solo, grounded in Day at spot A, jump, switch to Night (echo made in Day at A), still in the air switch back to Day -> the Day echo is removed (you are back in Day); last ground was in Day, not Night, so no Night echo is made. Result: no echo.
- Solo, in Night with an echo in Day, press E -> the Day echo is removed (you are now in Day) and a Night echo appears where you stood.
- Solo, echo in Night, you hit a hazard and respawn at a checkpoint with `StartWorld` `"Day"` -> the echo stays (it is in the other world).
- Solo, echo in Night, you respawn at a checkpoint with `StartWorld` `"Night"` -> the echo is removed.

Check: in a 1-player test, `#workspace.Echoes:GetChildren()` is never above 1 after 20 switches done in random places (print it after every switch).

### 2.6 Hazards and checkpoints

- A part tagged `Hazard` sends any player (in a world where it exists) back to their checkpoint. No lives, no game over, no death animation: screen fades to black for 0.3 s, the player is moved, velocity set to zero, then fade back.
- Falling below the level's `KillY` height does the same.
- A part tagged `Checkpoint` with attribute `Order` saves your place when you touch it, but only if its `Order` is higher than your current checkpoint's `Order` in this level. Checkpoints never move you backwards.
- Each player has their own checkpoint.
- Respawning puts you in the checkpoint's `StartWorld` (default `"Day"`), 3 studs above its top, facing the checkpoint's front (its LookVector).
- In lantern levels, normal checkpoints are not allowed after the first pedestal (builder rule). There, pedestals are the checkpoints (section 2.7).
- The Reset button (and the Roblox menu's own "Reset Character") send you to your checkpoint too. Reset also removes your echo and returns the lantern to its last pedestal if you were holding it.

Examples:
- In Day, touch a sentry light beam tagged `DayOnly` + `Hazard` -> fade, back at checkpoint Order 2, world set to that checkpoint's `StartWorld`.
- In Night, walk through the same beam -> nothing (it does not exist in Night).
- Touch checkpoint Order 3, then walk back and touch checkpoint Order 2 -> your checkpoint stays 3.
- Hazard touched twice within 1 s (two body parts) -> only one respawn (1 s debounce per player).

Check: touch a Day hazard 5 times in Day -> 5 respawns at the right checkpoint; touch it 5 times in Night -> 0 respawns.

### 2.7 The lantern (Levels 3 and 5)

- One Model tagged `Lantern` per lantern level. It starts on the `Pedestal` with the lowest `Order`, and `LastPedestal` starts as that pedestal (also after `resetLevel`). Every lantern part is CanCollide false, CanTouch false, CanQuery false and Massless, so it never blocks or trips anyone.
- Parts tagged `Pedestal` exist in Both worlds (never tag them `DayOnly`/`NightOnly`). Each pedestal has a ProximityPrompt made by the server: key `F` (keyboard), `ButtonX` (gamepad), tap on touch, `RequiresLineOfSight = false` (a hidden other-world part between the player and the pedestal must not hide the prompt). Its text reads "Take lantern" when the lantern is on it and "Place lantern" when it is empty.
- Take: any player within the prompt's range (`PromptRange`, section 3.2), not already holding it, can take it from a pedestal. The lantern is welded to the holder's RightHand.
- Place: the holder can place it on `LastPedestal`, or on an empty pedestal whose `Order` is higher than `LastPedestal`'s. The lantern only moves forward: on a lower pedestal the "Place lantern" prompt is hidden and the server refuses the request. Example: taken from P5 -> can be placed on P5 or P6, never on P4. This keeps `LastPedestal` equal to the highest placed pedestal, so Reset always brings the player to where the lantern is (no softlock behind a closed gate). Placing it on a pedestal makes that pedestal the **checkpoint for every player in the level** (if its `Order` is higher than their current one). That pedestal becomes `LastPedestal`.
- The lantern can only leave a hand onto a pedestal. There is no throwing and no dropping.
- **The holder cannot switch by key.** Forced flips still flip the holder: a Level 4 partner's linked switch, a jump-flip, and Level 5's auto-flip.
- If the holder hits a hazard, falls below `KillY`, presses Reset, or leaves the server, the lantern returns to `LastPedestal`, and the holder respawns at their checkpoint (which is that pedestal or earlier).
- An `Exit` with `NeedsLantern = true` only counts when touched by the holder.

Examples:
- Solo, lantern on pedestal P1, carry it through a Day stretch to P2, place it, walk to a Day plate next to P2, press E -> echo holds the Day plate (which opens a Night gate), walk back to P2 in Night, take the lantern, carry it through the Night stretch.
- Duo, A holds the lantern in Day, B in Night stands on a `NightOnly` plate whose Signal opens a `DayOnly` gate -> A walks through. A can never pass a `NightOnly` stretch without first placing the lantern on a pedestal, switching, and taking it again (or handing it to B there). Level writers must place a pedestal at every world change on the lantern route (section 6).
- Holder hits a hazard -> lantern appears back on `LastPedestal`; toast "The lantern returned to its pedestal".
- Both players trigger "Take lantern" in the same frame -> the server handles one first; that player gets it; the other's request does nothing.

Check: holding the lantern, press E 3 times -> 3 "Holding the lantern" flashes and `World` unchanged; hit a hazard -> lantern is on `LastPedestal` within 1 s and `HoldingLantern` attribute is false.

### 2.8 Linked switching (Level 4, Seesaw)

- A part tagged `Zone` with attribute `SwitchMode = "Linked"` marks the linked area (an invisible box, CanCollide false).
- **Duo, both players inside the same Linked zone ("paired"):** either player's key swaps **both** players' worlds. The server checks both players for blocking; if either is blocked, neither switches and both see the "can't switch here" flash. Cooldown 0.5 s is shared by the pair.
  - When a pair forms and both are in the same world, the server flips the player who entered last, if not blocked; if blocked, it retries every 0.2 s until it succeeds. From then on they stay in opposite worlds, because every swap flips both.
  - A thin cosmetic chain (a Beam between the two characters, no physics) is drawn while paired.
  - The player who pressed the key sees the swap at once; the partner's client swaps only when the server sets the partner's `World` (about 0.05 to 0.15 s later, verify V28). Level 4's stone sizes allow for that delay.
  - Leaving the zone (walking out, falling out, or respawning at a checkpoint outside it) breaks the pair at the next zone check (`ZoneHz`); entering again forms it with the rule above. Nothing is forced on a player who leaves a zone: they keep their world.
- **Solo, or a duo player alone in the zone: "jump-flip".** The switch key is disabled. Every jump (the Humanoid entering the Jumping state, not walking off a ledge) flips your world at the moment you leave the ground. Jump-flip cooldown 0.2 s, which also stops a repeated Jumping state from flipping twice in one take-off (verify V7). If blocked, the jump happens but the flip does not (flash shown). No echo is made. `StarterPlayer.AutoJumpEnabled = false` (section 5.1), so a phone never jumps, and flips, on its own.
  - Why this variant: it keeps the Seesaw feel (you do not choose your world, the rhythm does) and needs about 10 lines of client code reusing the normal switch request.
- Because a jump-flip changes the world at take-off, the whole jump uses the landing world's gravity: a jump into Night covers up to 17.6 studs, a jump into Day up to 8.8 studs (section 3.1).

Examples:
- Duo paired, A in Day, B in Night, B presses E -> A is now in Night and B in Day, both get the switch effects.
- Duo paired, A holds the lantern and presses E -> refused for A ("Holding the lantern"); B presses E -> both swap, including A.
- Duo paired, B leaves the zone (respawns at a checkpoint outside it) -> A immediately becomes jump-flip; B uses normal switching outside.
- Solo in the Linked zone, standing on a Day platform, jump -> you are in Night as you take off, and land on the Night platform up to 12 studs away (safe gap).
- Solo in the zone, press E -> nothing switches; small flash "Jump to switch".

Check: 2-player test in a Linked zone, A presses E 5 times (0.6 s apart) -> after each press, `A.World ~= B.World` and both changed. 1-player test in the zone, 10 jumps -> exactly 10 world flips.

### 2.9 Auto-flip (Level 5 top section)

- A `Zone` with `SwitchMode = "AutoFlip"` marks it. Inside, the key is disabled ("The clock decides" flash) and no echoes are made.
- The phase is computed from the shared server clock: `Day` when `floor(serverTime / 6) % 2 == 0`, otherwise `Night`. Server and clients compute the same phase from `workspace:GetServerTimeNow()`, so the giant clock needs no messages.
- At each phase change, every player inside the zone is set to the phase's world. A player who would be blocked is skipped, sees the flash, and is set to the phase world at the next 0.2 s check where they are not blocked. Only solid parts block (2.3); hazards never refuse a flip, so a player standing in a hazard of the new world is hit.
- When a player enters the zone, they are set to the current phase at once (if not blocked).
- 1.0 s before each flip: a tick sound plays and the clock hand glows (both done on each client by `spinClocks`, section 5.3).
- Holding the lantern does not stop auto-flips.

Examples:
- serverTime 5.9 -> phase Day; 6.0 -> Night; 12.0 -> Day.
- Player enters the zone in Day at serverTime 7.0 (phase Night) -> switched to Night immediately.
- At a flip, player stands where a Night-only pillar is -> stays in Day, flash; steps out 0.5 s later -> switched to Night.

Check: stand still in the zone on a Both platform for 60 s -> exactly 10 flips, each within 0.25 s of a multiple of 6 s of server time (print serverTime at each flip).

### 2.10 Other-world players and outlines

- A player in the other world from you is drawn with their body at LocalTransparencyModifier 0.75 (see-through, same colours and clothes) plus a Highlight outline: gold `#FFC83D` if they are in Day, blue `#4DA3FF` if they are in Night. Highlight settings: FillTransparency 1 (or the outline-tint cosmetic, section 5.9), OutlineTransparency 0, DepthMode AlwaysOnTop.
- A player in your own world is drawn normally, no Highlight.
- Body part colours are never changed. The game is R15 only.
- Players never collide with each other (collision group `Characters` does not collide with itself), so being in different worlds never causes bumping.
- The echo always has a Highlight in its world colour, and is visible to its owner from either world.

Check: 2-player test, A switches 4 times -> on B's screen A's Highlight appears and disappears 4 times, and A's shirt colour is the same before and after.

### 2.11 Callouts

- Two buttons: "Switch!" (keyboard `Q`, gamepad `DPadLeft`) and "Wait!" (keyboard `R`, gamepad `DPadRight`).
- Pressing one shows a speech bubble above your head and a banner on your partner's screen for 2 s, with a sound. Cooldown 1.5 s per player.
- Solo: the buttons are hidden.

Check: pressing Q 5 times in 2 s shows the banner on the partner's screen at most 2 times.

### 2.12 Music and switch effects

- Two Sounds, `MusicDay` (calm flute and guitar) and `MusicNight` (a different, darker track: creepy piano and music box; owner request 19 Nov 2026, it was a second mix of the Day tune before), both always playing and looping, each on its own: they are different tunes of different lengths, so they are not kept in step. Switching crossfades volumes over 0.6 s (the one you leave goes to 0, the other to 0.5).
- Switch flash: full-screen frame, gold `#FFE9A8` into Day or cyan `#5CE1E6` into Night, Transparency 0.4 -> 1 over 0.3 s.
- Chime: `SfxSwitchDay` or `SfxSwitchNight`.

Check: after 20 switches both tracks are still playing, both have a `TimeLength` above 0, and the volumes are 0.5 for the active world and 0 for the other (`M2Check`).

### 2.13 Mischief (pranks and party effects)

Small, silly effects bought with **Mischief Tokens** (5.9). Built in milestone M13, after the core game works.

- **The one rule: a prank only changes how a character looks or sounds.** It never changes anyone's world, position, speed, gravity, controls, camera or screen, apart from one small banner. A prank can never cause a fall (pillar 2).
- **Pranks (duo only, aimed at your partner):**

| Id | Tokens | What the partner gets | Lasts |
|---|---|---|---|
| `RainCloud` | 1 | a small grumpy cloud that rains over their head | 30 s |
| `SqueakyShoes` | 1 | every jump and landing squeaks, heard by both players | 30 s |
| `BackSign` | 1 | a sign on their back with one of 6 fixed texts: "My fault!", "Carry me", "I pressed E too early", "Professional faller", "Switch?!", "Best partner ever" | 60 s |
| `Sunbeam` | 1 | the kind one: golden sparkles and the banner "You're the best!" | 30 s |
| `BigHead` | 2 | head 1.75 times bigger (verify V30) | 30 s |
| `SadTrombone` | 2 | the next 3 times they fall in this level, a trombone plays and both see "womp womp" | until used or the level ends |
| `OutfitSwap` | 3 | the two players swap looks (verify V30) | 60 s |

- **Party effects (solo or duo, on yourself):** `PartyPopper` (1 token, confetti and a cheer around you) and `Fireworks` (2 tokens, 5 s of fireworks above you).
- **Consent:** a prank reaches the partner only if the two are Roblox friends, or the partner turned on "Pranks from anyone" in the menu. Every player also has a "Pranks" on/off switch (default on). If the partner cannot be pranked, the button is greyed with "Partner has pranks off" and no token is spent.
- **Limits:** 20 s cooldown per sender (`PrankCooldown`). One prank at a time per target; a new one replaces the old one. A token is spent only when the effect is applied. Sign texts are fixed, never typed, so there is nothing to moderate.
- **Prank back:** the target sees a banner "<name> sent you a Rain Cloud" with a "Prank back" button for 10 s (`PrankBackWindow`). It sends the same prank back for the same tokens and ignores the cooldown once.
- **Free tokens:** 3 on first join and 1 per Star Shard (8 in total), so everyone can try a prank without paying.

Examples:
- Duo, friends, A has 2 tokens, sends `RainCloud` -> A has 1 token; a cloud follows B for 30 s on both screens; B sees the banner with "Prank back".
- A sends another prank 5 s later -> refused, "Wait 15 s", no token spent.
- B has "Pranks" off -> A's prank buttons are greyed; pressing one does nothing.
- Solo player presses `RainCloud` -> greyed ("Needs a partner"); `PartyPopper` works.
- B falls 3 times with `SadTrombone` active -> trombone 3 times; the fourth fall is silent.
- A sends `BigHead` while B is mid-jump in Level 4 -> B's jump, world and landing are unchanged.

Check: in a 2-player test between friends, each of the 7 pranks shows on both screens, ends after its time, spends the right tokens, and the target's `World`, position and `SwitchMode` are the same the frame before and after it is applied. With the target's "Pranks" switch off, 5 presses spend 0 tokens.

### 2.14 The Portal Lens (portal gun)

Owner request, 19 Nov 2026: a gun that shoots portals, used to move things between the two worlds. Owner answers: new levels plus an existing level; one portal per world; cubes, lasers and players go through; the music is found by me (M14).

- **The Lens** is a Roblox `Tool` named `Lens` that the server puts in the Backpack of every player while the team's level is `LensLevel` (5) or higher. Equip it (number key 1, or tap it), then click (gamepad R2, tap on touch) to shoot. Every level from Level 5 on has the Lens; earlier levels never do (Level Select back to Level 2 takes it away).
- **One pair per player.** Your **Day portal** is the one you shot while in Day; your **Night portal** is the one you shot while in Night. Shooting again in the same world moves that portal. A portal exists only in its world (it is tagged `DayOnly` or `NightOnly`, so section 2.1 hides it), so a Day player never sees a Night portal.
- **Where a portal sticks:** only on a part tagged `PortalWall` that exists in the shooter's world, on a face whose outward normal is within 17 degrees of horizontal (walls, not floors or ceilings), and only if the 4 by 7 portal fits fully inside that face. The portal is moved along the face until it fits (clamped), so aiming near an edge still works. Anything else: nothing is placed and the shooter sees the denied flash with "Portals only stick to lens walls" (wrong part) or "Not enough room" (face too small).
- **The shot** goes from the shooter's head toward the aimed point, at most `PortalRange` (150) studs, and stops at the first solid part of the shooter's world (other-world parts are ignored, as if they were not there); a cube of that world stops it too, also one you carry (owner, 19 Nov 2026).
- **Going through:** a player whose root enters the front 3 studs of a portal of their own world, while the paired portal (same owner, other world) exists, is moved out of the front of the paired portal, 3 studs out, at the same height in the portal, with the same speed turned to point out of it (at least `PortalExitSpeed` 12), and their `World` becomes the paired portal's world. Anyone can use anyone's pair (duo is a party).
- **Refused** (denied flash, the player stays where they are, 0.6 s before it is tried again): no paired portal yet ("Shoot the other portal first"); holding the lantern ("Holding the lantern"); `SwitchMode` is not `"Normal"` or `"AutoFlip"` ("No portals here"; `AutoFlip` allowed since Q19: after a portal trip there the clock leaves the player in the portal's world until its next flip, attribute `FlipHeld`); the arrival spot is blocked in the destination world (`Shared.wouldBlock`, "Portal blocked").
- **Echo:** portal travel never makes an echo. An existing echo is removed if you arrive in its world (as with a respawn, 2.5).
- **Cubes** (Part tagged `Cube`, 3 by 3 by 3, tagged `DayOnly` or `NightOnly`; an untagged cube is a builder error). A cube exists in one world at a time. F (`ButtonX`, tap) on a nearby cube picks it up (it floats 4 studs in front of you); F again puts it down in front of you. Holding a cube, you cannot switch by key ("Holding a cube"), but you can walk through a portal and the cube goes with you into the other world. A loose cube that slides or falls into a portal of its world comes out of the paired portal into the other world. A cube in a world presses plates of that world exactly like a player standing there (section 3.4 box test). A cube below `KillY`, or any cube at `resetLevel`, goes back to where and in which world it was built. Holder hits a hazard or presses Reset: the cube is dropped where they were.
- **Lasers.** A part tagged `LaserEmitter` (tagged `DayOnly` or `NightOnly`) shoots a beam from its front face along its LookVector, in its world, up to 300 studs. The beam stops at the first solid part of its world; a cube in its world stops it too. A beam that hits a portal of its world comes out of the paired portal into the other world, mirrored (`Shared.throughPortal`), up to 4 portals. A part tagged `LaserReceiver` (world-tagged, attribute `Signal`) is **lit** while a beam of its world touches it; a lit receiver counts like a pressed plate for its Signal (section 5.5 `Plate`). The beam is drawn as thin Neon parts in `Workspace.Lasers`, tagged with their world. Beams do not hurt players.
- **Portals are cleared** when the team changes level, at `resetLevel`, and when their owner leaves. Reset and respawns keep them (pillar 2).
- **Server physics.** The server sees every part as solid (2.1), so a loose cube would land on the other world's parts. Fix: collision groups `DayParts` and `NightParts` (every `DayOnly` / `NightOnly` part in `Workspace.Levels`, set by the server at start) and `DayCubes` / `NightCubes`; `DayCubes` do not collide with `NightParts`, `NightCubes` do not collide with `DayParts`. Cubes are owned by the server (`SetNetworkOwner(nil)`).

Examples:
- Level 5, Day, shoot a lens wall -> a gold Day portal appears there. Press E, shoot a lens wall across the gap -> a blue Night portal. Walk into the Night portal -> you come out of the Day portal, in Day, facing away from the wall.
- Shoot plain rock -> no portal, "Portals only stick to lens walls".
- Shoot a lens wall face 3 wide -> "Not enough room".
- Holding a Night cube, walk into your Night portal -> you and the cube come out of your Day portal, both in Day; put the cube on a Day plate -> the plate is pressed.
- Night laser aimed at your Night portal, Day portal faces a Day receiver -> the beam continues in Day and lights the receiver; its door opens.
- Day portal only, walk into it -> refused, "Shoot the other portal first".
- Level 4 Linked zone (Lens not owned there anyway) -> "No portals here".
- Level 7 clock zone, Night window, walk into the Night portal on `L5_DaisLens` -> you come out of the Day portal on `L5_PerchLens`, in Day, and stay in Day until the clock's next flip.

Check: in a 1-player test on the M16 test lane, 10 walks through a pair give 10 world changes and 0 echoes; a cube carried through and put on the other world's plate presses it; a laser through a pair lights the receiver and opens its gate; a shot at a non-lens part places nothing.

### 2.15 Two places (owner, 20 Nov 2026)

Day and Night are two different places laid over each other, not one place in two lights. This replaces the old habit of building most of a level as Both parts (2.1 still describes how tags work).

- In Levels 1 to 7 every part in the level folder is tagged `DayOnly` or `NightOnly` (directly or through a Model), except these, which stay Both: checkpoint pads (`Checkpoint`), pedestals and the lantern (2.4), the exit (`Exit`), zone volumes (`Zone`), and parts with Transparency 1 and CanCollide false. The test course (level 0) is not covered.
- No twins: no Day part has a Night part of the same shape, Size (within 0.1) and Position (within 0.1).
- Each place has its own look. Day, "Solara meadow": materials `Grass`, `WoodPlanks`, `Wood`, `Brick`, `Sandstone`, `Cobblestone`, `Fabric`; palette SolaraCream, SolaraGold, SolaraTeal, SolaraEmber. Night, "Lunara ruins": `Slate`, `Basalt`, `Granite`, `Glacier`, `Ice`, `Glass`, `Marble`; palette LunaraIndigo, LunaraViolet, LunaraCyan, LunaraStar. The material rule covers floors, walls and scenery; parts tagged `Plate`, `Mover`, `Hazard`, `Sweeper`, `PortalWall`, `Cube`, `LaserEmitter`, `LaserReceiver`, `StarShard` or inside a `FlipClock` keep their own look.
- Where a player may switch (anywhere on the route a beat expects a switch, and every checkpoint pad), both places have ground under them, but shaped differently (Day a wooden boardwalk, Night stepping stones, for example), and the destination place has nothing solid in the 2.3 box. Everywhere else a place may have ground the other lacks; that is what makes the switch matter.
- Every jump still uses the 3.1 safe gaps and ledges, and is visible before it is made in first person (M19): no blind drops onto a platform hidden under a ledge.
- Parts that the check tools read keep their names, sizes and positions; only their world tag and look may change (the list is in M21).

Examples:
- Level 1 dock: Day `L1D_Dock` a WoodPlanks deck; Night `L1N_Dock` three Slate stepping stones over the same water with 4-stud gaps (Night jumps cross them, Day walks the deck). Standing on CP0, press E -> you land on a Night stone (pads are switch spots).
- A Day bridge has no Night twin: in Night that gap is a 20-stud drop with a Basalt ledge 12 higher on the far side, reached by a Night jump.
- An untagged floor left in `Level3` -> M21Check prints FAIL with its name.

Check: `src/tools/M21Check.luau` (below, M21).

### 2.16 Open islands (owner, 24 Nov 2026)

Owner, after playing to Level 6: the portal levels must be bigger and open. Owner answer: "Open island, any order". This covers Levels 5 (Lens Workshop), 6 (Mirror Works) and 7 (Eclipse Tower); Levels 1 to 4 stay routes (M21). 2.15 (two places) still holds on every island.

- **Size.** An island fills x -40 to 440 and z -280 to 280 around its level origin (3.4), so neighbouring islands keep at least 160 studs of open sea between them. The island has walkable ground (in at least one place) over at least 40 % of that box, read from above, and the farthest two sites are at least 250 studs apart.
- **Hub and sites.** The level starts at a **hub** (`CP0_Pad`, Order 0) on the south-west shore. The hub teaches whatever the level adds before you can leave it (on Level 5: take the Lens, make a pair, cross the hub moat through it). From the hub, three **sites** (`A`, `B`, `C`) can be done in any order. Each site is a closed puzzle 60 to 120 studs across with its own landmark: a tower at least 40 tall with a Neon cap in its site colour, seen from the hub in both places. A site never needs something from another site.
- **Seals.** Each site ends on a plate or receiver with the Signal `L<n>_Seal<A|B|C>`. That Signal opens two latched Movers (`Latch = true`): the site's `Beacon_<X>` (a Neon column that rises 20 studs out of the landmark tower's top, so you can see from far away which sites are done) and `SealGate_<X>`, one of three gates in a row in front of the exit on the north-east shore. All three gates open -> the exit is reachable. No new tags: this is plates, receivers and latched movers (5.5, 5.6).
- **Checkpoints.** The hub pad is Order 0. Each site has one pad at its entrance with the new attribute `AnyOrder = true` (5.6): touching it saves it even when its Order is lower than your current one (3.3). Every pad is a switch spot (2.15).
- **Travel.** Between the hub, the sites and the exit there are always at least two different routes, one per place: in Day for example a meadow road and wooden bridges, in Night stepping stones and ruined arches. A route between areas uses only 3.1 safe jumps (no portal needed) and is at least 8 wide on the ground. Falling into the sea (KillY) sends you to your last checkpoint as before.
- **Star Shard.** One per island, at an optional fourth spot off the routes, reached with a portal trick.
- **Performance.** Each island has at most 1500 parts (both places together, decor included) and every part is anchored apart from cubes. ponytail: no StreamingEnabled (WorldClient keeps every world part in a table at start; streaming needs it to follow parts that stream in and out); add it if a phone runs out of memory.

Examples:
- Level 5: spawn at the hub, shoot a pair across the moat, cross. Go to Site C first, finish its laser, and `Beacon_C` rises and `SealGate_C` opens. Then do B, then A. When the third gate opens, walk to the exit.
- You finish Site B (pad Order 2), then walk to Site A (pad Order 1, `AnyOrder`) and fall at Site A -> you come back at the Site A pad, not at Site B.
- From the hub tower top in Day, all three landmark towers are visible (no fog: Atmosphere density as 3.6).

Check: `src/tools/M24Check.luau` (M24).

---

## 3. Constants

All of these live in `Shared.C` (section 5.3). Other documents use these names and numbers. Values marked **MEASURE** must be measured in Studio in milestone 1 and this table updated; level documents must then use the measured "safe" values.

### 3.1 Movement and the jump mode (trap (b))

Decision: **use JumpPower, not JumpHeight.** In StarterPlayer set `CharacterUseJumpPower = true`, `CharacterJumpPower = 50`, `CharacterWalkSpeed = 16`.

Why: with JumpPower the take-off speed is fixed (50 studs per second), so lower gravity gives a higher and longer jump. With JumpHeight, Roblox recalculates the take-off speed from gravity to keep the height the same, so Night jumps would not get higher. **Verify in Studio** (section 9, item V1).

Formulas, with `v` = JumpPower (take-off speed), `g` = gravity, `s` = WalkSpeed:
- Jump height `H = v² / (2g)`
- Air time on flat ground `T = 2v / g`
- Longest gap on flat ground `D = s × T`
- Safe gap (what level designers use) `= floor(0.75 × D)`
- Impossible gap (what designers use when a gap must NOT be crossable in that world) `>= ceil(D) + 2`

| Name | Day (Solara) | Night (Lunara) | Status |
|---|---|---|---|
| `GravityDay` / `GravityNight` | 196.2 (Roblox default) | 98.1 (half) | set by client on `workspace.Gravity` |
| `JumpPower` | 50 | 50 | same in both |
| `WalkSpeed` | 16 | 16 | same in both |
| Jump height H | **7.27** (formula said 6.37) | **14.65** (formula said 12.74) | measured 14 Nov 2026, standard avatar (the large one: 7.27 and 14.42) |
| Air time T | **0.55 s** (formula 0.51) | **1.10 s** (formula 1.02) | measured, standard avatar (large: 0.53 and 1.08) |
| Longest gap D | **8.8** (formula 8.15) | **17.6** (formula 16.31) | measured, standard avatar (large: 8.53 and 17.33) |
| Safe gap | **6** | **12** | use these (unchanged) |
| Impossible gap | **>= 11** | **>= 20** (was 19) | use these |
| Ledge a level may require you to climb | **5** | **11** | use these (unchanged). Reached from any jump distance up to 8 (Day) and 12 (Night) |
| Highest ledge reached, standard avatar (`HipHeight` 2) | **9**, fails 10 | **16**, fails 17 and 18 | measured. Above 8 (Day) or 12 (Night) the jump must start well before the wall: 4 studs for Day 9, 5 for Night 13 to 15, 9 for Night 16 |
| Highest ledge reached, large avatar (`HipHeight` 3.59) | **10**, fails 11 and 12 | **18**, fails 19 and 20 | measured |
| Wall that stops you | **>= 11** tall (was 9) | **>= 18** tall (was 16) | use these. Avatar size is locked (Q15, decided), so this is the standard avatar's first failure (10 and 17) plus 1. To be confirmed with the lock switched on (V33). With no lock it would be 12 and 20 |

A character gets onto ledges higher than its jump. The results fit "jump height + `HipHeight`": 9.27 (standard) and 10.86 (large) in Day, 16.65 and 18.0 in Night. This is a fit to these measurements, not something read from Roblox docs.

The formulas above under-read by about 14%: the measured heights match a take-off speed of about 53.3, not 50 (inferred from the measurements, not read from Roblox docs). Use the measured values.

Mid-air switch numbers (take-off and landing at the same height, switch near the top of the jump), measured:
- Jump in Day, switch to Night 0.25 s after take-off: air 0.63 s, distance **10.13** (formula said 9.8). Safe: **7**.
- Jump in Night, switch to Day 0.51 s after take-off: air 0.92 s, distance **14.67** (formula said 13.9). Safe: **10**. You go higher than a Day jump but land on a Day-only platform.
- Switching at take-off gives the full flight of the new world (Night 17.6, Day 8.8). This was not measured as a switch; it is the plain flat jump of that world.

Measurement results (milestone 1, 14 November 2026, ruler course from `src/tools/BuildM1Course.luau`):
- Gaps, Day: 6 cleared; 8 cleared by 0.2; 10 missed by 0.4; 12 missed. Night: 6, 8, 10, 12, 15 cleared; 17 cleared by 0.0; 19 missed by 0.9. Each jump started 0.3 to 0.5 studs before the edge, so a perfect jump goes that much further: 10 in Day and 19 in Night are borderline, not impossible.
- Ledges, second run with ledges 8 to 10 and 14 to 17 added, jumps started 2 and 4 studs before the wall in Day and 2, 5 and 9 in Night, two tries each:
  - Standard avatar (`LoadCharacterAppearance = false`, `HipHeight` 2, flat jump 7.27 Day and 14.65 Night): Day 5 to 8 reached at both distances; 9 reached only from 4; 10 failed. Night 11 and 12 reached at all three distances; 13, 14, 15 failed from 2 and were reached from 5 and 9; 16 reached only from 9 and 11; 17 and 18 failed from 2, 5, 9 and 11.
  - Large avatar: Day 7 to 10 reached, 11 and 12 failed. Night 13 to 17 reached; 18 reached only from 9; 19 and 20 failed from 5, 9 and 11.
- Gaps again with the standard avatar, jumping exactly at the edge, two tries each: Day 8 made (landed 0.7 to 0.8 past the far edge), Day 10 missed by 1.3; Night 17 made (0.6 past), Night 19 missed by 1.1. Flat-ground distance: 8.8 in Day, 17.6 in Night.
- The 10-stud gap (M1 check): Day fell short twice, Night landed twice.
- How it was measured: jumps were triggered by commands (`Humanoid:MoveTo` then `ChangeState(Jumping)`), not key presses; one try per ruler gap, two per other item; height, time and distance are of the root part from the jump command to landing. Avatar: a large custom R15, `HipHeight` 3.59 (a standard one is about 2).
- Known gaps in this measurement: (1) every jump was triggered by a command, none by a real key press; (2) only two avatar sizes were tried; (3) the `[Jump]` meter in WorldClient under-reads with both avatars (4.14 against a real 7.27 in Day: it starts counting well after take-off), so do not use its numbers until it is fixed.

**The five level documents were updated to this table on 14 November 2026** (one writer per level, then an independent checker; each file ends with a change log). Main changes: Level 1 `TallStep` 9 to 11, with everything after it raised 2; Level 2 `ShardLedge` 9 to 11 and its nook hedges to 22; Level 3 gate-side walls to 38; Level 4 gets a new 11-tall `L4_RimWall` in front of the Rim, which stays 8; Level 5 `L5_Seesaw_R3` moved 1 stud. Still open after the check: Q16 (statue shortcut in Level 2), Q17 (thin landing margins on the Seesaw stones), and V33, on which every 11 and 18 wall depends. Mid-air switch timings in the level documents are worked out from the measured jumps, not measured; only the two "switch at the top" distances above are measured.

In milestone M8 also run the Seesaw ruler in `design/levels/level-4-seesaw.md` section 6 (jump-flip and pair-swap travel).

### 3.2 Gameplay constants

| Name | Value | Meaning |
|---|---|---|
| `SwitchCooldown` | 0.5 s | between key switches (server allows 0.4 s to absorb lag) |
| `JumpFlipCooldown` | 0.2 s | between jump-flips |
| `BlockBoxSize` | (2, 4.6, 1.2) | blocking test box, centred on HumanoidRootPart. MEASURE |
| `EchoTransparency` | 0.5 | echo body transparency |
| `EchoMaxDistance` | 40 | max distance from the player to the reported ground spot |
| `MaxEchoes` | 1 | per server |
| `FlipInterval` | 6 s | auto-flip period (one world lasts 6 s, full cycle 12 s) |
| `FlipWarning` | 1.0 s | tick sound and clock glow before a flip |
| `HintSeconds` | 10 s | how long a hint shows the other world |
| `FreeHintsPerLevel` | 1 | per player, per level, per visit (not saved) |
| `HintGhostTransparency` | 0.7 | other-world parts during a hint |
| `HazardDebounce` | 1.0 s | per player |
| `RespawnFade` | 0.3 s | fade out, move, fade in |
| `RespawnHeight` | 3 | studs above the checkpoint's top |
| `ResetCooldown` | 2 s | Reset button |
| `PlateHz` | 10 | plate checks per second (server) |
| `ZoneHz` | 5 | zone checks per second (server) |
| `PlateReach` | 6 | studs above a plate's top that still count as standing on it |
| `PlateMargin` | 1 | studs outside a plate's edge that still count. An echo is left at the take-off spot, which is the plate's edge when you run and jump off it (Level 1 Beat 5) |
| `CalloutCooldown` | 1.5 s | per player |
| `CalloutShowTime` | 2 s | banner duration |
| `MusicCrossfade` | 0.6 s | |
| `MusicVolume` | 0.5 | volume of the active track |
| `LightingTween` | 0.4 s | lighting change on switch |
| `FlashTime` | 0.3 s | |
| `CameraPulseFov` | +6 for 0.25 s | from 70 |
| `LevelCompleteDelay` | 2.5 s | celebration before teleport to next level |
| `SkipShowAfter` | 180 s | Skip button appears in the menu only after the team has been in the level this long |
| `AutosaveEvery` | 120 s | |
| `BoardRefresh` | 60 s | leaderboard refresh |
| `PlayersRespawnTime` | 1 s | `Players.RespawnTime` for Roblox's own reset |
| `ProximityKey` | F / ButtonX | lantern prompts (E is taken by the switch) |
| `PromptRange` | 10 | studs, lantern prompt `MaxActivationDistance` (verify V29) |
| `PrankCooldown` | 20 s | per sender, between pranks (2.13) |
| `PrankBackWindow` | 10 s | how long the "Prank back" button shows |
| `FreeTokensOnJoin` / `FreeTokensPerShard` | 3 / 1 | free Mischief Tokens |
| `BigHeadScale` | 1.75 | head scale during `BigHead` |

### 3.3 Checkpoint behaviour

| Rule | Value |
|---|---|
| Order numbering | integers, unique within a level, start at 0 (level start) |
| Advance | only to a higher Order, except a pad with `AnyOrder = true` (2.16), which saves when touched whatever its Order |
| Pedestals | count as checkpoints only when the lantern is placed on them, for all players |
| Respawn world | the checkpoint's `StartWorld`; inside a paired Linked zone, the opposite of your partner's world |
| On level change | everyone's checkpoint becomes Order 0 of the new level |

### 3.4 Part size conventions

| Item | Size (X × Y × Z) | Notes |
|---|---|---|
| Move snap / rotate snap | 1 stud / 15° | Studio Model tab |
| Standard platform | 8 × 2 × 8 | top surface is what matters |
| Smallest landing platform | 4 × 2 × 4 (Day), 6 × 2 × 6 (Night, floatier landings) | |
| Path width | >= 6 | |
| Headroom where you jump | >= 8 in Day, >= 20 in Night | Night head reach 14.65 + 5. The Day figure was not re-derived and looks too low by the same sum (7.27 + 5 = 13): V34 |
| Plate | 6 × 1 × 6 | half-sunk: centre y = floor top, so its top is 0.5 above the floor (a plate resting on the floor would reach into the blocking box, 2.3). Counts a body whose centre is over the plate or within 1 stud of its edge (`PlateMargin`), and up to 6 above its top |
| Checkpoint pad | 8 × 1 × 8 | `CanCollide = false` (it works by touch). Rotate it so its front (LookVector) faces along the route: Orientation Y = -90 faces east (+X). Verify V23 |
| Pedestal | 4 × 4 × 4 | lantern sits on top; same Orientation rule as a checkpoint pad. A respawn lands you on its top |
| Hazard sea or plane | any | `CanCollide = false`, `CanTouch = true` |
| Ramp | WedgePart, Size (width, rise, run), for example (12, 20, 40) | the slope runs along the part's own Z axis, so rotate it about Y until the high end points along the route (for a climb toward +X start with Orientation Y = 90 and check which end is high, V26) |
| Lantern | about 2 × 3 × 2 | |
| Switch-safe spot | 2 studs clear of other-world solid parts on every side | where a level expects you to switch |
| Sentry beam | 2 × 2 × length | Hazard + DayOnly, CanCollide false |
| KillY | 40 below the lowest part top in the level, counting a hazard sea | level attribute. Example: sea top y -10 -> KillY -50; no sea, lowest floor top y 0 -> KillY -40 |
| Level origin | Level n built around X = (n − 1) × 600, Z = 0 | so levels never overlap. The origin is the floor top directly under the centre of the Order 0 checkpoint pad, so that floor top is y 0 and the pad centre is y 0.5 |

### 3.5 Palette (locked hex codes)

| Name | Hex | Use |
|---|---|---|
| `SolaraGold` | `#F2B53A` | main Day colour |
| `SolaraTeal` | `#2BB3A3` | Day accent (water, roofs) |
| `SolaraCream` | `#FFF4D6` | Day light surfaces |
| `SolaraEmber` | `#E07A2E` | Day shadows, wood |
| `LunaraIndigo` | `#2A2466` | main Night colour |
| `LunaraCyan` | `#5CE1E6` | Night glow accent |
| `LunaraViolet` | `#6C4AB6` | Night secondary |
| `LunaraStar` | `#E8F0FF` | Night highlights |
| `OutlineDay` | `#FFC83D` | Highlight for Day players and echoes |
| `OutlineNight` | `#4DA3FF` | Highlight for Night players and echoes |
| `DeniedRed` | `#FF5A5A` | "can't switch" flash tint |
| `UiInk` | `#1E1B2E` | UI text and panels |
| `UiPaper` | `#FFF8EC` | UI text on dark |

UI font: one font everywhere, `FredokaOne` (verify it is in Studio's font list, V18; fallback `GothamBold`).

### 3.6 Lighting starting values

Applied locally on switch by tweening over 0.4 s, except `ClockTime` and the Sky, which change at once under the flash (a tween from 14.5 to 0 would pass through sunrise colours). `art-audio.md` may tune these numbers but must keep one preset per world and the same property list. The properties that never change (Technology, `Ambient #2A2840` and others) are in `design/art-audio.md` 3.1; `#2A2840` is the one colour outside 3.5, allowed only for `Lighting.Ambient`. The only lighting change outside a switch is the ending sunrise (`playSunrise`, 5.3).

| Property | Day | Night |
|---|---|---|
| `Lighting.ClockTime` | 14.5 | 0 |
| `Lighting.Brightness` | 2.5 | 2 (M25; was 1.2) |
| `Lighting.OutdoorAmbient` | `#B8A070` | `#6A74A0` (M25) |
| `Atmosphere.Density / Haze / Glare` | 0.30 / 1.0 / 0.3 | 0.30 / 1.0 / 0 (M25) |
| `Atmosphere.Color / Decay` | `#FFE2A8` / `#F2B53A` | `#6B78A8` / `#3A4670` (M25) |
| `BloomEffect.Intensity / Size / Threshold` | 0.6 / 24 / 1.2 | 0.7 / 24 / 1.1 (M25) |
| `ColorCorrectionEffect.Saturation / Contrast / TintColor` | 0.15 / 0.05 / `#FFF4E0` | -0.05 / 0.08 / `#D0DCFF` (M25) |
| Sky | `ReplicatedStorage.Skies.DaySky` | `ReplicatedStorage.Skies.NightSky` |

Check for section 3: a print of every `Shared.C` value at server start matches this section line by line (the checklist document lists them).

---

## 4. Solo and duo modes

### 4.1 How the mode is decided

- Since M29: a public server is a **lobby** (Max players 12, Game Settings -> Places). Picking Solo or Duo there teleports the group into a reserved server of the same place, which is a **run server**: only the group is in it, so it holds 1 or 2 players. In Studio the pick starts the run in the same server.
- `mode = (#Players:GetPlayers() == 1) and "Solo" or "Duo"`, recomputed whenever a player joins or leaves. Stored in `ReplicatedStorage` attribute `Mode`.
- The team is always on one level, stored in `ReplicatedStorage` attribute `Level` (1 to 5). A new server starts at Level 1.

Examples: 1 player -> `"Solo"`; second joins -> `"Duo"`; one leaves -> `"Solo"`.

### 4.2 Edge cases (each has a result)

| # | Situation | Result |
|---|---|---|
| E1 | Solo, switch while grounded | Echo at your feet in the world you left. |
| E2 | Solo, switch mid-air, last ground was in the world you are leaving | Echo at the last ground spot (example: jump off a plate, switch, echo stands on the plate). |
| E3 | Solo, second mid-air switch before landing | Old echo removed; no new echo (last ground is not in the world you are leaving). |
| E4 | Solo, switch inside a Linked or AutoFlip zone | Impossible by key; forced flips make no echo; any echo made earlier stays. |
| E5 | Second player joins mid-level | Mode becomes Duo. The solo player's echo is removed at once (a plate it held is released). The joiner spawns at the existing player's current checkpoint, in that checkpoint's `StartWorld`. The run becomes unranked. Toast to both: "A Keeper joined! Echoes are off." |
| E6 | Joiner arrives while the existing player is paired-capable in a Linked zone | Joiner spawns at the checkpoint (inside or outside the zone). Pairing happens only when both are inside the same zone. |
| E7 | A player leaves mid-level | Mode becomes Solo. Anything they held is released (plates unpressed; a gate they held closes unless it has `Latch`). If they held the lantern, it returns to `LastPedestal`. The remaining player keeps their checkpoint and world. Their next switch can make an echo. If they were in a Linked zone, they switch to jump-flip at once. The run becomes unranked. Toast: "Your partner left. Echo is back." |
| E8 | Both players at different checkpoints | Allowed. Each respawns at their own checkpoint. Plates count both players wherever they are. When either touches the level `Exit`, both are teleported to the next level after 2.5 s. |
| E9 | Lantern holder leaves the server | Lantern returns to `LastPedestal` within 1 s. Pedestal checkpoints are unchanged. |
| E10 | Lantern holder hits a hazard or resets | Lantern returns to `LastPedestal`; holder respawns at their checkpoint. |
| E11 | Solo player places the lantern, runs ahead, dies | Respawns at the latest pedestal (no normal checkpoints exist after the first pedestal), which is where the lantern is. No softlock. |
| E12 | Duo, both press E at the same moment outside a Linked zone | Each switches their own world independently. |
| E13 | Duo paired in Linked zone, both press E within 0.5 s | First press swaps both; second is inside the shared cooldown and is ignored. |
| E14 | Duo, one player picks Level Select | Both are moved to the chosen level start after a 3 s toast "Moving to Level N". Allowed levels: up to the highest `levelReached` of any player present. Run becomes unranked unless the choice is Level 1. |
| E15 | Skip bought in duo | Toast to both "Moving to Level N", then after 3 s both players move to the next level. The run becomes unranked. The buyer gets the Skip; the partner gets the level unlocked too. |
| E16 | A gate closes on a player | The moving part pushes them; if pushed off the map, normal KillY respawn. |
| E17 | Solo, the echo is the only thing holding a gate open and the player resets | Echo removed, gate closes, player at checkpoint. Builder rule (section 4.3) guarantees the puzzle can be redone from the checkpoint. |
| E18 | Duo, the plate holder is left behind a non-latched gate after the lantern passes | Catch-up: once the holder places the lantern on the next pedestal, every player's checkpoint is that pedestal (2.7), so the plate holder steps off and presses Reset and appears there. Reset never costs anything but time. |

### 4.3 No softlock rule (trap (c))

Every beat in every level document must state its reset path. The universal ones:

1. **Reset button** (top-right, always visible, 2 s cooldown) -> checkpoint, echo removed, lantern back to `LastPedestal` if held.
2. **Roblox menu "Reset Character"** -> same result after 1 s.
3. **Latch rule:** a Mover with `Latch = true` may only ever open a path (never close one), so latching can never trap anyone.
4. **Cold-start rule:** from every checkpoint, with no echo and all non-latched Movers at rest, a solo player must be able to make forward progress. Level documents list this per checkpoint.
5. **Lantern rule:** in a lantern level, no plain `Checkpoint` after the first `Pedestal`.

Check: for every checkpoint in every level, the checklist document has a line "Reset here, solo, cold start, reach next checkpoint: pass/fail".

---

## 5. Technical contract

### 5.1 Studio settings (set once)

| Where | Setting | Value |
|---|---|---|
| Game Settings -> Avatar | Avatar type | R15 only |
| Avatar Settings window (File menu or Avatar tab) -> General | Preset | Consistent Gameplay ("sets all avatars to the same height with the same box collider", Roblox docs read 14 Nov 2026). Decision Q15; check V33 |
| Game Settings -> Places | Max players | 2 |
| Game Settings -> Security | Enable Studio Access to API Services | On (for saving in Studio tests) |
| Game Settings -> Monetization | Private servers | On, price Free |
| Workspace | StreamingEnabled | false |
| Workspace | Gravity | 196.2 |
| StarterPlayer | CharacterUseJumpPower / CharacterJumpPower / CharacterWalkSpeed | true / 50 / 16 |
| StarterPlayer | AutoJumpEnabled | false (phones must not jump by themselves; a jump flips the world in Level 4. Verify V25) |
| Lighting, Atmosphere, Bloom, ColorCorrection, MaterialService | fixed properties | the "Set once" table in `design/art-audio.md` 3.1 |
| Players | RespawnTime | 1 |
| Collision groups | `Characters` | does not collide with `Characters` |

### 5.2 Studio Explorer tree

```
Workspace
  Levels (Folder)
    Level1 (Folder)  attributes: LevelIndex=1, Title="First Light", KillY=-50
    Level2 (Folder)  ... Level5 (Folder)
  Echoes (Folder)            -- server puts the echo here
  Boards (Folder)            -- SoloBoard and DuoBoard parts with a SurfaceGui each
  SpawnLocation              -- at Level1 Checkpoint Order 0, Neutral = true
Lighting
  Atmosphere, Bloom (BloomEffect), ColorCorrection (ColorCorrectionEffect)
ReplicatedStorage
  Shared (ModuleScript)
  Remotes (Folder)
    RequestSwitch, SwitchDenied, Callout, RequestReset, RequestLevel,
    RequestHint, Equip, Mischief, Notify   (all RemoteEvent)
  Skies (Folder): DaySky (Sky), NightSky (Sky)
  Cosmetics (Folder): trail and flash templates, named by cosmetic id
ServerScriptService
  GameServer (Script)
  Data (ModuleScript)
  Shop (ModuleScript)
SoundService
  MusicDay, MusicNight, SfxSwitchDay, SfxSwitchNight, SfxDenied,
  SfxTick, SfxCheckpoint, SfxPlate, SfxCallout, SfxShard, SfxLevelDone (Sound)
StarterPlayer
  StarterPlayerScripts
    WorldClient (LocalScript)
StarterGui
  HUD (ScreenGui, ResetOnSpawn=false, IgnoreGuiInset=true)
    HUDClient (LocalScript)
    Flash (Frame), Fade (Frame), Denied (TextLabel), Toast (TextLabel),
    Timer (TextLabel), WorldBadge (ImageLabel), ControlNote (TextLabel),
    CalloutSwitch (TextButton), CalloutWait (TextButton), CalloutBanner (TextLabel),
    ResetButton (TextButton), HintButton (TextButton), MenuButton (TextButton),
    HintNow (BindableEvent: HUDClient fires it, WorldClient listens and calls showHint),
    Menu (Frame): TabLevels, TabShop, TabWardrobe (TextButtons),
                  Levels (Frame with Level1..Level5 TextButtons), SkipButton,
                  Shop (Frame with one TextButton per pass, named by pass key),
                  Wardrobe (Frame with Flash, Outline, Trail, Lantern rows), CloseButton
    Finish (Frame): TimeLabel, RankLabel, AgainButton
```

### 5.3 Scripts (6)

| # | Disk path | Explorer location | Type | Runs on |
|---|---|---|---|---|
| 1 | `src/shared/Shared.luau` | ReplicatedStorage.Shared | ModuleScript | both |
| 2 | `src/server/GameServer.server.luau` | ServerScriptService.GameServer | Script | server |
| 3 | `src/server/Data.luau` | ServerScriptService.Data | ModuleScript | server |
| 4 | `src/server/Shop.luau` | ServerScriptService.Shop | ModuleScript | server |
| 5 | `src/client/WorldClient.client.luau` | StarterPlayer.StarterPlayerScripts.WorldClient | LocalScript | client |
| 6 | `src/client/HUDClient.client.luau` | StarterGui.HUD.HUDClient | LocalScript | client |

To install: create the object in Studio at the Explorer location with the exact name and type, open it, select all, paste the file's contents.

#### 1. Shared (ModuleScript)

| Function | Input -> output example |
|---|---|
| `Shared.C` (table) | `Shared.C.SwitchCooldown` -> `0.5`; `Shared.C.Products.SkipLevel` -> product id number |
| `Shared.partWorld(inst: Instance): "Day" \| "Night" \| "Both"` | part tagged `DayOnly` -> `"Day"`; untagged part in Model tagged `NightOnly` -> `"Night"`; untagged part in untagged folder -> `"Both"`. Stops looking at `Workspace.Levels`. |
| `Shared.visibleIn(inst: Instance, world: string): boolean` | (`DayOnly` part, `"Night"`) -> `false`; (`DayOnly` part, `"Day"`) -> `true`; (untagged, `"Night"`) -> `true` |
| `Shared.other(world: string): string` | `"Day"` -> `"Night"`; `"Night"` -> `"Day"` |
| `Shared.rememberPart(part: BasePart)` | stores `part.CanCollide` the first time it is called for that part; later calls do nothing |
| `Shared.isSolid(part: BasePart): boolean` | remembered value if any, else `part.CanCollide` |
| `Shared.wouldBlock(rootCFrame: CFrame, world: string): boolean` | root at (0,3,0), a `NightOnly` CanCollide part 4×10×4 at (0,3,0): (cf, `"Night"`) -> `true`, (cf, `"Day"`) -> `false`. Nothing nearby -> `false`. Uses `workspace:GetPartBoundsInBox` with `BlockBoxSize`, including only descendants of `Workspace.Levels`, then keeps parts where `visibleIn(part, world) and isSolid(part)`. |
| `Shared.flipPhase(t: number): string` | `0` -> `"Day"`; `5.99` -> `"Day"`; `6.1` -> `"Night"`; `12` -> `"Day"` |
| `Shared.secondsToFlip(t: number): number` | `5.5` -> `0.5`; `6` -> `6` |
| `Shared.formatTime(ms: number): string` | `83456` -> `"1:23.45"`; `5000` -> `"0:05.00"`; `3725999` -> `"62:05.99"` |
| `Shared.shardCosmetics(count: number): {string}` | `0` -> `{}`; `2` -> `{"OutlineRose"}`; `4` -> `{"OutlineRose","FlashStarburst"}`; `5` -> adds `"LanternMoonglass"` |
| `Shared.Hints` (table) | hint text copied word for word from section 9 of each level document: `Shared.Hints[level][order]` is either one string (both modes) or `{Solo = "...", Duo = "..."}`. A row that covers several Orders (for example "7, 8") is entered once per Order |
| `Shared.hintText(level: number, order: number, mode: string): string` | `(1, 0, "Solo")` -> `"Press E. Night jumps go higher. Climb the big stone step."`; `(4, 1, "Duo")` -> `"Pick different lanes. Jump, then press E at take-off."`; `(4, 1, "Solo")` -> `"Jump toward the lamp whose colour is NOT the stone you stand on."`; no entry (for example `(1, 9, "Solo")`) -> `"Look closely at the other world."` |
| `Shared.selfTest()` | runs `assert` on every example above for the pure functions (all except `wouldBlock`); GameServer calls it at start. Prints `"[Shared] self-test ok"`. |

#### 2. GameServer (Script)

| Function | Input -> output example |
|---|---|
| `setWorld(player, world: string)` | (A, `"Night"`) -> `A:GetAttribute("World") == "Night"`; same world again -> no change |
| `trySwitch(player, cause: "Key"\|"Jump", groundCF: CFrame?, groundWorld: string?): (boolean, string?)` | solo, Day, not holding, cooldown passed -> `(true)`, world Night, echo made; holding lantern with cause `"Key"` -> `(false, "Lantern")`; 0.2 s after last switch with cause `"Key"` -> `(false, "Cooldown")`; in AutoFlip zone -> `(false, "Auto")`; in NoSwitch zone -> `(false, "NoSwitch")`; paired Linked -> calls `linkedSwap` |
| `linkedSwap(a, b): (boolean, string?)` | both clear -> `(true)`, both worlds flipped; `wouldBlock` true for b -> `(false, "Blocked")`, both get `SwitchDenied` |
| `makeEcho(player, cf: CFrame, world: string): Model` | returns model in `Workspace.Echoes` with attributes `World=world`, `OwnerUserId=player.UserId` |
| `clearEcho()` | removes the echo if any; no echo -> does nothing |
| `updateMode()` | 1 player -> `Mode="Solo"`; 2 -> `"Duo"` and `clearEcho()` |
| `zoneModeAt(pos: Vector3): string?` | inside a `Zone` with `SwitchMode="Linked"` -> `"Linked"`; outside all zones -> `nil` |
| `tickZones()` (5 per second) | sets each player's `SwitchMode` attribute to `"Normal"`, `"Linked"`, `"JumpFlip"`, `"AutoFlip"` or `"NoSwitch"`; handles pairing and auto-flip retries |
| `tickAutoFlip()` (every Heartbeat) | when `Shared.flipPhase(now)` changes -> every player in an AutoFlip zone set to the phase world unless blocked |
| `isOnPlate(rootPos: Vector3, plate: BasePart): boolean` | root at plate centre + (0, 3, 0) -> `true`; + (0, 7, 0) -> `false`; 0.5 studs outside the plate's edge -> `true` (`PlateMargin`); 4 studs outside the plate's edge -> `false` |
| `platePressed(plate): boolean` | a player whose world sees the plate, or the echo in a matching world, is on it -> `true` |
| `signalOn(name: string): boolean` | both plates with `Signal="L1_Exit"` pressed -> `true`; one pressed -> `false`; once on and any Mover with that Signal has `Latch=true` -> stays `true` until `resetLevel` |
| `tickPlates()` (10 per second) | updates each plate's attribute `Pressed` and Material (Neon when pressed, original when not), then moves Movers |
| `setMover(mover, on: boolean)` | on -> tweens pivot to start + `MoveOffset`, rotated `TurnDegrees` about the Y axis through the mover's own pivot (a Part's centre, a Model's PrimaryPart), over `MoveTime`; off -> back to start. Only the CFrame changes, never Transparency or CanCollide, so a world-tagged mover stays hidden for players in the other world |
| `startSweepers(levelFolder)` | returns the level's `Sweeper` models; the server's Heartbeat loop swings the ones in the level being played about the vertical (Y) axis through their PrimaryPart: angle = `sweepAngle(SweepDegrees, SweepTime, t)` = (`SweepDegrees`/2) × sin(2π × t / `SweepTime`), t = server time, so sweepers with the same `SweepTime` swing in step. `sweepAngle(120, 8, 0)` -> 0; `sweepAngle(120, 8, 2)` -> 60; `sweepAngle(120, 8, 6)` -> -60. A Sweeper that is not a Model with a PrimaryPart -> builder error, skipped |
| `inHazard(rootPos, hazard): boolean`, `tickHazards()` | 10 times a second every player's position is tested against every `Hazard` part of the level being played (body taken as 2 wide, 6 tall); a hit calls `onHazard`, which still checks the world and the 1 s debounce. For a 2 x 2 x 10 beam at the origin: (0, 0, 4) -> `true`; (2.5, 0, 0) -> `false`; (0, 4.5, 0) -> `false` (jumped over); (0, 0, 6.5) -> `false`. This is on top of the `Touched` events, which miss a player who stands still while a beam swings into them, or who switches worlds while standing inside a hazard of the world they enter |
| `onHazard(hit: BasePart, hazard: BasePart)` | player in a world that sees the hazard, not within debounce -> `respawn(player)`; `hit` not part of a player character (a Mover, the lantern, an echo) -> nothing; otherwise nothing |
| `respawn(player)` | moves to checkpoint + (0, 3, 0), velocity zero, `setWorld(StartWorld)`, fires `Notify("Respawn")`, lantern rule, echo rule |
| `onCheckpoint(player, cp)` | `Order` 3 when current is 2 -> current 3, `Notify("Checkpoint", {order=3})`; `Order` 1 when current is 3 -> nothing; part tagged `Pedestal` -> ignored here |
| `takeLantern(player, pedestal): boolean` / `placeLantern(player, pedestal): boolean` | take when lantern on that pedestal and nobody holding -> welded to RightHand, `HoldingLantern=true`, `true`; no RightHand, dead, or someone already holds it -> `false`; place by holder on `LastPedestal` or an empty pedestal with a higher Order -> lantern on top, `LastPedestal` = it, every player's checkpoint raised to its Order (`setCheckpoint`), `true`; place on a lower-Order pedestal -> refused, nothing changes, `false`. Both are called from the pedestal's ProximityPrompt, which the server ignores from a player more than `PromptRange` + 5 studs away or for a pedestal outside the level being played |
| `refreshPrompts(level)` | lantern on P2, nobody holding -> P2 shows "Take lantern", every other pedestal shows nothing; lantern taken from P2 (`LastPedestal` = P2) -> P1 shows nothing, P2 and every later pedestal show "Place lantern". A prompt looks the same to every player, so the holder's partner sees "Place lantern" too (pressing it does nothing) |
| `dropLantern(player)` | player is the holder -> `resetLantern()`, toast "The lantern returned to its pedestal"; anyone else -> nothing. Called by `respawn` (hazard, KillY, Reset) and when the holder's character dies |
| `resetLantern()` | lantern moved to `LastPedestal`, `HoldingLantern=false` on everyone |
| `onExit(player, exit)` | exit is in the level being played, world matches and (not `NeedsLantern` or player holds lantern) -> `completeLevel()`; world matches, `NeedsLantern`, no lantern -> toast "Bring the lantern" (at most one per 3 s per player); world does not match, or the exit belongs to another level -> nothing |
| `completeLevel()` | runs once per level however many times the exit is touched: `Notify("LevelComplete", {level})` to all, `Data.unlockLevel` for all, `Notify("Respawn")` (the fade) to all at 2.2 s, `goToLevel(level + 1, "Exit")` at 2.5 s; on Level 5 -> `finishRun()` |
| `goToLevel(n: number, reason: "Start"\|"Exit"\|"Select"\|"Skip"): boolean` | sets `Level=n` and `LevelStart`, `resetLevel(n)`, everyone to Order 0 in its `StartWorld`, echo cleared, free hints restored (`FreeHints=1`), returns `true`; `"Start"` or `"Select"` with n=1 starts the run (`RunStart` = now, `RunRanked=true`); any other reason except `"Exit"` -> `RunRanked=false`; no folder with `LevelIndex=n` -> warning, nothing changes, `false` |
| `resetLevel(n)` | all Movers to start, latches off, lantern on the lowest-Order pedestal, `LastPedestal` = that pedestal |
| `finishRun()` | ms = now − `RunStart`; if `RunRanked` -> `Data.submitTime`; every player `setWorld(player, "Day")`; `Notify("RunFinished", {ms, ranked, mode})` |
| `onShard(player, shard)` | world matches, not already owned -> `Data.addShard`, player attribute `Shards` updated, `Notify("Shard")` |
| `refreshBoards()` (every 60 s) | writes the top 10 of each board into the SurfaceGuis in `Workspace.Boards` |
| `skipLevel(player): boolean` | (called by Shop) Levels 1–4 -> `RunRanked=false`, toast "Moving to Level N" to all, after 3 s `goToLevel(n+1, "Skip")`, `true`; Level 5 -> `finishRun()` shown as "Skipped", `true` |
| `grantHint(player)` | sets the player's hint end time to now + 10 s and `Notify(player, "Hint", {seconds=10, text=Shared.hintText(Level, CheckpointOrder, Mode)})`. Example: Level 1, Order 2, solo -> text "Jump from the last petal and press E in the air." |

#### 3. Data (ModuleScript)

| Function | Input -> output example |
|---|---|
| `Data.load(player): table` | new player -> default shape (5.7); DataStore error -> default shape with `_failed=true`, which is never saved (so a failed load cannot wipe progress) |
| `Data.get(player): table` | after load -> the same table |
| `Data.save(player): boolean` | `_failed` -> `false` and skips; otherwise `true` on success |
| `Data.unlockLevel(player, n)` | `levelReached` 2, n=3 -> 3; n=1 -> stays 2 |
| `Data.addShard(player, id: string): boolean` | `"L2"` new -> `true`; again -> `false` |
| `Data.submitTime(kind: "Solo"\|"Duo", key: string, ms: number): boolean` | best 90000, new 85000 -> `true`, stored 85000; new 95000 -> `false` |
| `Data.top(kind, n): {{key: string, ms: number}}` | ascending by ms, at most n |
| `Data.release(player)` | saves and forgets the player |

Stores: DataStore `PlayerData_v1` key `"u_" .. userId`; OrderedDataStores `SoloTimes_v2` (key `tostring(userId)`) and `DuoTimes_v2` (M56; `_v1` holds the 7-level times) (key `smallerId .. "_" .. largerId`), values whole milliseconds. Saves on leave, every 120 s, and in `game:BindToClose`.

#### 4. Shop (ModuleScript)

| Function | Input -> output example |
|---|---|
| `Shop.init(handlers: {skipLevel: (Player) -> boolean, grantHint: (Player) -> ()})` | sets `MarketplaceService.ProcessReceipt` |
| `processReceipt(info): Enum.ProductPurchaseDecision` | Skip product, buyer in game, `skipLevel` returns true -> `PurchaseGranted`; buyer not in the server -> `NotProcessedYet` |
| `Shop.owns(player, passKey: string): boolean` | cached on join with `UserOwnsGamePassAsync`, updated by `PromptGamePassPurchaseFinished`; `"Trails"` owned -> `true` |
| `Shop.canEquip(player, slot, id): boolean` | `("Trail","TrailSunribbon")` without pass -> `false`; `("Outline","OutlineRose")` with 2 shards -> `true`; any `"Default"` -> `true` |

#### 5. WorldClient (LocalScript)

| Function | Input -> output example |
|---|---|
| `applyWorld(world: string, animate: boolean)` | `"Night"` -> Day-only parts hidden, Night-only shown, `workspace.Gravity=98.1`, lighting tweened, music crossfaded, outlines refreshed; same world again -> nothing |
| `setVisible(inst, on: boolean)` | (`DayOnly` bridge, false) -> Transparency 1, CanCollide false, CanTouch false, CanQuery unchanged (2.1), its decals, lights, guis and prompts off; (bridge, true) -> original values back |
| `requestSwitch(cause: "Key"\|"Jump")` | cause `"Jump"` is sent once per take-off (the Humanoid entering Jumping while `SwitchMode="JumpFlip"`); allowed locally -> `applyWorld` at once, fires `RequestSwitch`; `HoldingLantern` and cause `"Key"` -> `showDenied("Holding the lantern")`, no request; `SwitchMode="AutoFlip"` -> `showDenied("The clock decides")`; `"JumpFlip"` and cause `"Key"` -> `showDenied("Jump to switch")`; blocked -> `showDenied("Can't switch here")` |
| `onWorldAttr()` | server sets `World` -> `applyWorld(World, true)` (no-op if already applied) |
| `onDenied(reason, world)` | `applyWorld(world, false)` then `showDenied` |
| `trackGround()` (every frame) | FloorMaterial not Air -> `lastGroundCFrame`, `lastGroundWorld` updated |
| `refreshOutlines()` | each other player: other world -> LocalTransparencyModifier 0.75 + Highlight; same world -> 0 and no Highlight |
| `playSwitchFx(world)` / `showDenied(text)` | flash, chime, camera pulse / red flash, thunk, text for 1 s |
| `showHint(seconds)` | other-world parts at Transparency 0.7, not solid, for `seconds`, then back |
| `spinClocks()` (every frame) | each `FlipClock` model (hand and counterweight only; the dial is a separate untagged model) is turned with `PivotTo` about its PrimaryPart's own Z axis (the dial's normal), from its built pose, by angle `(t % 12) / 12 × 360°` clockwise as seen from the dial's front, t = `workspace:GetServerTimeNow()`. t = 3 -> 90° (hand pointing right); t = 6 -> 180°. While `Shared.secondsToFlip(t) <= 1` the hand parts are Neon, otherwise their built material. When `secondsToFlip` crosses 1.0 and the local player's `SwitchMode` is `"AutoFlip"`, plays `SfxTick` once. Verify the turning direction, V27 |
| `playSunrise()` | on `Notify("RunFinished")`: sets `Lighting.ClockTime` to 5.5 and tweens it to 14.5 over 4 s, so the built-in sun rises (the server has already set everyone to Day) |
| music start | on the first spawn, the active track's volume rises 0 -> 0.5 over 1.5 s |

#### 6. HUDClient (LocalScript)

| Function | Input -> output example |
|---|---|
| `onNotify(kind, data)` | `"Toast",{text="Hi"}` -> Toast shows "Hi" for 3 s; `"Respawn"` -> fade; `"LevelComplete"` -> banner; `"RunFinished",{ms=83456,ranked=true}` -> Finish shows "1:23.45" and "Ranked"; `"Hint",{seconds=10,text="Jump from the last petal..."}` -> calls WorldClient through a BindableEvent `HUD.HintNow` with `seconds`, and Toast shows `text` for `seconds` |
| `updateTimer()` | `RunStart` attribute 100, server time 183.456 -> "1:23.45" |
| `callout(kind)` | fires `Callout` unless within 1.5 s |
| `openMenu()` | shows Levels (buttons above `levelReached` greyed), Shop, Wardrobe; SkipButton visible only if `LevelStart` was more than 180 s ago |
| `onHintButton()` | fires `RequestHint` (server decides free or prompts purchase). Button text from the player's `FreeHints`: 1 -> "Hint"; 0 -> "Hint R$10" |
| `introFade()` | on the first spawn: `Fade` from opaque to clear over 1.5 s, then `Toast` "Dusk & Dawn" for 3 s |
| `showControlNote()` | for 20 s after each `LevelStart`, `ControlNote` shows, by last input type: keyboard `"E: switch worlds   F: lantern"`; gamepad `"Y = E: switch worlds   X = F: lantern"`; touch `"Switch button = E   Tap a pedestal = F"`. NPC and hint text say "E" and "F" everywhere |
| `onSwitchMode()` | player attribute `SwitchMode` changes to `"JumpFlip"` -> toast "Jump to switch"; `"Linked"` -> toast "Linked! Either of you swaps both"; `"AutoFlip"` -> toast "The clock decides"; `"Normal"` -> nothing |
| keys | Menu `M` / `DPadUp`; Hint `H` / `DPadDown`; Reset `Backspace` / `ButtonR1` (verify V12) |

### 5.4 RemoteEvents (ReplicatedStorage.Remotes)

| Name | Direction | Payload | Server validation |
|---|---|---|---|
| `RequestSwitch` | client -> server | `cause: "Key"\|"Jump", groundCF: CFrame?, groundWorld: "Day"\|"Night"?` | types checked; cooldown; lantern; zone mode; groundCF within 40 studs |
| `SwitchDenied` | server -> client | `reason: "Cooldown"\|"Lantern"\|"Auto"\|"NoSwitch"\|"Blocked"\|"JumpOnly", world: string` | |
| `Callout` | both | client -> server: `kind: "Switch"\|"Wait"`; server -> all: `userId: number, kind` | 1.5 s cooldown; kind must be one of the two |
| `RequestReset` | client -> server | none | 2 s cooldown |
| `RequestLevel` | client -> server | `levelIndex: number` | integer 1..5 and <= highest `levelReached` present |
| `RequestHint` | client -> server | none | that player's hint still showing -> ignored (no free use, no purchase window); free hint left -> `FreeHints=0`, `grantHint`; else `PromptProductPurchase(Hint)` |
| `Equip` | client -> server | `slot: "Flash"\|"Outline"\|"Trail"\|"Lantern", id: string` | `Shop.canEquip` |
| `Mischief` | client -> server | `id: string, option: string?` | handled by `GameServer.doMischief(player, id, option): (boolean, string?)`. Examples: friends, 2 tokens, `"RainCloud"` -> `(true)`, tokens 1, `Notify("Prank", ...)` to all; 5 s after a prank -> `(false, "Cooldown")`; partner's pranks off, or not friends and partner has not allowed anyone -> `(false, "Off")`; solo with a prank id -> `(false, "NoPartner")`; 0 tokens -> `(false, "NoTokens")`; unknown id or a `BackSign` option outside the 6 texts -> `(false, "Bad")`. Tokens are only spent on `(true)` |
| `Notify` | server -> client | `kind: string, data: table` | kinds: `Prank {targetUserId, fromUserId, id, option, seconds}` (clients draw the effect; `BigHead` and `OutfitSwap` are applied by the server), `Toast {text}`, `Hint {seconds, text}`, `Respawn {}`, `Checkpoint {order}`, `LevelComplete {level}`, `RunFinished {ms, ranked, mode}`, `Shard {id}`, `PvpQueue {state, rating?, rival?, rivalRating?}` and `PvpResult {outcome, reason, ms?, rivalMs?, rating, change, text}` (M43) |
| `PvpCancel` | client -> server | none | ignored unless the player is in the Random queue (M43) |

Skip is bought by the client calling `MarketplaceService:PromptProductPurchase(player, C.Products.SkipLevel)` directly from the menu; the grant happens only in `ProcessReceipt`.

Server-set attributes clients read:
- Player: `World` (`"Day"`/`"Night"`), `SwitchMode` (`"Normal"`/`"Linked"`/`"JumpFlip"`/`"AutoFlip"`/`"NoSwitch"`), `HoldingLantern` (bool), `CheckpointOrder` (number), `FreeHints` (0 or 1, set to 1 by `goToLevel` and on join), `Shards` (text like `"L1,L3"`), `LevelReached` (number), `EqFlash`, `EqOutline`, `EqTrail`, `EqLantern` (text).
- ReplicatedStorage: `Mode` (`"Solo"`/`"Duo"`), `Level` (1–5), `LevelStart` (server time), `RunStart` (server time), `RunRanked` (bool).

### 5.5 Builder vocabulary: tags

| Tag | Put it on | Meaning | Example |
|---|---|---|---|
| `DayOnly` | Part or Model | exists only in Day | sunflower petal platform |
| `NightOnly` | Part or Model | exists only in Night | broken-bridge plank only at Night |
| `Plate` | Part (6×1×6) | pressed while a body in a matching world stands on it | sundial plate, `Signal="L2_Bridge"` |
| `Mover` | Part or Model (anchored) | moves to an offset while its Signal is on. May also carry `DayOnly` or `NightOnly` (a bridge that exists in one world) | gate, `MoveOffset=(0,-12,0)` |
| `Sweeper` | Model with PrimaryPart | swings back and forth around its PrimaryPart. Other tags (`Hazard`, `DayOnly`) may go on a part inside it; a part's own tag counts first (2.1) | stone sentry beam |
| `Hazard` | Part | sends the player to their checkpoint | thorn pit (`NightOnly`), light beam (`DayOnly`) |
| `Checkpoint` | Part (8×1×8) | saves position | Order 2 pad |
| `Pedestal` | Part (4×4×4), never world-tagged | lantern hand-off point and lantern-level checkpoint | Order 4 pedestal |
| `Lantern` | Model, one per lantern level | the lantern | Level 3 lantern |
| `Exit` | Part | ends the level when touched | glowing doorway |
| `StarShard` | Part or Model | hidden collectible | behind a tricky switch |
| `Zone` | invisible Part, CanCollide false, Transparency 1 | sets switching rules inside its box | Level 4 seesaw area |
| `FlipClock` | Model with PrimaryPart (the hand pivot) | spun by the client to show the auto-flip phase | Level 5 giant clock |
| `PortalWall` | Part (block) | portals stick to its near-vertical faces (2.14); may be world-tagged | 8-wide brass lens wall |
| `Cube` | Part (3×3×3), `DayOnly` or `NightOnly` required | carried with F, presses plates of its world, goes through portals (2.14) | Night crate |
| `LaserEmitter` | Part, `DayOnly` or `NightOnly` required | shoots a beam out of its front (LookVector) in its world (2.14) | Night lamp |
| `LaserReceiver` | Part, `DayOnly` or `NightOnly` required, with `Signal` | counts as a pressed plate of its Signal while lit (2.14) | Day sun-crystal |

Untagged parts are plain scenery in Both worlds. A beginner builds a level using only these tags and the attributes below. NPCs and signs are scenery too: a Model (tagged `DayOnly`, `NightOnly` or untagged) holding a BillboardGui (`MaxDistance` 20) or SurfaceGui with fixed text and no script; every part `CanCollide = false`. Decor and marker lamps are `CanCollide = false` and `CanQuery = false`, so they never block a switch.

### 5.6 Builder vocabulary: attributes

| Attribute | On | Type | Allowed values / default | Example |
|---|---|---|---|---|
| `LevelIndex` | Level folder | number | 1–7, required (7 since M18) | `3` |
| `Title` | Level folder | string | required | `"The Relay"` |
| `KillY` | Level folder | number | required, 40 below the lowest part top (3.4) | `-50` |
| `Signal` | Plate, LaserReceiver, Mover | string | required; unique per puzzle, prefix with level, `L<n>_<Name>` | `"L1_Exit"` |
| `MoveOffset` | Mover | Vector3 | world studs, default (0,0,0) | `0, -12, 0` |
| `TurnDegrees` | Mover | number | about the Y axis, default 0 | `90` |
| `MoveTime` | Mover | number | seconds, default 1 | `1.5` |
| `Latch` | Mover | boolean | default false; once on, stays on until the level resets; only for opening paths | `true` |
| `SweepDegrees` | Sweeper | number | total arc, default 90 | `120` |
| `SweepTime` | Sweeper | number | seconds per full back-and-forth, default 4 | `6` |
| `Order` | Checkpoint, Pedestal | number | integer, unique in level, 0 = level start | `2` |
| `StartWorld` | Checkpoint, Pedestal | string | `"Day"` or `"Night"`, default `"Day"` | `"Night"` |
| `AnyOrder` | Checkpoint | boolean | default false; open-island site pads (2.16) save even when their Order is lower | `true` |
| `NeedsLantern` | Exit | boolean | default false | `true` |
| `ShardId` | StarShard | string | `"L1"`..`"L7"` (the tower's is `"L7"` since M18) | `"L2"` |
| `SwitchMode` | Zone | string | `"Linked"`, `"AutoFlip"`, `"NoSwitch"` | `"Linked"` |
| `Lit` | LaserReceiver | boolean | set by the server (`Portals.tickLasers`), never by a builder | `true` |

Builder errors the server prints at start (and then ignores the part): a `Plate` or `Mover` without `Signal`; a `Signal` used by Movers but no Plate (or the reverse); two Checkpoints with the same `Order` in a level; a world-tagged `Pedestal`; a level folder missing `KillY`. Check: a deliberately broken test part produces exactly one such warning.

### 5.7 Saved player data (DataStore `PlayerData_v1`)

```
{
  v = 1,                                -- data version
  levelReached = 1,                     -- highest level unlocked, 1..5
  shards = { L1 = true, L3 = true },    -- only collected ids are present
  bestSoloMs = 0,                       -- 0 means none yet
  bestDuoMs = 0,
  equipped = { Flash = "Default", Outline = "Default", Trail = "None", Lantern = "Default" },
  tokens = 3,                           -- Mischief Tokens (2.13); a new player starts with 3
  tipTotal = 0,                         -- Robux tipped in total, for the Lamplighters board
  pvpRating = 1000, pvpWins = 0, pvpLosses = 0, -- M43: Random races only
  pranksOn = true,                      -- the "Pranks" switch
  pranksFromAnyone = false,             -- false: only Roblox friends can prank you
  purchases = {},                       -- last 50 PurchaseIds already granted, so a token or tip is never granted twice
}
```

Not saved on purpose: free hints (one per level per visit), the current checkpoint, the current level, cosmetics unlocked by shards (computed by `Shared.shardCosmetics` from the shard count), game passes (Roblox remembers ownership).

Check: join, collect shard L1, leave, rejoin -> `Shards` attribute is `"L1"` and the L1 shard is invisible to you.

### 5.8 Run timer and leaderboards

- A run starts when the team goes to Level 1 by `"Start"` (new server) or Level Select Level 1. `RunStart` = server time, `RunRanked = true`, run mode = current `Mode`.
- `RunRanked` becomes false if: a Skip is bought, Level Select picks a level other than 1, or `Mode` changes during the run.
- The run ends at the Level 5 exit. Ranked solo times go to `SoloTimes_v1`, ranked duo times to `DuoTimes_v1`. Unranked runs still show the time with the label "Unranked".
- M43: PvP has its own board, `PvpBoard`: the 10 highest ratings in `PvpRatings_v1`. A race never touches the time boards.

Check: a run with a Skip shows "Unranked" and does not change `Data.top("Solo", 10)`.

### 5.9 Products (ids in `Shared.C.Products` and `Shared.C.Passes`, filled in after creating them on the Creator Dashboard)

| Key | Kind | Price (Robux) | Effect |
|---|---|---|---|
| `SkipLevel` | developer product | 35 | team goes to the next level; run unranked |
| `Hint` | developer product | 10 | 10 s view of the other world; first hint per level free |
| `Pack80` / `Pack400` / `Pack800` / `Pack1700` / `Pack4500` | developer products | 80 / 400 / 800 / 1700 / 4500 | 240 / 1300 / 2700 / 6000 / 16800 Dawn Gems; the first buy of each pack gives double (M51). Gems buy gun skins, Portal Crate pulls, rentals and VIP; they replace the M30 `GunCrate` product and per-skin passes, the M34 `VIP30` and the M35 `RentLegendary` / `RentMythic` products, which are not made |
| `FlashPack` | game pass | 99 | extra switch flash styles |
| `OutlineTints` | game pass | 50 | inner tint colour inside your Highlight (FillTransparency 0.8). The outline itself stays gold/blue because it tells players which world you are in |
| `Trails` | game pass | 79 | movement trails |
| `LanternSkins` | game pass | 129 | look of the lantern while you hold it |
| Shard rewards | free | 2 shards: `OutlineRose`; 4: `FlashStarburst`; 5: `LanternMoonglass` | |
| `Tokens5` / `Tokens15` / `Tokens40` | developer products | 25 / 59 / 129 | 5, 15 or 40 Mischief Tokens, spent on pranks and party effects (2.13) |
| `Tip10` / `Tip50` / `Tip100` | developer products | 10 / 50 / 100 | "Light a lamp for the maker": fireworks, a thank-you toast, and your name on the Lamplighters board (top 10 by total, `Workspace.Boards.Lamplighters`, OrderedDataStore `Tips_v1`). Gives nothing else |
| `SwitchSounds` | game pass | 79 | your switch chime becomes Meow, Boing, Quack or Honk, and your partner hears it at half volume. A partner with "Pranks" off hears the normal chime |
| `CalloutPack` | game pass | 59 | 6 more callouts on the callout buttons: "Oops!", "My bad!", "Nice!", "Follow me!", "Hurry!", "LOL" |
| `EchoSkins` | game pass | 99 | look of your solo echo: Gold Statue, Hologram, Bedsheet Ghost, Crowned |
| `Companion` | game pass | 149 | a Sun Sprite or Moon Moth that follows you and changes colour when you switch; your partner sees it. `CanCollide`, `CanTouch` and `CanQuery` false |

Everything in the rows added for 2.13 is built in milestone M13. Token and tip receipts record their PurchaseId in `purchases` (5.7) before granting.

No purchase prompt ever opens unless the player pressed a button for it that showed the price. That is the only way a purchase window opens mid-level (for example the second `HintButton` press, labelled "Hint R$10"); nothing opens one by itself. The menu Skip button only appears after 180 s in a level.

---

## 6. Level design template

Every level document uses exactly these headings, in this order:

```
# Level N: <Title>
## 1. Summary
   One sentence: the new idea. Location. Target time solo / duo (minutes).
## 2. Teaches
   Bullet list of skills, each with the beat number where it is taught.
## 3. Layout
   Top-down sketch in text (ASCII), with the level origin, compass, and every beat numbered.
## 4. Parts list
   Table: Name | Tags | Attributes | Size | Position (relative to level origin) | World | Notes.
## 5. Signals
   Table: Signal | Plates (with world) | Movers (with world, MoveOffset/TurnDegrees, Latch) | What it opens.
## 6. Beats
   One sub-heading per beat: "### Beat k: <name>", each with
   - Goal
   - Solo solution (step list, says where the echo stands)
   - Duo solution (step list, who is in which world)
   - Numbers used (gaps, heights) checked against PLAN.md section 3.1
   - Reset path (which checkpoint, what is reset, cold-start possible: yes)
   - Check (a test that can fail)
## 7. Checkpoints
   Table: Order | StartWorld | Position | Cold-start solo possible (yes) | Next checkpoint reachable.
## 8. Star Shard
   Location, the tricky switch needed, world, why it is optional.
## 9. NPC hints
   Table: Who (Sunfolk / Moonfolk) | World | Position | Text (max 80 characters).
## 10. Art and audio notes
   Mood, landmark, colours from the PLAN.md palette only, special sounds.
## 11. Edge cases
   Level-specific situations -> results (joins, leaves, lantern, echo).
## 12. Done checks
   Numbered list of checks that can fail, including one full solo run and one full duo run.
```

Rules every level document must follow:
- Gaps and heights use only the safe and impossible numbers in section 3.1.
- Every puzzle has a solo solution with the echo. Level 4 uses jump-flip for solo.
- In lantern levels, any plate the echo must hold for the holder sits in the world the holder is leaving, and the holder must be able to walk from it back to the pedestal over Both floor, then continue in the other world (because the holder must place the lantern to switch). Example: Level 3, `PlateNight_1` (Night) to P4 over `Floor_I4`, continue in Day.
- Every gate, door or wall that a jump must not get around extends far enough that the way around is 20 studs or longer (the Night impossible gap), because a player can steer in the air.
- Hint text for section 9 is keyed by checkpoint Order (and by `Mode` if it differs); it goes into `Shared.Hints` (5.3).
- Signals are prefixed `L<n>_`.

---

## 7. Build milestones (smallest playable first)

Test with Studio's Play button for solo, and Test -> Clients and Servers -> 2 players for duo.

**M1. One key, two tagged parts, one gap.** Files: `src/shared/Shared.luau` (`C`, `partWorld`, `visibleIn`, `other`, `selfTest`), `src/client/WorldClient.client.luau` (`applyWorld`, `setVisible`, E key only, gravity). Place: a start platform, a 10-stud gap, a landing platform; one `DayOnly` part and one `NightOnly` part; the jump ruler from 3.1. No server script yet. The place is built by pasting `src/tools/BuildM1Course.luau` into Studio's Command Bar (it makes `Workspace.Levels.M1Test` and applies the 3.1 jump settings; it is a tool, not one of the 6 game scripts). In Studio, `WorldClient` prints every jump to the Output window as `[Jump] Day -> Night  height H  air T s  distance D  landed +Y`. Those lines read low (3.1, known gaps), so the M1 ruler was measured with Command Bar commands instead. DONE 14 Nov 2026.
Check: in Day the `NightOnly` part is invisible and walk-through; press E and it becomes solid while the `DayOnly` one disappears; the 10-stud gap fails in Day and succeeds in Night; ruler measurements written into section 3.1.

**M2. Server authority, blocking, cooldown, feel.** Files: `GameServer.server.luau` (`setWorld`, `trySwitch`), `Shared.luau` (`rememberPart`, `isSolid`, `wouldBlock`), `WorldClient` (`requestSwitch`, `onDenied`, `playSwitchFx`, `showDenied`, lighting, music), `HUD` Flash and Denied. Remotes `RequestSwitch`, `SwitchDenied`. Two Command Bar tools, not game scripts: `src/tools/SetupPlace.luau` (named `SetupM2.luau` until M3; edit mode; creates the remotes, skies, lighting objects, sounds and HUD) and `src/tools/M2Check.luau` (during Play; runs the checks below and prints `[M2Check] PASS|FAIL|SKIP` lines). `BuildM1Course.luau` gained `SwitchBlockTest`, the `NightOnly` 8x10x8 block for the 2.3 check. Status 15 Nov 2026: installed in `DuskAndDawn.rbxl` and run in Studio (Play, one player). `M2Check` results: cooldown PASS (4 switches from 10 presses in 2 s; the server printed the same count), blocking PASS (5 refusals from 5 presses, `World` stayed "Day"), switch into Night PASS and into Day PASS (21 values each: lighting preset, gravity, sky, clock, music volumes, camera FieldOfView back to 70, Flash back to transparent), fixed lighting and sky values PASS (15 values), music SKIP (no tracks until Q2). No script errors. `Lighting.Technology` cannot be read or set by a script or the Command Bar; it was read from the saved place file instead (`python -I src/tools/read_rbxl.py DuskAndDawn.rbxl` prints `Lighting.Technology: enum value 3 (ShadowMap)`), so it is correct without having been changed. M2 is DONE except the music check. Not covered, still to do by hand: (1) the Properties window was never looked at, the lighting values were read by script and from the file; (2) every switch in the check came from the Studio-only `TestSwitch` hook, so a real E key press, the gamepad Y button and the touch button are untested; (3) the flash and the two chimes were not seen or heard (the flash is over in 0.3 s; the sounds have no SoundId yet); (4) the 2.12 music check. 20 Nov 2026: two real E key presses in Play (sent to Studio by the test agent) gave two switches on the server; the gamepad Y button and the touch button are still untested.
Check: the 2.3 blocking check passes; the 2.2 cooldown check passes; the music check in 2.12 passes; Lighting shows the fixed values from 5.1 and art-audio 3.1 (read them in the Properties window, each matches).

**M3. Checkpoints, hazards, reset, outlines.** Files: `GameServer` (`onHazard`, `respawn`, `onCheckpoint`, KillY), `WorldClient` (`refreshOutlines`), `HUDClient` (Reset, Fade), Remotes `RequestReset`, `Notify`. Also built here: the `Characters` collision group (2.10), `src/client/HUDClient.client.luau` as a new script, and the tool `src/tools/M3Check.luau` (during Play; prints `[M3Check] PASS|FAIL|SKIP` lines; with two players it does the 2.10 outline check first). `SetupPlace.luau` adds `Fade`, `ResetButton` and the two remotes. `BuildM1Course.luau` now makes the test course act as level 1 (`LevelIndex = 1`, `KillY = 60`): the spawn pad is checkpoint Order 0, plus `Checkpoint_1`, `Checkpoint_2` (`StartWorld = "Night"`) and `HazardDay` (`DayOnly` + `Hazard`). When the real Level1 is built (M5) the test course must lose `LevelIndex = 1`.
How a new character reaches the checkpoint: every player gets a hidden SpawnLocation `Workspace.CheckpointSpawn_<UserId>` that the server moves to their checkpoint, and `Player.RespawnLocation` points at it, so Roblox itself spawns them there (first spawn and the Roblox menu's "Reset Character"). Moving the new character from a script failed twice with a real avatar: Roblox's own spawn placement comes after the avatar has loaded and undid the move. Hazard, KillY and Reset respawns move the existing character (anchored for 0.1 s so the fall speed is dropped).
Status 15 Nov 2026: installed in `DuskAndDawn.rbxl`. `M3Check` with one player and the owner's real avatar, final scripts: 0 failed. Hazard in Day PASS (1 respawn from one walk-through, back on checkpoint 0, fade to black and back), facing PASS (V23), checkpoints never go back PASS, Night player through a Day hazard 3 times PASS (0 respawns; the 2.4 check), Reset PASS (2 requests in 0.5 s gave 1 respawn, at checkpoint 2 in its StartWorld), KillY PASS (falling speed right after the move 0.0), Reset Character PASS, Reset button and collision group PASS. `M3Check` with two players (Studio server and 2 clients): 0 failed, outlines PASS (4 outline changes from 4 switches, colours and clothes unchanged; by eye the other avatar was see-through with a yellow outline). `M2Check` re-run: 0 failed, music SKIP. A mouse click on the Reset button printed a `[Respawn]` line. M3 is DONE. Not covered: (1) the two-player run and the `M2Check` re-run used the server script from before the hidden-spawn change (the outline code and the switch code did not change after them); so two players with hidden spawns, and where a joining player first appears, are untested; (2) Backspace and gamepad R1 for Reset were not pressed (key presses cannot be sent to Studio by the test agent; 20 Nov 2026: they can now, and a real Backspace gave one respawn at checkpoint 0; R1 still untested); (3) the Reset Character respawn has no fade yet (M12); (4) the echo and lantern parts of the respawn rules come with M4 and M6.
Check: 2.4, 2.6 and 2.10 checks pass in a 2-player test.

**M4. Plates, signals, movers, echo, mode.** Files: `GameServer` (`tickPlates`, `platePressed`, `signalOn`, `setMover`, `makeEcho`, `clearEcho`, `updateMode`), `WorldClient` (`trackGround`). Also: `Shared.C` echo and plate constants, the tool `src/tools/M4Check.luau` (during Play; prints `[M4Check] PASS|FAIL|SKIP` lines; solo and two-player branches), and M4 parts in `BuildM1Course.luau` (lane z = -18: `PlateDay` + `Gate`, `PlateA` + `PlateB` + `LatchDoor`, and `PlateBroken` with no Signal on purpose, so the server prints exactly one builder error).
Status 15 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED. The code passes the structure check (`python -I src/tools/check_luau.py`), which only counts blocks and brackets; nothing has run in Studio. The saved place still holds the M3 scripts. Known shortcuts: the echo keeps the pose the server saw (not a fixed standing pose); V11 (movers pushing or carrying players) is unverified; the 0.52 s timing in the "two switches in one jump" check is tight.
Studio 16 Nov 2026: installed in `DuskAndDawn.rbxl` (the WRITTEN line above is history). `M4Check` solo: 0 failed after two fixes. (1) Echo look FAIL: the R15 copy kept 14 colliding limbs; `makeEcho` now turns off `EvaluateStateMachine` and sets every part Anchored, CanCollide, CanTouch and CanQuery false before parenting and again 0.2 s after. (2) "Switch in the air leaves the echo on the plate" FAIL: the echo stood 8.28 studs above the plate because `FloorMaterial` lags after take-off; `trackGround` now also ignores the Jumping and Freefall states. Duo (19 Nov 2026, Server & 2 clients): 2/2 (no echo after 6 switches, plate lifts the gate). `M3Check` duo on the same day: 0 failed, outlines 4 changes from 4 switches. Not done: V11.
Check: solo: stand on a Day plate, press E -> echo on plate and gate opens; 2.5 check passes; 2-player: no echo ever appears.

**M5. Level 1 greybox, exit, level flow.** Files: `GameServer` (`onExit`, `completeLevel`, `goToLevel`, `resetLevel`), `HUDClient` (`onNotify`, Toast), build `Workspace.Levels.Level1` from `design/levels/level-1-first-light.md`. Also built here: `GameServer` reads every level folder once at start (`readLevel`: KillY, checkpoints, signals, per level, so two levels may use the same Signal name) and `goToLevel` picks the one being played; `Shared.C.LevelCompleteDelay` and `ToastSeconds`; `SetupPlace.luau` adds `HUD.Toast`; the tool `src/tools/BuildLevels.luau` (edit mode; named `BuildLevel1.luau` until M6; builds the 44 parts of the level document's section 4, puts `Workspace.SpawnLocation` on `CP0_Pad`, switches other spawns off, removes `Workspace.Baseplate`, and builds a stand-in for the next level that is not built yet (a floor and `CP0_Pad`, attribute `StandIn = true`)); the tool `src/tools/M5Check.luau` (during Play; prints `[M5Check] PASS|FAIL|SKIP` lines). The "level complete" banner is the Toast, showing "Level N complete!" for 2.5 s; a new checkpoint shows the toast "Checkpoint".
The test course is now level 0 (`LevelIndex = 0`), 600 studs north of the levels (origin (0, 100, -600)), and its spawn pad is switched off as a spawn. In Studio only, `GameServer` creates the remote `Remotes.TestGoToLevel` (`FireServer(n)` -> `goToLevel(n, "Select")`); `M2Check`, `M3Check` and `M4Check` use it to move to level 0 before they start.
Status 15 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check only, as M4). Order for the Studio session: `SetupPlace`, `BuildM1Course`, `BuildLevels`, install the four scripts, then `M4Check` to `M8Check` (and the later ones as they are written), re-runs of `M3Check` and `M2Check`, two-player runs, and the levels played by hand. Not built in M5: the NPCs and their speech bubbles (level document section 9; `WorldClient` does not yet hide a gui inside a hidden part), the Star Shard pickup (the part exists, nothing collects it), the sounds `SfxCheckpoint`, `SfxPlate`, `SfxLevelDone`, the E5 and E7 toasts and the E5 joiner placement, `Data.unlockLevel` (M10) and `finishRun` (M9). With no next level, `completeLevel` warns and the exit goes quiet.
Studio 16 Nov 2026: `M5Check` solo 8/8. Running `BuildLevels` with the old test course still at `LevelIndex` 1 gave "two level folders with LevelIndex 1"; re-running `BuildM1Course` (sets 0) fixed it. The only builder error left is the deliberate "M1Test.PlateBroken has no Signal". Duo (19 Nov 2026): 0 failed, both players on Level 2 after 2.74 s (2 echo checks SKIP, as designed). Not done: Level 1 played by hand.
Check: Level 1 finished solo and duo; on exit both players arrive at Level 2 Order 0 within 3 s.

**M6. Sweepers, Level 2.** Files: `GameServer` (`startSweepers`), Level2 folder. Also built here: `GameServer` `sweepAngle`, `inHazard` and `tickHazards` (hazards tested by position as well as by touch, for every level, not only for beams); `src/tools/BuildLevels.luau` now builds `Level2` from `design/levels/level-2-sleeping-sentries.md` section 4 (49 children: 39 parts, 5 walk-through statues `Sentry_S1` to `Sentry_S5`, 5 `Sweeper_S1` to `Sweeper_S5` models with `Pivot` and `Beam`) and a stand-in `Level3` at X = 1200; the tool `src/tools/M6Check.luau` (during Play; prints `[M6Check] PASS|FAIL` lines: sweep angle against the formula, Day beam on a player standing still, Night player ignores the beam, thorns, both bridges, latch against respawn and level reset, exit to Level 3).
Status 16 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check only, as M4 and M5). Not built in M6: NPCs, the Star Shard pickup, sounds, the bridge glow when flat. Unverified until Studio: V11 (do per-frame sweepers look smooth on clients), and whether the position test and the `Touched` event together ever give two respawns for one hit (the 1 s debounce should stop that).
Studio 16 Nov 2026: `M6Check` solo 10/10; duo (19 Nov 2026) 10/10. Not done: V11 by eye on a second client.
Check: Level 2 done checks in its document pass.

**M7. Lantern, pedestals, Level 3.** Files: `GameServer` (`takeLantern`, `placeLantern`, `resetLantern`), `WorldClient` (lantern denial), Level3. Also built here: `GameServer` `seatLantern`, `refreshPrompts`, `dropLantern`, `setCheckpoint` (split out of `onCheckpoint`; a checkpoint's hidden spawn now sits on top of the part, so a new character does not appear inside a pedestal), pedestals and the lantern read per level in `readLevel` with builder errors (world-tagged pedestal, pedestal without `Order`, `Order` used twice, plain checkpoint after the first pedestal, Lantern without PrimaryPart, second Lantern, Lantern with no pedestal), `trySwitch` returns `(false, "Lantern")` for the holder, `resetLevel` puts the lantern on the first pedestal, `goToLevel` takes it out of any hand first; `Shared.C.PromptRange` and `LanternHandOffset` (where the lantern hangs from the hand: tune by eye); `src/tools/BuildLevels.luau` builds `Level3` from `design/levels/level-3-the-relay.md` section 4 (48 children: pedestals `P1` to `P7`, the `Lantern` model, three signs with text, both gates) and a stand-in `Level4` at X = 1800; the tool `src/tools/M7Check.luau` (during Play; prints `[M7Check] PASS|FAIL|SKIP` lines: take, holder cannot switch, place and checkpoint, forward-only placing, a fall returns the lantern, hand-off, gate held by the echo, exit needs the lantern, level reset).
Status 16 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check only, as M4 to M6). Not built in M7: NPCs, decor models (`Decor_CrystalsNight`, `Decor_ShaftsDay`), the Star Shard pickup, sounds, per-player prompt text. Unverified until Studio: (1) `M7Check` presses prompts with `ProximityPrompt:InputHoldBegin()` from the client; if that does not reach the server, add a Studio-only test remote; (2) V29 (prompt range 10); (3) how the lantern looks in the hand (`LanternHandOffset`) and whether a welded, massless lantern changes the jump; (4) E9 (holder leaves) needs two players and is done by hand; (5) E16 (a closing gate pushing a player).
Studio 16 Nov 2026: `M7Check` solo 10/10 (`InputHoldBegin()` from the client does reach the server). Duo (19 Nov 2026): 10/10 (echo gate SKIP). Not done: E9 (a holder leaving the server), V29 and the lantern look by eye.
Check: 2.7 check passes; E9 and E11 tested and pass; holding the lantern at a pedestal with a lower Order than `LastPedestal` shows no Place prompt, and pressing F there leaves the lantern in the hand.

**M8. Zones, linked switching, jump-flip, Level 4.** Files: `GameServer` (`zoneModeAt`, `tickZones`, `linkedSwap`), `WorldClient` (jump-flip), `HUDClient` (`onSwitchMode`), Level4. Studio setting `AutoJumpEnabled = false` (5.1). Also built here: zones are read per level in `readLevel` (builder error for a `Zone` without `SwitchMode` Linked, AutoFlip or NoSwitch); `zoneModeAt` became `inZone(pos, zone)` (box test, with asserts) and `zoneAt(pos): BasePart?` (the zone's `SwitchMode` attribute is the mode); `tickZones` sets `SwitchMode` for every player (`"AutoFlip"` and `"NoSwitch"` too; the auto-flipping itself is M9), keeps `pairOf`, flips whoever entered the zone last while a pair shares a world (unless blocked: then the next check tries again) and hangs the cosmetic chain (a Beam `PairChain` between the two root parts); `linkedSwap(presser, partner)` tests both players with `Shared.wouldBlock` on the server, uses one shared cooldown, and sends the partner their own `SwitchDenied`; `trySwitch` takes cause `"Jump"` only in `JumpFlip` (cooldown `ServerJumpFlipCooldown` 0.15), refuses `"Key"` there with `"JumpOnly"`, and a jump-flip neither makes nor clears an echo; a respawn onto a checkpoint inside the partner's Linked zone comes back in the world opposite the partner's (3.3). `WorldClient` refuses the key locally for `AutoFlip`, `NoSwitch` and `JumpFlip`, and sends `"Jump"` when the Humanoid enters Jumping in `JumpFlip`. `Shared.C` gained `ZoneHz`, `JumpFlipCooldown`, `ServerJumpFlipCooldown`, `ChainColor`. `SetupPlace.luau` sets `StarterPlayer.AutoJumpEnabled = false`. `BuildLevels.luau` builds `Level4` from `design/levels/level-4-seesaw.md` section 4 (16 lane stones, 18 lamps, the zone, the Hall walls, the Perch and the shard part) and a stand-in `Level5` at X = 2400. The tool `src/tools/M8Check.luau` (during Play; prints `[M8Check] PASS|FAIL|SKIP`: Normal outside the zone, JumpFlip inside when solo, E refused there, 10 jumps give 10 flips and no echo, Normal again outside; with two players: pair formed with the chain, 5 linked swaps, a jump does not flip a pair).
Status 16 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check only, as M4 to M7). Not built in M8: the chains and NPCs of Level 4, the E5 and E7 toasts. Unverified until Studio: V7 (one Jumping state per take-off), V25, V28 (how late the partner's swap arrives), whether `ChangeState(Jumping)` from the Command Bar fires the jump-flip the same way a real jump does, and the Seesaw ruler.
Studio 16 Nov 2026: `M8Check` solo 5/5 (`ChangeState(Jumping)` from the Command Bar does fire the jump-flip). `M8Check` now only calls `TestGoToLevel(4)` when the place is not on Level 4 already, because a move sends the partner back to the start too and the pair checks need the partner on `L4_Dock1`. Duo (19 Nov 2026, partner placed on `L4_Dock1` from the Server Command Bar): pair formed with the chain, 5 of 5 linked swaps, a jump does not flip a pair, Normal again outside; 0 failed. Not done: V25, V28, the Seesaw ruler.
Check: 2.8 checks pass; E7 tested in the zone; entering the Linked zone alone shows "Jump to switch"; on a phone, walking into a ledge does not jump by itself (V25); the Level 4 Seesaw ruler (3.1) is measured and written in.

**M9. Auto-flip, clock, Level 5, finish, timer.** Files: `Shared` (`flipPhase`, `secondsToFlip`, `formatTime`), `GameServer` (`tickAutoFlip`, `finishRun`), `WorldClient` (`spinClocks`, `playSunrise`), `HUDClient` (Timer, Finish), Level5.
Also built here: `tickAutoFlip` runs every Heartbeat (not every 0.2 s), so a flip lands on the frame the phase changes; a blocked player is retried every frame and sees one flash per phase; the `SwitchMode` value `"AutoFlip"` comes from M8's `tickZones`. `finishRun()` takes no "Skipped" flag yet (M11 adds it with `skipLevel`). `completeLevel` on Level 5 calls `finishRun` at once (no "Level 5 complete!" banner). `updateMode` makes the run unranked when `Mode` changes (5.8). The run clock (`RunStart`, `LevelStart`) restarts when the first player arrives, not when the server starts. `WorldClient` reads every `FlipClock` once at start and turns it on RenderStepped; `playSunrise` applies Day first so a late `World` change cannot snap `ClockTime` back. `HUDClient` shows the Finish screen 2 s after `RunFinished`; its `AgainButton` only closes it until M10. `SetupPlace.luau` adds `Timer`, `Finish` (`TimeLabel`, `RankLabel`, `AgainButton`) and `SfxTick`. `BuildLevels.luau` builds `Level5` from `design/levels/level-5-eclipse-tower.md` section 4 (ramps as WedgeParts at Orientation Y = 90, four sentries, the lantern `L5_Lantern`, both zones, the Great Clock and seven mini clocks as greybox: two half-dial blocks and a hand model). The tool `src/tools/M9Check.luau` (during Play; prints `[M9Check] PASS|FAIL`: Shared self-test, the zone gives the phase, two flips in 13 s within 0.25 s of a multiple of 6, the clock hand angle within 3 degrees, the hand glows only in the last second, E refused, the run finishes with the right time and rank, the timer stops, the sun rises).
Status 16 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check only, as M4 to M8). Not built in M9: NPCs, gears and decor of Level 5, `Data.submitTime` (M10), the "Unranked because someone joined" line on the Finish screen (Q12). Unverified until Studio: V9, V26, V27, and whether the hand glow per frame costs anything on a phone.
Studio 16 Nov 2026: `M9Check` solo 9/9. Duo (19 Nov 2026): 9/9. Not done: the full run from Level 1 by hand.
Check: 2.9 check passes; the clock hand turns Neon 1 s before each flip and `SfxTick` plays once per flip only inside the AutoFlip zone; full run from Level 1 ends with both players in Day, `ClockTime` rising from 5.5 to 14.5, and a time shown.

**M10. Saving, shards, leaderboards, level select.** Files: `src/server/Data.luau`, `GameServer` (`onShard`, `refreshBoards`, `RequestLevel`), `HUDClient` (Menu with `TabLevels`, `TabShop`, `TabWardrobe`; Levels page).
Also built here: `Data.selfTest()` (unlockLevel, addShard, a failed load is never saved; GameServer runs it at start); `Data.unlockLevel` returns the new `levelReached`; a load fills saved fields over the defaults, so a field added later is always present. `GameServer` loads each player in the background (attributes `LevelReached` 1 and `Shards` "" until it arrives), unlocks the next level for everyone in `completeLevel`, submits ranked times in `finishRun` (duo key smaller id first) and keeps `bestSoloMs`/`bestDuoMs`, connects every `StarShard` part (a Part or every part of a Model), answers `RequestLevel` (integer 1..5, at most the highest `LevelReached` present, one move at a time) with the toast "Moving to Level N" and a fade, then `goToLevel(n, "Select")` after `MoveDelay` 3 s, refreshes `Workspace.Boards` every `BoardRefresh` (names looked up once per user id), autosaves every `AutosaveEvery`, saves on leave and in `BindToClose`. `WorldClient` hides owned shards in both worlds (`setVisible` never shows a collected part). `HUDClient`: Menu with the three tabs, Level Select, Close, key M / DPadUp, the "Star Shard found!" toast with `SfxShard`; the Finish screen's "Again" asks for Level 1; Studio-only attribute `TestMenu` opens a tab. `SetupPlace.luau` adds `RequestLevel`, `SfxShard`, `MenuButton` and `Menu` (tabs, the three pages, `Level1` to `Level5`, `CloseButton`; Shop and Wardrobe pages stay empty until M11). `BuildLevels.luau` adds `Workspace.Boards` (`SoloBoard`, `DuoBoard`, each with a SurfaceGui `List`) north of Level 1's dock, placed by guess. The tool `src/tools/M10Check.luau` (during Play; prints `[M10Check] PASS|FAIL|SKIP`: data attributes, menu tabs, locked levels greyed, menu closes, a locked level refused, Level Select of Level 1 moves the team after about 3 s and ranks the run, the L1 shard collected and hidden, the boards written).
Status 16 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check only, as M4 to M9). Not built in M10: the cosmetics a shard count unlocks (`Shared.shardCosmetics`, M11 with the Wardrobe), `SkipButton` (M11). Unverified until Studio: V17, that a DataStore table with string keys (`shards`) saves and loads unchanged, and the board placement.
Studio 16 Nov 2026: `M10Check` solo 8/8; duo (19 Nov 2026) 8/8. An unpublished place has no DataStores: `GetDataStore` errored and stopped GameServer, so `Data` now asks for the stores inside a pcall, warns once and runs on in-memory data (every load `_failed`, boards empty). Saving across sessions and V17 wait for a published place. Board placement problem: the Solo and Duo boards stand right beside the Level 1 start, in the first minute's view, against art-audio 9.6; move them in M12.
Check: 5.7 and 5.8 checks pass; Level Select greys out levels above `levelReached`; each Menu tab button shows its own page and hides the other two.

**M11. Shop, hints, cosmetics, callouts.** Files: `src/server/Shop.luau`, `Shared` (`Hints`, `hintText`), `GameServer` (`skipLevel`, `grantHint`, Equip, Callout), `WorldClient` (`showHint`), `HUDClient` (Shop, Wardrobe, Hint, callouts). Player attribute `FreeHints`.
Check: in Studio test purchases (Studio does not charge Robux, verify V16) Skip shows "Moving to Level N" and after 3 s moves the team and marks the run unranked; first hint is free and shows the Level/Order text from the level document, the button then reads "Hint R$10"; pressing Hint again while a hint is showing does nothing; after the hint ends, a press opens a purchase prompt; `Shared.selfTest` prints ok with the `hintText` examples; 2.11 check passes.
Also built here: `Shared.Passes`, `Shared.Slots`, `Shared.Cosmetics` (every id with its pass or shard count), `Shared.cosmetic`, `Shared.canWear` (the canEquip rule, shared so the Wardrobe shows the same locks), `Shared.shardCount`, `Shared.shardCosmetics`; `Data.hasPurchase`/`addPurchase` (V16: a receipt is granted once); `Shop.grant` (what `processReceipt` does once the product id is known); player attribute `Passes` ("FlashPack,Trails"), set by Shop, so the client knows what is owned; trails made by the server, outline tints drawn by WorldClient; a callout bubble with `TextChatService:DisplayBubble`; `moveTeam` shared by Level Select and Skip; `finishRun(skipped)`; the Shop and Wardrobe rows made by HUDClient from `Shared`; Studio-only `TestBuy` (RemoteFunction: a fake receipt); `src/tools/M11Check.luau`. Menu height 470.
Status 16 Nov 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check only, as M4 to M10; the 51 hint texts were compared with the level documents by script and match). Not built: the flash and lantern looks (they are stored and equipped, but drawing them needs the templates in `ReplicatedStorage.Cosmetics`, M12 art), the Menu sized for a phone (art-audio 9.4, check 10). All product and pass ids are 0, so nothing can be bought yet; the purchase checks wait for the Creator Dashboard. Unverified until Studio: V16, that `TextChatService:DisplayBubble` works from a LocalScript with bubble chat on, that the cloned Close button looks right as a label.
Studio 16 Nov 2026: `M11Check` solo 17/17, no errors in the Output. Duo (19 Nov 2026): 17/17; 5 callouts in 2 s went out twice (2.11; the server sends each callout to every client, so the partner gets the same 2), callout buttons shown in Duo. Server log for the whole duo session: only the 4 expected warnings (no DataStores, PlateBroken, LevelIndex 99, Hint id not set). Not done: real purchases (ids are 0), the Skip button after 180 s, the phone layout.

**Expansion (owner request 19 Nov 2026): music, a richer look, the Portal Lens.** Built before M12, in this order. Each milestone is committed on its own and checked in Studio with its check tool. Still no publishing.

**M14. Music.** Find two free tracks in the Creator Store that fit `design/art-audio.md` 8.2 (Day: calm flute and guitar; Night: the same tune on a music box). If no matching pair exists, use one track and the 8.3 fallback for Night. Files: `src/tools/SetupPlace.luau` (sets `MusicDay.SoundId` and `MusicNight.SoundId`, adds the 8.3 effects only when both ids are the same), `design/build-checklists.md` (each track's Creator Store link). `WorldClient` already crossfades and keeps the two in step (8.4); no change expected there.
Check: `M2Check` music line PASS (was SKIP); art-audio Check 9 (a) to (c) pass, printed by a new last section of `M2Check`: `TimeLength` of the two tracks within 0.05 s, `TimePosition` within 0.15 s after 20 switches, no empty `SoundId` among `MusicDay`, `MusicNight`. The owner listens once and keeps or swaps the ids (a matter of taste, not a check).
Status 19 Nov 2026: DONE. `MusicDay` = Peaceful Pastures (a) (9043424065), `MusicNight` = Peaceful Pastures (b) (9043426745), both free APMOfficial tracks, both 160.392 s, so no 8.3 fallback was needed. CHANGED the same day (owner: "make the dark world's song more creepy"): `MusicNight` = SPOOKY PLACE by Myuu (139332710701596, Horror Collection, free, published by the verified DistrokidOfficial account, 148 s; backup FEELING UNEASY by Myuu, 117508801974613, 156 s). A different tune, so 2.12 no longer keeps the two in step: `WorldClient`'s 10-second step-keeping loop is removed and `M2Check`'s music lines check playing, lengths and volumes instead of drift. Not yet heard in Studio (Studio closed); the owner listens and keeps it or takes the backup. The ids live only in `SetupPlace.luau` (the game reads the Sounds). `M2Check` in Studio, solo: 0 failed; music drift 0.000 s after 20 switches, lengths equal. Not done: the owner listening to the Night mix (it is another mix of the same tune, not a music box).

**M15. Textures and decor.** Q14's route without uploads: `MaterialService.Use2022Materials = true` (Roblox's built-in detailed materials), every level part gets the material its art-audio row names (`WoodPlanks` docks, `Slate` rock, `Marble` statues, `Metal` tower floors, `Grass` tops, `Glass` bridges), and each level gets the decor models of art-audio section 4 (sunflowers, windmill, mushrooms, lanterns, hedges, crystals, gears and so on), built from parts. Custom uploaded textures (`MaterialVariant` from CC0 sets) wait for the owner to upload them (Q14 b); nothing here needs that.
Files: new tool `src/tools/BuildDecor.luau` (edit mode; makes `Decor_Day`, `Decor_Night` and `Decor_Both` Models in each level folder, every decor part `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, so decor never changes the puzzle; sets materials on the existing level parts by name); `WorldClient.setVisible` hides and shows the `PointLight`, `SurfaceLight`, `SpotLight`, `ParticleEmitter`, `Beam`, `Decal`, `Texture` and `BillboardGui` inside a world part (rule 2.1 already says so; today only the part is hidden); `SetupPlace.luau` sets `Use2022Materials`.
Examples: Level 3 at Night -> crystals glow `LunaraCyan` with a light each; in Day the same crystals are dull and their lights are off (`PointLight.Enabled == false` on the client). Level 1 in Day -> the 30-tall sunflower is visible from the spawn.
Check: new tool `src/tools/M15Check.luau` (during Play) prints PASS or FAIL for: every decor part has CanCollide, CanQuery and CanTouch false; per level at most 24 lights (art-audio 1.2) and at most 600 decor parts; after a switch to Day every light inside a `NightOnly` part is disabled and every light inside a `DayOnly` part is enabled (and the reverse after a switch to Night); `M2Check` to `M11Check` still pass solo (decor changes nothing). The owner looks at each level in both worlds (taste, not a check).
Status 19 Nov 2026: BUILT, Studio check partly done. `BuildDecor` run in Studio (edit mode, after `BuildLevels`): Level 1 15 materials, 566 decor parts, 11 lights; Level 2 27, 439, 12; Level 3 36, 349, 17; Level 4 32, 542, 8 (flowers 14 apart, first try was 722 parts); Level 5 51, 327, 0. Decor parts are never hint ghosts (`WorldClient`). Found: the Command Bar can neither read nor set `MaterialService.Use2022Materials`; it was already ticked in this place (seen in Properties), so `SetupPlace` only notes it. Gold Neon decor is avoided (gold Neon means a Level 5 hazard beam). `M15Check` solo: 0 failed (2223 decor parts, all flags off; budgets; 47 Night lights follow their world). `M2Check` solo: 0 failed. Not done yet: `M3Check` to `M11Check` re-run, and the owner's look at each level in both worlds. Studio started closing itself a few seconds after opening at 14:00, with no crash in its log; to finish when Studio stays open.
Studio 19 Nov 2026 (evening, Studio stays open again): SetupPlace, BuildM1Course, BuildLevels (Level7 103 parts), BuildDecor run; all 7 scripts installed; saved. Solo re-run: M2, M3, M4, M7, M8, M10, M11 0 failed. M5 and M6 fail only "exit moves the team" (3.10 and 3.11 s, limit 3) and M9 only "two flips on time" (0.29 s, limit 0.25): the Studio client ran at about 10 fps (physics 40) this session, so every wait rounds up to 0.1 s; M5 duo was 2.74 s earlier the same day. Limits left as they are; re-run on a normal frame rate. Measured with `Stats` in Play: frame 99 ms, of which render CPU 97 ms, render GPU 0.5 ms, scripts (Heartbeat) 0.2 ms, physics 0.4 ms, the same looking at empty sky, so the cap is a fixed wait outside the game, not the game's own cost. Re-measured the same evening: Play 10.1 fps (render CPU 100 ms, GPU 0.8 ms), edit mode with no game running also 10.0 fps, with Studio the foreground window, priority Normal, power plan Ultimate Performance and nothing covering it. So something caps Studio itself at 10 fps (candidates for the owner: a frame limiter in the graphics driver settings, Studio's own Rendering settings, or another program limiting Studio); earlier on 19 Nov the same machine ran M5 duo at 2.74 s. Third measurement, after the owner checked those settings: edit mode 10.1 fps, on mains power, so still capped. 20 Nov, Studio restarted: edit mode 10.2 fps, Play 10.0 fps (frame 99.6 ms, render CPU 97.3 ms, GPU 0.5 ms, Heartbeat 0.2 ms); Roblox's own settings have no cap (FramerateCap -1, no ClientAppSettings.json). Re-run in fresh Plays at that rate: M5 and M6 miss only the exit move (3.10 s, 3.20 s), M9 only the flip timing (0.28 s); every other check passes. They wait for a normal frame rate. 21 Nov 2026, the owner saw the low frame rate while testing; edit-mode probe (count frames for 3 s with one thing removed at a time, everything restored after): baseline (2862 parts, 1466 casting shadows, 2311 decor, 50 lights) 10.1 fps, all of `Workspace.Levels` removed 10.1, `GlobalShadows` off 10.1, Atmosphere and post effects removed 10.0, every light off 10.1, camera at empty sky 10.1. Nothing in the place moves the number, so it is still a cap outside the game; nothing in the game to change for it. Roblox's side read the same day, nothing limits: `settings().Rendering` FrameRateManager, GraphicsMode, QualityLevel and EditQualityLevel all Automatic; `settings().TaskScheduler` SchedulerDutyCycle 0, SchedulerRate 0, ThreadPoolConfig Auto (16 threads); `FramerateCap` -1; the Studio log's "throttle render state" was off (count 0) during the probe. The owner says the graphics settings are all high and overlays are not the cause. Same evening, after a reboot: our place 10.0 fps, a blank one-part place 10.1 fps, so Studio itself is capped, not the game. MicroProfiler (Ctrl+F6, Detailed): each 98 ms frame is almost all inside `Present` on RBX Main, with render work, jobs and GPU wait 0 ms and GPU device time 0.57 ms, so the driver or Windows holds each frame about 95 ms. CPU 3.3 GHz at 116 % and idle, GPU idle, display 254 Hz on the RTX 5060. Injected into Studio: NVIDIA's `nvspcap64.dll` (overlay and capture hook). NVIDIA Graphics Driver 621.24 and Platform Controllers and Framework 616.79 were installed 18 Nov 2026, the day before the cap first showed. For the owner, in order: turn off the NVIDIA overlay and restart Studio; else set Studio to the AMD 780M in Windows graphics settings as a test (fast there = the NVIDIA driver); then roll back the NVIDIA driver (the previous one is still in the DriverStore). Web, same night: the Roblox DevForum has many reports of exactly this (Studio 5 to 20 fps on an empty Baseplate, MicroProfiler time in `RenderViewUpdate`, fine when Studio is unfocused) and the fix that worked for most is NVIDIA G-SYNC set to windowed mode off: NVIDIA Control Panel, Display, Set up G-SYNC, "Enable for full screen mode" (not "windowed and full screen"), or per program: Manage 3D settings, Program settings, Roblox Studio, Monitor Technology = Fixed Refresh. This laptop's panel is VRR (23 to 254 Hz). Other fixes reported: laptop fan or power mode off "silent", Studio graphics mode Vulkan, Studio on the integrated GPU. Threads: devforum.roblox.com/t/4079681 (G-SYNC fix), /t/4080733, /t/4088399, /t/2185512. **FIXED 21 Nov 2026** (owner asked): NVIDIA Control Panel, Manage 3D settings, Program settings, Roblox Studio (robloxstudiobeta.exe, so it survives Studio updates), Monitor Technology = Fixed Refresh (was the global G-SYNC Compatible), applied, Studio restarted: edit mode 59.4 fps, Play 60.0 fps (were 10.0). The timing lines of M5, M6 and M9 can now be re-run. Duo (20 Nov 2026, server and 2 clients): `M15Check` 0 failed. Not done: the owner's look at each level in both worlds.

**M16. The Portal Lens, portals and player travel (2.14).** New 7th script: `src/server/Portals.luau` (ModuleScript, `ServerScriptService.Portals`, required and started by `GameServer`; section 5.3 grows to 7 scripts). Contract:
- `Shared.portalSpot(face: CFrame, faceSize: Vector2, hit: Vector3): CFrame?` where `face` is the centre of the hit face with LookVector = the outward normal and `faceSize` = (width, height) of the face. Returns the portal CFrame (same orientation, centre clamped so the 4 by 7 portal fits) or nil if the face is smaller than 4 by 7. Examples: face at the origin facing +Z, size (10, 10), hit (4.5, 0, 0) -> centre (3, 0, 0); hit (0, 4, 0) -> (0, 1.5, 0); size (3, 10) -> nil; size (4, 7), hit anywhere on it -> (0, 0, 0).
- `Shared.throughPortal(entry: CFrame, exit: CFrame, pos: Vector3, dir: Vector3): (Vector3, Vector3)` maps a point and a direction from the entry portal to the exit portal (in through the front, out of the front, mirrored left and right). Example: entry `CFrame.lookAt((0,0,0), (0,0,1))`, exit `CFrame.lookAt((100,0,0), (101,0,0))`, pos (1, 2, 0), dir (0, 0, -1) -> (100, 2, 1), (1, 0, 0). Both go into `Shared.selfTest` as asserts.
- `Portals.shoot(player, aim: Vector3)`: server raycast from the head, world-filtered; places or moves the player's portal for their world; returns `(true)` or `(false, reason)` with reason `"Wall"` or `"Room"`. `Portals.tick()` at `PortalHz` 20: player travel (2.14 rules, reasons `"NoPair"`, `"Lantern"`, `"NoPortals"`, `"Blocked"`), sent to the client with the existing `SwitchDenied` remote and shown with the existing denied flash. `Portals.clear(player?)` (nil = everyone) called by `goToLevel`, `resetLevel` and `PlayerRemoving`.
- `GameServer`: gives and takes the `Lens` tool on level change; `setWorld` is reused for travel (so music, lighting and the switch flash all follow). New remote `ShootPortal` (client to server, `aim: Vector3`). `WorldClient`: the Lens `Activated` sends `mouse.Hit.Position` (touch: the centre of the screen); listens to `CollectionService` added and removed signals for `DayOnly` and `NightOnly`, so portals, cubes and beams made during play are shown and hidden (the M1 ponytail note on `worldParts`).
- `Shared.C`: `LensLevel` 5, `PortalRange` 150, `PortalSize` (4, 7), `PortalHz` 20, `PortalCooldown` 0.6, `PortalExitSpeed` 12, `PortalColor` Day `SolaraGold` and Night `LunaraCyan` (Neon rings, our own look). `SetupPlace.luau`: the `ShootPortal` remote and the `Lens` tool in `ServerStorage` (a handle part shaped like a brass lens; no imported model).
- Test lane in `src/tools/BuildM1Course.luau` (level 0, z = -36): two lens walls (one Both, one `NightOnly`), a plain wall, a 3-wide lens wall.
Check: tool `src/tools/M16Check.luau` (during Play, level 0) prints PASS or FAIL: `Shared` self-test with the two functions above; shot at the plain wall places nothing and shows "Portals only stick to lens walls"; shot at the 3-wide lens wall shows "Not enough room"; Day portal then Night portal placed, each visible only in its world; 10 walks through the pair give 10 world changes and 0 echoes; walk-in with only one portal refused; with two players the partner can use the pair. `M2Check` to `M11Check` still pass.
Status 19 Nov 2026: CODE WRITTEN, not yet run in Studio (Studio kept closing itself). New: `src/server/Portals.luau` (shoot, tick, clear, and a `faceOf` self-check), `Shared.portalSpot` and `Shared.throughPortal` with the examples above in `Shared.selfTest` (also checked numerically outside Studio: all six examples match), the `Lens` tool and `ShootPortal` remote in `SetupPlace.luau`, the lane in `BuildM1Course.luau`, `src/tools/M16Check.luau`. Changes from the contract above: the lane is at z = -50 in the north-west corner (z = -36 is the ledge ruler); the Lens is also given on level 0 (the Studio test course) so the lane can be tested; the blocked-arrival reason is `PortalBlocked` ("Portal blocked"), because `Blocked` already means a blocked linked swap; the exit spot is 3.5 studs out, not 3, so standing still at the exit is never a walk-in; Wiring: `GameServer` hands `Portals.start` its `setWorld`, the refusal message and the exit speed (sent to the player's own device as `Notify` "Portal", since a device owns its character's speed). `WorldClient` now tracks world-tagged parts added during play and at join (portals). To do in Studio: `SetupPlace`, `BuildM1Course`, install all 7 scripts (the installer now includes `Portals`), Ctrl+S, `M16Check`, then `M2Check` to `M11Check`, and shoot a few portals by hand with the mouse.
Studio 19 Nov 2026 (evening): `M16Check` solo 0 failed (10 walks, 0 echoes). 20 Nov 2026: portals shot with the real mouse and the Lens: Day portal on `LensWall_Both`, plain wall refused ("Portals only stick to lens walls"), 3-wide wall refused ("Not enough room"), real E to Night, Night portal on `LensWall_Night`, then real W and D keys walked into it and out of the Day portal in Day. Duo (server and 2 clients): `M16Check` 0 failed; the partner line run by a Command Bar script in the second player's window: Day -> Night after 0.46 s through the first player's Day portal. Done.

**M17. Cubes and lasers (2.14).** Files: `Portals.luau` (`takeCube`, `dropCube`, `tickCubes`: portal pass, `KillY`, home; `tickLasers` at `LaserHz` 10: beam path with up to 4 portals, `Workspace.Lasers` beam parts, `Lit` attribute on receivers), `GameServer` (`platePressed` counts cubes; `signalOn` counts lit receivers; `resetLevel` sends cubes home; `trySwitch` refuses the key with `"Cube"` for a holder; hazard and Reset drop the cube; collision groups of 2.14 set at start), `WorldClient` (denied text `Cube = "Holding a cube"` and the portal reasons), `Shared.C` (`LaserHz` 10, `LaserRange` 300, `LaserMaxPortals` 4, `CubeHoldDistance` 4), tags `Cube`, `LaserEmitter`, `LaserReceiver`, `PortalWall` added to 5.5 and `Lit` to 5.6. Test lane additions in `BuildM1Course.luau`: a Night cube, a Day plate with a gate, a Night emitter, a Day receiver with a gate.
Check: tool `src/tools/M17Check.luau` prints PASS or FAIL: cube carried through a pair arrives in the other world and presses that world's plate (gate up 12); a cube dropped into a portal comes out in the other world within 1 s; the key is refused while holding a cube; the beam through the pair lights the Day receiver and its gate opens within 0.5 s; a cube put in the beam turns the receiver off within 0.5 s; a cube pushed off the course is home within 2 s; on the server a loose Night cube falls through a `DayOnly` floor (collision groups). With two players: each has their own pair, and A's cube through B's pair works.
Status 19 Nov 2026: CODE WRITTEN, not yet run in Studio (Studio kept closing itself). New in `Portals.luau`: cubes (`takeCube`, `Portals.dropCube`, `tickCubes`, `resetCubes`, `cubesInLevel`, `setLevel`), lasers (`tickLasers`, `trace`, `portalOnLine`, `draw`), collision groups; `GameServer` wiring as listed; `WorldClient` re-tracks a part when its world tag changes (a cube going through) and hides a hidden cube's prompt; the M17 strip in `BuildM1Course.luau`; `src/tools/M17Check.luau`. Changes from the contract above: the collision groups are set in `Portals.start` (called by `GameServer` at start), with a fifth group `HeldCube` for a carried cube (touches nothing); a receiver joins its Signal's `plates` list, so `platePressed` (not `signalOn`) reads `Lit`; the strip is at z -55 to -44, x 0 to 86 (two east-facing lens walls A and B, the Night beam at y 3.5 above the ground, a `DayOnly` shelf for the fall-through check); beams are Ember (Day) and Violet (Night) Neon, never gold, since gold Neon reads as a hazard; the drop also happens on death. Known corner (ponytail note in `Portals.luau`): all characters share one collision group, so a player of the other world can still bump a cube on the server.
Studio 19 Nov 2026 (evening): `M17Check` solo 0 failed after two fixes. (1) Game: a carried cube did not stop a beam, because a raycast uses the Default group and `HeldCube` touches nothing; rays now use their own group `Rays`, which hits `HeldCube`, and portal shots stop at cubes too, a carried one included (owner). (2) Check tool: a scripted press or shot right after a teleport could miss (the camera kept its old direction, so the cube's prompt was off screen and hidden; the server could still have the old position), so `stand` turns the camera and `pressF` and the first two shots retry up to 3 times until they take. Duo (20 Nov 2026, server and 2 clients): `M17Check` 0 failed; the two duo lines run by Command Bar scripts in each player's window: each player has their own pair PASS (the second player's Night and Day portals on walls A and B, the first player's 2 portals unchanged, 4 in all), A's cube through B's pair PASS (the first player carried the Night cube into the second player's Night portal and came out in Day holding it, 8.1 from that player's Day portal). With three Studio windows at 10 fps the server saw a teleport up to about 2 s late, so those scripts wait 2 s before pressing F.

**M18. Portal levels.** Two new level documents written from the template in section 6 first: `design/levels/level-5-lens-workshop.md` (teaches, in order: take the Lens; a pair across a gap; walk through to change world without E; a cube through the pair onto a plate; a laser through the pair onto a receiver) and `design/levels/level-6-mirror-works.md` (combines portals with the echo and plates; solo with echo, duo faster). The Eclipse Tower becomes **Level 7** (folder `Level7`, `LevelIndex` 7, `ShardId` "L7"; its document file name stays); its Star Shard alcove gets a lens-wall side puzzle, so its main route, its timing and its checks do not change. Every place that assumes 5 levels follows the highest `LevelIndex` instead: `completeLevel` calls `finishRun` on the last level, the Level Select page shows 7 buttons, `Shared.Hints` gains Levels 5 and 6 (hint texts from the new documents) and moves the tower's to 7, the 8 Star Shards become 10 and `Shared.shardCosmetics` thresholds are checked against `design/monetization.md`, the check tools that call `TestGoToLevel(5)` for the tower call 7. Files: the two documents, `BuildLevels.luau` (Level5 and Level6 at X = 2400 and 3000, the tower moved to X = 3600), `BuildDecor.luau` rows for the new levels, `Shared.luau`, `GameServer`, `HUDClient`, `SetupPlace.luau`, `M9Check` to `M11Check`, `design/build-checklists.md`.
Check: tool `src/tools/M18Check.luau` and every done check in the two new documents; `M5Check` to `M17Check` pass solo and duo; a full solo run from Level 1 to the end of Level 7 by hand ends on the Finish screen with a time.
Status 19 Nov 2026: BUILT IN CODE, not yet run in Studio (Studio kept closing itself). New: the two level documents (`level-5-lens-workshop.md`, 5 beats; `level-6-mirror-works.md`, 3 beats), both levels in `BuildLevels.luau` (helpers `wallLine`, `lensPanel`, `receiver`, `emitter`, `gate`, `plate`, `cube`, `exitPortal`, `shardLedge`), the tower as folder `Level7` at X = 3600 with `StarShard_L7`, `BuildDecor` materials for Levels 5 to 7 and clouds under the new levels, `Shared.Hints[5]`, `[6]` and the tower's moved to `[7]` (with selfTest asserts), `GameServer` `lastLevel` (the highest `LevelIndex`) in `completeLevel`, `skipLevel` and `RequestLevel`, 7 Level Select rows in `SetupPlace` and `HUDClient`, `M9Check`, `M10Check`, `M11Check` moved to Level 7, `src/tools/M18Check.luau`. Changes from the contract above: there were 5 Star Shards (one per level), not 8, so they become 7 (L1 to L7), not 10; the `shardCosmetics` thresholds 2, 4, 5 stay (monetization.md 3 updated); the tower keeps its `L5_` part names and its document file, both noted at the top of the tower document; Level 6 has 3 beats; the tower's lens-wall side puzzle was held for owner question Q19 (its shard is inside the AutoFlip zone, where 2.14 refused portals); Q19 answered (a): portals now work in `AutoFlip` zones, a trip there holds against the clock until its next flip (`FlipHeld`, `Portals` and `tickAutoFlip`), and `L5_PerchLens` and `L5_DaisLens` are built (tower document section 8, M18Check "Level7 lens walls"). Both levels are greyboxes with clouds only, no NPCs (as Levels 1 to 4 in `BuildLevels`).
Studio 19 Nov 2026 (evening): `M18Check` solo 0 failed (including "Level7 lens walls"). The tower's lens-wall way run by a Command Bar script: Day portal on `L5_PerchLens`, Night portal on `L5_DaisLens`, the walk-in put the player on the Perch in Day with 3.7 s left in the Night window, the shard gave "L7", the player stayed in Day through the flip to Day and fell at the flip to Night. Duo (20 Nov 2026): `M18Check` 0 failed. Not done: the beats of Levels 5 and 6 by hand, the full solo run to the Finish screen.

**Expansion 2 (owner request 20 Nov 2026): first person, a real cube and Lens, two places.** Built in this order, each committed and checked in Studio on its own. Still no publishing.

**M19. First person only.** Files: `src/tools/SetupPlace.luau` (`StarterPlayer.CameraMode = LockFirstPerson`, `CameraMaxZoomDistance = 0.5`; `HUD.Crosshair`, a 6 by 6 white dot with a dark outline at the screen centre, always shown), `src/tools/M19Check.luau` (new). In first person a held Tool hangs from the hand below the view (seen in Studio, 20 Nov 2026), so `WorldClient` draws the Lens as a client-only copy, `Camera.LensView`, at the bottom right of the camera while it is held and hides the real tool on that client (others still see it in your hand); the lantern and a carried cube are welded outside the character and stay visible. The Lens shot already aims at `mouse.Hit`, which is the screen centre when the mouse is locked.
Examples: Play -> the camera sits in the head, the mouse wheel cannot zoom out, the dot is in the middle; equip the Lens -> `Camera.LensView` appears at the bottom right, pointing where you aim, its core gold in Day and cyan in Night.
Check: `M19Check` (during Play) prints PASS or FAIL: `LocalPlayer.CameraMode` is `LockFirstPerson`; after 1 s the camera is within 1.5 studs of the head; `HUD.Crosshair` visible and centred (AnchorPoint 0.5, 0.5, Position 0.5, 0.5); with the Lens equipped `Camera.LensView.Barrel` is on screen in the bottom right quarter and every part of the real tool has `LocalTransparencyModifier` 1; `M2Check` to `M18Check` still pass solo.
Status 24 Nov 2026: the place the owner played to Level 6 (saved 21 Nov) did not have M19 or M20 installed (no `LensView`, `LockFirstPerson` or `DD_Cube` in the file, read with `read_rbxl.py`), so it was still third person with the old Lens. Installed and saved 24 Nov; `M19Check` 0 failed (camera 0.61 from the head, dot centred, gun on screen).

**M20. A real cube and a real Lens.** Files: new `src/tools/make_textures.py` (procedural, fixed seed, numpy and Pillow; writes 1024 by 1024 PNGs to `assets/textures/`: `cube_color`, `cube_normal`, `cube_roughness`, `cube_metalness` (a brass frame round a dark crystal panel with etched lines, one face per tile) and `lens_color`, `lens_normal`, `lens_roughness`, `lens_metalness` (brushed brass with knurled bands)); `src/tools/SetupPlace.luau` (a `TEXTURES` table of the 8 image asset ids, 0 until the owner uploads them; for each set with all 4 ids it makes `MaterialService.DD_Cube` (base `Metal`, `StudsPerTile` 3) or `DD_Lens` (base `Metal`, `StudsPerTile` 2); the Lens tool rebuilt as a gun of parts: `Handle` grip, `Barrel` cylinder, `RingFront` and `RingBack`, `Glass` disc and a Neon `Core` that is gold in Day and cyan in Night, all welded to `Handle`, Massless, CanCollide, CanTouch and CanQuery false, metal parts with `MaterialVariant = "DD_Lens"`); `BuildLevels.luau` and `BuildM1Course.luau` cube helpers (Material `Metal`, `MaterialVariant = "DD_Cube"`, a `PointLight` inside, range 8, brightness 1, world colour); `WorldClient` (the Lens `Core` colour follows your world); `design/build-checklists.md` (how the owner uploads the 8 images: Studio, Window, Asset Manager, Bulk Import, then copy each image id into `TEXTURES` and run SetupPlace again). The owner uploads; the test agent never does.
Examples: ids still 0 -> no MaterialVariant is made and the parts show plain Metal (no error); all 4 cube ids set -> `MaterialService.DD_Cube.ColorMap == "rbxassetid://<id>"`.
Check: `python -I src/tools/make_textures.py` writes 8 files of 1024 by 1024 and prints their names (asserted in the script); `src/tools/M20Check.luau` (during Play) prints PASS or FAIL: the Lens has at least 6 parts, every one welded (directly or through another) to `Handle`, Massless and CanCollide false; every `Cube` part in `Workspace.Levels` has `MaterialVariant == "DD_Cube"` and a `PointLight`; the `Core` is gold in Day and cyan in Night after a switch; for each texture set whose ids are set, its MaterialVariant exists with all 4 maps (SKIP while the ids are 0); `M16Check` and `M17Check` still pass.

**M21. Two places in every level (2.15).** Since 24 Nov 2026 this covers Levels 1 to 4 only; Levels 5 to 7 are rebuilt as open islands by M24, which applies 2.15 to them. Files: every level document (`design/levels/level-1-first-light.md` to `level-6-mirror-works.md` and `level-5-eclipse-tower.md`): section 3 and section 4 rewritten as a Day place and a Night place, section 6 beats checked against them, section 10 art notes; `src/tools/BuildLevels.luau` (every level section), `src/tools/BuildDecor.luau` (material rules and decor per place), check tools only where a part they read had to move (each such move written in the level document), new `src/tools/M21Check.luau`.
Names the checks read stay (name, size, position; only tag and look may change): every `CP<n>_Pad`, `P<n>` pedestal, `Lantern`/`L5_Lantern`, `ExitPortal`/exit parts, plates and their gates or decks (Level 1 drawbridge, Level 2 sundial, moondial and bridges, Level 3 gates, Level 4 lanes and the zone, the tower's zones, Great Clock and `L5_PerchLens`/`L5_DaisLens`), every `Sentry_S<n>` and `Sweeper_S<n>`, every lens wall, cube, emitter, receiver and `StarShard_*`. M18Check's counts per level (checkpoints, signals, cubes, emitters, receivers, lens walls) may change only together with M18Check.
Examples: `Level1` after `BuildLevels` -> 0 untagged parts outside the 2.15 list; `L1D_Dock` WoodPlanks in Day, `L1N_Dock*` Slate stones in Night; `M5Check` still 8/8 apart from the frame-rate timing line.
Check: `M21Check` (during Play, any level) prints per level PASS or FAIL for: untagged parts outside the 2.15 list (0, else their names); twins (0, else the pairs); scenery materials inside each world's list (else the parts); every checkpoint pad has ground of its `StartWorld` 0 to 6 studs below its centre and of the other world too (pads are switch spots), and the 2.3 box at the pad is clear in both worlds; then `M5Check` to `M9Check`, `M15Check`, `M17Check` and `M18Check` pass solo (frame-rate timing lines excepted while Studio is capped at 10 fps). The owner walks each level in both worlds (taste).

**M22. Texture overhaul (owner, 24 Nov 2026: "textures need a total overhaul"; owner answer: CC0 photo PBR sets).** Files: new `src/tools/fetch_textures.py` (stdlib only: downloads the 1K-JPG zip of each ambientCG set below into a folder given as its first argument, never into the repo, and copies the Color, NormalGL, Roughness and, where the set has one, Metalness JPGs to `assets/textures/<material>_<map>.jpg`); `src/tools/SetupPlace.luau` (`TEXTURES` gets one row per set: name `DD_<Material>`, `BaseMaterial`, `StudsPerTile`, and the image ids, 0 until uploaded; a row whose color, normal and roughness ids are all set makes `MaterialService.DD_<Material>` and calls `MaterialService:SetBaseMaterialOverride(BaseMaterial, "DD_<Material>")`, so every part of that material uses it with no per-part edit; metalness is optional); `Lighting.LightingStyle = Realistic` (this Studio, 24 Nov 2026, replaced `Technology`, which scripts cannot touch, by `LightingStyle`, which they can) and `EnvironmentDiffuseScale` 1, `EnvironmentSpecularScale` 1, set by `SetupPlace` and written into `design/art-audio.md` 3.1; `design/build-checklists.md` 4.5c (the owner bulk-imports `assets/textures/*.jpg` in Asset Manager and sends the ids). The procedural `cube_*` set (M20) stays for `DD_Cube`; `lens_*` is replaced by the gun mesh (M23). Glass has no MaterialVariant (Roblox does not take one), so glass stays Roblox's own.
Status 24 Nov 2026: code done. `fetch_textures.py` wrote 53 JPGs (17 sets); `SetupPlace` sets `LightingStyle = Realistic` and the scales to 1 (seen in Properties). The owner then asked the agent to upload them (24 Nov); `M22Check` lines say SKIP until then. A local preview without uploading (copying the JPGs into Studio's own content folder) was refused by the permission check, so the look is not seen yet.

| Material | ambientCG set | StudsPerTile | Material | ambientCG set | StudsPerTile |
|---|---|---|---|---|---|
| Grass | Grass004 | 12 | Slate | Rock058 | 10 |
| WoodPlanks | Planks037A | 8 | Basalt | Rock035 | 10 |
| Wood | Bark014 | 6 | Granite | Granite002A | 8 |
| Brick | Bricks105 | 8 | Glacier | Ice002 | 12 |
| Sandstone | Rock063 | 10 | Ice | Ice003 | 12 |
| Cobblestone | PavingStones150 | 8 | Marble | Marble012 | 10 |
| Fabric | Fabric086 | 4 | Metal | Metal049A | 4 |
| Limestone | Tiles143 | 8 | LeafyGrass | Grass001 | 10 |
| Pebble | Gravel023 | 8 | | | |

Limestone, LeafyGrass and Pebble were added on 24 Nov (owner: "the world in earlier levels can use different textures / more realistic"): Levels 1 to 3 use them (BuildDecor MATERIALS) and without a set they kept Roblox's cartoon look. All 17 sets are CC0 (ambientCG, downloaded 24 Nov 2026), 1K.
Examples: `python -I src/tools/fetch_textures.py <scratch folder>` -> 42 or more JPGs `assets/textures/grass_color.jpg` ... `metal_metalness.jpg`, longest side 1024 (Bricks105 is 1024 by 512); ids of the Grass set set and SetupPlace run -> a Grass floor shows the photo grass, tinted by its part Color; ids still 0 -> the part shows Roblox's own Grass, no error.
Check: `fetch_textures.py` asserts every written file is a JPEG whose longest side is 1024 and both sides powers of two and prints `[Textures] 17 sets`; `src/tools/M22Check.luau` (during Play) prints PASS or FAIL: for each `TEXTURES` row with ids, `MaterialService:GetBaseMaterialOverride(base)` is its name and the variant has the 3 maps; SKIP per row while its ids are 0; `Lighting.LightingStyle` is Realistic and both environment scales are 1.

**M23. A real portal gun (owner, 24 Nov 2026: "the portal magnifying glass is lame, implement a gun system ... gun should be properly made"; owner answer: a mesh model the owner uploads).** The Tool keeps its name `Lens` (scripts and checks find it by name); its tooltip becomes "Portal Gun". Files:
- New `src/tools/make_gun.py` (stdlib only) writes `assets/models/portal_gun.obj` (+ `.mtl`): one OBJ object per part, in studs, the muzzle pointing -Z, the origin at the top of the grip: `Grip`, `Body`, `Barrel`, `Shroud`, `Prongs` (3 emitter prongs at 120 degrees), `Core` (the glowing chamber), `Rings`, `Sight`, `Vents`. Smooth shapes come from revolved profiles (barrel, rings, core) and bevelled boxes (body, grip), each with normals; about 3.5 long, 1.2 tall, under 10 000 triangles in total.
- The owner imports it once (File, Import 3D, `portal_gun.obj`, units studs, as one Model), and puts the Model into `ServerStorage` named `PortalGunMesh` (`design/build-checklists.md` 4.5d). The test agent never uploads.
- `SetupPlace.luau`: when `ServerStorage.PortalGunMesh` exists, the `Lens` tool is built from clones of its MeshParts (an invisible unrotated `Handle` at the grip, every MeshPart welded to it, turned 180 degrees if the importer put the barrel on +Z, Massless, CanCollide, CanTouch and CanQuery false; Body, Shroud and Grip Metal, Prongs and Rings Metal in `SolaraEmber`, Core Neon, Sight and Vents SmoothPlastic). Without it, the M20 gun of parts stays. A `Muzzle` Attachment sits at the barrel tip in both cases.
- `WorldClient.client.luau`, the gun feel (all client-side and cosmetic; the server rules in 2.14 do not change): the viewmodel (M19's `Camera.LensView`) gets a **raise** on equip (from 1 stud below to its spot in 0.25 s), **sway** (it lags the camera turn by a spring, at most 4 degrees), **bob** (while walking, 0.05 studs up and down at 2 steps per second), **recoil** on a shot (0.3 studs back and 5 degrees up, back in 0.2 s), a **muzzle flash** (a Neon sphere and a PointLight in your world's colour for 0.06 s), a **bolt** (a Neon part with a Trail flying from the muzzle to the aimed point at 400 studs per second) and an **impact** (a burst of 20 particles in your world's colour where the bolt lands; grey and only 8 when the server refuses the portal). A client-side `PortalCooldown` (0.6 s) matches the server's, so a click during it does nothing.
- Sounds: new `src/tools/make_sfx.py` (stdlib only, fixed seed) writes `assets/audio/gun_fire.wav`, `portal_open.wav`, `gun_denied.wav` (mono, 44.1 kHz, under 1 s). The owner uploads them. `SetupPlace` gets `SFX` ids, 0 until uploaded, and makes `SfxGunFire`, `SfxPortalOpen` and `SfxGunDenied` only when the id is set (no Sound and no error while 0).
Examples: equip -> the gun rises into the bottom right of the view; click a lens wall in Day -> recoil, a gold flash, a gold bolt flies to the wall, sparks, and the portal appears; click plain rock -> the same shot, but grey sparks and "Portals only stick to lens walls"; two clicks 0.2 s apart -> one shot.
Check: `python -I src/tools/make_gun.py` asserts the 9 objects, every face index valid, fewer than 10 000 triangles, and prints the bounding box (about 1.2 by 1.6 by 3.5); `make_sfx.py` asserts 3 WAVs under 1 s; `src/tools/M23Check.luau` (during Play, Lens level) prints PASS or FAIL: the tool has a `Muzzle` attachment; with the mesh gun (the tool's `Barrel` is a MeshPart) every tool part except `Handle` is a MeshPart welded to `Handle` (SKIP while it is missing); one scripted shot makes a bolt in `Camera` within 0.1 s and moves `Camera.LensView` at least 0.2 studs back within 0.05 s, and it is back within 0.05 studs after 0.4 s; two shots 0.2 s apart make one bolt; `M16Check`, `M17Check`, `M19Check` still pass.
Status 24 Nov 2026: DONE apart from the sounds. The owner asked the agent to import the mesh: imported with Studio's 3D importer (studs, 9 MeshParts, uploaded to the owner's account), saved as `ServerStorage.PortalGunMesh`. The importer turned it round (barrel on +Z), so `SetupPlace` turns it back and uses an invisible `Handle`. First import showed a see-through back (one end cap of each loft was wound inward); `make_gun.py` now asserts every edge is walked once each way, and the fixed mesh was imported again. `M23Check` 0 failed with the mesh (muzzle, mesh gun, bolt in 0.018 s, recoil 0.25 back and 0.000 after 0.4 s, cooldown); `M19Check` 0 failed; `M16Check` 0 failed. `M17Check` 1 failed: "cube off the course is home within 2 s" (home false after 2.5 s, still in Night), to look at (V35). The 3 WAVs wait for the owner to upload (4.5d).

**M24. Open islands for Levels 5 and 6 (2.16).** Built 24 Nov 2026 for Levels 5 and 6 only; Level 7 (the tower) stays as it is for now (ponytail: its island is a later milestone, M24b). 2.15's two places per island is also deferred: the ground is Terrain, shared by both worlds, and the world puzzles are in the sites. Files: `src/tools/BuildLevels.luau` (the "Levels 5 and 6" section: `ground`, `monolith`, `plate`, `cube`, `emitter`, `receiver`, `island`; ground is Terrain Rock from y -72 with Grass on the top 4 studs, on the M25 ocean), `src/tools/BuildDecor.luau` (`islandDecor`: up to 90 trees and bushes on the island grass, each at least 12 from every level part; the old Level 5 and 6 material rules removed), `src/tools/SetupPlace.luau` (`Terrain.Decoration = true`), `src/server/GameServer.server.luau` (`AnyOrder` in `setCheckpoint`), `src/shared/Shared.luau` (hints 5[1..3], 6[0..2]), `M18Check.luau` (counts: Level 5 checkpoints 4, signals 3, lens walls 10; Level 6 checkpoints 4, signals 4, lens walls 10), new `src/tools/M24Check.luau`, `design/levels/level-5-lens-workshop.md` and `level-6-mirror-works.md` (section "M24 island").

Layout (both islands, relative to the level origin): hub x -36..44 z 160..260 with `CP0_Pad` at (0, 0.5, 210); a moat z 132..160 crossed by the pair `Hub_Far` (4, 0, 112) and `Hub_Near` (4, 0, 172); the main plain x -36..372 z -120..132; site A pad `CP1_Pad` (30, 0.5, -96), B `CP2_Pad` (240, 0.5, 88) by the 20-high mesa x 316..364 z 52..124, C `CP3_Pad` (220, 0.5, -120) on its ground x 160..372 z -252..-120; towers `Tower_A/B/C` 44 tall with Neon caps and latched `Beacon_<X>`; `Bridge_Exit` x 372..404 at z -24 behind `SealGate_A/B/C` at x 380, 388, 396; `ExitPortal` (424, 4, -24) on the islet x 404..436 z -40..-8; `ShardPillar` 24 high at (150, 12, 40) with `Shard_High` on top and `Shard_Low` at (110, 0, 40).

Check: `M24Check` (edit mode, or Play before any seal opens) prints per island PASS or FAIL for: every part inside the 2.16 box and anchored (cubes apart); at most 1500 parts; ground cover at least 40 % (a 10-stud grid of downward rays from y 200, terrain or any non-hazard part, water ignored); site pads `AnyOrder` and the farthest two at least 250 apart; three Signals `L<n>_Seal<X>`, each with a plate or receiver, a latched `Beacon_<X>` and a latched `SealGate_<X>`; a ray along the exit bridge hits a `SealGate_`. Then `M18Check` passes. Not scripted (ponytail, needs the server): each site solved opens only its own gate; the owner walks each island and solves A, B and C in any order (taste). Status 24 Nov 2026: built in the place; M24Check 0 failed, M18Check 0 failed; owner walk-through pending.

**M24b. Island look (owner, 24 Nov 2026: "way too basic, just blocky", "only those dumb trees and blocks").** `BuildLevels.luau`: `ground` now only records rectangles and `sculpt(folder, origin, style)` writes each island in one `WriteVoxels` pass after its parts exist: the coast eroded by noise (inward only, so no gap narrows), rough cliffs banded in `style.strata` (Level 5 Rock/Slate/Basalt, Level 6 Basalt/Rock/Slate) under a dirt layer, gentle hills (up to about 10) away from the coast, a sandstone mesa, Pebble paths (`PATHS`, hub to each site pad and the exit bridge), a pond at `style.lake`, Grass/LeafyGrass/Ground/Rock surface mix, 30 boulder clusters; flat and whole within 10 studs of every level part. `BuildDecor.luau`: `islandDecor` places by ground material (oaks with autumn ones, birches and bushes on Grass, pines on LeafyGrass, logs and stumps on Ground, dry shrubs on Sand and the mesa) plus limestone ruins at the edges of site C, wood and stone in `Decor_Both`, at most 1350 parts per island. Leaf balls are SmoothPlastic with a shade per ball (Roblox drops PBR textures on Ball parts away from the camera, which popped). `HUDClient`: the system pointer shows only while the Menu or Finish screen is open. Check: M24Check 0 failed (Level 5: 1302 parts, 51 % ground; Level 6: 1307 parts, 55 %). ponytail: trees are part balls; mesh trees and rocks (generated like the gun) need an upload the owner approves.

**M24c. Mesh trees and rocks (owner, 24 Nov 2026: "Yes, make and upload").** `src/tools/make_nature.py` writes `assets/models/nature.obj` (13 objects: `Oak_`, `Pine_`, `Birch_` `Base`/`Trunk`/`Leaves`, `Bush_Leaves`, `Rock1` to `Rock3`; 3332 triangles). Imported with File > Import (studs, scale 1, meshes not merged, anchored; uploaded to the owner's account) and kept as `ServerStorage.NatureMeshes` (13 MeshParts). `BuildDecor.islandDecor` places clones with `mesh(parent, name, marker, base, scale, color, material, sink)`: a tree piece at `base * marker:ToObjectSpace(piece)` scaled (oak 0.65 to 1.1, pine 0.65 to 1.15, birch 0.6 to 0.9), trunks in `Decor_Both`, leaves a Day and a Night (`night()`) copy in SmoothPlastic; bushes and rocks have no marker and sit with 15 % / 30 % of their height buried. Ground also gets rocks, Sand gets rocks and olive bushes. A tree costs 3 parts (was 7 to 14). No NatureMeshes -> the part trees as before.
Check: `[BuildDecor]` Level 5 and 6 each under 800 decor parts (24 Nov 2026: 582 and 641, were 1264 and 1262) and `M24Check` 0 failed; in Play the island shows mesh pines, oaks, birches, bushes and rocks (seen 24 Nov 2026).
Levels 1 to 4 (owner, 24 Nov 2026: "Yes, all levels"): `tree(m, base, h, canopy)` places the mesh oak (`Oak_Trunk` and `Oak_Leaves` in the given world's model, scale `h * 1.17 / 21.7`) and `bush(m, base, h, leaf, firefly)` the mesh bush (scale `h / 2.7`), each turned by `turned(base)` (a yaw from its position); the part versions stay as the fallback. Decor parts: Level 1 332 -> 160, Level 2 615 -> 279, Level 4 283 -> 195 (Level 3 has no trees). M25Check and M24Check 0 failed after it; Level 1 seen in Studio.

**M24d. Island shape (owner, 24 Nov 2026: "the open world levels only got blocky terrain").** `BuildLevels.luau` `sculpt` only:
- Coast: erosion `erode = clamp01((protect - 10) / 16) * clamp01((path - 6) / 10) * (24 * big + 6 * small)` (noise scales 60 and 15), so bays and headlands up to 30 deep, still only inward and still 0 within 10 studs of a part.
- Edge voxels are part-filled: `occupancy = min(vertical fill, clamp01((coast - erode - jitter + 2) / 4))` (was all or nothing), so cliff faces are smooth, not 4-stud steps. Cliff jitter up to 9 (was 7).
- Cliff tops round off over the last 12 studs: `h -= (1 - edgeIn / 12)^2 * 8` when the column is 14 or more from a part (scaled in over 10 more). Hills up to 18 (was 14).
- Beach: a Sand and Rock shelf from 4 inside to 26 outside the coast, top `min(-53, -56 - 0.55 * out + 3 * noise)`, sinking 16 within 16 studs of the box edge (no straight cut). Its top stays under KillY -50, so a fall into the sea still respawns.
- `M24Check` ground cover now counts only hits above y -50 (KillY), so beaches do not count as ground.
Examples: the hub's west coast at x -36 is cut into a bay where it is 30 from the pad; a player who falls off the plain lands in water over sand at about y -60 and respawns; the moat (28 wide) keeps 28 at the top.
Check: `M24Check` 0 failed (ground cover >= 40 % above KillY); a camera at (2250, 30, 300) looking at (2500, -30, 0) shows no 4-stud stair steps on the cliffs and a beach at their foot (owner looks).

**M26. Switch and portal together (owner, 24 Nov 2026: "combine world switching logic in the puzzles along with teleports").** Every island site needs at least one deliberate world switch (E, or a mid-air switch) on a world-only part **and** at least one portal trip. `BuildLevels.luau` (positions relative to the level origin), hints in `Shared.Hints[5]` and `[6]`:
- **L5 A, the lookout.** `PlateSeal_A` moves from the Night stack top to `Lookout_A`, a DayOnly WoodPlanks deck 12 x 2 x 12 at (30, 9, -172) (top y 10) on `LookoutPost_A`, a DayOnly Wood post 3 x 78 x 3 at (30, -31, -172); the plate is now `"Day"` at (30, 10, -172). Route: Day portal on `A_Near`, press E, Night portal on `A_Far`, walk through: you arrive in Night on the stack, under the deck (not solid in Night). Jump (Night, 14.65 high) and press E near the top: you land on the deck in Day (2.2 mid-air switch) and press the plate. Day cannot reach the deck (no stack in Day, jump 7.27 < 10).
- **L5 B, the pen.** `Cube_B` (Day) stays at (264, 1.5, 104) inside a DayOnly Brick pen: `PenN_B`/`PenS_B` 24 x 12 x 2 at z 93 / 115, `PenW_B`/`PenE_B` 2 x 12 x 20 at x 253 / 275 (12 tall: a Day wall that stops you, 3.1). `B_Near` moves into the pen: DayOnly monolith at (258, 0, 104) facing +X. Route: Night portal on `B_Far` (mesa) in Night; walk into the pen in Night (it is not there), press E inside; Day portal on `B_Near`; pick up the cube; walk into the Day portal: you and the cube arrive in Night on the mesa; cube on `PlateSeal_B` (Night).
- **L5 C, the shutter.** `Shutter_C`, a DayOnly Brick Mover 12 x 14 x 2 at (300, 7, -207) between `C_Out` and `Receiver_C`, Signal `L5_ShutterC`, MoveOffset (0, -16, 0), MoveTime 1, Latch false: it blocks the Day beam until `PlateShutter_C` (Night, at (414, 0, -180)) is pressed. That plate is on `Islet_C` (NightOnly Basalt 12 x 2 x 12 at (414, -1, -180)) reached from the site's east shore (x 372) over two NightOnly Basalt stones 8 x 2 x 8 at (382, -1, -180) and (398, -1, -180) (gaps 6, 8, 6: they exist only in Night). Route: set the beam pair as before, switch to Night, hop the stones, stand on the plate: the shutter sinks, the beam lights the receiver, the seal latches.
- **L6 A.** `Bridge_A` becomes NightOnly Basalt (same size and place): the gap (24) is only crossed in Night, so solo you must leave your echo on the Day plate `PlateHold_A` (which lowers `Gate_A`) by switching on it.
- **L6 B, the round trip.** `Cube_B` becomes a Day cube on the mesa at (348, 21.5, 100) (was Night at (264, 1.5, 104)). Route: Night portal on `B_Near` (ground), Day portal on `B_Far` (mesa); walk into the Night portal: Day, on the mesa; pick up the cube, walk into the Day portal: you and the cube arrive in Night below; cube on `PlateSeal_B1` (Night); walk into the Night portal again: Day on the mesa; stand on `PlateSeal_B2` (Day). Both plates pressed -> `L6_SealB`.
- **L6 C** is unchanged (beam pair plus the echo on the Night plate already needs both).
- Hints: L5 [1] "Portal onto the night stack. Jump under the sun deck and press E at the top." [2] "Walk into the sun pen at night, press E inside. Day portal on its wall, then the cube." [3] "Beam pair first. Then hop the night stones east and stand on the moon plate." L6 [1] Solo "Stand on the sun plate and press E: your echo holds the gate. Cross the night bridge." [2] Solo "Night portal below, Day portal up top. Bring the sun cube down to the moon plate, go back up."
- `M18Check`: Level 5 now has 4 signals (`L5_ShutterC` added); Level 6 stays 4.
- ponytail: no scripted solve of these routes (the M24 ponytail stands); the owner plays them.
Check: `M24Check` 0 failed and `M18Check` 0 failed after the rebuild; new `M26Check` (edit mode) prints PASS for each: `Lookout_A` DayOnly with top at y 10 +- 0.1 and `PlateSeal_A` DayOnly on it; `Stack_A` NightOnly; the four `Pen*_B` DayOnly, at least 11 tall, and `Cube_B` inside them in Level 5; `Shutter_C` DayOnly, Signal `L5_ShutterC`, and a Day ray from `C_Out`'s panel along its LookVector hits `Shutter_C` before `Receiver_C`; `PlateShutter_C`, `Islet_C` and both stones NightOnly; L6 `Bridge_A` NightOnly; L6 `Cube_B` DayOnly with y > 20; and in every Level 5 and 6 site (`PlateSeal_*`/`Receiver_*` signal) every seal presser has a DayOnly or NightOnly part other than itself within 120 studs (a world piece in each site; a site is at most 120 across). Prints `[M26Check] done: N failed`.
Status 24 Nov 2026: M24d and M26 built in the place and saved; M24Check 0 failed, M18Check 0 failed (Play), M26Check 0 failed; owner play-through of the six sites pending.

**M27. First or third person (owner, 24 Nov 2026: "allow the user to switch between fpp and tpp modes").** `WorldClient` only: V (gamepad R3, no touch button) calls `setThirdPerson(not view3.on)`. First person (M19) stays the default.
- Third person (as built in M43b; until then `CameraType` Scriptable, with the camera math below): `CameraMode` Classic on Roblox's Custom camera, zoom held at 11 and the Humanoid's `CameraOffset` (2, 1.5, 0). The mouse is locked on the crosshair unless the Menu or Finish screen shows the pointer (`MouseIconEnabled`). The mouse or right stick turns the view, with pitch clamped to +-70 degrees. The camera sits at head + (2, 1.5, 11) in view space, pulled in front of the first CanCollide hit. `AutoRotate` is off and the body faces the view yaw. The body and the real gun show (`LocalTransparencyModifier` 0), with no `LensView` copy. Shots still aim at the screen centre, and the bolt leaves the real gun.
- Back to first person: Custom camera, LockFirstPerson, `AutoRotate` on, body hidden again (1).
Examples: press V on Level 5 -> you see your avatar from behind the right shoulder and can walk; V again -> first person with the gun view; open the Menu in third person -> the pointer is free.
ponytail: touch screens stay in first person; the choice is not saved between visits.
Check: `M19Check` camera mode still PASS (default first person). In Play, V gives every body part `LocalTransparencyModifier` 0 and `CameraType` Scriptable; V again gives 1 and Custom. Status 24 Nov 2026: seen in Studio Play on Level 5 both ways, walking forward in third person works; mouse turning in third person not yet tried by hand (owner).

**M28. No z-fighting (owner, 24 Nov 2026: "look how the platform texture is flickering").** Cause: two visible faces in one plane. Files: `BuildLevels` (Level 2 `SundialBridge` and `MoonBridge` 6 x 1 x 22, was 28, so the open deck spans exactly x 150..172 and 222..244 instead of overlapping each floor by 3; Level 3 `DayBridge_1`, `NightBridge_1`, `DayBridge_2` 24 x 2 x 8, was 28, exactly the chasm); `BuildDecor` (every `Turf` on a `rockUnder` islet sits 0.9 higher, top at the islet top + 0.9, so the rock's top face is inside the turf); new `src/tools/M28Check.luau`.
Examples: Level 2 at Night, sundial bridge open -> the gold deck ends in a straight line at Floor_I1, no flickering notch; a Level 1 islet -> plain grass, no grey squares flickering through.
ponytail: M28Check only looks at top faces of block Parts turned by quarter turns about Y (movers at rest and at their end pose); meshes, balls and side faces are not checked.
Check: `M28Check` in edit mode after BuildLevels and BuildDecor prints `done: 0 failed` (before the fix: 45, from the bridges and turf). It fails on two block Parts that can show in the same world (tags read up the ancestors), tops within 0.02, overlapping from above, different colour or material, with no third part covering the overlap. `M6Check` (Play) 0 failed: both Level 2 bridges open at y -0.5 and carry you. Status 24 Nov 2026: M28Check 0 failed, M24, M25, M26 0 failed, M6Check 0 failed, Level 2 bridge looked at in Play (Night), no flicker.

**M29. Lobby (owner, 24 Nov 2026: "there should be a lobby area where players can interact with each other and choose to go solo or duo"; picked: a big lobby with private runs, and a Duo pad two players stand on).**
Server kinds (`GameServer`): `reservedServer = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0` is a run server (as before M29). Any other server with `Workspace.Lobby.LobbySpawn` is a lobby server; Studio Play is one too. New `ReplicatedStorage` attribute `Phase`: `"Lobby"` or `"Run"`.
- `goToLevel(n, reason)` sets `Phase` to `"Lobby"` when reason is `"Lobby"`, else `"Run"`, before it places anyone. New `home()` returns `Workspace.Lobby.LobbySpawn` while `Phase` is `"Lobby"`, else `checkpoints[0]`. It replaces `checkpoints[0]` as the fallback in `placeAtCheckpoint`, `onCharacter`, `goToLevel` (hidden spawn) and `onPlayer` (hidden spawn). So Reset, KillY and a new character keep a lobby player in the lobby. At server start: `goToLevel(1, if lobby server then "Lobby" else "Start")`.
- While `Phase` is `"Lobby"`: `trySwitch` refuses with reason `"Lobby"` (client text "Pick Solo or Duo first"); `RequestLevel` and a Skip are refused with the toast "Pick Solo or Duo first"; the HUD hides `Timer` and `HintButton`.
- Pads (`tickLobby`, 5 times a second, only while `Phase` is `"Lobby"`): the players over `SoloPad` or `DuoPad` (`isOnPlate`) are its group. `SoloPad` needs exactly 1 and `DuoPad` exactly 2. When the group is right and unchanged for `C.LobbyCountdown` (5 s), the pad launches. The sign over the pad shows the countdown. A group of the wrong size, or a change in it, resets the count and the sign.
- `launch(group)`: in a lobby server outside Studio, `TeleportService:TeleportAsync(game.PlaceId, group, options)` with `options.ShouldReserveServer = true`. If that fails, the sign shows "Could not start, try again" for 3 s. In Studio, the run takes everyone in the server: if `#Players:GetPlayers() == #group`, then `goToLevel(1, "Start")`; otherwise the sign shows "In Studio, every test player must be on the pad".
- Back to the lobby: Menu `LobbyButton` (hidden while `Phase` is `"Lobby"`) fires the new remote `RequestLobby`. In a run server, `TeleportAsync(game.PlaceId, { player })` sends that player to a public server, which is a lobby. In a lobby server (Studio), it calls `goToLevel(1, "Lobby")`, and everyone goes back to the lobby.
- A duo's second player arrives a moment after the first. In `updateMode`, in a run server, Solo -> Duo within `C.PartnerGrace` (20 s) of the first join does not unrank the run; on Level 1 it restarts `RunStart` and `LevelStart` instead. Any later change unranks the run, as before.
- `BuildLevels`: `Workspace.Lobby` at origin (-400, 0, 0): `LobbyFloor` 96 x 2 x 96 Limestone with its top at y 0. `LobbySpawn` 8 x 1 x 8 at (0, 0.5, 30), walk-through. `SoloPad` 12 x 1 x 12 at (-20, 0.5, -20) gold and `DuoPad` 16 x 1 x 12 at (20, 0.5, -20) cyan, both solid. `SoloSign` and `DuoSign` sit over the pads at y 6, z -27, made with `sign()`. The Solo and Duo boards move here, to z -44, facing the plaza (this also settles the M10 board-placement note).
- `SetupPlace`: the remote `RequestLobby`, and the Menu button `LobbyButton` at the bottom left.
Examples:
- Studio Play with 1 player: you spawn on `LobbySpawn`, Phase is Lobby, and there is no timer. Stand on `SoloPad` for 5 s: Level 1 CP0, Phase Run, Mode Solo, the timer runs and the run is ranked. Menu -> Lobby: back on `LobbySpawn`, Phase Lobby.
- Live, 3 players in a lobby: A stands on `SoloPad` and is teleported alone after 5 s. B and C stand on `DuoPad` and are teleported together after 5 s. A fourth player who steps onto the Duo pad during the count resets it.
- In a run server, Solo -> Duo 3 s after the first join: still ranked, clock restarted. 60 s after: unranked (E5).
ponytail: the teleport, the reserved server and the 12-player cap work only once the owner publishes, so Studio tests the in-server path only. Players without a partner use the Duo pad by meeting in the lobby; there are no invites or friends lists.
Check: `src/tools/M29Check.luau` (Play, 1 player) prints `done: 0 failed` for:
- at start Phase Lobby and the character within 8 of `LobbySpawn`;
- E is refused (World unchanged after 1 s);
- `RequestLevel(3)` leaves Phase Lobby;
- KillY (y -60) respawns at `LobbySpawn`;
- 5.5 s on `SoloPad` gives Phase Run, Level 1, within 8 of `CP0_Pad`, RunRanked true;
- `RequestLobby` gives Phase Lobby and the character at `LobbySpawn`;
- 2 s on the pad and then off it does not start a run.
`M28Check` 0 failed with the lobby built. Every check that calls `TestGoToLevel` still passes: it sets Phase Run through `goToLevel`.
Status 24 Nov 2026 (Studio, 1 player): `M29Check` 0 failed (all 7 lines), `M28Check` 0 failed, `M10Check` 0 failed. `M21Check` (now started with `TestGoToLevel(1)`, header says so) has 22 FAIL lines, all from level parts: the M21 work for Levels 1 to 4 is not done, and Levels 5 to 7 are under M24. None come from the lobby.
Duo, 24 Nov 2026 (Studio, server and 2 clients, `src/tools/M29DuoCheck.luau` in the server's Command Bar): 0 failed. Both in the lobby: Phase Lobby, Mode Duo. One player on `DuoPad` for 6.5 s: still Lobby. Both on it: Run after 5.1 s, Mode Duo, RunRanked true, both 0.0 studs from `CP0_Pad`.
Not done: the teleports, which need the owner to publish and set Max players 12.

**M30. Gun skins, Portal Crates and the menu restyle (owner, 24 Nov 2026: "add cosmetic stuff, like different coloured gun, gun with special effects skins for robux microtransactions and polish the in game menus", then "implement lootboxes like it is on csgo skins"; picked: crates and direct buy, duplicates give Dust, plain colours free, a full menu restyle).**
This overrides design/monetization.md principle 1 and check F1 ("no loot boxes"). The rules below keep the crate inside Roblox's paid-random-item policy (odds shown before buying, PolicyService region block), and every crate skin can also be bought outright or crafted.
- `Shared`: new slot `Gun` (`Shared.Slots` = Flash, Outline, Trail, Lantern, Gun).
  - `Cosmetics.Gun` holds `Default`, then 5 free colours (`GunCrimson`, `GunJade`, `GunCobalt`, `GunAmber`, `GunOnyx`; field `body`), then 9 crate skins, each with a `rarity`:
    - Rare: `GunArctic`, `GunToxic`, `GunSunset`;
    - Epic: `GunSakura`, `GunEmber`, `GunFrost`;
    - Legendary: `GunGalaxy`, `GunMolten`;
    - Mythic: `GunPrism`.
  - Crate skins have `body`, `accent` (Neon) and sometimes `fx` (a particle emitter) or `prism = true` (the accent cycles the rainbow on every client).
  - `Shared.Rarities`:
    | Tier | Weight | Dust for a duplicate | Craft cost (Dust) | Price (R$) | Colour |
    | --- | --- | --- | --- | --- | --- |
    | Rare | 70 | 10 | 60 | 99 | blue |
    | Epic | 22 | 25 | 150 | 199 | violet |
    | Legendary | 7 | 60 | 400 | 399 | gold |
    | Mythic | 1 | 150 | 1000 | 799 | rainbow |
  - `Shared.rollCrate(r)`, with `0 <= r < 1`, picks a tier by cumulative weight, then a skin evenly inside the tier:
    - `rollCrate(0)` -> `GunArctic`; `rollCrate(0.6999)` -> `GunSunset`; `rollCrate(0.70)` -> `GunSakura`;
    - `rollCrate(0.95)` -> `GunGalaxy`; `rollCrate(0.99)` -> `GunPrism`; `rollCrate(0.9999)` -> `GunPrism`.
  - `Shared.crateOdds()` gives the 9 skins with `chance` = tier weight / skins in the tier (Rare 23.33 each, Epic 7.33, Legendary 3.5, Mythic 1). The chances sum to 100.
  - `Shared.canWear("Gun", id, owns, shards)`: a crate skin is wearable when `owns(id)` is true. A free colour is always wearable.
  - `Shared.dressGun(gun, id)` recolours the gun's parts:
    - body parts (`Body`, `Shroud`, `Barrel`, `Grip`, `Handle`) take `body`;
    - accent parts (`Prongs`, `Rings`, `RingBack`, `RingFront`, `Sight`) take `accent` and Neon;
    - `fx` is a `ParticleEmitter` named `SkinFx` on `Barrel`, and accent parts get the tag `GunPrism` when `prism` is set;
    - `Default` puts back the built colours and materials (kept in the attributes `BaseColor` and `BaseMaterial` the first time).
    - Dressing twice leaves one `SkinFx`.
- `C.Products.GunCrate = 0` (price R$49), and `C.Passes` gets one game pass per crate skin, keyed by its id, at its tier's price. All stay 0 until the owner makes them on the Creator Dashboard.
- `Data`: saved `gunSkins` (a set of ids) and `dust` (number), and the default `equipped.Gun = "Default"`.
- `Shop`:
  - `Shop.ownsSkin(player, id)` = owns the pass `id`, or `gunSkins[id]`. `canEquip` uses it for `Gun`.
  - `Shop.openCrate(player, r)` returns `id, duplicate, dustGained`. If the skin is new, it adds it to `gunSkins`; if it is a duplicate, it adds the tier's Dust. Either way it sets the player attributes `GunSkins` ("GunArctic,GunEmber") and `Dust`.
  - The `GunCrate` receipt: if the load failed outside Studio, `NotProcessedYet` (nothing would be saved). Otherwise `openCrate(player, Random)`, save, and `Notify "Crate" {id, duplicate, dust}`.
  - `CratesAllowed` (player attribute) = `not PolicyService:GetPolicyInfoForPlayerAsync(player).ArePaidRandomItemsRestricted`. If the call fails it is false, except in Studio, where it is true.
- `GameServer`:
  - the remote `RequestCrate` prompts the GunCrate product only when `CratesAllowed`. The server prompts, so a blocked player is never offered it.
  - the remote `CraftSkin(id)`: a crate skin not owned, with `dust >= craft cost`, takes the Dust, gives the skin and saves. Otherwise nothing happens.
  - `syncLens` and Equip `Gun` call `Shared.dressGun` on the player's Lens, so others see the skin.
  - Studio only: `TestCrate(r)` returns `openCrate(player, r)`.
- `WorldClient`: the first-person `LensView` copy is dressed after it is cloned and rebuilt when `EqGun` changes. Parts tagged `GunPrism` cycle hue (0.25 turns a second).
- Menu restyle (`SetupPlace` builds, `HUDClient` fills):
  - The Menu is 620 x 520. It has a vertical gradient, a gold rim (`UIStroke`) and a title, plus a `Backdrop` sheet that dims the game behind it. A `UIScale` tweens from 0.92 to 1 (Back, 0.18 s) on open.
  - There are four tabs: Levels, Shop, Crates and Wardrobe. The active tab is gold with ink text; the others are clear with paper text.
  - Menu buttons light their rim gold on hover.
  - Levels: 7 cards in 2 columns. Shop: one card per pass.
  - Crates: the crate card has an `OpenCrate` button "Open R$49" and a Dust line. A note replaces the button when `CratesAllowed` is false. A scrolling list shows every crate skin: its rarity colour, its chance, Owned or `Buy R$x`, and `Craft N` (greyed below the cost).
  - Opening a crate shows `Reel`: a clipped strip of 40 cards drawn with the true odds, with the result at card 34. It scrolls to the centre marker in 5 s (Quint Out), then shows "You got <name> (<tier>)!" or "Duplicate: +N Dust". Nothing on the strip is placed to look like a near miss.
  - Wardrobe: a `ScrollingFrame` with a row per slot. The swatches wrap (`UIGridLayout`), and a `GunPreview` `ViewportFrame` shows the equipped gun skin. A locked crate skin swatch switches to the Crates tab.
  - The Finish screen gets the same gradient and rim.
- Docs: in monetization.md, F1 and the store description change to "Optional cosmetics, including Portal Crates with odds shown"; MV5 notes the crate.
Examples:
- New player: `EqGun` Default. Equip `GunJade`: the Lens body turns jade for everyone. Equip `GunEmber` (not owned): refused.
- `TestCrate(0)` twice: `GunArctic` new, then a duplicate +10 Dust. Six more give Dust 70. `CraftSkin("GunToxic")` gives `GunToxic`, Dust 10. `CraftSkin("GunPrism")` with Dust 10 does nothing.
- `TestCrate(0.70)`, then equip `GunSakura`: the Lens `Barrel` and `Camera.LensView.Barrel` each have one `SkinFx`.
- A player in a restricted country sees "Crates are not available where you live", and `RequestCrate` prompts nothing. The skins still show Buy and Craft.
ponytail: no trading and no market (that is what turned CS skins into gambling). Dust is not sold. The odds are fixed and the same for everyone.
Check: `src/tools/M30Check.luau` (Play, 1 player) prints `done: 0 failed` for:
- `Shared.selfTest` (the rollCrate and crateOdds examples, odds sum 100);
- a free colour equip, with the Lens `Barrel` colour = `GunJade` body after `TestGoToLevel(5)`;
- a locked equip refused;
- the TestCrate duplicate, Dust and craft lines above;
- a craft refused below cost;
- Sakura `SkinFx` on the tool and on the view;
- `TestBuy("GunCrate", id)` granted once for a repeated id;
- the Reel shown with the result text;
- Crates tab: 9 skin rows whose chances sum to 100.0;
- `CratesAllowed` false (set on the client) hides `OpenCrate`;
- 4 tabs, with the active tab gold;
- the Menu's `UIScale.Scale` is 1 after 0.4 s open.

Status 24 Nov 2026 (Studio, 1 player): `M30Check` 0 failed (all 13 lines). Regression with the restyled Menu: `M29Check`, `M10Check` and `M11Check` (now counting 36 swatches inside cards and the scrolling list) all 0 failed. Checked by eye: Sakura on the first-person gun, the reel landing on its result, the Crates list and the Wardrobe gun row and preview.
Not done (owner, on the Creator Dashboard after publishing): the `GunCrate` product (R$49) and the 9 skin passes (Rare R$99, Epic R$199, Legendary R$399, Mythic R$799), with their ids put in `Shared.C`. Until then Open and Buy only warn. Also not done: a real `PolicyService` answer (Studio assumes crates are allowed).

**M30b. Skin preview, Inspect and 13 more skins (owner, 24 Nov 2026: "it should also show them the preview of the wardrobe item to immerse them and they can also preview the locked items, add like 10-15 more take inspiration from csgo valorant skins").**
- 13 new crate skins, original names with tactical, tiger, galaxy, fade and neon-tech styles:
  - Rare: `GunCarbon`, `GunTiger`, `GunUrban`, `GunMint`;
  - Epic: `GunNeon` (Neo Tokyo), `GunTempered`, `GunVenom`, `GunCircuit`;
  - Legendary: `GunWyrmfire`, `GunSunfade`, `GunRonin`;
  - Mythic: `GunVoid`, `GunCrown`.
  That makes 22 crate skins: Rare 7 (10% each), Epic 7 (3.14%), Legendary 5 (1.4%), Mythic 3 (0.33%). Each gets its own pass id key in `C.Passes`.
- New skin fields:
  - `bodyMaterial` (default the built material) and `accentMaterial` (default Neon);
  - `cycle = { colours }` with `cycleOn = "body"` or `"accent"`. Those parts get the tag `GunCycle` and the attribute `CycleSkin`, and every client blends them through the colours, one per second.
- `rollCrate` examples:
  - `rollCrate(0)` -> `GunArctic`; `rollCrate(0.6999)` -> `GunMint`; `rollCrate(0.70)` -> `GunSakura`;
  - `rollCrate(0.95)` -> `GunWyrmfire`; `rollCrate(0.99)` -> `GunPrism`; `rollCrate(0.9999)` -> `GunCrown`.
  - `crateOdds()` has 22 rows that sum to 100.
- Wardrobe preview (`HUDClient`): `GunPreview` shows `previewId`, which is the Gun swatch under the mouse, else the last one clicked, else `EqGun`.
  - Clicking a locked gun skin previews it; it no longer switches tabs.
  - Under the preview, `PreviewNote` reads "<name>  <tier>  Owned", or "<name>  <tier>  Locked: crate, Craft N or R$x". A free colour reads "<name>  Free".
  - `InspectButton` (on the preview) inspects `previewId`. `GetButton` (only when locked) switches to the Crates tab.
- Inspect: `inspect(id)` hides the Menu and shows `InspectBar` (name in its tier colour, the same status text, and a `BackButton` with `Modal`). It puts a dressed copy of `GunPreview` in `Camera.Inspect`, 1.1 x its longest side in front of the camera. The copy turns 0.2 turns a second on Y with a 15 degree tilt, and its particles show, because it is in the world. The player attribute `Inspecting` makes `WorldClient` hide the first-person gun. Back destroys the copy and reopens the Menu on the tab it came from.
- Inspect is also opened by a skin's name in the Crates list, and by an `Inspect` button beside `Nice!` once the reel lands.
- Reel cards (owner: "the cases should also have previews of the skin instead of the names when its opening"): each of the 40 cards is a `ViewportFrame` holding a dressed copy of `GunPreview`, seen side-on. Its background is the card colour tinted 25% toward the tier colour, with an 8 px tier-colour band at the bottom and a tier-colour rim.
- Palette (owner: "dont use purple colour in menus and other stuff"):
  - `UiInk` `#15171C` (HUD panels, fade, ink text);
  - Menu and Finish gradient `#2A2F38` to `#111317`; cards `#242830`; reel window `#0C0E11`;
  - Epic tier `#36D399`. The fallback gun grip is `#2A2D33`.
  - Galaxy, Neo Tokyo, Venom, Sunfade and Void lose their purples (navy and cyan, near-black, dark green, pink-orange-gold, black with red and cyan).
  - The Night world's `LunaraViolet` set pieces, the Night laser, `OutlineLilac` and `TrailMoondust` are world and cosmetic art, not menus, and are left as they are.
- Not previewed: Flash and Lantern looks, which are still not drawn in the game (M11 ponytail). Outline and Trail swatches already show their colours.
Check: `src/tools/M30Check.luau` prints `done: 0 failed`, with these changes:
- the selfTest uses the new examples;
- Crates lists 22 rows summing to 100 (within 0.1);
- clicking (`TestPreview` attribute) the locked `GunCrown` puts its body colour on the `GunPreview` model's `Barrel` and its name in `PreviewNote`, while `EqGun` is unchanged;
- `TestInspect = "GunWyrmfire"` gives `Camera.Inspect` with one `SkinFx` on `Barrel`, `InspectBar` shown and the Menu hidden. `TestInspect = ""` removes it and shows the Menu again.
- the reel has 40 cards, all gun previews, and card 34 wears the won skin's body colour.
`M11Check` counts 49 swatches.
Status 24 Nov 2026 (Studio, 1 player): `M30Check` 0 failed (all 18 lines). `M29Check`, `M10Check` and `M11Check` (49 swatches) 0 failed. Checked by eye: the graphite Menu, Inspect of Void, and the reel landing on gun cards (cards draw within about 1 s of the spin starting, then stay drawn).

**M31. Login rewards, Sparks, the Spark Crate, firing effects and the wheel** (owner, 24 Nov 2026).
Owner's words: "at end of every 7th 14th and 21st login give players either a gun skin, or a special gun firing effect, add a spin a wheel too whose top prize would be a custom mythic item, users can watch an ad to earn a spin and everyone gets a free spin daily, getting the mythic skin or the bullet firing effect chance would be 0.05 percent, also if the players invite their friends to play the game they earn a spin if they join, also for rest of dailys give small amount of premium currency to players like every 3 days they could open one crate from the login rewards, and they also get reward for clearing levels and collecting star shards but it has a daily cap of amount no more than 5 crates".
Owner's choices, 24 Nov 2026:
- consecutive login days in a 21-day cycle;
- the currency has "a few high tier items that u can make right now in them so players are motivated to grind, more portal gun bullet effects please and skins". The currency is never sold for Robux, so a Spark Crate is a free random item, allowed in every region.
- milestones: day 7 a skin, day 14 a firing effect, day 21 an exclusive;
- an invite gives both players a spin, once per friend.

Days are UTC days, `today = os.time() // 86400`.

Constants (`Shared.C`):
- `DailySparks = 40`, `SparkCrateCost = 120` (one crate every 3 days of logins);
- `LevelSparks = 30` (each level completed, by every player present), `ShardSparks = 60` (a Star Shard collected for the first time);
- `PlaySparksCap = 600` (levels plus shards a day, 5 crates);
- `AdSpinsPerDay = 5`, `InviteSpinsPerDay = 5`, `StreakDays = 21`;
- `Products.AdSpin = 0` (the developer product a rewarded video ad grants).

Sparks (`data.sparks`, attribute `Sparks`) are the earned currency, spent only on the Spark Crate.

Firing effects: a new slot `Shot` in `Shared.Slots`.
- Fields: `trail = { from, to }` colours, `life` (trail seconds), `width`, `size` (bolt ball), optional `sparkle = { colors, rate, size }` and `cycle` (trail colours cycling).
- The bolt's core keeps the world colour (`C.PortalColor`), so Day and Night shots still read apart. The impact sparks are unchanged.
- The bolt is drawn only on the shooter's screen, as since M23. `Shared.drawBolt(from, to, colour, shotId, landed)` draws it for `WorldClient` and for Inspect.
- 11 effects, none purple:
  - Rare (Spark): `ShotEmber`, `ShotFrost`, `ShotToxic`, `ShotGilded`;
  - Epic (Spark): `ShotComet`, `ShotSakura`, `ShotNeon`;
  - Legendary (Spark): `ShotDragon`, `ShotAurora`;
  - Mythic: `ShotSupernova` (Spark) and `ShotEclipse` (wheel only).

New gun skins:
- Legendary (Spark): `GunAurora`, `GunObsidian`;
- Mythic (Spark): `GunStarforged`, `GunSolarFlare`;
- Legendary: `GunDawnbreaker` (login day 21 only);
- Mythic: `GunEclipse` (wheel only).

Sources:
- An item with `source` ("spark", "login" or "wheel") is never in the Robux Portal Crate. The Portal Crate's 22 skins, odds and `rollCrate` examples are unchanged.
- Owned ids of both slots live in `data.gunSkins` (attribute `GunSkins`).
- Only Portal Crate skins can be crafted with Dust; `Shop.craft` refuses an item with `source`.

The Spark Crate is the items with `source = "spark"`, Gun before Shot. It uses the same tier weights (70 / 22 / 7 / 1), and a duplicate gives the tier's Dust.
- `Shared.rollCrate(r, "Spark")`:
  - `0` -> `ShotEmber`; `0.70` -> `ShotComet`; `0.92` -> `GunAurora`;
  - `0.99` -> `GunStarforged`; `0.9999` -> `ShotSupernova`.
- `Shared.crateOdds("Spark")` has 14 rows summing to 100.

Login: `Shared.loginStep(lastDay, streak, today) -> (streak, newDay)`.
- Examples:
  - `(0, 0, 100) -> (1, true)`; `(99, 6, 100) -> (7, true)`; `(100, 7, 100) -> (7, false)`;
  - `(98, 7, 100) -> (1, true)` (a missed day resets); `(99, 21, 100) -> (1, true)` (the cycle restarts).
- `Shared.loginReward(day)`: 7 -> "skin", 14 -> "shot", 21 -> "exclusive", any other day -> "sparks".
- What each reward gives:
  - "sparks" gives `DailySparks`.
  - "skin" gives a random Rare or Epic Portal Crate skin not owned.
  - "shot" gives a random Rare or Epic Spark effect not owned.
  - "exclusive" gives `GunDawnbreaker`.
  - When nothing is left to give, the reward is 120 Sparks.
- Runs once when the data loads, and shows as a toast, for example "Day 7: Carbon!".

Wheel: `Shared.Wheel` has 8 segments, clockwise from the top. The weights are in percent and sum to 100.

| # | Prize | Weight |
| --- | --- | --- |
| 1 | 15 Sparks | 30 |
| 2 | 40 Sparks | 22 |
| 3 | 20 Dust | 18 |
| 4 | 120 Sparks | 12 |
| 5 | 60 Dust | 8 |
| 6 | Spark Crate (opened free) | 6.95 |
| 7 | Shot effect (a Rare Spark effect not owned, else 120 Sparks) | 3 |
| 8 | ECLIPSE | 0.05 |

- The ECLIPSE segment gives `GunEclipse` or `ShotEclipse`, half and half, whichever is not owned. If both are owned it gives 150 Dust.
- `Shared.rollWheel(r)`: `0` -> 1, `0.2999` -> 1, `0.30` -> 2, `0.9994` -> 7, `0.9995` -> 8.

Spins:
- One free spin a UTC day (`data.freeSpinDay ~= today`, attribute `FreeSpin`), used before banked spins (`data.spins`, attribute `Spins`).
- Banked spins come from three places:
  - an ad: the `AdSpin` receipt (`ProductPurchaseChannel` AdReward), at most `AdSpinsPerDay`. `WatchAd` shows the ad only while `CratesAllowed`, under the cap, with the product id set.
  - your own first join through a friend's invite (`GetJoinData().ReferredByPlayerId`, only when no data was saved before): +1 for you.
  - each friend joining for the first time: +1 for the inviter, at most `InviteSpinsPerDay`. If the inviter is in another server, the spin waits in the DataStore `Referrals_v1` (key `r_<userId>`) until their next join.

Play Sparks: `Shared.sparksCapped(earnedToday, amount, cap)`.
- `(0, 30, 600) -> 30`; `(590, 30, 600) -> 10`; `(600, 60, 600) -> 0`.
- The attribute `PlaySparksLeft` shows what is left today.

Files:
- `src/server/Rewards.luau` (new module), `Data` (new fields), `Shop` (`openCrate(player, r, crate)`, `AdSpin` receipt, craft refusal), `GameServer` (hooks and remotes), `SetupPlace` (tab and remotes), `Shared`, `HUDClient`, `WorldClient`.
- New remotes: `SpinWheel`, `OpenSparkCrate`, `WatchAd`.
- The Studio-only `TestRewards` RemoteFunction takes these actions:
  - `login(dayOffset, streak)`;
  - `spin(r)`;
  - `spark(r)`;
  - `invitee(id)`;
  - `inviter()`;
  - `play(amount)`;
  - `sparks(n)`.

Menu: a fifth tab, `Rewards`. Tabs are 110 wide and 118 apart.
- Left column:
  - the wheel (`Wheel`, 8 `Segment<n>`), a gold pointer, then `SpinButton` ("Free spin" / "Spin (N)" / "No spins");
  - `AdButton` ("Watch an ad: +1 spin", shown only when an ad is available, and never where crates are not allowed);
  - `InviteButton` ("Invite friends: +1 spin each"). It opens Roblox's invite prompt.
- Right column:
  - `SparkCard`: Sparks, "Open Spark Crate (120)", tier odds, and how Sparks are earned with today's cap left;
  - `LoginCard`: "Day N of 21" and 21 `Day<n>` cells. Past days are gold and today is rimmed; days 7, 14 and 21 read Skin, Shot and Excl.
- The wheel turns 4 s (Quint) to the won segment, then `WheelResult` shows the prize. A Spark Crate, from the button or the wheel, plays the reel; Shot cards show a glowing streak.
- Wardrobe: a Shot section with swatches in the trail colour.
  - Hovering or clicking a Shot swatch previews its streak in front of the gun.
  - Inspect of a Shot fires its bolt past the turning gun every 0.8 s.
  - The status lines read:
    - "Locked: Spark Crate", for Spark items;
    - "Locked: login day 21", for `GunDawnbreaker`;
    - "Locked: wheel jackpot", for the ECLIPSE items.
  - `GetButton` leads to the Rewards tab for these.

Check: `src/tools/M31Check.luau` prints `done: 0 failed`. Its PASS lines:
- `Shared.selfTest`, with all the examples above, the wheel weights summing to 100, and the Spark odds summing to 100.
- `login(-1, 6)`: day 7, and a Rare or Epic Portal skin added. `login(-1, 13)`: day 14, a Rare or Epic Spark effect added. `login(-1, 20)`: day 21, `GunDawnbreaker` owned. `login(-1, 21)`: day 1 and +40 Sparks. `login(0, 5)`: streak 5, nothing given. `login(-2, 9)`: day 1.
- `play(1000)` gives what is left of 600, then `play(30)` gives 0, and `PlaySparksLeft` is 0.
- With 120 Sparks, `spark(0.99)` gives `GunStarforged` and leaves 0 Sparks; `spark(0)` with 0 Sparks is refused.
- The free spin `spin(0)` gives segment 1 and +15 Sparks, and `FreeSpin` becomes false. A second spin with 0 banked is refused.
- `invitee` gives `Spins` 1, then `spin(0.9995)` gives segment 8 and `GunEclipse` or `ShotEclipse` owned.
- `inviter` six times gives 5 spins and one refusal.
- `TestBuy("AdSpin")` gives `PurchaseGranted` and +1 spin.
- Equip `ShotEmber` (owned through `spark(0)`) gives `EqShot` `ShotEmber`. `Shared.drawBolt` with `ShotEmber` gives a `Bolt` whose Trail starts at Ember's colour.
- `TestMenu = "Rewards"` shows the page with 21 Day cells and 8 Segments. The wheel's `WheelResult` names the won prize within 6 s of a spin.
- `TestPreview = "ShotSupernova"` gives a PreviewNote with "Supernova" and "Spark Crate".
`M11Check` counts 67 swatches. `M30Check`, `M10Check` and `M29Check` stay at 0 failed.
Added while testing, 24 Nov 2026:
- Sparks from play show as a gold `SparkPop` label under the toast (Notify "Sparks"), so "Star Shard found!" and the level banner stay as they were (`M10Check` caught the toast being replaced).
- The reel draws only the cards inside its window (`face.Visible`); 40 gun ViewportFrames at once stuttered at 30 fps (owner).
- A first join (`data._new`) is not saved until `Rewards.onLoad` has seen it, so an autosave cannot keep the flag and grant the invite spin twice.
Status 24 Nov 2026 (Studio, 1 player): `M31Check` 0 failed (all 18 lines, run twice on fresh Plays). `M30Check`, `M29Check`, `M10Check` and `M11Check` (67 swatches) 0 failed. Checked by eye: the Rewards tab (wheel, Spark card, 21 day cells). Not testable in Studio: real rewarded ads (needs the `AdSpin` product id and Roblox serving ads), invites across servers (`Referrals_v1` needs a published place).

**M31a. Hints that fit, and the Portal Gun by name** (owner, 24 Nov 2026: hint boxes "not filling up the hints"; the HUD "shows lens instead of portal gun").
- The toast (`StarterGui.HUD.Toast`, also the hint box) is 520 wide, `TextWrapped`, `AutomaticSize` Y from 44, padded 14 / 8. Hints run to 93 characters; at 420 x 44 unwrapped they ran out of the box.
- The tool is `ServerStorage["Portal Gun"]` (was `Lens`; SetupPlace renames an old one), so the hotbar reads "Portal Gun". Every `FindFirstChild("Lens")` in GameServer, WorldClient and the checks follows. Not changed: the owner's untracked `src/tools/L5Beats.luau` and `L6Beats.luau` still look for "Lens".
- Level 5's first hint reads "Press 1 for the Portal Gun." (level-5-lens-workshop.md section 9 too).
- Check: `M31Check` line "the longest hint fits the toast" (93 chars, `TextFits` true, box 520 x 60). Seen by eye: the hotbar slot reads "Portal Gun". Status 24 Nov 2026: `M31Check` 0 failed.

**M31b. Legendary and Mythic extras** (owner, 24 Nov 2026: "be more creative for legendary and mythic finishes and gun firing effects"). `Shared` table `EXTRAS`, merged into the Gun and Shot items: Legendary and Mythic guns get `aura` (a ParticleEmitter `SkinAura` on the biggest body part) and `glow` (a PointLight `SkinGlow` on the Barrel); Legendary and Mythic shots get `helix`, `wave`, `rings`, `arcs` and `burst` in `Shared.drawBolt`. Check: `Shared.selfTest` asserts every Legendary and Mythic item has one; `M31Check` lines "Eclipse gun has aura and glow" and "Mythic shots draw their extras".

**M32. Mythic gun models and signature shots** (owner, 25 Nov 2026: Mythics "take inspiration from the most premium skins in valo and cs2, maybe a new model for some skins", then "make gun shot effects for these mythic finishes then start building them"). Mockups: the Armory Mockups canvas, boards "Mythic finishes" and "Mythic signature shots" (sources in `design/cosmetics/mockup-src/`). No uploads: every model is Roblox parts.
- `Shared.SkinModels[gunId]` for the six Mythic guns (`GunCrown` hand-cannon, `GunStarforged` wand, `GunPrism` crystal gun, `GunVoid` singularity, `GunSolarFlare` sun cannon, `GunEclipse` blade-gun): `grip` and `muzzle` points and `parts` rows, drawn side-on in the mockup's units (80 to a stud, x forward, y down). A row is `{ shape, x, y, length, height, thickness, colour, material, opts }`; `opts` may hold `rot` (degrees), `off` (sideways), `transparency`, `reflect`, and `anim` = `{ pivot = {x, y}, spin = Vector3 (degrees a second), bob = Vector3 (studs), phase }`.
- `Shared.skinPoint(model, x, y, off)` -> the Handle-space Vector3: `(off / 80, (grip.y - y) / 80, (grip.x - x) / 80)`. Example: Crown (grip 101, 150), muzzle (340, 62) -> (0, 1.1, -2.9875).
- `Shared.dressGun(gun, id)` keeps the M30 recolour, then for an id with a model: hides the gun's own parts (`Transparency` 1, the old value kept in attribute `BaseTransparency`), and builds a Folder `SkinModel` of parts placed from the Handle. On a tool (Handle not anchored) each part has a `Weld` `SkinWeld` (Part0 the Handle, C0 its rest pose); on anchored copies (LensView, Inspect, Wardrobe, reel cards) the parts are anchored and placed. Dressing with a plain id removes `SkinModel` and restores `BaseTransparency`. It returns the model's muzzle in Handle space, or nil.
- Parts with `anim` get tag `SkinAnim` and attributes `Rest` (CFrame), `SpinPivot`, `Spin`, `Bob`, `Phase`. `Shared.skinPose(rest, pivot, spin, bob, phase, t)` -> `CFrame.new(bob * sin(pi * t + phase)) * pivot * rotation(spin * t) * pivot:Inverse() * rest`. Example: rest at (0, 0, -1), pivot (0, 0, 0), spin (0, 90, 0), bob 0, phase 0, t = 1 -> position (-1, 0, 0) within 0.001. WorldClient poses every `SkinAnim` part each frame: `SkinWeld.C0` on a tool, `CFrame` on an anchored copy.
- Each Mythic gun has `shot`, a key of `Shared.Signature`: `SigRoyalDecree` (Crown), `SigStarfall` (Starforged), `SigRefraction` (Prism), `SigEventHorizon` (Void), `SigCoronalMass` (Solar Flare), `SigTotality` (Eclipse). `Shared.firedShot(gunId, shotId)` -> the gun's `shot` if it has one, else `shotId`. Examples: `("GunCrown", "ShotEmber")` -> `"SigRoyalDecree"`; `("GunJade", "ShotEmber")` -> `"ShotEmber"`; `(nil, nil)` -> nil. WorldClient fires `firedShot(EqGun, EqShot)`; Inspect on a Mythic gun fires its signature every 0.8 s. A signature is not a Shot item: it is never in a crate, the Wardrobe Shot list or `canWear`.
- `Shared.drawBolt` looks up `Shared.Signature[shotId]` first. New keys: `core` (the bolt's colour, instead of the world's), `bits` (parts that ride the bolt and turn round its flight line), `drops` (a star left every `every` studs, joined by a fading line when `link` is set), `spectrum` (a white line to `split` of the way, then one curved line per colour round the flight line to the target), and on landing `implode` (a ball shrinking to nothing, then the shock), `shock` (a disc growing and fading, facing the shooter), `spray` (`count` particles emitted at the hit) and `crown` (a Neon crown of 5 points facing the shooter, 0.5 s). Edge cases: a 0-length shot (from == to) lands at once and still plays its landing effects; `bits` are gone when the bolt lands.
- The LensView hides the real tool's descendants (was children), so the `SkinModel` does not show under the first-person view. The LensView's muzzle flash and bolts start at the model's muzzle (`dressGun`'s return), not the Portal Gun's.
Check: `src/tools/M32Check.luau` (Play, 1 player, Command Bar) prints `done: 0 failed`. Its PASS lines:
- `Shared.selfTest` (adds `skinPoint`, `skinPose` and `firedShot` examples above, and: every Mythic gun has a model of at least 12 parts within 4.5 studs of the Handle and a `shot` in `Signature`).
- A GunPreview copy dressed `GunCrown`: `SkinModel` has the rows' part count, `Body.Transparency` 1, the return is (0, 1.1, -2.9875); dressed `GunJade` after it: no `SkinModel`, `Body.Transparency` back to its `BaseTransparency`.
- After `TestGoToLevel(5)`, `TestCrate(0.9999)` (GunCrown) and Equip Gun `GunCrown`: the tool `Portal Gun` has a `SkinModel` whose parts each have a `SkinWeld` with Part0 the Handle.
- With the tool equipped: `Camera.LensView` has a `SkinModel`; a `SkinAnim` part of it moves at least 0.01 studs relative to the Handle in 0.3 s.
- `tool:Activate()` makes a `Bolt` in the camera whose Color is Royal Decree's `core` (FFD24A).
- `drawBolt` with each signature: the bolt's Color is its `core`; Starfall's bolt carries 4 `BoltBit` parts; Refraction makes at least 6 `BoltLine` parts at once; Royal Decree leaves a `BoltCrown` part 0.1 s after it lands; Event Horizon's `BoltFlare` exists 0.1 s after it lands.
`M31Check`, `M30Check`, `M10Check` and `M11Check` stay at 0 failed. Seen by eye: each of the six models in the Wardrobe, Inspect and in hand, and each signature shot hitting a wall.
Added while testing, 25 Nov 2026: the Crown's black slide and grip lost `reflect` (the sky made them read yellow in first person); the check waits a frame before counting `BoltBit` (ChildAdded is deferred).
Status 25 Nov 2026 (Studio, 1 player): `M32Check` 0 failed (13 lines), `M31Check` 0 failed (20 lines), `M30Check` 0 failed (17 lines). Not re-run: `M10Check`, `M11Check`. Owner, same day: the part-built models "are looking cheap in game", so M33 replaces them with meshes.

**M36. Lens walls, portals and the Dawn Gate** (owner, 25 Nov 2026: "the portal wall thingy looks cheap make these portals more realistic and the end point where the level clears it looks so low quality", then "Build all three" on the World Mockups canvas, boards "Lens walls", "Portals" and "Level exit"). No uploads, no new remotes, no server change: the touch areas (8 x 8 panel, 4 x 7 portal, 2 x 8 x 8 exit) keep their size, place and tags. Files: `BuildLevels` (parts), `WorldClient` (guis, colours, animation), `src/tools/M36Check.luau`.
- Lens walls, `BuildLevels`. `monolith` and the two Level 7 free panels (`L5_PerchLens`, `L5_DaisLens`) call `lensTrim(folder, panel, name, tags)`: the panel becomes `Glass`, Color 2A1C0A, Reflectance 0.2; three Metal parts `Frame_<name>_T` (9.2 x 0.6 x 2.4 at panel space (0, 4.3, 0)), `_L` and `_R` (0.6 x 8.6 x 2.4 at (-4.3, 0.3, 0) and (4.3, 0.3, 0)), Color C99A3E, tags the panel's world tags plus `LensTrim`. `monolith` also adds `Cornice_<name>` (13 x 0.6 x 3.6 on the slab top) and `Gable_<name>_L`, `_R` (6.9 x 0.9 x 3, turned +15 and -15 degrees, meeting 1.75 above the cornice), slate, the slab's tags. Example: `monolith(LW, OW, "Hub_Near", ...)` -> `Mono_Hub_Near`, `Panel_Hub_Near` (Glass), `Frame_Hub_Near_T/_L/_R`, `Cornice_Hub_Near`, `Gable_Hub_Near_L/_R`: 8 parts, was 2.
- Lens guis, `WorldClient.dressLens(panel)`, run on every `PortalWall` part at start, before the first `track` pass (so 2.1 hides the guis with their wall). `LensGui` (SurfaceGui, Front, FixedSize 400 x 400, LightInfluence 0): `Glass`, `Ring1`..`Ring4` (circles of 0.29, 0.52, 0.77 and 1.02 of the face), `Sun` (ring and 8 rays), `Moon` (a crescent: a ring stroke with a gradient), `Gem1`..`Gem4` and `Sweep`. A panel not named `Panel_*` (no slab) also gets `LensGuiBack` on its Back face. A `Panel_<name>` gets `SteleGui` (parented to the panel, Adornee `Mono_<name>`, Front) with an `Emblem` (sun or moon) and a `Runes` band above the frame.
- World colours, `WorldClient.styleLens(world)` from `applyWorld`. Day: panel 2A1C0A, `LensTrim` C99A3E (brass), rings FFD88A, glyph FFD36B, runes F2B53A, `Sun` shown. Night: panel 06202C, `LensTrim` A7B4C0 (pewter), rings 9FF3F6, glyph 9FF3F6, runes 5CE1E6, `Moon` shown. Every element that takes a colour has attribute `Paint` (`glass`, `ring`, `glyph`, `rune`, `carve`).
- Aim: while the `Portal Gun` is held, the `PortalWall` under the crosshair (`aimRay`) has its lens guis lit: Brightness 2.5, rings colour FFE7A8 (Day) or DFF9FF (Night), ring Transparency 0. Off the wall: Brightness 1, ring Transparency 0.65. Example: crosshair on `Panel_Hub_Near` -> its `LensGui.Brightness` 2.5; crosshair on the sky -> 1. `Sweep` crosses each lens every 5.5 s.
- Portals, `WorldClient.dressPortal(part)`, called by `track` for a part tagged `Portal` before it collects the effects. The part gets `LocalTransparencyModifier` 1 (aim still skips it: CanQuery false). The lens is the overlap of two circles of radius 406.25 whose centres are 412.5 apart: 400 wide and 700 tall, half-width `lensHalf(y) = sqrt(406.25^2 - (y - 350)^2) - 206.25` (0 at y 0 and 700, 200 at 350). Seen in Studio: a SurfaceGui does not mask CanvasGroups with UICorner, so `PortalGui` (Front, FixedSize 400 x 700, LightInfluence 0, Brightness 2, ClipsDescendants) holds `Root` (UIScale `Open`, 0 -> 1, Back easing, 0.25 s, and a white `Flash` growing to 380) -> `View` (400 x 700, attribute `Shows`), built from 4-pixel rows: `Sky` rows from `200 - h` to `200 + h` with `h = min(lensHalf(y), lensHalf(y + 4))`, coloured down the sky, and `Hill` rows (each hill circle cut to the row). A Day portal shows Night (sky 081A30, 1D4170, 060C18; hill 0B1426; 16 stars, moon at (265, 175), two pillars and a broken lintel); a Night portal shows Day (sky 9FD3F1, E3EEDC, F6E3B9; hills 9BBD86 and 7DA35A; sun at (130, 180)). The scenery lies inside the lens. `Swirl1` (300) and `Swirl2` (200) turn. In `Root`: `GlowA`, `GlowB` (26 px strokes in the portal colour) and `RimA`, `RimB` (7 px, FFF6DC for Day, EAFFFF for Night), each circle inset by its stroke; the face clip leaves only each circle's edge of the lens. Also a `PortalLight` (PointLight, Range 12, the portal colour) and `Motes` (embers rising by Day, frost drifting by Night). `LensGui`, `LensGuiBack`, `SteleGui`, `KeyGui` and `RuneGui` also clip.
- Dawn Gate, `BuildLevels.dawnGate(folder, exit)` for every `Exit` part (Levels 1 to 7): Model `DawnGate` in the level folder, front looking -X (every exit is approached from -X), centred on the exit's bottom. Parts (15): `Gate_BaseL/R`, `Gate_PillarL/R` (2.4 x 10 x 1.6 limestone at across -5.2 and 5.2, inner faces 4 from the middle, so the 8-wide exit fits between), `Gate_BandL1/L2/R1/R2` (brass), `Gate_CapL/R`, `Gate_Lintel` (13.6 x 1.4 x 2.2), `Gate_GableL/R`, `Gate_Keystone` (brass Cylinder on the lintel front, SurfaceGui `KeyGui` with a turning `Spin`: sun and moon) and `Gate_Dais` (9 wide disc, not solid, `RuneGui` with a turning `Spin`). On the dais: `SkyBeam` (Beam from `BeamBase` 15 up, above the gable, to `BeamTop` 300 above that; seen in Studio, a beam from the ground bloomed white through the doorway; no texture, LightEmission 1, Brightness 1.5, Transparency 0.15 -> 1) and `Motes` (gold to cyan, rising). The exit part becomes the curtain: Color E9A23B, Neon, Transparency 0.6 (seen in Studio: FFE7A8 at 0.35 bloomed to a white blob), with `Streaks` (rising, squashed) and `GateLight` (PointLight, Range 16, Brightness 1.2). Example: Level 5 -> `Level5.DawnGate` at the islet, `ExitPortal` still 2 x 8 x 8 at (424, 4, -24) from the origin, tag `Exit`, CanCollide false.
- Level clear, `WorldClient.playGateClear(n)` on `Notify("LevelComplete", { level = n })`: the curtain flashes FFE7A8 (Transparency 0.2, back in 0.8 s), a Neon `GateRing` disc in the camera grows from 2 to 46 across in 0.9 s and fades, `Motes` emits 60 and `Streaks` 40, `SkyBeam` widens to 9 and 16 and back, and the screen flashes white (0.3 -> 1 in 0.6 s). A level with no `DawnGate` does nothing. Studio only: the player attribute `TestGateClear` = n plays it.
- Budget: Levels 5 and 6 stay at or under 1500 parts (M24); M36 adds 10 lens walls x 6 and one gate (15) to each, about 75.
Check: `src/tools/M36Check.luau` (Play, 1 player, Command Bar, runs on the client) prints `done: 0 failed`. Its PASS lines:
- Every `PortalWall` has `LensGui` with `Ring1`..`Ring4`, `Sun`, `Moon` and `Sweep`; every `Panel_<name>` has `SteleGui` with Adornee `Mono_<name>` and siblings `Frame_<name>_T/_L/_R`, `Cornice_<name>`, `Gable_<name>_L/_R` with the same world as the panel; `L5_PerchLens` and `L5_DaisLens` have `LensGuiBack`.
- After `TestGoToLevel(5)`, in Day: `Panel_Hub_Near.Color` 2A1C0A, `Frame_Hub_Near_T.Color` C99A3E, `LensGui.Sun.Visible` and not `Moon.Visible`; after `TestSwitch` to Night: 06202C, A7B4C0, `Moon.Visible`; back to Day.
- With the gun held and a Scriptable camera looking at `Panel_Hub_Near` from 20 studs: its `LensGui.Brightness` 2.5 within 0.3 s; looking at the sky: 1.
- `ShootPortal` at `Panel_Hub_Near`'s face: a `Portal` part appears with `PortalGui` (ClipsDescendants) `.Root.View` (400 x 700, `Shows` "Night", at least 170 `Sky` rows, none reaching past `lensHalf` at its top or bottom edge), `PortalLight`, `Motes`, LocalTransparencyModifier 1; `Root.Open.Scale` 1 after 0.5 s. Every `LensGui` has ClipsDescendants.
- Every level with an `Exit` part has `DawnGate` with 15 parts, `Gate_Keystone.KeyGui`, `Gate_Dais.SkyBeam` whose attachments are 300 apart; every exit is still 2 x 8 x 8, CanCollide false, tag `Exit`.
- `Level5` and `Level6` have at most 1500 BaseParts each.
- `TestGateClear` = 5: a `GateRing` is in the camera within 0.2 s and `SkyBeam.Width0` is above 2.5 within 0.3 s.
`M24Check`, `M26Check`, `M16Check`, `M5Check` to `M7Check` and `M32Check` stay at 0 failed. Seen by eye against the mockups: a Day and a Night lens wall, both portals open, a gate from across the island and the clear.
Status 25 Nov 2026 (Studio, 1 player): `M36Check` 0 failed (10 lines: 27 walls, 173 sky rows with 0 outside the lens, 7 gates, Level5 737 and Level6 724 parts); `M24Check` and `M26Check` (edit mode), `M16Check`, `M5Check`, `M6Check`, `M7Check` and `M32Check` 0 failed. Seen by eye: a lens wall by Day and Night, a portal as a gold-rimmed lens onto the night sky, the Level 5 gate with its beam above the gable and a see-through gold doorway, and the clear (the beam swells and settles, no white-out).

**M38. Inspect the gun** (owner, 25 Nov 2026: "add an inspect gun option in game so that players can look their weapon like in cs /valo"). Client only, `WorldClient`; no remote, no sound (none is approved).
- `ContextActionService` action `InspectGun` on F and gamepad DPadRight calls `inspectGun()`: while the first-person copy exists (`gun.view`: gun held, first person, not the Wardrobe Inspect), `gun.inspect = os.clock()`; otherwise nothing. Pressing again restarts it.
- `inspectPose(t)` eases (Sine InOut) between the `INSPECT` keyframes, offsets from `GUN_VIEW`: 0 s rest; 0.45 s in (-0.9, 0.45, 0.4) turned (10, 65, 20) degrees, its left side to you; 1.25 s held (-0.9, 0.5, 0.4) at (5, 80, 28); 1.65 s flipped (-1.4, 0.35, 0.3) at (-10, -85, -20), its right side, swung back through forward (165 degrees, so not through the camera); 2.35 s held (-1.35, 0.3, 0.3) at (-5, -92, -25) (seen in Studio: at -40 degrees the flip showed only the back of the gun); 2.8 s rest. Past 2.8 s it returns nil and `gun.inspect` is cleared. Example: `inspectPose(0)` = identity, `inspectPose(0.45)` = the second keyframe, `inspectPose(3)` = nil.
- `LensView` pivots the copy to `camera.CFrame * GUN_VIEW * inspectPose(...) * offset` (sway, bob, recoil still apply). `fire()` and the copy going away (gun put away, third person, Wardrobe Inspect) clear `gun.inspect`. Third person shows nothing (the real gun in hand does not turn).
- Studio only: the player attribute `TestInspect` changing calls `inspectGun()`.
Check: `src/tools/M38Check.luau` (Play, 1 player, Command Bar, client) prints `done: 0 failed`. Its PASS lines, with the gun held on Level 5 and a still Scriptable camera: the copy `Camera.LensView` exists; 0.9 s after `TestInspect` its Handle is more than 0.5 studs and 45 degrees from rest; 3.2 s after, within 0.05 studs and 2 degrees of rest; `TestInspect`, then unequip and equip, and 1.3 s after the press it is at rest. `M36Check` and `M32Check` stay at 0 failed.
Status 25 Nov 2026 (Studio, 1 player): `M38Check` 0 failed (4 lines: moved 1.10 and turned 74 at 0.9 s, back to 0.000 after 2.8 s, 0.000 after a put-away); `M36Check` and `M32Check` 0 failed. Seen by eye: the gun's left side across the middle of the screen, then its right side with the barrel pointing right.

**M40. Island seals you can follow** (owner, 26 Nov 2026: "in ur open world portal level navigating what puzzle to do was kind of confusing like i got the box on platform but even the hints were bad", then "clearer hints would be good"). Levels 5 and 6 only. No rebuild, no new remote, no new GUI: the toast says what the seals are doing. Files: `Shared` (`sealText`, `sealHalfText`, `Hints[5]`, `Hints[6]`, selfTest), `GameServer` (`litSeals`, `tickPlates`, `goToLevel`, `grantHint`), `src/tools/M40Check.luau`. A seal is a Signal named `L<n>_Seal<site>`, site A (gold tower), B (teal) or C (violet).
- `Shared.sealText(lit, just)`: `lit` is the lit sites in order, `just` the one that has just lit (nil for a hint). `sealText("", nil)` = "Light the gold, teal and violet tower seals, in any order. Each opens a gate on the exit bridge."; `sealText("B", "B")` = "Teal seal lit! 1 of 3. Still dark: the gold and violet towers."; `sealText("AB", "A")` = "Gold seal lit! 2 of 3. Still dark: the violet tower."; `sealText("ABC", "C")` = "Violet seal lit! 3 of 3. The exit bridge is open."; `sealText("AC", nil)` = "2 of 3 seals lit. Still dark: the teal tower."; `sealText("ABC", nil)` = "3 of 3 seals lit. The exit bridge is open."
- `Shared.sealHalfText(site, beam)`: `sealHalfText("B", false)` = "Half the teal seal! Its other plate must be on at the same time."; `sealHalfText("C", true)` = "Half the violet seal! Its beam must be on at the same time."
- `litSeals(prefix)` (GameServer): the latched seals of the level being played, `litSeals("L5_Seal")` = "" to "ABC".
- `tickPlates`: when a seal Signal latches, `Toast` to everyone with `sealText(litSeals(prefix), site)`. Else, when one of its plates (or receivers) has just turned on, the Signal has 2 or more and is not on, `Toast` to everyone with `sealHalfText(site, beam)`, `beam` true when a receiver (tag `LaserReceiver`) is among the ones still off. Once per change: nothing while it stays pressed, again after resetLevel.
- `goToLevel(n)`: when the level has `L<n>_SealA`, 2 s later (after the arrival), if still on that level, `Toast` to everyone with `sealText("", nil)`.
- `grantHint`: on a seal level, when the player's CheckpointOrder is a site (Orders 1, 2, 3 are A, B, C, as `island` in BuildLevels makes them) whose seal is lit, or all three are lit, the hint is `sealText(litSeals(prefix), nil)`; else `hintText` as before.
- Hints (were one line each and left out a portal or a plate; they now differ from section 9 of the level documents, and this list wins). Level 5: [0] "Press 1 for the Portal Gun. Click a brass wall. Each world has its own portal. Then light the 3 tower seals."; [1] "Gold tower: Night portal on the far wall (on the rock), Day portal on the near wall, walk in. Then jump under the sun deck and press E mid-air."; [2] "Teal tower: Night portal on the mesa wall. At night walk into the sun pen, press E, Day portal on its wall. Carry the cube (F) through onto the moon plate."; [3] "Violet tower: Night portal where the lamp's beam hits, Day portal on the wall facing the receiver. Then hop the night stones east onto the moon plate." Level 6: [0] "Far brass wall first, press E, then the near one, and walk in. Then light the 3 tower seals."; [1] Solo "Gold tower: portal over to the plateau. Stand on the sun plate and press E: your echo holds the gate. Cross the night bridge to the seal plate.", Duo "Gold tower: portal over to the plateau. One of you holds the sun plate while the other crosses the night bridge to the seal plate."; [2] Solo "Teal tower: Night portal on the low wall, Day portal on the mesa wall. Bring the cube (F) down onto the moon plate, then go back up onto the sun plate.", Duo "Teal tower: one of you stands on the moon plate below while the other portals up onto the sun plate on the mesa."; [3] Solo "Violet tower: Night portal where the beam hits, Day portal facing the receiver. Then stand on the moon plate, or let your echo hold it.", Duo "Violet tower: Night portal where the beam hits, Day portal facing the receiver. One of you holds the moon plate."
Check: `Shared.selfTest` asserts the eight examples above. `src/tools/M40Check.luau` (Play, 1 player, Command Bar, client; it listens to `Remotes.Notify`) prints `done: 0 failed`. Its PASS lines: after `TestGoToLevel(5)`, within 4 s a Toast equal to `sealText("", nil)`; after standing on Level 5's `CP1_Pad`, then on `PlateSeal_A` in Day, within 3 s a Toast equal to `sealText("A", "A")`; then `RequestHint` gives, within 2 s, a Hint equal to `sealText("A", nil)`; after `TestGoToLevel(6)`, on `CP1_Pad`, then on `PlateSeal_A` in Night, within 3 s a Toast equal to `sealText("A", "A")` (M42; was `PlateSeal_B2` and the half toast). `M31Check` stays at 0 failed (the longest hint fits the toast).
Status 26 Nov 2026 (Studio, 1 player): `Shared.selfTest` ok; `M40Check` 0 failed (4 lines: the goal, "Gold seal lit! 1 of 3...", the lit-site hint, "Half the teal seal!..."); `M31Check` 0 failed (21 lines; the longest hint is 155 characters, the toast 520 x 82). Not seen by eye yet: the owner plays Levels 5 and 6 again.

**M33. Mythic meshes** (owner, 25 Nov 2026: "mythic finishes are looking cheap in game improve these models or upload better ones"). Uploads are approved for these six models only. The owner approved the preview (artifact "Mythic Armory Meshes") and the import (25 Nov 2026: "yes import the mythic meshes please"). Status 26 Nov 2026 (Studio, 1 player): the six OBJs imported (Studio Default preset: studs, scale 1, meshes not merged; each came in turned round, which `InstallSkinMeshes` undid) and installed: GunCrown 7, GunStarforged 7, GunPrism 12, GunVoid 12, GunSolarFlare 9, GunEclipse 10 MeshParts. `BuildLobbyDecor` run again (329 parts, 6 guns). `M32Check` 0 failed (14 lines), `M37Check` 0 failed (5), `M34Check` 0 failed (11, the Shop in the lobby), `M36Check` 0 failed (10), `M31Check` 0 failed (21), `M30Check` 0 failed (17). Seen by eye in the armory only; the Prism's glass reads faint against a bright sky.
- `src/tools/make_mythics.py` writes `assets/models/mythic_<key>.obj` and `.mtl` (key: crown, starforged, prism, void, solar, eclipse), `assets/models/mythic_props.json` and `src/tools/InstallSkinMeshes.luau`. Each OBJ has one object per colour and motion, plus the markers `Origin` (the grip) and `Muzzle`. Mockup units to Handle space as in M32: `P(x, y, s) = (s / 80, (grip.y - y) / 80, (grip.x - x) / 80)`. Every object is closed (each edge walked once each way), under 10000 triangles and within 4.5 studs of the grip.
- In Studio: Home > Import 3D, each OBJ, units studs, into Workspace as `mythic_<key>`. Then run `InstallSkinMeshes` in the Command Bar (Edit mode). It finds `Origin` and `Muzzle`, turns the model round when the importer did (the muzzle marker must land within 0.05 of the props' `muzzle`, else it errors), and makes `ReplicatedStorage.SkinMeshes.<GunId>`: a Model of anchored MeshParts with the props' Color, Material and Transparency, CanCollide, CanQuery, CanTouch and CastShadow false, and attributes `Rest` (CFrame from the grip), plus `Spin`, `Bob`, `Phase` and `SpinPivot` on moving parts. It prints `[Install] SkinMeshes <GunId>: N MeshParts`.
- `Shared.dressGun(gun, id)`: an id with `ReplicatedStorage.SkinMeshes[id]` clones those MeshParts into the `SkinModel` folder instead of building the M32 rows (the rows stay as the fallback). Everything else as in M32: `SkinWeld` on a tool, anchored parts on copies, the tag `SkinAnim` on a clone with `Spin` or `Bob`, and the same muzzle return.
- The Prism's glass is Ice blue (owner, 26 Nov 2026, from the mockup "Prism Glass Options"): `Crystal` Glass 8ED4FF, transparency 0.3 (was D6F0FF, 0.55); the floating `Prism` Glass CDEBFF, 0.1 (was FFFFFF). Set in `make_mythics.py`; the meshes keep their geometry, so the place's `SkinMeshes.GunPrism` is recoloured in the Command Bar, not imported again.
Check: `M32Check` adds "GunCrown SkinModel is MeshParts" (every child of `SkinModel` is a MeshPart, count = the props' object count) and "GunPrism is Ice blue" (`SkinMeshes.GunPrism.Crystal` 8ed4ff at 0.3, `Prism` cdebff) and stays 0 failed; `M31Check` and `M30Check` 0 failed. Seen by eye: each gun in the Wardrobe, Inspect and in hand.

**M39. The lantern mesh** (owner, 26 Nov 2026: the carried lantern needs a proper model in place of the glowing box; picked option A "Keeper's lantern" on the mockup "Lantern Options", `design/cosmetics/lantern-options.html`, which approves the one mesh upload of its import). The lantern is in 2 of 7 levels (Level 3 The Relay, Level 7 Eclipse Tower), so no new lantern skins; the four in `Shared.Cosmetics.Lantern` stay stored but not drawn, as before. No new remote, no client change, no rebuild. Files: `src/tools/make_lantern.py`, `make_mythics.py` (`write` takes `stem` and `header`, `write_installer` takes `script`, `prefix` and `header`; the Mythic outputs stay byte for byte the same), `src/tools/InstallLanternMesh.luau` (written by `make_lantern.py`), `Shared.dressLantern`, `GameServer` (one call), `src/tools/M39Check.luau`.
- `make_lantern.py` writes `assets/models/lantern_keeper.obj` and `.mtl` and `assets/models/lantern_props.json`: `Lantern` = key `keeper`, muzzle (0, 0, -0.5), objects Brass F2B53A Metal, Copper E07A2E Metal, Glass FFE2A0 Glass 0.35, Flame FFC94A Neon; markers `Origin` (the Body centre) and `Muzzle` (0.5 studs in front). Units as M33 with grip (0, 0): `P(x, y, s) = (s / 80, -y / 80, -x / 80)` from the Body centre. It asserts: the foot's underside at exactly y -1.5 (the Body's underside), the top at most 2.0 (the bail ends under the hand, `C.LanternHandOffset` = (0, -2, 0)), at most 1.0 sideways, every object closed; 2396 triangles.
- In Studio: Import 3D `lantern_keeper.obj` (Default preset: studs, scale 1, meshes not merged) into Workspace, then run `InstallLanternMesh` in the Command Bar (Edit mode). It makes `ReplicatedStorage.SkinMeshes.Lantern`, 4 anchored MeshParts with `Rest` and CanCollide, CanQuery, CanTouch and CastShadow false, undoing a turn as `InstallSkinMeshes` does, and prints `[Install] SkinMeshes Lantern: 4 MeshParts`.
- `Shared.dressLantern(lantern: Model): number`: with `SkinMeshes.Lantern` and the model not yet dressed, clones its MeshParts into the Folder `LanternMesh` at `PrimaryPart.CFrame * Rest`, sets the Body's Transparency to 1 (its PointLight, gold, Range 20, Brightness 2, stays) and returns 4. A model that already has `LanternMesh` -> 0, nothing changes. No `SkinMeshes.Lantern` or no PrimaryPart -> 0, and the Body stays the glowing box (the fallback).
- `GameServer`'s level setup calls `Shared.dressLantern(model)` on each level's `Lantern` before its parts are made non-solid and welded to the PrimaryPart, so the meshes are welded, anchored on a pedestal and unanchored in the hand like the Body. `lanternHalf` still comes out 1.5 (the foot is level with the Body's underside), so the lantern stands where it did. The lobby's 24 wall lanterns (`BuildLobbyDecor`) are not tagged `Lantern` and do not change.
Check: `src/tools/M39Check.luau` (Play, 1 player, Command Bar, client) prints `done: 0 failed`. Its PASS lines: `SkinMeshes.Lantern` is 4 MeshParts (Brass, Copper, Glass, Flame, each with `Rest`; Glass is Glass at 0.35, Flame is Neon); `dressLantern` on a scratch model returns 4, then 0, and hides its Body, and with `SkinMeshes.Lantern` renamed on the client it returns 0 and the Body stays visible; for Levels 3 and 7 after `TestGoToLevel`: the lantern has 4 MeshParts within 0.02 of `Body * Rest`, Body Transparency 1, the PointLight on with Range 20 and Brightness 2, and the foot and the Body's underside within 0.05 of the first pedestal's top; after its prompt, `HoldingLantern` is true, the MeshParts are within 0.05 of `Body * Rest` and unanchored, and the bail's top is within 0.3 of the RightHand; after the prompt again the lantern is back on that pedestal, anchored, the foot within 0.05 of its top. `M37Check`, `M7Check` and `M9Check` stay at 0 failed.
Status 26 Nov 2026 (Studio, 1 player): `InstallLanternMesh` printed "SkinMeshes Lantern: 4 MeshParts, turned round"; `M39Check` 0 failed (10 lines; the bail's top 0.07 from the hand on both levels); `M37Check` 0 failed (24 lit lanterns); `M9Check` 0 failed (held the lantern); `M7Check` 0 failed on its second run (its first, straight after `M39Check`, missed the "Checkpoint" toast because the toast already said "Checkpoint"). Not seen by eye yet: the lantern in hand.

**M41. Lantern looks you can see** (owner, 26 Nov 2026: the four `Shared.Cosmetics.Lantern` looks were sold, `LanternMoonglass` for 5 shards and the other three with the `LanternSkins` pass, but nothing drew them; picked all four as shown on the mockup "Lantern Looks", `design/cosmetics/lantern-looks.html`, and approved the one import of `lantern_extras.obj`). Whose look: the carrier's while held, the Keeper's lantern (Default) on any pedestal. The Body's PointLight stays gold, Range 20, Brightness 2 for every look (design/art-audio.md Check 12). No new remote outside Studio, no client change, no rebuild. Files: `src/tools/make_lantern.py`, `make_mythics.py` (`write_installer` takes `footer`, default `""`; the Mythic outputs stay byte for byte the same), `src/tools/InstallLanternMesh.luau` (written), `assets/models/lantern_extras.obj` and `.mtl`, `lantern_props.json`, `Shared.dressLantern`, `GameServer` (`readLevel`, `seatLantern`, `takeLantern`, `equipItem`, the Studio-only `TestEquip`), `src/tools/M41Check.luau`.
- `make_lantern.py` also writes `lantern_extras.obj` (`LanternExtras`, same frame and markers as the Keeper's): `Petals` F2B53A SmoothPlastic, two rings of 12 slabs cupped up round the roof, and `Gears` E07A2E Metal, two 10-tooth gears (radius 16 to 21 px, 6 thick) on the bail lugs at s = +-57. It asserts the extras stay inside the Keeper's box: lowest above y -1.5, top at most 2.0, at most 1.0 sideways. `lantern_keeper.obj` stays byte for byte the same. `lantern_props.json` gains `LanternExtras` and `Looks`.
- `LOOKS` in `make_lantern.py` (a part not named keeps the Keeper's look): `LanternMoonglass` Brass E8F0FF Metal, Copper 4DA3FF Metal, Glass E8F0FF Glass 0.3, Flame 5CE1E6 Neon; `LanternPaper` Brass and Copper E07A2E Wood, Glass FFF4D6 Fabric 0.2; `LanternSunflower` Copper E07A2E SmoothPlastic + `Petals`; `LanternClockwork` Copper F2B53A Metal + `Gears`.
- In Studio: Import 3D `lantern_extras.obj` (Default preset) into Workspace, then run `InstallLanternMesh` (Edit mode). It prints `[Install] SkinMeshes Lantern: no lantern_keeper in Workspace, skipped`, `[Install] SkinMeshes LanternExtras: 2 MeshParts` (", turned round" when the importer turned it), then one line per look: `LanternMoonglass: 4 MeshParts`, `LanternPaper: 4`, `LanternSunflower: 5`, `LanternClockwork: 5`. Each look is `ReplicatedStorage.SkinMeshes.<id>`: clones of `SkinMeshes.Lantern`'s four MeshParts (same MeshId, so no upload) recoloured, plus a clone of its extra. No `SkinMeshes.Lantern` -> it errors "import lantern_keeper.obj first"; a look whose extra is missing -> "import lantern_extras.obj first".
- `Shared.dressLantern(lantern: Model, id: string?): number`: the model is `SkinMeshes[id]`, or `SkinMeshes.Lantern` when `id` is nil, "Default" or has no model. Its MeshParts are cloned into `LanternMesh` (attribute `Look` = that model's name) at `Body * Rest`, `Anchored` as the Body, each welded to the Body by a WeldConstraint; an old `LanternMesh` is destroyed first. Examples on a fresh lantern: `(m)` -> 4, Look "Lantern"; then `(m, "LanternMoonglass")` -> 4; again -> 0; `(m, "LanternSunflower")` -> 5; `(m, "LanternClockwork")` -> 5; `(m, "Nope")` -> 4, Look "Lantern"; `(m, "Default")` -> 0. No SkinMeshes or no PrimaryPart -> 0, nothing changes (M39's fallback).
- `GameServer`: `readLevel` dresses after its weld loop (`dressLantern` welds its own parts); `seatLantern` dresses Default first, so placing, dropping, a reset and a new level all show the Keeper's lantern; `takeLantern` dresses `EqLantern` before moving the lantern into the hand; `equipItem` for slot Lantern re-dresses when that player is the holder. In Studio only, the RemoteEvent `TestEquip(slot, id)` calls `equipItem` for any id `Shared.cosmetic` knows, without the ownership check (passes cannot be bought in Studio).
Check: `src/tools/M41Check.luau` (Play, 1 player, Command Bar, client) prints `done: 0 failed`. Its 16 PASS lines: `SkinMeshes.<id>` for the four looks (4 or 5 MeshParts with `Rest`, the four shared ones with `SkinMeshes.Lantern`'s MeshId, two parts per look with their colour, material and transparency); "dressLantern swaps looks" (the seven examples above, one `LanternMesh`, every MeshPart welded to the Body); on Level 3 for Default and each look, after `TestEquip` and the prompt: in the hand, `Look` is the look's model, every MeshPart has its MeshId, colour, material and transparency and is within 0.05 of `Body * Rest`, unanchored; after the prompt again: `Look` "Lantern", anchored; then "changed while held: Paper to Sunflower" (`Look` LanternSunflower, Petals unanchored in the hand). It ends wearing Default. `M39Check`, `M37Check`, `M7Check` and `M9Check` stay at 0 failed.
Status 26 Nov 2026 (Studio, 1 player): the import of `lantern_extras.obj` done; `InstallLanternMesh` printed "LanternExtras: 2 MeshParts, turned round", then Moonglass 4, Paper 4, Sunflower 5, Clockwork 5; `M41Check` 0 failed (16 lines, every MeshPart 0.000 off its Rest); `M39Check` 0 failed (10 lines); `M37Check` 0 failed; `M7Check` 0 failed; `M9Check` 0 failed on its second run (its first counted 3 flips in its 13 s window, which opened 0.8 s before a flip; nothing to do with the lantern). Seen by eye: the Sunflower lantern in the hand on Level 3.

**M42. Level 6 rebuilt: Frost Isles** (owner, 26 Nov 2026: "level 6 looks like the exact copy of [level 5] even the terrain is same bro, get different terrain mix up the puzzles do something different for it and make clearer hints for it"; picked "Frost, build it" on the mockup "Level 6 Redesign", `design/levels/level-6-mockup.html`). The last level work unless players fund more. Level 5 does not change: its build, terrain and decor stay byte for byte the same. Files: `src/tools/BuildLevels.luau` (`sculpt`, `emitter`, `receiver`, `sites`, the Level 6 block, `dawnGate`), `src/tools/BuildDecor.luau` (`islandDecor`), `src/tools/SetupPlace.luau` (the Menu card title), `Shared.Hints[6]` and its selfTest assert, `src/tools/M18Check.luau`, `M24Check`, `M26Check`, `M40Check`, the new `src/tools/M42Check.luau`, `check_luau.py`. No server or client script changes. Positions are relative to the Level 6 origin (3000, 0, 0); north is -z.
- Folder `Level6`: LevelIndex 6, Title "Frost Isles" (was "Mirror Works"), KillY -50. Its own block instead of `island()`; the towers and beacons loop moves into `sites(folder, origin, n, rows)`, which `island()` also calls (same parts for Level 5).
- Ground (`ground` rectangles, all top 0): hub x -36..60, z -272..-188; shelf -36..340, -148..64; site A ground 260..436, -272..-120; B shore -36..106, 60..150; the dais 20..84, 176..240; C ground 236..436, 60..272; peninsula 130..210, 60..124; exit islet 136..206, 156..216. Every gap between areas is 20 or more (no night jump crosses it); erosion only widens them.
- `sculpt(folder, origin, style)` takes `style.paths` (Level 5 passes the old `PATHS`), `style.hill` (hill height, default 18; Level 6 uses 8) and `style.palette` (default `GREEN`, which is today's materials; Level 6 uses `FROST`). `FROST`: ground Snow, patches Glacier (noise > 0.22) and Rock (noise < -0.3), paths Salt, lake shore Glacier, coast Slate, under the surface Snow, bands above y 0 Glacier and Snow, beach Slate and Snow, lake frozen (Ice where Level 5 has Water and Mud). Level 6: seed 6, strata Slate, Basalt, Rock, Slate, lake at (110, -40) radius 22, boulders 20. Paths: (12,-230) to (12,-188) (the hub runway); (12,-148) to (60,-112) to (150,-96) to (276,-196) to (328,-200); (150,-96) to (176,-8) to (170,124); (170,156) to (171,186); (176,-8) to (80,96) to (40,132); (40,186) to (52,204) (the dais); (176,-8) to (250,116); and the four beam lines of site C (flat ground under each beam).
- Pads: `CP0_Pad` (12, 0.5, -230), StartWorld Day; `CP1_Pad` (276, 0.5, -196), `CP2_Pad` (80, 0.5, 96), `CP3_Pad` (250, 0.5, 116), AnyOrder. Towers (`Tower_`, `TowerCap_`, `Beacon_`) A (420, 0, -260), B (-20, 0, 110), C (410, 0, 230).
- Opening, the floe crossing: the hub's only way out is a 40-wide channel (z -188..-148) at x 12 with `Floe1` (12, -1, -180) DayOnly WoodPlanks, `Floe2` (12, -1, -168) NightOnly Glacier, `Floe3` (12, -1, -156) DayOnly WoodPlanks, each 8 x 2 x 8, top y 0, gaps of 4. Jump and press E in the air.
- Star Shard: `ShardFloe1` (160, -1, -162) NightOnly Glacier, 10 off the shelf (a night jump only); `ShardFloe2` (160, -1, -174) DayOnly WoodPlanks, 4 further; `StarShard_L6` (160, 2, -174).
- Site A, gold, Frost Spire (two portal climbs in a row): `Pillar_A1` 24 x 20 x 24 at (340, 10, -200), `Pillar_A2` 24 x 40 x 24 at (396, 20, -236) (Glacier, both worlds; 32 apart, 20 and 40 high, so no jump reaches either). Monoliths: `A_Low` base (286, 0, -222) facing +z, DayOnly; `A_Mid` base (338, 20, -206) facing -x; `A_High` base (394, 40, -236) facing -x. `PlateSeal_A` Night plate at (388, 40, -244), Signal `L6_SealA`. Solution: Night portal on A_Mid (from x 290 or further west, aimed at the panel's top), E, Day portal on A_Low, walk in: out on pillar 1 at night. Night portal on A_High (from the east half of pillar 1, x 344 to 352), E, Day portal on A_Mid, walk in: out on pillar 2 at night, onto the plate. ponytail: a long angled shot from the ground north-west of pillar 1 may reach A_High and skip the first climb; accepted (a hard trick shot, still a portal trip).
- Site B, teal, The Watcher (no cube): the dais in a 26-wide moat. `Watcher_B` statue 3 x 6 x 3 at (52, 3, 220) (walk-through) and the Model `Sweeper_Watcher_B` (tag Sweeper, SweepDegrees 120, SweepTime 6, PrimaryPart `Pivot` at (52, 3, 220), `Beam` 2 x 2 x 22 at (52, 3, 209), Hazard and DayOnly, Neon GOLD, 0.3 see-through): the beam points north and swings 60 each way. `B_Far` base (40, 0, 120) facing +z (shore), `B_Near` base (40, 0, 192) facing -z (dais); B_Near's exit spot is 35.6 from the pivot (the beam reaches 23) and its slab is out of reach. `PlateSeal_B` Day plate at (52, 0, 204), 16 from the pivot, inside the sweep. Solution: Night portal on B_Near, Day portal on B_Far, walk in by day: on the dais at night, where the Day beam cannot touch you. Stand on the plate, press E while the beam is away: the seal latches. A day walk across, timing the sweep, works too.
- Site C, violet, Twin Lights (one pair, two beams): `C_West` base (301, 0, 160) facing -x; `C_North` base (340, 0, 99) facing +z. `emitter(folder, origin, name, base, facing, world)` and `receiver(folder, origin, name, base, facing, signal, world)` take the world ("Night" and "Day" are the old defaults; a Day lamp is EMBER, a Night receiver CYAN). `Emitter_C_Night` (269, 0, 190) and `Emitter_C_Day` (310, 0, 131), both facing (1, 0, -1) unit; `Receiver_C_Night` (269, 0, 130) facing (1, 0, 1) unit, `Receiver_C_Day` (370, 0, 131) facing (-1, 0, -1) unit; both receivers Signal `L6_SealC`. Without portals each beam stops on brass. Night portal on C_West and Day portal on C_North: the night beam comes out of C_North in Day onto Receiver_C_Day, the day beam out of C_West in Night onto Receiver_C_Night, both lit at once. The other way round, nothing lights.
- Exit: `Bridge_Exit` 8 x 2 x 32 WoodPlanks at (170, -1, 140) from the peninsula to the islet; `SealGate_A`, `_B`, `_C` 28 x 18 x 2 at (170, 9, 132), (170, 9, 140), (170, 9, 148), sinking 20 on their seal (Latch). `ExitPortal` 2 x 8 x 8 at (171, 4, 190) turned -90 degrees about Y (walk through it southwards). `dawnGate` builds from `CFrame.new(foot) * exit.CFrame.Rotation * CFrame.Angles(0, 90deg, 0)`: the other six exits have no rotation, so their gates do not move; Level 6's faces north.
- Signals: only `L6_SealA`, `L6_SealB`, `L6_SealC`. Counts: 4 checkpoints, 3 signals, 0 cubes, 2 emitters, 2 receivers, 7 PortalWalls. At most 1500 parts with decor.
- Decor (`islandDecor(name, O, seed, frost)`; Level 6 passes `frost = true`): no ruins. On Snow, a snowy pine (`meshTree` Pine, leaves DDE8EC; the part-built `pine` without NatureMeshes) or, 1 in 3, an ice crystal cluster; on Glacier, an ice crystal cluster: `crystals` of Glass BFEFFF (Day) and the same cluster Neon 5CE1E6 at Night; on Rock, a rock. Budget as before (1350 minus the level's parts).
- Hints (replace M40's Level 6 list; plain strings, the same Solo and Duo): [0] "Rafts are day, floes are night. Jump and press E in mid-air to land on the next one. Then light the 3 tower seals."; [1] "Gold tower: climb the pillars by portal. Night portal on the far wall, press E, Day portal on the wall by you, walk in. Ground to low, then low to tall."; [2] "Teal tower: Night portal on the island wall, Day portal on the shore wall, walk in. The beam only hits by day: on the plate, press E once it swings away."; [3] "Violet tower: two lamps, one portal pair. Night portal where the night beam hits, Day portal where the day beam hits. Both receivers light at once." Longest 153 characters (M40's 155 still the longest). The M40 seal toasts and lit-site hints work unchanged; no Level 6 seal has two plates any more, so `sealHalfText` shows only if one twin beam lights alone.
- Edge cases: walking into a portal while the other world's portal of the pair is missing is refused as before. A fall anywhere (floes, moat, pillars) respawns at the last pad. Switching to Day inside the beam respawns you (Level 2's thorns rule), so the hint says to wait until it swings away.
Check: `M18Check` row for Level 6 is { 4, 3, 0, 2, 2, 7 } and its title "Frost Isles"; `M24Check` casts its exit ray along `Bridge_Exit`'s long axis (Level 5's ray is unchanged) and stays 0 failed for both islands; `M26Check` replaces "L6 A bridge" and "L6 B cube" with "L6 A wall" (Panel_A_Low Day), "L6 floes" (Floe1, Floe3, ShardFloe2 Day; Floe2, ShardFloe1 Night), "L6 B watcher" (Beam Day and Hazard, PlateSeal_B Day), "L6 C lamps" (each emitter and receiver in its named world); `M40Check`'s Level 6 line: after `TestGoToLevel(6)`, on `CP1_Pad`, then on `PlateSeal_A` in Night, a Toast equal to `sealText("A", "A")`. `src/tools/M42Check.luau` (Play, 1 player, Command Bar, client) prints `done: 0 failed`. Its PASS lines: `Shared.selfTest`; "floes" (worlds, 8 wide, gaps of 4, no terrain above y -50 at x 12 for z -184..-152, terrain at z -194 and -142); "moat" (no terrain above -50 at x 40 and 52 for z 154..172, terrain under PlateSeal_B, B_Near's exit spot and at (40, 140)); "pillars" (tops 20 and 40, 20 or more apart); "watcher" (SweepDegrees 120, Beam 22 long, DayOnly and Hazard, PlateSeal_B within 22 of the pivot and 60 degrees of north, B_Near's exit spot 25 or more from it); "gold solved" (the four shots land, each walk-in arrives at night, first on pillar 1 then on pillar 2, and standing on PlateSeal_A gives `sealText("A", "A")`); "teal solved" (portals, arrive at night on the dais, on the plate switch to Day while the beam is 45 or more degrees away: `sealText("AB", "B")`, not respawned); "violet solved" (Night portal on C_West, Day portal on C_North: both receivers Lit, `sealText("ABC", "C")`); "gates open" (3 s later every SealGate is 15 or more below where it was built, and the bridge ray hits no gate). `M36Check` and `M31Check` stay at 0 failed.

Status 27 Nov 2026 (Studio, 1 player): `BuildLevels` Level6 95 parts, terrain 178397 solid voxels, 20 boulders; `BuildDecor` Level6 288 plants and props, 1332 parts; `M42Check` 0 failed (8 lines: pillars 34.2 apart, PlateSeal_B 16.0 from the pivot at 0 degrees, the walk-in spot 35.6 away, every site solved by its hint, gates at -11); `M24Check` 0 failed (Level6 61 % ground, pads 352 apart; Level5 unchanged at 737 parts, 48 %); `M26Check`, `M18Check`, `M36Check` (7 Dawn Gates), `M40Check` and `M31Check` (longest hint 155 chars fits) 0 failed. The menu card reads "6    Frost Isles".

**M34. Monthly VIP** (owner, 25 Nov 2026: "make a proper vip system for the game and sell vip for robux on a monthly basis at standard rates"; picked: a 30-day Robux purchase, 199 Robux, perks "Tag and name colour" and "Extra daily spin").
- Developer product `VIP30` (`Shared.C.Products.VIP30`, 0 until made), 199 Robux (`C.VipPrice`), 30 days (`C.VipDays`). Not a subscription: nothing renews by itself, and buying while VIP adds 30 days on top.
- `Shared.extendUntil(untilTime, now, seconds)` -> `math.max(untilTime, now) + seconds`. Examples: `(0, 1000, 86400)` -> 87400; `(5000, 1000, 86400)` -> 91400 (time adds up); `(999, 1000, 86400)` -> 87400 (ended: from now).
- `Shared.timeLeft(seconds)` -> text. Examples: 2592000 -> "30 days left"; 172800 -> "2 days left"; 172799 -> "47 h left"; 86400 -> "24 h left"; 3599 -> "60 min left"; 1 -> "1 min left"; 0 -> "ended"; -5 -> "ended".
- Saved (5.7): `vipUntil = 0` (os.time seconds), `vipSpinDay = 0`.
- `Shop.grant` key `VIP30` -> `Rewards.addVip(player)` (the `vip` handler): `vipUntil = extendUntil(vipUntil, os.time(), C.VipDays * 86400)`, toast "VIP: 30 days left", true. Refused (NotProcessedYet) when the data failed to load, outside Studio. A PurchaseId granted before is not granted again (`Data.hasPurchase`).
- Player attribute `VipUntil` (set by `Rewards.refresh`). A player is VIP while `VipUntil > now` (server `os.time()`, client `workspace:GetServerTimeNow()`).
- The tag: `Rewards.vipTag(player)` puts a BillboardGui `VipTag` on the Head (a gold "VIP" badge over the DisplayName in gold, seen by everyone) and sets the Humanoid's `DisplayDistanceType` to None. When not VIP it removes `VipTag` and sets Viewer. It runs on every spawn and from `Rewards.refresh`. Chat: HUDClient's `TextChatService.OnIncomingMessage` gives a VIP sender's name a gold "[VIP]" prefix.
- The extra spin: `Rewards.spin` uses the free spin first, then (VIP only) the VIP spin of today (`vipSpinDay`), then a banked one. `FreeSpin` = `freeSpinDay ~= today or (VIP and vipSpinDay ~= today)`.
- The Shop is open in the lobby (owner, 25 Nov 2026: "Open it in the lobby"); it stays closed only in a run of Level 1 before the first checkpoint: `early = Phase ~= "Lobby" and Level == 1 and CheckpointOrder == 0`. The Menu refreshes when `Level` or `Phase` changes.
- Menu: on the Shop tab, the card `VipCard` comes first: "VIP", the perks, `VipStatus` ("VIP: 12 days left" or "30 days, no auto-renew"), and `VipBuy` ("R$199", or "+30 days R$199" while VIP). The remote `RequestVip` prompts `VIP30`. A gold `VipBadge` ("VIP") sits at the Menu's top right while VIP. The four pass cards move down and are 52 tall, 58 apart.
- Studio hook: `TestRewards("vip", seconds)` sets `vipUntil = os.time() + seconds` and starts a fresh day (`freeSpinDay`, `vipSpinDay`, `spins` 0).
Edge cases: VIP ending while in the game takes the tag off at the next `Rewards.refresh` or spawn. A VIP who used both spins today sees "No spins". Time is server time, so changing the PC clock does nothing.
Check: `src/tools/M34Check.luau` (Play, 1 player) prints `done: 0 failed`. Its PASS lines:
- `Shared.selfTest` (the `extendUntil` and `timeLeft` examples).
- `vip(-1)`: `VipUntil` not in the future, no `VipTag`; spin, spin -> the second is refused.
- `TestBuy("VIP30", p)`: `PurchaseGranted`, `VipUntil - now` is 30 days within 5 s, the Head has `VipTag`, the Humanoid's `DisplayDistanceType` is None.
- `TestBuy("VIP30", p)` again: `PurchaseGranted`, `VipUntil` unchanged. `TestBuy("VIP30", p2)`: 60 days within 5 s.
- With VIP and a fresh day: spin, spin both give a segment, `FreeSpin` false after the second, a third is refused.
- In the lobby (Phase "Lobby"), `TestMenu = "Shop"`: `VipCard` shows, `VipStatus` says "days left", `VipBuy` reads "+30 days R$199", `VipBadge` visible. After `vip(-1)`: `VipBuy` reads "R$199", `VipBadge` hidden, no `VipTag`.
- `TestGoToLevel(1)`, Phase "Run", `CheckpointOrder` 0, `TestMenu = "Shop"`: `ShopNote` shows and `VipCard` is hidden (the Shop is closed there).
`M31Check` and `M30Check` stay at 0 failed. Seen by eye: the tag over the head, the gold "[VIP]" in chat.

**M35. One-day skin rentals** (owner, 25 Nov 2026: "let people rent the mythic and legendry skins for 1 day using robux or premium currency"; picked: Robux or Sparks).
- Rentable: every Gun skin of rarity Legendary or Mythic. `C.Rent = { Legendary = { robux = 25, sparks = 150 }, Mythic = { robux = 49, sparks = 400 } }`, `C.RentSeconds = 86400`. `Shared.rentPrice(id)` -> that tier's row, or nil. Examples: `"GunCrown"` -> `{ robux = 49, sparks = 400 }`; `"GunGalaxy"` -> `{ robux = 25, sparks = 150 }`; `"GunArctic"` -> nil; `"ShotSupernova"` -> nil; `"Nope"` -> nil.
- Developer products `RentLegendary` (25) and `RentMythic` (49) in `C.Products`. One product per tier, so the skin is chosen first: `rentPending[tier] = id` is saved before the purchase window opens, and the receipt rents that id.
- Saved (5.7): `rentals = {}` (id -> os.time end), `rentPending = {}` (tier -> id).
- `Shop.rented(player, id)` -> `rentals[id] > os.time()`. `Shop.canEquip` allows owned or rented. `Shop.ownsSkin` stays owned only, so a crate drop of a rented skin is new (not Dust), crafting still works, and rewards still count it as not owned.
- `Shop.rent(player, id, how)` -> true when done, through the remote `RequestRent(id, how)` (one a second). Refused: not rentable, already owned, no data, or (`how == "Sparks"`) fewer Sparks than the price. "Sparks" takes the Sparks and rents at once. "Robux" saves `rentPending` and prompts the tier's product.
- `Shop.giveRental(player, id)`: `rentals[id] = extendUntil(rentals[id] or 0, os.time(), C.RentSeconds)` (renting again adds a day), attribute `Rent<id>` = the end, equips it, toast "Rented Crown: 24 h left".
- `Shop.grant` keys `RentLegendary` and `RentMythic`: the tier's `rentPending` id -> `giveRental`, pending cleared. No pending id -> NotProcessedYet and a warning (Roblox offers it again).
- `Shop.expireRentals(player)` -> the ids that ended (taken out of `rentals`, attribute `Rent<id>` nil). A worn one goes back to "Default", with toast "Your Crown rental ended". It runs every 15 s for everyone. On join an ended rental is not worn again (`canEquip`).
- Wardrobe: the gun preview shows `RentLabel` ("Rent 1 day"), `RentRobux` ("R$49") and `RentSparks` ("400 Sparks", dimmed without enough Sparks) for a rentable skin not owned. The status line of a rented skin reads "Crown  Mythic  Rented: 23 h left".
- Studio hook: `TestRent(action, id, how)`: "rent" -> `Shop.rent`; "end" -> sets the rental's end to the past and returns `Shop.expireRentals`.
Check: `src/tools/M35Check.luau` (Play, 1 player) prints `done: 0 failed`. Its PASS lines:
- `Shared.selfTest` (the `rentPrice` examples).
- 399 Sparks: rent `GunCrown` with Sparks is refused, Sparks still 399, no `RentGunCrown`. `GunArctic` is refused.
- 800 Sparks: rent `GunCrown` -> true, 400 Sparks left, `RentGunCrown - now` is 1 day within 5 s, `EqGun` is GunCrown, `GunSkins` has no GunCrown. Again -> 0 Sparks, 2 days within 5 s.
- Robux: rent `GunGalaxy` -> true, then `TestBuy("RentLegendary", p)` -> `PurchaseGranted` and `RentGunGalaxy` 1 day. The same p again -> `PurchaseGranted`, the end unchanged. `TestBuy("RentMythic", p2)` with nothing pending -> `NotProcessedYet`.
- `TestPreview = "GunGalaxy"`: `RentRobux` "R$25", `RentSparks` "150 Sparks", the PreviewNote has "Rented". `TestPreview = "GunArctic"`: no rent buttons.
- `TestCrate(0.9999)` while GunCrown is rented gives GunCrown as new (not a duplicate), and it is owned.
- `end GunGalaxy` (worn since its receipt) -> returns GunGalaxy, `EqGun` Default, no `RentGunGalaxy`.
- Wear GunCrown (now owned), `end GunCrown` -> returns GunCrown, `EqGun` stays GunCrown.
`M34Check`, `M31Check` and `M30Check` stay at 0 failed.

**M37. Lobby dressing** (owner, 25 Nov 2026: "Build the lobby" on the artifact "Dusk & Dawn Lobby", `design/lobby/lobby-mockup.html`). No uploads, no new remotes, no server change. Workspace.Lobby (floor, spawn, pads, signs) and Workspace.Boards stay exactly as BuildLevels makes them.
- `src/tools/BuildLobbyDecor.luau` (Command Bar, Edit mode, after BuildLevels and SetupPlace) replaces the Folder `Workspace.LobbyDecor`. Lobby-local studs as in the mockup, origin `LO = (-400, 0, 0)`, floor top y 0. Rings, half discs and the crescent are `SubtractAsync` unions. Every part is Anchored and CanTouch false; only these are CanCollide: the wall, benches, the fountain's wall, cap, floor and plinth, gate pillars and bases, planters, the armory platform, posts, back wall and pedestals, the wheel base and post. The rest is CanCollide and CanQuery false.
- Floor halves 48 x 0.2 x 96 at x -24 (Sandstone E6D3A8) and x 24 (Slate 9AA8C4), top y 0.2. Paths (Limestone F3EEE6, 0.1 thick, top 0.3): spawn path 6 x 17 at (0, 18); ring r 7.4 to 10.6 round (0, 2); 5 wide branches (-7, -5) to (-18, -14), (7, -5) to (18, -14), (2, -8.5) to (10, -38). Neon seam strips 0.3 wide: gold at x -3.2, cyan at x 3.2, z 18, 17 long.
- Fountain at (0, 2): stone wall ring r 6.7 to 7.3, 1.4 tall; cream cap ring r 6.55 to 7.45 on it; basin floor; water half discs r 6.7 at y 1.15, gold E9B44C west, cyan 4FC9D6 east; plinth and cap; 6 water jets at r 4.2. The Model `FountainDisc` at (0, 8, 2): a vertical disc r 2.2, gold neon half and D8F6FF half, gold ring r 2.45, a PointLight; it turns 0.5 rad/s.
- 4 benches 6 long at (-12.5, 2), (12.5, 2), (-11, 9), (11, 9), seat facing the fountain.
- Gates at z -27.5: `SoloGate` at x -20, 14 wide, gold, a sun crest; `DuoGate` at x 20, 18 wide, cyan, a sun and a crescent. Pillars 2.2 x 14 x 2.2, lintel at y 15.2, neon strips on the plaza side, and a light column (neon cylinder r 4.6, 12 tall, Transparency 0.9) over each pad.
- `MythicArmory` at (-40, 13): platform 10 x 25, 4 posts, back wall, roof at y 9.4 with a gold trim, the sign "MYTHIC ARMORY" / "Rent one for a day: Menu > Wardrobe" facing east. 6 pedestals at x -39.5, z 3 to 23 (4 apart), each with an FF4F7A neon ring and `ArmoryGun_<id>`: a copy of `ReplicatedStorage.GunPreview` dressed by `Shared.dressGun` (GunCrown, GunStarforged, GunPrism, GunVoid, GunSolarFlare, GunEclipse), turning 0.6 rad/s, start angles 0.9 apart. After M33, run the builder again so the copies get the meshes.
- `SpinWheel` at (40, 12): base, post, a slate back disc r 5.1 and `WheelScreen` (10 x 10, Transparency 1) at y 9 facing west, a gold pointer on top, the sign "DAILY SPIN" / "VIPs spin twice".
- Wall: 4 sides at 47.5 from the centre, 1 thick, top y 2.6, so 2.4 above the floor halves (the mockup's 1.2 can be walked over: a Humanoid steps up anything lower than about 2). 24 lanterns on it at -40, -24, -8, 8, 24, 40 along each side: gold on the west half, cyan on the east, a PointLight each.
- Trees: day leaves 5E9E4A at (-40, -38) and (-40, 39), night leaves 3C7A86 at (40, -38) and (40, 39), the oak from `ServerStorage.NatureMeshes` (part trees without it). Planters 3 x 1 x 12 at x -6.5 and 6.5, z 18, with 6 bushes and 6 flowers each. Island rock under the floor: 5 Rock tiers 6B6F78 (94 square, then r 46, 36, 25, 13), down to y -45.
- Turning: a model tagged `LobbySpin` with attributes `SpinCentre` (CFrame), `SpinOffset` (CFrame) and `SpinRate` (rad/s) is placed by HUDClient each frame at `SpinCentre * CFrame.Angles(0, (SpinRate * t) % 2pi, 0) * SpinOffset`, t = `workspace:GetServerTimeNow()`, so every screen agrees. HUDClient also clones the Rewards wheel Frame into a SurfaceGui `LobbyWheel` on `WheelScreen` (Face Front) and turns it -20 degrees a second.
- Prints `[BuildLobbyDecor] done: N parts, 6 guns`.
Check: `src/tools/M37Check.luau` (Play, 1 player, Command Bar, runs on the client) prints `done: 0 failed`. Its PASS lines:
- `LobbyDecor` has at most 900 BaseParts; `LobbyFloor`, `LobbySpawn`, `SoloPad`, `DuoPad`, `SoloSign`, `DuoSign` are where BuildLevels puts them, within 0.01.
- No CanCollide part of `LobbyDecor` is in a 1.6 x 4 x 1.6 box (bottom y 0.5) every 1.5 studs along the routes spawn -> Solo pad, spawn -> Duo pad and spawn -> boards (along the paths and the ring at r 9), or in the 8 tall box over each pad and the spawn (`GetPartsInPart`).
- The 4 wall parts are CanCollide and their tops at least 2.3 above the floor top; 24 lanterns each have a PointLight.
- `FountainDisc` turns 0.25 rad in 0.5 s (within 0.08); each of the 6 `ArmoryGun_<id>` has a `SkinModel` with parts and turns 0.3 rad in 0.5 s (within 0.08).
- `WheelScreen.LobbyWheel` holds a `Wheel` with 8 `Segment` layers, and its Rotation changes 10 degrees in 0.5 s (within 3).
`M29Check`, `M34Check` and `M35Check` stay at 0 failed. Seen by eye against the mockup's Dressed view: the overview, the spawn view and the armory.

**M25. Natural look (owner, 24 Nov 2026: "the world in earlier levels can use different textures / more realistic", "these sunflowers look really dumb too and the dark world also looks bad and when we fall down the down view is also bad").** Files: `src/tools/fetch_textures.py` and `SetupPlace` (3 more photo sets: Limestone, LeafyGrass, Pebble, which Levels 1 to 3 use; all 57 images uploaded by the agent on the owner's yes and their ids in `TEXTURES`); `BuildDecor` (sunflowers and mushrooms become `bush`, trees get a bark trunk, branches and five leafy balls in natural greens, `LEAF` by Day and `LEAF_NIGHT` at Night; islet rock grey `STONE`, turf `TURF`, pilings `BARK`; the cream part clouds and the Night star rivers are gone; an ocean of Terrain water, top at y -70, from x -800 to 5200 and z -1200 to 1200); `BuildLevels` (the five sea sheets `Sunwater` and `*CloudSea` keep their Hazard tag and size but are Transparency 1); `SetupPlace` (`Terrain.Clouds`, Cover 0.55, Density 0.6); `Shared` (the moonlit Night preset in 3.6).
Examples: fall off the Level 1 dock -> you see the sea far below, then respawn at the checkpoint when you touch the invisible sheet at y -10; switch to Night on Level 2 -> the garden reads in blue moonlight, not near-black; the Level 1 landmark is a 30-tall tree where the sunflower stood.
Check: `src/tools/M25Check.luau` prints PASS for: no part named Petal, Face, Bud, Cap, Gill, Spot, Cloud, Fruit or StarRiver under `Levels`; every sea sheet Transparency 1; Terrain water at y -74 under every level and every KillY above -70; `Terrain.Clouds` exists; Night Brightness at least 2. `M22Check` 17 made, 0 failed. The owner looks at Levels 1 to 4 in both worlds (taste).

**M12. Polish and publish.** Files: no new scripts. `HUDClient` (`introFade`, `showControlNote`). Art pass per `design/art-audio.md`, first minute per Level 1 doc, icon and thumbnails, Studio settings in 5.1, publish.
Check: on join the screen fades in over 1.5 s and shows "Dusk & Dawn"; at each level start `ControlNote` shows the keyboard, gamepad or touch text for 20 s; every line in `design/build-checklists.md` section 4 "Install, settings and before publish" is ticked; a friend who has never seen the game finishes Level 1 without being told anything.

**M13. Mischief and extras (after M12; can ship in the first update).** Files: no new scripts (still 6). `GameServer` (`doMischief`, free tokens on join and on `onShard`, `SadTrombone` hook in `respawn`), `Shop` (token and tip receipts, the four new passes), `Data` (the new fields in 5.7, `Tips_v1`), `WorldClient` (draws `Notify("Prank")` effects, companion, echo skin, switch sound), `HUDClient` (Menu tab `TabMischief` with token count, prank buttons, "Pranks" and "Pranks from anyone" switches; `PrankBanner` with "Prank back"). Remote `Mischief`.
Check: the 2.13 check passes; a new player has `Tokens == 3`; collecting a shard gives +1; buying `Tokens5` in a Studio test gives exactly +5 once, even if `ProcessReceipt` is called twice with the same PurchaseId; a `Tip10` test purchase puts the name on the Lamplighters board within 60 s and changes no gameplay value; two players who are not Roblox friends cannot prank each other until the target turns on "Pranks from anyone".

**M43. PvP races, and the third-person camera fix** (owner, 26 Nov 2026: "add a pvp mode vs friend or random for a random level, the person who did the level faster wins so they have a reason to play the game later ... pvp has different rankings than solo and duo time ranking and leaderboard, this is full and final after this is successful with no bugs we publish and also one bug in tpp sometimes the camera gets locked in tpp and i gotta switch back out in fpp and hold right click to unlock camera"; picked: own server each, anyone in any server for Random, a rating, Levels 2 to 7). The last feature before publishing. Publishing stays the owner's action.

*Part A, the camera (done in `WorldClient` only).* Cause: third person reads `UserInputService:GetMouseDelta()`, which is 0 while the engine does not hold the mouse. The engine lets go when the window loses focus or the Roblox menu opens, and a `MouseBehavior` written with the same value every frame never asks for it back. Fix: `view3.relock` is set by `setThirdPerson` (every V, both ways), `UserInputService.WindowFocused` and `GuiService.MenuClosed`; the next `ThirdPerson` render step writes `MouseBehavior = Default` for that one frame (unless the pointer is shown) and returns, and the frame after writes `LockCenter` again. (Until M43b, third person also turned by the summed `InputChanged` `MouseMovement` deltas when `GetMouseDelta()` was 0; the M43b recording showed those are 0 too while the mouse is not held, so that went.)
Examples (seen with a probe in Studio, 26 Nov 2026): V into third person -> one frame `MB=Default`, then `LockCenter`; click the Properties panel and back -> "window focus released", "window focused", one frame `Default`, then `LockCenter`; Esc menu open and closed in third person -> `esc=true`, then `esc=false` with one frame `Default`, then `LockCenter`; V back to first person -> one frame `Default`, then `LockCenter`. No script errors.
Check: the owner, with a real mouse: in third person alt-tab away and back, and open and close the Esc menu; the view turns with the mouse at once each time, no right click and no V needed. (Studio's injected mouse moves never turn a Roblox camera, so only a real mouse can show this.)
Status 27 Nov 2026: the owner checked it with a real mouse: "Camera works".

*M43b, third person on Roblox's own camera* (owner, 27 Nov 2026, later: "im in tpp mode and cant control camera even by homding right click"). Seen with a recorder in Studio Play while the owner moved a real mouse: `MouseBehavior` read `LockCenter` the whole time and the relock fired, yet `GetMouseLocation()` wandered (627,395 -> 778,340 -> 910,341), `GetMouseDelta()` and every `MouseMovement` `Delta` were 0, and the camera yaw never changed. In a Play test the owner started alone, first person (Custom camera) turned and third person (Scriptable) did not: Studio held the mouse for the Custom camera only. Fix (`WorldClient` only): third person is a Custom camera too. `setThirdPerson(true)` sets `CameraMaxZoomDistance` then `CameraMinZoomDistance` to 11, `CameraMode` Classic, and the Humanoid's `AutoRotate` false and `CameraOffset` (2, 1.5, 0); `setThirdPerson(false)` sets LockFirstPerson, the zoom back to the `StarterPlayer` values (0.5, 0.5), `AutoRotate` true and `CameraOffset` 0. `CharacterAdded` in third person sets `AutoRotate` and `CameraOffset` again. The `ThirdPerson` render step keeps the relock frame, writes `LockCenter` (or `Default` while the pointer is shown) and turns the root to the camera yaw; Roblox's camera does the turning (mouse, right stick, touch drag) and stops at walls (its Popper). `CameraType` is never changed. ponytail: Shift toggles Roblox's shift lock in third person (`StarterPlayer.EnableMouseLockOption` off if players mind).
Check: the owner, with a real mouse, in a Play test: V, then moving the mouse turns the view behind the right shoulder; V back gives first person with the gun view; open and close the Menu in third person -> the pointer shows, then the view turns again. In Play, V gives `CameraType` Custom, `CameraMode` Classic, `CameraMinZoomDistance` 11 and the Humanoid's `CameraOffset` (2, 1.5, 0); V again gives LockFirstPerson, 0.5 and (0, 0, 0).
Status 27 Nov 2026: seen in Studio Play both ways (third person: Custom, Classic, zoom 11..11, offset (2, 1.5, 0), `AutoRotate` false, camera 11.6 from the head, body shown; first person: Custom, LockFirstPerson, 0.5..0.5, offset 0, `AutoRotate` true, body hidden; no script errors); the owner checked third person with a real mouse: "Camera works".

*M43c, buried seal plates* (owner, 27 Nov 2026: "i dont see a moon plate near the teal tower where is it"). The 4-stud voxels of `sculpt` put the ground's surface up to 2 above `top`, and the two plates that sit straight on terrain were under it: Level 5 `PlateSeal_B` top 20.5 under sandstone at 22, Level 6 `PlateSeal_B` top 0.5 under ground at 2 (every other plate, cube and receiver of Levels 5 and 6 is clear). Fix (`BuildLevels` only): right after `WriteVoxels`, `sculpt` raycasts the terrain down onto every `Plate` in its folder from 30 above and, on a hit, sets the plate's Y to the surface + half its height. The built place got the same lift: Level 5 20 -> 22.5, Level 6 0 -> 2.5.
Check: in Play, a terrain-only ray from 60 above each `Plate` in Levels 5 and 6 down to its top hits nothing (scratchpad `findplate3.lua` prints `ok` for all, `BURIED` for none).

*Part B, PvP.* Two players race the same level, each alone in their own reserved server, starting at the same moment; the first to reach the exit wins. Random races change a **rating** (Elo, start 1000) shown on its own board; Friend races are friendly (no rating change), so a second account cannot farm rating (one word, `rated`, in `launch`, if the owner wants them rated). The Solo and Duo time boards do not change.

Files: `Shared` (`C` constants, `elo`, `raceLevel`, `raceProgress`, `raceResultText`, selfTest asserts), the new `src/server/Pvp.luau` (ServerScriptService.Pvp, ModuleScript: MemoryStore and MessagingService, with stand-ins in Studio), `Data` (3 fields, `PvpRatings_v1`, `submitRating`, `topRatings`), `GameServer` (pads, queue, race life, guards, board, the Studio-only `TestPvp`), `HUDClient` (queue banner, race bars, countdown, result), `SetupPlace` (the `PvpCancel` remote and the HUD frames), `BuildLevels` (lobby pads, signs, `PvpBoard`), `BuildLobbyDecor` (the two PvP gates), `check_luau.py` (the new files), the new `src/tools/M43Check.luau`. The HUD look waits for the owner's pick on the mockup "PvP Screens" (`design/pvp/pvp-mockup.html`).

Constants (`Shared.C`): `PvpCountdown = 5` (s from both ready to GO), `PvpWaitMax = 60` (s a racer waits for the rival before the race is called off), `PvpMaxTime = 900` (s of racing before "time's up"), `PvpQueueTtl = 30` (s a queue entry lives; refreshed every 10 s), `PvpK = 32`, `PvpStartRating = 1000`, `PvpMinRating = 100`.

Pure functions in `Shared`, with the examples its selfTest asserts:
- `elo(rating, rival, score)`: `rating + PvpK * (score - 1 / (1 + 10 ^ ((rival - rating) / 400)))`, rounded to the nearest whole number, never under `PvpMinRating`. `(1000, 1000, 1)` -> 1016; `(1000, 1000, 0)` -> 984; `(1000, 1200, 1)` -> 1024; `(1200, 1000, 0)` -> 1176; `(1200, 1000, 1)` -> 1208; `(1016, 1000, 0)` -> 999; `(105, 105, 0)` -> 100 (the floor).
- `raceLevel(r)` for r in [0, 1): `2 + math.floor(r * 6)`, clamped to 2..7. `0` -> 2; `0.5` -> 5; `0.99` -> 7; `1` -> 7; `-0.2` -> 2.
- `raceProgress(steps, total)`: `math.min(steps, total) / (total + 1)`, 0 when total is 0; the exit alone gives 1. `(0, 4)` -> 0; `(2, 4)` -> 0.4; `(4, 4)` -> 0.8; `(9, 4)` -> 0.8; `(0, 0)` -> 0.
- `raceResultText(outcome, reason)`: `("Won", "Finished")` -> "You win!"; `("Won", "Left")` -> "Your rival left. You win!"; `("Lost", "Finished")` -> "Your rival finished first"; `("Lost", "Left")` -> "You left the race"; `("NoWinner", "TimeUp")` -> "Time's up. No winner"; `("Cancelled", "NoShow")` -> "Your rival did not arrive. No rating change".

Shared state (`Pvp.luau`; production: `MemoryStoreService` sorted maps and `MessagingService`; in Studio, where neither works without API access, a local table with the same calls and expiry, and a local signal for messages, so the same code runs in one server):
- Map `PvpQueue_v1`: key `tostring(userId)`, value `{ n = name, r = rating, t = server time queued }`, expiry `PvpQueueTtl`.
- Map `PvpMatches_v1`: key `tostring(userId)`, value the race id, expiry 60 s.
- Map `PvpRaces_v1`: key race id (`HttpService:GenerateGUID(false)`), expiry 3600 s, value `{ p = { idA, idB }, n = { u<id> = name }, r = { u<id> = rating }, level, rated, ready = { u<id> = true }, startAt?, done = { u<id> = ms }, winner? (a user id, or 0 for no winner), cancelled? }`.
- Map `PvpLock_v1`: key `"lock"`, value the matching server's `game.JobId`, expiry 5 s.
- Topic `"PvpR" .. raceId`: messages `{ u = userId, k = "p", p = progress }`, `{ u, k = "f", ms }`, `{ u, k = "q" }`.
- API (every write is one `UpdateAsync`, so two servers never both win): `Pvp.join(id, name, rating, now)`, `Pvp.refresh(id, name, rating, t)` (keeps an entry alive; false when it is gone, and it never makes one, so a player another server just matched cannot be queued again; the lobby re-joins only when the entry is gone and no match came), `Pvp.leave(id)`, `Pvp.newRace(a, b, rated, level)` (a and b are `{ id, name, rating }`; returns the race id), `Pvp.matchOnce(jobId, r)` (takes the lock or returns 0; sorts the queue by `t`, pairs 1 with 2, 3 with 4, and so on; each pair gets `newRace(..., true, Shared.raceLevel(r))`, a match entry each, and leaves the queue; an odd one out waits; returns the number of pairs), `Pvp.takeMatch(id)` (the race id once, then nil), `Pvp.getRace(raceId)`, `Pvp.ready(raceId, id, now)` (sets ready; when both are ready and there is no `startAt` and no `cancelled`, `startAt = now + PvpCountdown`), `Pvp.finish(raceId, id, ms)` (`done[id] = ms`; `winner = winner or id` unless cancelled), `Pvp.forfeit(raceId, id)` (no winner and not cancelled -> `winner` = the other), `Pvp.cancel(raceId)` (no `startAt` -> `cancelled = true`), `Pvp.timeUp(raceId)` (no winner -> `winner = 0`), `Pvp.publish(raceId, msg)`, `Pvp.subscribe(raceId, fn)` (returns a connection), `Pvp.selfTest()`.
- `Pvp.selfTest` (local tables, run by GameServer at start in Studio): join 1 (t 5), 2 (t 3), 3 (t 9), `matchOnce` -> 1 pair; `takeMatch(1)` equals `takeMatch(2)`, a second `takeMatch(1)` is nil, `takeMatch(3)` is nil and 3 is still queued; the race's `p` is `{2, 1}` (oldest first), `rated` true, level in 2..7. `ready(race, 2, 100)` -> no startAt; `ready(race, 1, 104)` -> startAt 109; `ready(race, 2, 106)` -> still 109. `finish(race, 1, 60000)` -> winner 1; `finish(race, 2, 58000)` -> winner still 1; `forfeit(race, 1)` -> winner still 1. A new race: `cancel` -> cancelled, then `ready` both -> no startAt. Another: both ready, then `cancel` -> not cancelled. Another: `forfeit(race, a)` -> winner b; `timeUp` -> still b. Another: `timeUp` -> winner 0. With the lock held by another job id, `matchOnce` -> 0.

The lobby (lobby-local studs, as `BuildLevels` makes the lobby; south is +z, the spawn is at z 30): `PvpFriendPad` 16 x 1 x 12 at (-24, 0.5, 36) and `PvpRandomPad` 12 x 1 x 12 at (24, 0.5, 36), both `EMBER`; `PvpFriendSign` at (-24, 6, 43) "PVP FRIEND\ntwo players stand here", `PvpRandomSign` at (24, 6, 43) "PVP RANDOM\nrace anyone online", both turned to face north; `Workspace.Boards.PvpBoard` like the other two at (28, 7, -44), its `List` starting "PvP ratings". The new signs and board are slate 2A2F38, not indigo (no purple on new things). `BuildLobbyDecor` puts a gate (as `SoloGate`) behind each pad at z 43.5, facing north, `EMBER` strips, crest two crossed blades of light. GameServer drives the pads like Solo and Duo (`C.LobbyCountdown`):
- Friend pad, exactly 2 players for 5 s: `launch(group, "Friend")` makes `newRace(a, b, false, raceLevel(math.random()))` and sends each player to their own reserved server with teleport data `{ pvpRace = raceId }` (one `TeleportAsync` per player, `ShouldReserveServer`). In Studio the sign says "In Studio, test PvP on the Random pad".
- Random pad, 1 player for 5 s: the player joins the queue (`Pvp.join`), the sign says "Searching...", and they get `Notify("PvpQueue", { state = "Searching", rating })`. They may walk away; `PvpCancel`, leaving the server or starting a Solo or Duo run takes them out (`Notify("PvpQueue", { state = "Off" })`). A lobby server with someone queued runs, every 2 s: refresh its entries older than 10 s, `Pvp.matchOnce(game.JobId, math.random())`, then `takeMatch` for each of its queued players; a match gives `Notify("PvpQueue", { state = "Found", rival, rivalRating })` and 2 s later the teleport (in Studio: `startRace` in this server).

The race server (a reserved server whose first player's `GetJoinData().TeleportData.pvpRace` is a string):
- `startRace(player, raceId)`: the record must exist and list the player (else a toast "That race is over" and a normal run). Sets ReplicatedStorage `PvpRace`, `PvpRival`, `PvpRivalRating`, `PvpRated`, `PvpState = "Waiting"`, `PvpRivalProgress = 0`, player `PvpProgress = 0`; `goToLevel(level, "Race")` (Phase "Run", unranked for the time boards); calls `Pvp.ready`; subscribes to the topic.
- Waiting and Countdown: the racer stands anchored on Order 0 (`placeAtCheckpoint` and a new character keep the root anchored until GO); `RequestSwitch` is denied (`NoSwitch`) and `ShootPortal` ignored. Every 1 s it reads the record: `cancelled` -> the result `Cancelled`/`NoShow`; `startAt` set -> `PvpState = "Countdown"`, `PvpStartAt = startAt`; after `PvpWaitMax` s of waiting -> `Pvp.cancel` (if `startAt` came in meanwhile, the countdown goes on).
- GO at `startAt`: `PvpState = "Racing"`, `RunStart = LevelStart = startAt`, the root unanchored.
- Progress: a checkpoint reached for the first time this race, or a seal latched (Levels 5 and 6), is one step; `total` = the level's checkpoints with Order above 0, plus 3 on a seal level. Each step sets `PvpProgress = raceProgress(steps, total)` and publishes `p`; the rival's `p` sets `PvpRivalProgress`.
- The exit (`completeLevel` in a race): `ms = (now - startAt) * 1000`, `Pvp.finish`, publish `f`, then the result. A rival's `f` or `q`, or a 5 s read of the record showing a winner, gives the result too. After `PvpMaxTime` s: `Pvp.timeUp`, then the result.
- The result (once): outcome from the record (`cancelled` -> Cancelled; winner me -> Won; winner the rival -> Lost; winner 0 -> NoWinner). A rated Won or Lost sets `pvpRating = elo(mine, theirs, 1 or 0)` with both ratings as stored in the record when the race was made, adds to `pvpWins` or `pvpLosses`, sets the player's `PvpRating`, and `Data.submitRating`. `Notify("PvpResult", { outcome, reason, ms?, rivalMs?, rating, change, text = raceResultText(outcome, reason) })`, `PvpState = "Done"`, the root unanchored; the player may play on (unranked) or press Lobby.
- Leaving before the result (the Menu's Lobby button or quitting): while Waiting, `Pvp.cancel` (no rating change); in Countdown or Racing, a loss (the rating is set before `Data.release`, then `Pvp.forfeit` and publish `q`), and the rival wins with reason `Left`. ponytail: a racer who leaves in the instant between the rival's ready and their own next read is cancelled, not charged a loss.
- Not allowed in a race: Level Select (toast "Finish the race first"), Skip (the Menu hides it while `PvpRace` is set), a paid hint (the free hint still works; then a toast "Only the free hint in a race").

Saved data (5.7) adds `pvpRating = 1000`, `pvpWins = 0`, `pvpLosses = 0`. `Data.submitRating(userId, rating)` writes `OrderedDataStore("PvpRatings_v1")`; `Data.topRatings(n)` returns the n highest `{ key, rating }`. `refreshBoards` writes `PvpBoard`: "PvP ratings", then "1. Name  1234" lines. The player attribute `PvpRating` is set on join.

Remote `PvpCancel` (client -> server, no payload; ignored unless the player is queued). Studio only: `RemoteFunction TestPvp(action, ...)`: `("SelfTest")` -> `pcall(Pvp.selfTest)`; `("Queue", fakeId, rating, level)` queues a fake player and makes the next match use `level`; `("Queued", id)` -> is that id queued; `("Rival", "ready" | "progress" | "finish" | "quit", value)` acts as the rival of the race in this server; `("WaitMax", seconds)` sets `PvpWaitMax` for the check.

HUD (race bar A, twin bars, picked by the owner 27 Nov 2026; `SetupPlace` builds, `HUDClient` fills): `PvpQueue` (banner with `Text` and `CancelButton`; Cancel is also the C key while searching, since the first-person mouse is locked; "Rival found" turns the button into a gold "Ready" label; hidden once `PvpRace` is set), `PvpBar` under the timer (rows `You` gold and `Rival` cyan, each `Who`, `Track.Fill` sized by progress, `Percent`; the toast moves below it during a race), `PvpCenter` (the wait panel: `Eyebrow` "PVP RACE · RATED" or "· FRIENDLY", `Vs`, `Level` "Level 4 · Seesaw", `Status` "Waiting for <rival>..." then "<rival> is here. Get ready!"), `PvpCount` (3, 2, 1 in the last 3 s, then "GO!" for 1 s; TextSize 100 with a UIScale of 2.2, since Roblox draws no text above 100), `PvpResult` (`Title` = the server's text, `Times` with `You` and `Rival` when the reason is Finished or TimeUp, `Rating` like "Rating 1016 (+16)" or "Friendly race", `LobbyButton` with `Modal`, `StayButton` "Play on"). Skip is hidden while `PvpRace` is set. Non-ASCII text in Luau strings is written as `\u{B7}` escapes: the Command Bar install turns a raw "·" into "Â·".

Edge cases:
| Situation | Result |
|---|---|
| The rival never arrives (teleport failed, quit in the lobby) | after 60 s "Your rival did not arrive. No rating change"; play on or Lobby |
| Both arrive 15 s apart | the first waits anchored; GO is 5 s after the second is ready, the same moment in both servers |
| A racer resets or falls while waiting | back on Order 0, still anchored |
| Both reach the exit within a second | the first `Pvp.finish` to land wins in both servers |
| A message is lost | the 5 s read of the record still gives the result |
| A queued player is matched just as they cancel | they are not teleported; the rival is called off after 60 s |
| Two lobby servers match at once | only the lock holder matches; the other tries again in 2 s |
| The same player queues in two servers | one key per user id; the newest entry wins |
| A rating would drop under 100 | it stays at 100 |

Check: `Shared.selfTest` asserts the examples above; GameServer runs `Pvp.selfTest` at start in Studio. `src/tools/M43Check.luau` (Play, 1 player, Command Bar, client; it listens to `Remotes.Notify`) prints `done: 0 failed`. Its PASS lines: "selfTest" (`TestPvp("SelfTest")` true); "lobby" (the two pads, signs and `PvpBoard` exist, the board's `List` starts "PvP ratings"); "queue" (`TestPvp("Queue", -1, 1000, 2)`, stand on `PvpRandomPad`: within 8 s `PvpQueue` Searching, then Found with rival "Rival", then `PvpRace` set, Level 2, `PvpState` "Waiting", root anchored); "countdown" (`Rival ready`: within 2 s "Countdown", `PvpStartAt` 4 to 6 s ahead; a `RequestSwitch` leaves `World` unchanged); "go" (by `PvpStartAt` + 1 s: "Racing", `RunStart` equals `PvpStartAt`, root not anchored); "rival bar" (`Rival progress 0.5`: within 2 s `PvpRivalProgress` 0.5 and `PvpBar.Rival.Track.Fill` X scale 0.5); "win" (onto Level 2's exit: `PvpResult` Won, rating 1016, change 16, `PvpRating` 1016); "loss" (a second race against -2 at 1000, after GO `Rival finish 60000`: Lost, rating 999); "rival left" (a third race, `Rival quit` after GO: Won, reason Left); "no show" (`WaitMax 5`, a fourth race with no ready: within 8 s Cancelled, rating unchanged); "cancel" (queue on the pad, then `PvpCancel`: `PvpQueue` Off and `Queued` false). `M29Check`, `M37Check` and `M10Check` stay at 0 failed. After publishing, the owner and a friend: one Friend race and one Random race between two devices (the cross-server parts only run in a live game).
Status 27 Nov 2026 (Studio, 1 player, after Shared, Pvp, Data, GameServer, HUDClient installed and SetupPlace, BuildLevels, BuildDecor, BuildLobbyDecor run): `[Shared] self-test ok`, `[Pvp] self-test ok`; `M43Check` 11 PASS lines, done: 0 failed (twice); `M29Check`, `M37Check`, `M10Check` 0 failed; `M42Check` 0 failed in a fresh Play (once, run after five other checks in one Play, the gold walk-in missed pillar 2); `M9Check` 0 failed (one earlier run counted 3 auto-flips in its window). Seen on screen: the Searching and Rival found banner, the wait panel, 3, 2, GO!, the cyan rival bar at 60%, the Lost result "Rating 1000 (-15)", Play on. Not testable in Studio: the teleports, MemoryStore, MessagingService and two real players.

**M45, island exits lock until every seal is lit** (players, 1 Dec 2026: Level 5's exit could be used before all its puzzles were done). Cause: `GameServer.onExit` ended the level on any touch of the `Exit` part; on Levels 5 and 6 the only lock was the three `SealGate_*` movers on the exit bridge (2 thick, 18 tall, 28 wide), a physical wall with no server check behind it. Anything that puts a character past them reaches a live exit: a jump that clears 18 (standing on `Cube_B` (top 3) or a partner's head, then a Night jump, which reaches 16), or a client that moves its own character (Roblox gives each client its character's physics). Portals are not a route: they only stick to `PortalWall` parts and there is none past the gates.
Fix (`GameServer` only, no rebuild): `onExit` first reads `litSeals("L<n>_Seal")` for the level being played; when that level has an `L<n>_SealA` signal and fewer than 3 seals are latched, the touch does nothing but a toast to that player, `"Light every seal first (<lit>/3)"`, at most once per `C.ToastSeconds` (the same per-player clock as "Bring the lantern"). Examples: Level 5, seals "" -> toast "Light every seal first (0/3)", no `LevelComplete`; seals "AB" -> "(2/3)", no `LevelComplete`; seals "ABC" -> `completeLevel()`. Levels without seal signals (1 to 4, 7) are unchanged. The seal gates stay as they are: shut until their seal, so the lock is also seen. Studio only: `Remotes.TestLatch` (RemoteEvent, name) latches that signal of the level being played as if its plates were pressed.
Other levels: Level 6 had the same flaw and is fixed by the same check. Level 1's exit sits behind `DawnDoor` (`L1_Exit`, a physical door only, 18 tall), so it shares the flaw in kind but is not covered (M5Check walks into that exit without the plates; a lock there needs M5Check changed too). Levels 3 and 7 need the lantern, which the server already checks. Levels 2 and 4 have no puzzle in front of the exit.
Check: `src/tools/M45Check.luau` (Play, 1 player, Command Bar, client) prints `done: 0 failed`. For Levels 5 and 6 each: "locked, 0 seals" (in the exit, toast "Light every seal first (0/3)", no `LevelComplete`, `Level` unchanged), "locked, 2 seals" (after `TestLatch` A and B: toast "(2/3)", no `LevelComplete`), "open, 3 seals" (after C: `SealGate_A` 10+ lower and `LevelComplete` with that level).

**M47. R6 jumps** (players, Dec 2026: R6 jumps look bad). Not seen in Studio by the writer: the cause below is read from the code and from Roblox's default R6 `Animate`, and `M47Check` is how it gets seen.

*Cause.* Nothing of ours plays, stops or changes an animation, a joint or the Humanoid's jump numbers; every character runs Roblox's default `Animate`. The R6 one shows its jump pose (`Animate.jump.JumpAnim`) for a fixed 0.3 s after take-off and then fades to its fall pose (`Animate.fall.FallAnim`), checked every 0.1 s. That timer is built for Day gravity (196.2, JumpPower 50: rises 0.26 s, lands at 0.51 s, so the fall pose barely shows). Night gravity is 98.1: the body rises for 0.51 s, so an R6 body switches to the stiff fall pose about 0.2 s before the apex, while still going up, and holds it for about 0.7 s. R15's `Animate` has the same timer but softer poses. Body hiding (first person), third person (`AutoRotate` off, root turned to the camera yaw) and world flips do not touch animation.

*Change (`WorldClient` only, `r6AirPose(character)`, run on `CharacterAdded` and for the current character).* Returns at once unless `Humanoid.RigType == R6`, or if `Animate.jump`'s `Animation`, the `Animator` or the root is missing after 5 s. Loads that same jump `Animation` on the `Animator` as a track named `R6Rise`, priority `Movement` (over `Animate`'s Core tracks), `Looped`. Every Heartbeat: rising = state `Jumping` or `Freefall` and root `AssemblyLinearVelocity.Y > 0` and the player attribute `TestR6PoseOff` not set; rising -> `Play(0.1)`, not rising -> `Stop(0.2)` (only on a change). The loop ends when the character leaves the world. No physics, no `Animate` edit, no new asset; the track replicates, so the other player sees it.

Examples: R6, Night jump from flat ground -> 0 to 0.51 s `R6Rise` (jump pose), then `FallAnim` (already started by `Animate` at about 0.3 to 0.4 s, under `R6Rise`) until landing, then idle. R6, Day jump -> `R6Rise` 0 to 0.26 s, the same pose `Animate` shows anyway; nothing looks different. R15 -> `r6AirPose` returns, nothing changes. Peak height with and without `R6Rise` equal.

| Edge case | Result |
|---|---|
| World flip mid-jump (key or jump-flip mode) | rising is read from the velocity, so the pose follows the new gravity's apex; a flip at take-off in jump-flip mode is the new world's jump |
| Walking off a ledge (Freefall, falling) | Y velocity <= 0: `R6Rise` never plays, `Animate` as before |
| Third person | no interaction; the root turn sets the CFrame, not the velocity |
| Respawn / Reset | the old loop ends with the old character; `CharacterAdded` starts a new one (R6 or not checked again) |
| Lifted while standing (a mover, a seesaw) | state `Running`, not air: no `R6Rise` |
| Dead mid-jump | state `Dead`: stopped |

The contract line in 2.10 ("The game is R15 only") and 5.1 (Avatar type R15 only) stand; the saved place has `StarterPlayer.GameSettingsAvatar` R15. If R6 bodies reach the live game, the Avatar Settings (`PlaceAvatarRules`) published on the site allow them; the owner decides whether to keep that.

Check: `src/tools/M47Check.luau` (Play, 1 player, Command Bar, client), run twice. R6 run (the Command Bar cannot set `GameSettingsAvatar`, so in Play: `TestGoToLevel(0)` first, then the Server Command Bar swaps the character for a plain R6 body, `Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)` set as `player.Character`): on the level 0 spawn, Day then Night, one jump with `TestR6PoseOff` and one without; PASS lines: headroom, in Day/Night, Day/Night height unchanged (peak root height with and without the fix within 0.15), Day/Night jump pose at the apex (`R6Rise` playing on the last rising frame), Day/Night jump pose gone after the apex (a stopped track blending out, `WeightTarget` 0, does not count), Night fall pose while falling (`FallAnim` playing at 60 % of take-off speed down), Day/Night landing (neither track 0.5 s after `Landed`), Night jump twice the Day jump (ratio within 0.2 of 2); `done, 0 failed`. R15 run (a fresh Play): the same heights lines and Day/Night R15 untouched (`R6Rise` never played), `done, 0 failed`. Then by eye, an R6 Night jump in third person: arms up while rising, fall pose only on the way down.

**M44. Buy from the Wardrobe; the Menu fits a phone** (owner, 1 Dec 2026: skins can only be equipped in the Wardrobe, and on mobile the Menu has no reachable Close). Files: `HUDClient` only (`promptPass`, `wardrobeOffer`, `menuFit`, `openMenu`, `refreshPreview`, `getButton`, the swatch strips, `refreshWardrobe`), `check_luau.py` (the new file), the new `src/tools/M44Check.luau`. No server, `Shared` or `SetupPlace` change: every purchase goes through a path that already exists and is checked by the server or by Roblox.

*Part A, Buy in the Wardrobe.* What there is to buy with (read from `Shared` and `Shop`): Robux game passes (the four Shop passes, and one pass per crate skin at its tier's `price`) and Dust (`Shop.craft`, a crate skin not earned, at its tier's `craft`). Sparks never buy a skin (only rentals, M35). Earned items (`source` spark, login or wheel) have no price anywhere; Star Shard items unlock by shards.
- `promptPass(key)`: the one Robux path, now used by the Shop's pass buttons, the Crates tab's Buy and the Wardrobe strips. Owned (`ownedPasses`) -> nothing; `C.Passes[key]` 0 -> a warn and the toast "Not on sale yet"; else `MarketplaceService:PromptGamePassPurchase`. The client sends no price: Roblox shows and charges the pass's price, and `Shop.owns` reads ownership from `UserOwnsGamePassAsync` and `PromptGamePassPurchaseFinished`.
- `wardrobeOffer(item)` -> `(passKey, robux)` or nil: `FlashPetals` -> `("FlashPack", 99)`; `GunEmber` -> `("GunEmber", 199)`; `GunCrown` -> `("GunCrown", 799)`; `GunAurora`, `ShotEmber`, `GunEclipse` -> nil (earned); `OutlineRose`, `Default` -> nil.
- Every swatch is 84 x 64 (was 44): the name on top, a 20 tall strip `Buy` at the bottom. `refreshWardrobe` sets the strip: worn -> "Worn" (inert); wearable -> "Equip" (equips); not wearable with an offer -> gold "R$<price>" (`promptPass`); `source` spark -> "Crate only", login or wheel -> "Rewards", shards -> "<n> Shards" (all inert). A purchase changes `Passes` or `GunSkins`, `refreshMenu` runs, and the strip turns to "Equip" without reopening the Menu.
- The preview's `GetButton` for a crate skin that is not earned and not owned: "Craft <craft>" when `Dust >= craft` (fires `CraftSkin`, as the Crates tab does), else "Need <craft> Dust" at TextTransparency 0.4 and inert. For an earned skin it stays "Get it" (opens Rewards). The Crates tab no longer opens from it.

Edge cases:
| Situation | Result |
|---|---|
| Not enough Dust | the button says "Need 60 Dust" and fires nothing; `Shop.craft` refuses anyway; Dust unchanged |
| Not enough Robux | Roblox's own window says so; no charge |
| Already owned | no R$ strip ("Equip" or "Worn"); `promptPass` returns; `Shop.craft` refuses |
| A crate reel is spinning | the `Reel` (ZIndex 40, Active) covers the whole Menu, so no strip or Craft can be pressed; the crate's skin is saved before the reel plays, so a buy after it sees the skin owned |
| Double click | Craft: the second `CraftSkin` finds it owned and is refused, one charge; R$: Roblox opens one window and a pass is bought once |
| Pass id 0 (today all of `C.Passes`) | toast "Not on sale yet", nothing else |

Proposed for the owner (not built; those skins stay "Crate only" or "Rewards" until approved): Spark Crate items craftable for Dust at 1.5 times their tier's `craft` (Rare 90, Epic 225, Legendary 600, Mythic 1500), never for Robux, so Sparks stay earned-only; the login and wheel exclusives (Dawnbreaker, both Eclipses) stay unbuyable.

*Part B, the Menu on a phone.* `SetupPlace` makes the Menu 620 x 520, centred (AnchorPoint 0.5, 0.5), the HUD `IgnoreGuiInset`; Close sits at (444, 464) in the Menu, 160 x 44. On an 812 x 375 screen the Menu's top was at -72 and Close at y 392 to 436, under the screen's bottom (375); the same on 667 x 375.
- `menuFit()` = `math.min(1, (w - 24) / 620, (h - 24) / 520)` with `(w, h)` = `hud.AbsoluteSize` (in Studio the player attribute `TestViewport`, a Vector2, stands in). 812 x 375 -> 0.675; 667 x 375 -> 0.675; 1280 x 720 -> 1; 1920 x 1080 -> 1; 600 x 900 -> 0.929.
- `openMenu` pops from `0.92 * fit` to `fit` (was 0.92 to 1). `hud.AbsoluteSize` changing (a phone turned, a window resized) or `TestViewport` changing sets `UIScale.Scale = menuFit()`.
- At 812 x 375 Close is then at x 497 to 605, y 325 to 355 (30 tall); at 667 x 375 x 424 to 532, same y. Every screen 644 x 544 or larger keeps scale 1, so the desktop Menu does not change.
- M (and DPadUp) still toggle the Menu (`OpenMenu`, unchanged). Roblox gives games no back gesture (Android's back opens Roblox's own menu), so there is none to bind.

Check: `src/tools/M44Check.luau` (fresh Play, 1 player, Command Bar, client) prints `done: 0 failed`. Its PASS lines: "unowned priced skin shows Buy" (an unowned Mythic crate skin's strip is "R$799" and Active); "earned skin: Crate only, no button" (`GunAurora` "Crate only", not Active); "worn skin: Worn, no Buy"; "pass item: the Shop's pass price" (`FlashPetals` "R$99", or Equip/Worn when owned); "too little Dust: refused" (that Mythic previewed: button "Need 1000 Dust"; `CraftSkin` -> not owned, Dust unchanged); "enough Dust: exactly 60 once, owned" (Dust brought to 60 or more with `TestCrate(0)`, an unowned Rare previewed: button "Craft 60"; `CraftSkin` fired twice -> owned, Dust exactly 60 less); "card switches to Equip" (its strip "Equip" with the Menu still open); "Close on screen at 812x375" and "at 667x375" (`TestViewport`, Menu reopened: Close's rect, moved from the real screen's centre to the phone's, lies inside it and is at least 28 tall); "desktop unchanged" (no `TestViewport`, a screen 644 x 544 or larger: scale 1); "M still toggles the Menu" (`OpenMenu` bound to M). `M11Check`, `M30Check`, `M31Check` and `M35Check` stay at 0 failed. The owner, on a phone: open the Menu, tap Close.

**M46. Hall of Fame, and a reward for the Level 5 exit exploit report** (owner, 1 Dec 2026: reward "synodaj", who reported the Level 5 exit exploit: a Hall of Fame board, one month of VIP, and a "Bocchi themed" portal gun skin). The account: the public lookup `POST users.roblox.com/v1/usernames/users` has both spellings; `Syniodaj` is UserId **9269848466** (display name "Synodaj", made 21 Aug 2025) and is the 1st-place name on the Solo board (the board prints `GetNameFromUserIdAsync`, the username); `synodaj` is UserId 1413106060 (made 15 Jan 2020, display "synodaj"), not on any board. The reward goes to 9269848466. Every grant is keyed by UserId, never by name. The skin: Bocchi the Rock! is someone else's work, so the skin is an original pink rock look with none of its characters, names, logos or designs.

Part A (done in this milestone). Files: `Shared` (`HallOfFame`, `hallOfFameText`, `hallOfFameGrant`, selfTest), `Data` (default `hofVip = false`), `Rewards` (`hallOfFame`, called at the end of `onLoad`; Studio-only `TestRewards("hof", userId, forget)`), `GameServer` (`refreshBoards` writes the board), `BuildLevels` (the board), the new `src/tools/M46Check.luau`, `check_luau.py`.
- `Shared.HallOfFame = { { userId = 9269848466, name = "Syniodaj", note = "Found the Level 5 exit exploit", vipDays = 30 } }`. A new entry is one line; `vipDays` is optional (an entry without it is on the board only).
- `Shared.hallOfFameText()` -> `"Hall of Fame\nSyniodaj  Found the Level 5 exit exploit"` (one `name  note` line per entry, in list order).
- `Shared.hallOfFameGrant(data, userId, now)`: if `data.hofVip` -> false, nothing changes. Else the first entry with this `userId` and a `vipDays` sets `data.hofVip = true` and `data.vipUntil = extendUntil(data.vipUntil, now, vipDays * 86400)` -> true. No entry -> false, nothing changes. Examples: `({ vipUntil = 0 }, 9269848466, 1000)` -> true, vipUntil 2593000; the same table again at 5000 -> false, 2593000; `({ vipUntil = 9000 }, 9269848466, 1000)` -> vipUntil 2601000 (from the later of now and the VIP left); `({ vipUntil = 0 }, 1413106060, 1000)` -> false, 0, no `hofVip`.
- `Rewards.hallOfFame(player)` runs after `Rewards.login` in `onLoad`: a `_failed` load (outside Studio) gives nothing (tried again on the next join, since nothing was recorded); a grant saves at once (`Data.save`), refreshes `VipUntil`, and 5 s later toasts "Hall of Fame! VIP: 30 days left". Rejoining gives nothing more: `hofVip` is saved with the data.
- `Workspace.Boards.HallOfFameBoard`: like the Solo board, 10 x 12 x 1 at lobby (-8, 7, -44) (west of Solo, the north wall lantern at x -8 behind it as behind the others), slate 2A2F38 (no new indigo), `List` text gold F2B53A, starting "Hall of Fame". `refreshBoards` sets its `List` to `hallOfFameText()` every `BoardRefresh` (first at server start), so a new entry needs no rebuild.

Check A: `Shared.selfTest` asserts the examples above. `src/tools/M46Check.luau` (Play, 1 player, Command Bar, client; BuildLevels run with this version) prints `done: 0 failed`; its PASS lines: "Shared.selfTest"; "fake player: first join" (a `{ vipUntil = 0 }` with UserId 9269848466 -> VipUntil = now + 2592000, `hofVip` true); "fake player: second join unchanged" (false, VipUntil the same); "fake player with VIP left: extends from its end" (now + 5 days -> now + 35 days); "another UserId (synodaj, 1413106060): nothing"; "server: granted once" (`TestRewards("hof", 9269848466, true)` -> true and VipUntil within 5 s of server now + 30 days, then `("hof", 9269848466)` -> false and VipUntil unchanged); "board lists the entry" (`HallOfFameBoard.List.Text` starts "Hall of Fame\nSyniodaj  Found the Level 5 exit exploit"). `M34Check` stays at 0 failed. Live, after publishing: when 9269848466 next joins, the server log has no error, their VIP tag shows and `VipUntil` is about 30 days ahead; on a second join it is the same.

Part B, the reward skin (owner, 1 Dec 2026: picked D "Soundcheck" on the mockup "Reward Skin Options", `design/cosmetics/reward-skin.html`; A "Feedback", B "Encore" and C "Power Chord" were not picked). It uses only generic colours and shapes: no character, face, hair, name, logo, show text or artwork, and no text in the game or on its store page names a show. No mesh upload: the stripes and charms are welded Parts. Files: `Shared` (the Gun item, its M31b finish, `SkinImages`, `Signature.SigStageLight`, `dressGun` `paint` and `bits`, `hallOfFameSkin`, `rentPrice`, selfTest), `Data` (default `hofSkin = false`), `Rewards` (`hallOfFame` gives the skin; `TestRewards("hof", id, true)` also forgets `hofSkin` and the owned skin), `HUDClient` (`SOURCE_LOCK.hof`, the Wardrobe strip and lock text), `assets/textures/skins/render_skins.py` (`paint`, `bits`, `--only ID`), `assets/textures/skins/GunSoundcheck.png`, `UPLOAD.md`, `M46Check`.
- `Shared.Cosmetics.Gun` entry `GunSoundcheck` "Soundcheck": Legendary, `source = "hof"`, body F2A7BF SmoothPlastic, accent FF7FA8 Neon cycling FF7FA8 and FFE1EA, `fx` pink sparkles, finish `glow` FF9CBC brightness 2 and a pink `aura`, `shot = "SigStageLight"` (core FFE1EA, trail FF9CBC to FFE1EA, pink sparkle, a pink burst on landing), `paint = { Barrel = 111216 Glass (gloss black), Core = FF9CBC Neon }`, and six `bits`.
- `Shared.dressGun`: `paint[p.Name]` sets that part's colour and material after its role. `bits` are Parts in the Folder `SkinBits` (cleared on every dress, like `SkinModel`): each at `off` studs from the centre of the part `on` in that part's axes (x across, y up, z back from the muzzle), sized `size + on.Size * grow`, `mirror` adding one at -x, welded to the Handle (anchored on an anchored copy), no collision, query, touch or shadow, massless. Soundcheck's bits: two white stripes (0.02 x 0.035 x 0.6 of the Body's length) on each side of the Body at y +0.02 and +0.09, z -0.3; a 0.3 string with a FFD23F cube (0.14) and a 0.45 string with a 3E8BFF cube under the Barrel's back end. ponytail: the charms do not sway; the no-mesh fallback gun places bits elsewhere.
- Not sold anywhere: `source = "hof"` keeps it out of both crates, crafting and the login and wheel pools; `rentPrice("GunSoundcheck")` -> nil (`rentPrice("GunAurora")` unchanged); `wardrobeOffer` -> nil (it has a `source`). For anyone without it, the Wardrobe strip reads "Hall of Fame", the lock line "Hall of Fame" and the Crates reel "Locked: Hall of Fame".
- `Shared.HallOfFame[1].skin = "GunSoundcheck"`. `Shared.hallOfFameSkin(data, userId)`: `({}, 9269848466)` -> "GunSoundcheck", `hofSkin` true; again -> nil; `({}, 1413106060)` -> nil. Apart from `hofVip`, so an account that already had the VIP still gets the skin once. `Rewards.hallOfFame` gives it with `Shop.giveItem` (into `gunSkins`, so the Wardrobe shows it owned and Equip works), saves, and 7 s later toasts "Hall of Fame! Soundcheck is in your Wardrobe".
- Icon: `python -I assets/textures/skins/render_skins.py --only GunSoundcheck` writes `GunSoundcheck.png` (the base gun with the paint and bits as boxes, the Legendary halo); `--check` prints `ok: 35 gun skins`. `Shared.SkinImages.GunSoundcheck = ""` until the owner uploads it (UPLOAD.md).

Check B: `Shared.selfTest` asserts `hallOfFameSkin` as above, `rentPrice("GunSoundcheck") == nil`, `firedShot("GunSoundcheck", "ShotEmber") == "SigStageLight"` and 6 bits. `M46Check` adds "skin: another id does not own it" (`TestRewards("hof", 1413106060, true)` -> `GunSkins` attribute has no GunSoundcheck), "skin: first join owns it" (`("hof", 9269848466, true)` -> `GunSkins` has it), "skin: second join unchanged" (`("hof", 9269848466)` -> `GunSkins` the same text), "skin: dressed" (a copy of `StarterPack`/`Backpack` Portal Gun dressed with `Shared.dressGun(copy, "GunSoundcheck")` has `SkinBits` with 8 parts, Barrel 111216 Glass, Core FF9CBC), "skin: not sold" (no `Shared.rollCrate(r, crate)` for r in 0..1 step 0.001, crate nil and "Spark", returns it; `rentPrice` nil). Seen after install: equip Soundcheck in the Wardrobe, the held gun is pink with the black barrel, stripes and the two charms, and the shot is pink.

**M48. Gun skin pictures** (owner, 1 Dec 2026: the portal gun skin pictures in the Menu and on the crate reel look bad; replace them with clean, consistent renders). Today: the crate reel draws each card as a ViewportFrame of the dressed gun (side-on camera, flat `Ambient` light, no Neon glow or particles, 40 of them made the reel stutter and need culling); the Wardrobe's Gun swatches are plain body-colour blocks with the name; the Crates skin list (where skins are bought; the Shop tab sells passes only) has no picture. Waits for the owner's pick on the mockup `design/cosmetics/skin-images.html` before anything is uploaded.
Files: the new `assets/textures/skins/render_skins.py` (numpy + Pillow software renderer; no Blender on this PC) and its 34 outputs `assets/textures/skins/<id>.png`, `assets/textures/skins/UPLOAD.md` (file -> skin id), `design/cosmetics/skin-images.html` and `design/cosmetics/skin-images-old/<id>.png` (the old reel cards, rebuilt offline with the reel's camera), `Shared` (`SkinImages`, a selfTest assert), `HUDClient` (`skinIcon`; the Crates skin rows, the reel cards, the Wardrobe Gun swatches and `refreshWardrobe`). No server or `SetupPlace` change.
- `render_skins.py` reads the Gun list, each item's `rarity`, `body`, `bodyMaterial`, `accent`, `accentMaterial` and first `cycle` colour, and `Shared.Rarities` colours straight from `Shared.luau`. A Mythic with an entry in `assets/models/mythic_props.json` is drawn from its `mythic_<key>.obj` with that file's colours, materials and transparency; every other item from `portal_gun.obj` with SetupPlace's part colours and the roles of `Shared.dressGun` (Body, Shroud, Barrel, Grip take `body`; Prongs, Rings, Sight take `accent`, Neon unless `accentMaterial`). One camera for all: orthographic, 28 degrees round from side-on toward the muzzle, 16 degrees above; key, fill and rim lights; Neon parts unlit and bloomed; 2x supersampled; the model fitted to 74 % of the frame. Behind it a soft glow in the rarity colour (`C8D2DC` for the free colours). Output: 512 x 512 RGBA, transparent outside the glow.
- `Shared.SkinImages[id]`: one entry per Gun item, `""` until uploaded, then `"rbxassetid://<number>"`. `HUDClient.skinIcon(parent, id)` -> an `ImageLabel` "Icon" filling `parent`, or nil while the entry is `""`. Where it returns an icon: a reel card shows it (no gun model, `CurrentCamera` nil); a Crates skin row shows it at (16, 0) size 80 x 52, Crop, and moves the name and chance from x 20 to x 100; a Wardrobe Gun swatch shows it (Crop), the swatch's own text is "" and a non-interactable "Name" label sits on its bottom 16, both dimmed with the swatch when locked. Where it returns nil, each place looks exactly as before. Shot items keep the old reel card (no image).
- Edge cases: a Gun item added to `Shared` without a PNG fails `--check`; a `SkinImages` entry that is neither `""` nor `rbxassetid://<digits>`, or a Gun item with no entry, fails `Shared.selfTest`.
Check: `python -I assets/textures/skins/render_skins.py --check` prints `ok: 34 gun skins` (exit 0; it exits 1 and names the id when a PNG is missing, not 512 x 512 RGBA, or has no `SkinImages` entry); `Shared.selfTest` passes; `python -I src/tools/check_luau.py . <outdir>` prints OK for every file. After upload: `render_skins.py --check --filled` prints `ok: 34 gun skins`, and in Play with the Menu open, the `Icon.Image` of the Crates `SkinList` row `GunArctic`, of the Wardrobe Gun swatch `GunArctic`, and of a GunArctic reel card each equal `Shared.SkinImages.GunArctic`.
Status 1 Dec 2026: renders made, `--check` ok: 34, `--check --filled` exits 1 (nothing uploaded), check_luau OK. Not seen in Studio. Waiting on the owner: approve the mockup, then upload per `UPLOAD.md`.
Status 1 Dec 2026, later: the owner approved the mockup; the 35 PNGs (with GunSoundcheck) uploaded through Studio's Asset Manager bulk import as Image assets, their ids put in `Shared.SkinImages` from the Asset Manager's "Copy Info" list by name. `--check --filled` prints `ok: 35 gun skins`; in Play every Wardrobe Gun swatch's `Icon.Image` equals its `SkinImages` entry (35 of 35) and the cards show the renders.
*M48 Shots* (owner, 1 Dec 2026: the shot icons don't look good either). Today a Shot has no picture: its Wardrobe swatch is a block in `trail[1]`, its reel card the plain Default gun with `addStreak`'s two flat bars and a Day-gold ball. Waits for the owner's pick on `design/cosmetics/shot-images.html` before anything is uploaded. Files: `render_skins.py` (`read_shots`, `draw_shot`, `finish` split out of `render` and shared, `check(filled, shots)`, the `--shots` flag), its 12 outputs `assets/textures/shots/<id>.png` and `assets/textures/shots/UPLOAD.md`, `design/cosmetics/shot-images.html`, `Shared` (`ShotImages`, a selfTest assert), `HUDClient` (`skinIcon` and its Wardrobe call only).
- `read_shots()` reads every `Shared.Cosmetics.Shot` item and its `EXTRAS` entry: `rarity`, `trail` (default Day `F2B53A` twice), `life` (0.12), `width` (0.24), `size` (0.35), `cycle`, `wave`, and the tables `sparkle`, `helix`, `rings`, `arcs`, `burst` with their colours and numbers. Item-level numbers are read with nested tables removed, so `ShotComet`'s `sparkle.size` 0.15 is not its `size` (0.35). `ShotEclipse` -> trail gradient through `cycle` FFC21A, FF2E4D; helix FFC21A/050505; three arcs; burst FFC21A size 4.
- `draw_shot(item, glow)`: one bolt flying 20 degrees up to the right on the same 512 x 512 frame, 2x supersampled; trail length `min(0.45 + life * 0.8, 0.74)` of the frame, half-width `0.022 + width * 0.07`, tapering to a quarter and fading toward the tail, coloured head to tail through `cycle` or `trail`, a wave of `wave * 0.02`; helix strands, three edge-on rings, 8 to 26 four-point sparkle glints (seeded by id, so re-renders match), lightning arcs ahead of the head, a starred burst behind the core; the core in Day gold with a white centre, radius `0.022 + size * 0.05`. Then `finish`: bloom, the rarity glow (`C8D2DC` for Default), transparent outside it.
- `Shared.ShotImages[id]`: one entry per Shot item, `""` until uploaded. A table of its own because the Gun and Shot lists both have `Default` (Gun's is filled). `skinIcon(parent, id, slot?)`: `slot` "Shot" reads `ShotImages`; no slot reads `SkinImages[id] or ShotImages[id]`, so the reel's existing call shows a won Shot's icon. The Wardrobe call now covers the Shot slot too, passing the slot. Shots have no Crates row (that list is the Portal Crate's guns), so nothing changes there. While an entry is `""`, every place looks as before.
Check: `python -I assets/textures/skins/render_skins.py --shots --check` prints `ok: 12 shot effects` (exit 0; exit 1 naming the id when a PNG is missing, not 512 x 512 RGBA, or has no `ShotImages` entry); `--check` still prints `ok: 35 gun skins` with `--filled`; `Shared.selfTest` asserts every Shot has a `ShotImages` entry that is `""` or `rbxassetid://<digits>`; `check_luau.py` OK for every file. After upload: `--shots --check --filled` prints `ok: 12 shot effects`, and in Play the Wardrobe Shot swatch `ShotEmber`'s `Icon.Image` equals `Shared.ShotImages.ShotEmber`.
Status 1 Dec 2026: 12 renders made, `--shots --check` ok: 12, `--shots --check --filled` exits 1 (nothing uploaded). Not seen in Studio. Waiting on the owner: approve the mockup, then upload per `assets/textures/shots/UPLOAD.md`.

**M49. The owner has every cosmetic** (owner, 1 Dec 2026: "give my account all the skins etc"). Every pass id in `Shared.C.Passes` is still 0, so a pass item cannot be owned at all, and Studio's Command Bar has its own copy of the `Data` module (it cannot reach a player's live save), so this is a rule, not a save edit.
Files: `Shared` (`ownsAll`, a selfTest assert), `Shop` (`owns`, `canEquip`), `HUDClient` (`ownedPasses`, `wearable`), the new `src/tools/M49Check.luau`.
- `Shared.ownsAll(userId)`: true when `userId == game.CreatorId`, `game.CreatorType` is `User`, and either not in Studio or the workspace attribute `TestOwnsAll` is true. `(game.CreatorId)` -> true in the live game; `(1)` -> false; `(game.CreatorId)` in Studio without the attribute -> false (the other checks run as the owner and need the locks).
- `Shop.owns(player, key)` -> true for that player, so every pass and every crate skin (`ownsSkin`) reads as owned and the `Passes` attribute lists every key; `Shop.canEquip` counts the shards as `math.huge` (LanternMoonglass at 5 shards). Nothing is written to the save: crates give the owner Dust (every roll is a duplicate), and the login and wheel skin rewards find nothing unowned and fall back as before.
- `HUDClient`: `ownedPasses()` adds every `C.Passes` key and every `rarity` item of Gun and Shot; `wearable` counts shards as `math.huge`. Display only; the server decides.
- Edge cases: a group-owned experience gives nobody everything; a client setting `TestOwnsAll` changes only its own display (attributes do not replicate up), and live the attribute is ignored. Includes GunSoundcheck (the Hall of Fame skin). VIP, Sparks, Dust and shards themselves are not given.
Check: `src/tools/M49Check.luau` (Play as the owner, Server Command Bar `workspace:SetAttribute("TestOwnsAll", true)`, then the client Command Bar): PASS lines owner TestOwnsAll set, someone else, Studio without the attribute off, server every item equips (every item of every slot, `Eq<Slot>` follows within 1 s), Wardrobe every card Equip or Worn, looks put back; `done: 0 failed`. Live: the owner's Wardrobe shows Equip on every card.

**M50. The tutorial** (owner, 1 Dec 2026: "build a tutorial level that explains every mechanic in the game, this level starts for new and existing players for the first time in solo/duo mode so that players know what to do as most of my younger audience got no idea, also explain the keys for controls in game too for pc and mobile"). Status 1 Dec 2026: WRITTEN, NOT INSTALLED, NOT TESTED (structure check and the sign-text simulation only; `Shared.selfTest` runs in Studio).
Files: `Shared` (`C.TutorialLevel`, `Keys`, `ControlRows`, `controlRows`, `inputKind`, `Tutorial`, `tutorialSign`, selfTest asserts), `Data` (default `tutorialDone = false`), `GameServer` (`needsTutorial`, `afterTutorial`, `skipVotes`, `endTutorial`, the `Tutorial` remote, Studio-only `TestTutorial`; changes to `lensLevel`, `goToLevel`, `onExit`, `onShard`, `moveTeam`, `skipLevel`, the Hint remote, `launch`, `onPlayer`), `HUDClient` (signs, Controls card, Skip button, Menu Tutorial card and Controls button, the tutorial hint), the new `src/tools/BuildTutorial.luau` and `src/tools/M50Check.luau`, `check_luau.py`.

Why a new level and not Level 0: Level 0 (`BuildM1Course`, the `M1Test` folder) is a developer test course (ruler labels, a plate with no Signal on purpose, lens and cube lanes) that `M2Check`, `M3Check`, `M4Check`, `M16Check`, `M17Check`, `M19Check`, `M46Check` and `M47Check` stand on; changing it breaks them. The tutorial is `Workspace.Levels.Tutorial` with `LevelIndex` **-1** (`C.TutorialLevel`): below 1, so `lastLevel` stays 7, Level Select (`RequestLevel` 1..7) and the Menu's seven level cards are unchanged, and `M25Check`'s water probe (X = (index - 1) * 600 + 150 = -1050) lands in the ocean `BuildTutorial` fills.

Mechanics taught (from Levels 1 to 7) and the controls (from the binds in `WorldClient` and `HUDClient`, plus Roblox's own movement and Tool):

| Station (checkpoint Order) | Mechanic | The way on (the next station opens only after this) |
|---|---|---|
| 0 Welcome | walk, jump, look, camera (V) | a 4 tall step |
| 1 Two worlds | switch (E) | a Day-only glass wall 14 tall across the corridor: walk through in Night |
| 2 Night jumps | Night gravity (jumps higher) | a 10 tall step (Day climbs 5, Night 11) |
| 3 Danger | Night-only and Day-only hazards, Reset | a blue Night hazard strip, then a gold Day one (10 long each) |
| 4 Switch in the air | the mid-air switch, the Hint | Day-only take-off, 11 gap (no Day jump), Night-only landing; from Both floor in Night the gap is 21 (no Night jump) |
| 5 Plates and gates | twin plates, echo (solo), partner (duo), latch | gold Day plate + blue Night plate on `T_Plates`, a latched gate rising 16 |
| 6 Jump to switch | Linked zone: jump-flip alone, pair swap together | Night, Day, Night stones 16, 8, 16 long, 4 apart, inside `SwitchMode = "Linked"` |
| 7 The clock | AutoFlip zone, FlipClock | Day bridge 24, island, Night bridge 24 inside `SwitchMode = "AutoFlip"`; a clock on the north wall |
| 8 Portal gun | equip, shoot, portal travel | a 24 wide moat (no jump), lens monolith A this side, B beyond |
| 9 Cubes | carry (F), drop, cube on a plate | a Day cube onto a Day plate (`T_Cube`), latched gate |
| 10 Beams | lasers through portals, receivers (the seals of Levels 5 and 6) | a Day lamp aimed at panel A; a Night target 10 wide facing panel B (`T_Beam`), latched gate |
| 11 Star Shards | shards | a practice shard, `ShardId = "T"`, never saved |
| 12, pedestal 13 The lantern | take at a pedestal (F), carry, no switching, exit needs it | pedestal Order 13 after every plain checkpoint (lantern rule), `ExitPortal` with `NeedsLantern` |

| Action | PC (keyboard and mouse) | Phone or tablet | Controller |
|---|---|---|---|
| Walk | W A S D | Stick (bottom left) | Left stick |
| Jump | Space | Jump button | A |
| Look around | Hold right mouse | Drag the screen | Right stick |
| Camera | V | View button | R3 |
| Switch Day / Night | E | Switch button | Y |
| Take, place, carry | F | Tap the pop-up | X |
| Hold the portal gun | 1 | Gun at the bottom | L1 (verify: Roblox's gamepad hotbar) |
| Shoot a portal | Click | Tap the screen | R2 |
| Hint | H | Hint button | D-pad down |
| Back to checkpoint | Backspace | Reset button | R1 |
| Menu | M | Menu button | D-pad up |
| Callouts (Duo) | Q / R | Switch! / Wait! | D-pad left / right |
| Look at your gun | F (gun out) | (none) | D-pad right |
| Show / hide the mouse pointer (M53) | Ctrl | (none) | (none) |

Contract:
- `Shared.C.TutorialLevel = -1`. `lensLevel()` is also true on it (the gun is there from station 0; station 8 says how to hold it).
- `Shared.Keys[action][kind] = { short, phrase }` for kinds `"Keyboard"`, `"Touch"`, `"Gamepad"`; `"-"` = not on that device. `Shared.controlRows(kind)` -> `{ { action, short } }` in `Shared.ControlRows` order without `"-"` rows: `controlRows("Keyboard")` 14 rows, row 5 = `{ "Switch Day / Night", "E" }`, row 14 = `{ "Show / hide pointer", "Ctrl" }` (M53, 2 Dec 2026: "and teach that in tutorial level too"); `controlRows("Touch")` 12 rows (no inspect, no pointer), row 5 = `{ "Switch Day / Night", "Switch button" }`; `controlRows("Gamepad")` 13 rows (no pointer). The card draws 7 rows per column, 32 apart from y 50, so the 7th ends at 272, above "Got it" (284).
- `Shared.inputKind(lastInputType, touchOnly)`: `Touch` -> "Touch"; `Gamepad1..8` -> "Gamepad"; `Keyboard`, `TextInput`, `Mouse*` -> "Keyboard"; anything else (`None`, sensors) -> "Touch" when `touchOnly` (TouchEnabled and not KeyboardEnabled) else "Keyboard".
- `Shared.tutorialSign(k, kind, mode)` -> `title .. "\n" .. text`, `text` = the station's `duo` text in Duo when it has one (stations 5 and 6), every `{word}` replaced by `Keys[word][kind]` phrase (`{Word}` capitalised). `(1, "Keyboard", "Solo")` -> "Two worlds\nThere are two worlds, Day and Night. Press E to swap. ..."; `(1, "Touch", "Solo")` has "Tap Switch"; `(1, "Gamepad", "Solo")` has "Press Y"; `(0, "Touch", "Solo")` starts "Welcome!\nUse the stick"; `(0, "Keyboard", "Solo")` has "Press Ctrl to show or hide the mouse pointer. Hop up the step!" (the `{pointer}` phrase is a whole sentence on PC and "" on Touch and Gamepad, so those signs have no Ctrl); `(14, ...)` -> "". Every station 0..13, kind and mode: no `{` left and at most 200 characters (longest today 190: station 0 on PC).
- Saved data (5.7): `tutorialDone` default false, so old saves play it once too. Player attribute `TutorialDone` after the load.
- Starting (a lobby pad, Solo or Duo): `needsTutorial(group)` = the Tutorial folder exists and some player in the group has loaded data, not `_failed`, with `tutorialDone ~= true`. Studio (`launch`): `goToLevel(-1, "Tutorial")` instead of `goToLevel(1, "Start")`. Live: the lobby's `TeleportOptions:SetTeleportData({ tutorial = needsTutorial(group) })`; in the reserved server the first player whose join data has `tutorial == true` (not a `pvpRace`) calls `goToLevel(-1, "Tutorial")` once per server (`tutorialStarted`), only while Level is 1 and nothing is moving or completing. Duo with one new player: it plays for both. A `_failed` load never forces it.
- In the tutorial: Phase "Run", `RunRanked` false, no timer (HUD), hints free (the Hint remote grants without spending `FreeHints`; the HUD shows the station's sign for this device as the hint text), the paid Skip Level is hidden (HUD) and refused (`skipLevel` -> false), the shard gives the "Star Shard found!" toast with no save and no Sparks (5 s toast clock per player).
- Ending: the exit (holding the lantern) or every present player voting Skip calls `endTutorial(text)`: `completing` = true, every present player's `tutorialDone` = true (saved now), toast, then after `LevelCompleteDelay` the fade and `goToLevel(afterTutorial.n, afterTutorial.reason)`. No Sparks, no unlock, no `LevelComplete`. `afterTutorial` = Level 1 "Start" (a ranked run starts with a fresh `RunStart`) unless it was a replay.
- Remote `Remotes.Tutorial` (RemoteEvent, made by GameServer at start, so SetupPlace is not rerun): `"Skip"` only on the tutorial and not while moving or completing: a vote; with every present player voted -> `endTutorial("Tutorial skipped. Play it again any time from the Menu")`, else the toast "<name> wants to skip the tutorial (1/2)". Votes clear on every `goToLevel` and when a player leaves. `"Play"`: in a race -> toast "Finish the race first"; in the lobby -> that player's `tutorialDone` = false and toast "The tutorial plays when you start Solo or Duo"; in a run on Level n -> `afterTutorial = { n, "Select" }` and `moveTeam(-1, "Tutorial")` (toast "Moving to the tutorial"); on the tutorial, moving or completing -> nothing.
- HUD: a "Skip tutorial" button 180 x 44 at top centre (where the hidden timer is) while on the tutorial; the Controls card (`HUD.ControlsCard`, 620 x 340, title "Controls: computer" / "phone or tablet" / "controller", two columns of `controlRows`, a "Got it" button) shows 1 s after arriving on the tutorial and from the Menu's new "Controls" button (bottom row, x 148, 140 wide, between Lobby and Close). Opening the Menu hides the card and the Controls button closes the Menu first, so the card never covers the Menu's Close (M44). The card scales by `min(1, (w - 24) / 620, (h - 24) / 340)` (667 x 375 -> 1; Studio `TestViewport` stands in). The Menu's Levels page gets a "?    Tutorial" card in the free slot after Level 7 (0.5, 6, 0, 180): fires `"Play"`. Signs (tag `TutorialSign`, attribute `Station`) and the card are rewritten when the input kind or Mode changes; Studio attribute `TestInput` ("Keyboard" / "Touch" / "Gamepad") stands in for the device.
- `BuildTutorial` (Command Bar, edit mode, after InstallShared): one corridor 28 wide from X = -1412 to -708 (the lobby is at -400), walls 56 tall, an invisible Hazard catch sheet at y -10.5, `KillY` -50, 13 signs 14 x 7 (SLATE `2A2F38`, no indigo or purple) over the path facing west, the ocean `FillBlock(CF(-1125, -82, 0), (680, 24, 2400))`. 2 lights (cube, lantern).

| Edge case | What happens |
|---|---|
| Duo, one has done it, one has not | It plays for both; the one who knows can vote Skip, it skips only when both vote |
| A player leaves mid-tutorial | Their vote is dropped; the other's vote alone now skips |
| Data load failed or still loading at the pad | Not counted: no forced tutorial (the 5 s pad countdown normally covers the load) |
| Level Select during the tutorial | Allowed; the tutorial stays not done and plays on the next Solo or Duo start |
| A Skip Level purchase arrives while on the tutorial | `skipLevel` returns false (the button is hidden there) |
| Replay from Level 4 | Back on Level 4 afterwards, unranked (any level change but an exit unranks) |
| The jump-flip stones entered in Night | The first jump flips to Day, the Night stone is not there, the fall respawns on CP6 in Day (`StartWorld`) |
| A race server | Never: `pvpRace` join data takes the race branch; "Play" is refused |
| Existing checks that start from the Solo pad (`M29Check`, `M29DuoCheck`) | They land on the tutorial while that player's `tutorialDone` is false: Skip it once (saved) first |

Check: `Shared.selfTest` asserts the examples above. `src/tools/M50Check.luau` (Play, 1 player, Studio API access on, client Command Bar after installing and running BuildTutorial) prints `done: 0 failed`; its PASS lines: "Shared.selfTest"; "Tutorial folder" (LevelIndex -1, 13 signs); "saved tutorialDone read"; "new player: Solo starts the tutorial" (TestTutorial false, Solo pad -> Level -1); "Controls card shows"; "timer hidden, Skip shown"; "Ctrl row only on the PC card (Keyboard / Touch / Gamepad)" (a visible card label "Ctrl" for Keyboard only, M53); "sign 1 and card for Keyboard / Touch / Gamepad" ("Press E" / "Tap Switch" / "Press Y" and the card title); "card fits 667 x 375" (620 * scale + 24 <= 667 and 340 * scale + 24 <= 375); "Menu open hides the card"; "hint free in the tutorial" (FreeHints unchanged); "practice shard not saved" (Shards unchanged); "lantern taken"; "exit ends it on Level 1"; "tutorialDone saved"; "done player: Solo starts Level 1"; "Menu Tutorial in a run" (Level -1 within MoveDelay + 3 s); "Skip goes back to Level 1"; "Skip ends it" (a new player's Skip -> Level 1, saved true); "Menu Tutorial in the lobby" (saved false); "saved tutorialDone put back". By hand (not scriptable): the stations 4, 6, 7, 8 and 10 played through on a PC and on a phone (or the Studio device emulator at 667 x 375), each sign readable, a duo start with one new player.

**M51. Dawn Gems** (owner, 1 Dec 2026: a currency players buy with Robux and spend on skins, crate pulls, rentals and VIP; everything paid in Robux directly before is paid in gems; picked: the name "Dawn Gems" (Star Shards stay the hidden one-per-level collectible), Roblox-scale prices with gacha structure, 3 gems a Robux, a pull 160 gems). Supersedes the Robux paths of M30 (the `GunCrate` product, the 22 per-skin passes), M34 (`VIP30`) and M35 (`RentLegendary`, `RentMythic`, `rentPending`); none of those ids was ever made, so nobody owns one. Kept as they are: Sparks (earned, never sold), the Spark Crate, Dust and crafting, the M49 owner rule, `SkipLevel` and `Hint` (Robux products, not on the owner's list). **Decision: the four cosmetic passes (FlashPack, OutlineTints, Trails, LanternSkins) stay Robux game passes**: they are permanent account unlocks Roblox already tracks, the M44 `promptPass` path and `Shop.owns` keep working unchanged, and moving them would add a second ownership store for no player gain.
Files: `Shared` (`C.Products`, `C.Passes`, `C.CrateGems`, `C.Crate10Gems`, `C.VipGems`, `C.Rent`, `Rarities`, `GemPacks`, `gemsFor`, `gemPrice`, selfTest), `Data` (defaults `gems`, `gemPacks`; `rentPending` gone), `Shop` (`refreshSkins`, `rent`, `buyWithGems`, `grant`, `init`), `Rewards` (the `RequestVip` prompt gone; `TestRewards` actions `gems`, `failed`, `keep`, `restore`), `GameServer` (the `RequestCrate` prompt gone), `HUDClient` (gem badge, `GemConfirm`, `askGems`, `promptPack`, the Shop list, Crates pull buttons, Buy and Rent buttons, `wardrobeOffer`, the reel text, `TestAsk`), `M30Check`, `M34Check`, `M35Check`, `M44Check` (their Robux lines now use gems), the new `src/tools/M51Check.luau`, `check_luau.py`. No `SetupPlace` change: the one new remote is made by `Shop.init`.

*Prices* (`Shared`; the server charges `gemPrice`, the HUD shows the same function):
| Thing | Was | Now |
|---|---|---|
| Rare / Epic / Legendary / Mythic skin (`Rarities[i].gems`, replaces `price`) | 99 / 199 / 399 / 799 R$ pass | 300 / 600 / 1200 / 2400 gems |
| Portal Crate pull (`C.CrateGems`) / 10 pulls (`C.Crate10Gems`, the price of 9) | 49 R$ | 160 / 1440 gems |
| 1-day rental Legendary / Mythic (`C.Rent[tier].gems`; `sparks` 150 / 400 unchanged) | 25 / 49 R$ | 75 / 150 gems |
| 30 days of VIP (`C.VipGems`; `C.VipDays` 30) | 199 R$ | 600 gems |

- `Shared.GemPacks` (Shop order): `{ key, robux, gems, bonus }` = Pack80 80 240 0; Pack400 400 1300 8; Pack800 800 2700 12; Pack1700 1700 6000 18; Pack4500 4500 16800 24. `bonus` is the shown percent over 3 gems a Robux (true value within 1 point: 8.3, 12.5, 17.6, 24.4).
- `Shared.gemsFor(key, firstBuy)` -> gems of that pack, doubled when `firstBuy`; nil for any other key. `("Pack400", false)` -> 1300; `("Pack400", true)` -> 2600; `("Pack80", true)` -> 480; `("Pack4500", true)` -> 33600; `("Hint", true)` -> nil.
- `Shared.gemPrice(kind, arg)` -> gems or nil (nil = gems cannot buy it). `("Skin", "GunArctic")` -> 300; `("Skin", "GunCrown")` -> 2400; `("Skin", "GunAurora")` (earned), `("Skin", "GunJade")` (free), `("Skin", "GunSoundcheck")` (Hall of Fame), `("Skin", "ShotEmber")`, `("Skin", 5)` -> nil; `("Crate", 1)` -> 160; `("Crate", 10)` -> 1440; `("Crate", 2)`, `("Crate", "1")`, `("Crate", 10.5)` -> nil; `("Rent", "GunGalaxy")` -> 75; `("Rent", "GunCrown")` -> 150; `("Rent", "GunArctic")` -> nil; `("Vip")` -> 600; `("Nope", x)` -> nil.

*Saved* (5.7): `gems = 0`; `gemPacks = {}` (pack key -> true once bought). Player attributes (set by `Shop.refreshSkins`): `Gems` (number), `GemPacks` ("Pack400,Pack80", sorted).

*Buying gems* (`Shop.grant`, `ProcessReceipt`), for a pack key:
1. A PurchaseId in `purchases` already (`Data.hasPurchase`): `Data.save`; saved -> `PurchaseGranted` (granted before), not saved -> `NotProcessedYet`.
2. The load failed (`_failed`, in Studio too): `NotProcessedYet`, nothing given.
3. Else `gems += gemsFor(key, not gemPacks[key])`, `gemPacks[key] = true`, attributes, toast "+2600 Dawn Gems (first buy: double!)" or "+1300 Dawn Gems", `Data.addPurchase`, then `Data.save`: saved -> `PurchaseGranted`; not saved -> `NotProcessedYet` (the gems stay in this session; Roblox's retry finds the PurchaseId, step 1, and saves; if the server dies first nothing was saved, so the retry grants once on the next join).
Other keys (`SkipLevel`, `Hint`, `AdSpin`) are unchanged. A receipt for `GunCrate`, `VIP30` or `Rent*` is now an unknown product: warning, `NotProcessedYet`.

*Spending gems*: the client sends only `BuyWithGems(kind, arg)` (RemoteEvent made in `Shop.init`; one request a second per player, `typeof(kind) == "string"`). `Shop.buyWithGems(player, kind, arg)` -> true when done; it never reads a price from the client.
- Refused, nothing taken: no data, `gemPrice` nil, `gems < price`; `"Skin"` already owned (`ownsSkin`, so the M49 owner too); `"Crate"` with `CratesAllowed ~= true` (server-set, the PolicyService gate of M30 stays: gem crates are still paid random items); `"Vip"` when `Rewards.addVip` refuses (a failed load outside Studio; the gems go back).
- `"Skin"`: into `gunSkins`, toast "Bought Ember!". `"Crate"` (1 or 10): that many `openCrate` rolls (duplicates give Dust as before), then `Notify "Crate" { id, duplicate, dust, pulls, new }`: `id` the rarest pull (first of equals), `dust` the total, `new` the count of new skins. `"Rent"`: `Shop.rent(player, id, "Gems")`: refused when owned or `gems < C.Rent[tier].gems`, else gems taken and `giveRental` at once. `"Vip"`: `Rewards.addVip` (30 days on top). The gems are taken before anything that can yield, then `refreshSkins` and `Data.save`.
- `RequestRent(id, "Sparks" | "Gems")` stays; `"Robux"` is refused.

*HUD*: every place shows the gem price before buying, and nothing is spent without a second press.
- `GemBadge` at the Menu's top right (cyan 5CE1E6, left of `VipBadge`): "<n> Gems".
- `askGems(kind, arg)`: `GemConfirm` (covers the Menu, ZIndex 50) says "Buy Ember for 600 Dawn Gems?\nYou have 1300." with "Yes, buy" (fires `BuyWithGems`) and "Cancel"; with too few gems "Ember costs 600 Dawn Gems.\nYou have 200." and "Get Gems" (opens the Shop tab). Names: Skin "Ember", Rent "Crown for 1 day", Crate "1 crate pull" / "10 crate pulls", Vip "30 days of VIP".
- Shop tab: a scrolling `List` (packs, VipCard, the 4 pass cards, SkinsLink, ShopNote; `refreshShop` hides all but ShopNote in Level 1 before the first checkpoint). `GemPacks` row: 5 cards "<gems> Gems", "+<bonus>% bonus" (blank for Pack80), gold "First buy: x2!" until that pack is in `GemPacks`, and a gold "R$<robux>" button (`promptPack`: id 0 -> toast "Not on sale yet", else Roblox's own window). `VipBuy` "600 Gems" / "+30 days 600 Gems" -> `askGems("Vip")`.
- Crates tab: `OpenCrate` "1 pull\n160 Gems" and `OpenCrate10` "10 pulls\n1440 Gems" -> `askGems("Crate", n)`, both hidden with `RegionNote` shown when not `CratesAllowed`; the odds stay on the card and per skin. A skin row's `Buy` "<gems> Gems" -> `askGems("Skin", id)`. The reel of a 10-pull lands on the rarest and reads "Best of 10: Crown (Mythic)! 3 new, +45 Dust" (text size 20).
- Wardrobe: a crate skin's strip "<gems> Gems" (`wardrobeOffer` -> `("GunEmber", "600 Gems")`, `("FlashPack", "R$99")` for pass items) -> `askGems`; pass items keep `promptPass`. `RentGems` "75 Gems" (was `RentRobux`) -> `askGems("Rent", id)`; `RentSparks` unchanged. Lock line "Locked: crate, Craft 150 or 600 Gems".
- Studio hook `TestAsk` = "Skin GunEmber", "Crate 10", "Rent GunCrown" or "Vip" calls `askGems` as that button would.

Edge cases:
| Situation | Result |
|---|---|
| Client fires a made-up price, kind or count | the price is `gemPrice` on the server; unknown -> refused, nothing taken |
| Two quick presses | one request a second; the second also finds the skin owned or the gems gone |
| Roblox reports a pack receipt twice | `purchases` has its PurchaseId: granted once |
| The save after a pack fails | `NotProcessedYet`; the retry saves (or, after a crash, grants on the next join) |
| The load failed | packs refused (`NotProcessedYet`); the default data has 0 gems, so nothing can be spent |
| Restricted region (`CratesAllowed` false) | no pull buttons; `BuyWithGems("Crate", n)` refused; skins still buy and craft |
| The owner (M49) | every skin reads owned, so a skin buy is refused (no gems taken); pulls, rentals and VIP work as for anyone |
| A rented skin bought | allowed (renting is not owning); the rental keeps running |

Check: `Shared.selfTest` asserts the `gemsFor`, `gemPrice` and bonus examples above and `Crate10Gems == 9 * CrateGems`. `python -I src/tools/check_luau.py . <outdir>` prints OK for every file. `src/tools/M51Check.luau` (Play, 1 player, Studio API access on, client Command Bar; about 50 s) keeps the saved data at the start (`TestRewards "keep"`) and puts it back at the end (`"restore"`: every saved field but `purchases`, then saved; it re-equips the gun worn before) and prints `done: 0 failed`. Its PASS lines: "Shared.selfTest"; "kept the saved data"; "first Pack400: 2600 gems" (from 0 with packs forgotten; `GemPacks` has Pack400); "the same receipt again: granted, no more gems"; "second Pack400: 1300 more" (3900); "first Pack80: 480" (4380); "a failed load: not processed, no gems"; "Shop: packs, prices, first-buy tags" (Pack400 "R$400", "1300 Gems", no first tag; Pack1700 "+18% bonus" with it; badge "4380 Gems"); "confirm: price and balance, nothing spent"; "confirm: too few gems says so"; "Rare skin for 300 gems" (4080); "an owned skin again: refused"; "forged requests refused" (GunAurora, GunJade, 3 pulls, -10 pulls, a Rare rental, kind "Gems"); "10 pulls for 1440 gems" (2640, skins or Dust changed, the reel "Best of 10"); "159 gems: one pull (160) refused"; "Mythic rental for 150 gems" (1 day within 5 s); "VIP for 600 gems: 30 more days"; "no gems: VIP refused"; "saved data put back" (Gems, GunSkins, Dust, VipUntil, no new `Rent<id>`, EqGun). `M30Check`, `M34Check`, `M35Check` and `M44Check` stay at 0 failed with their gem lines (each sets its own gems and ends with the gems it started with). Seen by eye: the pack row, the badge, the confirm box and the 10-pull reel on a 1280 x 720 screen and at 812 x 375 (`TestViewport`).

Not done (the owner, on Creator Hub, Monetization -> Developer Products; then the ids in `Shared.C.Products`): create these 5 developer products. Until an id is set its button toasts "Not on sale yet".
| Product name | Key in `Shared.C.Products` | Price |
|---|---|---|
| 240 Dawn Gems | `Pack80` | 80 R$ |
| 1300 Dawn Gems | `Pack400` | 400 R$ |
| 2700 Dawn Gems | `Pack800` | 800 R$ |
| 6000 Dawn Gems | `Pack1700` | 1700 R$ |
| 16800 Dawn Gems | `Pack4500` | 4500 R$ |
Do not create the `GunCrate`, `VIP30`, `RentLegendary` or `RentMythic` products or the per-skin passes. The four cosmetic passes (FlashPack 99, OutlineTints 50, Trails 79, LanternSkins 129) are still to be made as before. The store description and design/monetization.md should mention Dawn Gems and the crate odds; not changed here.

**M52. Spin from the lobby wheel** (owner, 2 Dec 2026: "let users spin the wheel from lobby"). Files: `HUDClient` only (the block that draws `LobbyWheel` on `WheelScreen`).
- A client-made `ProximityPrompt` `SpinPrompt` on `LobbyDecor.SpinWheel.WheelBase`: ActionText "Spin", ObjectText "Daily Spin", F / gamepad X / a tap, HoldDuration 0, range 12, no line of sight. Triggered -> `openMenu()`, `showTab("Rewards")`, then `spinNow()`, the Spin button's own handler: it fires `SpinWheel` when `FreeSpin` is true or `Spins` > 0 and the wheel is not already turning (owner, 2 Dec 2026: "Spin straight away"). The server decides as before.
- Edge cases: no spin left -> the Rewards page opens on "No spins" (with the ad and invite buttons), nothing fires. F pressed again mid-spin -> nothing (the server's 4 s cooldown refuses a second fire before the result arrives). No `WheelBase` (an old place without M37 decor) -> no prompt, no error. LobbyDecor is not a world part, so WorldClient never hides the prompt.
Check (Play, client Command Bar): `local p = workspace.LobbyDecor.SpinWheel.WheelBase:FindFirstChild("SpinPrompt") print(p ~= nil)` -> `true`; walk to the wheel, press F with a free spin -> the Menu is open on Rewards, the wheel turns and `WheelResult` shows the prize within 5 s, and `FreeSpin` is false; press F again with no spins -> the Menu opens on Rewards, the button reads "No spins", and `WheelResult` is unchanged.

**M53. Ctrl shows the mouse pointer** (owner, 2 Dec 2026: "also press ctrl to show mouse pointer in game", "and teach that in tutorial level too"). Files: `HUDClient` (the M19 pointer block); the tutorial's Controls card and PC signs on `claude/tutorial-level` (M50) get the line "Ctrl: show or hide the mouse pointer".
- `HUD.PointerFree`: an invisible, 0-size `TextButton` with `Modal = true`, hidden at start. The `ContextActionService` action `FreePointer` (LeftControl, RightControl, no touch button) flips its `Visible` on each press and passes the input on. `MouseIconEnabled` also turns on while it is visible, so the pointer shows and, in third person, WorldClient's `MouseBehavior` follows (Default).
- Edge cases: Ctrl while typing in chat -> nothing (ContextActionService skips focused TextBoxes). Ctrl with the Menu open -> the pointer stays free either way; after Close it is free only if Ctrl left it on. A click on the world while free still fires the held gun (toward the crosshair), as before. Phones and gamepads have no pointer; no button is added.
Check (Play, PC): Ctrl -> `game.Players.LocalPlayer.PlayerGui.HUD.PointerFree.Visible` true, `UserInputService.MouseIconEnabled` true, the pointer shows and moves freely and the camera does not turn (the Modal button frees it; the `MouseBehavior` property itself stays LockCenter); Ctrl again -> false, false, no pointer, and the camera turns with the mouse. Seen in Studio 2 Dec 2026: true/true with the pointer following the mouse, then false/false.

**M54. Levels 8 to 10** (owner, 2 Dec 2026: "approve level 8-10 mockups"). Status: BUILT (2 Dec 2026), not published. Mirrors (`Mirror` tag, `Shared.reflect` in `Portals.trace`), ember plates (`HoldTime`, `Shared.emberPressed`, a blinking `HoldUntil`), the three levels and their vaults in `src/tools/BuildLevels.luau` (`_G.BuildOnly` builds only the named levels), 10 Level Select cards, PvP levels 2 to 10, Hints[8..10] and the Ember seal; `src/tools/M54Check.luau` 0 failed twice in one Play session. Found on the way: `sculpt` now waits 1 s before lifting plates onto fresh terrain (voxels are not raycastable at once), and `resetLevel` clears receivers' `Lit` (a stale lit receiver could latch its seal on arrival). The contracts are `design/levels/level-8-mirage-mesas.md`, `level-9-cinder-isles.md` and `level-10-dawnspire.md` (each part's size, position and world, the hints, the solve times and the Done checks); the page `design/levels/levels-8-10-wireframes.html` draws them, and where they differ the contracts win. The owner took every suggested answer of the page's section 5:
1. Level 8 layout 8-A (open canyon island). 2. Level 9 layout 9-A (caldera ring). 3. Level 10 layout 10-A (two plains, the clock bridge and the lantern).
4. Both new mechanics are allowed, an exception to pillar 5: mirrors in Level 8 (the laser code bounces a beam off a `Mirror` of its own world; a plate can turn one 90 degrees) and ember plates in Level 9 (a plate with `HoldTime` stays on that many seconds after you step off).
5. Site C is "ember" (orange) on Levels 8 to 10, never violet: `sealText("C","C")` on level 8 -> "Ember seal lit! 1 of 3. ...".
6. Level 10's clock bridge may be the only link between its two halves (waives the island rule of one route per world).
7. Level 10's pedestals use Orders 10 and up, and "no normal checkpoints after the first pedestal" is waived on islands.
8. Level origins x = 5000, 5700, 6400 (Level 7 reaches absolute x 4659).
9. The sealed exit vault goes on Levels 5 and 6 too, as its own follow-up task (it closes the Level 5 early exit). DONE 2 Dec 2026: `vault()` takes a `turn`; Level 5's at G = (392, 0, -24), Level 6's at G = (170, 0, 150) turned -90 (passage south), each replacing the old exit bridge and gates; M54Check, M45Check, M42Check and M24Check (edit mode) 0 failed.
Also changes: the level-count limit (1 to 7 today -> 1 to 10), Level Select and the Menu cards, the PvP random-level pool (2 to 7 -> 2 to 10); the run's sunrise moves to Level 10 by itself (the run ends on the highest level).
Done when each level's check script prints 0 failed: the vault's 26 rays from the Dawn Gate all hit a vault part or a gate with no seal lit and none hits a gate down the passage after the third; each site opens only its own gate, in all 6 orders; each timed site works just in time and fails too late; the part and signal counts match the contract.

**M55. Buy skins in the lobby** (owner, 2 Dec 2026: "let players buy skins in lobby and from showcase in lobby"). DONE 2 Dec 2026. Files: `HUDClient` (`lobbyPrompt`, after the Spin prompt), `BuildLobbyDecor` (sign subtitle), `src/tools/M55Check.luau`.
- Client-made `ProximityPrompt`s named `ShopPrompt` (HoldDuration 0, range 10, no line of sight): one on each `LobbyDecor.MythicArmory.ArmoryGun_<id>` ("Rent or craft", ObjectText the gun's crate name, F / gamepad X) opens the Menu on the Wardrobe with that gun in the preview (its Rent and Craft buttons); one on `ArmorySign` ("Browse skins", ObjectText "Wardrobe", G / DPadUp, `UIOffset` (0, 90) so it sits under the sign text) opens the Wardrobe. Buying is the Wardrobe's own, so prices and checks stay server-side. Sign subtitle: "F at a gun: rent it. G: browse all skins".
- Edge cases: no `LobbyDecor` or `MythicArmory` within 30 s -> no prompts, no error. A gun with no BasePart -> skipped.
- ponytail: a Command Bar script cannot fire a ProximityPrompt (InputHoldBegin does nothing there), so the press is a hand test.
Check: M55Check in Play (client) -> "six armory guns 6 guns, 6 with a prompt", "sign browses skins Browse skins G", "done: 0 failed" (2 Dec 2026). By hand: F at the Crown gun opened the Wardrobe previewing Crown with "Rent 1 day 150 Gems / 400 Sparks"; G at the sign opened the Wardrobe.

**M56. Fresh run boards, owner VIP** (owner, 2 Dec 2026: "clean up the leaderboard too since we did add new levels and does my account have all skins and vip"). DONE 2 Dec 2026. Files: `Data` (store names), `Rewards.refresh`.
- `Data`: the Solo and Duo boards read and write `SoloTimes_v2` / `DuoTimes_v2`. A run is 10 levels since M54, so the 7-level times stay in `_v1`, kept but no longer shown. `PvpRatings_v1` is unchanged (a race is one level either way). The saved `bestSoloMs` / `bestDuoMs` are not shown anywhere and stay as they are.
- `Rewards.refresh`: when `Shared.ownsAll(player.UserId)` (the owner, live), `vipUntil` is topped up to at least `os.time() + C.VipDays * 86400`, so the owner is always VIP with 30 days left. The owner already had every skin live (M49).
Check (Play, 2 Dec 2026): with `workspace.TestOwnsAll` set before Play, the client's `VipUntil` minus server time = 30.00 days (29.8 before, without the flag); server Command Bar `#Data.top("Solo", 10)` -> 0 (the new board is empty). The flag was cleared afterwards.

**M57. Sprint on the open islands, store art** (owner, 3 Dec 2026: "add sprint button to shift and explain that mechanic in tutorial level tooo", "allow sprinting in open world levels only", "the passes and stuff dont have dedicated images", "make sure in game menus are properly optimized for phones before u publish and there should be a sprint button on phone for island levels", "switch buttons h", "the buttons should hide when we open menu", "shift reset menu and hint to top right corner", "shift hint button below menu button"). DONE 3 Dec 2026, published as place version 33. Files: `Shared` (`C.SprintSpeed`, `C.SprintLevels`, `Keys.sprint`, `ControlRows`, `Tutorial[7]`, `walkSpeed`), `WorldClient` (the `Sprint` action, a Heartbeat that sets `WalkSpeed`, `setTouchButton`), `HUDClient` (Controls card 8 rows a column, `placeCornerButtons`, `menuShift`, `touchButtonsFollowMenu`), `assets/store/make_store_art.py`, its `shots/` and `out/` PNGs.
- `Shared.walkSpeed(level, phase, held, grounded)`: 24 when `phase ~= "Lobby"`, `C.SprintLevels[level]` (5, 6, 8, 9, 10: the open islands; 7 is the tower) and the key is held and the feet are on a floor; otherwise 16. `walkSpeed(5, "Run", true, true) -> 24`; `(5, "Run", true, false) -> 16` (in the air: a sprint jump stays a 16 jump, so no gap the levels call impossible opens up); `(7, "Run", true, true) -> 16`; `(5, "Lobby", true, true) -> 16`; `(nil, "Run", true, true) -> 16`.
- `WorldClient`: `ContextActionService` action `Sprint` on LeftShift, RightShift and ButtonL3 at High priority, sunk (Shift no longer toggles shift lock). The touch button ("Sprint", at (1, -270, 1, -190)) exists only while on a sprint level; the binding is redone when `Level` or `Phase` changes.
- `Tutorial[7]` adds "Later, on the big open islands, {sprint} to sprint." The Controls card gets "Sprint (open islands)": 15 / 13 / 14 rows (Keyboard / Touch / Gamepad), 8 a column.
- Store art (approved 3 Dec 2026): 512 px icons for the 4 passes, 5 Gem packs and 3 products, and 1920x1080 thumbnails (made from the window captures in `assets/store/shots`: lobby, Level 10, armory, no UI), in `assets/store/out`. They are uploaded on create.roblox.com by the owner (not in code).
- Phone, `WorldClient.setTouchButton(action, title, position)`: the round button's title stays on one line, scaled down to fit and never above its own `TextSize` ("Switch", not "Switc" / "h"); the position is set again once `GetButton` returns the button (an earlier `SetPosition` was sometimes dropped, leaving View over Jump). Switch (1, -200, 1, -150), Sprint (1, -270, 1, -190), View (1, -270, 1, -110).
- `HUDClient.placeCornerButtons()`: Menu at (1, -16) and Reset left of it, in the top bar's band at `y = max(4, (TopbarInset.Max.Y - 44) / 2)`. Hint joins the row left of Reset when `width - 320 >= width / 2 + 98` (836 wide and up, so it clears the centred Skip tutorial and the Roblox player list under Menu on a computer); otherwise it sits under Menu at `y + 52`. Studio desktop view -> Hint, Reset, Menu in one row; iPhone 7 (667) and iPhone 17 Pro (safe area, under 836) -> Hint under Menu. The PvP queue banner drops to `band + 8` when `width / 2 + 258 > rowLeft`.
- `HUDClient.menuShift(fit)`: 0 unless the Menu's top-left corner is inside the top bar's band and left of `TopbarInset.Min.X + 8`; then the Menu moves right by the difference, never past 12 from the right edge. 874 x 402 at fit 0.727 -> 56; a computer -> 0.
- `HUDClient.touchButtonsFollowMenu()`: while the Menu or the Controls card is open, `ContextActionGui.Enabled`, `GuiService.TouchControlsEnabled` and the Backpack hotbar are off (the hotbar's "Portal Gun" slot drew over the Controls button); all back on close. A held Portal Gun stays held.
Check: `Shared.selfTest()` in Play prints no failure (the six `walkSpeed` cases above, `controlRows` sizes, `tutorialSign(7)` contains "open islands, hold Shift to sprint."). By hand on Level 5: Shift held on the ground -> `Humanoid.WalkSpeed` 24, in the air 16; on Level 7 and in the lobby 16.
Check, phone (Device Simulator, 3 Dec 2026): iPhone 7 on Level 5: the Sprint button shows (not on Level 7 or in the lobby); held -> `WalkSpeed` 24, released -> 16. "Switch" on one line; Sprint, Switch and View clear of Jump. Menu open -> the action buttons, thumbstick, Jump and hotbar are gone and Controls is clear; Close -> all back, the Portal Gun still in the Character. Command Bar: with the gun held, `SetCoreGuiEnabled(Backpack, false)` -> `Character:FindFirstChildOfClass("Tool")` still "Portal Gun". Corner buttons as listed above on the iPhone 7, iPhone 17 Pro and the desktop view (player list clear). iPhone 17 Pro: the Menu title clears the Roblox buttons; Levels, Shop, Crates, Wardrobe and Rewards tabs fit.

**M58. The seal text names the vault** (owner, 5 Dec 2026: "after i clear level 6 puzzle i cant see the bridge that opens for level 7"). DONE 5 Dec 2026, published as place version 35. Files: `Shared.sealText` and its selfTest asserts. Since M54 every island (Levels 5, 6, 8, 9, 10) ends in a vault whose seal gates sink inside its tunnel, but the text still sent players looking for a bridge.
- `sealText("", nil)` -> "Light the gold, teal and violet tower seals, in any order. Each opens a gate in the stone exit vault." (was "... on the exit bridge.")
- `sealText("ABC", "C")` -> "Violet seal lit! 3 of 3. The exit vault is open: its tunnel leads to the Dawn Gate."; `sealText("ABC", nil)` -> "3 of 3 seals lit. The exit vault is open: its tunnel leads to the Dawn Gate." Every other case is unchanged.
Check (Studio, 5 Dec 2026): `Shared.selfTest()` prints "self-test ok" with the asserts above. Play, Level 6, the three seals latched (`TestLatch`), then a free hint: the client gets "3 of 3 seals lit. The exit vault is open: its tunnel leads to the Dawn Gate." Before this, Level 7's bridges and Level 6's vault were checked by eye in Day and Night and by finishing Level 6 through its Dawn Gate: no fault in the parts.

---

## 8. Document index

| Path | Owner | Must contain |
|---|---|---|
| `PLAN.md` | manager | this file |
| `design/levels/level-1-first-light.md` | level writer | template in section 6; the polished first minute (first 60 s beat by beat); `NoSwitch` zone for the opening if used |
| `design/levels/level-2-sleeping-sentries.md` | level writer | template; sweeper attributes; sundial-to-bridge signal |
| `design/levels/level-3-the-relay.md` | level writer | template; pedestal list; lantern rule from section 6 |
| `design/levels/level-4-seesaw.md` | level writer | template; Linked zone; duo and jump-flip solutions for every beat |
| `design/levels/level-5-eclipse-tower.md` | level writer | template; floors list; AutoFlip zone; FlipClock; sunrise ending |
| `design/art-audio.md` | art/audio writer | style rules, palette use (section 3.5 only), lighting presets (3.6), every Sound in 5.2 with source, music plan, UI layout using the HUD names in 5.2, icon |
| `design/monetization.md` | monetization writer | products in 5.9, where each button lives, store page text, payout maths using the facts below, policy checks |
| `design/build-checklists.md` | checklist writer | install steps for the 6 scripts, Studio settings in 5.1, every Check in this file as a tick box, per-checkpoint cold-start lines, before-publish list |

Monetization facts from the brief (checked by the owner against Roblox docs in November 2026; still listed for verification in section 9): creator keeps about 70% of game pass and developer product sales; DevEx 0.0038 USD per earned Robux, minimum 30,000 earned Robux (114 USD); 0.0054 USD for purchases by age-verified US adults in R15-only games; Creator Rewards about 5 Robux when an Active Spender plays 10+ minutes in a day. No loot boxes, no pay-to-win, no paid entry, free private servers, only free Creator Store assets and Studio built-ins.

---

## 9. Things to verify, and open questions

### 9.1 Verify in Studio or in the Roblox docs

Each item: what to check -> what to do if it is wrong.

| # | Verify | If wrong |
|---|---|---|
| V1 | DONE 14 Nov 2026 (Night rise 14.42 against Day 7.27, section 3.1). With `CharacterUseJumpPower = true`, setting `workspace.Gravity` on the client changes the local character's jump height and air time | Switch to setting `Humanoid.JumpPower` per world, or use JumpHeight with per-world heights, and redo 3.1 |
| V2 | Measured jump numbers in 3.1 (ruler course) | Update 3.1 before any level is built |
| V3 | `BlockBoxSize` (2, 4.6, 1.2) does not block switching when standing normally next to a wall or on a floor, for small and large R15 avatars | Adjust size; record it here |
| V4 | Server receives `Touched` for client-owned characters touching hazards; parts hidden locally with CanTouch false do not fire for that player | If touches fail, move hazard detection to a box test like plates |
| V5 | Highlight draws on a character whose parts have LocalTransparencyModifier 0.75; Highlight limit (31 at once) | Use a lower transparency or a SelectionBox fallback |
| V6 | On the client, `GetPartBoundsInBox` returns a hidden destination-world part (CanCollide false, CanQuery still true, OverlapParams `RespectCanCollide = false`), so the 2.3 check passes. Also: the camera does not zoom in when a hidden wall sits between it and the character | Keep a table of each world's solid parts (CFrame and Size, filled by `rememberPart`) and test the box against it in code, with no spatial query |
| V7 | Humanoid `FloorMaterial` is reliable on the client for "standing on ground"; the Humanoid enters the Jumping state once per take-off (one jump-flip per jump, with the 0.2 s cooldown as a guard) | Use a short raycast down from HumanoidRootPart; count a take-off only when grounded the frame before |
| V8 | Cloning a player character (`Archivable = true`) for the echo works and the clone stays still when anchored with Animate removed | Build the echo from the player's HumanoidDescription instead |
| V9 | `workspace:GetServerTimeNow()` is close enough on clients for the clock (within 0.1 s) | Server sends the phase in `Notify` at each flip |
| V10 | Collision groups API (`PhysicsService:RegisterCollisionGroup`, `CollisionGroupSetCollidable`) | Use the current documented API |
| V11 | Server-tweened anchored Movers and per-frame Sweepers look smooth on clients; a gate moving sideways pushes a player standing in its path out of the way and a rising gate carries a player standing on it up (Level 3 cave walls are 36 high for this) | Tween on clients and keep only hazard logic on the server; if a gate pushes a player into a wall, add a `Hazard`-free clearance of 4 studs |
| V12 | `E` free for switching once prompts use `F`; `ButtonY`, `DPadLeft`, `DPadRight`, `DPadUp`, `DPadDown`, `ButtonR1`, `Q`, `R`, `M`, `H`, `Backspace` free by default; ContextActionService touch button placement on phones | Pick other keys and update 2.2, 2.11, the HUDClient keys row in 5.3 and art-audio 9.3 |
| V13 | R15-only setting location and that it qualifies for the 0.0054 rate; age-verified US adult conditions | Update monetization doc |
| V14 | DevEx rate, 30,000 minimum, 70% share, Creator Rewards amounts | Update section 8 facts |
| V15 | Max players 2 and free private servers settings | |
| V16 | Developer product test purchases in Studio do not charge Robux; ProcessReceipt best practice (record PurchaseId to avoid double grants) | Add PurchaseId recording to Data |
| V17 | OrderedDataStore stores whole numbers and `GetSortedAsync(true, 10)` returns fastest first | |
| V18 | `FredokaOne` is available as a UI font | Use `GothamBold` |
| V19 | `StreamingEnabled = false` is allowed and memory is fine on a low-end phone | Turn streaming on and handle parts streaming in with `GetInstanceAddedSignal` |
| V20 | Audio: free uploads allowed per month for the owner's account, and Creator Store music licensing for two versions of one tune | See question Q2 |
| V21 | Skip and Hint products are allowed under Roblox monetization rules; Experience Questionnaire (content maturity) answered | |
| V22 | `Players.RespawnTime` can be set to 1 | Leave default |
| V23 | DONE 15 Nov 2026 (`M3Check`: after a respawn on a pad with Orientation Y = -90 the character faced (1.00, 0.00, 0.00)). A Checkpoint pad or Pedestal with Orientation Y = -90 has its LookVector pointing east (+X), so a respawned player faces the course | Use Y = 90 and update 3.4 |
| V24 | Roblox has no fall damage by default (Level 2 has an 11-stud drop) | Lower the drop to 5 studs |
| V25 | `StarterPlayer.AutoJumpEnabled = false` stops phone auto-jump (which would jump-flip by accident in Level 4) | Accept it, and add 1 s to the Level 4 hint |
| V26 | A WedgePart sized (12, 20, 40) rises along its own Z axis; rotated Y = 90 its high end is east; a 27° slope can be walked up | Rotate Y = -90 instead; if not walkable, lengthen to 50 and update Level 5 |
| V27 | `spinClocks` turning about the PrimaryPart's Z axis looks clockwise from the dial front | Negate the angle |
| V28 | Linked pair swap: the partner's world changes within 0.2 s of the presser's switch on a normal connection | Accept it; the Level 4 hint already says to switch at take-off |
| V29 | ProximityPrompt `MaxActivationDistance = 10` reaches a pedestal from where a player stands next to it | Raise `PromptRange` |
| V30 | `BigHead`: scaling the R15 head (Humanoid `HeadScale`) to 1.75 does not change jump reach, the blocking box or headroom in any level. `OutfitSwap`: applying each other's HumanoidDescription works mid-level and is undone after 60 s and on leave. `Players:IsFriendsWithAsync` (or the current API) for the friends check | Draw the big head as a client-only visual; drop `OutfitSwap` |
| V31 | A token currency bought with developer products, tips with no reward, and effects one player pays to show on another are all allowed by Roblox's current monetization and community rules | Remove whatever is not allowed before M13 ships |
| V32 | DONE 14 Nov 2026 (section 3.1): ledge limits measured for a standard and a large avatar in both worlds; standard fails 10 (Day) and 17 (Night), large fails 11 and 19. Not covered: avatars larger than `HipHeight` 3.59, and jumps made with real key presses | Decide Q15, then use the matching "Wall that stops you" values |
| V34 | Day headroom (3.4): with a ceiling 8 above the floor, does a Day jump still reach its full 7.27 and cross a 6 gap? Also list any Day ceiling lower than 13 in the level documents | Raise the Day headroom rule to 13 and lift those ceilings |
| V35 | `design/build-checklists.md` lamp heights disagree with the level documents' rule of 7 above the stone top: Level 5 Seesaw lamps are at y 26 (rule gives 27); Level 4 lamps are at 14 or 15 and 17, 20, 23, 26 (rule gives 15 and 18, 21, 24, 27). Found by the checker on 14 Nov 2026, not fixed | Correct the checklist rows before M8 |
| V33 | With the Consistent Gameplay preset on (5.1), the ledge ruler gives the same result for the owner's large avatar and for the default one: in Day 9 or lower is the highest reached and 11 fails; in Night 16 or lower is the highest and 18 fails; required climbs 5 (Day) and 11 (Night) work from 2 studs out; flat jump still about 7.27 and 14.65 high. The preset keeps each avatar's proportions, so leg length may still differ a little | Use the Body tab's Custom Build or the Movement tab's Single Collider as well; if results still differ, raise "Wall that stops you" to the worst first failure plus 1 |

### 9.2 Open questions for the owner

| # | Question | Default if no answer |
|---|---|---|
| Q1 | Final game title? | "Dusk & Dawn" |
| Q2 | **DECIDED 19 Nov 2026 (M14): two mixes of one free APM tune, see the M14 status.** Music: can you make (or find free) two versions of one tune (flute/guitar and music box)? | One free Creator Store track; Night version made by playing the same track through an EqualizerSoundEffect and ReverbSoundEffect with PlaybackSpeed 1. Weaker but free |
| Q3 | Prices: Skip 35, Hint 10, passes 50 / 79 / 99 / 129 (Outline Tints raised from 49 to 50 to fit the brief's 50–150 pass range). OK? | Use these |
| Q4 | Players never collide with each other. OK? (No "stand on your friend" puzzles.) | Yes |
| Q5 | Either duo player can use Level Select and move both players. OK, or should both agree? | Either player, with a 3 s toast |
| Q6 | Outline Tints pass only tints the inside, never the gold/blue outline. OK? | Yes |
| Q7 | Skip is allowed on Level 5 (shows the ending, run unranked). OK? | Yes |
| Q8 | Saving uses no session lock (fine for 2-player servers; a player in two servers at once could lose a little progress). OK? | Yes |
| Q9 | Should every hint in Level 1 be free (not only the first per level)? | No: one free hint per level everywhere, as in 5.4 |
| Q10 | DevEx cash-out. Roblox's DevEx page (read 14 November 2026) lists: at least 13 years old, 30,000 Earned Robux, a verified email, a DevEx portal account, a tax form (W-8 outside the US), and no rule breaches. It lists no paid membership, but says the full list is in the DevEx Terms of Use. Do you meet these, and have you read the Terms? (monetization MV4) | Plan as if yes; nothing in the game changes |
| Q13 | Mischief (2.13): which pranks to keep, token prices 25 / 59 / 129, the four new passes at 59 / 79 / 99 / 149, and the tip jar. OK? | Use these |
| Q14 | **Route (a) DONE 19 Nov 2026 (M15, art-audio 1.3 rewritten); (b) waits for the owner to upload textures.** Owner requirement, 14 November 2026: the game must have good, high-quality textures. This overrides `design/art-audio.md` 1.1 ("Decals and Textures: not used") and 1.3 (flat `SmoothPlastic`, `Use2022Materials = false`), which must be rewritten before any real level is built (M1 to M3 test courses are not affected). Proposed zero-cost route: (a) `MaterialService.Use2022Materials = true`; (b) custom surfaces as `MaterialVariant`s made from free CC0 texture sets (colour, normal, roughness, metalness maps); (c) part `Color` still tints them, so the Day and Night palettes stay. Source texture files live only in `E:\Projects\roblox game\assets\textures\` (never on the C drive). To verify before the rewrite: the largest texture size Roblox keeps, that image uploads are free, and phone frame rate with textured parts. OK? | Use this route |
| Q15 | Avatar size. Players bring avatars of very different sizes (the M1 test avatar stands 3.59 above the floor, a standard one about 2). Size changes what fits through gaps, what blocks a switch (V3) and possibly which ledges can be climbed (V32). Lock every player to standard R15 proportions inside the game (clothes, colours and accessories stay)? **DECIDED 14 Nov 2026: yes, lock.** Done with the Consistent Gameplay preset in Studio's Avatar Settings (5.1), no script; confirm with V33. | Decided: lock |
| Q16 | Level 2 shortcut. Sentry statues are solid and 6 tall, next to 18-tall hedges. In Night a player can jump onto a statue, then onto the hedge top (a rise of 12), walk the hedge tops and drop onto Island I1, skipping the Beat 3 sundial puzzle. A player on `ShardLedge` can reach the hedge tops too. Fix: (a) statues `CanCollide = false` (you walk through them, as with decor in `design/art-audio.md` 1.2), applied in Level 5 as well; (b) raise all Level 2 hedges to 24; (c) an invisible solid cap over the hall; or accept it as a skill route. Note (a) alone does not close the `ShardLedge` route. **DECIDED 15 Nov 2026: (a).** Written into Levels 2 and 5 and the nine statue rows of `design/build-checklists.md` | Decided: (a). Close the ledge route with (c) only if testers find it |
| Q17 | Seesaw stones (Levels 4 and 5). A perfect solo Night landing (17.6) leaves 0.4 studs of a 12-deep Night stone, and a duo Night-to-Day swap pressed later than about 0.4 s overshoots a 10-deep Day stone. Deepen the stones now (changes both levels and the skip gaps), or wait for the Seesaw ruler in M8? | Wait for M8 |
| Q12 | Public servers hold 2 players, so Roblox can put a stranger into a solo player's server mid-run: the echo turns off and the run becomes unranked (E5). OK? | Yes. A solo player who wants an uninterrupted ranked run uses a free private server; say so on the Finish screen when a run went unranked because someone joined |
| Q18 | Portal Lens expansion (2.14, M14 to M18): the Eclipse Tower moves from Level 5 to Level 7 so the two new portal levels come before the finale; the server grows from 6 to 7 scripts (`Portals`); lasers never hurt; anyone may use anyone's portals. OK? | Use these |
| Q19 | Tower shard lens puzzle (M18). M18 asks for a lens-wall side puzzle at the Level 7 (Eclipse Tower) Star Shard, but the Perch and K1 are inside the AutoFlip clock zone, and 2.14 refuses portals in any mode but Normal, so a pair there could never be used. (a) Allow portal travel in `AutoFlip` zones only (the clock still flips you; the portal flips you too); (b) drop the side puzzle (the shard keeps its ride-the-flip route). | (a), 19 Nov 2026: built; a portal trip in the zone holds against the clock until its next flip, otherwise the clock flips you back the next frame |
| Q11 | After launch, add a "Play with a friend" invite button (Roblox `SocialService:PromptGameInvite`)? It is one more function in HUDClient, still 6 scripts | Not at launch; revisit after week 2 |
