-- Portals (ModuleScript) -> ServerScriptService.Portals
-- Milestone M16: the Portal Lens. Shooting portals onto lens walls and player travel
-- through a pair (PLAN.md 2.14). Required and started by GameServer, which hands in the
-- functions it owns (setWorld and the refusal message), so the World attribute still has
-- only one writer.
-- Contract: PLAN.md 2.14 and M16 (shoot, tick, clear).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"))
local C = Shared.C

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

function Portals.start(given: Api)
	api = given
end

-- The first solid part of `world` on the line, ignoring characters, echoes, portals and the
-- other world's parts (as if they were not there).
local function castInWorld(origin: Vector3, line: Vector3, world: string): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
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
	elseif (player:GetAttribute("SwitchMode") or "Normal") ~= "Normal" then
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

-- Remove one player's portals, or everyone's (nil): level change, resetLevel, leaving.
function Portals.clear(player: Player?)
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
