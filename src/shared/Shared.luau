-- Shared (ModuleScript) -> ReplicatedStorage.Shared
-- Milestones M1 to M11: constants, the auto-flip clock, run times, which world a part belongs
-- to, the blocking test, products and cosmetics, hint texts, a self-test.
-- Contract: PLAN.md section 5.3, script 1.

local CollectionService = game:GetService("CollectionService")

local Shared = {}

-- Constants (PLAN.md section 3). Only the ones built so far; later milestones add the rest.
Shared.C = {
	GravityDay = 196.2,
	GravityNight = 98.1,
	JumpPower = 50,
	WalkSpeed = 16,
	-- M57 (owner, 3 Dec 2026: "add sprint button to shift", "allow sprinting in open world levels
	-- only"): hold Shift on the open islands (Shared.walkSpeed).
	SprintSpeed = 24,
	SprintLevels = { [5] = true, [6] = true, [8] = true, [9] = true, [10] = true },

	SwitchCooldown = 0.5, -- seconds between key switches, on the client
	ServerSwitchCooldown = 0.4, -- the server allows a little less, to absorb lag (3.2)
	BlockBoxSize = Vector3.new(2, 4.6, 1.2), -- blocking test box, centred on the HumanoidRootPart
	LightingTween = 0.4,
	MusicCrossfade = 0.6,
	MusicVolume = 0.5,

	HazardDebounce = 1.0, -- seconds, per player
	RespawnFade = 0.3, -- seconds: fade out, move, fade in
	RespawnHeight = 3, -- studs above the checkpoint's top
	ResetCooldown = 2, -- seconds between Reset presses
	OutlineDay = Color3.fromHex("FFC83D"), -- Highlight for a player who is in Day
	OutlineNight = Color3.fromHex("4DA3FF"), -- Highlight for a player who is in Night
	OtherWorldTransparency = 0.75, -- how see-through a player in the other world looks (2.10)

	EchoTransparency = 0.5, -- echo body transparency
	EchoMaxDistance = 40, -- studs from the player to the ground spot their device reported
	PlateHz = 10, -- plate checks per second (server)
	PlateReach = 6, -- studs above a plate's top that still count as standing on it
	PlateMargin = 1, -- studs outside a plate's edge that still count

	LevelCompleteDelay = 2.5, -- seconds of celebration between the exit touch and the next level
	ToastSeconds = 3, -- how long a toast stays up

	PromptRange = 10, -- studs: how close you must be to use a pedestal (verify V29)
	-- Where the lantern hangs, measured from the holder's RightHand. Tune by eye in Studio.
	LanternHandOffset = CFrame.new(0, -2, 0),

	ZoneHz = 5, -- zone checks per second (server)
	JumpFlipCooldown = 0.2, -- seconds between jump-flips, on the client
	ServerJumpFlipCooldown = 0.15, -- the server allows a little less, to absorb lag
	ChainColor = Color3.fromHex("E8F0FF"), -- LunaraStar: the chain between a linked pair

	FlipInterval = 6, -- seconds per auto-flip phase (a full Day + Night cycle is 12)
	FlipWarning = 1, -- seconds before a flip: tick sound and glowing clock hand

	MoveDelay = 3, -- seconds of "Moving to Level N" toast before Level Select (or a Skip) moves the team
	LobbyCountdown = 5, -- seconds a lobby pad must hold its group before the run starts (M29)
	PartnerGrace = 20, -- seconds after a run server's first join in which the duo partner may arrive, still ranked (M29)
	BoardRefresh = 60, -- seconds between leaderboard refreshes
	AutosaveEvery = 120, -- seconds between saves

	-- M43 PvP races
	PvpCountdown = 5, -- seconds from both racers ready to GO
	PvpWaitMax = 60, -- seconds a racer waits for the rival before the race is called off
	PvpMaxTime = 900, -- seconds of racing before "time's up"
	PvpQueueTtl = 30, -- seconds a Random queue entry lives without a refresh
	PvpK = 32, -- Elo K factor
	PvpStartRating = 1000,
	PvpMinRating = 100,

	HintSeconds = 10, -- how long a hint shows the other world
	HintGhostTransparency = 0.7, -- how the other world's parts look during a hint
	CalloutCooldown = 1.5, -- seconds between callouts, per player
	CalloutShowTime = 2, -- seconds the partner's callout banner stays up
	SkipShowAfter = 180, -- seconds in a level before the Menu offers Skip

	-- The Portal Lens (PLAN.md 2.14, M16).
	LensLevel = 5, -- the Lens is given on this level and every later one
	TutorialLevel = -1, -- M50: the tutorial's LevelIndex (it also gives the Lens)
	PortalRange = 150, -- studs a shot reaches
	PortalSize = Vector2.new(4, 7), -- width, height
	PortalWallTilt = 17, -- degrees: a face steeper than this from vertical is a floor or ceiling
	PortalHz = 20, -- travel checks per second (server)
	PortalCooldown = 0.6, -- seconds between shots, and before a refused walk-in is tried again
	PortalExitSpeed = 12, -- studs per second out of the exit portal, at least
	PortalColor = { Day = Color3.fromHex("F2B53A"), Night = Color3.fromHex("5CE1E6") }, -- SolaraGold, LunaraCyan
	CubeHoldDistance = 4, -- studs in front of the holder a carried cube floats (M17)
	LaserHz = 10, -- beam traces per second (server)
	LaserRange = 300, -- studs a beam reaches, over all its portals
	LaserMaxPortals = 4, -- portals one beam can go through

	-- Developer product and game pass ids (PLAN.md 5.9). 0 until they are made on the Creator
	-- Dashboard; while an id is 0 nothing can be bought and that pass reads as not owned.
	-- Made on the Creator Dashboard 2 Dec 2026, Managed pricing off (fixed prices as in PLAN.md 5.9).
	Products = { SkipLevel = 3738325274, Hint = 3738325429, AdSpin = 3738325558, -- AdSpin: granted by a rewarded video ad (M31), R$5 if bought
		-- M51: the Dawn Gem packs (Shared.GemPacks). They replace the GunCrate, VIP30 and Rent
		-- products and the 22 per-skin passes: skins, crate pulls, rentals and VIP cost gems.
		Pack80 = 3738325696, Pack400 = 3738325775, Pack800 = 3738325824, Pack1700 = 3738325881, Pack4500 = 3738325947 },
	Passes = { FlashPack = 2104583000, OutlineTints = 2108752351, Trails = 2104462989, LanternSkins = 2108668360 }, -- stay Robux passes (M51)
	-- M51: Dawn Gems, bought with Robux (3 a Robux), spent on the server (Shared.gemPrice).
	CrateGems = 160, -- one Portal Crate pull
	Crate10Gems = 1440, -- ten pulls for the price of nine
	-- M31: Sparks (earned only, never sold), the Spark Crate, the login track and the wheel.
	DailySparks = 40,
	SparkCrateCost = 120, -- 3 days of logins
	LevelSparks = 30,
	ShardSparks = 60,
	PlaySparksCap = 600, -- levels plus shards a day: 5 Spark Crates
	AdSpinsPerDay = 5,
	InviteSpinsPerDay = 5,
	StreakDays = 21,
	-- M34: VIP, 30 days (M51: for 600 gems); buying again adds 30 days.
	VipGems = 600,
	VipDays = 30,
	-- M35: one-day rentals of Legendary and Mythic gun skins, for gems (M51) or Sparks.
	Rent = { Legendary = { gems = 75, sparks = 150 }, Mythic = { gems = 150, sparks = 400 } },
	RentSeconds = 86400,

	-- One lighting preset per world (PLAN.md 3.6). ClockTime and the sky change at once;
	-- everything else is tweened over LightingTween seconds.
	Lighting = {
		Day = {
			ClockTime = 14.5,
			Lighting = { Brightness = 2.5, OutdoorAmbient = Color3.fromHex("B8A070") },
			Atmosphere = {
				Density = 0.30,
				Haze = 1.0,
				Glare = 0.3,
				Color = Color3.fromHex("FFE2A8"),
				Decay = Color3.fromHex("F2B53A"),
			},
			Bloom = { Intensity = 0.6, Size = 24, Threshold = 1.2 },
			ColorCorrection = { Saturation = 0.15, Contrast = 0.05, TintColor = Color3.fromHex("FFF4E0") },
		},
		Night = {
			ClockTime = 0,
			-- M25 moonlit night (owner: "the dark world also looks bad"; was 1.2, #3A3A8C, violet haze)
			Lighting = { Brightness = 2, OutdoorAmbient = Color3.fromHex("6A74A0") },
			Atmosphere = {
				Density = 0.30,
				Haze = 1.0,
				Glare = 0,
				Color = Color3.fromHex("6B78A8"),
				Decay = Color3.fromHex("3A4670"),
			},
			Bloom = { Intensity = 0.7, Size = 24, Threshold = 1.1 },
			ColorCorrection = { Saturation = -0.05, Contrast = 0.08, TintColor = Color3.fromHex("D0DCFF") },
		},
	},
}

-- "Day" -> "Night", "Night" -> "Day"
function Shared.other(world: string): string
	return if world == "Day" then "Night" else "Day"
end

-- Which world an instance belongs to: "Day", "Night" or "Both".
-- A part's own tag counts first, then its parents' tags, up to Workspace.Levels.
function Shared.partWorld(inst: Instance): string
	local levels = workspace:FindFirstChild("Levels")
	local current: Instance? = inst
	while current and current ~= levels and current ~= workspace do
		local day = CollectionService:HasTag(current, "DayOnly")
		local night = CollectionService:HasTag(current, "NightOnly")
		if day and night then
			warn("[World] part " .. current:GetFullName() .. " has both tags")
			return "Day"
		elseif day then
			return "Day"
		elseif night then
			return "Night"
		end
		current = current.Parent
	end
	return "Both"
end

-- Does this instance exist for a player in the given world?
function Shared.visibleIn(inst: Instance, world: string): boolean
	local partWorld = Shared.partWorld(inst)
	return partWorld == "Both" or partWorld == world
end

-- Was this part solid when the level was built? The client hides parts by switching
-- CanCollide off, so it must remember the built value first.
local builtSolid: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any

function Shared.rememberPart(part: BasePart)
	if builtSolid[part] == nil then
		builtSolid[part] = part.CanCollide
	end
end

function Shared.isSolid(part: BasePart): boolean
	local remembered = builtSolid[part]
	if remembered == nil then
		return part.CanCollide
	end
	return remembered
end

-- Would a character whose HumanoidRootPart is at rootCFrame be inside a solid part of `world`?
-- Only parts inside Workspace.Levels count. Hidden parts are still found because hiding
-- leaves CanQuery alone (PLAN.md 2.1).
function Shared.wouldBlock(rootCFrame: CFrame, world: string): boolean
	local levels = workspace:FindFirstChild("Levels")
	if not levels then
		return false
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { levels }
	for _, part in workspace:GetPartBoundsInBox(rootCFrame, Shared.C.BlockBoxSize, params) do
		if Shared.isSolid(part) and Shared.visibleIn(part, world) then
			return true
		end
	end
	return false
end

-- Where a portal goes on a face (PLAN.md 2.14). `face` is the centre of the face with its
-- LookVector the outward normal; `faceSize` is its (width, height). The portal keeps the face's
-- orientation and its centre is moved along the face until the whole portal fits.
-- nil when the face is smaller than the portal.
function Shared.portalSpot(face: CFrame, faceSize: Vector2, hit: Vector3): CFrame?
	local size = Shared.C.PortalSize
	if faceSize.X < size.X or faceSize.Y < size.Y then
		return nil
	end
	local p = face:PointToObjectSpace(hit)
	local x = math.clamp(p.X, -(faceSize.X - size.X) / 2, (faceSize.X - size.X) / 2)
	local y = math.clamp(p.Y, -(faceSize.Y - size.Y) / 2, (faceSize.Y - size.Y) / 2)
	return face * CFrame.new(x, y, 0)
end

-- A point and a direction going into the front of `entry`, as they come out of the front of
-- `exit`: turned half round about the portal's up axis (left and right swap, in becomes out).
local HALF_TURN = CFrame.Angles(0, math.pi, 0)
function Shared.throughPortal(entry: CFrame, exit: CFrame, pos: Vector3, dir: Vector3): (Vector3, Vector3)
	local map = exit * HALF_TURN * entry:Inverse()
	return map * pos, map:VectorToWorldSpace(dir)
end

-- The auto-flip phase at server time t (PLAN.md 2.9): Day, then Night, FlipInterval each.
function Shared.flipPhase(t: number): string
	return if math.floor(t / Shared.C.FlipInterval) % 2 == 0 then "Day" else "Night"
end

-- Seconds until the next auto-flip. Exactly on a flip it is a whole interval.
function Shared.secondsToFlip(t: number): number
	return Shared.C.FlipInterval - t % Shared.C.FlipInterval
end

-- Milliseconds as "m:ss.hh" (minutes are not capped at 59).
function Shared.formatTime(ms: number): string
	ms = math.floor(ms)
	return string.format("%d:%02d.%02d", ms // 60000, ms % 60000 // 1000, ms % 1000 // 10)
end

-- M43: the new rating after a race (score 1 won, 0 lost), Elo, never under PvpMinRating.
function Shared.elo(rating: number, rival: number, score: number): number
	local expected = 1 / (1 + 10 ^ ((rival - rating) / 400))
	return math.max(Shared.C.PvpMinRating, math.floor(rating + Shared.C.PvpK * (score - expected) + 0.5))
end

-- M43: a race level from r in [0, 1): Levels 2 to 10 (owner's pick; 7 until M54).
function Shared.raceLevel(r: number): number
	return math.clamp(2 + math.floor(r * 9), 2, 10)
end

-- M54 mirrors: a beam going `d` off a mirror whose front faces `n` (unit vectors).
-- reflect((1,0,0), (-1,0,-1).Unit) -> (0,0,-1).
function Shared.reflect(d: Vector3, n: Vector3): Vector3
	return d - 2 * d:Dot(n) * n
end

-- M54 ember plates: is a plate pressed, with a body on it now or the last body seen on it at
-- `lastBody` (nil: never)? HoldTime 6, last seen at 10 -> pressed at 15.9, not at 16.1.
function Shared.emberPressed(body: boolean, lastBody: number?, hold: number, now: number): boolean
	return body or (hold > 0 and lastBody ~= nil and now - lastBody < hold)
end

-- M43: progress shown on the race bars; only the exit makes it 1.
function Shared.raceProgress(steps: number, total: number): number
	return if total <= 0 then 0 else math.min(steps, total) / (total + 1)
end

-- M43: the result screen's title.
function Shared.raceResultText(outcome: string, reason: string): string
	if outcome == "Won" then
		return if reason == "Left" then "Your rival left. You win!" else "You win!"
	elseif outcome == "Lost" then
		return if reason == "Left" then "You left the race" else "Your rival finished first"
	elseif outcome == "NoWinner" then
		return "Time's up. No winner"
	end
	return "Your rival did not arrive. No rating change"
end

-- The game passes in Shop order (PLAN.md 5.9, design/monetization.md section 2).
Shared.Passes = {
	{ key = "FlashPack", name = "Flash Pack", price = 99, info = "3 new switch flashes. Looks only." },
	{ key = "OutlineTints", name = "Outline Tints", price = 50, info = "4 colours inside your outline. Looks only." },
	{ key = "Trails", name = "Trails", price = 79, info = "4 trails behind you. Looks only." },
	{ key = "LanternSkins", name = "Lantern Skins", price = 129, info = "3 lantern looks. Looks only." },
}

-- Every cosmetic by slot, the free one first (design/art-audio.md section 10). An item has
-- `pass` (unlocked by that game pass) or `shards` (unlocked by that many Star Shards) or
-- neither (free). `color` is an outline tint; `colors` a trail's start and end colour.
Shared.Slots = { "Flash", "Outline", "Trail", "Lantern", "Gun", "Shot" }
Shared.Cosmetics = {
	Flash = {
		{ id = "Default" },
		{ id = "FlashStarburst", shards = 4 },
		{ id = "FlashPetals", pass = "FlashPack" },
		{ id = "FlashStardust", pass = "FlashPack" },
		{ id = "FlashRipple", pass = "FlashPack" },
	},
	Outline = {
		{ id = "Default" },
		{ id = "OutlineRose", shards = 2, color = Color3.fromHex("FF8FB8") },
		{ id = "OutlineMint", pass = "OutlineTints", color = Color3.fromHex("8FF0C0") },
		{ id = "OutlineLilac", pass = "OutlineTints", color = Color3.fromHex("C9A8FF") },
		{ id = "OutlineCoral", pass = "OutlineTints", color = Color3.fromHex("FF9C7A") },
		{ id = "OutlineSnow", pass = "OutlineTints", color = Color3.fromHex("E8F0FF") },
	},
	Trail = {
		{ id = "None" },
		{ id = "TrailSunribbon", pass = "Trails", colors = { Color3.fromHex("F2B53A"), Color3.fromHex("E07A2E") } },
		{ id = "TrailMoondust", pass = "Trails", colors = { Color3.fromHex("5CE1E6"), Color3.fromHex("6C4AB6") } },
		{ id = "TrailPetals", pass = "Trails", colors = { Color3.fromHex("F2B53A"), Color3.fromHex("FFF4D6") } },
		{ id = "TrailStarlight", pass = "Trails", colors = { Color3.fromHex("E8F0FF"), Color3.fromHex("5CE1E6") } },
	},
	Lantern = {
		{ id = "Default" },
		{ id = "LanternMoonglass", shards = 5 },
		{ id = "LanternPaper", pass = "LanternSkins" },
		{ id = "LanternSunflower", pass = "LanternSkins" },
		{ id = "LanternClockwork", pass = "LanternSkins" },
	},
	-- M30: free colours (`body`), then the crate skins (`rarity`; owned from a crate, Dust or
	-- the pass of the same id). `accent` parts turn Neon; `fx` is a particle on the barrel;
	-- `prism` cycles the accent through the rainbow.
	Gun = {
		{ id = "Default" },
		{ id = "GunCrimson", name = "Crimson", body = Color3.fromHex("C8323C") },
		{ id = "GunJade", name = "Jade", body = Color3.fromHex("2FA36B") },
		{ id = "GunCobalt", name = "Cobalt", body = Color3.fromHex("2F5BD3") },
		{ id = "GunAmber", name = "Amber", body = Color3.fromHex("E8A33A") },
		{ id = "GunOnyx", name = "Onyx", body = Color3.fromHex("26262E") },
		{ id = "GunArctic", name = "Arctic", rarity = "Rare", body = Color3.fromHex("DDEFFF"), accent = Color3.fromHex("7FD4FF") },
		{ id = "GunToxic", name = "Toxic", rarity = "Rare", body = Color3.fromHex("1E2420"), accent = Color3.fromHex("7CFF4F") },
		{ id = "GunSunset", name = "Sunset", rarity = "Rare", body = Color3.fromHex("FF8A5C"), accent = Color3.fromHex("FFD35C") },
		{ id = "GunSakura", name = "Sakura", rarity = "Epic", body = Color3.fromHex("FFC4DA"), accent = Color3.fromHex("FF6FA8"),
			fx = { colors = { Color3.fromHex("FFB3CF"), Color3.fromHex("FFFFFF") }, rate = 6, speed = 0.6, up = -1, size = 0.18, life = 1.6 } },
		{ id = "GunEmber", name = "Ember", rarity = "Epic", body = Color3.fromHex("241A18"), accent = Color3.fromHex("FF6A1F"),
			fx = { colors = { Color3.fromHex("FFB04A"), Color3.fromHex("FF3A1F") }, rate = 14, speed = 0.8, up = 3, size = 0.12, life = 0.8 } },
		{ id = "GunFrost", name = "Frost", rarity = "Epic", body = Color3.fromHex("BFE6FF"), accent = Color3.fromHex("E8FBFF"),
			fx = { colors = { Color3.fromHex("FFFFFF"), Color3.fromHex("9FDFFF") }, rate = 8, speed = 0.4, up = -0.6, size = 0.1, life = 1.4 } },
		{ id = "GunGalaxy", name = "Galaxy", rarity = "Legendary", body = Color3.fromHex("0B1E3A"), accent = Color3.fromHex("5CE1E6"),
			fx = { colors = { Color3.fromHex("FFFFFF"), Color3.fromHex("5CE1E6") }, rate = 10, speed = 0.3, up = 0, size = 0.14, life = 1.2 } },
		{ id = "GunMolten", name = "Molten Gold", rarity = "Legendary", body = Color3.fromHex("FFC94A"), accent = Color3.fromHex("FF8A1F"),
			fx = { colors = { Color3.fromHex("FFF2B0"), Color3.fromHex("FFB020") }, rate = 12, speed = 0.5, up = 1, size = 0.1, life = 0.9 } },
		{ id = "GunPrism", name = "Prism", rarity = "Mythic", body = Color3.fromHex("F4F4FF"), accent = Color3.fromHex("FF4FD8"), prism = true,
			fx = { colors = { Color3.fromHex("FF6B6B"), Color3.fromHex("6BC1FF") }, rate = 12, speed = 0.5, up = 0.5, size = 0.12, life = 1 } },
		-- M30b: tactical, tiger, galaxy, fade and neon-tech styles (original names). Kept after the
		-- first nine so rollCrate's order inside each tier only grows at the end.
		{ id = "GunCarbon", name = "Carbon", rarity = "Rare", body = Color3.fromHex("2B2B30"), bodyMaterial = Enum.Material.DiamondPlate, accent = Color3.fromHex("E63946") },
		{ id = "GunTiger", name = "Tiger", rarity = "Rare", body = Color3.fromHex("FF8C1A"), accent = Color3.fromHex("1A1A1A"), accentMaterial = Enum.Material.Metal },
		{ id = "GunUrban", name = "Urban", rarity = "Rare", body = Color3.fromHex("8A9099"), bodyMaterial = Enum.Material.CorrodedMetal, accent = Color3.fromHex("F2F2F2"), accentMaterial = Enum.Material.Metal },
		{ id = "GunMint", name = "Mint", rarity = "Rare", body = Color3.fromHex("9EF0D0"), accent = Color3.fromHex("2E7D6B"), accentMaterial = Enum.Material.Metal },
		{ id = "GunNeon", name = "Neo Tokyo", rarity = "Epic", body = Color3.fromHex("101418"), accent = Color3.fromHex("FF2EA6"),
			fx = { colors = { Color3.fromHex("FF2EA6"), Color3.fromHex("2EF2FF") }, rate = 10, speed = 1.2, up = 0, size = 0.1, life = 0.5 } },
		{ id = "GunTempered", name = "Tempered", rarity = "Epic", body = Color3.fromHex("3B5BA9"), bodyMaterial = Enum.Material.Foil, accent = Color3.fromHex("D9A441"), accentMaterial = Enum.Material.Metal },
		{ id = "GunVenom", name = "Venom", rarity = "Epic", body = Color3.fromHex("0F2A12"), accent = Color3.fromHex("A8FF3E"),
			fx = { colors = { Color3.fromHex("A8FF3E"), Color3.fromHex("3EFF8B") }, rate = 8, speed = 0.2, up = -4, size = 0.12, life = 0.9 } },
		{ id = "GunCircuit", name = "Circuit", rarity = "Epic", body = Color3.fromHex("0E1A1F"), accent = Color3.fromHex("33F0FF"),
			cycle = { Color3.fromHex("33F0FF"), Color3.fromHex("1B6CFF") }, cycleOn = "accent" },
		{ id = "GunWyrmfire", name = "Wyrmfire", rarity = "Legendary", body = Color3.fromHex("7A1E0E"), accent = Color3.fromHex("FFB000"),
			fx = { colors = { Color3.fromHex("FFD24A"), Color3.fromHex("FF3A0A") }, rate = 24, speed = 1, up = 4, size = 0.22, life = 0.7 } },
		{ id = "GunSunfade", name = "Sunfade", rarity = "Legendary", body = Color3.fromHex("FF7AC8"), accent = Color3.fromHex("FFE066"),
			cycle = { Color3.fromHex("FF7AC8"), Color3.fromHex("FF9F43"), Color3.fromHex("FFD166") }, cycleOn = "body" },
		{ id = "GunRonin", name = "Ronin", rarity = "Legendary", body = Color3.fromHex("EDE6DA"), bodyMaterial = Enum.Material.Marble, accent = Color3.fromHex("C1121F"),
			fx = { colors = { Color3.fromHex("FF4D5E"), Color3.fromHex("FFFFFF") }, rate = 6, speed = 0.5, up = -1, size = 0.16, life = 1.4 } },
		{ id = "GunVoid", name = "Void", rarity = "Mythic", body = Color3.fromHex("05070A"), bodyMaterial = Enum.Material.ForceField, accent = Color3.fromHex("FF2E4D"),
			cycle = { Color3.fromHex("FF2E4D"), Color3.fromHex("5CE1E6") }, cycleOn = "accent",
			fx = { colors = { Color3.fromHex("FF6B6B"), Color3.fromHex("330008") }, rate = 16, speed = 0.3, up = 0, size = 0.15, life = 1.2 } },
		{ id = "GunCrown", name = "Crown", rarity = "Mythic", body = Color3.fromHex("F7F2E6"), bodyMaterial = Enum.Material.Marble, accent = Color3.fromHex("FFD24A"),
			fx = { colors = { Color3.fromHex("FFF6C2"), Color3.fromHex("FFC21A") }, rate = 18, speed = 0.6, up = 0.6, size = 0.14, life = 1.1 } },
		-- M31: earned skins. `source` keeps them out of the Robux Portal Crate: "spark" (the Spark
		-- Crate), "login" (login day 21), "wheel" (the wheel jackpot).
		{ id = "GunAurora", name = "Aurora", rarity = "Legendary", source = "spark", body = Color3.fromHex("0E2A2A"), accent = Color3.fromHex("3EFFB0"),
			cycle = { Color3.fromHex("3EFFB0"), Color3.fromHex("5CE1E6"), Color3.fromHex("FF7AC8") }, cycleOn = "accent",
			fx = { colors = { Color3.fromHex("3EFFB0"), Color3.fromHex("5CE1E6") }, rate = 10, speed = 0.3, up = 1.5, size = 0.12, life = 1.3 } },
		{ id = "GunObsidian", name = "Obsidian", rarity = "Legendary", source = "spark", body = Color3.fromHex("121212"), bodyMaterial = Enum.Material.Glass, accent = Color3.fromHex("FF7A1A"),
			fx = { colors = { Color3.fromHex("FFB04A"), Color3.fromHex("FF4A1A") }, rate = 12, speed = 0.5, up = 2.5, size = 0.1, life = 0.9 } },
		{ id = "GunStarforged", name = "Starforged", rarity = "Mythic", source = "spark", body = Color3.fromHex("0A1630"), bodyMaterial = Enum.Material.Foil, accent = Color3.fromHex("FFD24A"),
			cycle = { Color3.fromHex("FFD24A"), Color3.fromHex("FFFFFF"), Color3.fromHex("5CE1E6") }, cycleOn = "accent",
			fx = { colors = { Color3.fromHex("FFFFFF"), Color3.fromHex("FFD24A") }, rate = 20, speed = 0.4, up = 0, size = 0.13, life = 1.4 } },
		{ id = "GunSolarFlare", name = "Solar Flare", rarity = "Mythic", source = "spark", body = Color3.fromHex("FFB020"), accent = Color3.fromHex("FFF2B0"),
			cycle = { Color3.fromHex("FFB020"), Color3.fromHex("FF5A1F"), Color3.fromHex("FFE066") }, cycleOn = "body",
			fx = { colors = { Color3.fromHex("FFF2B0"), Color3.fromHex("FF5A1F") }, rate = 26, speed = 1.2, up = 3, size = 0.18, life = 0.8 } },
		{ id = "GunDawnbreaker", name = "Dawnbreaker", rarity = "Legendary", source = "login", body = Color3.fromHex("FFF4DE"), bodyMaterial = Enum.Material.Marble, accent = Color3.fromHex("F2B53A"),
			cycle = { Color3.fromHex("F2B53A"), Color3.fromHex("5CE1E6") }, cycleOn = "accent",
			fx = { colors = { Color3.fromHex("FFF4D6"), Color3.fromHex("F2B53A") }, rate = 12, speed = 0.4, up = 1, size = 0.12, life = 1.2 } },
		-- M46: the Hall of Fame reward (Shared.HallOfFame skin); never sold, crated, crafted or rented.
		{ id = "GunSoundcheck", name = "Soundcheck", rarity = "Legendary", source = "hof", body = Color3.fromHex("F2A7BF"), bodyMaterial = Enum.Material.SmoothPlastic, accent = Color3.fromHex("FF7FA8"),
			cycle = { Color3.fromHex("FF7FA8"), Color3.fromHex("FFE1EA") }, cycleOn = "accent",
			fx = { colors = { Color3.fromHex("FF9CBC"), Color3.fromHex("FFE1EA") }, rate = 12, speed = 0.4, up = 1, size = 0.12, life = 1.2 },
			shot = "SigStageLight",
			paint = { Barrel = { color = Color3.fromHex("111216"), material = Enum.Material.Glass }, Core = { color = Color3.fromHex("FF9CBC"), material = Enum.Material.Neon } },
			bits = {
				{ on = "Body", off = Vector3.new(0.375, 0.02, -0.3), size = Vector3.new(0.02, 0.035, 0), grow = Vector3.new(0, 0, 0.6), color = Color3.fromHex("FFFFFF"), material = Enum.Material.SmoothPlastic, mirror = true },
				{ on = "Body", off = Vector3.new(0.375, 0.09, -0.3), size = Vector3.new(0.02, 0.035, 0), grow = Vector3.new(0, 0, 0.6), color = Color3.fromHex("FFFFFF"), material = Enum.Material.SmoothPlastic, mirror = true },
				{ on = "Barrel", off = Vector3.new(0.06, -0.42, 0.5), size = Vector3.new(0.02, 0.3, 0.02), grow = Vector3.new(0, 0, 0), color = Color3.fromHex("15171C"), material = Enum.Material.SmoothPlastic },
				{ on = "Barrel", off = Vector3.new(0.06, -0.64, 0.5), size = Vector3.new(0.14, 0.14, 0.14), grow = Vector3.new(0, 0, 0), color = Color3.fromHex("FFD23F"), material = Enum.Material.SmoothPlastic },
				{ on = "Barrel", off = Vector3.new(-0.06, -0.495, 0.36), size = Vector3.new(0.02, 0.45, 0.02), grow = Vector3.new(0, 0, 0), color = Color3.fromHex("15171C"), material = Enum.Material.SmoothPlastic },
				{ on = "Barrel", off = Vector3.new(-0.06, -0.79, 0.36), size = Vector3.new(0.14, 0.14, 0.14), grow = Vector3.new(0, 0, 0), color = Color3.fromHex("3E8BFF"), material = Enum.Material.SmoothPlastic },
			} },
		{ id = "GunEclipse", name = "Eclipse", rarity = "Mythic", source = "wheel", body = Color3.fromHex("030303"), bodyMaterial = Enum.Material.ForceField, accent = Color3.fromHex("FFC21A"),
			cycle = { Color3.fromHex("FFC21A"), Color3.fromHex("FF2E4D"), Color3.fromHex("FFFFFF") }, cycleOn = "accent",
			fx = { colors = { Color3.fromHex("FFE9A8"), Color3.fromHex("FF2E4D") }, rate = 30, speed = 0.7, up = 0, size = 0.16, life = 1.3 } },
	},
	-- M31: firing effects. The bolt's core keeps the world colour; these restyle its trail, size
	-- and sparkles (Shared.drawBolt). `cycle` blends the trail through its colours.
	Shot = {
		{ id = "Default" },
		{ id = "ShotEmber", name = "Ember", rarity = "Rare", source = "spark", trail = { Color3.fromHex("FFB04A"), Color3.fromHex("FF3A1F") }, life = 0.2 },
		{ id = "ShotFrost", name = "Frost", rarity = "Rare", source = "spark", trail = { Color3.fromHex("E8FBFF"), Color3.fromHex("7FD4FF") }, life = 0.2 },
		{ id = "ShotToxic", name = "Toxic", rarity = "Rare", source = "spark", trail = { Color3.fromHex("A8FF3E"), Color3.fromHex("2E7D32") }, life = 0.2 },
		{ id = "ShotGilded", name = "Gilded", rarity = "Rare", source = "spark", trail = { Color3.fromHex("FFE066"), Color3.fromHex("C98A1A") }, life = 0.2 },
		{ id = "ShotComet", name = "Comet", rarity = "Epic", source = "spark", trail = { Color3.fromHex("FFFFFF"), Color3.fromHex("5CE1E6") }, life = 0.4, width = 0.4,
			sparkle = { colors = { Color3.fromHex("FFFFFF"), Color3.fromHex("BFF6FF") }, rate = 60, size = 0.15 } },
		{ id = "ShotSakura", name = "Sakura", rarity = "Epic", source = "spark", trail = { Color3.fromHex("FFC4DA"), Color3.fromHex("FF6FA8") }, life = 0.3, width = 0.3,
			sparkle = { colors = { Color3.fromHex("FFB3CF"), Color3.fromHex("FFFFFF") }, rate = 40, size = 0.2 } },
		{ id = "ShotNeon", name = "Neon", rarity = "Epic", source = "spark", trail = { Color3.fromHex("FF2EA6"), Color3.fromHex("2EF2FF") }, life = 0.3, width = 0.3 },
		{ id = "ShotDragon", name = "Dragonbreath", rarity = "Legendary", source = "spark", trail = { Color3.fromHex("FFD24A"), Color3.fromHex("FF3A0A") }, life = 0.35, width = 0.6, size = 0.5,
			sparkle = { colors = { Color3.fromHex("FFD24A"), Color3.fromHex("FF3A0A") }, rate = 120, size = 0.35 } },
		{ id = "ShotAurora", name = "Aurora", rarity = "Legendary", source = "spark", trail = { Color3.fromHex("3EFFB0"), Color3.fromHex("5CE1E6") }, life = 0.45, width = 0.45,
			cycle = { Color3.fromHex("3EFFB0"), Color3.fromHex("5CE1E6"), Color3.fromHex("FF7AC8") } },
		{ id = "ShotSupernova", name = "Supernova", rarity = "Mythic", source = "spark", trail = { Color3.fromHex("FFFFFF"), Color3.fromHex("FFB020") }, life = 0.5, width = 0.7, size = 0.6,
			sparkle = { colors = { Color3.fromHex("FFFFFF"), Color3.fromHex("FF5A1F") }, rate = 160, size = 0.4 } },
		{ id = "ShotEclipse", name = "Eclipse", rarity = "Mythic", source = "wheel", trail = { Color3.fromHex("FFC21A"), Color3.fromHex("050505") }, life = 0.55, width = 0.7, size = 0.55,
			sparkle = { colors = { Color3.fromHex("FFE9A8"), Color3.fromHex("FF2E4D") }, rate = 160, size = 0.35 },
			cycle = { Color3.fromHex("FFC21A"), Color3.fromHex("FF2E4D") } },
	},
}

-- M31b (owner, 24 Nov 2026: "be more creative for legendary and mythic finishes and gun firing
-- effects"): what each Legendary and Mythic item adds on top of its colours. Guns: `aura` (particles
-- off the whole body) and `glow` (a light on the barrel). Shots: `helix`, `wave`, `rings`, `arcs`
-- and `burst` (Shared.drawBolt). Merged into the items above. M32: a Mythic gun's `shot` is its own
-- signature shot (Shared.Signature), fired while it is worn.
local hex = Color3.fromHex
local EXTRAS: { [string]: { [string]: any } } = {
	-- Legendary guns
	GunGalaxy = { glow = { color = hex("5CE1E6") }, -- stars twinkle round the whole gun
		aura = { colors = { hex("FFFFFF"), hex("5CE1E6") }, rate = 8, speed = 0.05, up = 0, size = 0.09, life = 2, spin = 90 } },
	GunMolten = { glow = { color = hex("FFB020") }, -- molten drips fall off the body
		aura = { colors = { hex("FFE066"), hex("FF7A1A") }, rate = 6, speed = 0, up = -6, size = 0.07, life = 0.7 } },
	GunWyrmfire = { glow = { color = hex("FF5A1F"), brightness = 2.5 }, -- flames lick up the whole gun
		aura = { colors = { hex("FFD24A"), hex("FF2A0A") }, rate = 22, speed = 0.4, up = 5, size = 0.16, life = 0.45 } },
	GunSunfade = { glow = { color = hex("FF9F43") }, -- warm motes drift off like a sunset haze
		aura = { colors = { hex("FF7AC8"), hex("FFD166") }, rate = 7, speed = 0.15, up = 0.8, size = 0.12, life = 1.6, fade = 0.4 } },
	GunRonin = { glow = { color = hex("C1121F"), brightness = 1 }, -- red and white petals blow back
		aura = { colors = { hex("FF4D5E"), hex("FFFFFF") }, rate = 5, speed = 0.8, up = -1.5, size = 0.14, life = 1.8, spin = 200, emission = 0.2 } },
	GunAurora = { glow = { color = hex("3EFFB0") }, -- a slow curtain of green and pink light
		aura = { colors = { hex("3EFFB0"), hex("FF7AC8") }, rate = 9, speed = 0.1, up = 1.2, size = 0.15, life = 1.8, fade = 0.35 } },
	GunObsidian = { glow = { color = hex("FF7A1A"), brightness = 2 }, -- cracks spit embers
		aura = { colors = { hex("FFB04A"), hex("FF3A0A") }, rate = 10, speed = 2, up = -3, size = 0.05, life = 0.5, spread = 60 } },
	GunDawnbreaker = { glow = { color = hex("F2B53A"), brightness = 2 }, -- sunrise light, gold to sky
		aura = { colors = { hex("FFF4D6"), hex("5CE1E6") }, rate = 8, speed = 0.3, up = 2, size = 0.1, life = 1.2 } },
	GunSoundcheck = { glow = { color = hex("FF9CBC"), brightness = 2 }, -- M46: a soft pink stage light
		aura = { colors = { hex("FF9CBC"), hex("FFE1EA") }, rate = 6, speed = 0.3, up = 1.5, size = 0.1, life = 1.2 } },
	-- Mythic guns
	GunPrism = { shot = "SigRefraction", glow = { color = hex("FFFFFF"), brightness = 2 }, -- rainbow glints, spinning
		aura = { colors = { hex("FF6B6B"), hex("6BC1FF") }, rate = 14, speed = 0.3, up = 0, size = 0.1, life = 1, spin = 360 } },
	GunVoid = { shot = "SigEventHorizon", glow = { color = hex("FF2E4D"), brightness = 2 }, -- black smoke pours off it
		aura = { colors = { hex("0A0A0F"), hex("330008") }, rate = 14, speed = 0.2, up = 0.6, size = 0.3, life = 1.4, emission = 0, fade = 0.3, spin = 40 } },
	GunCrown = { shot = "SigRoyalDecree", glow = { color = hex("FFC21A"), brightness = 2.5 }, -- a halo of gold flecks
		aura = { colors = { hex("FFF6C2"), hex("FFC21A") }, rate = 16, speed = 0.6, up = 0.3, size = 0.08, life = 1.2, spin = 180 } },
	GunStarforged = { shot = "SigStarfall", glow = { color = hex("FFD24A"), brightness = 2.5 }, -- forge sparks and star dust
		aura = { colors = { hex("FFFFFF"), hex("FFD24A") }, rate = 18, speed = 1.2, up = -2, size = 0.06, life = 0.8, spin = 300 } },
	GunSolarFlare = { shot = "SigCoronalMass", glow = { color = hex("FF5A1F"), brightness = 3, range = 8 }, -- flares burst off the shell
		aura = { colors = { hex("FFF2B0"), hex("FF5A1F") }, rate = 20, speed = 3, up = 2, size = 0.18, life = 0.35, spread = 90 } },
	GunEclipse = { shot = "SigTotality", glow = { color = hex("FFC21A"), brightness = 3, range = 8 }, -- a corona round a black gun
		aura = { colors = { hex("FFE9A8"), hex("FF2E4D") }, rate = 20, speed = 1.5, up = 0, size = 0.12, life = 0.6, spin = 120 } },
	-- Legendary shots
	ShotDragon = { helix = { colors = { hex("FFD24A"), hex("FF3A0A") }, radius = 0.7, twist = 0.9 }, -- twin fire strands
		burst = { color = hex("FF7A1A"), size = 3 } },
	ShotAurora = { wave = 1.6, helix = { colors = { hex("3EFFB0"), hex("FF7AC8") }, radius = 0.45, twist = 0.5 } }, -- a weaving ribbon of light
	-- Mythic shots
	ShotSupernova = { rings = { color = hex("FFE066"), size = 2.6, every = 7 }, burst = { color = hex("FFFFFF"), size = 5 } }, -- shock rings, then a nova
	ShotEclipse = { arcs = { colors = { hex("FFC21A"), hex("FF2E4D"), hex("FFFFFF") }, flickers = 4 }, -- lightning to the target
		helix = { colors = { hex("FFC21A"), hex("050505") }, radius = 0.6, twist = 1.2 }, burst = { color = hex("FFC21A"), size = 4 } },
}
for _, slot in { "Gun", "Shot" } do
	for _, item in Shared.Cosmetics[slot] do
		for key, value in EXTRAS[item.id] or {} do
			item[key] = value
		end
	end
end

-- M32: the Mythic guns' own models, built from parts (no uploads), drawn side-on in the mockup's
-- units (design/cosmetics/mockup-src/skins.py): 80 to a stud, x forward, y down. `grip` is where
-- the hand holds it (the Handle), `muzzle` where shots start. A row: shape ("Block", "Cylinder"
-- along the gun, "Disc" across it, "Ball", "Wedge"), centre x, y, length, height, thickness,
-- colour, material, opts { rot (degrees; X tilts the nose up), off (sideways), transparency,
-- reflect, anim = { pivot = { x, y }, spin (degrees a second), bob (studs), phase } }.
local V = Vector3.new
local GOLD, GOLD_HI, WHITE, RED = hex("FFC21A"), hex("FFD24A"), hex("FFFFFF"), hex("FF2E4D")
local METAL, NEON, SMOOTH, GLASS = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass
-- `n` segments round (cx, cy): "side" is a circle seen side-on, "front" one facing forward.
local function ring(rows: { any }, cx: number, cy: number, r: number, n: number, colour: Color3, material: Enum.Material, plane: string, anim: { [string]: any }?)
	for k = 1, n do
		local a = (k - 1) * 2 * math.pi / n
		local len = 2 * math.pi * r / n
		if plane == "side" then
			table.insert(rows, { "Block", cx + r * math.cos(a), cy - r * math.sin(a), len, 3, 3, colour, material, { rot = V(math.deg(a) + 90, 0, 0), anim = anim } })
		else
			table.insert(rows, { "Block", cx, cy - r * math.sin(a), 3, len, 3, colour, material, { off = r * math.cos(a), rot = V(0, 0, math.deg(a)), anim = anim } })
		end
	end
	return rows
end
local function crownRows(): { any }
	local float = { pivot = { 85, -6 }, spin = V(0, 60, 0), bob = V(0, 0.06, 0) }
	local rows = {
		{ "Block", 185, 57, 298, 46, 22, hex("0B0A08"), SMOOTH, }, -- slide
		{ "Block", 189, 31, 258, 6, 16, GOLD, METAL }, -- top rail
		{ "Block", 205, 51, 170, 12, 23, hex("C9973A"), Enum.Material.Foil }, -- gold inlay
		{ "Block", 189, 79, 290, 2, 23, GOLD_HI, NEON }, -- glowing seam
		{ "Block", 201, 90, 230, 20, 20, GOLD, METAL }, -- frame
		{ "Block", 312, 23, 12, 10, 6, GOLD, METAL }, -- front sight
		{ "Block", 57, 23, 16, 10, 12, GOLD, METAL }, -- rear sight
		{ "Block", 36, 47, 14, 20, 10, hex("0B0A08"), SMOOTH, { rot = V(-15, 0, 0) } }, -- hammer
		{ "Block", 101, 150, 64, 100, 26, hex("16120D"), SMOOTH, { rot = V(-11, 0, 0) } }, -- grip
		{ "Block", 103, 150, 44, 74, 27, hex("2A1F12"), Enum.Material.Foil, { rot = V(-11, 0, 0) } }, -- grip panel
		{ "Disc", 106, 148, 0, 30, 28.5, GOLD, METAL }, -- medallion
		{ "Disc", 106, 148, 0, 12, 29.5, RED, NEON }, -- its ruby
		{ "Block", 176, 134, 52, 7, 12, GOLD, METAL }, -- trigger guard
		{ "Block", 201, 116, 8, 36, 12, GOLD, METAL, { rot = V(10, 0, 0) } },
		{ "Block", 174, 115, 6, 22, 6, hex("0B0A08"), SMOOTH, { rot = V(15, 0, 0) } }, -- trigger
		{ "Cylinder", 335, 62, 4, 16, 0, hex("050403"), SMOOTH }, -- bore
		{ "Ball", 342, 62, 0, 10, 0, GOLD_HI, NEON, { transparency = 0.35 } }, -- muzzle glow
		{ "Disc", 85, 2, 0, 46, 9, GOLD_HI, METAL, { rot = V(0, 0, 90), anim = float } }, -- the floating crown's band
	}
	for k = 0, 4 do -- its five points
		local a = k * 2 * math.pi / 5
		table.insert(rows, { "Block", 85 + 20 * math.cos(a), -8, 9, 9, 4, GOLD_HI, METAL, { off = 20 * math.sin(a), rot = V(45, math.deg(a), 0), anim = float } })
	end
	for k, gem in { RED, hex("5CE1E6"), RED } do
		local a = k * 2 * math.pi / 3
		table.insert(rows, { "Ball", 85 + 23 * math.cos(a), 2, 0, 6, 0, gem, NEON, { off = 23 * math.sin(a), anim = float } })
	end
	return rows
end
local function starRows(): { any }
	local navy = hex("1D3A7A")
	local rows = {
		{ "Ball", 22, 100, 0, 30, 0, hex("4B8BFF"), NEON }, -- star-sapphire pommel
		{ "Cylinder", 41, 100, 10, 20, 0, GOLD, METAL },
		{ "Cylinder", 87, 100, 82, 28, 0, hex("0F2248"), SMOOTH, { reflect = 0.15 } }, -- handle
		{ "Cylinder", 64, 100, 5, 31, 0, GOLD, METAL },
		{ "Cylinder", 97, 100, 3, 31, 0, GOLD, METAL },
		{ "Cylinder", 124, 100, 7, 31, 0, GOLD, METAL },
		{ "Ball", 82, 100, 0, 7, 0, hex("8FD0FF"), NEON, { off = 13 } },
		{ "Ball", 82, 100, 0, 7, 0, hex("8FD0FF"), NEON, { off = -13 } },
		{ "Cylinder", 180, 100, 104, 17, 0, navy, SMOOTH, { reflect = 0.1 } }, -- shaft
		{ "Cylinder", 280, 100, 96, 12, 0, navy, SMOOTH, { reflect = 0.1 } },
	}
	for x = 140, 308, 24 do -- the gold spiral, as bands
		table.insert(rows, { "Cylinder", x, 100, 2.5, if x < 232 then 19 else 14, 0, GOLD_HI, METAL })
	end
	for _, prong in { { 93, 0, 20, 0 }, { 107, 0, -20, 0 }, { 100, 7, 0, -20 }, { 100, -7, 0, 20 } } do -- the claws
		table.insert(rows, { "Block", 327, prong[1], 18, 4, 4, GOLD, METAL, { off = prong[2], rot = V(prong[3], prong[4], 0) } })
	end
	local star = { pivot = { 358, 100 }, spin = V(0, 120, 0) }
	for _, size in { { 34, 5, 5 }, { 5, 34, 5 }, { 5, 5, 34 } } do -- a turning star ahead of the tip
		table.insert(rows, { "Block", 358, 100, size[1], size[2], size[3], WHITE, NEON, { anim = star } })
	end
	table.insert(rows, { "Block", 358, 100, 18, 4, 4, GOLD_HI, NEON, { rot = V(45, 0, 0), anim = star } })
	table.insert(rows, { "Block", 358, 100, 18, 4, 4, GOLD_HI, NEON, { rot = V(-45, 0, 0), anim = star } })
	local orbit = { pivot = { 358, 100 }, spin = V(0, -240, 0) }
	for k, colour in { GOLD_HI, WHITE, hex("8FD0FF"), WHITE } do -- tiny stars round it
		local a = k * math.pi / 2
		table.insert(rows, { "Ball", 358 + 28 * math.cos(a), 100, 0, 5, 0, colour, NEON, { off = 28 * math.sin(a), anim = orbit } })
	end
	return rows
end
local function prismRows(): { any }
	local crystal = hex("E8F6FF")
	local float = { pivot = { 168, 82 }, spin = V(0, 90, 0), bob = V(0, 0.05, 0) }
	local rows = {
		{ "Block", 175, 46, 270, 8, 10, hex("C9D3E0"), METAL }, -- silver spine
		{ "Block", 92, 80, 128, 46, 46, crystal, GLASS, { rot = V(0, 0, 45), transparency = 0.35 } }, -- rear crystal
		{ "Block", 92, 80, 100, 10, 10, hex("FF9AB5"), NEON, { rot = V(0, 0, 45), transparency = 0.4 } },
		{ "Block", 260, 79, 156, 30, 30, crystal, GLASS, { rot = V(0, 0, 45), transparency = 0.35 } }, -- front crystal
		{ "Block", 338, 79, 14, 14, 14, hex("F3FBFF"), GLASS, { rot = V(45, 45, 0), transparency = 0.2 } }, -- tip
		{ "Block", 88, 152, 50, 84, 30, crystal, GLASS, { rot = V(-8, 0, 0), transparency = 0.3 } }, -- grip
		{ "Block", 88, 150, 34, 64, 12, hex("9DFFCF"), NEON, { rot = V(-8, 0, 0), transparency = 0.55 } },
		{ "Block", 150, 79, 20, 2.4, 2.4, WHITE, NEON }, -- the white beam into the prism
		{ "Wedge", 178, 82, 20, 40, 14, WHITE, GLASS, { transparency = 0.1, anim = float } }, -- the floating prism
		{ "Wedge", 158, 82, 20, 40, 14, WHITE, GLASS, { rot = V(0, 180, 0), transparency = 0.1, anim = float } },
		{ "Ball", 168, 88, 0, 10, 0, hex("FFE08A"), NEON, { transparency = 0.3, anim = float } },
		{ "Ball", 340, 79, 0, 10, 0, WHITE, NEON, { transparency = 0.3 } }, -- muzzle glow
	}
	for k, colour in { hex("FF4D4D"), hex("FF9A2A"), hex("FFE066"), hex("3EFFB0"), hex("5CE1E6"), hex("4B9BFF") } do -- spectrum in the barrel
		table.insert(rows, { "Block", 262, 72 + (k - 1) * 2.8, 140, 2.4, 6, colour, NEON })
	end
	return rows
end
local function voidRows(): { any }
	local plate = hex("17121A")
	local back, front, up, down = { bob = V(0, 0, 0.04) }, { bob = V(0, 0, -0.04) }, { bob = V(0, 0.04, 0) }, { bob = V(0, -0.04, 0) } -- the plates breathe
	local rows = {
		{ "Block", 85, 78, 110, 64, 30, plate, SMOOTH, { reflect = 0.15, anim = back } }, -- rear plate
		{ "Block", 141, 80, 3, 50, 31, RED, NEON, { anim = back } },
		{ "Block", 86, 62, 76, 2, 31, RED, NEON, { anim = back } },
		{ "Block", 86, 98, 76, 2, 31, RED, NEON, { anim = back } },
		{ "Block", 82, 154, 54, 84, 26, plate, SMOOTH, { rot = V(-11, 0, 0), reflect = 0.1 } }, -- grip
		{ "Block", 70, 150, 2, 60, 27, RED, NEON, { rot = V(-11, 0, 0) } },
		{ "Block", 267, 77, 126, 54, 28, plate, SMOOTH, { reflect = 0.15, anim = front } }, -- front plate
		{ "Block", 203, 77, 3, 44, 29, RED, NEON, { anim = front } },
		{ "Block", 262, 63, 70, 2, 29, RED, NEON, { anim = front } },
		{ "Block", 262, 91, 70, 2, 29, RED, NEON, { anim = front } },
		{ "Block", 327, 60, 60, 9, 18, plate, SMOOTH, { rot = V(-4, 0, 0), anim = front } }, -- prongs
		{ "Block", 327, 96, 60, 9, 18, plate, SMOOTH, { rot = V(4, 0, 0), anim = front } },
		{ "Block", 140, 37, 38, 7, 22, plate, SMOOTH, { rot = V(28, 0, 0), anim = up } }, -- upper arc
		{ "Block", 170, 26, 34, 7, 22, plate, SMOOTH, { anim = up } },
		{ "Block", 200, 37, 38, 7, 22, plate, SMOOTH, { rot = V(-28, 0, 0), anim = up } },
		{ "Block", 142, 125, 34, 7, 22, plate, SMOOTH, { rot = V(-22, 0, 0), anim = down } }, -- lower arc
		{ "Block", 170, 134, 32, 7, 22, plate, SMOOTH, { anim = down } },
		{ "Block", 198, 125, 34, 7, 22, plate, SMOOTH, { rot = V(22, 0, 0), anim = down } },
		{ "Ball", 170, 80, 0, 40, 0, hex("000000"), NEON }, -- the black hole
		{ "Disc", 170, 80, 0, 100, 2, RED, NEON, { rot = V(12, 0, 90), transparency = 0.3 } }, -- accretion disc
		{ "Disc", 170, 80, 0, 124, 1, hex("FFB020"), NEON, { rot = V(12, 0, 90), transparency = 0.65 } },
		{ "Ball", 352, 78, 0, 11, 0, RED, NEON, { transparency = 0.3 } }, -- muzzle glow
	}
	local swirl = { pivot = { 170, 80 }, spin = V(0, 200, 0) }
	for k, colour in { hex("FFB020"), RED, WHITE, hex("FFB020") } do -- sparks falling in
		local a = k * math.pi / 2
		table.insert(rows, { "Ball", 170 + 40 * math.cos(a), 80, 0, 4, 0, colour, NEON, { off = 40 * math.sin(a), anim = swirl } })
	end
	return rows
end
local function solarRows(): { any }
	local ceramic, enamel = hex("F3EEE6"), hex("FF7A1A")
	local rows = {
		{ "Block", 115, 76, 170, 64, 34, ceramic, SMOOTH, { reflect = 0.1 } }, -- body
		{ "Cylinder", 268, 76, 136, 44, 0, ceramic, SMOOTH, { reflect = 0.1 } }, -- barrel
		{ "Cylinder", 216, 76, 32, 54, 0, ceramic, SMOOTH, { reflect = 0.1 } },
		{ "Block", 183, 99, 306, 16, 35, enamel, SMOOTH }, -- orange enamel
		{ "Block", 183, 90, 306, 2, 36, GOLD, METAL },
		{ "Block", 180, 37, 84, 14, 14, GOLD, METAL }, -- top fin
		{ "Disc", 112, 74, 0, 56, 36, GOLD, METAL }, -- the sun's bezel
		{ "Ball", 112, 74, 0, 44, 0, hex("FFB020"), NEON }, -- the sun
		{ "Block", 344, 62, 16, 4, 6, GOLD, METAL, { rot = V(20, 0, 0) } }, -- muzzle claws
		{ "Block", 346, 76, 18, 4, 6, GOLD, METAL },
		{ "Block", 344, 90, 16, 4, 6, GOLD, METAL, { rot = V(-20, 0, 0) } },
		{ "Ball", 352, 76, 0, 12, 0, hex("FFB020"), NEON, { transparency = 0.3 } },
		{ "Block", 88, 150, 56, 90, 28, ceramic, SMOOTH, { rot = V(-11, 0, 0) } }, -- grip
		{ "Block", 86, 150, 38, 70, 29, enamel, SMOOTH, { rot = V(-11, 0, 0) } },
	}
	for x = 247.5, 307.5, 12 do -- heat fins
		table.insert(rows, { "Block", x, 76, 7, 52, 50, hex("2A1A10"), SMOOTH })
		table.insert(rows, { "Block", x, 76, 2.5, 44, 51, hex("FF8A1F"), NEON })
	end
	ring(rows, 112, 74, 34, 10, GOLD_HI, METAL, "side", { pivot = { 112, 74 }, spin = V(0, 90, 0) }) -- gyro rings
	ring(rows, 112, 74, 38, 10, hex("FFE9A8"), NEON, "front", { pivot = { 112, 74 }, spin = V(0, -60, 0) })
	return rows
end
local function eclipseRows(): { any }
	local black = hex("0A0A0A")
	local corona = { pivot = { 346, 77 }, spin = V(0, 0, 40) }
	local rows = {
		{ "Block", 170, 77, 220, 42, 14, black, SMOOTH, { reflect = 0.3 } }, -- blade
		{ "Block", 296, 77, 30, 30, 14, black, SMOOTH, { rot = V(45, 0, 0), reflect = 0.3 } }, -- its point
		{ "Block", 58, 77, 26, 26, 14, black, SMOOTH, { rot = V(45, 0, 0), reflect = 0.3 } },
		{ "Block", 182, 77, 244, 2, 15, GOLD_HI, NEON }, -- glowing centre line
		{ "Block", 170, 66, 200, 1.5, 14.6, GOLD, METAL }, -- filigree
		{ "Block", 170, 88, 200, 1.5, 14.6, GOLD, METAL },
		{ "Block", 168, 47, 116, 20, 10, black, SMOOTH, { reflect = 0.3 } }, -- spine
		{ "Block", 166, 36, 76, 2, 11, GOLD, METAL },
		{ "Block", 96, 100, 84, 12, 44, GOLD, METAL }, -- crossguard
		{ "Block", 97, 140, 34, 68, 18, black, SMOOTH, { rot = V(-4, 0, 0) } }, -- grip
		{ "Block", 97, 120, 35, 3, 19, GOLD, METAL, { rot = V(-4, 0, 0) } },
		{ "Block", 97, 140, 35, 3, 19, GOLD, METAL, { rot = V(-4, 0, 0) } },
		{ "Block", 97, 160, 35, 3, 19, GOLD, METAL, { rot = V(-4, 0, 0) } },
		{ "Block", 97, 178, 22, 8, 18, GOLD, METAL },
		{ "Ball", 97, 189, 0, 16, 0, GOLD, METAL }, -- pommel
		{ "Cylinder", 346, 77, 4, 54, 0, hex("000000"), NEON }, -- the black moon at the muzzle
		{ "Cylinder", 343, 77, 2, 80, 0, GOLD, NEON, { transparency = 0.75 } },
		{ "Ball", 346, 53, 0, 9, 0, WHITE, NEON, { off = 24, anim = corona } }, -- the diamond-ring flash
	}
	ring(rows, 346, 77, 34, 12, GOLD, NEON, "front", corona) -- the corona
	for k = 0, 7 do -- its rays
		local a = k * math.pi / 4 + math.pi / 8
		table.insert(rows, { "Block", 346, 77 - 46 * math.sin(a), 3, 10, 3, GOLD_HI, NEON, { off = 46 * math.cos(a), rot = V(0, 0, math.deg(a) - 90), anim = corona } })
	end
	for k, x in { 130, 162, 194 } do -- floating gold shards
		table.insert(rows, { "Block", x, 20, 10, 10, 4, GOLD_HI, NEON, { rot = V(45, 0, 0), anim = { spin = V(0, 60, 0), bob = V(0, 0.05, 0), phase = k * 2 } } })
	end
	return rows
end
Shared.SkinModels = {
	GunCrown = { grip = { 101, 150 }, muzzle = { 340, 62 }, parts = crownRows() },
	GunStarforged = { grip = { 87, 100 }, muzzle = { 358, 100 }, parts = starRows() },
	GunPrism = { grip = { 88, 152 }, muzzle = { 338, 79 }, parts = prismRows() },
	GunVoid = { grip = { 82, 154 }, muzzle = { 352, 78 }, parts = voidRows() },
	GunSolarFlare = { grip = { 88, 150 }, muzzle = { 350, 76 }, parts = solarRows() },
	GunEclipse = { grip = { 97, 140 }, muzzle = { 346, 77 }, parts = eclipseRows() },
}

-- M32: the Mythic guns' signature shots (Shared.drawBolt). Not Shot items: never in a crate or
-- the Wardrobe; a Mythic gun fires its own while it is worn (Shared.firedShot).
local function cross(size: number, width: number, colour: Color3, turn: number): { any }
	local cf = CFrame.Angles(0, 0, turn)
	return { { size = V(size, width, 0.05), color = colour, cf = cf }, { size = V(width, size, 0.05), color = colour, cf = cf } }
end
local starBits = cross(0.9, 0.1, WHITE, 0)
for _, bit in cross(0.5, 0.08, GOLD_HI, math.pi / 4) do
	table.insert(starBits, bit)
end
local disc = Enum.PartType.Cylinder
local tilted = CFrame.Angles(math.rad(50), 0, math.rad(90)) -- a ring round the bolt, tipped toward the shooter
local behind = CFrame.new(0, 0, -0.12) * CFrame.Angles(0, math.pi / 2, 0) -- a disc facing the shooter, past the bolt
Shared.Signature = {
	-- M46: GunSoundcheck's shot, a soft pink stage light.
	SigStageLight = { id = "SigStageLight", name = "Stage Light", core = hex("FFE1EA"), size = 0.4,
		trail = { hex("FF9CBC"), hex("FFE1EA") }, life = 0.3, width = 0.35,
		sparkle = { colors = { hex("FF9CBC"), hex("FFE1EA") }, rate = 50, size = 0.12 },
		burst = { color = hex("FF9CBC"), size = 3 } },
	SigRoyalDecree = { id = "SigRoyalDecree", name = "Royal Decree", core = GOLD_HI, size = 0.45,
		trail = { hex("FFF1B8"), GOLD }, life = 0.25, width = 0.3,
		helix = { colors = { GOLD_HI, RED }, radius = 0.55, twist = 0.7 },
		sparkle = { colors = { hex("FFF1B8"), GOLD }, rate = 80, size = 0.12 },
		crown = { color = GOLD_HI }, spray = { colors = { GOLD_HI, hex("FFF1B8") }, count = 24 }, burst = { color = GOLD, size = 2.5 } },
	SigStarfall = { id = "SigStarfall", name = "Starfall", core = WHITE, size = 0.3,
		trail = { WHITE, hex("8FD0FF") }, life = 0.3, width = 0.2, wave = 0.8, bits = starBits, spin = 360,
		drops = { color = WHITE, every = 6, size = 0.4, link = GOLD_HI },
		burst = { color = hex("FFE9A8"), size = 3 }, spray = { colors = { WHITE, GOLD_HI }, count = 30 } },
	SigRefraction = { id = "SigRefraction", name = "Refraction", core = WHITE, size = 0.3,
		trail = { WHITE, hex("BFF6FF") }, life = 0.2, width = 0.2,
		spectrum = { colors = { hex("FF4D4D"), hex("FF9A2A"), hex("FFE066"), hex("3EFFB0"), hex("5CE1E6"), hex("4B9BFF") }, split = 0.33 },
		spray = { colors = { hex("FF4D4D"), hex("4B9BFF") }, count = 30 }, burst = { color = WHITE, size = 2.5 } },
	SigEventHorizon = { id = "SigEventHorizon", name = "Event Horizon", core = hex("000000"), size = 0.7,
		trail = { RED, hex("330008") }, life = 0.3, width = 0.4, spin = 60,
		bits = { { shape = disc, size = V(0.04, 1.8, 1.8), color = RED, transparency = 0.25, cf = tilted },
			{ shape = disc, size = V(0.03, 2.3, 2.3), color = hex("FFB020"), transparency = 0.6, cf = tilted } },
		rings = { color = RED, size = 2.2, every = 6 }, sparkle = { colors = { hex("FFB020"), RED }, rate = 60, size = 0.12 },
		implode = { color = RED, size = 4 }, shock = { color = RED, size = 7 } },
	SigCoronalMass = { id = "SigCoronalMass", name = "Coronal Mass", core = hex("FFD04A"), size = 0.6,
		trail = { hex("FFB020"), hex("FF5A1F") }, life = 0.45, width = 1.1,
		sparkle = { colors = { hex("FFF2B0"), hex("FF5A1F") }, rate = 100, size = 0.2 },
		shock = { color = hex("FF8A1A"), size = 6 }, burst = { color = hex("FFF2B0"), size = 3 }, spray = { colors = { hex("FFD86A"), hex("FF5A1F") }, count = 30 } },
	SigTotality = { id = "SigTotality", name = "Totality", core = hex("000000"), size = 0.45,
		trail = { GOLD, hex("050505") }, life = 0.35, width = 0.3,
		bits = { { shape = disc, size = V(0.04, 1.1, 1.1), color = GOLD, cf = behind },
			{ shape = disc, size = V(0.03, 1.7, 1.7), color = hex("FFE9A8"), transparency = 0.65, cf = CFrame.new(0, 0, -0.04) * behind } },
		rings = { color = GOLD, size = 1.6, every = 5 },
		burst = { color = hex("000000"), size = 2.4 }, shock = { color = GOLD, size = 6 }, spray = { colors = { WHITE, GOLD }, count = 26 } },
}

-- M32: a model point (x, y and sideways `off`, in the mockup's units) in the Handle's space.
-- Crown (grip 101, 150): (340, 62, 0) -> (0, 1.1, -2.9875).
function Shared.skinPoint(model: { [string]: any }, x: number, y: number, off: number): Vector3
	return Vector3.new(off / 80, (model.grip[2] - y) / 80, (model.grip[1] - x) / 80)
end

-- M32: where an animated model part sits at time t, from the Handle: bobbing, then turned round
-- `pivot` by `spin` degrees a second. (rest (0,0,-1), pivot 0, spin (0,90,0), t 1) -> (-1, 0, 0).
function Shared.skinPose(rest: CFrame, pivot: Vector3, spin: Vector3, bob: Vector3, phase: number, t: number): CFrame
	local turn = spin * t
	local around = CFrame.new(pivot)
	return CFrame.new(bob * math.sin(math.pi * t + phase)) * around * CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z)) * around:Inverse() * rest
end

-- M32: the shot a player fires: the worn Mythic gun's own, else their Shot effect.
-- ("GunCrown", "ShotEmber") -> "SigRoyalDecree"; ("GunJade", "ShotEmber") -> "ShotEmber".
function Shared.firedShot(gunId: string?, shotId: string?): string?
	local gun = gunId and Shared.cosmetic("Gun", gunId)
	return if gun and gun.shot then gun.shot else shotId
end

-- M48: each Gun item's icon, rendered by assets/textures/skins/render_skins.py to
-- assets/textures/skins/<id>.png and uploaded by the owner: "rbxassetid://<id>". While one is
-- "", the Menu draws that skin the old way (the reel's 3D gun, a colour swatch, no picture).
Shared.SkinImages = {
	Default = "rbxassetid://74401604086751",
	GunCrimson = "rbxassetid://109727333720582",
	GunJade = "rbxassetid://74367225026721",
	GunCobalt = "rbxassetid://121810623988358",
	GunAmber = "rbxassetid://76151372798976",
	GunOnyx = "rbxassetid://94398360671048",
	GunArctic = "rbxassetid://74321660463882",
	GunToxic = "rbxassetid://126403935815388",
	GunSunset = "rbxassetid://93573260389764",
	GunSakura = "rbxassetid://71450698957977",
	GunEmber = "rbxassetid://87300219743832",
	GunFrost = "rbxassetid://89608660561538",
	GunGalaxy = "rbxassetid://84459728681448",
	GunMolten = "rbxassetid://132569704169097",
	GunPrism = "rbxassetid://102606492828300",
	GunCarbon = "rbxassetid://107864379550823",
	GunTiger = "rbxassetid://109403317351566",
	GunUrban = "rbxassetid://128780379419746",
	GunMint = "rbxassetid://76851258606914",
	GunNeon = "rbxassetid://125643777319715",
	GunTempered = "rbxassetid://79275304644010",
	GunVenom = "rbxassetid://106927938208567",
	GunCircuit = "rbxassetid://82138707368284",
	GunWyrmfire = "rbxassetid://129122337241426",
	GunSunfade = "rbxassetid://118996077359449",
	GunRonin = "rbxassetid://72783005462621",
	GunVoid = "rbxassetid://95284197743573",
	GunCrown = "rbxassetid://113928422542437",
	GunAurora = "rbxassetid://127571250200454",
	GunObsidian = "rbxassetid://97250406066393",
	GunStarforged = "rbxassetid://94946898091930",
	GunSolarFlare = "rbxassetid://85835403692174",
	GunDawnbreaker = "rbxassetid://82886445461959",
	GunSoundcheck = "rbxassetid://100701707381959", -- M46
	GunEclipse = "rbxassetid://128805361534448",
}
-- M48 Shots: each Shot item's icon, drawn by render_skins.py --shots to
-- assets/textures/shots/<id>.png. A table of its own: the Shot and Gun lists both have "Default".
Shared.ShotImages = {
	Default = "rbxassetid://133465736846261",
	ShotEmber = "rbxassetid://132385044788631",
	ShotFrost = "rbxassetid://92942697813580",
	ShotToxic = "rbxassetid://103854924457329",
	ShotGilded = "rbxassetid://133081349581143",
	ShotComet = "rbxassetid://114592269870234",
	ShotSakura = "rbxassetid://101754169418640",
	ShotNeon = "rbxassetid://105802032668834",
	ShotDragon = "rbxassetid://126510880865362",
	ShotAurora = "rbxassetid://78242452806879",
	ShotSupernova = "rbxassetid://95900739657679",
	ShotEclipse = "rbxassetid://135419276640665",
}

-- M30: crate tiers, most common first. `weight` is the chance in percent of the tier; `dust`
-- what a duplicate gives; `craft` the Dust a skin of the tier costs; `gems` its price (M51).
Shared.Rarities = {
	{ key = "Rare", weight = 70, dust = 10, craft = 60, gems = 300, color = Color3.fromHex("4B9BFF") },
	{ key = "Epic", weight = 22, dust = 25, craft = 150, gems = 600, color = Color3.fromHex("36D399") }, -- emerald, not purple (M30b)
	{ key = "Legendary", weight = 7, dust = 60, craft = 400, gems = 1200, color = Color3.fromHex("FFC23A") },
	{ key = "Mythic", weight = 1, dust = 150, craft = 1000, gems = 2400, color = Color3.fromHex("FF4F7A") },
}
function Shared.rarity(key: string?): { [string]: any }?
	for _, tier in Shared.Rarities do
		if tier.key == key then
			return tier
		end
	end
	return nil
end
-- A crate's items of one tier: "Portal" (default) is the Gun skins with no `source`; "Spark"
-- (M31) is the Gun then Shot items with source "spark".
local function tierSkins(key: string, crate: string?): { { [string]: any } }
	local list = {}
	for _, slot in (if crate == "Spark" then { "Gun", "Shot" } else { "Gun" }) do
		for _, item in Shared.Cosmetics[slot] do
			if item.rarity == key and item.source == (if crate == "Spark" then "spark" else nil) then
				table.insert(list, item)
			end
		end
	end
	return list
end

-- The crate item for a roll 0 <= r < 1: a tier by cumulative weight, then an item evenly in it.
function Shared.rollCrate(r: number, crate: string?): string
	local total = 0
	for _, tier in Shared.Rarities do
		total += tier.weight
	end
	local at = r * total
	for _, tier in Shared.Rarities do
		if at < tier.weight then
			local skins = tierSkins(tier.key, crate)
			return skins[math.floor(at / tier.weight * #skins) + 1].id
		end
		at -= tier.weight
	end
	local last = tierSkins(Shared.Rarities[#Shared.Rarities].key, crate)
	return last[#last].id
end

-- Every crate item with its chance in percent, in Cosmetics order (shown before buying).
function Shared.crateOdds(crate: string?): { { id: string, rarity: string, chance: number } }
	local out = {}
	for _, tier in Shared.Rarities do
		local skins = tierSkins(tier.key, crate)
		for _, item in skins do
			table.insert(out, { id = item.id, rarity = tier.key, chance = tier.weight / #skins })
		end
	end
	return out
end

-- A skin particle: `spec` = { colors, rate, speed, up, size, life, emission?, spin?, spread? }.
local function skinEmitter(name: string, spec: { [string]: any }, parent: Instance)
	local fx = Instance.new("ParticleEmitter")
	fx.Name = name
	fx.Color = ColorSequence.new(spec.colors[1], spec.colors[2])
	fx.LightEmission = spec.emission or 0.8
	fx.Rate = spec.rate
	fx.Speed = NumberRange.new(spec.speed)
	fx.SpreadAngle = Vector2.new(spec.spread or 180, spec.spread or 180)
	fx.Acceleration = Vector3.new(0, spec.up, 0)
	fx.Lifetime = NumberRange.new(spec.life * 0.6, spec.life)
	fx.Size = NumberSequence.new(spec.size, 0)
	fx.Transparency = NumberSequence.new(spec.fade or 0.1, 1)
	fx.RotSpeed = NumberRange.new(-(spec.spin or 0), spec.spin or 0)
	fx.Rotation = NumberRange.new(0, 360)
	fx.LockedToPart = true
	fx.Parent = parent
end

-- Recolours a gun (the Portal Gun tool or a copy of its parts) for a Gun cosmetic (M30).
-- M31b: Legendary and Mythic finishes also get `aura` (particles off the whole body) and
-- `glow` (a PointLight on the barrel). A ViewportFrame draws neither; Inspect and play do.
-- M32: a Mythic gun with a model (Shared.SkinModels) hides the gun's own parts and builds the
-- Folder `SkinModel` from the Handle: welded (`SkinWeld`) on a tool, anchored on an anchored
-- copy. Returns the model's muzzle in the Handle's space, or nil.
-- M33: when ReplicatedStorage.SkinMeshes has the id (InstallSkinMeshes), its MeshParts are
-- cloned in instead of the rows, which stay as the fallback.
local GUN_BODY = { Body = true, Shroud = true, Barrel = true, Grip = true, Handle = true }
local GUN_ACCENT = { Prongs = true, Rings = true, RingBack = true, RingFront = true, Sight = true }
function Shared.dressGun(gun: Instance, id: string?): Vector3?
	local item = Shared.cosmetic("Gun", id or "Default") or Shared.Cosmetics.Gun[1]
	local model = Shared.SkinModels[item.id]
	for _, name in { "SkinModel", "SkinBits" } do
		local old = gun:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local biggest: BasePart? = nil
	for _, p in gun:GetChildren() do
		if not p:IsA("BasePart") then
			continue
		end
		if p:GetAttribute("BaseColor") == nil then
			p:SetAttribute("BaseColor", p.Color)
			p:SetAttribute("BaseMaterial", p.Material.Name)
		end
		if p:GetAttribute("BaseTransparency") == nil then
			p:SetAttribute("BaseTransparency", p.Transparency)
		end
		p.Transparency = if model then 1 else p:GetAttribute("BaseTransparency")
		for _, name in { "SkinFx", "SkinAura", "SkinGlow" } do
			local old = p:FindFirstChild(name)
			if old then
				old:Destroy()
			end
		end
		if GUN_BODY[p.Name] and (not biggest or p.Size.Magnitude > biggest.Size.Magnitude) then
			biggest = p
		end
		p:RemoveTag("GunPrism")
		p:RemoveTag("GunCycle")
		local baseMaterial = (Enum.Material :: any)[p:GetAttribute("BaseMaterial")]
		local role = if GUN_BODY[p.Name] and item.body then "body" elseif GUN_ACCENT[p.Name] and item.accent then "accent" else nil
		if role == "body" then
			p.Color, p.Material = item.body, item.bodyMaterial or baseMaterial
		elseif role == "accent" then
			p.Color, p.Material = item.accent, item.accentMaterial or Enum.Material.Neon
			if item.prism then
				p:AddTag("GunPrism")
			end
		else
			p.Color, p.Material = p:GetAttribute("BaseColor"), baseMaterial
		end
		local paint = item.paint and item.paint[p.Name] -- M46: one part in its own colour
		if paint then
			p.Color, p.Material = paint.color, paint.material
		end
		if role and item.cycle and item.cycleOn == role then -- M30b: blended by every client
			p:SetAttribute("CycleSkin", item.id)
			p:AddTag("GunCycle")
		end
		if p.Name == "Barrel" and item.fx then
			skinEmitter("SkinFx", item.fx, p)
		end
		if p.Name == "Barrel" and item.glow then
			local light = Instance.new("PointLight")
			light.Name = "SkinGlow"
			light.Color = item.glow.color
			light.Brightness = item.glow.brightness or 1.5
			light.Range = item.glow.range or 6
			light.Shadows = false
			light.Parent = p
		end
	end
	if biggest and item.aura then
		skinEmitter("SkinAura", item.aura, biggest)
	end
	local handle = gun:FindFirstChild("Handle")
	-- M46: `bits` are small blocks welded on (stripes, charms): each sits at `off` studs from the
	-- centre of the part `on`, in that part's own axes (the gun mesh: x across, y up, z back
	-- from the muzzle), sized `size` + that part's size * `grow`; `mirror` adds one at -x.
	-- ponytail: placed for portal_gun.obj's parts; the no-mesh fallback gun has no Body and
	-- turns its Barrel, so bits on it land elsewhere (only seen if the mesh is missing).
	if item.bits and handle and handle:IsA("BasePart") then
		local folder = Instance.new("Folder")
		folder.Name = "SkinBits"
		for index, bit in item.bits do
			local on = gun:FindFirstChild(bit.on)
			if not (on and on:IsA("BasePart")) then
				continue
			end
			for _, side in if bit.mirror then { 1, -1 } else { 1 } do
				local part = Instance.new("Part")
				part.Name = "Bit" .. index
				part.Size = bit.size + on.Size * bit.grow
				part.Color, part.Material = bit.color, bit.material
				part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Massless = false, false, false, false, true
				local rest = handle.CFrame:ToObjectSpace(on.CFrame * CFrame.new(bit.off.X * side, bit.off.Y, bit.off.Z))
				part.Anchored = handle.Anchored
				part.CFrame = handle.CFrame * rest
				if not handle.Anchored then
					local weld = Instance.new("Weld")
					weld.Name = "SkinWeld"
					weld.Part0, weld.Part1, weld.C0 = handle, part, rest
					weld.Parent = part
				end
				part.Parent = folder
			end
		end
		folder.Parent = gun
	end
	if not (model and handle and handle:IsA("BasePart")) then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "SkinModel"
	local meshes = game:GetService("ReplicatedStorage"):FindFirstChild("SkinMeshes")
	local built = meshes and meshes:FindFirstChild(item.id)
	for _, mesh in if built then built:GetChildren() else {} do
		local part = mesh:Clone() :: BasePart
		local rest = part:GetAttribute("Rest")
		part.Anchored = handle.Anchored
		part.CFrame = handle.CFrame * rest
		if not handle.Anchored then
			local weld = Instance.new("Weld")
			weld.Name = "SkinWeld"
			weld.Part0, weld.Part1, weld.C0 = handle, part, rest
			weld.Parent = part
		end
		if part:GetAttribute("Spin") then -- posed every frame by WorldClient (Shared.skinPose)
			part:AddTag("SkinAnim")
		end
		part.Parent = folder
	end
	for index, row in if built then {} else model.parts do
		local shape, x, y, length, height, thick, colour, material = table.unpack(row, 1, 8)
		local opts = row[9] or {}
		local part: BasePart = if shape == "Wedge" then Instance.new("WedgePart") else Instance.new("Part")
		local turn = opts.rot or Vector3.zero
		local rest = CFrame.new(Shared.skinPoint(model, x, y, opts.off or 0)) * CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
		if shape == "Cylinder" then -- along the gun
			(part :: Part).Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(length, height, height) / 80
			rest *= CFrame.Angles(0, math.pi / 2, 0)
		elseif shape == "Disc" then -- across it
			(part :: Part).Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(thick, height, height) / 80
		elseif shape == "Ball" then
			(part :: Part).Shape = Enum.PartType.Ball
			part.Size = Vector3.one * height / 80
		else
			part.Size = Vector3.new(thick, height, length) / 80
		end
		part.Name = "Skin" .. index
		part.Color, part.Material = colour, material
		part.Transparency = opts.transparency or 0
		part.Reflectance = opts.reflect or 0
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Massless = false, false, false, false, true
		part.Anchored = handle.Anchored
		part.CFrame = handle.CFrame * rest
		if not handle.Anchored then
			local weld = Instance.new("Weld")
			weld.Name = "SkinWeld"
			weld.Part0, weld.Part1, weld.C0 = handle, part, rest
			weld.Parent = part
		end
		local anim = opts.anim
		if anim then -- posed every frame by WorldClient (Shared.skinPose)
			part:SetAttribute("Rest", rest)
			part:SetAttribute("SpinPivot", if anim.pivot then Shared.skinPoint(model, anim.pivot[1], anim.pivot[2], 0) else rest.Position)
			part:SetAttribute("Spin", anim.spin or Vector3.zero)
			part:SetAttribute("Bob", anim.bob or Vector3.zero)
			part:SetAttribute("Phase", anim.phase or 0)
			part:AddTag("SkinAnim")
		end
		part.Parent = folder
	end
	folder.Parent = gun
	return Shared.skinPoint(model, model.muzzle[1], model.muzzle[2], 0)
end

-- M39: the carried lantern's look. With ReplicatedStorage.SkinMeshes.Lantern (InstallLanternMesh)
-- its MeshParts are cloned into the Folder `LanternMesh`, each at the PrimaryPart's CFrame * its
-- Rest, and the part-built Body is hidden (its PointLight stays). Without it nothing changes (the
-- fallback). Returns the MeshParts added: 4 the first time, 0 when already dressed or no mesh.
-- M41: `id` is a Lantern cosmetic; nil or "Default" is the Keeper's lantern, and a look with no
-- SkinMeshes model of its own falls back to it. A lantern in another look is undressed first. The
-- MeshParts are welded to the Body and anchored like it, so this works on a pedestal or in a hand.
-- The folder's attribute Look names the SkinMeshes model; wearing it already returns 0.
function Shared.dressLantern(lantern: Model, id: string?): number
	local body = lantern.PrimaryPart
	local meshes = game:GetService("ReplicatedStorage"):FindFirstChild("SkinMeshes")
	local built = meshes and (id and id ~= "Default" and meshes:FindFirstChild(id) or meshes:FindFirstChild("Lantern"))
	local old = lantern:FindFirstChild("LanternMesh")
	if not (body and built) or (old and old:GetAttribute("Look") == built.Name) then
		return 0
	end
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "LanternMesh"
	folder:SetAttribute("Look", built.Name)
	for _, mesh in built:GetChildren() do
		local part = mesh:Clone() :: BasePart
		part.CFrame = body.CFrame * part:GetAttribute("Rest")
		part.Anchored = body.Anchored
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = body, part
		weld.Parent = part
		part.Parent = folder
	end
	body.Transparency = 1
	folder.Parent = lantern
	return #folder:GetChildren()
end

-- The item with this id in this slot, or nil.
function Shared.cosmetic(slot: string, id: string): { [string]: any }?
	for _, item in Shared.Cosmetics[slot] or {} do
		if item.id == id then
			return item
		end
	end
	return nil
end

-- M31: a crate item (Gun or Shot, anything with a rarity) by id, and its slot.
function Shared.crateItem(id: string): ({ [string]: any }?, string?)
	for _, slot in { "Gun", "Shot" } do
		local item = Shared.cosmetic(slot, id)
		if item and item.rarity then
			return item, slot
		end
	end
	return nil, nil
end

-- M31 login track: consecutive UTC days in a StreakDays cycle; a missed day starts again at 1.
function Shared.loginStep(lastDay: number, streak: number, today: number): (number, boolean)
	if lastDay == today then
		return streak, false
	elseif lastDay == today - 1 then
		return streak % Shared.C.StreakDays + 1, true
	end
	return 1, true
end
function Shared.loginReward(day: number): string
	return if day == 7 then "skin" elseif day == 14 then "shot" elseif day == 21 then "exclusive" else "sparks"
end

-- M31 wheel, clockwise from the top; weights in percent. The jackpot gives GunEclipse or ShotEclipse.
Shared.Wheel = {
	{ label = "15 Sparks", kind = "sparks", amount = 15, weight = 30 },
	{ label = "40 Sparks", kind = "sparks", amount = 40, weight = 22 },
	{ label = "20 Dust", kind = "dust", amount = 20, weight = 18 },
	{ label = "120 Sparks", kind = "sparks", amount = 120, weight = 12 },
	{ label = "60 Dust", kind = "dust", amount = 60, weight = 8 },
	{ label = "Spark Crate", kind = "crate", weight = 6.95 },
	{ label = "Shot effect", kind = "shot", weight = 3 },
	{ label = "ECLIPSE", kind = "jackpot", weight = 0.05 },
}
function Shared.rollWheel(r: number): number
	local at = r * 100
	for index, segment in Shared.Wheel do
		if at < segment.weight then
			return index
		end
		at -= segment.weight
	end
	return #Shared.Wheel
end

-- M31: Sparks from play today, never past the cap. (0, 30, 600) -> 30; (590, 30, 600) -> 10.
function Shared.sparksCapped(earnedToday: number, amount: number, cap: number): number
	return math.max(0, math.min(amount, cap - earnedToday))
end

-- M34 and M35: a VIP or rental end after adding time. Time still left adds up; an ended one
-- starts from now. (0, 1000, 86400) -> 87400; (5000, 1000, 86400) -> 91400.
function Shared.extendUntil(untilTime: number, now: number, seconds: number): number
	return math.max(untilTime, now) + seconds
end

-- M46: the Hall of Fame, players who helped the game. Every grant is keyed by userId, never by
-- name (names change). An entry with vipDays gives that many days of VIP once (hallOfFameGrant).
Shared.HallOfFame = {
	{ userId = 9269848466, name = "Syniodaj", note = "Found the Level 5 exit exploit", vipDays = 30, skin = "GunSoundcheck" },
}

-- The board's text: "Hall of Fame", then one "Name  note" line per entry.
function Shared.hallOfFameText(): string
	local lines = { "Hall of Fame" }
	for _, entry in Shared.HallOfFame do
		table.insert(lines, entry.name .. "  " .. entry.note)
	end
	return table.concat(lines, "\n")
end

-- M46: the Hall of Fame VIP for this player's saved data, once: data.hofVip records it. true
-- when given. ({ vipUntil = 0 }, 9269848466, 1000) -> true, vipUntil 2593000; again -> false.
function Shared.hallOfFameGrant(data: { [string]: any }, userId: number, now: number): boolean
	if data.hofVip then
		return false
	end
	for _, entry in Shared.HallOfFame do
		if entry.userId == userId and entry.vipDays then
			data.hofVip = true
			data.vipUntil = Shared.extendUntil(data.vipUntil, now, entry.vipDays * 86400)
			return true
		end
	end
	return false
end

-- M46: the Hall of Fame skin for this UserId, once: data.hofSkin records it (apart from hofVip).
-- ({}, 9269848466) -> "GunSoundcheck", hofSkin true; again -> nil; ({}, 1413106060) -> nil.
function Shared.hallOfFameSkin(data: { [string]: any }, userId: number): string?
	if data.hofSkin then
		return nil
	end
	for _, entry in Shared.HallOfFame do
		if entry.userId == userId and entry.skin then
			data.hofSkin = true
			return entry.skin
		end
	end
	return nil
end

-- 2592000 -> "30 days left", 172799 -> "47 h left", 3599 -> "60 min left", 0 -> "ended".
function Shared.timeLeft(seconds: number): string
	if seconds >= 172800 then
		return seconds // 86400 .. " days left"
	elseif seconds >= 3600 then
		return seconds // 3600 .. " h left"
	elseif seconds > 0 then
		return math.ceil(seconds / 60) .. " min left"
	end
	return "ended"
end

-- M35: the one-day rent price of a Legendary or Mythic gun skin ({ gems, sparks }), or nil.
function Shared.rentPrice(id: string): { gems: number, sparks: number }?
	local item = Shared.cosmetic("Gun", id)
	return item and item.rarity and item.source ~= "hof" and Shared.C.Rent[item.rarity] or nil -- M46: never rent the reward
end

-- M51: the Dawn Gem packs (developer products, Shop order). `bonus` is the extra over 3 gems a
-- Robux, in percent, as shown. The first buy of each pack gives double (Data.gemPacks).
Shared.GemPacks = {
	{ key = "Pack80", robux = 80, gems = 240, bonus = 0 },
	{ key = "Pack400", robux = 400, gems = 1300, bonus = 8 },
	{ key = "Pack800", robux = 800, gems = 2700, bonus = 12 },
	{ key = "Pack1700", robux = 1700, gems = 6000, bonus = 18 },
	{ key = "Pack4500", robux = 4500, gems = 16800, bonus = 24 },
}
-- The gems a pack's receipt gives: ("Pack400", false) -> 1300; ("Pack400", true) -> 2600; ("Hint", _) -> nil.
function Shared.gemsFor(key: string, firstBuy: boolean): number?
	for _, pack in Shared.GemPacks do
		if pack.key == key then
			return if firstBuy then pack.gems * 2 else pack.gems
		end
	end
	return nil
end
-- The gem price of one thing, or nil when gems cannot buy it. The server charges this; the HUD
-- shows it. ("Skin", "GunEmber") -> 600: a crate skin with no `source` (earned, Hall of Fame and
-- free ones -> nil); ("Crate", 1) -> 160, ("Crate", 10) -> 1440, other counts -> nil;
-- ("Rent", "GunCrown") -> 150 (rentPrice); ("Vip") -> 600.
function Shared.gemPrice(kind: string, arg: any): number?
	if kind == "Skin" then
		local item = typeof(arg) == "string" and Shared.cosmetic("Gun", arg)
		local tier = item and not item.source and Shared.rarity(item.rarity)
		return tier and tier.gems or nil
	elseif kind == "Crate" then
		return if arg == 1 then Shared.C.CrateGems elseif arg == 10 then Shared.C.Crate10Gems else nil
	elseif kind == "Rent" then
		local price = typeof(arg) == "string" and Shared.rentPrice(arg)
		return price and price.gems or nil
	elseif kind == "Vip" then
		return Shared.C.VipGems
	end
	return nil
end

-- M31b: a glowing part that grows and fades out, for rings and impact bursts.
local function flare(shape: Enum.PartType, cframe: CFrame, from: Vector3, to: Vector3, colour: Color3, seconds: number)
	local part = Instance.new("Part")
	part.Name = "BoltFlare"
	part.Shape = shape
	part.Material = Enum.Material.Neon
	part.Color = colour
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Size = from
	part.CFrame = cframe
	part.Transparency = 0.15
	part.Parent = workspace.CurrentCamera
	game:GetService("TweenService"):Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = to, Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(part, seconds)
end

-- M31b: a forked lightning line from `from` to `to`, redrawn `flickers` times, then gone.
local function lightning(from: Vector3, to: Vector3, colours: { Color3 }, flickers: number)
	local distance = (to - from).Magnitude
	local steps = math.clamp(math.floor(distance / 4), 6, 24)
	local frame = CFrame.lookAt(from, to)
	task.spawn(function()
		for flick = 1, flickers do
			local parts = {}
			local last = from
			for n = 1, steps do
				local t = n / steps
				local jitter = if n == steps then Vector3.zero else (frame.RightVector * (math.random() - 0.5) + frame.UpVector * (math.random() - 0.5)) * math.min(2.2, distance * 0.06)
				local point = from:Lerp(to, t) + jitter
				local segment = Instance.new("Part")
				segment.Name = "BoltArc"
				segment.Material = Enum.Material.Neon
				segment.Color = colours[(n + flick) % #colours + 1]
				segment.Anchored, segment.CanCollide, segment.CanQuery, segment.CanTouch, segment.CastShadow = true, false, false, false, false
				segment.Size = Vector3.new(0.12, 0.12, (point - last).Magnitude)
				segment.CFrame = CFrame.lookAt((last + point) / 2, point)
				segment.Parent = workspace.CurrentCamera
				table.insert(parts, segment)
				last = point
			end
			task.wait(0.06)
			for _, segment in parts do
				segment:Destroy()
			end
		end
	end)
end

-- M32: a glowing line from a to b that fades out over `seconds`.
local function line(a: Vector3, b: Vector3, colour: Color3, width: number, seconds: number)
	if (b - a).Magnitude < 0.01 then
		return
	end
	local segment = Instance.new("Part")
	segment.Name = "BoltLine"
	segment.Material = Enum.Material.Neon
	segment.Color = colour
	segment.Anchored, segment.CanCollide, segment.CanQuery, segment.CanTouch, segment.CastShadow = true, false, false, false, false
	segment.Size = Vector3.new(width, width, (b - a).Magnitude)
	segment.CFrame = CFrame.lookAt((a + b) / 2, b)
	segment.Parent = workspace.CurrentCamera
	game:GetService("TweenService"):Create(segment, TweenInfo.new(seconds), { Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(segment, seconds)
end

-- M32: a Neon crown of five points on `at` (facing the shooter), gone in 0.5 s.
local function crownStamp(at: CFrame, colour: Color3)
	local pieces = { { Vector3.new(1.6, 0.28, 0.06), Vector3.new(0, -0.35, 0), 0 } }
	for n = -2, 2 do
		table.insert(pieces, { Vector3.new(0.26, 0.26, 0.06), Vector3.new(n * 0.38, 0.05 + (if n == 0 then 0.25 elseif math.abs(n) == 1 then 0.1 else 0), 0), 45 })
	end
	for _, piece in pieces do
		local part = Instance.new("Part")
		part.Name = "BoltCrown"
		part.Material = Enum.Material.Neon
		part.Color = colour
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Size = piece[1]
		part.CFrame = at * CFrame.new(piece[2]) * CFrame.Angles(0, 0, math.rad(piece[3]))
		part.Parent = workspace.CurrentCamera
		game:GetService("TweenService"):Create(part, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		game:GetService("Debris"):AddItem(part, 0.5)
	end
end

-- M31: a bolt from `from` to `to` at 400 studs a second (client only). Its core is `colour`
-- (the world's); the Shot effect `shotId` restyles the trail, size and sparkles.
-- M31b extras: `helix` (two strands spiralling round the bolt), `wave` (the bolt weaves),
-- `rings` (shock rings left along the path), `arcs` (lightning to the target) and `burst`
-- (a glowing sphere where it lands).
-- M32: `shotId` may be a Mythic signature (Shared.Signature), which adds `core` (the bolt's own
-- colour), `bits`, `drops`, `spectrum`, and on landing `implode`, `shock`, `spray` and `crown`.
function Shared.drawBolt(from: Vector3, to: Vector3, colour: Color3, shotId: string?, landed: () -> ())
	local RunService = game:GetService("RunService")
	local item = Shared.Signature[shotId or ""] or Shared.cosmetic("Shot", shotId or "Default") or Shared.Cosmetics.Shot[1]
	local part = Instance.new("Part")
	part.Name = "Bolt"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * (item.size or 0.35)
	part.Material = Enum.Material.Neon
	part.Color = item.core or colour
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Position = from
	local half = (item.width or 0.24) / 2
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, half, 0), Vector3.new(0, -half, 0)
	a0.Parent, a1.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = if item.trail then ColorSequence.new(item.trail[1], item.trail[2]) else ColorSequence.new(colour)
	trail.LightEmission = 1
	trail.Lifetime = item.life or 0.12
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = part
	local linger = trail.Lifetime
	if item.sparkle then
		local fx = Instance.new("ParticleEmitter")
		fx.Color = ColorSequence.new(item.sparkle.colors[1], item.sparkle.colors[2])
		fx.LightEmission = 1
		fx.Rate = item.sparkle.rate
		fx.Size = NumberSequence.new(item.sparkle.size, 0)
		fx.Lifetime = NumberRange.new(0.25, 0.45)
		fx.Speed = NumberRange.new(1, 3)
		fx.SpreadAngle = Vector2.new(180, 180)
		fx.Parent = part
		linger = math.max(linger, 0.45)
	end
	local strands = {}
	if item.helix then -- each strand is a ribbon: two attachments on one radius, turned every frame
		for index, strandColour in item.helix.colors do
			local inner, outer = Instance.new("Attachment"), Instance.new("Attachment")
			inner.Parent, outer.Parent = part, part
			local strand = Instance.new("Trail")
			strand.Attachment0, strand.Attachment1 = inner, outer
			strand.Color = ColorSequence.new(strandColour)
			strand.LightEmission = 1
			strand.Lifetime = item.life or 0.3
			strand.Transparency = NumberSequence.new(0, 1)
			strand.Parent = part
			strands[index] = { inner, outer }
		end
	end
	local distance = (to - from).Magnitude
	local frame = if distance > 0.01 then CFrame.lookAt(from, to) else CFrame.new(from)
	part.CFrame = frame
	local bits = {}
	local function placeBits() -- they ride the bolt, turning round its flight line
		local turn = CFrame.Angles(0, 0, math.rad((item.spin or 0) * os.clock()))
		for index, bit in item.bits or {} do
			bits[index].CFrame = part.CFrame * turn * (bit.cf or CFrame.identity)
		end
	end
	for index, bit in item.bits or {} do
		local piece = Instance.new("Part")
		piece.Name = "BoltBit"
		piece.Shape = bit.shape or Enum.PartType.Block
		piece.Size = bit.size
		piece.Material = Enum.Material.Neon
		piece.Color = bit.color
		piece.Transparency = bit.transparency or 0
		piece.Anchored, piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow = true, false, false, false, false
		piece.Parent = part
		bits[index] = piece
	end
	placeBits()
	part.Parent = workspace.CurrentCamera
	if item.spectrum and distance > 1 then -- white to the split, then one curve per colour round the line
		local split = from:Lerp(to, item.spectrum.split)
		line(from, split, Color3.new(1, 1, 1), 0.12, 0.5)
		local bulge = math.min(2.5, distance * 0.08)
		for k, c in item.spectrum.colors do
			local angle = (k - 1) * 2 * math.pi / #item.spectrum.colors
			local mid = (split + to) / 2 + (frame.RightVector * math.cos(angle) + frame.UpVector * math.sin(angle)) * bulge * 2
			local last = split
			for n = 1, 10 do
				local t = n / 10
				local point = split:Lerp(mid, t):Lerp(mid:Lerp(to, t), t)
				line(last, point, c, 0.07, 0.5)
				last = point
			end
		end
	end
	local dropEvery = if item.drops then item.drops.every else math.huge
	local nextDrop, lastDrop = dropEvery, nil :: Vector3?
	local ringEvery = if item.rings then math.max(item.rings.every, distance / 20) else math.huge
	local nextRing = ringEvery
	if item.arcs and distance > 1 then
		lightning(from, to, item.arcs.colors, item.arcs.flickers or 3)
	end
	local travelled = 0
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt)
		travelled += 400 * dt
		if item.helix then
			local turn = travelled * item.helix.twist
			for index, pair in strands do
				local angle = turn + (index - 1) * 2 * math.pi / #strands
				local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
				pair[1].Position, pair[2].Position = out * item.helix.radius * 0.55, out * item.helix.radius
			end
		end
		while travelled >= nextRing and nextRing < distance do
			flare(Enum.PartType.Cylinder, CFrame.lookAt(from:Lerp(to, nextRing / distance), to) * CFrame.Angles(0, math.pi / 2, 0),
				Vector3.new(0.06, 0.4, 0.4), Vector3.new(0.06, item.rings.size, item.rings.size), item.rings.color, 0.35)
			nextRing += ringEvery
		end
		while travelled >= nextDrop and nextDrop < distance do -- a star left behind, joined to the last
			local at = from:Lerp(to, nextDrop / distance) + (frame.RightVector * (math.random() - 0.5) + frame.UpVector * (math.random() - 0.5)) * 1.2
			flare(Enum.PartType.Ball, CFrame.new(at), Vector3.one * item.drops.size, Vector3.one * item.drops.size * 0.3, item.drops.color, 0.7)
			if item.drops.link and lastDrop then
				line(lastDrop, at, item.drops.link, 0.05, 0.7)
			end
			lastDrop = at
			nextDrop += dropEvery
		end
		if item.cycle then
			local n = #item.cycle
			local t = os.clock() * 2 % n
			local a, b = item.cycle[math.floor(t) + 1], item.cycle[math.floor(t + 1) % n + 1]
			trail.Color = ColorSequence.new(a:Lerp(b, t % 1), item.trail[2])
		end
		if travelled >= distance then
			conn:Disconnect()
			part.CFrame = CFrame.lookAt(to, to + frame.LookVector)
			local fx = part:FindFirstChildOfClass("ParticleEmitter")
			if fx then
				fx.Enabled = false
			end
			if item.burst then
				flare(Enum.PartType.Ball, CFrame.new(to), Vector3.one * 0.4, Vector3.one * item.burst.size, item.burst.color, 0.4)
			end
			for _, bit in bits do
				bit:Destroy()
			end
			local facing = CFrame.new(to) * frame.Rotation -- its front faces the shooter
			local function shock()
				flare(Enum.PartType.Cylinder, facing * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.06, 0.5, 0.5), Vector3.new(0.06, item.shock.size, item.shock.size), item.shock.color, 0.45)
			end
			if item.implode then -- shrinks to nothing, then the shock
				flare(Enum.PartType.Ball, CFrame.new(to), Vector3.one * item.implode.size, Vector3.one * 0.1, item.implode.color, 0.25)
				if item.shock then
					task.delay(0.25, shock)
				end
			elseif item.shock then
				shock()
			end
			if item.crown then
				crownStamp(facing * CFrame.new(0, 0, 0.15), item.crown.color)
			end
			if item.spray then
				local spray = Instance.new("ParticleEmitter")
				spray.Name = "BoltSpray"
				spray.Color = ColorSequence.new(item.spray.colors[1], item.spray.colors[2])
				spray.LightEmission = 1
				spray.Size = NumberSequence.new(0.18, 0)
				spray.Lifetime = NumberRange.new(0.4, 0.8)
				spray.Speed = NumberRange.new(6, 12)
				spray.SpreadAngle = Vector2.new(180, 180)
				spray.Acceleration = Vector3.new(0, -25, 0)
				spray.Rate = 0
				spray.Parent = part
				spray:Emit(item.spray.count)
				linger = math.max(linger, 0.8)
			end
			game:GetService("Debris"):AddItem(part, linger)
			landed()
		else
			local t = travelled / distance
			local weave = if item.wave then frame.RightVector * math.sin(travelled * 0.6) * item.wave * math.min(1, (1 - t) * 4) else Vector3.zero
			part.CFrame = CFrame.lookAt(from:Lerp(to, t) + weave, to + weave) -- faces along the flight, for the helix
			placeBits()
		end
	end)
end

-- How many shards a Shards attribute holds: "" -> 0, "L1,L3" -> 2.
function Shared.shardCount(text: any): number
	if typeof(text) ~= "string" or text == "" then
		return 0
	end
	return #string.split(text, ",")
end

-- M49: the experience's owner (a user, not a group) has every cosmetic: every pass, crate skin and
-- shard look. Live only: in Studio the checks run as the owner and need the locks, unless the
-- server sets the workspace attribute TestOwnsAll (M49Check). Read by Shop (the rule) and the
-- HUD (what it shows). (game.CreatorId) -> true live, (1) -> false.
function Shared.ownsAll(userId: number): boolean
	return userId == game.CreatorId and game.CreatorType == Enum.CreatorType.User
		and (not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("TestOwnsAll") == true)
end

-- May someone with these passes and this many shards wear it? "Default" is always allowed.
function Shared.canWear(slot: string, id: string, hasPass: (string) -> boolean, shards: number): boolean
	if id == "Default" then
		return true
	end
	local item = Shared.cosmetic(slot, id)
	if not item then
		return false
	elseif item.rarity then -- M30: a crate skin, owned from a crate, Dust or its own pass
		return hasPass(item.id)
	elseif item.pass then
		return hasPass(item.pass)
	elseif item.shards then
		return shards >= item.shards
	end
	return true
end

-- The free cosmetics a shard count unlocks, fewest shards first (design/monetization.md 3).
function Shared.shardCosmetics(count: number): { string }
	local found = {}
	for _, slot in Shared.Slots do
		for _, item in Shared.Cosmetics[slot] do
			if item.shards and item.shards <= count then
				table.insert(found, item)
			end
		end
	end
	table.sort(found, function(a, b)
		return a.shards < b.shards
	end)
	local ids = {}
	for index, item in found do
		ids[index] = item.id
	end
	return ids
end

-- Hint texts, word for word from section 9 of each level document, by level and checkpoint
-- Order. One string serves both modes; a table has a Solo and a Duo text.
Shared.Hints = {
	[1] = {
		[0] = "Press E. Night jumps go higher. Climb the big stone step.",
		[1] = "The glass bridge only exists in Day. Press E to bring it back.",
		[2] = "Jump from the last petal and press E in the air.",
		[3] = "Stand on the sun plate, press E, then run to the moon plate.",
		[4] = "Jump off the sun petal and press E in the air to reach the moon cap.",
	},
	[2] = {
		[0] = "Press E before the beam reaches you. Sentries sleep at night.",
		[1] = "Thorns exist only in Night. Cross them in the sun, then switch.",
		[2] = "Night to the alcove, Day to step on the sundial, Night to cross.",
		[3] = "Step on the moondial at night, then switch to day to cross.",
		[4] = "Sun over the thorns, moon past the sentry, then sun again.",
		[5] = "Thorns are harmless in the sun. Press E, then run to the exit.",
	},
	[3] = {
		[0] = "Go to the pedestal and press F to take the lantern. Carry it east.",
		[1] = "Carry the lantern to the next pedestal and press F to place it.",
		[2] = "Be in Day for the glass bridge. Set the lantern down on the far island.",
		[3] = "Set the lantern down, press E, pick it up. Then cross the moon bridge.",
		[4] = "Set it down. Stand on the moon plate, press E, fetch the lantern, go.",
		[5] = "Set it down. Stand on the sun plate, press E, fetch the lantern, leap.",
		[6] = "Set it down, press E, pick it up. Then hop the sun steps.",
		[7] = "Set it down, press E, pick it up. Then leap the moon stones to the door.",
	},
	[4] = {
		[0] = {
			Solo = "Jump flips your world. A Night jump is floaty and can climb the Rim.",
			Duo = "Night player jumps the Rim, then press E and the other one climbs.",
		},
		[1] = {
			Solo = "Jump toward the lamp whose colour is NOT the stone you stand on.",
			Duo = "Pick different lanes. Jump, then press E at take-off.",
		},
		[2] = {
			Solo = "Stairs rise 3 each. Same lamp rule: jump toward the other colour.",
			Duo = "Jump first, then press E. Pressing E too early drops you!",
		},
		[3] = {
			Solo = "If you see a wall, jump once in the pocket and it fades.",
			Duo = "Press E when both stand in pockets. Each swap clears one wall.",
		},
		[4] = {
			Solo = "Stand in Day, then jump. The Night flight crosses the gap.",
			Duo = "The Night player jumps first. Then press E for the other.",
		},
	},
	-- Levels 5 and 6: PLAN.md M40 (these win over section 9 of the level documents).
	[5] = {
		[0] = "Press 1 for the Portal Gun. Click a brass wall. Each world has its own portal. Then light the 3 tower seals.",
		-- M24 island: Orders 1 to 3 are sites A to C, done in any order.
		[1] = "Gold tower: Night portal on the far wall (on the rock), Day portal on the near wall, walk in. Then jump under the sun deck and press E mid-air.",
		[2] = "Teal tower: Night portal on the mesa wall. At night walk into the sun pen, press E, Day portal on its wall. Carry the cube (F) through onto the moon plate.",
		[3] = "Violet tower: Night portal where the lamp's beam hits, Day portal on the wall facing the receiver. Then hop the night stones east onto the moon plate.",
	},
	-- M42: Frost Isles (the same for Solo and Duo).
	[6] = {
		[0] = "Rafts are day, floes are night. Jump and press E in mid-air to land on the next one. Then light the 3 tower seals.",
		[1] = "Gold tower: climb the pillars by portal. Night portal on the far wall, press E, Day portal on the wall by you, walk in. Ground to low, then low to tall.",
		[2] = "Teal tower: Night portal on the island wall, Day portal on the shore wall, walk in. The beam only hits by day: on the plate, press E once it swings away.",
		[3] = "Violet tower: two lamps, one portal pair. Night portal where the night beam hits, Day portal where the day beam hits. Both receivers light at once.",
	},
	-- Level 7, the Eclipse Tower (Level 5 until M18; its document is level-5-eclipse-tower.md).
	[7] = {
		[0] = {
			Solo = "Sentries sleep at night; thorns only grow at night. Switch in the pockets.",
			Duo = "Same rules as before. Each of you switches in the pockets.",
		},
		[1] = {
			Solo = "Thorns are harmless by day. Cross them in the sun, pass sentries by moon.",
			Duo = "Thorns are harmless by day. Switch before each hazard.",
		},
		[2] = {
			Solo = "Take the lantern from the first pedestal with F. Day path first.",
			Duo = "Take the lantern with F. The holder cannot press E.",
		},
		[3] = "Carry the lantern over the sun bridge to the next pedestal.",
		[4] = {
			Solo = "Place the lantern, stand on the plate, press E, then walk back for it.",
			Duo = "One of you stands on the plate. The other carries the lantern through.",
		},
		[5] = {
			Solo = "Jump toward the lamp of the other colour. The lantern jumps with you.",
			Duo = "The lantern holder cannot press E. The other player swaps you both.",
		},
		[6] = {
			Solo = "Up the ramp is the great clock. It flips the world every 6 seconds.",
			Duo = "Up the ramp is the great clock. It flips the world for both of you.",
		},
	},
}
-- Rows that cover several Orders are entered once per Order (PLAN.md 5.3).
local tower = Shared.Hints[7]
tower[7] = {
	Solo = "Wait for the right half of the clock, then cross. Rest on each pedestal.",
	Duo = "Wait for the right half of the clock, then cross together.",
}
tower[8] = tower[7]
tower[9] = {
	Solo = "Start the moment the world changes. Each run takes about 3 seconds.",
	Duo = 'Start the moment the world changes. Call "Wait!" if you are not ready.',
}
tower[10] = tower[9]
tower[11] = {
	Solo = "Run between pads. Sentries sleep at night; thorns sleep by day.",
	Duo = "Run between pads together. Sentries sleep at night; thorns by day.",
}
tower[12] = tower[11]
tower[13] = {
	Solo = "Carry the lantern up the ramp and touch the Eclipse Lamp.",
	Duo = "The lantern holder touches the Eclipse Lamp. Step on the plate first.",
}
-- M54: Levels 8 to 10, section 9 of level-8-mirage-mesas.md, level-9-cinder-isles.md, level-10-dawnspire.md.
Shared.Hints[8] = {
	[0] = {
		Solo = "Stand on the sun plate and press E: your echo turns the night mirror. The night beam lights the receiver and the canyon gate opens.",
		Duo = "One of you stands on the sun plate. The night mirror turns, the beam lights the receiver and the canyon gate opens.",
	},
	[1] = "Gold tower: Day portal where the sun lamp hits, Night portal on the wall facing the moon mirror. The beam crosses into night and bounces onto the receiver.",
	[2] = {
		Solo = "Teal tower: carry the sun cube (F) into your Day portal: it comes out a moon cube. Set it on the far plate, portal back, stand on the sun plate.",
		Duo = "Teal tower: one of you on each plate, one each side of the gap. Both mirrors turn and the beam reaches the receiver.",
	},
	[3] = {
		Solo = "Ember tower: portal the night beam into day. Hop the sun raft, press E mid-air onto the moon islet, step on its plate, then jump back and press E.",
		Duo = "Ember tower: portal the night beam into day. One of you hops to the moon islet and stands on its plate.",
	},
}
Shared.Hints[9] = {
	[0] = "No switching in the hub. Step on the ember plate: it stays on for 6 seconds after you leave. Run through the gate before it closes.",
	[1] = {
		Solo = "Gold tower: moon plate on the rock first; jump off and press E mid-air. Then the sun plate, and run to the last sun plate within 12 seconds.",
		Duo = "Gold tower: one of you holds the moon plate on the rock. The other steps on the sun plate and runs to the last one within 12 seconds.",
	},
	[2] = {
		Solo = "Teal tower: Day portal on the cliff wall, Night portal on the low wall. Step off the sun plate, press E, walk in, reach the top plate in 6 s.",
		Duo = "Teal tower: one of you on the low sun plate, the other portals up onto the high sun plate.",
	},
	[3] = {
		Solo = "Ember tower: portal the night beam into day. Step off the ember plate, then raft, floe, islet with mid-air switches. Sun plate within 10 s.",
		Duo = "Ember tower: portal the night beam into day. One of you holds the ember plate, the other hops to the islet's sun plate.",
	},
}
Shared.Hints[10] = {
	[0] = "Take the lantern (F): only its holder opens the Dawn Gate. Light the gold, teal and ember seals, then carry it over the clock bridge.",
	[1] = {
		Solo = "Gold tower: the clock picks your world. Portal onto the low ledge by day, step on the sun plate, then cross the night span within 12 s.",
		Duo = "Gold tower: the clock picks your world. One of you on each ledge: portal up to the sun plate; the other crosses the night span.",
	},
	[2] = {
		Solo = "Teal tower: moon cube through your Night portal onto the far sun plate. Moon plate holds 8 s: step off, E, portal back, stand on the near sun plate.",
		Duo = "Teal tower: one of you on the near sun plate. The other brings the cube across onto the far sun plate, then stands on the moon plate.",
	},
	[3] = {
		Solo = "Ember tower: every jump flips your world. Jump onto a stone of the other world each time. The ember plate waits on top, by day.",
		Duo = "Ember tower: E swaps you both. Each jumps onto a stone of your own world, then one presses E. The ember plate waits on top, by day.",
	},
	[10] = "Carry the lantern over the sun bridge to the pedestal by the clock bridge. The holder cannot press E or use portals.",
	[11] = "Wait on the pedestal for the day half, then cross. Rest on the grey stones: the clock switches you, even with the lantern.",
	[12] = "Set the lantern on the pedestal by the vault. When all three seals are lit, carry it through the passage into the Dawn Gate.",
	[13] = "All three seals lit? Carry the lantern through the passage. Still dark ones: set the lantern down and go light them.",
}

-- The hint for a checkpoint Order of a level, in the current Mode ("Solo" or "Duo").
function Shared.hintText(level: number, order: number, mode: string): string
	local entry = Shared.Hints[level] and Shared.Hints[level][order]
	if type(entry) == "table" then
		return entry[mode] or entry.Solo
	end
	return entry or "Look closely at the other world."
end

-- M50: every control, by input kind: { short name for the Controls card, phrase for a sign }.
-- Touch names the on-screen buttons. "-" = not on that device (the card leaves the row out).
Shared.Keys = {
	move = { Keyboard = { "W A S D", "use W A S D" }, Touch = { "Stick (bottom left)", "use the stick" }, Gamepad = { "Left stick", "use the left stick" } },
	jump = { Keyboard = { "Space", "press Space" }, Touch = { "Jump button", "tap the jump button" }, Gamepad = { "A", "press A" } },
	look = { Keyboard = { "Hold right mouse", "hold the right mouse button" }, Touch = { "Drag the screen", "drag the screen" }, Gamepad = { "Right stick", "use the right stick" } },
	view = { Keyboard = { "V", "press V" }, Touch = { "View button", "tap View" }, Gamepad = { "R3", "press R3" } },
	switch = { Keyboard = { "E", "press E" }, Touch = { "Switch button", "tap Switch" }, Gamepad = { "Y", "press Y" } },
	use = { Keyboard = { "F", "press F" }, Touch = { "Tap the pop-up", "tap the pop-up button" }, Gamepad = { "X", "press X" } },
	equip = { Keyboard = { "1", "press 1" }, Touch = { "Gun at the bottom", "tap the gun at the bottom" }, Gamepad = { "L1", "press L1" } },
	shoot = { Keyboard = { "Click", "click" }, Touch = { "Tap the screen", "tap the screen" }, Gamepad = { "R2", "press R2" } },
	hint = { Keyboard = { "H", "press H" }, Touch = { "Hint button", "tap Hint" }, Gamepad = { "D-pad down", "press D-pad down" } },
	reset = { Keyboard = { "Backspace", "press Backspace" }, Touch = { "Reset button", "tap Reset" }, Gamepad = { "R1", "press R1" } },
	menu = { Keyboard = { "M", "press M" }, Touch = { "Menu button", "tap Menu" }, Gamepad = { "D-pad up", "press D-pad up" } },
	callout = { Keyboard = { "Q / R", "press Q or R" }, Touch = { "Switch! / Wait!", "tap Switch! or Wait!" }, Gamepad = { "D-pad left / right", "press D-pad left or right" } },
	inspect = { Keyboard = { "F (gun out)", "press F" }, Touch = { "-", "-" }, Gamepad = { "D-pad right", "press D-pad right" } },
	sprint = { Keyboard = { "Hold Shift", "hold Shift" }, Touch = { "Hold Sprint", "hold the Sprint button" }, Gamepad = { "Hold L3", "hold L3" } }, -- M57
	-- M53: PC only (phones and gamepads have no pointer); the phrase is a whole sentence or nothing
	pointer = { Keyboard = { "Ctrl", "Press Ctrl to show or hide the mouse pointer. " }, Touch = { "-", "" }, Gamepad = { "-", "" } },
}
-- The Controls card's rows, in order: { what it does, the Keys entry }.
Shared.ControlRows = {
	{ "Walk", "move" },
	{ "Jump", "jump" },
	{ "Look around", "look" },
	{ "Camera", "view" },
	{ "Switch Day / Night", "switch" },
	{ "Take, place, carry", "use" },
	{ "Hold the portal gun", "equip" },
	{ "Shoot a portal", "shoot" },
	{ "Hint", "hint" },
	{ "Back to checkpoint", "reset" },
	{ "Menu", "menu" },
	{ "Callouts (Duo)", "callout" },
	{ "Look at your gun", "inspect" },
	{ "Show / hide pointer", "pointer" }, -- M53
	{ "Sprint (open islands)", "sprint" }, -- M57
}
-- controlRows("Touch") -> { { "Walk", "Stick (bottom left)" }, ... } (13 rows: no inspect, no pointer).
function Shared.controlRows(kind: string): { { string } }
	local rows = {}
	for _, row in Shared.ControlRows do
		local key = Shared.Keys[row[2]][kind] or Shared.Keys[row[2]].Keyboard
		if key[1] ~= "-" then
			table.insert(rows, { row[1], key[1] })
		end
	end
	return rows
end

-- M57: the WalkSpeed for this frame. Sprint only on an open island (C.SprintLevels), out of the
-- lobby, with the key held and the feet on the ground: in the air it is WalkSpeed again, so a
-- sprint never jumps a gap that 3.1 calls impossible. (5, "Run", true, true) -> 24;
-- (5, "Run", true, false) -> 16; (7, "Run", true, true) -> 16; (10, "Lobby", true, true) -> 16.
function Shared.walkSpeed(level: number?, phase: string?, held: boolean, grounded: boolean): number
	local here = phase ~= "Lobby" and level ~= nil and Shared.C.SprintLevels[level] == true
	return if here and held and grounded then Shared.C.SprintSpeed else Shared.C.WalkSpeed
end

-- "Keyboard", "Touch" or "Gamepad" from UserInputService:GetLastInputType(). `touchOnly` is
-- TouchEnabled and not KeyboardEnabled: the answer before any input, or for a sensor event.
function Shared.inputKind(last: Enum.UserInputType, touchOnly: boolean): string
	local name = last.Name
	if name == "Touch" then
		return "Touch"
	elseif string.find(name, "^Gamepad") then
		return "Gamepad"
	elseif name == "Keyboard" or name == "TextInput" or string.find(name, "^Mouse") then
		return "Keyboard"
	end
	return if touchOnly then "Touch" else "Keyboard"
end

-- The tutorial's stations by checkpoint Order (13 is the lantern pedestal). {word} is a
-- Shared.Keys phrase for the player's device; {Word} starts it with a capital. `duo` replaces
-- `text` in Duo.
Shared.Tutorial = {
	[0] = { title = "Welcome!", text = "{Move} to walk and {jump} to jump. {Look} to look around. {View} to change the camera. {pointer}Hop up the step!" },
	[1] = { title = "Two worlds", text = "There are two worlds, Day and Night. {Switch} to swap. The glass wall is only there in Day: go to Night and walk through!" },
	[2] = { title = "Night jumps", text = "You jump much higher in Night. Go to Night and jump up the big step." },
	[3] = {
		title = "Danger!",
		text = "Glowing floors hurt: blue ones in Night, gold ones in Day. Switch and they are gone! Fell or stuck? {Reset} to go back to your checkpoint.",
	},
	[4] = {
		title = "Switch in the air",
		text = "Jump off the gold block and {switch} in the air to land on the blue one. Stuck? {Hint} for a hint: it shows the other world.",
	},
	[5] = {
		title = "Plates and gates",
		text = "Stand on the gold plate and {switch}: your echo stays on it! Then run to the blue plate. Both plates pressed open the gate.",
		duo = "One of you stands on the gold plate in Day, the other on the blue plate in Night. Both plates pressed open the gate.",
	},
	[6] = {
		title = "Jump to switch",
		text = "In this zone every jump flips the world. Start in Day and hop from stone to stone.",
		duo = "Go one at a time! Alone in this zone, every jump flips your world. Start in Day and hop from stone to stone.",
	},
	[7] = { title = "The clock", text = "Here a clock flips the world every 6 seconds. Wait on the island until your bridge is there, then run! Later, on the big open islands, {sprint} to sprint." },
	[8] = {
		title = "Portal gun",
		text = "{Equip} to hold the portal gun. In Day, aim at a glass panel and {shoot}. {Switch}, then shoot the other panel. Walk into a portal!",
	},
	[9] = { title = "Cubes", text = "{Use} to pick up the cube. Carry it onto the gold plate and {use} again to drop it. The gate opens!" },
	[10] = {
		title = "Beams",
		text = "The orange beam must reach the blue target. Put a Day portal where the beam hits, and a Night portal on the panel facing the target.",
	},
	[11] = { title = "Star Shards", text = "Star Shards hide in every level. Grab this one! (This one is practice: real ones are saved.)" },
	[12] = { title = "The lantern", text = "{Use} at the stand to take the lantern, and carry it into the exit. You cannot switch while you hold it." },
}
Shared.Tutorial[13] = Shared.Tutorial[12]

-- The sign of station k for a device and a Mode: "Two worlds\nThere are ... press E ...".
function Shared.tutorialSign(k: number, kind: string, mode: string): string
	local station = Shared.Tutorial[k]
	if not station then
		return ""
	end
	local text = if mode == "Duo" and station.duo then station.duo else station.text
	text = (string.gsub(text, "{(%a+)}", function(word)
		local key = Shared.Keys[string.lower(word)]
		local phrase = (key[kind] or key.Keyboard)[2]
		if string.match(word, "^%u") then
			phrase = string.upper(string.sub(phrase, 1, 1)) .. string.sub(phrase, 2)
		end
		return phrase
	end))
	return station.title .. "\n" .. text
end

-- M40: the island seal toasts. `lit` is the lit sites in order ("" to "ABC"), `just` the
-- one that has just lit (nil for a hint). M54: from Level 8 on, site C is "Ember" (no violet).
local SEALS = { A = "Gold", B = "Teal", C = "Violet" }
local EMBER_SEALS = { A = "Gold", B = "Teal", C = "Ember" }
-- M58 (owner, 5 Dec 2026: "after i clear level 6 puzzle i cant see the bridge that opens for level 7"):
-- since M54 every island ends in a vault, so the text names the vault and its tunnel, not a bridge.
function Shared.sealText(lit: string, just: string?, level: number?): string
	local SEAL = if level and level >= 8 then EMBER_SEALS else SEALS
	if lit == "" then
		return "Light the gold, teal and " .. string.lower(SEAL.C) .. " tower seals, in any order. Each opens a gate in the stone exit vault."
	end
	local dark = {}
	for _, site in { "A", "B", "C" } do
		if not string.find(lit, site, 1, true) then
			table.insert(dark, string.lower(SEAL[site]))
		end
	end
	local count = (3 - #dark) .. " of 3"
	local head = if just then SEAL[just] .. " seal lit! " .. count .. "." else count .. " seals lit."
	if #dark == 0 then
		return head .. " The exit vault is open: its tunnel leads to the Dawn Gate."
	end
	return head .. " Still dark: the " .. table.concat(dark, " and ") .. (if #dark == 1 then " tower." else " towers.")
end

function Shared.sealHalfText(site: string, beam: boolean, level: number?): string
	return "Half the " .. string.lower((if level and level >= 8 then EMBER_SEALS else SEALS)[site]) .. " seal! " .. (if beam then "Its beam" else "Its other plate") .. " must be on at the same time."
end

-- Runs the examples from PLAN.md 5.3 for the pure functions. Errors on the first failure.
function Shared.selfTest()
	-- M31b: every Legendary and Mythic finish has an aura and a glow; every such shot an extra.
	for _, slot in { "Gun", "Shot" } do
		for _, item in Shared.Cosmetics[slot] do
			if item.rarity == "Legendary" or item.rarity == "Mythic" then
				local extra = if slot == "Gun" then item.aura and item.glow else item.helix or item.wave or item.rings or item.arcs or item.burst
				assert(extra ~= nil, "no Legendary/Mythic extra on " .. item.id)
			end
		end
	end
	-- M48: every Gun item has an icon entry (a string: "" until uploaded, else an asset id)
	for _, item in Shared.Cosmetics.Gun do
		local image = Shared.SkinImages[item.id]
		assert(image == "" or (type(image) == "string" and string.match(image, "^rbxassetid://%d+$")), "no SkinImages entry for " .. item.id)
	end
	for _, item in Shared.Cosmetics.Shot do -- M48 Shots: and every Shot item
		local image = Shared.ShotImages[item.id]
		assert(image == "" or (type(image) == "string" and string.match(image, "^rbxassetid://%d+$")), "no ShotImages entry for " .. item.id)
	end
	-- M32
	assert((Shared.skinPoint(Shared.SkinModels.GunCrown, 340, 62, 0) - Vector3.new(0, 1.1, -2.9875)).Magnitude < 1e-6, "skinPoint Crown muzzle")
	local pose = Shared.skinPose(CFrame.new(0, 0, -1), Vector3.zero, Vector3.new(0, 90, 0), Vector3.zero, 0, 1)
	assert((pose.Position - Vector3.new(-1, 0, 0)).Magnitude < 0.001, "skinPose spin")
	assert(Shared.firedShot("GunCrown", "ShotEmber") == "SigRoyalDecree" and Shared.firedShot("GunJade", "ShotEmber") == "ShotEmber" and Shared.firedShot(nil, nil) == nil, "firedShot")
	for _, item in Shared.Cosmetics.Gun do
		if item.rarity == "Mythic" then
			local model = Shared.SkinModels[item.id]
			assert(model and #model.parts >= 12, "no model for " .. item.id)
			assert(item.shot and Shared.Signature[item.shot], "no signature shot for " .. item.id)
			for _, row in model.parts do
				assert(Shared.skinPoint(model, row[2], row[3], (row[9] or {}).off or 0).Magnitude <= 4.5, item.id .. " has a part too far out")
			end
		end
	end
	-- M46
	local hof = { vipUntil = 0 }
	assert(Shared.hallOfFameGrant(hof, 9269848466, 1000) and hof.vipUntil == 2593000 and hof.hofVip, "hallOfFameGrant first")
	assert(not Shared.hallOfFameGrant(hof, 9269848466, 5000) and hof.vipUntil == 2593000, "hallOfFameGrant again")
	hof = { vipUntil = 9000 }
	assert(Shared.hallOfFameGrant(hof, 9269848466, 1000) and hof.vipUntil == 9000 + 2592000, "hallOfFameGrant extends VIP left")
	hof = { vipUntil = 0 }
	assert(not Shared.hallOfFameGrant(hof, 1413106060, 1000) and hof.vipUntil == 0 and not hof.hofVip, "hallOfFameGrant other id")
	assert(string.find(Shared.hallOfFameText(), "^Hall of Fame\nSyniodaj  Found the Level 5 exit exploit") ~= nil, "hallOfFameText")
	assert(Shared.firedShot("GunSoundcheck", "ShotEmber") == "SigStageLight" and #Shared.cosmetic("Gun", "GunSoundcheck").bits == 6, "Soundcheck shot and bits")
	local hs = {}
	assert(Shared.hallOfFameSkin(hs, 9269848466) == "GunSoundcheck" and hs.hofSkin and Shared.hallOfFameSkin(hs, 9269848466) == nil, "hallOfFameSkin once")
	assert(Shared.hallOfFameSkin({}, 1413106060) == nil and Shared.rentPrice("GunSoundcheck") == nil, "hallOfFameSkin other id, never rented")
	-- M34 and M35
	assert(Shared.extendUntil(0, 1000, 86400) == 87400 and Shared.extendUntil(5000, 1000, 86400) == 91400 and Shared.extendUntil(999, 1000, 86400) == 87400, "extendUntil")
	for seconds, text in { [2592000] = "30 days left", [172800] = "2 days left", [172799] = "47 h left", [86400] = "24 h left", [3599] = "60 min left", [1] = "1 min left", [0] = "ended", [-5] = "ended" } do
		assert(Shared.timeLeft(seconds) == text, "timeLeft(" .. seconds .. ") = " .. Shared.timeLeft(seconds))
	end
	local crown, galaxy = Shared.rentPrice("GunCrown"), Shared.rentPrice("GunGalaxy")
	assert(crown and crown.gems == 150 and crown.sparks == 400 and galaxy and galaxy.gems == 75 and galaxy.sparks == 150, "rentPrice Mythic and Legendary")
	assert(Shared.rentPrice("GunArctic") == nil and Shared.rentPrice("ShotSupernova") == nil and Shared.rentPrice("Nope") == nil, "rentPrice nil")
	-- M51: Dawn Gems
	for _, row in { { "Pack80", false, 240 }, { "Pack80", true, 480 }, { "Pack400", false, 1300 }, { "Pack400", true, 2600 }, { "Pack800", true, 5400 }, { "Pack1700", false, 6000 }, { "Pack4500", true, 33600 } } do
		assert(Shared.gemsFor(row[1], row[2]) == row[3], "gemsFor(" .. row[1] .. ", " .. tostring(row[2]) .. ")")
	end
	assert(Shared.gemsFor("Hint", true) == nil and Shared.gemsFor("Nope", false) == nil, "gemsFor not a pack")
	for _, pack in Shared.GemPacks do -- the bonus shown is the real one, rounded to within a point
		local real = (pack.gems / (pack.robux * 3) - 1) * 100
		assert(math.abs(pack.bonus - real) < 1, "bonus of " .. pack.key)
		assert(Shared.C.Products[pack.key] ~= nil, "no product key for " .. pack.key)
	end
	for _, row in { { "Skin", "GunArctic", 300 }, { "Skin", "GunEmber", 600 }, { "Skin", "GunGalaxy", 1200 }, { "Skin", "GunCrown", 2400 }, { "Crate", 1, 160 }, { "Crate", 10, 1440 }, { "Rent", "GunGalaxy", 75 }, { "Rent", "GunCrown", 150 }, { "Vip", nil, 600 } } do
		assert(Shared.gemPrice(row[1], row[2]) == row[3], "gemPrice(" .. row[1] .. ", " .. tostring(row[2]) .. ")")
	end
	for _, row in { { "Skin", "GunAurora" }, { "Skin", "GunJade" }, { "Skin", "GunSoundcheck" }, { "Skin", "ShotEmber" }, { "Skin", "Nope" }, { "Skin", 5 }, { "Crate", 2 }, { "Crate", "1" }, { "Crate", 10.5 }, { "Rent", "GunArctic" }, { "Rent", 7 }, { "Nope", "GunCrown" } } do
		assert(Shared.gemPrice(row[1], row[2]) == nil, "gemPrice(" .. row[1] .. ", " .. tostring(row[2]) .. ") is nil")
	end
	assert(Shared.C.Crate10Gems == Shared.C.CrateGems * 9, "ten pulls for the price of nine")
	assert(Shared.hintText(1, 0, "Solo") == "Press E. Night jumps go higher. Climb the big stone step.", "hintText(1,0)")
	assert(Shared.hintText(4, 1, "Duo") == "Pick different lanes. Jump, then press E at take-off.", "hintText(4,1,Duo)")
	assert(Shared.hintText(4, 1, "Solo") == "Jump toward the lamp whose colour is NOT the stone you stand on.", "hintText(4,1,Solo)")
	assert(Shared.hintText(1, 9, "Solo") == "Look closely at the other world.", "hintText no entry")
	assert(Shared.hintText(1, 2, "Solo") == "Jump from the last petal and press E in the air.", "hintText(1,2)")
	assert(Shared.hintText(7, 3, "Duo") == Shared.hintText(7, 3, "Solo"), "one text for both modes")
	assert(Shared.hintText(7, 8, "Duo") == "Wait for the right half of the clock, then cross together.", "hintText(7,8)")
	assert(Shared.hintText(5, 0, "Duo") == "Press 1 for the Portal Gun. Click a brass wall. Each world has its own portal. Then light the 3 tower seals.", "hintText(5,0)")
	assert(Shared.hintText(6, 2, "Duo") == "Teal tower: Night portal on the island wall, Day portal on the shore wall, walk in. The beam only hits by day: on the plate, press E once it swings away.", "hintText(6,2,Duo)")
	-- M40
	assert(Shared.sealText("", nil) == "Light the gold, teal and violet tower seals, in any order. Each opens a gate in the stone exit vault.", "sealText goal")
	assert(Shared.sealText("B", "B") == "Teal seal lit! 1 of 3. Still dark: the gold and violet towers.", "sealText B")
	assert(Shared.sealText("AB", "A") == "Gold seal lit! 2 of 3. Still dark: the violet tower.", "sealText AB")
	assert(Shared.sealText("ABC", "C") == "Violet seal lit! 3 of 3. The exit vault is open: its tunnel leads to the Dawn Gate.", "sealText ABC")
	assert(Shared.sealText("AC", nil) == "2 of 3 seals lit. Still dark: the teal tower.", "sealText AC hint")
	assert(Shared.sealText("ABC", nil) == "3 of 3 seals lit. The exit vault is open: its tunnel leads to the Dawn Gate.", "sealText ABC hint")
	assert(Shared.sealHalfText("B", false) == "Half the teal seal! Its other plate must be on at the same time.", "sealHalfText B")
	assert(Shared.sealHalfText("C", true) == "Half the violet seal! Its beam must be on at the same time.", "sealHalfText C")
	for _, row in { { 0, "" }, { 1, "" }, { 2, "OutlineRose" }, { 3, "OutlineRose" }, { 4, "OutlineRose,FlashStarburst" }, { 5, "OutlineRose,FlashStarburst,LanternMoonglass" } } do
		assert(table.concat(Shared.shardCosmetics(row[1]), ",") == row[2], "shardCosmetics(" .. row[1] .. ")")
	end
	local function noPass(_)
		return false
	end
	local function allPasses(_)
		return true
	end
	assert(Shared.canWear("Trail", "TrailSunribbon", noPass, 5) == false, "trail without the pass")
	assert(Shared.canWear("Trail", "TrailSunribbon", allPasses, 0) == true, "trail with the pass")
	assert(Shared.canWear("Outline", "OutlineRose", noPass, 2) == true, "OutlineRose with 2 shards")
	assert(Shared.canWear("Outline", "OutlineRose", allPasses, 1) == false, "OutlineRose with 1 shard")
	assert(Shared.canWear("Lantern", "Default", noPass, 0) == true, "Default")
	assert(Shared.canWear("Trail", "None", noPass, 0) == true, "no trail")
	assert(Shared.canWear("Flash", "FlashNope", allPasses, 5) == false, "unknown id")
	assert(not Shared.ownsAll(1), "ownsAll: not the owner") -- M49
	assert(Shared.shardCount("") == 0 and Shared.shardCount("L1,L3") == 2 and Shared.shardCount(nil) == 0, "shardCount")
	-- M30
	for _, row in { { 0, "GunArctic" }, { 0.6999, "GunMint" }, { 0.70, "GunSakura" }, { 0.95, "GunWyrmfire" }, { 0.99, "GunPrism" }, { 0.9999, "GunCrown" } } do
		assert(Shared.rollCrate(row[1]) == row[2], "rollCrate(" .. row[1] .. ")")
	end
	local oddsSum = 0
	for _, row in Shared.crateOdds() do
		oddsSum += row.chance
	end
	assert(#Shared.crateOdds() == 22 and math.abs(oddsSum - 100) < 1e-6, "crateOdds sum 100")
	assert(Shared.canWear("Gun", "GunJade", noPass, 0) == true, "free colour")
	assert(Shared.canWear("Gun", "GunEmber", noPass, 5) == false, "crate skin not owned")
	assert(Shared.canWear("Gun", "GunEmber", function(id) return id == "GunEmber" end, 0) == true, "crate skin owned")
	-- M31 (PLAN.md M31)
	for _, row in { { 0, "ShotEmber" }, { 0.70, "ShotComet" }, { 0.92, "GunAurora" }, { 0.99, "GunStarforged" }, { 0.9999, "ShotSupernova" } } do
		assert(Shared.rollCrate(row[1], "Spark") == row[2], "rollCrate(" .. row[1] .. ", Spark)")
	end
	local sparkSum = 0
	for _, row in Shared.crateOdds("Spark") do
		sparkSum += row.chance
	end
	assert(#Shared.crateOdds("Spark") == 14 and math.abs(sparkSum - 100) < 1e-6, "Spark odds: 14 rows, sum 100")
	for _, row in { { 0, 0, 100, 1, true }, { 99, 6, 100, 7, true }, { 100, 7, 100, 7, false }, { 98, 7, 100, 1, true }, { 99, 21, 100, 1, true } } do
		local streak, newDay = Shared.loginStep(row[1], row[2], row[3])
		assert(streak == row[4] and newDay == row[5], string.format("loginStep(%d, %d, %d)", row[1], row[2], row[3]))
	end
	assert(Shared.loginReward(7) == "skin" and Shared.loginReward(14) == "shot" and Shared.loginReward(21) == "exclusive" and Shared.loginReward(3) == "sparks", "loginReward")
	for _, row in { { 0, 1 }, { 0.2999, 1 }, { 0.30, 2 }, { 0.9994, 7 }, { 0.9995, 8 } } do
		assert(Shared.rollWheel(row[1]) == row[2], "rollWheel(" .. row[1] .. ")")
	end
	local wheelSum = 0
	for _, segment in Shared.Wheel do
		wheelSum += segment.weight
	end
	assert(#Shared.Wheel == 8 and math.abs(wheelSum - 100) < 1e-6, "wheel weights sum 100")
	assert(Shared.sparksCapped(0, 30, 600) == 30 and Shared.sparksCapped(590, 30, 600) == 10 and Shared.sparksCapped(600, 60, 600) == 0, "sparksCapped")
	assert(Shared.crateItem("ShotEclipse") ~= nil and Shared.crateItem("GunJade") == nil, "crateItem")

	assert(Shared.flipPhase(0) == "Day", "flipPhase(0)")
	assert(Shared.flipPhase(5.99) == "Day", "flipPhase(5.99)")
	assert(Shared.flipPhase(6.1) == "Night", "flipPhase(6.1)")
	assert(Shared.flipPhase(12) == "Day", "flipPhase(12)")
	assert(Shared.secondsToFlip(5.5) == 0.5, "secondsToFlip(5.5)")
	assert(Shared.secondsToFlip(6) == 6, "secondsToFlip(6)")
	assert(Shared.formatTime(83456) == "1:23.45", "formatTime(83456)")
	assert(Shared.formatTime(5000) == "0:05.00", "formatTime(5000)")
	assert(Shared.formatTime(3725999) == "62:05.99", "formatTime(3725999)")

	-- portalSpot and throughPortal, the examples of PLAN.md M16.
	local function close(a: Vector3, b: Vector3): boolean
		return (a - b).Magnitude < 1e-4
	end
	local face = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1))
	local spot = Shared.portalSpot(face, Vector2.new(10, 10), Vector3.new(4.5, 0, 0))
	assert(spot and close(spot.Position, Vector3.new(3, 0, 0)), "portalSpot near the side edge")
	spot = Shared.portalSpot(face, Vector2.new(10, 10), Vector3.new(0, 4, 0))
	assert(spot and close(spot.Position, Vector3.new(0, 1.5, 0)), "portalSpot near the top edge")
	assert(close(spot.LookVector, face.LookVector), "portalSpot keeps the face's orientation")
	assert(Shared.portalSpot(face, Vector2.new(3, 10), Vector3.zero) == nil, "portalSpot face too narrow")
	spot = Shared.portalSpot(face, Vector2.new(4, 7), Vector3.new(1.5, -2, 0))
	assert(spot and close(spot.Position, Vector3.zero), "portalSpot exact fit")
	local out, outDir = Shared.throughPortal(
		CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1)),
		CFrame.lookAt(Vector3.new(100, 0, 0), Vector3.new(101, 0, 0)),
		Vector3.new(1, 2, 0),
		Vector3.new(0, 0, -1)
	)
	assert(close(out, Vector3.new(100, 2, 1)), "throughPortal position")
	assert(close(outDir, Vector3.new(1, 0, 0)), "throughPortal direction")

	assert(Shared.other("Day") == "Night", "other(Day)")
	assert(Shared.other("Night") == "Day", "other(Night)")

	local dayPart = Instance.new("Part")
	CollectionService:AddTag(dayPart, "DayOnly")
	assert(Shared.partWorld(dayPart) == "Day", "DayOnly part")
	assert(Shared.visibleIn(dayPart, "Day") == true, "DayOnly part seen from Day")
	assert(Shared.visibleIn(dayPart, "Night") == false, "DayOnly part seen from Night")

	local nightModel = Instance.new("Model")
	CollectionService:AddTag(nightModel, "NightOnly")
	local inside = Instance.new("Part")
	inside.Parent = nightModel
	assert(Shared.partWorld(inside) == "Night", "untagged part in a NightOnly model")

	local ownTag = Instance.new("Part")
	CollectionService:AddTag(ownTag, "DayOnly")
	ownTag.Parent = nightModel
	assert(Shared.partWorld(ownTag) == "Day", "a part's own tag counts first")

	local plain = Instance.new("Part")
	assert(Shared.partWorld(plain) == "Both", "untagged part")
	assert(Shared.visibleIn(plain, "Night") == true, "untagged part seen from Night")

	-- isSolid: the built value wins once remembered, the live value before that.
	assert(Shared.isSolid(plain) == true, "isSolid before rememberPart")
	Shared.rememberPart(plain)
	plain.CanCollide = false
	assert(Shared.isSolid(plain) == true, "isSolid after hiding")
	Shared.rememberPart(plain)
	assert(Shared.isSolid(plain) == true, "rememberPart only stores the first value")

	dayPart:Destroy()
	nightModel:Destroy()
	plain:Destroy()

	-- M43
	for _, e in { { 1000, 1000, 1, 1016 }, { 1000, 1000, 0, 984 }, { 1000, 1200, 1, 1024 }, { 1200, 1000, 0, 1176 }, { 1200, 1000, 1, 1208 }, { 1016, 1000, 0, 999 }, { 105, 105, 0, 100 } } do
		assert(Shared.elo(e[1], e[2], e[3]) == e[4], string.format("elo(%d, %d, %d)", e[1], e[2], e[3]))
	end
	for _, e in { { 0, 2 }, { 0.5, 6 }, { 0.99, 10 }, { 1, 10 }, { -0.2, 2 } } do
		assert(Shared.raceLevel(e[1]) == e[2], "raceLevel(" .. e[1] .. ")")
	end
	-- M54: mirrors (level-8 4.1) and ember plates (level-9 4.1)
	for _, e in { { V(1, 0, 0), V(-1, 0, -1).Unit, V(0, 0, -1) }, { V(0, 0, -1), V(1, 0, 1).Unit, V(1, 0, 0) }, { V(1, 0, 0), V(-1, 0, 1).Unit, V(0, 0, 1) } } do
		assert((Shared.reflect(e[1], e[2]) - e[3]).Magnitude < 1e-6, "reflect " .. tostring(e[1]) .. " off " .. tostring(e[2]))
	end
	assert(Shared.emberPressed(false, 10, 6, 15.9) and not Shared.emberPressed(false, 10, 6, 16.1), "ember: off 6 s after leaving")
	assert(Shared.emberPressed(false, 15, 6, 20.9) and not Shared.emberPressed(false, 15, 6, 21.1), "ember: back on at 14, off at 15")
	assert(Shared.emberPressed(true, nil, 6, 0) and not Shared.emberPressed(false, nil, 6, 0) and not Shared.emberPressed(false, 10, 0, 10.1), "ember: a body; never pressed; a plain plate")
	assert(Shared.sealText("C", "C", 8) == "Ember seal lit! 1 of 3. Still dark: the gold and teal towers.", "sealText C on Level 8")
	assert(Shared.sealText("AB", nil, 9) == "2 of 3 seals lit. Still dark: the ember tower.", "sealText AB on Level 9")
	assert(Shared.sealHalfText("C", true, 10) == "Half the ember seal! Its beam must be on at the same time.", "sealHalfText C on Level 10")
	for _, e in { { 0, 4, 0 }, { 2, 4, 0.4 }, { 4, 4, 0.8 }, { 9, 4, 0.8 }, { 0, 0, 0 } } do
		assert(math.abs(Shared.raceProgress(e[1], e[2]) - e[3]) < 1e-9, string.format("raceProgress(%d, %d)", e[1], e[2]))
	end
	assert(Shared.raceResultText("Won", "Finished") == "You win!", "raceResultText Won")
	assert(Shared.raceResultText("Won", "Left") == "Your rival left. You win!", "raceResultText Won Left")
	assert(Shared.raceResultText("Lost", "Finished") == "Your rival finished first", "raceResultText Lost")
	assert(Shared.raceResultText("Lost", "Left") == "You left the race", "raceResultText Lost Left")
	assert(Shared.raceResultText("NoWinner", "TimeUp") == "Time's up. No winner", "raceResultText NoWinner")
	assert(Shared.raceResultText("Cancelled", "NoShow") == "Your rival did not arrive. No rating change", "raceResultText Cancelled")

	-- M50: the tutorial's signs and the Controls card, per device
	assert(Shared.tutorialSign(1, "Keyboard", "Solo") == "Two worlds\n" .. string.gsub(Shared.Tutorial[1].text, "{Switch}", "Press E"), "tutorialSign 1 Keyboard")
	assert(string.find(Shared.tutorialSign(1, "Touch", "Solo"), "Tap Switch", 1, true) and not string.find(Shared.tutorialSign(1, "Touch", "Solo"), "press E", 1, true), "tutorialSign 1 Touch")
	assert(string.find(Shared.tutorialSign(1, "Gamepad", "Solo"), "Press Y", 1, true), "tutorialSign 1 Gamepad")
	assert(string.sub(Shared.tutorialSign(0, "Touch", "Solo"), 1, 22) == "Welcome!\nUse the stick", "tutorialSign 0 Touch")
	assert(Shared.tutorialSign(5, "Keyboard", "Duo") ~= Shared.tutorialSign(5, "Keyboard", "Solo"), "tutorialSign 5 Duo")
	assert(Shared.tutorialSign(2, "Keyboard", "Duo") == Shared.tutorialSign(2, "Keyboard", "Solo"), "tutorialSign 2 Duo")
	assert(Shared.tutorialSign(14, "Keyboard", "Solo") == "", "tutorialSign 14")
	for k = 0, 13 do
		for _, kind in { "Keyboard", "Touch", "Gamepad" } do
			for _, mode in { "Solo", "Duo" } do
				local sign = Shared.tutorialSign(k, kind, mode)
				assert(sign ~= "" and not string.find(sign, "{", 1, true) and #sign <= 200, string.format("tutorialSign(%d, %s, %s)", k, kind, mode))
			end
		end
	end
	assert(Shared.inputKind(Enum.UserInputType.Touch, false) == "Touch", "inputKind Touch")
	assert(Shared.inputKind(Enum.UserInputType.Gamepad1, false) == "Gamepad", "inputKind Gamepad1")
	assert(Shared.inputKind(Enum.UserInputType.Keyboard, true) == "Keyboard", "inputKind Keyboard")
	assert(Shared.inputKind(Enum.UserInputType.MouseMovement, false) == "Keyboard", "inputKind MouseMovement")
	assert(Shared.inputKind(Enum.UserInputType.None, true) == "Touch", "inputKind None on a phone")
	assert(Shared.inputKind(Enum.UserInputType.None, false) == "Keyboard", "inputKind None on a PC")
	assert(#Shared.controlRows("Keyboard") == 15 and #Shared.controlRows("Touch") == 13 and #Shared.controlRows("Gamepad") == 14, "controlRows sizes")
	assert(Shared.controlRows("Keyboard")[15][2] == "Hold Shift" and Shared.controlRows("Touch")[13][2] == "Hold Sprint", "controlRows sprint (M57)")
	assert(string.find(Shared.tutorialSign(7, "Keyboard", "Solo"), "open islands, hold Shift to sprint.", 1, true), "tutorialSign 7 sprint (M57)")
	-- M57: Shared.walkSpeed
	assert(Shared.walkSpeed(5, "Run", true, true) == 24, "walkSpeed sprint on Level 5")
	assert(Shared.walkSpeed(5, "Run", true, false) == 16, "walkSpeed no sprint in the air")
	assert(Shared.walkSpeed(5, "Run", false, true) == 16, "walkSpeed key up")
	assert(Shared.walkSpeed(7, "Run", true, true) == 16, "walkSpeed Level 7 is no island")
	assert(Shared.walkSpeed(10, "Lobby", true, true) == 16, "walkSpeed not in the lobby")
	assert(Shared.walkSpeed(nil, nil, true, true) == 16, "walkSpeed no level yet")
	assert(Shared.controlRows("Keyboard")[14][2] == "Ctrl", "controlRows Ctrl (M53)")
	assert(string.find(Shared.tutorialSign(0, "Keyboard", "Solo"), "Press Ctrl to show or hide the mouse pointer. Hop up", 1, true), "tutorialSign 0 Keyboard Ctrl")
	assert(not string.find(Shared.tutorialSign(0, "Touch", "Solo"), "Ctrl", 1, true) and not string.find(Shared.tutorialSign(0, "Gamepad", "Solo"), "Ctrl", 1, true), "tutorialSign 0 no Ctrl off PC")
	assert(Shared.controlRows("Touch")[5][2] == "Switch button" and Shared.controlRows("Keyboard")[5][2] == "E", "controlRows switch")

	print("[Shared] self-test ok")
end

return Shared
