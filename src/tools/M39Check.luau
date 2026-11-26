-- M39Check (PLAN.md M39): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). The carried lantern is the Keeper's lantern mesh on Levels 3 and 7: it
-- stands on its first pedestal, lights, goes into the hand and back. Prints one PASS or FAIL line
-- per check, then "done". About 15 seconds. Run InstallLanternMesh first. Uses TestGoToLevel and
-- presses the pedestal prompt by script, as M7Check does.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local remotes = ReplicatedStorage.Remotes
local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local NAMES = { "Brass", "Copper", "Glass", "Flame" } -- lantern_props.json

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M39Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end

-- 1. The installed meshes.
local built = ReplicatedStorage:FindFirstChild("SkinMeshes") and ReplicatedStorage.SkinMeshes:FindFirstChild("Lantern")
local good = built ~= nil and #built:GetChildren() == #NAMES
for _, name in NAMES do
	local part = built and built:FindFirstChild(name)
	good = good and part ~= nil and part:IsA("MeshPart") and typeof(part:GetAttribute("Rest")) == "CFrame"
end
local glass, flame = built and built:FindFirstChild("Glass"), built and built:FindFirstChild("Flame")
local seen = "no SkinMeshes.Lantern"
if built then
	seen = string.format("%d children, Glass %s %.2f, Flame %s", #built:GetChildren(), glass and glass.Material.Name or "none",
		glass and glass.Transparency or -1, flame and flame.Material.Name or "none")
end
report("SkinMeshes.Lantern is 4 MeshParts", good and glass.Material == Enum.Material.Glass and math.abs(glass.Transparency - 0.35) < 0.01
	and flame.Material == Enum.Material.Neon, seen)

-- 2. Shared.dressLantern on scratch lanterns: 4, then 0 once dressed; with no mesh, 0 and the Body shows.
local function scratch()
	local model = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name, body.Size, body.Anchored, body.CFrame = "Body", Vector3.new(2, 3, 2), true, CFrame.new(0, 500, 0)
	body.Parent = model
	model.PrimaryPart = body
	return model, body
end
local m1, b1 = scratch()
local first, again = Shared.dressLantern(m1), Shared.dressLantern(m1)
if built then
	built.Name = "LanternOff" -- this client only
end
local m2, b2 = scratch()
local none = Shared.dressLantern(m2)
if built then
	built.Name = "Lantern"
end
report("dressLantern and its fallback", first == 4 and again == 0 and b1.Transparency == 1 and none == 0 and b2.Transparency == 0 and m2:FindFirstChild("LanternMesh") == nil,
	string.format("first %d, again %d, Body %.0f; no mesh: %d, Body %.0f", first, again, b1.Transparency, none, b2.Transparency))
m1:Destroy()
m2:Destroy()

-- 3. In each lantern level: on the first pedestal, lit, taken into the hand, placed back.
local function pressAt(pedestal) -- on the floor 5 studs south, as M7Check (both first pedestals have floor there)
	root.CFrame = CFrame.new(pedestal.Position + Vector3.new(0, 2, 5))
	task.wait(0.8)
	local prompt = pedestal:FindFirstChildOfClass("ProximityPrompt")
	prompt:InputHoldBegin()
	task.wait(0.1)
	prompt:InputHoldEnd()
	task.wait(0.8)
end
local function meshesFollow(lantern, body)
	local worst, count = 0, 0
	for _, part in lantern.LanternMesh:GetChildren() do
		count += 1
		local want = body.CFrame * part:GetAttribute("Rest")
		worst = math.max(worst, (want.Position - part.Position).Magnitude, want.LookVector:Angle(part.CFrame.LookVector))
	end
	return count, worst
end
for _, n in { 3, 7 } do
	remotes.TestGoToLevel:FireServer(n)
	task.wait(2)
	local folder
	for _, f in workspace.Levels:GetChildren() do
		if f:GetAttribute("LevelIndex") == n then
			folder = f
		end
	end
	local lantern, first
	for _, m in CollectionService:GetTagged("Lantern") do
		if m:IsDescendantOf(folder) then
			lantern = m
		end
	end
	for _, p in CollectionService:GetTagged("Pedestal") do
		if p:IsDescendantOf(folder) and (not first or p:GetAttribute("Order") < first:GetAttribute("Order")) then
			first = p
		end
	end
	local body = lantern.PrimaryPart
	local light = body:FindFirstChildOfClass("PointLight")
	local count, worst = meshesFollow(lantern, body)
	local top = first.Position.Y + first.Size.Y / 2
	local brass = lantern.LanternMesh:FindFirstChild("Brass")
	local bottom = brass and brass.Position.Y - brass.Size.Y / 2 or math.huge
	local lit = light and string.format("on %s range %d brightness %d", tostring(light.Enabled), light.Range, light.Brightness) or "none"
	report(string.format("Level %d lantern is MeshParts and lit", n), count == 4 and worst < 0.02 and body.Transparency == 1
		and light ~= nil and light.Enabled and light.Range == 20 and light.Brightness == 2,
		string.format("%d MeshParts %.3f off their Rest, Body %.0f, light %s", count, worst, body.Transparency, lit))
	report(string.format("Level %d lantern stands on %s", n, first.Name), math.abs(bottom - top) < 0.05 and math.abs(body.Position.Y - top - 1.5) < 0.05
		and ((body.Position - first.Position) * Vector3.new(1, 0, 1)).Magnitude < 0.05,
		string.format("foot %.2f, Body %.2f, pedestal top %.2f", bottom, body.Position.Y, top))

	pressAt(first)
	local hand = player.Character:FindFirstChild("RightHand")
	count, worst = meshesFollow(lantern, body)
	local bail = (body.CFrame * Vector3.new(0, 1.925, 0) - hand.Position).Magnitude
	report(string.format("Level %d lantern in the hand", n), player:GetAttribute("HoldingLantern") == true and count == 4 and worst < 0.05
		and bail < 0.3 and not brass.Anchored and light.Enabled,
		string.format("HoldingLantern %s, MeshParts %.3f off, bail top %.2f from the hand, Brass anchored %s", tostring(player:GetAttribute("HoldingLantern")),
			worst, bail, tostring(brass.Anchored)))

	pressAt(first)
	count, worst = meshesFollow(lantern, body)
	bottom = brass.Position.Y - brass.Size.Y / 2
	report(string.format("Level %d lantern placed back", n), player:GetAttribute("HoldingLantern") == false and worst < 0.05
		and math.abs(bottom - top) < 0.05 and brass.Anchored,
		string.format("HoldingLantern %s, foot %.2f on top %.2f, MeshParts %.3f off", tostring(player:GetAttribute("HoldingLantern")), bottom, top, worst))
end
print(string.format("[M39Check] done: %d failed", failed))
