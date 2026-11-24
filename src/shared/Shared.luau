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

	HintSeconds = 10, -- how long a hint shows the other world
	HintGhostTransparency = 0.7, -- how the other world's parts look during a hint
	CalloutCooldown = 1.5, -- seconds between callouts, per player
	CalloutShowTime = 2, -- seconds the partner's callout banner stays up
	SkipShowAfter = 180, -- seconds in a level before the Menu offers Skip

	-- The Portal Lens (PLAN.md 2.14, M16).
	LensLevel = 5, -- the Lens is given on this level and every later one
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
	Products = { SkipLevel = 0, Hint = 0 },
	Passes = { FlashPack = 0, OutlineTints = 0, Trails = 0, LanternSkins = 0 },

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
Shared.Slots = { "Flash", "Outline", "Trail", "Lantern" }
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
}

-- The item with this id in this slot, or nil.
function Shared.cosmetic(slot: string, id: string): { [string]: any }?
	for _, item in Shared.Cosmetics[slot] or {} do
		if item.id == id then
			return item
		end
	end
	return nil
end

-- How many shards a Shards attribute holds: "" -> 0, "L1,L3" -> 2.
function Shared.shardCount(text: any): number
	if typeof(text) ~= "string" or text == "" then
		return 0
	end
	return #string.split(text, ",")
end

-- May someone with these passes and this many shards wear it? "Default" is always allowed.
function Shared.canWear(slot: string, id: string, hasPass: (string) -> boolean, shards: number): boolean
	if id == "Default" then
		return true
	end
	local item = Shared.cosmetic(slot, id)
	if not item then
		return false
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
	-- Levels 5 and 6 (M18): section 9 of level-5-lens-workshop.md and level-6-mirror-works.md.
	[5] = {
		[0] = "Press 1 for the Lens. Click a brass wall. Each world has its own portal.",
		-- M24 island: Orders 1 to 3 are sites A to C, done in any order.
		[1] = "Portal onto the night stack. Jump under the sun deck and press E at the top.",
		[2] = "Walk into the sun pen at night, press E inside. Day portal on its wall, then the cube.",
		[3] = "Beam pair first. Then hop the night stones east and stand on the moon plate.",
	},
	[6] = {
		[0] = "Far brass wall first, press E, then the near one, and walk in.",
		[1] = {
			Solo = "Stand on the sun plate and press E: your echo holds the gate. Cross the night bridge.",
			Duo = "One of you holds the sun plate while the other walks through.",
		},
		[2] = {
			Solo = "Night portal below, Day portal up top. Bring the sun cube down to the moon plate, go back up.",
			Duo = "One stays on the moon plate. The other portals over to the sun plate.",
		},
		[3] = {
			Solo = "Send the beam through your pair. Then let your echo hold the moon plate.",
			Duo = "Make the beam pair. One holds the moon plate, the other walks out.",
		},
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

-- The hint for a checkpoint Order of a level, in the current Mode ("Solo" or "Duo").
function Shared.hintText(level: number, order: number, mode: string): string
	local entry = Shared.Hints[level] and Shared.Hints[level][order]
	if type(entry) == "table" then
		return entry[mode] or entry.Solo
	end
	return entry or "Look closely at the other world."
end

-- Runs the examples from PLAN.md 5.3 for the pure functions. Errors on the first failure.
function Shared.selfTest()
	assert(Shared.hintText(1, 0, "Solo") == "Press E. Night jumps go higher. Climb the big stone step.", "hintText(1,0)")
	assert(Shared.hintText(4, 1, "Duo") == "Pick different lanes. Jump, then press E at take-off.", "hintText(4,1,Duo)")
	assert(Shared.hintText(4, 1, "Solo") == "Jump toward the lamp whose colour is NOT the stone you stand on.", "hintText(4,1,Solo)")
	assert(Shared.hintText(1, 9, "Solo") == "Look closely at the other world.", "hintText no entry")
	assert(Shared.hintText(1, 2, "Solo") == "Jump from the last petal and press E in the air.", "hintText(1,2)")
	assert(Shared.hintText(7, 3, "Duo") == Shared.hintText(7, 3, "Solo"), "one text for both modes")
	assert(Shared.hintText(7, 8, "Duo") == "Wait for the right half of the clock, then cross together.", "hintText(7,8)")
	assert(Shared.hintText(5, 0, "Duo") == "Press 1 for the Lens. Click a brass wall. Each world has its own portal.", "hintText(5,0)")
	assert(Shared.hintText(6, 2, "Duo") == "One stays on the moon plate. The other portals over to the sun plate.", "hintText(6,2,Duo)")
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
	assert(Shared.shardCount("") == 0 and Shared.shardCount("L1,L3") == 2 and Shared.shardCount(nil) == 0, "shardCount")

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

	print("[Shared] self-test ok")
end

return Shared
