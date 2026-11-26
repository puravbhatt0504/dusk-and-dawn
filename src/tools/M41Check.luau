-- M41Check (PLAN.md M41): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). The four Lantern looks: installed as copies of the Keeper's meshes (plus
-- the petals or gears), Shared.dressLantern swaps them, and on Level 3 the lantern in the hand wears
-- the carrier's equipped look and the Keeper's lantern again on its pedestal. Prints one PASS or FAIL
-- line per check, then "done". About 25 seconds. Run InstallLanternMesh first. Equips with the
-- Studio-only TestEquip (no pass or shards needed) and ends wearing Default.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local remotes = ReplicatedStorage.Remotes
local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local store = ReplicatedStorage:FindFirstChild("SkinMeshes")
local base = store and store:FindFirstChild("Lantern")
-- make_lantern.py LOOKS: the extra piece and two parts that tell the look apart
local LOOKS = {
	LanternMoonglass = { extra = nil, sign = { Flame = { "5ce1e6", "Neon", 0 }, Glass = { "e8f0ff", "Glass", 0.3 } } },
	LanternPaper = { extra = nil, sign = { Glass = { "fff4d6", "Fabric", 0.2 }, Brass = { "e07a2e", "Wood", 0 } } },
	LanternSunflower = { extra = "Petals", sign = { Petals = { "f2b53a", "SmoothPlastic", 0 }, Copper = { "e07a2e", "SmoothPlastic", 0 } } },
	LanternClockwork = { extra = "Gears", sign = { Gears = { "e07a2e", "Metal", 0 }, Copper = { "f2b53a", "Metal", 0 } } },
}
local ORDER = { "LanternMoonglass", "LanternPaper", "LanternSunflower", "LanternClockwork" }

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M41Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end

-- 1. Each look installed: the Keeper's four MeshParts (same meshes, no upload) plus its extra, coloured.
for _, id in ORDER do
	local look, built = LOOKS[id], store and store:FindFirstChild(id)
	local want = if look.extra then 5 else 4
	local ok, seen = built ~= nil and base ~= nil and #built:GetChildren() == want, {}
	for _, part in if built then built:GetChildren() else {} do
		local same = base and base:FindFirstChild(part.Name)
		ok = ok and part:IsA("MeshPart") and typeof(part:GetAttribute("Rest")) == "CFrame"
			and (if same then same.MeshId == part.MeshId else part.Name == look.extra)
	end
	for name, s in look.sign do
		local part = built and built:FindFirstChild(name)
		ok = ok and part ~= nil and part.Color:ToHex():lower() == s[1] and part.Material.Name == s[2] and math.abs(part.Transparency - s[3]) < 0.01
		table.insert(seen, part and string.format("%s %s %s %.2f", name, part.Color:ToHex(), part.Material.Name, part.Transparency) or name .. " none")
	end
	report("SkinMeshes." .. id, ok, string.format("%d MeshParts; %s", built and #built:GetChildren() or 0, table.concat(seen, ", ")))
end

-- 2. dressLantern swaps looks on a scratch lantern, welds each MeshPart, and 0 when already worn.
local model = Instance.new("Model")
local body = Instance.new("Part")
body.Name, body.Size, body.Anchored, body.CFrame = "Body", Vector3.new(2, 3, 2), true, CFrame.new(0, 500, 0)
body.Parent = model
model.PrimaryPart = body
local steps, ok = {}, true
for _, row in { { nil, 4, "Lantern" }, { "LanternMoonglass", 4, "LanternMoonglass" }, { "LanternMoonglass", 0, "LanternMoonglass" },
	{ "LanternSunflower", 5, "LanternSunflower" }, { "LanternClockwork", 5, "LanternClockwork" }, { "Nope", 4, "Lantern" }, { "Default", 0, "Lantern" } } do
	local n = Shared.dressLantern(model, row[1])
	local folders, welded = 0, true
	for _, child in model:GetChildren() do
		if child.Name == "LanternMesh" then
			folders += 1
			for _, part in child:GetChildren() do
				local weld = part:FindFirstChildOfClass("WeldConstraint")
				welded = welded and weld ~= nil and weld.Part0 == body and weld.Part1 == part
			end
		end
	end
	local look = model:FindFirstChild("LanternMesh") and model.LanternMesh:GetAttribute("Look")
	ok = ok and n == row[2] and look == row[3] and folders == 1 and welded
	table.insert(steps, string.format("%s %d %s", tostring(row[1]), n, tostring(look)))
end
report("dressLantern swaps looks", ok and body.Transparency == 1, table.concat(steps, "; "))
model:Destroy()

-- 3. Level 3: each look in the hand, the Keeper's lantern on the pedestal, and a change while held.
local function pressAt(pedestal) -- on the floor 5 studs south, as M39Check
	root.CFrame = CFrame.new(pedestal.Position + Vector3.new(0, 2, 5))
	task.wait(0.8)
	local prompt = pedestal:FindFirstChildOfClass("ProximityPrompt")
	prompt:InputHoldBegin()
	task.wait(0.1)
	prompt:InputHoldEnd()
	task.wait(0.8)
end
local function wearing(lantern, id) -- the lantern wears SkinMeshes[id]: true and a detail line
	local folder, built = lantern:FindFirstChild("LanternMesh"), store and store:FindFirstChild(id)
	local look = folder and folder:GetAttribute("Look")
	if not (folder and built) or look ~= id or #folder:GetChildren() ~= #built:GetChildren() then
		return false, string.format("Look %s, %d MeshParts", tostring(look), folder and #folder:GetChildren() or 0)
	end
	local worst, same, anchored = 0, true, nil
	for _, want in built:GetChildren() do
		local part = folder:FindFirstChild(want.Name)
		same = same and part ~= nil and part.MeshId == want.MeshId and part.Color == want.Color and part.Material == want.Material
			and math.abs(part.Transparency - want.Transparency) < 0.01
		if part then
			local at = lantern.PrimaryPart.CFrame * part:GetAttribute("Rest")
			worst = math.max(worst, (at.Position - part.Position).Magnitude, at.LookVector:Angle(part.CFrame.LookVector))
			anchored = part.Anchored
		end
	end
	return same and worst < 0.05, string.format("Look %s, %d MeshParts, %.3f off their Rest, anchored %s", look, #folder:GetChildren(), worst, tostring(anchored))
end

remotes.TestGoToLevel:FireServer(3)
task.wait(2)
local folder
for _, f in workspace.Levels:GetChildren() do
	if f:GetAttribute("LevelIndex") == 3 then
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
for _, id in { "Default", "LanternMoonglass", "LanternPaper", "LanternSunflower", "LanternClockwork" } do
	remotes.TestEquip:FireServer("Lantern", id)
	task.wait(0.4)
	local want = if id == "Default" then "Lantern" else id
	pressAt(first)
	local good, detail = wearing(lantern, want)
	local brass = lantern:FindFirstChild("LanternMesh") and lantern.LanternMesh:FindFirstChild("Brass")
	report(string.format("%s in the hand", id), good and player:GetAttribute("HoldingLantern") == true and brass ~= nil and not brass.Anchored, detail)
	pressAt(first)
	good, detail = wearing(lantern, "Lantern")
	brass = lantern:FindFirstChild("LanternMesh") and lantern.LanternMesh:FindFirstChild("Brass")
	report(string.format("%s placed: the Keeper's lantern", id), good and player:GetAttribute("HoldingLantern") == false and brass ~= nil and brass.Anchored, detail)
end
remotes.TestEquip:FireServer("Lantern", "LanternPaper")
task.wait(0.4)
pressAt(first)
remotes.TestEquip:FireServer("Lantern", "LanternSunflower")
task.wait(0.8)
local good, detail = wearing(lantern, "LanternSunflower")
local petals = lantern:FindFirstChild("LanternMesh") and lantern.LanternMesh:FindFirstChild("Petals")
report("changed while held: Paper to Sunflower", good and player:GetAttribute("HoldingLantern") == true and petals ~= nil and not petals.Anchored, detail)
pressAt(first)
remotes.TestEquip:FireServer("Lantern", "Default")
task.wait(0.4)
print(string.format("[M41Check] done: %d failed", failed))
