-- M20Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M20 checks from PLAN.md (a
-- real cube and a real Lens): the Lens model, the cube look, the Lens core colour per world,
-- and the uploaded texture sets (SKIP while their ids in SetupPlace are 0). About 8 seconds,
-- solo. Needs SetupPlace, BuildM1Course and BuildLevels run first.

local CollectionService = game:GetService("CollectionService")
local MaterialService = game:GetService("MaterialService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M20Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function world()
	return player:GetAttribute("World") or "Day"
end
local function goTo(w: string)
	if world() ~= w then
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		task.wait(1.2)
	end
end

-- 1. The Lens: at least 6 parts, all joined to the Handle, massless, not colliding.
ReplicatedStorage.Remotes.TestGoToLevel:FireServer(0)
task.wait(2)
local lens = player.Backpack:WaitForChild("Portal Gun", 5) or player.Character:FindFirstChild("Portal Gun")
if not lens then
	report("Lens model", false, "no Lens in the Backpack on the test course")
else
	player.Character.Humanoid:EquipTool(lens)
	task.wait(0.5)
	local handle = lens:FindFirstChild("Handle")
	local parts, bad = 0, {}
	for _, p in lens:GetDescendants() do
		if p:IsA("BasePart") then
			parts += 1
			local joined = p == handle
			for _, w in p:GetDescendants() do
				if w:IsA("WeldConstraint") and (w.Part0 == handle or w.Part1 == handle) then
					joined = true
				end
			end
			if not joined or not p.Massless or p.CanCollide then
				table.insert(bad, p.Name)
			end
		end
	end
	report("Lens model", handle ~= nil and parts >= 6 and #bad == 0, string.format("%d parts (wanted at least 6), not joined, not massless or colliding: %s", parts, if #bad == 0 then "none" else table.concat(bad, ", ")))

	-- 3. The core follows your world.
	local core = lens:FindFirstChild("Core")
	goTo("Day")
	local dayOk = core ~= nil and core.Color == Shared.C.PortalColor.Day
	goTo("Night")
	local nightOk = core ~= nil and core.Color == Shared.C.PortalColor.Night
	goTo("Day")
	report("Lens core gold in Day, cyan in Night", dayOk and nightOk, string.format("Day %s, Night %s", tostring(dayOk), tostring(nightOk)))
end

-- 2. Every cube in the levels (and the test course) has the cube look and a glow.
local cubes, plain = 0, {}
for _, cube in CollectionService:GetTagged("Cube") do
	if cube:IsDescendantOf(workspace.Levels) then
		cubes += 1
		if cube.MaterialVariant ~= "DD_Cube" or not cube:FindFirstChildOfClass("PointLight") then
			table.insert(plain, cube:GetFullName())
		end
	end
end
report("cube look", cubes > 0 and #plain == 0, string.format("%d cubes, without DD_Cube or a light: %s", cubes, if #plain == 0 then "none" else table.concat(plain, ", ")))

-- 4. Uploaded texture sets.
for _, name in { "DD_Cube" } do -- DD_Lens went in M22 (the gun becomes a mesh, M23)
	local variant = MaterialService:FindFirstChild(name)
	if not variant then
		print(string.format("[M20Check] SKIP  %s textures  not made yet: the owner uploads assets/textures and fills TEXTURES in SetupPlace", name))
	else
		local missing = {}
		for _, map in { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" } do
			if variant[map] == "" then
				table.insert(missing, map)
			end
		end
		report(name .. " textures", #missing == 0, "missing maps: " .. (if #missing == 0 then "none" else table.concat(missing, ", ")))
	end
end

print(string.format("[M20Check] done: %d failed", failed))
