-- Shared (ModuleScript) -> ReplicatedStorage.Shared
-- Milestones M1 to M9: constants, the auto-flip clock, run times,, which world a part belongs to, the blocking test, a self-test.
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
	BoardRefresh = 60, -- seconds between leaderboard refreshes
	AutosaveEvery = 120, -- seconds between saves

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
			Lighting = { Brightness = 1.2, OutdoorAmbient = Color3.fromHex("3A3A8C") },
			Atmosphere = {
				Density = 0.35,
				Haze = 1.5,
				Glare = 0,
				Color = Color3.fromHex("4B3FA8"),
				Decay = Color3.fromHex("2A2466"),
			},
			Bloom = { Intensity = 1.0, Size = 32, Threshold = 0.9 },
			ColorCorrection = { Saturation = 0.10, Contrast = 0.10, TintColor = Color3.fromHex("D8E4FF") },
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

-- Runs the examples from PLAN.md 5.3 for the pure functions. Errors on the first failure.
function Shared.selfTest()
	assert(Shared.flipPhase(0) == "Day", "flipPhase(0)")
	assert(Shared.flipPhase(5.99) == "Day", "flipPhase(5.99)")
	assert(Shared.flipPhase(6.1) == "Night", "flipPhase(6.1)")
	assert(Shared.flipPhase(12) == "Day", "flipPhase(12)")
	assert(Shared.secondsToFlip(5.5) == 0.5, "secondsToFlip(5.5)")
	assert(Shared.secondsToFlip(6) == 6, "secondsToFlip(6)")
	assert(Shared.formatTime(83456) == "1:23.45", "formatTime(83456)")
	assert(Shared.formatTime(5000) == "0:05.00", "formatTime(5000)")
	assert(Shared.formatTime(3725999) == "62:05.99", "formatTime(3725999)")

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
