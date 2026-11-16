-- GameServer (Script) -> ServerScriptService.GameServer
-- Milestones M2 to M7: the server owns each player's world (PLAN.md 2.4), enforces the
-- switch cooldown (2.2), runs checkpoints, hazards, KillY and Reset (2.6), plates, signals
-- and movers (5.5), the solo echo (2.5), the Solo/Duo mode (4.1), the level flow
-- (exit, level complete, moving the team to the next level), sweepers (5.5) and the
-- lantern with its pedestals (2.7).
-- Contract: PLAN.md section 5.3, script 2, and 5.4 (remotes).
-- Not built yet: zones (M8), finish (M9), saved data (M10).

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C

Shared.selfTest()

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestSwitch = remotes:WaitForChild("RequestSwitch") :: RemoteEvent
local switchDenied = remotes:WaitForChild("SwitchDenied") :: RemoteEvent
local requestReset = remotes:WaitForChild("RequestReset") :: RemoteEvent
local notify = remotes:WaitForChild("Notify") :: RemoteEvent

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
	}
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
	for _, part in CollectionService:GetTagged("Plate") do
		if part:IsA("BasePart") and part:IsDescendantOf(folder) then
			local signal = signalFor(part)
			if signal then
				table.insert(signal.plates, part)
				plateMaterial[part] = part.Material
				part:SetAttribute("Pressed", false)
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

-- The level being played. Only goToLevel (further down) changes these six.
local level: Instance? = nil
local killY = -math.huge
local checkpoints: { [number]: BasePart } = {} -- by Order
local signals: { [string]: Signal } = {}
local sweepers: { Sweeper } = {}
local hazards: { BasePart } = {}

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
	for _, inst in copy:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = true
			inst.CanCollide = false
			inst.CanTouch = false
			inst.CanQuery = false
			inst.Transparency = math.max(inst.Transparency, C.EchoTransparency)
		elseif inst:IsA("Decal") then
			inst.Transparency = math.max(inst.Transparency, C.EchoTransparency)
		elseif inst:IsA("Humanoid") then
			inst.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		elseif inst:IsA("BaseScript") or inst:IsA("ForceField") or inst:IsA("Sound") then
			inst:Destroy()
		end
	end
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
	ReplicatedStorage:SetAttribute("Mode", if count >= 2 then "Duo" else "Solo")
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

-- Returns true when the switch happened, or false and the reason (PLAN.md 5.4 SwitchDenied).
-- groundCF and groundWorld are where the player last stood, as their device reported it.
local function trySwitch(player: Player, cause: string, groundCF: CFrame?, groundWorld: string?): (boolean, string?)
	if cause == "Key" and player:GetAttribute("HoldingLantern") then
		return false, "Lantern"
	end
	local now = os.clock()
	if cause == "Key" and now - (lastSwitch[player] or -math.huge) < C.ServerSwitchCooldown then
		return false, "Cooldown"
	end
	lastSwitch[player] = now
	local oldWorld = player:GetAttribute("World") or "Day"
	local world = Shared.other(oldWorld)
	clearEcho()
	setWorld(player, world)

	-- Solo: leave an echo at the last ground spot, if that ground was in the world just left.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if ReplicatedStorage:GetAttribute("Mode") == "Solo" and root and groundCF and groundWorld == oldWorld then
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
	-- "Jump" (jump-flip, M8) is not built yet, so only "Key" does anything.
	if cause ~= "Key" then
		return
	end
	if typeof(groundCF) ~= "CFrame" then
		groundCF = nil
	end
	if groundWorld ~= "Day" and groundWorld ~= "Night" then
		groundWorld = nil
	end
	local ok, reason = trySwitch(player, cause, groundCF, groundWorld)
	if not ok then
		switchDenied:FireClient(player, reason, player:GetAttribute("World"))
	end
end)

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

-- A player whose world sees the plate, or the echo in a matching world, is on it.
local function platePressed(plate: BasePart): boolean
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

local function tickPlates()
	for name, signal in signals do
		for _, plate in signal.plates do
			local pressed = platePressed(plate)
			if plate:GetAttribute("Pressed") ~= pressed then
				plate:SetAttribute("Pressed", pressed)
				plate.Material = if pressed then Enum.Material.Neon else plateMaterial[plate]
			end
		end
		local on = signalOn(name)
		if on ~= signal.on then
			signal.on = on
			for _, mover in signal.movers do
				if on and mover.latch then
					signal.latched = true
				end
				setMover(mover, on)
			end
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
local function seatLantern(data: Level, pedestal: BasePart)
	local lantern = data.lantern :: Model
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
	local checkpoint = checkpointOf[player] or checkpoints[0]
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
	setWorld(player, startWorldOf(checkpoint))
	task.wait(0.1)
	root.Anchored = false
end

-- Fade, move to the checkpoint, fade back. The echo rule is in setWorld. A holder who is
-- sent back loses the lantern to its pedestal.
local function respawn(player: Player)
	lastRespawn[player] = os.clock()
	dropLantern(player)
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
-- Checkpoints never go back (PLAN.md 2.6).
local function setCheckpoint(player: Player, checkpoint: BasePart)
	local order = checkpoint:GetAttribute("Order")
	local reached = checkpointOf[player] and checkpointOf[player]:GetAttribute("Order") or 0
	if order <= reached then
		return
	end
	checkpointOf[player] = checkpoint
	if spawnOf[player] then
		-- On top of the part: a new character must not appear inside a 4-tall pedestal.
		spawnOf[player].CFrame = checkpoint.CFrame + Vector3.new(0, checkpoint.Size.Y / 2, 0)
	end
	player:SetAttribute("CheckpointOrder", order)
	notify:FireClient(player, "Checkpoint", { order = order })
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
	if not data or not data.lantern or holder or data.lanternOn ~= pedestal then
		return false
	end
	if not hand or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local lantern = data.lantern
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
	for _, signal in data.signals do
		signal.on = false
		signal.latched = false
		for _, plate in signal.plates do
			plate:SetAttribute("Pressed", false)
			plate.Material = plateMaterial[plate]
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
	sweepers = data.sweepers
	hazards = data.hazards
	completing = false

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
		if spawnOf[player] and checkpoints[0] then
			spawnOf[player].CFrame = checkpoints[0].CFrame
		end
		lastRespawn[player] = os.clock() -- no hazard or KillY respawn while being moved
		task.spawn(placeAtCheckpoint, player)
	end
	print(string.format("[Level] now playing level %d (%s)", n, reason))
	return true
end

-- Runs once per level, however many touches the exit gets: banner now, the next level
-- LevelCompleteDelay seconds later, with the screen faded to black for the move.
-- Not built yet: Data.unlockLevel (M10) and finishRun after Level 5 (M9).
local function completeLevel()
	if completing then
		return
	end
	completing = true
	local n = ReplicatedStorage:GetAttribute("Level")
	print(string.format("[Level] level %d complete", n))
	notify:FireAllClients("LevelComplete", { level = n })
	task.delay(C.LevelCompleteDelay - C.RespawnFade, function()
		-- Something else (Level Select, a test) may have changed the level meanwhile.
		if not completing or ReplicatedStorage:GetAttribute("Level") ~= n then
			return
		end
		notify:FireAllClients("Respawn", {})
		task.wait(C.RespawnFade)
		-- ponytail: with no next level this warns and `completing` stays true, so the exit
		-- goes quiet. finishRun (M9) takes over for Level 5.
		goToLevel(n + 1, "Exit")
	end)
end

local lastLanternToast: { [Player]: number } = {}

-- Either player touching the level's Exit, in a world where it exists, ends the level for
-- the team. An exit with NeedsLantern only counts for the player holding the lantern (M7).
local function onExit(player: Player, exit: BasePart)
	if not level or not exit:IsDescendantOf(level) then
		return
	end
	if not Shared.visibleIn(exit, player:GetAttribute("World") or "Day") then
		return
	end
	if exit:GetAttribute("NeedsLantern") ~= true or player:GetAttribute("HoldingLantern") == true then
		completeLevel()
	elseif os.clock() - (lastLanternToast[player] or -math.huge) >= C.ToastSeconds then
		lastLanternToast[player] = os.clock()
		notify:FireClient(player, "Toast", { text = "Bring the lantern" })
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
end

-- ponytail: the run clock starts when the server does, a moment before the first player
-- is in. Start it from the first spawn instead when the timer (M9) shows it matters.
goToLevel(1, "Start")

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
		end)
	end

	-- A new character (first spawn, or the Roblox menu's "Reset Character") is put on the
	-- player's own hidden spawn by Roblox itself (see onPlayer); only the world is set here.
	local checkpoint = checkpointOf[player] or checkpoints[0]
	if checkpoint then
		setWorld(player, startWorldOf(checkpoint))
	end
end

local function onPlayer(player: Player)
	updateMode()
	setWorld(player, "Day")
	player:SetAttribute("CheckpointOrder", 0)
	player:SetAttribute("FreeHints", 1)
	player:SetAttribute("HoldingLantern", false)

	-- Each player gets a hidden SpawnLocation that follows their checkpoint, and Roblox
	-- respawns them on it (Player.RespawnLocation). Moving a new character from a script
	-- instead was undone by Roblox's own spawn placement whenever a real avatar took a
	-- moment to load (found by src/tools/M3Check.luau, 15 Nov 2026, two attempts).
	-- ponytail: the hidden spawns are ordinary enabled spawns, so a player who joins before
	-- this function has run for them could appear on someone else's checkpoint. Harmless
	-- (PLAN.md E5 wants a joiner at their partner's checkpoint anyway).
	if checkpoints[0] then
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
		spawn.CFrame = checkpoints[0].CFrame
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
	lastSwitch[player] = nil
	checkpointOf[player] = nil
	if spawnOf[player] then
		spawnOf[player]:Destroy()
		spawnOf[player] = nil
	end
	lastRespawn[player] = nil
	lastReset[player] = nil
	lastLanternToast[player] = nil
end)
