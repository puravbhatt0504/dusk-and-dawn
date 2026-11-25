-- M37Check (PLAN.md M37): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). The lobby dressing: the lobby itself unchanged, the routes to the pads
-- and boards clear of anything solid, the wall, the lanterns, and the turning disc, guns and
-- wheel. Prints one PASS or FAIL line per check, then "done". About 3 seconds.
local LO = Vector3.new(-400, 0, 0)
local decor = workspace:FindFirstChild("LobbyDecor")
local lobby = workspace:FindFirstChild("Lobby")

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M37Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
if not decor or not lobby then
	report("Workspace.LobbyDecor and Workspace.Lobby", false, "missing: run BuildLevels, then BuildLobbyDecor")
	print(string.format("[M37Check] done: %d failed", failed))
	return
end

-- The budget, and the lobby where BuildLevels puts it.
local parts = 0
for _, p in decor:GetDescendants() do
	if p:IsA("BasePart") then
		parts += 1
	end
end
local where = {
	LobbyFloor = Vector3.new(0, -1, 0),
	LobbySpawn = Vector3.new(0, 0.5, 30),
	SoloPad = Vector3.new(-20, 0.5, -20),
	DuoPad = Vector3.new(20, 0.5, -20),
	SoloSign = Vector3.new(-20, 6, -27),
	DuoSign = Vector3.new(20, 6, -27),
}
local moved = {}
for name, at in where do
	local p = lobby:FindFirstChild(name)
	if not p or (p.Position - (LO + at)).Magnitude > 0.01 then
		table.insert(moved, name)
	end
end
report("at most 900 parts; the lobby where BuildLevels puts it", parts <= 900 and #moved == 0, string.format("%d parts, moved or missing: %s", parts, table.concat(moved, ",")))

-- Nothing solid on the routes (along the paths, the ring at r 9) or over the pads and spawn.
local probe = Instance.new("Part")
probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch, probe.Transparency = true, false, false, false, 1
probe.Parent = workspace
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { decor }
local function solidIn(size: Vector3, at: Vector3): string?
	probe.Size = size
	probe.CFrame = CFrame.new(LO + at)
	for _, hit in workspace:GetPartsInPart(probe, params) do
		if hit.CanCollide then
			return hit:GetFullName()
		end
	end
	return nil
end
local function arc(from: number, to: number)
	local list = {}
	for a = from, to, if to > from then 15 else -15 do
		table.insert(list, Vector3.new(9 * math.cos(math.rad(a)), 0, 2 + 9 * math.sin(math.rad(a))))
	end
	return list
end
local function route(...)
	local list = { Vector3.new(0, 0, 27), Vector3.new(0, 0, 11) }
	for _, piece in { ... } do
		for _, point in piece do
			table.insert(list, point)
		end
	end
	return list
end
local routes = {
	Solo = route(arc(90, 225), { Vector3.new(-7, 0, -5), Vector3.new(-18, 0, -14) }),
	Duo = route(arc(90, -45), { Vector3.new(7, 0, -5), Vector3.new(18, 0, -14) }),
	Boards = route(arc(90, -75), { Vector3.new(2, 0, -8.5), Vector3.new(10, 0, -38), Vector3.new(10, 0, -41) }),
}
local blocked = {}
local samples = 0
for name, points in routes do
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local steps = math.max(1, math.ceil((b - a).Magnitude / 1.5))
		for s = 0, steps do
			samples += 1
			local hit = solidIn(Vector3.new(1.6, 4, 1.6), a:Lerp(b, s / steps) + Vector3.new(0, 2.5, 0))
			if hit then
				table.insert(blocked, name .. ": " .. hit)
				break
			end
		end
	end
end
for name, size in { SoloPad = Vector3.new(12, 8, 12), DuoPad = Vector3.new(16, 8, 12), LobbySpawn = Vector3.new(8, 8, 8) } do
	local hit = solidIn(size, where[name] + Vector3.new(0, 4.5, 0))
	if hit then
		table.insert(blocked, name .. ": " .. hit)
	end
end
probe:Destroy()
report("routes, pads and spawn clear of solid decor", #blocked == 0, if #blocked == 0 then samples .. " route samples" else table.concat(blocked, "; "))

-- The wall and the lanterns.
local walls, lit, lanterns = 0, 0, 0
for _, p in decor:GetDescendants() do
	if p.Name == "EdgeWall" and p:IsA("BasePart") and p.CanCollide and p.Position.Y + p.Size.Y / 2 >= 0.2 + 2.3 then
		walls += 1
	elseif p.Name == "Lantern" and p:IsA("Model") then
		lanterns += 1
		if p:FindFirstChildWhichIsA("PointLight", true) then
			lit += 1
		end
	end
end
report("4 solid walls 2.3 over the floor; 24 lit lanterns", walls == 4 and lanterns == 24 and lit == 24, string.format("walls %d, lanterns %d, lit %d", walls, lanterns, lit))

-- The turning: the fountain disc, the six guns and the wheel.
local function turned(models: { Instance }): ({ number }, number)
	local before = {}
	for i, m in models do
		before[i] = (m :: PVInstance):GetPivot()
	end
	local t0 = workspace:GetServerTimeNow()
	task.wait(0.5)
	local dt = workspace:GetServerTimeNow() - t0
	local angles = {}
	for i, m in models do
		local _, angle = (before[i].Rotation:Inverse() * (m :: PVInstance):GetPivot().Rotation):ToAxisAngle()
		angles[i] = angle
	end
	return angles, dt
end
local disc = decor:FindFirstChild("FountainDisc", true)
local guns, dressed = {}, 0
for _, id in { "GunCrown", "GunStarforged", "GunPrism", "GunVoid", "GunSolarFlare", "GunEclipse" } do
	local gun = decor:FindFirstChild("ArmoryGun_" .. id, true)
	if gun then
		table.insert(guns, gun)
		local model = gun:FindFirstChild("SkinModel")
		if model and model:FindFirstChildWhichIsA("BasePart", true) then
			dressed += 1
		end
	end
end
if disc and #guns == 6 then
	local list = { disc }
	for _, gun in guns do
		table.insert(list, gun)
	end
	local angles, dt = turned(list)
	local off = {}
	for i, angle in angles do
		local want = (if i == 1 then 0.5 else 0.6) * dt
		if math.abs(angle - want) > 0.08 then
			table.insert(off, string.format("%s %.2f (want %.2f)", list[i].Name, angle, want))
		end
	end
	report("the disc and the six dressed guns turn", dressed == 6 and #off == 0, string.format("dressed %d, off: %s", dressed, table.concat(off, ", ")))
else
	report("the disc and the six dressed guns turn", false, string.format("FountainDisc %s, guns %d", tostring(disc ~= nil), #guns))
end
local screen = decor:FindFirstChild("WheelScreen", true)
local gui = screen and screen:FindFirstChild("LobbyWheel")
local wheel = gui and gui:FindFirstChild("Wheel")
local segments = 0
for _, child in if wheel then wheel:GetChildren() else {} do
	if string.find(child.Name, "^Segment") then
		segments += 1
	end
end
if wheel then
	local r0 = wheel.Rotation
	local t0 = workspace:GetServerTimeNow()
	task.wait(0.5)
	local turnedBy = (r0 - wheel.Rotation) % 360
	local want = 20 * (workspace:GetServerTimeNow() - t0)
	report("the lobby wheel: 8 segments, turning", segments == 8 and math.abs(turnedBy - want) <= 3, string.format("segments %d, turned %.1f (want %.1f)", segments, turnedBy, want))
else
	report("the lobby wheel: 8 segments, turning", false, "no WheelScreen.LobbyWheel.Wheel")
end

print(string.format("[M37Check] done: %d failed", failed))
