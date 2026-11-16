-- M10Check: NOT a game script. Press Play, then paste the whole file into Studio's Command
-- Bar (it runs on the client) and press Enter. It runs the milestone M10 checks from PLAN.md
-- (saved data attributes, Menu tabs, Level Select, Star Shard, boards) and prints one line
-- per check. About 20 seconds. Solo or duo; with two players run it in one client window.
-- Saving needs Game Settings -> Security -> "Enable Studio Access to API Services". Without
-- it the server prints "[Data] load failed" and nothing is saved (that is the safe path).
-- Done by hand: the 5.7 check (collect a shard, leave, rejoin: Shards is still "L1" and
-- the shard stays hidden), a ranked run reaching a board, pressing M and the Menu button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local remotes = ReplicatedStorage.Remotes
local hud = player.PlayerGui.HUD
local menu = hud.Menu

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M10Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function skip(name, why)
	print(string.format("[M10Check] SKIP  %s  %s", name, why))
end
local function levelNow()
	return ReplicatedStorage:GetAttribute("Level")
end
local function highest()
	local best = 1
	for _, other in Players:GetPlayers() do
		best = math.max(best, other:GetAttribute("LevelReached") or 1)
	end
	return best
end

-- 1. The saved fields arrive as attributes.
report(
	"data attributes",
	typeof(player:GetAttribute("LevelReached")) == "number" and typeof(player:GetAttribute("Shards")) == "string",
	string.format("LevelReached %s, Shards '%s'", tostring(player:GetAttribute("LevelReached")), tostring(player:GetAttribute("Shards")))
)

-- 2. Each tab shows its own page and hides the other two.
local good = 0
for _, name in { "Levels", "Shop", "Wardrobe" } do
	player:SetAttribute("TestMenu", name)
	task.wait(0.2)
	local others = 0
	for _, other in { "Levels", "Shop", "Wardrobe" } do
		if other ~= name and menu[other].Visible then
			others += 1
		end
	end
	if menu.Visible and menu[name].Visible and others == 0 then
		good += 1
	end
end
report("menu tabs", good == 3, string.format("%d of 3 tabs showed only their own page", good))

-- 3. Levels above the highest LevelReached are greyed out.
player:SetAttribute("TestMenu", "Levels")
task.wait(0.2)
local wrong = 0
for n = 1, 5 do
	if menu.Levels["Level" .. n].Active ~= (n <= highest()) then
		wrong += 1
	end
end
report("locked levels greyed", wrong == 0, string.format("highest reached %d, %d buttons wrong", highest(), wrong))
player:SetAttribute("TestMenu", "Close")
task.wait(0.2)
report("menu closes", not menu.Visible, "Menu visible " .. tostring(menu.Visible))

-- 4. A level above the highest reached is refused.
local toastTexts = {}
local toastConnection = hud.Toast:GetPropertyChangedSignal("Text"):Connect(function()
	table.insert(toastTexts, hud.Toast.Text)
end)
if highest() < 5 then
	local before = levelNow()
	remotes.RequestLevel:FireServer(highest() + 1)
	task.wait(4)
	report("locked level refused", levelNow() == before and not table.find(toastTexts, "Moving to Level " .. (highest() + 1)), string.format("Level %s -> %s", tostring(before), tostring(levelNow())))
else
	skip("locked level refused", "every level is reached")
end

-- 5. Level Select of Level 1: toast, then the team moves after 3 s and the run is ranked.
remotes.TestGoToLevel:FireServer(2)
task.wait(1.5)
local asked = os.clock()
remotes.RequestLevel:FireServer(1)
local moved = nil
while os.clock() - asked < 5 do
	if levelNow() == 1 then
		moved = os.clock() - asked
		break
	end
	task.wait()
end
local movedText = if moved then string.format("%.2f", moved) else "never"
report(
	"Level Select moves the team",
	moved ~= nil and moved >= 2.5 and moved <= 3.6 and table.find(toastTexts, "Moving to Level 1") ~= nil and ReplicatedStorage:GetAttribute("RunRanked") == true,
	string.format("moved after %s s (wanted about 3), toast seen %s, RunRanked %s", movedText, tostring(table.find(toastTexts, "Moving to Level 1") ~= nil), tostring(ReplicatedStorage:GetAttribute("RunRanked")))
)
task.wait(1)

-- 6. The Level 1 Star Shard: collected once, then hidden for this player.
local shard = nil
for _, inst in game:GetService("CollectionService"):GetTagged("StarShard") do
	if inst:GetAttribute("ShardId") == "L1" and inst:IsA("BasePart") then
		shard = inst
	end
end
local owned = string.split(player:GetAttribute("Shards") or "", ",")
if not shard then
	skip("shard collected", "no Part tagged StarShard with ShardId L1")
elseif table.find(owned, "L1") then
	report("owned shard hidden", shard.Transparency == 1, string.format("L1 already owned; Transparency %.2f (wanted 1)", shard.Transparency))
else
	local Shared = require(ReplicatedStorage.Shared)
	local shardWorld = Shared.partWorld(shard)
	if shardWorld ~= "Both" and player:GetAttribute("World") ~= shardWorld then
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		task.wait(1)
	end
	root.CFrame = CFrame.new(shard.Position)
	task.wait(1.5)
	local now = string.split(player:GetAttribute("Shards") or "", ",")
	report(
		"shard collected",
		table.find(now, "L1") ~= nil and shard.Transparency == 1 and table.find(toastTexts, "Star Shard found!") ~= nil,
		string.format("Shards '%s', shard Transparency %.2f, toast seen %s", tostring(player:GetAttribute("Shards")), shard.Transparency, tostring(table.find(toastTexts, "Star Shard found!") ~= nil))
	)
	remotes.TestGoToLevel:FireServer(1) -- back on the start pad
	task.wait(1.5)
end

-- 7. The boards carry their heading (and any saved times).
local boards = workspace:FindFirstChild("Boards")
local solo = boards and boards:FindFirstChild("SoloBoard")
local soloText = solo and solo:FindFirstChild("List", true) and solo:FindFirstChild("List", true).Text or ""
report("boards written", string.sub(soloText, 1, 15) == "Solo best times", string.format("SoloBoard reads '%s'", (string.gsub(soloText, "\n", " / "))))

toastConnection:Disconnect()
print(string.format("[M10Check] done: %d failed", failed))
