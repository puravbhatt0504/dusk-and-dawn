-- M18Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M18 checks from PLAN.md
-- (two portal levels, the tower moved to Level 7) and prints one line per check. About 20
-- seconds, solo. Needs BuildLevels (and SetupPlace for the 7 menu buttons) run first. The
-- beats themselves are checked by hand (section 12 of the two level documents).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local levels = workspace.Levels

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M18Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function tagged(folder: Instance, tag: string): number
	local count = 0
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsDescendantOf(folder) then
			count += 1
		end
	end
	return count
end

-- 1. Shared self-test (the new hint asserts are in it).
local ok, problem = pcall(Shared.selfTest)
report("Shared self-test", ok, tostring(problem or "ok"))

-- 2. The folders: Level5 and Level6 are the portal levels, Level7 the tower, no folder at 8.
local byIndex = {}
for _, folder in levels:GetChildren() do
	local index = folder:GetAttribute("LevelIndex")
	if typeof(index) == "number" then
		byIndex[index] = folder
	end
end
local five, six, seven = byIndex[5], byIndex[6], byIndex[7]
report(
	"level folders",
	five and five.Name == "Level5" and five:GetAttribute("Title") == "Lens Workshop"
		and six and six.Name == "Level6" and six:GetAttribute("Title") == "Frost Isles"
		and seven and seven.Name == "Level7" and seven:GetAttribute("Title") == "Eclipse Tower"
		and byIndex[8] == nil,
	string.format("5 %s, 6 %s, 7 %s, 8 %s", five and five.Name or "none", six and six.Name or "none", seven and seven.Name or "none", byIndex[8] and byIndex[8].Name or "none")
)
if not (five and six and seven) then
	print(string.format("[M18Check] done: %d failed (run BuildLevels)", failed))
	return
end

-- 3. Each new level has what its parts list says (level documents section 4).
for _, row in { { five, 4, 4, 1, 1, 1, 10 }, { six, 4, 3, 0, 2, 2, 7 } } do -- M24 islands; M26 adds L5_ShutterC; M42 rebuilt Level 6
	local folder, pads, signals = row[1], row[2], {}
	for _, inst in CollectionService:GetTagged("Plate") do
		if inst:IsDescendantOf(folder) then
			signals[inst:GetAttribute("Signal")] = true
		end
	end
	for _, inst in CollectionService:GetTagged("LaserReceiver") do
		if inst:IsDescendantOf(folder) then
			signals[inst:GetAttribute("Signal")] = true
		end
	end
	local signalCount = 0
	for _ in signals do
		signalCount += 1
	end
	local counts = { tagged(folder, "Checkpoint"), signalCount, tagged(folder, "Cube"), tagged(folder, "LaserEmitter"), tagged(folder, "LaserReceiver"), tagged(folder, "PortalWall") }
	local wanted = { pads, row[3], row[4], row[5], row[6], row[7] }
	local same = true
	for i = 1, #wanted do
		same = same and counts[i] == wanted[i]
	end
	report(
		folder.Name .. " parts",
		same and tagged(folder, "Exit") == 1 and tagged(folder, "StarShard") == 1,
		string.format("checkpoints %d, signals %d, cubes %d, emitters %d, receivers %d, lens walls %d (wanted %s)", counts[1], counts[2], counts[3], counts[4], counts[5], counts[6], table.concat(wanted, ", "))
	)
end

-- 3b. The tower's two lens walls (Q19): L5_PerchLens and L5_DaisLens.
report("Level7 lens walls", tagged(seven, "PortalWall") == 2 and seven:FindFirstChild("L5_PerchLens") ~= nil and seven:FindFirstChild("L5_DaisLens") ~= nil, tagged(seven, "PortalWall") .. " PortalWall parts (wanted 2)")

-- 4. Shard ids: one per level, L1 to L7, the tower's is L7.
local ids = {}
for _, shard in CollectionService:GetTagged("StarShard") do
	local id = shard:GetAttribute("ShardId")
	if id then
		ids[id] = (ids[id] or 0) + 1
	end
end
local missing = {}
for n = 1, 7 do
	if ids["L" .. n] ~= 1 then
		table.insert(missing, "L" .. n)
	end
end
local towerShard = seven:FindFirstChild("StarShard_L7")
report("Star Shards L1 to L7", #missing == 0 and towerShard ~= nil and towerShard:GetAttribute("ShardId") == "L7", "missing or doubled: " .. (if #missing == 0 then "none" else table.concat(missing, ", ")))

-- 5. Seven Level Select buttons.
local menu = player.PlayerGui:FindFirstChild("Menu", true)
local page = menu and menu:FindFirstChild("Levels")
local buttons = 0
for n = 1, 8 do
	if page and page:FindFirstChild("Level" .. n) then
		buttons += 1
	end
end
report("Level Select shows 7 buttons", buttons == 7, buttons .. " buttons (Level1 to Level8 looked for)")

-- 6. Each new level loads, gives the Lens, and puts the team on its Order 0 pad.
for _, n in { 5, 6 } do
	remotes.TestGoToLevel:FireServer(n)
	task.wait(4)
	local pad = byIndex[n]:FindFirstChild("CP0_Pad")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local near = pad and root and (root.Position - pad.Position).Magnitude < 8
	local lens = player.Backpack:FindFirstChild("Portal Gun") or player.Character:FindFirstChild("Portal Gun")
	report(
		"Level " .. n .. " loads with the Lens",
		ReplicatedStorage:GetAttribute("Level") == n and near and lens ~= nil,
		string.format("Level %s, on CP0 %s, Lens %s", tostring(ReplicatedStorage:GetAttribute("Level")), tostring(near), tostring(lens ~= nil))
	)
end

-- 7. The tower is the last level: its exit ends the run (M9Check covers the rest).
print("[M18Check] SKIP  the Level 7 exit ends the run  run M9Check (it now goes to Level 7)")
print("[M18Check] SKIP  the beats  by hand: section 12 of level-5-lens-workshop.md (Level 6: M42Check)")
print("[M18Check] SKIP  the tower's lens-wall way  by hand: level-5-eclipse-tower.md section 8")

remotes.TestGoToLevel:FireServer(1)
print(string.format("[M18Check] done: %d failed", failed))
