-- Portals (ModuleScript) -> ServerScriptService.Portals
-- Milestones M16 and M17: the Portal Lens. Shooting portals onto lens walls, player travel
-- through a pair, cubes and lasers (PLAN.md 2.14). Required and started by GameServer, which hands in the
-- functions it owns (setWorld and the refusal message), so the World attribute still has
-- only one writer.
-- Contract: PLAN.md 2.14, M16 (shoot, tick, clear) and M17 (cubes, lasers).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"))
local C = Shared.C

local PhysicsService = game:GetService("PhysicsService")

local Portals = {}

type Api = {
	setWorld: (Player, string) -> (),
	deny: (Player, string) -> (), -- the denied flash with this reason (SwitchDenied)
	exitSpeed: (Player, Vector3) -> (), -- the player's own device sets its speed (Notify "Portal")
}
local api: Api

local folder = workspace:FindFirstChild("Portals")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Portals"
	folder.Parent = workspace
end

local owned: { [Player]: { [string]: BasePart } } = {} -- player -> world -> portal
local lastShot: { [Player]: number } = {}
local lastTry: { [Player]: number } = {} -- last travel or refused walk-in
local MAX_TILT = math.sin(math.rad(C.PortalWallTilt))
local FRONT = 3 -- studs in front of a portal that take you in (2.14)
-- ponytail: the exit spot is 3.5 out, half a stud past the 3-stud trigger, so standing still
-- at the exit never counts as walking into it. 2.14 says 3; change both together if needed.
local EXIT_OUT = 3.5

local startCubes -- defined with the cubes, below

function Portals.start(given: Api)
	api = given
	-- Collision groups (2.14): a loose cube only lands on parts of its own world; a carried
	-- cube touches nothing.
	for _, name in { "DayParts", "NightParts", "DayCubes", "NightCubes", "HeldCube", "Rays" } do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	PhysicsService:CollisionGroupSetCollidable("DayCubes", "NightParts", false)
	PhysicsService:CollisionGroupSetCollidable("NightCubes", "DayParts", false)
	PhysicsService:CollisionGroupSetCollidable("DayCubes", "NightCubes", false)
	for _, other in PhysicsService:GetRegisteredCollisionGroups() do
		PhysicsService:CollisionGroupSetCollidable("HeldCube", other.name, false)
	end
	PhysicsService:CollisionGroupSetCollidable("HeldCube", "Rays", true) -- a beam stops at a carried cube (2.14)
	for _, part in workspace:WaitForChild("Levels"):GetDescendants() do
		if part:IsA("BasePart") and not CollectionService:HasTag(part, "Cube") then
			local world = Shared.partWorld(part)
			if world ~= "Both" then
				part.CollisionGroup = world .. "Parts"
			end
		end
	end
	for _, mirror in CollectionService:GetTagged("Mirror") do -- M54: a mirror bounces one world's beams
		if Shared.partWorld(mirror) == "Both" then
			warn("[Portals] builder error: mirror " .. mirror:GetFullName() .. " needs a DayOnly or NightOnly tag")
		end
	end
	startCubes()
end

-- The first solid part of `world` on the line, ignoring characters, echoes, portals and the
-- other world's parts (as if they were not there). Cubes count, carried ones too (shots and beams).
local function castInWorld(origin: Vector3, line: Vector3, world: string): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.CollisionGroup = "Rays"
	local skip: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	for _, name in { "Echoes", "Lasers" } do
		local found = workspace:FindFirstChild(name)
		if found then
			table.insert(skip, found)
		end
	end
	params.FilterDescendantsInstances = skip
	for _ = 1, 20 do
		local result = workspace:Raycast(origin, line, params)
		if not result or (result.Instance.CanCollide and Shared.visibleIn(result.Instance, world)) then
			return result
		end
		params:AddToFilter(result.Instance)
	end
	return nil
end

-- The face of a block part that `normal` points out of: its centre (LookVector = normal,
-- UpVector = the part axis nearest world up) and its (width, height).
local function faceOf(part: BasePart, normal: Vector3): (CFrame, Vector2)
	local cf, half = part.CFrame, part.Size / 2
	local axes = { { cf.RightVector, half.X }, { cf.UpVector, half.Y }, { -cf.LookVector, half.Z } }
	table.sort(axes, function(a, b)
		return math.abs(a[1]:Dot(normal)) > math.abs(b[1]:Dot(normal))
	end)
	local n, depth = axes[1][1], axes[1][2]
	if n:Dot(normal) < 0 then
		n = -n
	end
	-- Of the two axes in the face, the one nearer world up is the face's up.
	local upRow, sideRow = axes[2], axes[3]
	if math.abs(sideRow[1].Y) > math.abs(upRow[1].Y) then
		upRow, sideRow = sideRow, upRow
	end
	local up = if upRow[1].Y < 0 then -upRow[1] else upRow[1]
	local centre = cf.Position + n * depth
	return CFrame.lookAt(centre, centre + n, up), Vector2.new(sideRow[2] * 2, upRow[2] * 2)
end

local function makePortal(player: Player, world: string, spot: CFrame): BasePart
	local portal = Instance.new("Part")
	portal.Name = "Portal_" .. world
	portal.Anchored = true
	portal.CanCollide = false
	portal.CanTouch = false
	portal.CanQuery = false
	portal.CastShadow = false
	portal.Material = Enum.Material.Neon
	portal.Color = C.PortalColor[world]
	portal.Transparency = 0.25
	portal.Size = Vector3.new(C.PortalSize.X, C.PortalSize.Y, 0.2)
	portal.CFrame = spot * CFrame.new(0, 0, -0.15) -- just out of the wall, no flicker
	portal:SetAttribute("OwnerUserId", player.UserId)
	portal:SetAttribute("World", world)
	CollectionService:AddTag(portal, if world == "Day" then "DayOnly" else "NightOnly")
	CollectionService:AddTag(portal, "Portal")
	portal.Parent = folder
	return portal
end

-- Shoot from the head toward `aim`. Places or moves this player's portal of their world.
-- Returns true, or false and "Wall" (not a lens wall), "Room" (face too small) or nil
-- (no character, or shooting too fast: nothing to show).
function Portals.shoot(player: Player, aim: Vector3): (boolean, string?)
	local now = os.clock()
	if now - (lastShot[player] or -math.huge) < C.PortalCooldown then
		return false, nil
	end
	lastShot[player] = now
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not head then
		return false, nil
	end
	local world = player:GetAttribute("World") or "Day"
	local line = aim - head.Position
	if line.Magnitude < 0.01 then
		return false, "Wall"
	end
	local result = castInWorld(head.Position, line.Unit * C.PortalRange, world)
	local part = result and result.Instance
	if not result or not part or not CollectionService:HasTag(part, "PortalWall") or math.abs(result.Normal.Y) > MAX_TILT then
		return false, "Wall"
	end
	local face, faceSize = faceOf(part, result.Normal)
	local spot = Shared.portalSpot(face, faceSize, result.Position)
	if not spot then
		return false, "Room"
	end
	owned[player] = owned[player] or {}
	local old = owned[player][world]
	if old then
		old:Destroy()
	end
	owned[player][world] = makePortal(player, world, spot)
	print(string.format("[Portal] %s placed a %s portal on %s", player.Name, world, part:GetFullName()))
	return true
end

-- Is this point in the 3 studs in front of the portal, within its width and height?
local function inFront(portal: BasePart, pos: Vector3): boolean
	local p = portal.CFrame:PointToObjectSpace(pos)
	return p.Z <= 0.5 and p.Z > -FRONT and math.abs(p.X) <= C.PortalSize.X / 2 and math.abs(p.Y) <= C.PortalSize.Y / 2
end

-- One player in front of one of their world's portals: go through, or be refused.
local function travel(player: Player, root: BasePart, portal: BasePart, world: string)
	local now = os.clock()
	if now - (lastTry[player] or -math.huge) < C.PortalCooldown then
		return
	end
	lastTry[player] = now
	local owner = Players:GetPlayerByUserId(portal:GetAttribute("OwnerUserId"))
	local target = Shared.other(world)
	local pair = owner and owned[owner] and owned[owner][target]
	if not pair then
		api.deny(player, "NoPair")
		return
	elseif player:GetAttribute("HoldingLantern") then
		api.deny(player, "Lantern")
		return
	end
	local mode = player:GetAttribute("SwitchMode") or "Normal"
	if mode ~= "Normal" and mode ~= "AutoFlip" then -- AutoFlip since Q19 (the tower's lens walls)
		api.deny(player, "NoPortals")
		return
	end
	-- Same spot across the portal and height in it, EXIT_OUT studs out of the pair's front.
	local pos, _ = Shared.throughPortal(portal.CFrame, pair.CFrame, root.Position, Vector3.zero)
	local local_ = pair.CFrame:PointToObjectSpace(pos)
	local out = pair.CFrame * Vector3.new(local_.X, local_.Y, -EXIT_OUT)
	local look = pair.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local facing = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local arrive = CFrame.lookAt(out, out + facing)
	if Shared.wouldBlock(arrive, target) then
		api.deny(player, "PortalBlocked")
		return
	end
	local _, speed = Shared.throughPortal(portal.CFrame, pair.CFrame, Vector3.zero, root.AssemblyLinearVelocity)
	local along = speed:Dot(look)
	if along < C.PortalExitSpeed then
		speed += look * (C.PortalExitSpeed - along)
	end
	player.Character:PivotTo(arrive)
	api.setWorld(player, target) -- also removes an echo of that world (2.5); no echo is made
	if mode == "AutoFlip" then
		-- Q19: the clock leaves you in the portal's world until its next flip (GameServer tickAutoFlip).
		player:SetAttribute("FlipHeld", math.floor(workspace:GetServerTimeNow() / C.FlipInterval))
	end
	api.exitSpeed(player, speed)
	print(string.format("[Portal] %s -> %s through %s's pair", player.Name, target, owner.Name))
end

-- PortalHz times a second (GameServer's Heartbeat).
function Portals.tick()
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local world = player:GetAttribute("World") or "Day"
		if root then
			for _, mine in owned do
				local portal = mine[world]
				if portal and inFront(portal, root.Position) then
					travel(player, root, portal, world)
					break
				end
			end
		end
	end
end

----------------------------------------------------------------------------------------
-- Cubes (M17, PLAN.md 2.14)
----------------------------------------------------------------------------------------

type Cube = { part: BasePart, home: CFrame, homeWorld: string, holder: Player?, weld: WeldConstraint?, passed: number }
local cubes: { [BasePart]: Cube } = {}
local held: { [Player]: Cube } = {}
local level: Instance? = nil -- the level being played (Portals.setLevel)
local killY = -math.huge

-- Put a cube in a world: its tag and, unless it is carried, its collision group, so a loose
-- cube never lands on the other world's parts (the server sees every part as solid).
-- The old tag goes first: WorldClient puts a part back as built when its tag goes.
-- ponytail: characters are one group, so a player of the other world can still bump a cube on
-- the server. Per-world character groups if that shows up in play.
local function setCubeWorld(cube: Cube, world: string)
	local part = cube.part
	if Shared.partWorld(part) ~= world then
		CollectionService:RemoveTag(part, if world == "Day" then "NightOnly" else "DayOnly")
		CollectionService:AddTag(part, if world == "Day" then "DayOnly" else "NightOnly")
	end
	if not cube.holder then
		part.CollisionGroup = world .. "Cubes"
	end
end

local function rootOf(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- From where it lies into the player's hands, CubeHoldDistance in front of them. A carried
-- cube is in the HeldCube group, which touches nothing, and weighs nothing.
local function takeCube(player: Player, cube: Cube): boolean
	local root = rootOf(player)
	if not root or held[player] or cube.holder or player:GetAttribute("HoldingLantern") then
		return false
	end
	if not Shared.visibleIn(cube.part, player:GetAttribute("World") or "Day") then
		return false
	end
	if (root.Position - cube.part.Position).Magnitude > C.PromptRange + 5 then
		return false
	end
	local part = cube.part
	cube.holder = player
	held[player] = cube
	part.CollisionGroup = "HeldCube"
	part.Massless = true
	part.CFrame = root.CFrame * CFrame.new(0, 0, -C.CubeHoldDistance)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	cube.weld = weld
	player:SetAttribute("HoldingCube", true)
	print(string.format("[Cube] %s took %s", player.Name, part.Name))
	return true
end

-- Let go where it is (in front of the holder). Also for a hazard, Reset, death or leaving.
function Portals.dropCube(player: Player)
	local cube = held[player]
	if not cube then
		return
	end
	held[player] = nil
	cube.holder = nil
	if cube.weld then
		cube.weld:Destroy()
		cube.weld = nil
	end
	player:SetAttribute("HoldingCube", false)
	local part = cube.part
	part.Massless = false
	part.CollisionGroup = Shared.partWorld(part) .. "Cubes"
	part.AssemblyLinearVelocity = Vector3.zero
	part:SetNetworkOwner(nil)
end

local function sendHome(cube: Cube)
	if cube.holder then
		Portals.dropCube(cube.holder)
	end
	setCubeWorld(cube, cube.homeWorld)
	cube.part.AssemblyLinearVelocity = Vector3.zero
	cube.part.AssemblyAngularVelocity = Vector3.zero
	cube.part.CFrame = cube.home
end

-- The level being played: its folder and KillY (GameServer's goToLevel).
function Portals.setLevel(folder: Instance, y: number)
	level, killY = folder, y
end

-- Every cube of a level back where and in which world it was built (resetLevel).
function Portals.resetCubes(folder: Instance)
	for _, cube in cubes do
		if cube.part:IsDescendantOf(folder) then
			sendHome(cube)
		end
	end
end

-- The cubes of the level being played, carried or not (they press plates, 2.14).
function Portals.cubesInLevel(): { BasePart }
	local list = {}
	for part in cubes do
		if level and part:IsDescendantOf(level) then
			table.insert(list, part)
		end
	end
	return list
end

-- PortalHz times a second: a carried cube follows its holder's world; a loose cube goes
-- through a portal of its world, or home below KillY.
function Portals.tickCubes()
	local now = os.clock()
	for part, cube in cubes do
		if cube.holder then
			local world = cube.holder:GetAttribute("World") or "Day"
			if Shared.partWorld(part) ~= world then
				setCubeWorld(cube, world)
			end
		elseif level and part:IsDescendantOf(level) then
			if part.Position.Y < killY then
				sendHome(cube)
				continue
			end
			local world = Shared.partWorld(part)
			for _, mine in owned do
				local portal, pair = mine[world], mine[Shared.other(world)]
				if portal and pair and now - cube.passed >= C.PortalCooldown and inFront(portal, part.Position) then
					local pos, speed = Shared.throughPortal(portal.CFrame, pair.CFrame, part.Position, part.AssemblyLinearVelocity)
					local p = pair.CFrame:PointToObjectSpace(pos)
					local look = pair.CFrame.LookVector
					local along = speed:Dot(look)
					if along < C.PortalExitSpeed then
						speed += look * (C.PortalExitSpeed - along)
					end
					cube.passed = now
					setCubeWorld(cube, Shared.other(world))
					part.CFrame = CFrame.new((pair.CFrame * CFrame.new(p.X, p.Y, -EXIT_OUT)).Position) * part.CFrame.Rotation
					part.AssemblyLinearVelocity = speed
					print(string.format("[Cube] %s went through a portal into %s", part.Name, Shared.other(world)))
					break
				end
			end
		end
	end
end

----------------------------------------------------------------------------------------
-- Lasers (M17, PLAN.md 2.14)
----------------------------------------------------------------------------------------

local lasers = workspace:FindFirstChild("Lasers")
if not lasers then
	lasers = Instance.new("Folder")
	lasers.Name = "Lasers"
	lasers.Parent = workspace
end
local LASER_COLOR = { Day = Color3.fromHex("E07A2E"), Night = Color3.fromHex("6C4AB6") } -- Ember, Violet: never gold (gold Neon is a hazard)
local beamParts: { [BasePart]: { key: string, parts: { BasePart } } } = {} -- emitter -> drawn beam

-- The nearest portal of `world` (with a pair) whose front the line enters within `limit`.
local function portalOnLine(origin: Vector3, dir: Vector3, limit: number, world: string): (BasePart?, BasePart?, number)
	local best, found, foundPair = limit, nil, nil
	for _, mine in owned do
		local portal, pair = mine[world], mine[Shared.other(world)]
		if portal and pair then
			local normal = portal.CFrame.LookVector
			local facing = dir:Dot(normal)
			if facing < -1e-3 then
				local t = (portal.Position - origin):Dot(normal) / facing
				local p = portal.CFrame:PointToObjectSpace(origin + dir * t)
				if t > 0 and t < best and math.abs(p.X) <= C.PortalSize.X / 2 and math.abs(p.Y) <= C.PortalSize.Y / 2 then
					best, found, foundPair = t, portal, pair
				end
			end
		end
	end
	return found, foundPair, best
end

-- The path of one emitter's beam: segments { from, to, world }, and the part it ends on.
-- M54: the front face of a Mirror of the beam's world bounces it (castInWorld already skips
-- the other world's mirrors); its back or edge stops it. At most LaserMaxPortals of each.
local function trace(emitter: BasePart): ({ { any } }, BasePart?)
	local world = Shared.partWorld(emitter)
	local dir = emitter.CFrame.LookVector
	local origin = emitter.Position + dir * (emitter.Size.Z / 2 + 0.05)
	local left = C.LaserRange
	local segments = {}
	local portals, mirrors = 0, 0
	while true do
		local result = castInWorld(origin, dir * left, world)
		local dist = if result then (result.Position - origin).Magnitude else left
		local portal, pair, t = portalOnLine(origin, dir, dist, world)
		local mirror = result and result.Instance
		if portal and pair and portals < C.LaserMaxPortals then
			portals += 1
			table.insert(segments, { origin, origin + dir * t, world })
			left -= t
			local pos, newDir = Shared.throughPortal(portal.CFrame, pair.CFrame, origin + dir * t, dir)
			dir = newDir.Unit
			origin = pos + dir * 0.05
			world = Shared.other(world)
		elseif
			result
			and mirror
			and mirrors < C.LaserMaxPortals
			and CollectionService:HasTag(mirror, "Mirror")
			and result.Normal:Dot((mirror :: BasePart).CFrame.LookVector) > 0.99
		then
			mirrors += 1
			table.insert(segments, { origin, result.Position, world })
			left -= dist
			dir = Shared.reflect(dir, (mirror :: BasePart).CFrame.LookVector)
			origin = result.Position + dir * 0.05
		else
			table.insert(segments, { origin, origin + dir * dist, world })
			return segments, result and result.Instance
		end
	end
end

-- Thin Neon parts in Workspace.Lasers, tagged with their world. Redrawn only when the path changes.
local function draw(emitter: BasePart, segments: { { any } })
	local keyParts = {}
	for _, seg in segments do
		local a, b = seg[1], seg[2]
		table.insert(keyParts, string.format("%.1f,%.1f,%.1f>%.1f,%.1f,%.1f%s", a.X, a.Y, a.Z, b.X, b.Y, b.Z, seg[3]))
	end
	local key = table.concat(keyParts, "|")
	local old = beamParts[emitter]
	if old and old.key == key then
		return
	end
	if old then
		for _, part in old.parts do
			part:Destroy()
		end
	end
	local parts = {}
	for _, seg in segments do
		local a, b, world = seg[1], seg[2], seg[3]
		local length = (b - a).Magnitude
		if length > 0.05 then
			local part = Instance.new("Part")
			part.Name = "Beam_" .. world
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Material = Enum.Material.Neon
			part.Color = LASER_COLOR[world]
			part.Size = Vector3.new(0.3, 0.3, length)
			part.CFrame = CFrame.lookAt((a + b) / 2, b)
			CollectionService:AddTag(part, if world == "Day" then "DayOnly" else "NightOnly")
			part.Parent = lasers
			table.insert(parts, part)
		end
	end
	beamParts[emitter] = { key = key, parts = parts }
end

-- LaserHz times a second: trace every emitter of the level being played, draw the beams,
-- and set Lit on its receivers (GameServer reads Lit like a pressed plate).
function Portals.tickLasers()
	local lit: { [Instance]: boolean } = {}
	for _, emitter in CollectionService:GetTagged("LaserEmitter") do
		if emitter:IsA("BasePart") and level and emitter:IsDescendantOf(level) then
			local segments, hit = trace(emitter)
			draw(emitter, segments)
			if hit and CollectionService:HasTag(hit, "LaserReceiver") then
				lit[hit] = true
			end
		elseif beamParts[emitter] then -- an emitter of a level no longer played
			for _, part in beamParts[emitter].parts do
				part:Destroy()
			end
			beamParts[emitter] = nil
		end
	end
	for _, receiver in CollectionService:GetTagged("LaserReceiver") do
		if level and receiver:IsDescendantOf(level) and receiver:GetAttribute("Lit") ~= (lit[receiver] == true) then
			receiver:SetAttribute("Lit", lit[receiver] == true)
		end
	end
end

-- Every cube in the levels: remember its home, make it loose and server-owned, give it a prompt.
startCubes = function()
	for _, part in CollectionService:GetTagged("Cube") do
		if not part:IsA("BasePart") or not part:IsDescendantOf(workspace.Levels) then
			continue
		end
		local world = Shared.partWorld(part)
		if world == "Both" then
			warn("[Portals] builder error: cube " .. part:GetFullName() .. " needs a DayOnly or NightOnly tag")
			continue
		end
		local cube: Cube = { part = part, home = part.CFrame, homeWorld = world, holder = nil, weld = nil, passed = -math.huge }
		cubes[part] = cube
		part.Anchored = false
		setCubeWorld(cube, world)
		part:SetNetworkOwner(nil)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = "Cube"
		prompt.ActionText = "Carry"
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = C.PromptRange
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
		prompt.Triggered:Connect(function(player)
			if cube.holder == player then
				Portals.dropCube(player)
			else
				takeCube(player, cube)
			end
		end)
	end
	for _, tag in { "LaserEmitter", "LaserReceiver" } do
		for _, part in CollectionService:GetTagged(tag) do
			if part:IsDescendantOf(workspace.Levels) and Shared.partWorld(part) == "Both" then
				warn("[Portals] builder error: " .. tag .. " " .. part:GetFullName() .. " needs a DayOnly or NightOnly tag")
			end
		end
	end
end

-- Remove one player's portals, or everyone's (nil): level change, resetLevel, leaving.
-- A player who leaves drops their cube; a level change drops every cube.
function Portals.clear(player: Player?)
	for who in held do
		if player == nil or who == player then
			Portals.dropCube(who)
		end
	end
	for who, mine in owned do
		if player == nil or who == player then
			for _, portal in mine do
				portal:Destroy()
			end
			owned[who] = nil
		end
	end
	if player then
		lastShot[player] = nil
		lastTry[player] = nil
	end
end

-- faceOf on a 10 x 12 x 2 wall at the origin: the +Z face is 10 wide and 12 tall, up is up.
do
	local wall = Instance.new("Part")
	wall.Size = Vector3.new(10, 12, 2)
	local face, size = faceOf(wall, Vector3.new(0, 0, 1))
	assert((face.Position - Vector3.new(0, 0, 1)).Magnitude < 1e-4, "faceOf centre")
	assert((face.LookVector - Vector3.new(0, 0, 1)).Magnitude < 1e-4, "faceOf normal")
	assert((face.UpVector - Vector3.new(0, 1, 0)).Magnitude < 1e-4, "faceOf up")
	assert(size == Vector2.new(10, 12), "faceOf size")
	face, size = faceOf(wall, Vector3.new(-1, 0, 0))
	assert(size == Vector2.new(2, 12) and (face.Position - Vector3.new(-5, 0, 0)).Magnitude < 1e-4, "faceOf side face")
	wall:Destroy()
end

return Portals
