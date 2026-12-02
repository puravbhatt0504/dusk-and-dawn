-- GameServer (Script) -> ServerScriptService.GameServer
-- Milestones M2 to M9: the server owns each player's world (PLAN.md 2.4), enforces the
-- switch cooldown (2.2), runs checkpoints, hazards, KillY and Reset (2.6), plates, signals
-- and movers (5.5), the solo echo (2.5), the Solo/Duo mode (4.1), the level flow
-- (exit, level complete, moving the team to the next level), sweepers (5.5), the
-- lantern with its pedestals (2.7), zones with linked switching and jump-flip (2.8),
-- auto-flip (2.9), the end of the run (5.8), saved progress, Star Shards, leaderboards,
-- Level Select (5.7, 5.8, E14), and the Skip and Hint products, hints, equipping
-- cosmetics (trails are made here) and callouts (2.11, 5.9).
-- Contract: PLAN.md section 5.3, script 2, and 5.4 (remotes).

local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C
local Data = require(script.Parent:WaitForChild("Data"))
local Shop = require(script.Parent:WaitForChild("Shop"))
local Portals = require(script.Parent:WaitForChild("Portals"))
local Rewards = require(script.Parent:WaitForChild("Rewards"))
local Pvp = require(script.Parent:WaitForChild("Pvp")) -- M43

Shared.selfTest()
Data.selfTest()
if RunService:IsStudio() then
	Pvp.selfTest()
end

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestSwitch = remotes:WaitForChild("RequestSwitch") :: RemoteEvent
local switchDenied = remotes:WaitForChild("SwitchDenied") :: RemoteEvent
local requestReset = remotes:WaitForChild("RequestReset") :: RemoteEvent
local notify = remotes:WaitForChild("Notify") :: RemoteEvent
local shootPortal = remotes:WaitForChild("ShootPortal") :: RemoteEvent

-- Players never bump into each other (PLAN.md 2.10).
if not PhysicsService:IsCollisionGroupRegistered("Characters") then
	PhysicsService:RegisterCollisionGroup("Characters")
end
PhysicsService:CollisionGroupSetCollidable("Characters", "Characters", false)

----------------------------------------------------------------------------------------
-- Levels (PLAN.md 5.2, 5.5, 5.6)
----------------------------------------------------------------------------------------

type Mover = { inst: PVInstance, start: CFrame, goal: CFrame, time: number, latch: boolean, alpha: number, target: number }
type Signal = { plates: { BasePart }, movers: { Mover }, on: boolean, latched: boolean }
type Sweeper = { model: Model, base: CFrame, degrees: number, time: number }
type Level = {
	folder: Instance,
	killY: number,
	checkpoints: { [number]: BasePart },
	signals: { [string]: Signal },
	sweepers: { Sweeper },
	hazards: { BasePart },
	-- Lantern levels only (PLAN.md 2.7). pedestals is sorted by Order.
	pedestals: { BasePart },
	lantern: Model?,
	lanternHalf: number, -- from the lantern's pivot down to its underside
	lastPedestal: BasePart?, -- the last pedestal the lantern was placed on
	lanternOn: BasePart?, -- the pedestal it stands on now; nil while it is carried
	zones: { BasePart }, -- Zone parts with a valid SwitchMode (PLAN.md 2.8, 2.9)
}
local plateMaterial: { [BasePart]: Enum.Material } = {}

-- How far a sweeper has swung, in degrees, at time t: back and forth over `degrees` in total,
-- once every `time` seconds. t is the server clock, so equal SweepTimes swing in step.
local function sweepAngle(degrees: number, time: number, t: number): number
	return degrees / 2 * math.sin(2 * math.pi * t / time)
end
assert(sweepAngle(120, 8, 0) == 0, "sweepAngle at t = 0")
assert(math.abs(sweepAngle(120, 8, 2) - 60) < 1e-6, "sweepAngle at a quarter of SweepTime")
assert(math.abs(sweepAngle(120, 8, 6) + 60) < 1e-6, "sweepAngle at three quarters of SweepTime")

-- The Sweeper models of one level (PLAN.md 5.5). The Heartbeat loop further down swings the
-- ones in the level being played around their PrimaryPart.
local function startSweepers(folder: Instance): { Sweeper }
	local found: { Sweeper } = {}
	for _, model in CollectionService:GetTagged("Sweeper") do
		if model:IsDescendantOf(folder) then
			if not model:IsA("Model") or not model.PrimaryPart then
				warn("[GameServer] builder error: Sweeper " .. model:GetFullName() .. " is not a Model with a PrimaryPart")
				continue
			end
			local degrees = model:GetAttribute("SweepDegrees")
			local time = model:GetAttribute("SweepTime")
			table.insert(found, {
				model = model,
				base = model:GetPivot(),
				degrees = if typeof(degrees) == "number" then degrees else 90,
				time = if typeof(time) == "number" and time > 0 then time else 4,
			})
		end
	end
	return found
end

-- Reads one level folder: KillY, checkpoints by Order, signals with their plates and movers.
-- Every builder error (PLAN.md 5.6) is warned about here, once, when the server starts.
local function readLevel(folder: Instance): Level
	local data: Level = {
		folder = folder,
		killY = -math.huge,
		checkpoints = {},
		signals = {},
		sweepers = startSweepers(folder),
		hazards = {},
		pedestals = {},
		lantern = nil,
		lanternHalf = 0,
		lastPedestal = nil,
		lanternOn = nil,
		zones = {},
	}
	for _, part in CollectionService:GetTagged("Zone") do
		if part:IsA("BasePart") and part:IsDescendantOf(folder) then
			local mode = part:GetAttribute("SwitchMode")
			if mode == "Linked" or mode == "AutoFlip" or mode == "NoSwitch" then
				table.insert(data.zones, part)
			else
				warn("[GameServer] builder error: Zone " .. part:GetFullName() .. " needs SwitchMode Linked, AutoFlip or NoSwitch")
			end
		end
	end
	for _, part in CollectionService:GetTagged("Hazard") do
		if part:IsA("BasePart") and part:IsDescendantOf(folder) then
			table.insert(data.hazards, part)
		end
	end
	if typeof(folder:GetAttribute("KillY")) == "number" then
		data.killY = folder:GetAttribute("KillY")
	else
		warn("[GameServer] builder error: " .. folder:GetFullName() .. " has no KillY attribute")
	end

	for _, part in CollectionService:GetTagged("Checkpoint") do
		if part:IsA("BasePart") and part:IsDescendantOf(folder) and not CollectionService:HasTag(part, "Pedestal") then
			local order = part:GetAttribute("Order")
			if typeof(order) ~= "number" then
				warn("[GameServer] builder error: checkpoint " .. part:GetFullName() .. " has no Order")
			elseif data.checkpoints[order] then
				warn("[GameServer] builder error: two checkpoints with Order " .. order .. ": " .. part:GetFullName())
			else
				data.checkpoints[order] = part
			end
		end
	end
	if not data.checkpoints[0] then
		warn("[GameServer] builder error: " .. folder:GetFullName() .. " has no checkpoint with Order 0")
	end

	-- Pedestals and the lantern (PLAN.md 2.7, 5.6)
	local pedestalOrders: { [number]: boolean } = {}
	for _, part in CollectionService:GetTagged("Pedestal") do
		if part:IsA("BasePart") and part:IsDescendantOf(folder) then
			local order = part:GetAttribute("Order")
			if Shared.partWorld(part) ~= "Both" then
				warn("[GameServer] builder error: pedestal " .. part:GetFullName() .. " has a world tag")
			elseif typeof(order) ~= "number" then
				warn("[GameServer] builder error: pedestal " .. part:GetFullName() .. " has no Order")
			elseif data.checkpoints[order] or pedestalOrders[order] then
				warn("[GameServer] builder error: two checkpoints with Order " .. order .. ": " .. part:GetFullName())
			else
				pedestalOrders[order] = true
				table.insert(data.pedestals, part)
			end
		end
	end
	table.sort(data.pedestals, function(a, b)
		return a:GetAttribute("Order") < b:GetAttribute("Order")
	end)
	if data.pedestals[1] then
		for order, part in data.checkpoints do
			if order > data.pedestals[1]:GetAttribute("Order") then
				warn("[GameServer] builder error: plain checkpoint after the first pedestal: " .. part:GetFullName())
			end
		end
	end
	for _, model in CollectionService:GetTagged("Lantern") do
		if model:IsDescendantOf(folder) then
			if not model:IsA("Model") or not model.PrimaryPart then
				warn("[GameServer] builder error: Lantern " .. model:GetFullName() .. " is not a Model with a PrimaryPart")
			elseif data.lantern then
				warn("[GameServer] builder error: a second Lantern: " .. model:GetFullName())
			elseif not data.pedestals[1] then
				warn("[GameServer] builder error: Lantern " .. model:GetFullName() .. " but no pedestal in its level")
			else
				-- The lantern never blocks, trips or weighs on anyone, and holds together.
				for _, inst in model:GetDescendants() do
					if inst:IsA("BasePart") then
						inst.Anchored = true
						inst.CanCollide = false
						inst.CanTouch = false
						inst.CanQuery = false
						inst.Massless = true
						if inst ~= model.PrimaryPart then
							local weld = Instance.new("WeldConstraint")
							weld.Part0 = model.PrimaryPart
							weld.Part1 = inst
							weld.Parent = inst
						end
					end
				end
				Shared.dressLantern(model) -- M39: the mesh (M41: dressLantern welds it itself)
				local boxCFrame, boxSize = model:GetBoundingBox()
				data.lantern = model
				data.lanternHalf = model:GetPivot().Position.Y - (boxCFrame.Position.Y - boxSize.Y / 2)
			end
		end
	end

	local function signalFor(part: Instance): Signal?
		local name = part:GetAttribute("Signal")
		if typeof(name) ~= "string" or name == "" then
			warn("[GameServer] builder error: " .. part:GetFullName() .. " has no Signal")
			return nil
		end
		data.signals[name] = data.signals[name] or { plates = {}, movers = {}, on = false, latched = false }
		return data.signals[name]
	end
	for _, tag in { "Plate", "LaserReceiver" } do -- a receiver is a plate of its Signal (2.14)
		for _, part in CollectionService:GetTagged(tag) do
			if part:IsA("BasePart") and part:IsDescendantOf(folder) then
				local signal = signalFor(part)
				if signal then
					table.insert(signal.plates, part)
					plateMaterial[part] = part.Material
					part:SetAttribute("Pressed", false)
				end
			end
		end
	end
	for _, inst in CollectionService:GetTagged("Mover") do
		if inst:IsA("PVInstance") and inst:IsDescendantOf(folder) then
			local signal = signalFor(inst)
			if signal then
				local start = inst:GetPivot()
				local offset = inst:GetAttribute("MoveOffset")
				local turn = inst:GetAttribute("TurnDegrees")
				local moveTime = inst:GetAttribute("MoveTime")
				table.insert(signal.movers, {
					inst = inst,
					start = start,
					goal = CFrame.new(start.Position + (if typeof(offset) == "Vector3" then offset else Vector3.zero))
						* CFrame.Angles(0, math.rad(if typeof(turn) == "number" then turn else 0), 0)
						* start.Rotation,
					time = if typeof(moveTime) == "number" and moveTime > 0 then moveTime else 1,
					latch = inst:GetAttribute("Latch") == true,
					alpha = 0,
					target = 0,
				})
			end
		end
	end
	for name, signal in data.signals do
		if #signal.plates == 0 or #signal.movers == 0 then
			warn(
				"[GameServer] builder error: Signal "
					.. name
					.. (if #signal.plates == 0 then " has movers but no plate" else " has plates but no mover")
			)
			data.signals[name] = nil
		end
	end
	return data
end

-- Every level is read once, when the server starts, before anything has moved.
local levels = workspace:WaitForChild("Levels")
local levelData: { [number]: Level } = {} -- by LevelIndex
for _, folder in levels:GetChildren() do
	local index = folder:GetAttribute("LevelIndex")
	if typeof(index) == "number" then
		if levelData[index] then
			warn("[GameServer] builder error: two level folders with LevelIndex " .. index .. ": " .. folder:GetFullName())
		else
			levelData[index] = readLevel(folder)
		end
	end
end
-- The last level ends the run (PLAN.md M18: follows the highest LevelIndex, 7 since M18).
local lastLevel = 0
for index in levelData do
	lastLevel = math.max(lastLevel, index)
end

-- The level being played. Only goToLevel (further down) changes these seven.
local level: Instance? = nil
local killY = -math.huge
local checkpoints: { [number]: BasePart } = {} -- by Order
local signals: { [string]: Signal } = {}
local sweepers: { Sweeper } = {}
local hazards: { BasePart } = {}
local zones: { BasePart } = {}

-- M29: a reserved server is a run server; any other server with Workspace.Lobby (Studio Play
-- too) is a lobby server. ReplicatedStorage.Phase is "Lobby" or "Run"; only goToLevel sets it.
local lobbyFolder = workspace:FindFirstChild("Lobby")
local lobbySpawn = lobbyFolder and lobbyFolder:FindFirstChild("LobbySpawn") :: BasePart?
local reservedServer = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local lobbyServer = lobbySpawn ~= nil and not reservedServer
local firstJoinAt = math.huge -- os.clock() of the first player in (PartnerGrace)
local function inLobby(): boolean
	return ReplicatedStorage:GetAttribute("Phase") == "Lobby"
end
-- Where a player with no checkpoint yet stands: the lobby before a run, else Order 0.
local function home(): BasePart?
	return if inLobby() then lobbySpawn else checkpoints[0]
end

-- M43: the PvP race this server runs (one racer per race server), or nil; set by startRace in
-- the PvP section. Until GO the racer stands anchored on Order 0 and cannot switch or shoot.
local race: any = nil
local function raceHeld(): boolean
	return race ~= nil and (race.state == "Waiting" or race.state == "Countdown")
end
local raceStep: (any) -> () = function() end -- a first checkpoint or a seal (set further down)
local finishRace: () -> () = function() end -- the racer reached the exit (set further down)

-- Is this point inside the zone's box?
local function inZone(pos: Vector3, zone: BasePart): boolean
	local offset = zone.CFrame:PointToObjectSpace(pos)
	return math.abs(offset.X) <= zone.Size.X / 2
		and math.abs(offset.Y) <= zone.Size.Y / 2
		and math.abs(offset.Z) <= zone.Size.Z / 2
end

do -- a 10 x 10 x 10 zone at the origin
	local zone = Instance.new("Part")
	zone.Size = Vector3.new(10, 10, 10)
	assert(inZone(Vector3.new(0, 0, 0), zone) == true, "inZone: centre")
	assert(inZone(Vector3.new(4.9, 0, 0), zone) == true, "inZone: just inside")
	assert(inZone(Vector3.new(5.1, 0, 0), zone) == false, "inZone: just outside")
	assert(inZone(Vector3.new(0, 6, 0), zone) == false, "inZone: above")
	zone:Destroy()
end

-- The zone of the level being played that holds this point, or nil (PLAN.md zoneModeAt:
-- the zone's SwitchMode attribute is the mode).
local function zoneAt(pos: Vector3): BasePart?
	for _, zone in zones do
		if inZone(pos, zone) then
			return zone
		end
	end
	return nil
end

----------------------------------------------------------------------------------------
-- Worlds and switching
----------------------------------------------------------------------------------------

local lastSwitch: { [Player]: number } = {}
local switchCount = 0

-- The echo (PLAN.md 2.5): solo only, one at a time, a still see-through copy of the player
-- left in the world they just switched out of.
local echoes = workspace:FindFirstChild("Echoes")
if not echoes then
	echoes = Instance.new("Folder")
	echoes.Name = "Echoes"
	echoes.Parent = workspace
end
local echo: Model? = nil

local function clearEcho()
	if echo then
		echo:Destroy()
		echo = nil
	end
end

-- ponytail: the copy keeps whatever pose the server saw at that moment (idle, or mid-jump),
-- not a fixed standing pose. Rebuild it from the HumanoidDescription if that looks wrong.
local function makeEcho(player: Player, cf: CFrame, world: string): Model?
	local character = player.Character
	if not character then
		return nil
	end
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = false
	if not copy then
		return nil
	end
	copy.Name = "Echo"
	-- The copy's Humanoid turns the body parts' collisions back on once it is in Workspace
	-- (found in Studio, 16 Nov 2026). With its state machine off it stops, but only after the
	-- parts are set once more after parenting (tried both ways in the Command Bar).
	local function walkThrough()
		for _, inst in copy:GetDescendants() do
			if inst:IsA("BasePart") then
				inst.Anchored = true
				inst.CanCollide = false
				inst.CanTouch = false
				inst.CanQuery = false
			end
		end
	end
	for _, inst in copy:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Transparency = math.max(inst.Transparency, C.EchoTransparency)
		elseif inst:IsA("Decal") then
			inst.Transparency = math.max(inst.Transparency, C.EchoTransparency)
		elseif inst:IsA("Humanoid") then
			inst.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			inst.EvaluateStateMachine = false
		elseif inst:IsA("BaseScript") or inst:IsA("ForceField") or inst:IsA("Sound") or inst:IsA("BillboardGui") then -- M34: not the VIP tag
			inst:Destroy()
		end
	end
	walkThrough()
	local outline = Instance.new("Highlight")
	outline.Name = "WorldOutline"
	outline.FillTransparency = 1
	outline.OutlineTransparency = 0
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.OutlineColor = if world == "Night" then C.OutlineNight else C.OutlineDay
	outline.Parent = copy
	copy:SetAttribute("World", world)
	copy:SetAttribute("OwnerUserId", player.UserId)
	copy:PivotTo(cf)
	copy.Parent = echoes
	task.delay(0.2, walkThrough)
	echo = copy
	return copy
end

-- 1 player -> "Solo", 2 -> "Duo" (PLAN.md 4.1). No echoes ever exist in duo.
local function updateMode(leaving: Player?)
	local count = 0
	for _, player in Players:GetPlayers() do
		if player ~= leaving then
			count += 1
		end
	end
	-- A run stops being ranked when the mode changes during it (PLAN.md 5.8, E5, E7).
	local mode = if count >= 2 then "Duo" else "Solo"
	local old = ReplicatedStorage:GetAttribute("Mode")
	if old and old ~= mode then
		if reservedServer and mode == "Duo" and os.clock() - firstJoinAt < C.PartnerGrace then
			-- M29: the lobby partner arriving just after the first player; the run starts now.
			if ReplicatedStorage:GetAttribute("Level") == 1 and ReplicatedStorage:GetAttribute("RunRanked") then
				local now = workspace:GetServerTimeNow()
				ReplicatedStorage:SetAttribute("RunStart", now)
				ReplicatedStorage:SetAttribute("LevelStart", now)
			end
		else
			ReplicatedStorage:SetAttribute("RunRanked", false)
		end
	end
	ReplicatedStorage:SetAttribute("Mode", mode)
	if count >= 2 or (echo and leaving and echo:GetAttribute("OwnerUserId") == leaving.UserId) then
		clearEcho()
	end
end

-- The only place that writes a player's World attribute.
local function setWorld(player: Player, world: string)
	if player:GetAttribute("World") ~= world then
		player:SetAttribute("World", world)
	end
	-- An echo never shares a world with its owner: switching back to it, or respawning
	-- into its world, removes it (PLAN.md 2.5).
	if echo and echo:GetAttribute("World") == world then
		clearEcho()
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Two players in the same Linked zone are a pair (PLAN.md 2.8); tickZones keeps this.
local pairOf: { [Player]: Player } = {}
local lastPairSwap = -math.huge -- the pair shares one cooldown

-- `presser` pressed the key: both players swap worlds, or neither does. A refusal to the
-- presser is sent by the caller; the partner gets theirs here.
local function linkedSwap(presser: Player, partner: Player): (boolean, string?)
	local now = os.clock()
	if now - lastPairSwap < C.ServerSwitchCooldown then
		return false, "Cooldown"
	end
	local worldA = presser:GetAttribute("World") or "Day"
	local worldB = partner:GetAttribute("World") or "Day"
	local rootA, rootB = rootOf(presser), rootOf(partner)
	if
		(rootA and Shared.wouldBlock(rootA.CFrame, Shared.other(worldA)))
		or (rootB and Shared.wouldBlock(rootB.CFrame, Shared.other(worldB)))
	then
		switchDenied:FireClient(partner, "Blocked", worldB)
		return false, "Blocked"
	end
	lastPairSwap = now
	setWorld(presser, Shared.other(worldA))
	setWorld(partner, Shared.other(worldB))
	switchCount += 1
	print(string.format("[Switch] linked: %s and %s swap (switch %d on this server)", presser.Name, partner.Name, switchCount))
	return true
end

-- Returns true when the switch happened, or false and the reason (PLAN.md 5.4 SwitchDenied).
-- cause "Key" is the switch key, "Jump" a jump-flip. groundCF and groundWorld are where the
-- player last stood, as their device reported it.
local function trySwitch(player: Player, cause: string, groundCF: CFrame?, groundWorld: string?): (boolean, string?)
	if inLobby() then
		return false, "Lobby" -- M29
	elseif cause == "Key" and player:GetAttribute("HoldingLantern") then
		return false, "Lantern"
	elseif cause == "Key" and player:GetAttribute("HoldingCube") then
		return false, "Cube"
	end
	local mode = player:GetAttribute("SwitchMode") or "Normal"
	if mode == "AutoFlip" then
		return false, "Auto"
	elseif mode == "NoSwitch" then
		return false, "NoSwitch"
	elseif mode == "Linked" then
		-- A jump never flips a pair. A "Jump" here means the device had not yet heard that
		-- the pair formed; it is refused and snaps back.
		if cause ~= "Key" or not pairOf[player] then
			return false, nil
		end
		return linkedSwap(player, pairOf[player])
	elseif (mode == "JumpFlip") ~= (cause == "Jump") then
		return false, if cause == "Key" then "JumpOnly" else nil
	end
	local now = os.clock()
	local cooldown = if cause == "Jump" then C.ServerJumpFlipCooldown else C.ServerSwitchCooldown
	if now - (lastSwitch[player] or -math.huge) < cooldown then
		return false, "Cooldown"
	end
	lastSwitch[player] = now
	local oldWorld = player:GetAttribute("World") or "Day"
	local world = Shared.other(oldWorld)
	-- A jump-flip makes no echo and leaves an older one where it is (PLAN.md 2.5); setWorld
	-- still removes it if the player flips into its world.
	if cause == "Key" then
		clearEcho()
	end
	setWorld(player, world)

	-- Solo: leave an echo at the last ground spot, if that ground was in the world just left.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if cause == "Key" and ReplicatedStorage:GetAttribute("Mode") == "Solo" and root and groundCF and groundWorld == oldWorld then
		-- Written so a broken number from the client fails the test and falls back.
		local near = (groundCF.Position - (root :: BasePart).Position).Magnitude <= C.EchoMaxDistance
		makeEcho(player, if near then groundCF else (root :: BasePart).CFrame, oldWorld)
	end

	switchCount += 1
	print(
		string.format(
			"[Switch] %s -> %s (switch %d on this server, echoes %d)",
			player.Name,
			world,
			switchCount,
			#echoes:GetChildren()
		)
	)
	return true
end

requestSwitch.OnServerEvent:Connect(function(player, cause, groundCF, groundWorld)
	-- Never trust what a client sends: only known values are accepted.
	if cause ~= "Key" and cause ~= "Jump" then
		return
	end
	if typeof(groundCF) ~= "CFrame" then
		groundCF = nil
	end
	if groundWorld ~= "Day" and groundWorld ~= "Night" then
		groundWorld = nil
	end
	if raceHeld() then -- M43: nobody sets up before GO
		switchDenied:FireClient(player, "NoSwitch", player:GetAttribute("World"))
		return
	end
	local ok, reason = trySwitch(player, cause, groundCF, groundWorld)
	if not ok then
		switchDenied:FireClient(player, reason, player:GetAttribute("World"))
	end
end)

----------------------------------------------------------------------------------------
-- The Portal Lens (PLAN.md 2.14). Portals owns the portals; the World attribute is still
-- written only by setWorld, which it is handed here.
----------------------------------------------------------------------------------------

Portals.start({
	setWorld = setWorld,
	deny = function(player, reason)
		switchDenied:FireClient(player, reason, player:GetAttribute("World"))
	end,
	exitSpeed = function(player, speed)
		notify:FireClient(player, "Portal", { speed = speed })
	end,
})

-- Does the team's level give the Lens? Level 0 is the Studio test course (M16 test lane).
local function lensLevel(): boolean
	local n = ReplicatedStorage:GetAttribute("Level")
	return typeof(n) == "number" and (n >= C.LensLevel or n == 0 or n == C.TutorialLevel) -- M50: the tutorial too
end

-- Give or take the Lens tool to match the level (Backpack or, when equipped, the character).
local lensTemplate = game:GetService("ServerStorage"):FindFirstChild("Portal Gun")
if not lensTemplate then
	warn("[GameServer] ServerStorage.Lens is missing: run src/tools/SetupPlace.luau")
end
-- M30: the Lens wears the player's Gun cosmetic, for everyone to see.
local function dressLens(player: Player)
	for _, holder in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		local lens = holder and holder:FindFirstChild("Portal Gun")
		if lens then
			Shared.dressGun(lens, player:GetAttribute("EqGun"))
		end
	end
end
local function syncLens(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	local have = (backpack and backpack:FindFirstChild("Portal Gun")) or (character and character:FindFirstChild("Portal Gun"))
	if lensLevel() and not have and backpack and lensTemplate then
		local lens = lensTemplate:Clone()
		Shared.dressGun(lens, player:GetAttribute("EqGun"))
		lens.Parent = backpack
	elseif not lensLevel() and have then
		have:Destroy()
	end
end

shootPortal.OnServerEvent:Connect(function(player, aim)
	-- Never trust the client: a real Vector3 (NaN fails aim == aim), and only with the Lens in hand.
	if typeof(aim) ~= "Vector3" or aim ~= aim or aim.Magnitude > 1e6 or not lensLevel() then
		return
	end
	if not (player.Character and player.Character:FindFirstChild("Portal Gun")) or raceHeld() then
		return
	end
	local ok, reason = Portals.shoot(player, aim)
	if not ok and reason then
		switchDenied:FireClient(player, reason, player:GetAttribute("World"))
	end
end)

----------------------------------------------------------------------------------------
-- Zones: linked switching and jump-flip (PLAN.md 2.8)
----------------------------------------------------------------------------------------

local zoneOf: { [Player]: BasePart? } = {} -- the zone each player stood in at the last check
local zoneSince: { [Player]: number } = {} -- when they entered it
local chain: Beam? = nil -- the cosmetic chain between a pair

-- The chain hangs between two root parts, or is taken away (no physics, PLAN.md 2.8).
local function setChain(rootA: BasePart?, rootB: BasePart?)
	if chain then
		local a0, a1 = chain.Attachment0, chain.Attachment1
		if rootA and rootB and a0 and a1 and a0.Parent == rootA and a1.Parent == rootB then
			return
		end
		if a0 then
			a0:Destroy()
		end
		if a1 then
			a1:Destroy()
		end
		chain:Destroy()
		chain = nil
	end
	if rootA and rootB then
		local a0 = Instance.new("Attachment")
		a0.Name = "ChainEnd"
		a0.Parent = rootA
		local a1 = Instance.new("Attachment")
		a1.Name = "ChainEnd"
		a1.Parent = rootB
		local beam = Instance.new("Beam")
		beam.Name = "PairChain"
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = 0.15
		beam.Width1 = 0.15
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.Color = ColorSequence.new(C.ChainColor)
		beam.Parent = rootA
		chain = beam
	end
end

-- ZoneHz times a second: every player's SwitchMode, the pair, and the pair's worlds.
-- ponytail: pairs only the first two players; servers hold 2 (PLAN.md 4.1).
local function tickZones()
	local list = Players:GetPlayers()
	for _, player in list do
		local root = rootOf(player)
		local zone = if root then zoneAt(root.Position) else nil
		if zone ~= zoneOf[player] then
			zoneSince[player] = os.clock()
		end
		zoneOf[player] = zone
	end

	local a, b = list[1], list[2]
	local shared = a and b and zoneOf[a] or nil
	local paired = shared ~= nil and zoneOf[b] == shared and shared:GetAttribute("SwitchMode") == "Linked"
	table.clear(pairOf)
	if paired then
		pairOf[a] = b
		pairOf[b] = a
	end

	for _, player in list do
		local zone = zoneOf[player]
		local mode = if zone then zone:GetAttribute("SwitchMode") else "Normal"
		if mode == "Linked" and not pairOf[player] then
			mode = "JumpFlip" -- solo, or alone in the zone
		end
		if player:GetAttribute("SwitchMode") ~= mode then
			player:SetAttribute("SwitchMode", mode)
		end
	end

	-- A pair in the same world (just formed): whoever entered last is flipped, unless that
	-- would put them inside a solid part; then the next check tries again.
	if paired and a:GetAttribute("World") == b:GetAttribute("World") then
		local later = if (zoneSince[a] or 0) > (zoneSince[b] or 0) then a else b
		local root = rootOf(later)
		local target = Shared.other(later:GetAttribute("World") or "Day")
		if root and not Shared.wouldBlock(root.CFrame, target) then
			setWorld(later, target)
			print(string.format("[Zone] pair formed: %s flipped to %s", later.Name, target))
		end
	end
	setChain(if paired then rootOf(a) else nil, if paired then rootOf(b) else nil)
end

-- Auto-flip (PLAN.md 2.9): inside an AutoFlip zone the clock sets the world. Tested every
-- frame, so a flip lands on the frame the phase changes, and a player entering the zone
-- gets the phase at the next zone check. A player who would be inside a solid part waits
-- (one flash per phase) until they step clear. Hazards never refuse a flip.
local autoDenied: { [Player]: number } = {} -- the phase number a refusal was last shown for
local function tickAutoFlip()
	local t = workspace:GetServerTimeNow()
	local phase = Shared.flipPhase(t)
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local held = player:GetAttribute("FlipHeld") == math.floor(t / C.FlipInterval) -- a portal trip this phase (Q19)
		if root and player:GetAttribute("SwitchMode") == "AutoFlip" and player:GetAttribute("World") ~= phase and not held then
			if not Shared.wouldBlock(root.CFrame, phase) then
				setWorld(player, phase)
				print(string.format("[AutoFlip] %s -> %s at server time %.2f", player.Name, phase, t))
			elseif autoDenied[player] ~= math.floor(t / C.FlipInterval) then
				autoDenied[player] = math.floor(t / C.FlipInterval)
				switchDenied:FireClient(player, "Blocked", player:GetAttribute("World"))
			end
		end
	end
end

----------------------------------------------------------------------------------------
-- Plates, signals, movers (PLAN.md 5.5, 5.6)
----------------------------------------------------------------------------------------

-- The types, and the reading of plates and movers out of a level, are in the Levels section.

-- Is a body whose centre is at rootPos standing on this plate? Over the plate or within
-- PlateMargin of its edge, and up to PlateReach above its top (PLAN.md 3.4).
local function isOnPlate(rootPos: Vector3, plate: BasePart): boolean
	local offset = plate.CFrame:PointToObjectSpace(rootPos)
	local above = offset.Y - plate.Size.Y / 2
	return math.abs(offset.X) <= plate.Size.X / 2 + C.PlateMargin
		and math.abs(offset.Z) <= plate.Size.Z / 2 + C.PlateMargin
		and above >= 0
		and above <= C.PlateReach
end

do -- the examples from PLAN.md 5.3
	local plate = Instance.new("Part")
	plate.Size = Vector3.new(6, 1, 6)
	assert(isOnPlate(Vector3.new(0, 3, 0), plate) == true, "isOnPlate: on the plate")
	assert(isOnPlate(Vector3.new(0, 7, 0), plate) == false, "isOnPlate: too high")
	assert(isOnPlate(Vector3.new(3.5, 3, 0), plate) == true, "isOnPlate: 0.5 outside the edge")
	assert(isOnPlate(Vector3.new(7, 3, 0), plate) == false, "isOnPlate: 4 outside the edge")
	plate:Destroy()
end

-- A player whose world sees the plate, the echo or a cube in a matching world, is on it.
-- A laser receiver is pressed while it is Lit (Portals.tickLasers, PLAN.md 2.14).
local function platePressed(plate: BasePart): boolean
	if CollectionService:HasTag(plate, "LaserReceiver") then
		return plate:GetAttribute("Lit") == true
	end
	for _, cube in Portals.cubesInLevel() do
		if Shared.visibleIn(plate, Shared.partWorld(cube)) and isOnPlate(cube.Position, plate) then
			return true
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if
			root
			and Shared.visibleIn(plate, player:GetAttribute("World") or "Day")
			and isOnPlate((root :: BasePart).Position, plate)
		then
			return true
		end
	end
	return echo ~= nil
		and Shared.visibleIn(plate, echo:GetAttribute("World"))
		and isOnPlate(echo:GetPivot().Position, plate)
end

-- On when every plate with this name is pressed. A latched signal stays on until resetLevel.
local function signalOn(name: string): boolean
	local signal = signals[name]
	if not signal then
		return false
	end
	if signal.latched then
		return true
	end
	for _, plate in signal.plates do
		if not plate:GetAttribute("Pressed") then
			return false
		end
	end
	return true
end

-- Send a mover towards its moved place (on) or back to where it was built (off).
-- The Heartbeat loop below does the moving. Only the pivot changes.
local function setMover(mover: Mover, on: boolean)
	mover.target = if on then 1 else 0
end

-- M40: the latched seals of the level being played, in site order. litSeals("L5_Seal") = "" to "ABC".
local function litSeals(prefix: string): string
	local lit = ""
	for _, site in { "A", "B", "C" } do
		local signal = signals[prefix .. site]
		if signal and signal.latched then
			lit ..= site
		end
	end
	return lit
end

-- M54 ember plates (level-9-cinder-isles.md 4.1): when a body was last seen on a plate with
-- HoldTime > 0 (server time). Its HoldUntil attribute (0: not counting) drives the client blink.
local lastBody: { [BasePart]: number } = {}

local function tickPlates()
	local now = workspace:GetServerTimeNow()
	for name, signal in signals do
		local prefix, site = string.match(name, "^(L%d+_Seal)(%u)$") -- M40: an island seal
		local levelNumber = prefix and tonumber(string.match(prefix, "%d+"))
		local pressedNow = false
		for _, plate in signal.plates do
			local pressed = platePressed(plate)
			local hold = plate:GetAttribute("HoldTime")
			if typeof(hold) == "number" and hold > 0 then
				if pressed then
					lastBody[plate] = now
				end
				local body = pressed
				pressed = Shared.emberPressed(body, lastBody[plate], hold, now)
				local untilAt = if pressed and not body then lastBody[plate] + hold else 0
				if plate:GetAttribute("HoldUntil") ~= untilAt then
					plate:SetAttribute("HoldUntil", untilAt)
				end
			end
			if plate:GetAttribute("Pressed") ~= pressed then
				plate:SetAttribute("Pressed", pressed)
				plate.Material = if pressed then Enum.Material.Neon else plateMaterial[plate]
				pressedNow = pressedNow or pressed
			end
		end
		local on = signalOn(name)
		local wasLatched = signal.latched
		if on ~= signal.on then
			signal.on = on
			for _, mover in signal.movers do
				if on and mover.latch then
					signal.latched = true
				end
				setMover(mover, on)
			end
		end
		if prefix and site and signal.latched and not wasLatched then
			notify:FireAllClients("Toast", { text = Shared.sealText(litSeals(prefix), site, levelNumber) })
			raceStep(name) -- M43: a seal is a race step
		elseif site and pressedNow and not on and #signal.plates > 1 then
			local beam = false
			for _, plate in signal.plates do
				beam = beam or (not plate:GetAttribute("Pressed") and CollectionService:HasTag(plate, "LaserReceiver"))
			end
			notify:FireAllClients("Toast", { text = Shared.sealHalfText(site, beam, levelNumber) })
		end
	end
end

----------------------------------------------------------------------------------------
-- The lantern, part 1: where it is (PLAN.md 2.7)
----------------------------------------------------------------------------------------

local current: Level? = nil -- the record of the level being played
local holder: Player? = nil -- who carries the lantern, if anyone
local handWeld: WeldConstraint? = nil -- joins the lantern to the holder's hand

-- Stands a level's lantern on a pedestal, anchored. LastPedestal is not touched here.
-- M41: on a pedestal it is the Keeper's lantern, whoever carried it.
local function seatLantern(data: Level, pedestal: BasePart)
	local lantern = data.lantern :: Model
	Shared.dressLantern(lantern)
	for _, inst in lantern:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = true
		end
	end
	lantern:PivotTo(CFrame.new(pedestal.Position + Vector3.new(0, pedestal.Size.Y / 2 + data.lanternHalf, 0)))
	data.lanternOn = pedestal
end

-- The pedestal the lantern stands on says "Take lantern". While someone carries it,
-- LastPedestal and every pedestal after it say "Place lantern". All others show nothing:
-- the lantern only moves forward.
-- ponytail: a prompt looks the same to every player, so the partner of the holder also sees
-- "Place lantern" (pressing it does nothing). Per-player prompts need client code.
local function refreshPrompts(data: Level)
	local lastOrder = if data.lastPedestal then data.lastPedestal:GetAttribute("Order") else 0
	for _, pedestal in data.pedestals do
		local prompt = pedestal:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			local here = data.lanternOn == pedestal
			prompt.ActionText = if here then "Take lantern" else "Place lantern"
			prompt.Enabled = here or (data == current and holder ~= nil and pedestal:GetAttribute("Order") >= lastOrder)
		end
	end
end

-- Nobody holds the lantern any more: it is back on LastPedestal.
local function resetLantern()
	if handWeld then
		handWeld:Destroy()
		handWeld = nil
	end
	holder = nil
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("HoldingLantern") then
			player:SetAttribute("HoldingLantern", false)
		end
	end
	if current and current.lantern and current.lastPedestal then
		seatLantern(current, current.lastPedestal)
		refreshPrompts(current)
	end
end

-- Called when this player is sent back, dies or leaves: if they carried the lantern, it
-- returns to its pedestal.
local function dropLantern(player: Player)
	if holder == player then
		resetLantern()
		notify:FireClient(player, "Toast", { text = "The lantern returned to its pedestal" })
		print(string.format("[Lantern] back on its pedestal (%s lost it)", player.Name))
	end
end

----------------------------------------------------------------------------------------
-- Checkpoints, hazards, KillY, Reset
----------------------------------------------------------------------------------------

local checkpointOf: { [Player]: BasePart } = {}
local spawnOf: { [Player]: SpawnLocation } = {} -- hidden, follows the player's checkpoint
local lastRespawn: { [Player]: number } = {}
local lastReset: { [Player]: number } = {}

local function playerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	return model and Players:GetPlayerFromCharacter(model)
end

local function startWorldOf(checkpoint: BasePart): string
	return if checkpoint:GetAttribute("StartWorld") == "Night" then "Night" else "Day"
end

-- Put the player on their checkpoint, in its StartWorld (PLAN.md 2.6).
local function placeAtCheckpoint(player: Player)
	local checkpoint = checkpointOf[player] or home()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not checkpoint or not character or not root then
		return
	end
	local above = checkpoint.Size.Y / 2 + C.RespawnHeight
	-- The player's own device moves their character, so a speed set from here can be ignored.
	-- Holding the character still for a moment drops any fall speed for certain.
	-- src/tools/M3Check.luau measures the speed right after the move.
	root.Anchored = true
	character:PivotTo(CFrame.new(checkpoint.Position + Vector3.new(0, above, 0)) * checkpoint.CFrame.Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	-- Inside a paired Linked zone you come back in the world opposite your partner's (3.3).
	local world = startWorldOf(checkpoint)
	local partner = pairOf[player]
	local partnerZone = partner and zoneOf[partner]
	if partner and partnerZone and inZone(checkpoint.Position, partnerZone) then
		world = Shared.other(partner:GetAttribute("World") or "Day")
	end
	setWorld(player, world)
	task.wait(0.1)
	root.Anchored = raceHeld() -- M43: a racer stays put until GO
end

-- Fade, move to the checkpoint, fade back. The echo rule is in setWorld. A holder who is
-- sent back loses the lantern to its pedestal.
local function respawn(player: Player)
	lastRespawn[player] = os.clock()
	dropLantern(player)
	Portals.dropCube(player) -- where they were (2.14)
	notify:FireClient(player, "Respawn", {})
	task.wait(C.RespawnFade)
	placeAtCheckpoint(player)
	print(string.format("[Respawn] %s at checkpoint %d", player.Name, player:GetAttribute("CheckpointOrder") or 0))
end

-- True when this player was not sent back in the last second (respawn starts that second).
local function canRespawn(player: Player): boolean
	return os.clock() - (lastRespawn[player] or -math.huge) >= C.HazardDebounce
end

local function onHazard(hit: BasePart, hazard: BasePart)
	local player = playerFromHit(hit)
	if not player or not Shared.visibleIn(hazard, player:GetAttribute("World") or "Day") then
		return
	end
	if canRespawn(player) then
		respawn(player)
	end
end

-- Is a body whose centre is at rootPos inside this hazard? The body counts as 2 wide and
-- 6 tall, so a jump clears a beam once the feet are above its top.
local function inHazard(rootPos: Vector3, hazard: BasePart): boolean
	local offset = hazard.CFrame:PointToObjectSpace(rootPos)
	return math.abs(offset.X) <= hazard.Size.X / 2 + 1
		and math.abs(offset.Y) <= hazard.Size.Y / 2 + 3
		and math.abs(offset.Z) <= hazard.Size.Z / 2 + 1
end

do -- a 2 x 2 x 10 beam, like the Level 2 sentries
	local beam = Instance.new("Part")
	beam.Size = Vector3.new(2, 2, 10)
	assert(inHazard(Vector3.new(0, 0, 4), beam) == true, "inHazard: standing in the beam")
	assert(inHazard(Vector3.new(2.5, 0, 0), beam) == false, "inHazard: beside the beam")
	assert(inHazard(Vector3.new(0, 4.5, 0), beam) == false, "inHazard: jumping over the beam")
	assert(inHazard(Vector3.new(0, 0, 6.5), beam) == false, "inHazard: past the end of the beam")
	beam:Destroy()
end

-- The level's hazards are also tested by position, PlateHz times a second. A Touched event
-- alone misses a player who is standing still when a beam swings into them, or who switches
-- worlds while standing inside a hazard of the world they enter (thorns, Level 2).
local function tickHazards()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			for _, hazard in hazards do
				if inHazard((root :: BasePart).Position, hazard) then
					task.spawn(onHazard, root, hazard)
				end
			end
		end
	end
end

-- Makes this pad or pedestal the player's checkpoint, if its Order is higher than theirs.
-- Checkpoints never go back (PLAN.md 2.6), except island site pads (`AnyOrder`, 2.16, 3.3).
local function setCheckpoint(player: Player, checkpoint: BasePart)
	local order = checkpoint:GetAttribute("Order")
	local reached = checkpointOf[player] and checkpointOf[player]:GetAttribute("Order") or 0
	if checkpoint == checkpointOf[player] or (order <= reached and not checkpoint:GetAttribute("AnyOrder")) then
		return
	end
	checkpointOf[player] = checkpoint
	if spawnOf[player] then
		-- On top of the part: a new character must not appear inside a 4-tall pedestal.
		spawnOf[player].CFrame = checkpoint.CFrame + Vector3.new(0, checkpoint.Size.Y / 2, 0)
	end
	player:SetAttribute("CheckpointOrder", order)
	notify:FireClient(player, "Checkpoint", { order = order })
	raceStep(checkpoint) -- M43
	print(string.format("[Checkpoint] %s reached %d", player.Name, order))
end

-- A pad was touched. Pedestals are not handled here: they count when the lantern is
-- placed on them (placeLantern).
local function onCheckpoint(player: Player, checkpoint: BasePart)
	if not Shared.visibleIn(checkpoint, player:GetAttribute("World") or "Day") then
		return
	end
	if checkpoints[checkpoint:GetAttribute("Order")] == checkpoint then
		setCheckpoint(player, checkpoint)
	end
end

-- ponytail: parts tagged after the server starts are not connected. Levels are built in
-- Studio, not while playing, so this holds until a level spawns parts at run time.
for _, part in CollectionService:GetTagged("Hazard") do
	if part:IsA("BasePart") and part:IsDescendantOf(levels) then
		part.Touched:Connect(function(hit)
			onHazard(hit, part)
		end)
	end
end
-- Every level's checkpoints are connected; onCheckpoint ignores the ones outside the level
-- being played.
for _, part in CollectionService:GetTagged("Checkpoint") do
	if part:IsA("BasePart") and part:IsDescendantOf(levels) and not CollectionService:HasTag(part, "Pedestal") then
		part.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if player then
				onCheckpoint(player, part)
			end
		end)
	end
end

local sincePlates = 0
local sinceZones = 0
local sincePortals = 0
local sinceLasers = 0
RunService.Heartbeat:Connect(function(dt)
	-- Falling below the level's KillY sends you back too.
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and (root :: BasePart).Position.Y < killY and canRespawn(player) then
			task.spawn(respawn, player)
		end
	end

	-- Plates are checked PlateHz times a second.
	sincePlates += dt
	if sincePlates >= 1 / C.PlateHz then
		sincePlates = 0
		tickPlates()
		tickHazards()
	end
	sinceZones += dt
	if sinceZones >= 1 / C.ZoneHz then
		sinceZones = 0
		tickZones()
	end
	sincePortals += dt
	if sincePortals >= 1 / C.PortalHz then
		sincePortals = 0
		Portals.tick()
		Portals.tickCubes()
	end
	sinceLasers += dt
	if sinceLasers >= 1 / C.LaserHz then
		sinceLasers = 0
		Portals.tickLasers()
	end
	tickAutoFlip()

	-- Sweepers swing every frame (PLAN.md startSweepers).
	local t = workspace:GetServerTimeNow()
	for _, sweeper in sweepers do
		local angle = sweepAngle(sweeper.degrees, sweeper.time, t)
		sweeper.model:PivotTo(sweeper.base * CFrame.Angles(0, math.rad(angle), 0))
	end

	-- Movers glide towards where setMover sent them.
	for _, signal in signals do
		for _, mover in signal.movers do
			if mover.alpha ~= mover.target then
				local step = dt / mover.time
				mover.alpha = if mover.target > mover.alpha
					then math.min(1, mover.alpha + step)
					else math.max(0, mover.alpha - step)
				local eased = TweenService:GetValue(mover.alpha, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				mover.inst:PivotTo(mover.start:Lerp(mover.goal, eased))
			end
		end
	end
end)

requestReset.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastReset[player] or -math.huge) < C.ResetCooldown then
		return
	end
	lastReset[player] = now
	clearEcho() -- Reset always removes the echo (PLAN.md 2.6)
	respawn(player)
end)

----------------------------------------------------------------------------------------
-- The lantern, part 2: taking and placing (PLAN.md 2.7)
----------------------------------------------------------------------------------------

-- From the pedestal it stands on, into the player's right hand.
local function takeLantern(player: Player, pedestal: BasePart): boolean
	local data = current
	local character = player.Character
	local hand = character and character:FindFirstChild("RightHand")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not data.lantern or holder or data.lanternOn ~= pedestal or player:GetAttribute("HoldingCube") then
		return false
	end
	if not hand or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local lantern = data.lantern
	Shared.dressLantern(lantern, player:GetAttribute("EqLantern")) -- M41: the carrier's look
	lantern:PivotTo((hand :: BasePart).CFrame * C.LanternHandOffset)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand :: BasePart
	weld.Part1 = lantern.PrimaryPart
	weld.Parent = lantern.PrimaryPart
	for _, inst in lantern:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = false
		end
	end
	handWeld = weld
	holder = player
	data.lanternOn = nil
	player:SetAttribute("HoldingLantern", true)
	refreshPrompts(data)
	print(string.format("[Lantern] %s took it from %s", player.Name, pedestal.Name))
	return true
end

-- From the holder's hand onto LastPedestal or a later pedestal, never an earlier one.
-- The pedestal becomes LastPedestal and the checkpoint of every player.
local function placeLantern(player: Player, pedestal: BasePart): boolean
	local data = current
	if not data or not data.lantern or holder ~= player or not data.lastPedestal then
		return false
	end
	if pedestal ~= data.lastPedestal and pedestal:GetAttribute("Order") <= data.lastPedestal:GetAttribute("Order") then
		return false
	end
	if handWeld then
		handWeld:Destroy()
		handWeld = nil
	end
	holder = nil
	player:SetAttribute("HoldingLantern", false)
	data.lastPedestal = pedestal
	seatLantern(data, pedestal)
	refreshPrompts(data)
	print(string.format("[Lantern] %s placed it on %s", player.Name, pedestal.Name))
	for _, other in Players:GetPlayers() do
		setCheckpoint(other, pedestal)
	end
	return true
end

-- Every pedestal gets its prompt once, when the server starts (F, gamepad X, or a tap).
for _, data in levelData do
	for _, pedestal in data.pedestals do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = "Pedestal"
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = C.PromptRange
		prompt.RequiresLineOfSight = false -- a hidden other-world part must not hide it
		prompt.Enabled = false
		prompt.Parent = pedestal
		prompt.Triggered:Connect(function(player)
			-- Never trust the client about where it stands (5 studs of slack for lag).
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not current or not pedestal:IsDescendantOf(current.folder) or not root then
				return
			end
			if ((root :: BasePart).Position - pedestal.Position).Magnitude > C.PromptRange + 5 then
				return
			end
			if holder == player then
				placeLantern(player, pedestal)
			elseif not holder then
				takeLantern(player, pedestal)
			end
		end)
	end
end

----------------------------------------------------------------------------------------
-- Level flow: exit, level complete, moving between levels (PLAN.md 5.3, E8)
----------------------------------------------------------------------------------------

-- Level n as it was built: Movers back at their start, latches off, plates unpressed,
-- the lantern on the first pedestal. goToLevel has already taken it out of any hand.
local function resetLevel(n: number)
	local data = levelData[n]
	if not data then
		return
	end
	Portals.clear() -- PLAN.md 2.14: level change and resetLevel clear every portal (and drop cubes)
	Portals.resetCubes(data.folder)
	for _, signal in data.signals do
		signal.on = false
		signal.latched = false
		for _, plate in signal.plates do
			plate:SetAttribute("Pressed", false)
			plate.Material = plateMaterial[plate]
			lastBody[plate] = nil -- M54: an ember plate stops counting
			if plate:GetAttribute("HoldUntil") then
				plate:SetAttribute("HoldUntil", 0)
			end
			-- M54: Portals only refreshes Lit in the level being played, so a receiver lit on an
			-- earlier visit read lit for a frame on arrival and could latch its seal at once.
			if CollectionService:HasTag(plate, "LaserReceiver") then
				plate:SetAttribute("Lit", false)
			end
		end
		for _, mover in signal.movers do
			mover.alpha = 0
			mover.target = 0
			mover.inst:PivotTo(mover.start)
		end
	end
	if data.lantern then
		data.lastPedestal = data.pedestals[1]
		seatLantern(data, data.pedestals[1])
		refreshPrompts(data)
	end
end

local completing = false -- true from the exit touch until the team has moved on

-- M50: the tutorial (LevelIndex C.TutorialLevel, src/tools/BuildTutorial.luau). It plays when a
-- group starts Solo or Duo and anyone in it has not finished or skipped it (saved tutorialDone);
-- afterTutorial is where the team goes when it ends; a Skip needs every present player's vote.
local afterTutorial = { n = 1, reason = "Start" }
local skipVotes: { [Player]: boolean } = {}
local function needsTutorial(group: { Player }): boolean
	if not levelData[C.TutorialLevel] then
		return false
	end
	for _, player in group do
		local data = Data.get(player)
		if data and not data._failed and data.tutorialDone ~= true then
			return true -- a load that failed never forces it
		end
	end
	return false
end

-- Makes level n the level being played and puts everyone on its Order 0 checkpoint.
-- reason: "Start" | "Exit" | "Select" | "Skip". Returns false when level n does not exist.
local function goToLevel(n: number, reason: string): boolean
	local data = levelData[n]
	if not data then
		warn("[GameServer] no folder in Workspace.Levels has LevelIndex = " .. tostring(n))
		return false
	end
	resetLantern() -- the lantern of the level being left stays in that level
	current = data
	level, killY, checkpoints, signals = data.folder, data.killY, data.checkpoints, data.signals
	Portals.setLevel(data.folder, data.killY)
	sweepers = data.sweepers
	hazards = data.hazards
	zones = data.zones
	completing = false
	table.clear(skipVotes) -- M50
	ReplicatedStorage:SetAttribute("Phase", if reason == "Lobby" then "Lobby" else "Run") -- M29

	local now = workspace:GetServerTimeNow()
	ReplicatedStorage:SetAttribute("Level", n)
	ReplicatedStorage:SetAttribute("LevelStart", now)
	-- A run starts on Level 1; a Skip or picking any other level makes it unranked (PLAN.md,
	-- "A run starts when the team goes to Level 1").
	if n == 1 and (reason == "Start" or reason == "Select") then
		ReplicatedStorage:SetAttribute("RunStart", now)
		ReplicatedStorage:SetAttribute("RunRanked", true)
	elseif reason ~= "Exit" then
		ReplicatedStorage:SetAttribute("RunRanked", false)
	end

	resetLevel(n)
	clearEcho()
	for _, player in Players:GetPlayers() do
		checkpointOf[player] = nil
		player:SetAttribute("CheckpointOrder", 0)
		player:SetAttribute("FreeHints", 1)
		local start = home()
		if spawnOf[player] and start then
			spawnOf[player].CFrame = start.CFrame
		end
		lastRespawn[player] = os.clock() -- no hazard or KillY respawn while being moved
		task.spawn(placeAtCheckpoint, player)
		syncLens(player)
	end
	if signals["L" .. n .. "_SealA"] then -- M40: an island says what it wants, after the arrival
		task.delay(2, function()
			if level == data.folder then
				notify:FireAllClients("Toast", { text = Shared.sealText("", nil, n) })
			end
		end)
	end
	print(string.format("[Level] now playing level %d (%s)", n, reason))
	return true
end

-- The end of a run, at the last level's exit (PLAN.md 5.8, Level 7 since M18): the time, everyone back in Day for
-- the sunrise, the Finish screen. A Skip bought on the last level ends it as "Skipped", unranked.
local function finishRun(skipped: boolean?)
	local ms = math.floor((workspace:GetServerTimeNow() - (ReplicatedStorage:GetAttribute("RunStart") or 0)) * 1000)
	if skipped then
		ReplicatedStorage:SetAttribute("RunRanked", false)
	end
	local ranked = ReplicatedStorage:GetAttribute("RunRanked") == true
	local mode = ReplicatedStorage:GetAttribute("Mode")
	local list = Players:GetPlayers()
	for _, player in list do
		setWorld(player, "Day")
	end
	notify:FireAllClients("RunFinished", { ms = ms, ranked = ranked, mode = mode, skipped = skipped == true })
	print(string.format("[Run] finished in %s (%s, %s)", Shared.formatTime(ms), mode, if ranked then "ranked" else "unranked"))

	-- A ranked time goes on its board: solo by user id, duo by both ids, smaller first.
	if ranked and list[1] then
		task.spawn(function()
			local key = tostring(list[1].UserId)
			if mode == "Duo" and list[2] then
				local low, high = math.min(list[1].UserId, list[2].UserId), math.max(list[1].UserId, list[2].UserId)
				key = low .. "_" .. high
			end
			Data.submitTime(mode, key, ms)
			local field = if mode == "Duo" then "bestDuoMs" else "bestSoloMs"
			for _, player in list do
				local data = Data.get(player)
				if data and (data[field] == 0 or ms < data[field]) then
					data[field] = ms
				end
			end
		end)
	end
end

-- Runs once per level, however many touches the exit gets: banner now, the next level
-- LevelCompleteDelay seconds later, with the screen faded to black for the move. The last
-- level ends the run instead. Not built yet: Data.unlockLevel (M10).
local function completeLevel()
	if completing then
		return
	end
	completing = true
	local n = ReplicatedStorage:GetAttribute("Level")
	print(string.format("[Level] level %d complete", n))
	for _, player in Players:GetPlayers() do
		Rewards.play(player, C.LevelSparks) -- M31
	end
	if race and race.state == "Racing" then
		finishRace() -- M43: a race is one level; `completing` stays true
		return
	end
	if n >= lastLevel then
		finishRun() -- `completing` stays true: the exit goes quiet until another level starts
		return
	end
	for _, player in Players:GetPlayers() do
		if Data.get(player) then
			player:SetAttribute("LevelReached", Data.unlockLevel(player, n + 1))
		end
	end
	notify:FireAllClients("LevelComplete", { level = n })
	task.delay(C.LevelCompleteDelay - C.RespawnFade, function()
		-- Something else (Level Select, a test) may have changed the level meanwhile.
		if not completing or ReplicatedStorage:GetAttribute("Level") ~= n then
			return
		end
		notify:FireAllClients("Respawn", {})
		task.wait(C.RespawnFade)
		-- With no next level this warns and `completing` stays true, so the exit goes quiet.
		goToLevel(n + 1, "Exit")
	end)
end

local lastLanternToast: { [Player]: number } = {}

-- M50: the tutorial ends (its exit, or every player voted Skip): everyone present has it done
-- (saved), a toast, and LevelCompleteDelay later the team is on afterTutorial. No Sparks, no unlock.
local function endTutorial(text: string)
	if completing then
		return
	end
	completing = true
	for _, player in Players:GetPlayers() do
		local data = Data.get(player)
		if data then
			data.tutorialDone = true
			task.spawn(Data.save, player)
		end
		player:SetAttribute("TutorialDone", true)
	end
	notify:FireAllClients("Toast", { text = text })
	local go = afterTutorial
	afterTutorial = { n = 1, reason = "Start" }
	print(string.format("[Tutorial] ended (%s), next level %d", text, go.n))
	task.delay(C.LevelCompleteDelay - C.RespawnFade, function()
		if not completing or ReplicatedStorage:GetAttribute("Level") ~= C.TutorialLevel then
			return
		end
		notify:FireAllClients("Respawn", {})
		task.wait(C.RespawnFade)
		goToLevel(go.n, go.reason)
	end)
end

-- Either player touching the level's Exit, in a world where it exists, ends the level for
-- the team. An exit with NeedsLantern only counts for the player holding the lantern (M7).
-- M45: an island's exit (Levels 5 and 6) counts only once all three seals are latched, however
-- the player got to it (over the seal gates, or a client that moved its own character there).
local function onExit(player: Player, exit: BasePart)
	if not level or not exit:IsDescendantOf(level) then
		return
	end
	if not Shared.visibleIn(exit, player:GetAttribute("World") or "Day") then
		return
	end
	local prefix = "L" .. tostring(ReplicatedStorage:GetAttribute("Level")) .. "_Seal"
	local lit = litSeals(prefix)
	local text
	if signals[prefix .. "A"] and #lit < 3 then
		text = string.format("Light every seal first (%d/3)", #lit)
	elseif exit:GetAttribute("NeedsLantern") == true and player:GetAttribute("HoldingLantern") ~= true then
		text = "Bring the lantern"
	elseif ReplicatedStorage:GetAttribute("Level") == C.TutorialLevel then
		endTutorial("Tutorial done! Now the real adventure starts") -- M50
		return
	else
		completeLevel()
		return
	end
	if os.clock() - (lastLanternToast[player] or -math.huge) >= C.ToastSeconds then
		lastLanternToast[player] = os.clock()
		notify:FireClient(player, "Toast", { text = text })
	end
end

for _, part in CollectionService:GetTagged("Exit") do
	if part:IsA("BasePart") and part:IsDescendantOf(levels) then
		part.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if player then
				onExit(player, part)
			end
		end)
	end
end

----------------------------------------------------------------------------------------
-- Star Shards, Level Select, leaderboards (PLAN.md 5.7, 5.8, E14)
----------------------------------------------------------------------------------------

-- The ids a player owns as text, sorted: "L1,L3".
local function shardsText(data: { [string]: any }): string
	local ids = {}
	for id in data.shards do
		table.insert(ids, id)
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

-- A shard counts for a player in a world where it exists, in the level being played, once.
local function onShard(player: Player, shard: Instance, touched: BasePart)
	if not level or not shard:IsDescendantOf(level) then
		return
	end
	if not Shared.visibleIn(touched, player:GetAttribute("World") or "Day") then
		return
	end
	local id = shard:GetAttribute("ShardId")
	if ReplicatedStorage:GetAttribute("Level") == C.TutorialLevel then -- M50: practice, not saved, no Sparks
		if typeof(id) == "string" and os.clock() - (lastLanternToast[player] or -math.huge) >= C.ToastSeconds then
			lastLanternToast[player] = os.clock()
			notify:FireClient(player, "Shard", { id = id })
		end
		return
	end
	if typeof(id) ~= "string" or not Data.addShard(player, id) then
		return
	end
	player:SetAttribute("Shards", shardsText(Data.get(player) :: any))
	notify:FireClient(player, "Shard", { id = id })
	Rewards.play(player, C.ShardSparks) -- M31
	print(string.format("[Shard] %s collected %s", player.Name, id))
end

-- A StarShard may be a Part or a Model (PLAN.md 5.5); every part of it is touchable.
for _, shard in CollectionService:GetTagged("StarShard") do
	if shard:IsDescendantOf(levels) then
		local parts = if shard:IsA("BasePart") then { shard } else shard:GetDescendants()
		for _, inst in parts do
			if inst:IsA("BasePart") then
				inst.Touched:Connect(function(hit)
					local player = playerFromHit(hit)
					if player then
						onShard(player, shard, inst)
					end
				end)
			end
		end
	end
end

-- Level Select: any player picks a level up to the highest LevelReached of the players
-- present; after a 3 s toast the team moves there (PLAN.md E14, Q5).
local requestLevel = remotes:WaitForChild("RequestLevel") :: RemoteEvent
local moving = false

-- "Moving to Level N" for MoveDelay seconds, then the fade and the move (Level Select, Skip).
local function moveTeam(n: number, reason: string)
	moving = true
	notify:FireAllClients("Toast", { text = if n == C.TutorialLevel then "Moving to the tutorial" else "Moving to Level " .. n }) -- M50
	task.delay(C.MoveDelay - C.RespawnFade, function()
		notify:FireAllClients("Respawn", {})
		task.wait(C.RespawnFade)
		moving = false
		goToLevel(n, reason)
	end)
end

requestLevel.OnServerEvent:Connect(function(player, n)
	if typeof(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > lastLevel or moving then
		return
	elseif inLobby() then
		notify:FireClient(player, "Toast", { text = "Pick Solo or Duo first" }) -- M29
		return
	elseif race and race.state ~= "Done" then
		notify:FireClient(player, "Toast", { text = "Finish the race first" }) -- M43
		return
	end
	local highest = 1
	for _, other in Players:GetPlayers() do
		highest = math.max(highest, other:GetAttribute("LevelReached") or 1)
	end
	if n > highest then
		return
	end
	print(string.format("[Level] %s picked level %d", player.Name, n))
	moveTeam(n, "Select")
end)

-- M50: the tutorial's Skip button and the Menu's Tutorial card. "Skip": a vote, the tutorial ends
-- when every present player has voted. "Play": in the lobby the next Solo or Duo start plays it;
-- in a run the team moves there and comes back to this level afterwards.
local tutorialRemote = Instance.new("RemoteEvent")
tutorialRemote.Name = "Tutorial"
tutorialRemote.Parent = remotes
tutorialRemote.OnServerEvent:Connect(function(player, action)
	local here = ReplicatedStorage:GetAttribute("Level")
	if action == "Skip" then
		if here ~= C.TutorialLevel or inLobby() or completing or moving then
			return
		end
		skipVotes[player] = true
		local votes, total = 0, 0
		for _, other in Players:GetPlayers() do
			total += 1
			votes += if skipVotes[other] then 1 else 0
		end
		if votes >= total then
			endTutorial("Tutorial skipped. Play it again any time from the Menu")
		else
			notify:FireAllClients("Toast", { text = string.format("%s wants to skip the tutorial (%d/%d)", player.DisplayName, votes, total) })
		end
	elseif action == "Play" then
		if race then
			notify:FireClient(player, "Toast", { text = "Finish the race first" })
		elseif inLobby() then
			local data = Data.get(player)
			if data then
				data.tutorialDone = false
			end
			player:SetAttribute("TutorialDone", false)
			notify:FireClient(player, "Toast", { text = "The tutorial plays when you start Solo or Duo" })
		elseif here ~= C.TutorialLevel and not moving and not completing and typeof(here) == "number" then
			print(string.format("[Tutorial] %s replays it from level %d", player.Name, here))
			afterTutorial = { n = here, reason = "Select" }
			moveTeam(C.TutorialLevel, "Tutorial")
		end
	end
end)

----------------------------------------------------------------------------------------
-- Skip, hints, cosmetics, callouts (PLAN.md 2.11, 5.4, 5.9; design/monetization.md)
----------------------------------------------------------------------------------------

-- Called by Shop when a Skip Level purchase arrives. Before the last level: the team moves on and
-- everyone present gets the next level unlocked (E15). Last level: the run ends as "Skipped".
-- ponytail: while the team is already moving (or the level is completing) it returns false,
-- so Roblox offers the receipt again later (on rejoin); queue it if players report it.
local function skipLevel(player: Player): boolean
	if moving or completing or inLobby() or (race and race.state ~= "Done") then -- M43: no Skip in a race
		return false
	elseif ReplicatedStorage:GetAttribute("Level") == C.TutorialLevel then
		return false -- M50: the tutorial has its own free Skip (the HUD hides this one there)
	end
	local n = ReplicatedStorage:GetAttribute("Level") or 1
	ReplicatedStorage:SetAttribute("RunRanked", false)
	print(string.format("[Shop] %s skipped level %d", player.Name, n))
	if n >= lastLevel then
		completing = true -- the exit goes quiet, as after a finished run
		finishRun(true)
		return true
	end
	for _, other in Players:GetPlayers() do
		if Data.get(other) then
			other:SetAttribute("LevelReached", Data.unlockLevel(other, n + 1))
		end
	end
	moveTeam(n + 1, "Skip")
	return true
end

-- A hint shows the other world to this player only, with the text for their checkpoint.
local hintUntil: { [Player]: number } = {}
local function grantHint(player: Player)
	hintUntil[player] = os.clock() + C.HintSeconds
	local n = ReplicatedStorage:GetAttribute("Level") or 0
	local order = player:GetAttribute("CheckpointOrder") or 0
	local text = Shared.hintText(n, order, ReplicatedStorage:GetAttribute("Mode") or "Solo")
	-- M40: on an island, a lit site's hint (any hint once all three are lit) says what is left.
	if signals["L" .. n .. "_SealA"] then
		local lit = litSeals("L" .. n .. "_Seal")
		local site = string.sub("ABC", order, order) -- site pads A, B, C are Orders 1, 2, 3 (BuildLevels `island`)
		if lit == "ABC" or (site ~= "" and string.find(lit, site, 1, true)) then
			text = Shared.sealText(lit, nil, n)
		end
	end
	notify:FireClient(player, "Hint", { seconds = C.HintSeconds, text = text })
end

local equipItem: (Player, string, string) -> () -- M35: rentals equip and unequip; set with the Equip remote below
Shop.init({ skipLevel = skipLevel, grantHint = grantHint, adSpin = Rewards.adSpin, vip = Rewards.addVip, equip = function(player, slot, id)
	equipItem(player, slot, id)
end } :: any)
Rewards.init()

-- The Hint button: ignored while a hint shows; the free hint of this level if it is left;
-- otherwise Roblox's purchase window for Hint (the grant comes with the receipt).
local requestHint = remotes:WaitForChild("RequestHint") :: RemoteEvent
requestHint.OnServerEvent:Connect(function(player)
	if os.clock() < (hintUntil[player] or 0) then
		return
	end
	if ReplicatedStorage:GetAttribute("Level") == C.TutorialLevel and not inLobby() then
		grantHint(player) -- M50: hints are free in the tutorial
	elseif player:GetAttribute("FreeHints") == 1 then
		player:SetAttribute("FreeHints", 0)
		grantHint(player)
	elseif race and race.state ~= "Done" then
		notify:FireClient(player, "Toast", { text = "Only the free hint in a race" }) -- M43
	elseif C.Products.Hint ~= 0 then
		MarketplaceService:PromptProductPurchase(player, C.Products.Hint)
	else
		warn("[Shop] the Hint product id is not set (Shared.C.Products.Hint)")
		if RunService:IsStudio() then
			notify:FireClient(player, "Toast", { text = "Hint purchase (no product id yet)" })
		end
	end
end)

-- A trail is seen by everyone, so the server makes it (design/art-audio.md section 10).
local function applyTrail(player: Player)
	local root = rootOf(player)
	if not root then
		return
	end
	for _, name in { "CosmeticTrail", "TrailTop", "TrailBottom" } do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local item = Shared.cosmetic("Trail", player:GetAttribute("EqTrail") or "None")
	if not item or not item.colors then
		return
	end
	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, 0.6, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, -0.6, 0)
	bottom.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "CosmeticTrail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = ColorSequence.new(item.colors[1], item.colors[2])
	trail.Lifetime = 0.6
	trail.MinLength = 0.1
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.LightEmission = 0.4
	trail.Parent = root
end

-- Equip: the player attribute Eq<Slot> and the saved `equipped` follow a valid choice.
-- Outline tints are drawn by every client's WorldClient from EqOutline.
-- ponytail: flash looks are stored but not drawn yet; they need the templates in
-- ReplicatedStorage.Cosmetics (art, M12). Lantern looks show on the carried lantern (M41).
function equipItem(player: Player, slot: string, id: string)
	player:SetAttribute("Eq" .. slot, id)
	local data = Data.get(player)
	if data then
		data.equipped[slot] = id
	end
	if slot == "Trail" then
		applyTrail(player)
	elseif slot == "Gun" then
		dressLens(player)
	elseif slot == "Lantern" and holder == player and current and current.lantern then
		Shared.dressLantern(current.lantern, id)
	end
end
local equip = remotes:WaitForChild("Equip") :: RemoteEvent
equip.OnServerEvent:Connect(function(player, slot, id)
	if typeof(slot) ~= "string" or typeof(id) ~= "string" or not Shared.cosmetic(slot, id) then
		return
	end
	if not Shop.canEquip(player, slot, id) then
		return
	end
	equipItem(player, slot, id)
end)

-- M30: Portal Crate pulls are bought with gems (M51: Shop.buyWithGems "Crate").
local craftSkin = remotes:WaitForChild("CraftSkin") :: RemoteEvent
craftSkin.OnServerEvent:Connect(function(player, id)
	if typeof(id) == "string" and Shop.craft(player, id) then
		notify:FireClient(player, "Toast", { text = "Crafted " .. ((Shared.crateItem(id) :: any).name or id) .. "!" })
	end
end)

-- Callouts: "Switch!" or "Wait!" to everyone (the partner's banner, a bubble over the head).
local callout = remotes:WaitForChild("Callout") :: RemoteEvent
local lastCallout: { [Player]: number } = {}
callout.OnServerEvent:Connect(function(player, kind)
	if kind ~= "Switch" and kind ~= "Wait" then
		return
	end
	local now = os.clock()
	if now - (lastCallout[player] or -math.huge) < C.CalloutCooldown then
		return
	end
	lastCallout[player] = now
	callout:FireAllClients(player.UserId, kind)
end)

-- The boards in Workspace.Boards: the ten fastest ranked runs of each kind.
local nameOf: { [number]: string } = {}
local function playerName(userId: number): string
	if not nameOf[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		nameOf[userId] = if ok then name else "?"
	end
	return nameOf[userId]
end
local function refreshBoards()
	local folder = workspace:FindFirstChild("Boards")
	for kind, partName in { Solo = "SoloBoard", Duo = "DuoBoard" } do
		local board = folder and folder:FindFirstChild(partName)
		local list = board and board:FindFirstChild("List", true)
		if list and list:IsA("TextLabel") then
			local lines = { kind .. " best times" }
			for rank, entry in Data.top(kind, 10) do
				local names = {}
				for _, id in string.split(entry.key, "_") do
					table.insert(names, playerName(tonumber(id) or 0))
				end
				table.insert(lines, string.format("%d. %s  %s", rank, table.concat(names, " & "), Shared.formatTime(entry.ms)))
			end
			list.Text = table.concat(lines, "\n")
		end
	end
	-- M46: the Hall of Fame board, from Shared.HallOfFame.
	local fame = folder and folder:FindFirstChild("HallOfFameBoard")
	local fameList = fame and fame:FindFirstChild("List", true)
	if fameList and fameList:IsA("TextLabel") then
		fameList.Text = Shared.hallOfFameText()
	end
	-- M43: the PvP ratings board, highest first.
	local board = folder and folder:FindFirstChild("PvpBoard")
	local list = board and board:FindFirstChild("List", true)
	if list and list:IsA("TextLabel") then
		local lines = { "PvP ratings" }
		for rank, entry in Data.topRatings(10) do
			table.insert(lines, string.format("%d. %s  %d", rank, playerName(tonumber(entry.key) or 0), entry.rating))
		end
		list.Text = table.concat(lines, "\n")
	end
end
task.spawn(function()
	while true do
		refreshBoards()
		task.wait(C.BoardRefresh)
	end
end)

-- Saving: every AutosaveEvery seconds, when a player leaves (below) and at shutdown.
task.spawn(function()
	while true do
		task.wait(C.AutosaveEvery)
		for _, player in Players:GetPlayers() do
			Data.save(player)
		end
	end
end)
game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		Data.save(player)
	end
end)

-- Studio only: the check tools in src/tools ask for a level (0 is the test course).
if RunService:IsStudio() then
	local testGo = Instance.new("RemoteEvent")
	testGo.Name = "TestGoToLevel"
	testGo.Parent = remotes
	testGo.OnServerEvent:Connect(function(_, n)
		if typeof(n) == "number" then
			goToLevel(n, "Select")
		end
	end)
	-- M45: latch a signal of the level being played, as if its plates were pressed (src/tools/M45Check.luau).
	local testLatch = Instance.new("RemoteEvent")
	testLatch.Name = "TestLatch"
	testLatch.Parent = remotes
	testLatch.OnServerEvent:Connect(function(_, name)
		local signal = typeof(name) == "string" and signals[name]
		if signal then
			signal.latched = true -- tickPlates turns it on and moves its movers
		end
	end)
	-- A fake receipt (Studio cannot buy a product whose id is still 0): returns the decision.
	local testBuy = Instance.new("RemoteFunction")
	testBuy.Name = "TestBuy"
	testBuy.Parent = remotes
	testBuy.OnServerInvoke = function(player, key, purchaseId, userId)
		local buyer = if typeof(userId) == "number" then userId else player.UserId
		return tostring(Shop.grant(buyer, key, tostring(purchaseId)))
	end
	-- M30: a crate with a chosen roll, no receipt (src/tools/M30Check.luau).
	local testCrate = Instance.new("RemoteFunction")
	testCrate.Name = "TestCrate"
	testCrate.Parent = remotes
	testCrate.OnServerInvoke = function(player, r)
		if typeof(r) ~= "number" or r < 0 or r >= 1 then
			return nil
		end
		return Shop.openCrate(player, r)
	end
	-- M50: read or set this player's saved tutorialDone (src/tools/M50Check.luau puts it back).
	local testTutorial = Instance.new("RemoteFunction")
	testTutorial.Name = "TestTutorial"
	testTutorial.Parent = remotes
	testTutorial.OnServerInvoke = function(player, value)
		local data = Data.get(player)
		if data and typeof(value) == "boolean" then
			data.tutorialDone = value
			player:SetAttribute("TutorialDone", value)
		end
		return data and data.tutorialDone
	end
	-- M41: wear any cosmetic without owning it (src/tools/M41Check.luau; passes cannot be bought in Studio).
	local testEquip = Instance.new("RemoteEvent")
	testEquip.Name = "TestEquip"
	testEquip.Parent = remotes
	testEquip.OnServerEvent:Connect(function(player, slot, id)
		if typeof(slot) == "string" and typeof(id) == "string" and Shared.cosmetic(slot, id) then
			equipItem(player, slot, id)
		end
	end)
end

----------------------------------------------------------------------------------------
-- PvP races (PLAN.md M43). A race server runs one racer; Pvp holds what the two race servers
-- share (the record) and carries their messages. In Studio the race runs in the lobby server.
----------------------------------------------------------------------------------------

local function setRaceState(r: any, state: string)
	r.state = state
	ReplicatedStorage:SetAttribute("PvpState", state)
end

-- The result, once: the rating (Random races), the result screen, the racer free to move.
local function concludeRace(r: any, record: any)
	if r.state == "Done" then
		return
	end
	local winner = record.winner
	local outcome = if record.cancelled then "Cancelled" elseif winner == r.me then "Won" elseif winner == 0 then "NoWinner" else "Lost"
	local reason = if outcome == "Cancelled"
		then "NoShow"
		elseif outcome == "NoWinner" then "TimeUp"
		elseif record.done["u" .. tostring(winner)] then "Finished"
		else "Left"
	setRaceState(r, "Done")
	if r.conn then
		r.conn:Disconnect()
	end
	local player = r.player
	local data = Data.get(player)
	local rating = if data then data.pvpRating else r.mine
	local change = 0
	if r.rated and data and (outcome == "Won" or outcome == "Lost") then
		rating = Shared.elo(r.mine, r.theirs, if outcome == "Won" then 1 else 0)
		change = rating - r.mine
		data.pvpRating = rating
		if outcome == "Won" then
			data.pvpWins += 1
		else
			data.pvpLosses += 1
		end
		player:SetAttribute("PvpRating", rating)
		task.spawn(Data.submitRating, player.UserId, rating)
	end
	local root = rootOf(player)
	if root then
		root.Anchored = false
	end
	notify:FireClient(player, "PvpResult", {
		outcome = outcome,
		reason = reason,
		rated = r.rated,
		ms = record.done["u" .. r.me],
		rivalMs = record.done["u" .. r.rival],
		rating = rating,
		change = change,
		text = Shared.raceResultText(outcome, reason),
	})
	print(string.format("[Pvp] race %s: %s (%s), rating %d", r.id, outcome, reason, rating))
end

-- What the shared record says now: the start time, or the result.
local function raceRead(r: any, record: any)
	if race ~= r or r.state == "Done" then
		return
	end
	if record.cancelled or record.winner ~= nil then
		concludeRace(r, record)
	elseif record.startAt and r.state == "Waiting" then
		r.startAt = record.startAt
		for _, name in { "PvpStartAt", "RunStart", "LevelStart" } do -- the timer starts at GO
			ReplicatedStorage:SetAttribute(name, record.startAt)
		end
		setRaceState(r, "Countdown")
	end
end

local function raceMessage(r: any, message: any)
	if race ~= r or r.state == "Done" or type(message) ~= "table" or message.u ~= r.rival then
		return
	end
	if message.k == "p" and type(message.p) == "number" then
		ReplicatedStorage:SetAttribute("PvpRivalProgress", math.clamp(message.p, 0, 1))
	elseif message.k == "f" or message.k == "q" then
		if message.k == "f" then
			ReplicatedStorage:SetAttribute("PvpRivalProgress", 1)
		end
		local record = Pvp.getRace(r.id)
		if record then
			raceRead(r, record)
		end
	end
end

-- GO at startAt; reads the record every 1 s while waiting and every 5 s while racing, in case a
-- message was lost; calls the race off after PvpWaitMax and ends it after PvpMaxTime.
local function raceLoop(r: any)
	local lastRead = 0
	while race == r and r.state ~= "Done" do
		local now = workspace:GetServerTimeNow()
		if r.state == "Countdown" and now >= r.startAt then
			setRaceState(r, "Racing")
			local root = rootOf(r.player)
			if root then
				root.Anchored = false
			end
			print(string.format("[Pvp] race %s: GO", r.id))
		end
		if os.clock() - lastRead >= (if r.state == "Racing" then 5 else 1) then
			lastRead = os.clock()
			local record
			if r.state == "Waiting" and os.clock() - r.since > C.PvpWaitMax then
				record = Pvp.cancel(r.id) -- if the rival got ready meanwhile, the countdown goes on
			elseif r.state == "Racing" and now - r.startAt > C.PvpMaxTime then
				record = Pvp.timeUp(r.id)
			else
				record = Pvp.getRace(r.id)
			end
			if record then
				raceRead(r, record)
			end
		end
		task.wait(0.1)
	end
end

-- The racer arrives: the race's level, held on Order 0 until GO.
local function startRace(player: Player, raceId: string)
	local record = Pvp.getRace(raceId)
	if race or not record or not table.find(record.p, player.UserId) or not levelData[record.level] then
		notify:FireClient(player, "Toast", { text = "That race is over" })
		return
	end
	local rival = if record.p[1] == player.UserId then record.p[2] else record.p[1]
	local r = {
		id = raceId,
		player = player,
		me = player.UserId,
		rival = rival,
		level = record.level,
		rated = record.rated == true,
		mine = record.r["u" .. player.UserId] or C.PvpStartRating,
		theirs = record.r["u" .. rival] or C.PvpStartRating,
		state = "Waiting",
		since = os.clock(),
		startAt = 0,
		steps = 0,
		total = 0,
		seen = {},
		conn = nil :: RBXScriptConnection?,
	}
	race = r
	-- The steps: checkpoints and pedestals above Order 0, and the 3 seals of an island.
	local info = levelData[record.level]
	for order in info.checkpoints do
		r.total += if order > 0 then 1 else 0
	end
	for _, pedestal in info.pedestals do
		r.total += if (pedestal:GetAttribute("Order") or 0) > 0 then 1 else 0
	end
	r.total += if info.signals["L" .. record.level .. "_SealA"] then 3 else 0
	local later = workspace:GetServerTimeNow() + 3600 -- the timer shows 0:00.00 until GO
	ReplicatedStorage:SetAttribute("PvpRace", raceId)
	ReplicatedStorage:SetAttribute("PvpRival", record.n["u" .. rival] or "Rival")
	ReplicatedStorage:SetAttribute("PvpRivalRating", r.theirs)
	ReplicatedStorage:SetAttribute("PvpRated", r.rated)
	ReplicatedStorage:SetAttribute("PvpRivalProgress", 0)
	ReplicatedStorage:SetAttribute("PvpStartAt", later)
	player:SetAttribute("PvpProgress", 0)
	setRaceState(r, "Waiting")
	goToLevel(record.level, "Race")
	ReplicatedStorage:SetAttribute("RunStart", later)
	ReplicatedStorage:SetAttribute("LevelStart", later)
	r.conn = Pvp.subscribe(raceId, function(message)
		raceMessage(r, message)
	end)
	print(string.format("[Pvp] race %s: %s vs %s on Level %d (%s)", raceId, player.Name, ReplicatedStorage:GetAttribute("PvpRival"), record.level, if r.rated then "rated" else "friendly"))
	local after = Pvp.ready(raceId, r.me, workspace:GetServerTimeNow())
	if after then
		raceRead(r, after)
	end
	task.spawn(raceLoop, r)
end

raceStep = function(key: any)
	local r = race
	if not r or r.state ~= "Racing" or r.seen[key] then
		return
	end
	r.seen[key] = true
	r.steps += 1
	local progress = Shared.raceProgress(r.steps, r.total)
	r.player:SetAttribute("PvpProgress", progress)
	task.spawn(Pvp.publish, r.id, { u = r.me, k = "p", p = progress })
end

finishRace = function()
	local r = race
	if not r or r.state ~= "Racing" then
		return
	end
	local ms = math.floor((workspace:GetServerTimeNow() - r.startAt) * 1000)
	r.player:SetAttribute("PvpProgress", 1)
	local record = Pvp.finish(r.id, r.me, ms)
	Pvp.publish(r.id, { u = r.me, k = "f", ms = ms })
	if record then
		raceRead(r, record)
	end
end

-- Leaving before the result: a call-off while waiting, a loss once the countdown has begun. The
-- loss is set before anything yields, as the data is saved right after (PlayerRemoving).
-- ponytail: a racer who leaves in the instant between the rival's ready and their own next read
-- is called off, not charged a loss.
local function raceLeave(player: Player)
	local r = race
	if not r or r.player ~= player or r.state == "Done" then
		return
	end
	local waiting = r.state == "Waiting"
	setRaceState(r, "Done")
	if r.conn then
		r.conn:Disconnect()
	end
	if waiting then
		task.spawn(Pvp.cancel, r.id)
		return
	end
	local data = Data.get(player)
	if r.rated and data then
		data.pvpRating = Shared.elo(r.mine, r.theirs, 0)
		data.pvpLosses += 1
		player:SetAttribute("PvpRating", data.pvpRating)
		task.spawn(Data.submitRating, player.UserId, data.pvpRating)
	end
	task.spawn(function()
		Pvp.forfeit(r.id, r.me)
		Pvp.publish(r.id, { u = r.me, k = "q" })
	end)
end

-- Studio: back in the lobby, the race is over for this server.
local function clearRace()
	race = nil
	for _, name in { "PvpRace", "PvpState", "PvpRival", "PvpRivalRating", "PvpRated", "PvpRivalProgress", "PvpStartAt" } do
		ReplicatedStorage:SetAttribute(name, nil)
	end
end

-- The Random queue, for the players in this lobby server.
local queued: { [Player]: { t: number, refreshed: number, lost: boolean } } = {}
local function ratingOf(player: Player): number
	return player:GetAttribute("PvpRating") or C.PvpStartRating
end
local function queueLeave(player: Player, quiet: boolean?)
	if not queued[player] then
		return
	end
	queued[player] = nil
	task.spawn(Pvp.leave, player.UserId)
	if not quiet then
		notify:FireClient(player, "PvpQueue", { state = "Off" })
	end
end
local function queueJoin(player: Player)
	if queued[player] or race then
		return
	end
	local now = workspace:GetServerTimeNow()
	queued[player] = { t = now, refreshed = os.clock(), lost = false }
	task.spawn(Pvp.join, player.UserId, player.DisplayName, ratingOf(player), now)
	notify:FireClient(player, "PvpQueue", { state = "Searching", rating = ratingOf(player) })
	print(string.format("[Pvp] %s is looking for a rival", player.Name))
end

-- One racer to their own reserved server, with the race id (in Studio: the race starts here).
local function sendToRace(player: Player, raceId: string)
	if RunService:IsStudio() then
		startRace(player, raceId)
		return
	end
	local options = Instance.new("TeleportOptions")
	options.ShouldReserveServer = true
	options:SetTeleportData({ pvpRace = raceId })
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player }, options)
	if not ok then
		warn("[Pvp] teleport to the race failed: " .. tostring(err))
		notify:FireClient(player, "Toast", { text = "Could not reach the race: " .. tostring(err) })
	end
end

----------------------------------------------------------------------------------------
-- The lobby (PLAN.md M29)
----------------------------------------------------------------------------------------

-- A pad's group is the players over it; the right size held for LobbyCountdown launches it.
type LobbyPad = { pad: BasePart, label: TextLabel, idle: string, need: number, kind: string, key: string?, since: number, holdUntil: number }
local lobbyPads: { LobbyPad } = {}
for _, row in { { "SoloPad", "SoloSign", 1, "Solo" }, { "DuoPad", "DuoSign", 2, "Duo" }, { "PvpFriendPad", "PvpFriendSign", 2, "Friend" }, { "PvpRandomPad", "PvpRandomSign", 1, "Random" } } do
	local pad = lobbyFolder and lobbyFolder:FindFirstChild(row[1])
	local sign = lobbyFolder and lobbyFolder:FindFirstChild(row[2])
	local label = sign and sign:FindFirstChild("TextLabel", true)
	if lobbyServer and pad and label then
		table.insert(lobbyPads, { pad = pad, label = label, idle = label.Text, need = row[3], kind = row[4], since = 0, holdUntil = 0 })
	end
end

-- Starts the group's run (M43: or race, or joins the Random queue). Returns the sign text when
-- it could not, or what it is doing.
local function launch(group: { Player }, kind: string): string?
	if kind == "Random" then
		queueJoin(group[1])
		return "Searching..."
	end
	for _, player in group do
		queueLeave(player)
	end
	if kind == "Friend" then
		if RunService:IsStudio() then
			return "In Studio, test PvP on the Random pad"
		end
		local function entry(player: Player)
			return { id = player.UserId, name = player.DisplayName, rating = player:GetAttribute("PvpRating") or C.PvpStartRating }
		end
		-- Friend races are friendly (not rated), so a second account cannot farm rating (PLAN.md M43).
		local raceId = Pvp.newRace(entry(group[1]), entry(group[2]), false, Shared.raceLevel(math.random()))
		if not raceId then
			return "Could not start, try again"
		end
		for _, player in group do
			task.spawn(sendToRace, player, raceId)
		end
		return nil
	end
	if RunService:IsStudio() then -- no teleports in Studio: the run takes this whole server
		if #Players:GetPlayers() ~= #group then
			return "In Studio, every test player must be on the pad"
		end
		afterTutorial = { n = 1, reason = "Start" }
		if needsTutorial(group) then -- M50
			goToLevel(C.TutorialLevel, "Tutorial")
		else
			goToLevel(1, "Start")
		end
		return nil
	end
	local options = Instance.new("TeleportOptions")
	options.ShouldReserveServer = true
	options:SetTeleportData({ tutorial = needsTutorial(group) }) -- M50: the run server starts with the tutorial
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, group, options)
	if not ok then
		warn("[Lobby] teleport failed: " .. tostring(err))
		for _, player in group do -- the reason on screen, so a failed start can be reported without F9
			notify:FireClient(player, "Toast", { text = "Could not start: " .. tostring(err) })
		end
		return "Could not start, try again"
	end
	return nil
end

local function tickLobby()
	for _, row in lobbyPads do
		local group, ids = {}, {}
		if inLobby() then
			for _, player in Players:GetPlayers() do
				local root = rootOf(player)
				if root and isOnPlate(root.Position, row.pad) and not (row.kind == "Random" and queued[player]) then
					table.insert(group, player)
					table.insert(ids, player.UserId)
				end
			end
		end
		table.sort(ids)
		local key = table.concat(ids, ",")
		if os.clock() < row.holdUntil then
			continue -- a message or "Starting..." stays up
		elseif #group ~= row.need then
			row.key = nil
			row.label.Text = row.idle
		elseif key ~= row.key then
			row.key, row.since = key, os.clock()
		end
		if row.key then
			local left = C.LobbyCountdown - (os.clock() - row.since)
			if left > 0 then
				row.label.Text = string.format("Starting in %d", math.ceil(left))
			else
				row.key = nil
				row.label.Text = launch(group, row.kind) or "Starting..."
				row.holdUntil = os.clock() + 3
				print(string.format("[Lobby] %s launched %s: %s", row.pad.Name, key, row.label.Text))
			end
		end
	end
end
if #lobbyPads > 0 then
	task.spawn(function()
		while true do
			task.wait(0.2)
			tickLobby()
		end
	end)
end

-- Menu -> Lobby: a run server sends the player to a public server (a lobby); in a lobby
-- server (Studio) everyone goes back to the lobby.
local requestLobby = remotes:WaitForChild("RequestLobby") :: RemoteEvent
requestLobby.OnServerEvent:Connect(function(player)
	if inLobby() or moving then
		return
	elseif reservedServer then
		raceLeave(player) -- M43: a loss once the countdown has begun (a call-off while waiting)
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player })
		if not ok then
			warn("[Lobby] teleport to the lobby failed: " .. tostring(err))
			notify:FireClient(player, "Toast", { text = "Could not reach the lobby, try again" })
		end
	elseif lobbyServer then
		print(string.format("[Lobby] %s took everyone back to the lobby", player.Name))
		raceLeave(player) -- M43 (Studio races run in the lobby server)
		clearRace()
		goToLevel(1, "Lobby")
	end
end)

-- M43: a lobby server with someone in the Random queue keeps their entries alive, tries to
-- match, and sends anyone matched to their race 2 s after telling them who the rival is.
if lobbyServer then
	task.spawn(function()
		while true do
			task.wait(2)
			local mine = {}
			for player in queued do
				table.insert(mine, player)
			end
			if #mine > 0 then
				for _, player in mine do
					local q = queued[player]
					if q and os.clock() - q.refreshed >= 10 then
						q.refreshed = os.clock()
						q.lost = not Pvp.refresh(player.UserId, player.DisplayName, ratingOf(player), q.t)
					end
				end
				Pvp.matchOnce(if game.JobId ~= "" then game.JobId else "studio", math.random())
				for _, player in mine do
					local q = queued[player]
					local raceId = q and Pvp.takeMatch(player.UserId)
					if raceId and queued[player] then
						queued[player] = nil
						local record = Pvp.getRace(raceId)
						local rival = record and (if record.p[1] == player.UserId then record.p[2] else record.p[1])
						notify:FireClient(player, "PvpQueue", {
							state = "Found",
							rival = record and record.n["u" .. tostring(rival)] or "Rival",
							rivalRating = record and record.r["u" .. tostring(rival)],
						})
						task.delay(2, function()
							if player.Parent then
								sendToRace(player, raceId)
							end
						end)
					elseif q and q.lost and queued[player] then
						q.lost = false -- the entry ran out (the store failed for a while): queue again
						Pvp.join(player.UserId, player.DisplayName, ratingOf(player), q.t)
					end
				end
			end
		end
	end)
end
local pvpCancel = remotes:WaitForChild("PvpCancel") :: RemoteEvent
pvpCancel.OnServerEvent:Connect(function(player)
	queueLeave(player)
end)

-- Studio only: src/tools/M43Check.luau queues a fake rival and plays its side of the race.
if RunService:IsStudio() then
	local testPvp = Instance.new("RemoteFunction")
	testPvp.Name = "TestPvp"
	testPvp.Parent = remotes
	testPvp.OnServerInvoke = function(_, action, a, b, c)
		if action == "SelfTest" then
			return (pcall(Pvp.selfTest))
		elseif action == "Queue" and typeof(a) == "number" and typeof(b) == "number" then
			Pvp.forceLevel = if typeof(c) == "number" then c else nil
			Pvp.join(a, "Rival", b, workspace:GetServerTimeNow() - 1)
			return true
		elseif action == "Queued" and typeof(a) == "number" then
			return Pvp.queued(a)
		elseif action == "WaitMax" and typeof(a) == "number" then
			C.PvpWaitMax = a
			return true
		elseif action == "Rival" and race then
			local r, now = race, workspace:GetServerTimeNow()
			if a == "ready" then
				Pvp.ready(r.id, r.rival, now)
			elseif a == "progress" and typeof(b) == "number" then
				Pvp.publish(r.id, { u = r.rival, k = "p", p = b })
			elseif a == "finish" and typeof(b) == "number" then
				Pvp.finish(r.id, r.rival, b)
				Pvp.publish(r.id, { u = r.rival, k = "f", ms = b })
			elseif a == "quit" then
				Pvp.forfeit(r.id, r.rival)
				Pvp.publish(r.id, { u = r.rival, k = "q" })
			else
				return false
			end
			return true
		end
		return false
	end
end

goToLevel(1, if lobbyServer then "Lobby" else "Start") -- onPlayer restarts the run clock when the first player arrives

----------------------------------------------------------------------------------------
-- Players joining and leaving
----------------------------------------------------------------------------------------

local function onCharacter(player: Player, character: Model)
	local function group(inst: Instance)
		if inst:IsA("BasePart") then
			inst.CollisionGroup = "Characters"
		end
	end
	for _, inst in character:GetDescendants() do
		group(inst)
	end
	character.DescendantAdded:Connect(group)

	-- A holder who dies (the Roblox menu's "Reset Character") loses the lantern at once.
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid then
		(humanoid :: Humanoid).Died:Connect(function()
			dropLantern(player)
			Portals.dropCube(player)
		end)
	end
	if character:WaitForChild("HumanoidRootPart", 5) then
		applyTrail(player)
		if raceHeld() then
			(character.HumanoidRootPart :: BasePart).Anchored = true -- M43: a new character waits for GO too
		end
	end
	syncLens(player) -- a new character comes with an empty Backpack

	-- A new character (first spawn, or the Roblox menu's "Reset Character") is put on the
	-- player's own hidden spawn by Roblox itself (see onPlayer); only the world is set here.
	local checkpoint = checkpointOf[player] or home()
	if checkpoint then
		setWorld(player, startWorldOf(checkpoint))
	end
end

local runClockStarted = false
local tutorialStarted = false -- M50: a run server starts its tutorial once

local function onPlayer(player: Player)
	-- The run clock starts with the first player in, not when the server starts.
	if not runClockStarted then
		runClockStarted = true
		firstJoinAt = os.clock()
		if ReplicatedStorage:GetAttribute("Level") == 1 and ReplicatedStorage:GetAttribute("RunRanked") then
			local now = workspace:GetServerTimeNow()
			ReplicatedStorage:SetAttribute("RunStart", now)
			ReplicatedStorage:SetAttribute("LevelStart", now)
		end
	end
	updateMode()
	setWorld(player, "Day")
	player:SetAttribute("CheckpointOrder", 0)
	player:SetAttribute("FreeHints", 1)
	player:SetAttribute("HoldingLantern", false)
	player:SetAttribute("SwitchMode", "Normal")
	player:SetAttribute("LevelReached", 1)
	player:SetAttribute("Shards", "")
	for _, slot in Shared.Slots do
		player:SetAttribute("Eq" .. slot, Shared.Cosmetics[slot][1].id)
	end
	task.spawn(function()
		local data = Data.load(player)
		if not player.Parent then
			return
		end
		player:SetAttribute("LevelReached", data.levelReached)
		player:SetAttribute("Shards", shardsText(data))
		player:SetAttribute("PvpRating", data.pvpRating) -- M43
		player:SetAttribute("TutorialDone", data.tutorialDone == true) -- M50
		-- The saved looks, as long as they are still allowed.
		for _, slot in Shared.Slots do
			local id = data.equipped[slot]
			if typeof(id) == "string" and Shared.cosmetic(slot, id) and Shop.canEquip(player, slot, id) then
				player:SetAttribute("Eq" .. slot, id)
			end
		end
		applyTrail(player)
		dressLens(player)
		Rewards.onLoad(player, data) -- M31 (also refreshes the skins)
	end)

	-- Each player gets a hidden SpawnLocation that follows their checkpoint, and Roblox
	-- respawns them on it (Player.RespawnLocation). Moving a new character from a script
	-- instead was undone by Roblox's own spawn placement whenever a real avatar took a
	-- moment to load (found by src/tools/M3Check.luau, 15 Nov 2026, two attempts).
	-- ponytail: the hidden spawns are ordinary enabled spawns, so a player who joins before
	-- this function has run for them could appear on someone else's checkpoint. Harmless
	-- (PLAN.md E5 wants a joiner at their partner's checkpoint anyway).
	local start = home()
	if start then
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "CheckpointSpawn_" .. player.UserId
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.CanTouch = false
		spawn.CanQuery = false
		spawn.Transparency = 1
		spawn.Neutral = true
		spawn.Duration = 0 -- no force-field bubble
		spawn.Size = Vector3.new(4, 1, 4)
		spawn.CFrame = start.CFrame
		spawn.Parent = workspace
		spawnOf[player] = spawn
		player.RespawnLocation = spawn
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
	-- M43: a race server's racer, sent here from a lobby with the race id.
	if reservedServer then
		local joinData = player:GetJoinData()
		local teleportData = joinData and joinData.TeleportData
		if type(teleportData) == "table" and type(teleportData.pvpRace) == "string" then
			task.spawn(startRace, player, teleportData.pvpRace)
		elseif type(teleportData) == "table" and teleportData.tutorial == true and not tutorialStarted then
			-- M50: the group's first player in starts the tutorial (once per server, before anything moved)
			tutorialStarted = true
			if ReplicatedStorage:GetAttribute("Level") == 1 and not moving and not completing then
				afterTutorial = { n = 1, reason = "Start" }
				goToLevel(C.TutorialLevel, "Tutorial")
			end
		end
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	if holder == player then
		resetLantern() -- E9: the lantern goes back to its pedestal
	end
	updateMode(player)
	Portals.clear(player)
	lastSwitch[player] = nil
	checkpointOf[player] = nil
	if spawnOf[player] then
		spawnOf[player]:Destroy()
		spawnOf[player] = nil
	end
	lastRespawn[player] = nil
	lastReset[player] = nil
	lastLanternToast[player] = nil
	skipVotes[player] = nil -- M50
	zoneOf[player] = nil
	zoneSince[player] = nil
	pairOf[player] = nil
	autoDenied[player] = nil
	hintUntil[player] = nil
	lastCallout[player] = nil
	raceLeave(player) -- M43: before the save, so a loss is kept
	queueLeave(player, true)
	task.spawn(Data.release, player)
end)
