-- M32Check (PLAN.md M32): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). Mythic gun models and signature shots. Prints one PASS or FAIL line
-- per check, then "done". About 15 seconds. M33: run InstallSkinMeshes first. Uses the Studio-only TestGoToLevel and TestCrate hooks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local camera = workspace.CurrentCamera

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M32Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(test, seconds)
	local t = os.clock()
	while not test() and os.clock() - t < seconds do
		task.wait(0.1)
	end
	return test()
end
local function same(a: Color3, b: Color3)
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
end
local function lens()
	return player.Backpack:FindFirstChild("Portal Gun") or (player.Character and player.Character:FindFirstChild("Portal Gun"))
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "skinPoint, skinPose, firedShot, every Mythic has a model and a signature")

-- A Wardrobe-style copy: Crown, then a plain colour.
local copy = ReplicatedStorage.GunPreview:Clone()
local muzzle = Shared.dressGun(copy, "GunCrown")
local model = copy:FindFirstChild("SkinModel")
local meshes = ReplicatedStorage:FindFirstChild("SkinMeshes")
local rows = if meshes and meshes:FindFirstChild("GunCrown") then 7 else #Shared.SkinModels.GunCrown.parts -- M33: 7 objects in mythic_props.json
report("a copy dressed Crown builds its model", model ~= nil and #model:GetChildren() == rows and copy.Body.Transparency == 1
	and muzzle ~= nil and (muzzle - Vector3.new(0, 1.1, -2.9875)).Magnitude < 1e-4,
	string.format("%d of %d parts, Body %.2f, muzzle %s", if model then #model:GetChildren() else 0, rows, copy.Body.Transparency, tostring(muzzle)))
local meshParts = 0
for _, part in if model then model:GetChildren() else {} do
	if part:IsA("MeshPart") then
		meshParts += 1
	end
end
report("GunCrown SkinModel is MeshParts", model ~= nil and meshParts == 7 and #model:GetChildren() == 7,
	string.format("%d MeshParts of %d parts (want 7)", meshParts, if model then #model:GetChildren() else 0))
local prism = meshes and meshes:FindFirstChild("GunPrism")
local crystal, floating = prism and prism:FindFirstChild("Crystal"), prism and prism:FindFirstChild("Prism")
report("GunPrism is Ice blue", crystal ~= nil and floating ~= nil and crystal.Color:ToHex():lower() == "8ed4ff"
	and math.abs(crystal.Transparency - 0.3) < 0.01 and floating.Color:ToHex():lower() == "cdebff",
	string.format("Crystal %s %.2f, Prism %s", if crystal then crystal.Color:ToHex() else "none",
		crystal and crystal.Transparency or -1, if floating then floating.Color:ToHex() else "none"))
Shared.dressGun(copy, "GunJade")
report("a plain colour takes it off again", copy:FindFirstChild("SkinModel") == nil and copy.Body.Transparency == copy.Body:GetAttribute("BaseTransparency"),
	string.format("SkinModel %s, Body %.2f", tostring(copy:FindFirstChild("SkinModel")), copy.Body.Transparency))
copy:Destroy()

-- The real tool, worn.
remotes.TestGoToLevel:FireServer(5)
waitFor(lens, 8)
task.wait(1)
remotes.TestCrate:InvokeServer(0.9999) -- GunCrown
remotes.Equip:FireServer("Gun", "GunCrown")
local welded = waitFor(function()
	local tool = lens()
	local skin = tool and tool:FindFirstChild("SkinModel")
	if player:GetAttribute("EqGun") ~= "GunCrown" or not skin or #skin:GetChildren() ~= rows then
		return false
	end
	for _, part in skin:GetChildren() do
		local weld = part:FindFirstChild("SkinWeld")
		if not (weld and weld.Part0 == tool.Handle and weld.Part1 == part) then
			return false
		end
	end
	return true
end, 4)
report("the worn Portal Gun is the Crown, welded to the Handle", welded, string.format("EqGun %s, SkinModel %s", tostring(player:GetAttribute("EqGun")),
	tostring(lens() and lens():FindFirstChild("SkinModel"))))

local tool = lens()
player.Character.Humanoid:EquipTool(tool)
local view = nil
waitFor(function()
	view = camera:FindFirstChild("LensView")
	return view ~= nil and view:FindFirstChild("SkinModel") ~= nil
end, 3)
local function poses(gun)
	local out = {}
	for _, part in gun.SkinModel:GetChildren() do
		if part:HasTag("SkinAnim") then
			out[part] = gun.Handle.CFrame:ToObjectSpace(part.CFrame).Position
		end
	end
	return out
end
local moved = 0
if view and view:FindFirstChild("SkinModel") then
	local before = poses(view)
	task.wait(0.3)
	for part, at in poses(view) do
		moved = math.max(moved, (at - before[part]).Magnitude)
	end
end
report("the first-person Crown floats and turns", moved >= 0.01, string.format("LensView %s, moved %.3f studs in 0.3 s", tostring(view), moved))

local royal = Shared.Signature.SigRoyalDecree
local fired = nil
local watch = camera.ChildAdded:Connect(function(child)
	if child.Name == "Bolt" and not fired then
		fired = child
	end
end)
task.wait(0.6) -- past the portal cooldown
tool:Activate()
waitFor(function()
	return fired ~= nil
end, 1)
watch:Disconnect()
report("the Crown fires Royal Decree", fired ~= nil and same(fired.Color, royal.core), "bolt " .. (if fired then tostring(fired.Color) else "none"))

-- Each signature, fired 60 studs ahead.
local function shoot(id)
	local bolt, lines, landedAt = nil, 0, nil
	local watcher = camera.ChildAdded:Connect(function(child)
		if child.Name == "Bolt" and not bolt then
			bolt = child
		elseif child.Name == "BoltLine" then
			lines += 1
		end
	end)
	local from = camera.CFrame.Position + camera.CFrame.LookVector * 3
	Shared.drawBolt(from, from + camera.CFrame.LookVector * 60, Color3.new(1, 1, 1), id, function()
		landedAt = os.clock()
	end)
	task.wait() -- ChildAdded is deferred; the bolt flies 60 studs in 0.15 s
	local bits = 0
	if bolt then
		for _, child in bolt:GetChildren() do
			bits += if child.Name == "BoltBit" then 1 else 0
		end
	end
	waitFor(function()
		return landedAt ~= nil
	end, 2)
	task.wait(0.1)
	watcher:Disconnect()
	return bolt, bits, lines
end
for id, shot in Shared.Signature do
	local bolt, bits, lines = shoot(id)
	local extra, detail = true, ""
	if id == "SigStarfall" then
		extra, detail = bits == 4, string.format(", %d BoltBit", bits)
	elseif id == "SigRefraction" then
		extra, detail = lines >= 6, string.format(", %d BoltLine", lines)
	elseif id == "SigRoyalDecree" then
		extra, detail = camera:FindFirstChild("BoltCrown") ~= nil, ", BoltCrown " .. tostring(camera:FindFirstChild("BoltCrown"))
	elseif id == "SigEventHorizon" then
		extra, detail = camera:FindFirstChild("BoltFlare") ~= nil, ", BoltFlare " .. tostring(camera:FindFirstChild("BoltFlare"))
	end
	report(shot.name .. " draws", bolt ~= nil and same(bolt.Color, shot.core) and extra, "core " .. (if bolt then tostring(bolt.Color) else "none") .. detail)
	task.wait(0.6)
end

print(string.format("[M32Check] done: %d failed", failed))
