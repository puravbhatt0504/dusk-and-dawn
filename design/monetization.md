# Monetization: Dusk & Dawn (working title)

Owner of this file: monetization writer. `PLAN.md` wins wherever the two differ (prices and effects come from PLAN.md 5.9). Free to play, no paid entry, no pay-to-win, no purchase window in the middle of a puzzle. Since PLAN.md M30 (owner, 24 Nov 2026) there is one paid random item, the Portal Crate of gun skins: odds shown before buying, hidden where PolicyService restricts paid random items, and every skin also sold outright or crafted with Dust.

Words used here:

- **Robux (R$)**: Roblox's in-game money.
- **Game pass**: a one-time purchase a player keeps forever (Roblox remembers who owns it).
- **Developer product**: a purchase a player can make many times (Skip, Hint). Our code must grant it when Roblox confirms the sale. That confirmation is the **receipt**; the function that handles it is `ProcessReceipt` (PLAN.md 5.3 `Shop`).
- **Earned Robux**: what the creator receives after Roblox takes its share (about 70% is kept by the creator, so about 30% goes to Roblox). Only earned Robux count toward cashing out.
- **DevEx** (Developer Exchange): Roblox's way to turn earned Robux into US dollars.
- **Active Spender**: a player Roblox counts as someone who recently spent Robux. The exact meaning must be read in the Roblox docs (MV1).
- **Creator Rewards**: a Roblox payment to creators when an Active Spender plays your game for 10 or more minutes in a day.
- **Placeholder**: text such as `PRODUCT_ID_SKIP_LEVEL` that stands for a number the owner gets from the Creator Dashboard (the Roblox website where you manage the game) after creating the product.
- **Verify**: a Roblox rule or number that was not read from the Roblox page by this writer. Each has an id `MV1`, `MV2`... in section 10.

Facts used (from the brief, which the owner checked in November 2026; still listed for verification in section 10):

| Fact | Value |
|---|---|
| Creator keeps | about 70% of game pass and developer product sales |
| DevEx rate | 0.0038 USD per earned Robux |
| DevEx minimum | 30,000 earned Robux = 114 USD |
| Higher rate | 0.0054 USD per earned Robux for purchases by age-verified US adults, in games that only allow R15 avatars |
| Creator Rewards | about 5 Robux when an Active Spender plays 10 or more minutes in a day |

---

## 1. Principles (never broken)

1. **Free route always exists.** Every level can be finished with no purchase. Nothing paid is needed for the story, the leaderboard or the Star Shards.
2. **Money buys speed and style, never power.** Skip moves you on (and un-ranks your run). Hint shows the other world for 10 s. Cosmetics are looks only.
3. **A purchase window opens only because the player pressed a button that showed the price.** (PLAN.md 5.9.)
4. **Zero spend to build.** No paid ads, no paid assets, nothing bought (section 7).
5. **One free hint per level** so no one is stuck behind a paywall (section 4).

---

## 2. Products

IDs are filled into `Shared.C.Products` and `Shared.C.Passes` (PLAN.md 5.9) after creation. The creator-earns column uses 70% rounded **down**, to be safe (MV2: does Roblox round down, up or to a fraction?).

| Key | Type | Price | Creator earns (70%, rounded down) | Placeholder id | What it does |
|---|---|---|---|---|---|
| `SkipLevel` | developer product | R$35 | 24 (exactly 24.5) | `PRODUCT_ID_SKIP_LEVEL` | moves the team to the next level; run becomes unranked; on Level 5 it shows the ending as "Skipped" |
| `Hint` | developer product | R$10 | 7 | `PRODUCT_ID_HINT` | shows the other world for 10 s to the buyer (the first hint per level is free) |
| `FlashPack` | game pass | R$99 | 69 (69.3) | `PASS_ID_FLASH_PACK` | 3 extra switch flash styles |
| `OutlineTints` | game pass | R$50 | 35 (35.0) | `PASS_ID_OUTLINE_TINTS` | 4 inner tint colours inside your Highlight outline (the gold or blue outline itself never changes) |
| `Trails` | game pass | R$79 | 55 (55.3) | `PASS_ID_TRAILS` | 4 movement trails |
| `LanternSkins` | game pass | R$129 | 90 (90.3) | `PASS_ID_LANTERN_SKINS` | 3 lantern looks while you hold it |

The look of every cosmetic id is in `design/art-audio.md` section 10. The ids a pass gives:

| Pass | Ids |
|---|---|
| `FlashPack` | `FlashPetals`, `FlashStardust`, `FlashRipple` |
| `OutlineTints` | `OutlineMint`, `OutlineLilac`, `OutlineCoral`, `OutlineSnow` |
| `Trails` | `TrailSunribbon`, `TrailMoondust`, `TrailPetals`, `TrailStarlight` |
| `LanternSkins` | `LanternPaper`, `LanternSunflower`, `LanternClockwork` |

Prices are PLAN.md 5.9 unchanged. Every game pass is inside the brief's 50 to 150 Robux range (`OutlineTints` is 50, PLAN.md Q3).

### 2.1 Where each product is offered, and where it never is

Buttons are named as in PLAN.md 5.2.

| Product | Offered only here | Appears when | Never offered |
|---|---|---|---|
| `SkipLevel` | `HUD.Menu.Levels.SkipButton`, text "Skip level R$35" ("Skip for both R$35" in duo) | the team has been in the level for at least 180 s (`SkipShowAfter`) and the player opened the Menu | in the first 180 s of any level; on the `Finish` frame; in the `LevelComplete` banner or the 2.5 s before the next level; in a `Toast`; in an NPC bubble; on a respawn; while the player holds the lantern (the Menu is still available, but no text points at Skip); by a pop-up of any kind |
| `Hint` | `HUD.HintButton` | always visible. Label "Hint" while a free hint is left; "Hint R$10" after | automatically after deaths, after a timer, or on arrival at a hard beat; as a pop-up; while a hint is already showing; on the `Finish` frame |
| `FlashPack`, `OutlineTints`, `Trails`, `LanternSkins` | `HUD.Menu.Shop` rows, and the `Wardrobe` tab where a locked pass swatch only **switches to the Shop tab** | the player opened the Menu and chose the tab | any pop-up; the HUD; the loading time; the `Finish` frame; as a reaction to anything the player did in a level; in a run of Level 1 before the first checkpoint has been reached (the lobby's Shop is open: owner, 25 Nov 2026) |

Global "never" list (a failed check in section 11 if any is true):

- A purchase window opens without a button press that the player made for that purpose.
- A product is named or priced anywhere in the world: signs, NPCs, hint text, boards, the thumbnail pictures.
- Any text says "buy", "limited", "last chance", "hurry", "only today", "your friend is waiting" or anything with a timer or a count-down about spending.
- A purchase is offered to a player who is falling, in a hazard, mid-switch or in the `RespawnFade`.
- A product is offered during `LevelCompleteDelay`.

### 2.2 Per-product behaviour

**`SkipLevel`**

| Situation | Result |
|---|---|
| Solo, Level 2, 190 s in, buys | team moves to Level 3 Order 0, `RunRanked = false`, Finish later says "Unranked" |
| Duo, one player buys | both move; the partner also has the level unlocked (PLAN.md E15). A 3 s toast "Moving to Level N" shows first, like Level Select (PLAN.md E15, `skipLevel`) |
| Level 5 | the ending plays; the Finish frame shows "Skipped" instead of a time, unranked (PLAN.md `skipLevel`) |
| Buyer leaves the server before the grant | `NotProcessedYet` is returned; Roblox sends the receipt again; the level is skipped when they return (PLAN.md `processReceipt`). Never double-granted: the receipt's `PurchaseId` is recorded (PLAN.md V16) |
| The purchase window is cancelled | nothing happens, no message, no repeat prompt |
| Player presses Skip at 179 s | the button is not there (it appears at 180 s); pressing is impossible |

Store text: name "Skip Level", description "Move your team to the next level. Your run won't be on the leaderboard." Check: the text names the cost to the player (leaderboard).

**`Hint`**

| Situation | Result |
|---|---|
| First press in a level | free; no purchase window; the button text becomes "Hint R$10" |
| Second press | Roblox's purchase window for `Hint` opens (price R$10). Buy: other-world parts show at `HintGhostTransparency` 0.7 for `HintSeconds` 10; hint text for the player's checkpoint (level documents section 9) is shown |
| Press while a hint is showing | nothing happens, no window (PLAN.md 5.4 `RequestHint`) |
| New level | the free hint is back (`FreeHintsPerLevel`, PLAN.md 3.2) |
| Respawn, Reset, rejoin | respawn and Reset do **not** restore it; rejoining does, because free hints are not saved (PLAN.md 5.7) |
| Duo | each player has their own free hint and their own paid hints; only the buyer sees the hint (PLAN.md `grantHint(player)`) |

Store text: name "Hint", description "See the other world for 10 seconds. You get one free hint in every level."

**Game passes (`FlashPack`, `OutlineTints`, `Trails`, `LanternSkins`)**

| Situation | Result |
|---|---|
| Owner opens `Shop` | row shows "Owned"; the Wardrobe swatches are unlocked |
| Non-owner presses a price | Roblox purchase window |
| Bought | `Shop.owns` becomes true at once (updated by `PromptGamePassPurchaseFinished`); the swatch can be equipped without rejoining |
| Cosmetics and gameplay | no effect on any rule (art-audio.md section 10) |

Pass store texts (descriptions are short and say exactly what is inside):

| Pass | Name | Description |
|---|---|---|
| `FlashPack` | Flash Pack | "3 new switch flashes: Petals, Stardust and Ripple. Looks only." |
| `OutlineTints` | Outline Tints | "4 colours inside your world outline: Mint, Lilac, Coral and Snow. Your gold or blue outline stays so friends can see your world. Looks only." |
| `Trails` | Trails | "4 trails behind you: Sunribbon, Moondust, Petals and Starlight. Looks only." |
| `LanternSkins` | Lantern Skins | "3 lantern looks: Paper, Sunflower and Clockwork. Looks only." |

---

## 3. Star Shard cosmetics (free, never sold)

There is one hidden Star Shard per level, seven in all since M18 (PLAN.md 5.7; five before). The thresholds below (2, 4, 5) are unchanged: all three stay reachable, and the last two shards are a bonus. `Shared.shardCosmetics(count)` returns the list (PLAN.md 5.3).

| Star Shards collected | Unlocked (free) | Slot | Look |
|---|---|---|---|
| 0 or 1 | nothing | | |
| 2 or 3 | `OutlineRose` | Outline | rose inner tint `#FF8FB8` |
| 4 | `OutlineRose`, `FlashStarburst` | Flash | 24-sparkle burst on every switch |
| 5 | adds `LanternMoonglass` | Lantern | glass lantern |

Rules:

- A shard cosmetic is never also sold. The Wardrobe says "2 Star Shards" under the locked swatch so the way to get it is always visible.
- Unlocks are computed from the saved shard count; nothing extra is saved (PLAN.md 5.7).
- Shards are collected by playing, solo or duo, in any world the shard exists in (PLAN.md `onShard`).
- Skipping a level does not give the shard and does not hide it (you can return with Level Select).

Check 3: shard counts 0, 1, 2, 3, 4 and 5 produce exactly the lists in the table (PLAN.md 5.3 `selfTest`).

---

## 4. The free hint rule (summary)

1. Per player, per level, per visit, **one** free hint (`FreeHintsPerLevel = 1`).
2. Pressing `HintButton` when you have one: free.
3. Pressing it when you have none: the purchase window for `Hint` (R$10) opens, because you pressed a button that said "Hint R$10".
4. The free hint is back on every new level (and on rejoin).
5. A hint costs R$10 at most once per press and never repeats by itself.
6. The `HintButton` never blinks, pulses, grows or changes colour to attract attention.
7. The server needs to tell the client whether a free hint is left to set the label: it reads the player attribute `FreeHints` (0 or 1, PLAN.md 5.4).

---

## 5. Earnings arithmetic

All formulas, then numbers. `earned = gross x 0.70` where **gross** is the Robux players pay and **earned** is what the creator gets. Cash value = `earned x rate`.

### 5.1 Goal: 20 USD per month

| Rate case | Rate (USD per earned Robux) | Earned Robux needed = 20 / rate | Rounded up | Gross needed = earned / 0.70 |
|---|---|---|---|---|
| Base rate on every purchase | 0.0038 | 5,263.16 | **5,264** | **7,520** |
| 25% of purchases at the higher rate (blend 0.25 x 0.0054 + 0.75 x 0.0038 = 0.0042) | 0.0042 | 4,761.90 | **4,762** | 6,803 |
| All purchases at the higher rate | 0.0054 | 3,703.70 | **3,704** | 5,292 |

Plan to the first row. The higher rate only helps if the buyers are age-verified US adults and the game is R15-only (MV3); the share of such buyers in a kids-heavy game is probably small, so rows 2 and 3 are upside, not the plan.

### 5.2 A sample month that reaches 20 USD at the base rate

An illustration, not a forecast. Earned per purchase is from section 2.

| Product | Purchases in the month | Earned each | Earned total |
|---|---|---|---|
| `SkipLevel` | 51 | 24 | 1,224 |
| `Hint` | 140 | 7 | 980 |
| `FlashPack` | 14 | 69 | 966 |
| `OutlineTints` | 20 | 35 | 700 |
| `Trails` | 16 | 55 | 880 |
| `LanternSkins` | 6 | 90 | 540 |
| **Total** | **247** | average 21.42 | **5,290** |

5,290 earned x 0.0038 = **20.10 USD**. Gross paid by players: 51 x 35 + 140 x 10 + 14 x 99 + 20 x 50 + 16 x 79 + 6 x 129 = 7,609 Robux.

### 5.3 How many players is that?

Assumptions, **not facts** (replace with the Creator Dashboard analytics after launch, MV10):

- 247 purchases come from about 165 paying players (1.5 purchases each, 247 / 1.5 = 164.7).
- Share of players who ever pay: 1%, 2% or 4%.

| Share who pay | Players needed per month (165 / share) |
|---|---|
| 1% | about 16,500 |
| 2% | about 8,250 |
| 4% | about 4,100 |

So 20 USD a month is a game with several thousand players a month. That is a target for the first six months, not a promise.

### 5.4 The first cash-out

| Item | Value |
|---|---|
| Minimum to cash out | 30,000 earned Robux |
| Cash value at the base rate | 30,000 x 0.0038 = **114.00 USD** |
| At the 25% blend | 30,000 x 0.0042 = 126.00 USD |
| At the higher rate for everything | 30,000 x 0.0054 = 162.00 USD |
| Gross players must pay for 30,000 earned | 30,000 / 0.70 = 42,857.1, so **42,858** Robux |
| Purchases at the sample average (21.42 earned each) | 30,000 / 21.42 = about **1,401** purchases |
| Months at 5,290 earned per month (the 20 USD pace) | 30,000 / 5,290 = 5.67, so **6 months** |
| Months at half that pace (2,645 per month) | 11.34, so 12 months |
| Months at double (10,580 per month) | 2.84, so 3 months |

After the first cash-out, DevEx can be done again whenever 30,000 earned Robux have built up. Cash-out fees, taxes and conditions (age, identity, any paid membership) must be read from Roblox (MV4). **A paid membership requirement would be a cost, which breaks the zero-budget rule: if MV4 says so, the owner must decide before launch (PLAN.md Q10).**

### 5.5 Creator Rewards

Formula: `earned = 5 x number of qualifying days`, where a qualifying day is one Active Spender playing 10 or more minutes in a day. Example: 100 qualifying player-days in a month = 500 earned Robux = 1.90 USD at the base rate. Small, but it is free money for a game whose levels take longer than 10 minutes in total (section 7). Whether these Robux count toward the 30,000 minimum and the exact definition of "Active Spender" must be verified (MV1).

### 5.6 What cannot be known yet

Conversion rates, how many players come, and the real share at the higher rate. None of them is in this plan as a fact.

Check 5 (arithmetic): redo each line of sections 5.1 to 5.4 with a calculator or spreadsheet. Pass if each result matches to the stated rounding. Specifically: 20 / 0.0038 = 5,263.16 (rounded up 5,264); 5,264 / 0.7 = 7,520.00; 30,000 x 0.0038 = 114.00; 30,000 x 0.0054 = 162.00; the sample table sums to 247 purchases and 5,290 earned; 5,290 x 0.0038 = 20.10; gross 7,609. Fail on any difference.

---

## 6. Rules that keep it fair for children

Each rule has a check that can fail (section 11 runs them).

| # | Rule | Check |
|---|---|---|
| F1 | (M30) The only paid random item is the Portal Crate. Its odds per skin are on the Crates tab before buying, it is hidden where `ArePaidRandomItemsRestricted`, there is no trading, and every crate skin is also a game pass and craftable. Every other product's page says exactly what it gives. | Crates tab: 9 rows whose chances sum to 100 (src/tools/M30Check.luau); a restricted player sees no Open button; every other store page lists its contents |
| F2 | Nothing needed to finish the game is for sale. | A fresh account with no purchases finishes Level 1 to Level 5 solo (the full-run check from the level documents) |
| F3 | A purchase window opens only after a press on a button that shows the price. | Play one full run. Count purchase windows opened and buttons pressed. Pass if windows = presses on price buttons (0 if none pressed) |
| F4 | Prices are shown before the press: "R$35", "R$10", "R$99" and so on. | Open the Menu and HUD: every price button shows its Robux amount |
| F5 | No countdowns, no limited-time sales, no streaks, no daily-login pressure, no guilt or friend-pressure text. | Search all UI text for the words in section 2.1's never list. Fail on any hit |
| F6 | Cosmetics do not change play: the gold or blue outline stays, hitboxes and lantern light values are unchanged. | art-audio.md Check 12 |
| F7 | No pay-to-win. A skipped run is unranked, so Skip cannot buy a leaderboard place. | Buy Skip in Studio: `RunRanked` is false and `Data.top` is unchanged (PLAN.md 5.8 check) |
| F8 | In duo, a purchase that moves both players says so on the button ("Skip for both R$35"). | Read the button text in a 2-player test |
| F9 | No gifting, trading, tipping or any way to send Robux to another player. | Search the code and Explorer: none exists |
| F10 | No chat prompts or text boxes. Players coordinate with the two preset callouts, so nothing a child types is stored or shown by us. | The Explorer has no TextBox; the only communication is Roblox's own chat and the two callouts |
| F11 | We store only progress by user id (PLAN.md 5.7). No names, no ages, no free text. | Read `PlayerData_v1` for a test user: only the fields in PLAN.md 5.7 |
| F12 | Parent-friendly: the game is playable with no spending, and Roblox's own spend limits and parental controls are not bypassed. | Policy items MV5 and MV6 |
| F13 | No Robux or product is shown in the icon or thumbnails. | art-audio.md Check 13b: no price text on any thumbnail |

---

## 7. Launch and retention plan that costs nothing

Rule: spend 0 Robux and 0 dollars. Free means: Roblox's own free tools, friends, short videos made with free tools, and time.

Targets below are the owner's goals to start with, not predictions. Change them after the first two weeks of analytics and write the change down.

### 7.1 Before launch (while milestones M1 to M12 are built)

| Step | Output | Check |
|---|---|---|
| Playtest with 5 friends, then 5 more. Use a free private server. | a list of the first place each one got stuck | at least 4 of 5 new people finish Level 1 without being told anything (PLAN.md M12) |
| Fix everything on the "stuck" list that is on Levels 1 and 2 | | the same test is passed again |
| Finish icon and six thumbnails (art-audio.md section 11) | six 1920 by 1080 pictures and one 512 by 512 icon | art-audio.md Checks 13a and 13b |
| Fill in the store page (section 9) | title, description, genre, tags | all fields present |
| Answer the maturity questionnaire and settings (MV7, MV8) | | recorded |
| Read every policy item in section 10 | | each has a date and an answer |

### 7.2 Launch day

| Step | Output |
|---|---|
| Set the game Public, 2 players max, R15 only, private servers on at price 0 (PLAN.md 5.1) | |
| Tell friends and family; ask each to play with a partner (duo is the sticky mode) | 10 first-day players |
| Post three 15 to 30 second clips of the same moment: the split-screen switch from thumbnail T1, a mid-air switch, and the duo trick (record with Windows Game Bar, free) on free social sites | clips with the game link in the post text |
| Add the free social links on the game page if Roblox offers them (MV9) | |

### 7.3 First eight weeks

| When | Do | Measure (in the free Creator Dashboard analytics) | Owner's target to start |
|---|---|---|---|
| Week 1 | look at where players quit (which level) | share who finish Level 1; share who reach Level 3 | at least 70% finish Level 1; at least 30% reach Level 3 |
| Week 1 to 2 | fix the biggest quit spot; free update | quit spot moves later | one fix shipped |
| Week 2 | decide on a duo invitation "Play with a friend" using Roblox's free invite window (`SocialService`); not built at launch, owner decides after week 2 (PLAN.md Q11, MV11) | share of sessions that are duo | at least 25% |
| Week 3 | look at average session length; the full run should take more than 10 minutes so Creator Rewards can apply | average session length | at least 12 minutes |
| Week 4 | one new free cosmetic via an update, tied to Star Shards, never sold | shards per player | rising |
| Weeks 5 to 8 | a weekly post of the best leaderboard times (solo and duo) with a short clip; reply to comments | players returning on day 7 | at least 10% to start with, adjust after data |

Retention hooks that exist without new levels (all from PLAN.md): the Solo and Duo leaderboards, seven Star Shards with three free cosmetics, the duo party mode, and cosmetics to collect. None uses pressure.

### 7.4 What is left out on purpose

- Paid ads (they cost Robux).
- Creating a group and paid badges (these can cost Robux, MV12).
- Any "like and favourite for a reward" scheme (rewards for likes may break rules, MV5).
- Daily rewards and login streaks (pressure on children; rule F5).
- Selling a private-server upgrade: private servers stay free (PLAN.md 5.1).

---

## 8. What the owner sets up on the Creator Dashboard (after M11)

| Step | Where | Result |
|---|---|---|
| 1 | create developer products `SkipLevel` (35) and `Hint` (10) | two ids |
| 2 | create four game passes at 99, 50, 79, 129 | four ids |
| 3 | paste the six ids over the placeholders in `Shared.C.Products` and `Shared.C.Passes` | no `PRODUCT_ID_` or `PASS_ID_` text left in the code |
| 4 | test each purchase in Studio (a Studio test purchase does not charge Robux, PLAN.md V16, MV13) | six test runs |
| 5 | publish a product or pass icon (512 by 512) for each, made like the game icon | six icons |

---

## 9. Store page text

| Field | Text |
|---|---|
| Title | Dusk & Dawn (working title; PLAN.md Q1) |
| Description (starts here) | "The eclipse is stuck and the sky is split in two. You are a Lantern Keeper. Press one key to step between golden Solara (day) and starlit Lunara (night) and solve puzzles that only work when you use both worlds. Switch in mid-air for long jumps. Play solo and your echo holds the door for you. Bring one friend and split up across the two worlds. Seven levels, a hidden Star Shard in each, and speedrun boards for solo and duo. Free to play. Optional cosmetics, including Portal Crates with odds shown. Private servers are free." |
| Genre and tags | puzzle, platformer, co-op, adventure (the exact genre list is in the dashboard, MV7) |
| Players | up to 2 |
| Icon | art-audio.md section 11.1 |
| Thumbnails | art-audio.md section 11.2, T1 first |

The text makes no claim about earnings, about rewards for liking or sharing, or about other games.

Check 9: the description has no price, no "buy" and no outside link; its length is within the dashboard's limit (MV7).

---

## 10. Roblox policy and fact points the owner must verify before launch

Read the current Roblox pages (search the Roblox Creator Documentation and Roblox Terms and Community Standards for the words in the second column). Record the date and the answer in `design/build-checklists.md`. Each has a "if wrong" action.

| # | Verify | If wrong |
|---|---|---|
| MV1 | Definition of Active Spender; the Creator Rewards amount (about 5 Robux) and condition (10 minutes a day); whether Creator Rewards count toward the 30,000 DevEx minimum | Rewrite section 5.5 |
| MV2 | The creator share (about 70%) and how fractions are rounded | Recompute section 2 and 5 with the real rule |
| MV3 | The higher rate 0.0054: who qualifies (age-verified US adult buyers), the R15-only condition and where to set R15 only | Remove the upside rows in 5.1 or change the rates |
| MV4 | DevEx: rate 0.0038, the 30,000 minimum, owner eligibility (age, identity checks, any paid membership, tax forms), and fees | Update section 5.4. If a paid membership is needed, decide before launch. Roblox's DevEx page, read 14 November 2026, lists age 13+, 30,000 Earned Robux, a verified email, a DevEx portal account and a tax form, and no paid membership; the full list is in the DevEx Terms of Use, still to be read |
| MV5 | Roblox rules on in-experience purchases: pay-to-skip, hints for sale, prompting rules (a prompt only after a player action), paid random items (the Portal Crate, M30: odds shown, PolicyService region block), rewards for likes or favourites, and rules for marketing to children | Change the offending product or text |
| MV6 | Parental controls and spend limits do not need our code, and purchases by under-13 accounts are handled by Roblox | Add what Roblox requires |
| MV7 | Experience Questionnaire (maturity), genre list, store text limits | Fix text; keep content to all ages |
| MV8 | Game Settings: Max Players 2; R15 only; private servers free (PLAN.md V15) | Update PLAN.md 5.1 |
| MV9 | Free promotion tools on the game page (social links, share) and any rule on them | Remove from 7.2 |
| MV10 | Roblox analytics shown on the Creator Dashboard (session length, retention, funnel) | Use another free measure (ask 10 players) |
| MV11 | `SocialService:PromptGameInvite` is available for a 2-player experience and has no cost | Drop the invite step |
| MV12 | Which of group creation, badges and ads cost Robux today | Keep them out of the plan |
| MV13 | Studio test purchases of developer products and game passes charge nothing; `ProcessReceipt` must record `PurchaseId` (PLAN.md V16) | Add the recording to `Data` |
| MV14 | Audio and image licensing for Creator Store content used in a monetized game (art-audio.md VA6) | Replace the asset |
| MV15 | Name check: no other experience or trademark already uses "Dusk & Dawn" in a confusing way; search Roblox and a general search engine | Pick another name (PLAN.md Q1) |
| MV16 | Price limits and whether prices can differ by region | Adjust |
| MV17 | Which of the following are shown to children in the game page: purchase counts, "Robux earned" text. We show none | Follow what Roblox shows |

---

## 11. Checks that can pass or fail

Run these at milestone M11 (shop built) and again before publishing. A check passes only if all its parts pass.

1. **Products match PLAN.md 5.9 (M1).** The six keys exist with prices 35, 10, 99, 50, 79, 129. The table in section 2 equals PLAN.md 5.9 line by line. Fail on any difference.
2. **Placeholders are gone (M2).** Search the whole project for `PRODUCT_ID_` and `PASS_ID_`. Pass if there are 0 hits in any `.luau` file; the only hits are in these design documents.
3. **Shard unlocks (M3).** Counts 0, 1, 2, 3, 4, 5 give: `{}`, `{}`, `{OutlineRose}`, `{OutlineRose}`, `{OutlineRose, FlashStarburst}`, `{OutlineRose, FlashStarburst, LanternMoonglass}`.
4. **Arithmetic (Check 5).** Section 5 recomputed from scratch matches.
5. **Free hint rule (M4).** In Studio, in Level 2: press `HintButton` once, a hint shows for 10 s and no purchase window opens; press again after 10 s, the Hint purchase window opens at R$10; cancel it, nothing changes; move to Level 3 (Level Select), press once, free again. Pass only if all five steps match.
6. **No hint stacking (M5).** Press `HintButton` 5 times during one hint. Pass if no purchase window opens.
7. **Skip timing (M6).** In a level, at 179 s `SkipButton` is not visible; at 181 s it is. Fail otherwise.
8. **Skip unranks (M7).** Buy Skip in Studio on Level 2: `RunRanked` false, Finish shows "Unranked", `Data.top("Solo", 10)` unchanged.
9. **Skip in duo (M8).** Two players; one buys; both see "Moving to Level 3" and are in Level 3 within 4 s (3 s toast, then the move); the button said "Skip for both R$35" beforehand.
10. **Purchase windows only on presses (F3).** One full run with no presses on price buttons: 0 purchase windows. One run with 3 presses on price buttons: 3 windows (or fewer if cancelled).
11. **Receipt safety (M9).** Buy Skip, then leave before the grant: on rejoin the receipt is granted once. Buy twice: two grants. Pass if no purchase is lost or granted twice.
12. **Passes unlock cosmetics (M10).** With a test pass owned, all ids in section 2's pass table can be equipped; without it none can; shard ids need only shards.
13. **Fair rules F1 to F13** each pass their check in section 6.
14. **Store text (Check 9).** Section 9 text has no price, no "buy", no outside link, and fits the dashboard limits.
15. **Policy list.** Every MV1 to MV17 has a date and an answer written in `design/build-checklists.md`. Fail if one is blank.
16. **Zero spend.** The owner's receipts show no Robux or money spent on the game. Fail if any.

---

## 12. Requests to the manager

None open. Resolved in PLAN.md: `FreeHints` player attribute (5.4, R-M1); 3 s "Moving to Level N" toast on a duo Skip (4.2 E15, R-M2); `RequestHint` ignored while a hint shows (5.4, R-M3); invite button is owner question Q11, not at launch (R-M4); free Level 1 hints is owner question Q9, default no (R-M5); a purchase window opened by the player's own press on a priced button is allowed, nothing else opens one (5.9, R-M6); `OutlineTints` is 50 (5.9, R-M7).


## 13. Mischief and extras (added 14 November 2026)

Rules, ids, prices and checks are in PLAN.md 2.13, 5.9 and milestone M13. This section says where they are sold and how they stay fair.

| What | Kind | Price (Robux) | Where it is offered | Never offered |
|---|---|---|---|---|
| Mischief Tokens: 5 / 15 / 40 | developer products | 25 / 59 / 129 | Menu, Mischief tab, and the "Get tokens" button shown when a prank is pressed with 0 tokens | as a pop-up; during a jump, a fall or a respawn |
| Pranks and party effects | tokens | 1 to 3 tokens each | Menu, Mischief tab; "Prank back" on the banner | to a solo player (pranks are greyed), or against a player with "Pranks" off |
| Tip jar: 10 / 50 / 100 | developer products | 10 / 50 / 100 | Menu, Shop tab, and the Finish screen after a completed run | anywhere mid-level |
| Switch Sounds, Callout Pack, Echo Skins, Companion | game passes | 79 / 59 / 99 / 149 | Menu, Shop tab | as a pop-up |

Why tokens and not one product per prank: three products cover every prank, bundles sell better than single items, and the 8 free tokens let every player try a prank before paying.

Fair-play rules for this section (in addition to section 6):
- A prank changes only how a character looks or sounds. It never causes a fall and never touches the partner's screen beyond one banner.
- Only Roblox friends can prank you unless you allow anyone; one switch turns all pranks off. Sign texts are fixed.
- Nothing here is random, so there are no odds to disclose. Tokens are never sold on a timer or with a countdown.
- A tip gives a thank-you and a name on a board, nothing that helps in play.

Earnings note: at the 70% share, a 15-token pack earns 41 Robux and a Companion pass earns 104. The sample month in section 5 does not count these.

Check: with 0 tokens, pressing a prank shows "Get tokens" and no purchase window opens until that button is pressed; every price shown in the Mischief and Shop tabs matches PLAN.md 5.9; MV policy points for a token currency, tips and paid effects on other players are confirmed (PLAN.md V31).
