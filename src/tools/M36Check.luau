-- M36Check (PLAN.md M36): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). Lens walls, portals and the Dawn Gate. Prints one PASS or FAIL line
-- per check, then "done". About 12 seconds. Uses the Studio-only TestGoToLevel, TestSwitch and
-- TestGateClear hooks. Run BuildLevels (edit mode) first.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local camera = workspace.CurrentCamera
local levels = workspace.Levels
local hex = Color3.fromHex
local GLASS = { Day = hex("2A1C0A"), Night = hex("06202C") }
local TRIM = { Day = hex("C99A3E"), Night = hex("A7B4C0") }

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M36Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(test, seconds)
	local t = os.clock()
	while not test() and os.clock() - t < seconds do
		task.wait(0.05)
	end
	return test()
end
local function same(a: Color3, b: Color3)
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
end
local function lens()
	return player.Backpack:FindFirstChild("Portal Gun") or (player.Character and player.Character:FindFirstChild("Portal Gun"))
end

-- 1. Every lens wall is dressed.
local walls, bad = 0, {}
for _, wall in CollectionService:GetTagged("PortalWall") do
	if wall:IsDescendantOf(levels) then
		walls += 1
		local g = wall:FindFirstChild("LensGui")
		local ok = g ~= nil and g.ClipsDescendants
		for _, name in { "Ring1", "Ring2", "Ring3", "Ring4", "Sun", "Moon", "Sweep" } do
			ok = ok and g:FindFirstChild(name) ~= nil
		end
		if string.sub(wall.Name, 1, 6) == "Panel_" then
			local n = string.sub(wall.Name, 7)
			local slab = wall.Parent:FindFirstChild("Mono_" .. n)
			local stele = wall:FindFirstChild("SteleGui")
			ok = ok and slab ~= nil and stele ~= nil and stele.Adornee == slab
			for _, sibling in { "Frame_" .. n .. "_T", "Frame_" .. n .. "_L", "Frame_" .. n .. "_R", "Cornice_" .. n, "Gable_" .. n .. "_L", "Gable_" .. n .. "_R" } do
				local p = wall.Parent:FindFirstChild(sibling)
				ok = ok and p ~= nil and Shared.partWorld(p) == Shared.partWorld(wall)
			end
		elseif wall:IsDescendantOf(levels.Level7) then
			ok = ok and wall:FindFirstChild("LensGuiBack") ~= nil
		end
		if not ok then
			table.insert(bad, wall:GetFullName())
		end
	end
end
report("every lens wall is dressed", walls >= 20 and #bad == 0, string.format("%d walls; bad: %s", walls, table.concat(bad, ", ")))

-- 2. Day and Night colours, on Level 5's hub wall.
remotes.TestGoToLevel:FireServer(5)
waitFor(lens, 8)
task.wait(1.5)
local five = levels.Level5
local panel, frame = five.Panel_Hub_Near, five.Frame_Hub_Near_T
local function looks(w)
	local g = panel.LensGui
	return same(panel.Color, GLASS[w]) and same(frame.Color, TRIM[w]) and g.Sun.Visible == (w == "Day") and g.Moon.Visible == (w == "Night")
end
local function seen()
	return string.format("panel %s, frame %s, sun %s", panel.Color:ToHex(), frame.Color:ToHex(), tostring(panel.LensGui.Sun.Visible))
end
report("by Day a lens wall is brass and amber with a sun", looks("Day"), seen())
local function switchTo(w)
	for _ = 1, 3 do
		if looks(w) then
			return true
		end
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		if waitFor(function()
			return looks(w)
		end, 1.5) then
			return true
		end
	end
	return looks(w)
end
report("at Night it is pewter and blue-black with a moon", switchTo("Night"), seen())
task.wait(0.6)
switchTo("Day")

-- 3. The crosshair lights the wall it is on, while the gun is held.
local tool = lens()
local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
humanoid:EquipTool(tool)
waitFor(function()
	return tool.Parent == player.Character
end, 2)
local face = (panel.CFrame * CFrame.new(0, 0, -1)).Position
camera.CameraType = Enum.CameraType.Scriptable
camera.CFrame = CFrame.lookAt(face + panel.CFrame.LookVector * 20, face)
local on = waitFor(function()
	return panel.LensGui.Brightness == 2.5
end, 0.5)
camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + Vector3.new(0, 1, 0.01))
local off = waitFor(function()
	return panel.LensGui.Brightness == 1
end, 0.5)
camera.CameraType = Enum.CameraType.Custom
report("the aim lights the lens wall, and lets go of it", on and off, string.format("on %s, off %s", tostring(on), tostring(off)))

-- 4. A portal on that wall.
remotes.ShootPortal:FireServer(face)
local portal = waitFor(function()
	for _, p in CollectionService:GetTagged("Portal") do
		if p:GetAttribute("OwnerUserId") == player.UserId and p:FindFirstChild("PortalGui") then
			return p
		end
	end
	return nil
end, 3)
local g = portal and portal.PortalGui
local root = g and g:FindFirstChild("Root")
local view = root and root:FindFirstChild("View")
-- every sky row lies inside the lens at both its top and its bottom edge
local function half(y)
	return math.max(0, math.sqrt(math.max(0, 406.25 ^ 2 - (y - 350) ^ 2)) - 206.25)
end
local rows, outside = 0, 0
for _, row in view and view:GetChildren() or {} do
	if row.Name == "Sky" then
		rows += 1
		local x0, y0 = row.Position.X.Offset, row.Position.Y.Offset
		local reach = math.max(math.abs(x0 - 200), math.abs(x0 + row.Size.X.Offset - 200))
		outside += if reach > math.min(half(y0), half(y0 + row.Size.Y.Offset)) + 0.01 then 1 else 0
	end
end
report(
	"a portal is a lens-shaped opening onto the other world",
	g and g.ClipsDescendants and view and view.Size == UDim2.fromOffset(400, 700) and view:GetAttribute("Shows") == "Night" and rows >= 170 and outside == 0
		and portal:FindFirstChild("PortalLight") ~= nil and portal:FindFirstChild("Motes") ~= nil and portal.LocalTransparencyModifier == 1,
	string.format("%s, shows %s, %d rows, %d outside", tostring(portal), tostring(view and view:GetAttribute("Shows")), rows, outside)
)
task.wait(0.5)
report("it opens to full size", root and root.Open.Scale == 1, root and root.Open.Scale)

-- 5. Every exit has a Dawn Gate, and the exit itself is unchanged.
local gates, gateBad = 0, {}
for n = 1, 7 do
	local folder = levels:FindFirstChild("Level" .. n)
	for _, exit in folder and folder:GetChildren() or {} do
		if CollectionService:HasTag(exit, "Exit") then
			gates += 1
			local gate = folder:FindFirstChild("DawnGate")
			local parts = 0
			for _, d in gate and gate:GetDescendants() or {} do
				parts += if d:IsA("BasePart") then 1 else 0
			end
			local key = gate and gate:FindFirstChild("Gate_Keystone")
			local beam = gate and gate.Gate_Dais:FindFirstChild("SkyBeam")
			local ok = parts == 15 and key and key:FindFirstChild("KeyGui") and beam and beam:IsA("Beam")
				and math.abs((beam.Attachment1.WorldPosition - beam.Attachment0.WorldPosition).Magnitude - 300) < 0.01
				and exit.Size == Vector3.new(2, 8, 8) and not exit.CanCollide
			if not ok then
				table.insert(gateBad, folder.Name .. " (" .. parts .. " parts)")
			end
		end
	end
end
report("every exit stands in a Dawn Gate", gates == 7 and #gateBad == 0, string.format("%d exits; bad: %s", gates, table.concat(gateBad, ", ")))

-- 6. The island part budget (M24).
for _, name in { "Level5", "Level6" } do
	local count = 0
	for _, d in levels[name]:GetDescendants() do
		count += if d:IsA("BasePart") then 1 else 0
	end
	report(name .. " stays within 1500 parts", count <= 1500, count)
end

-- 7. The clear.
local beam5 = five.DawnGate.Gate_Dais.SkyBeam
player:SetAttribute("TestGateClear", nil)
player:SetAttribute("TestGateClear", 5)
local ring = waitFor(function()
	return camera:FindFirstChild("GateRing") ~= nil
end, 0.3)
local wide = waitFor(function()
	return beam5.Width0 > 2.5
end, 0.4)
report("the clear rings the ground and widens the beam", ring and wide, string.format("ring %s, beam %.2f", tostring(ring), beam5.Width0))

print(string.format("[M36Check] done: %d failed", failed))
