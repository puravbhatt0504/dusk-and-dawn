-- M34Check (PLAN.md M34): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). VIP: the VIP30 receipt (stacking, granted once), the tag, the
-- second free spin and the Shop's VIP card. Prints one PASS or FAIL line per check, then
-- "done". About 10 seconds. Uses the Studio-only TestRewards, TestBuy, TestGoToLevel and TestMenu hooks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local test = remotes.TestRewards
local menu = player.PlayerGui.HUD.Menu
local DAY = 86400

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M34Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(check, seconds)
	local t = os.clock()
	while not check() and os.clock() - t < seconds do
		task.wait(0.1)
	end
	return check()
end
local function settle()
	task.wait(0.3) -- attributes replicate
end
local function left()
	return (player:GetAttribute("VipUntil") or 0) - workspace:GetServerTimeNow()
end
local function tag()
	local head = player.Character and player.Character:FindFirstChild("Head")
	return head and head:FindFirstChild("VipTag")
end
local function displayType()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.DisplayDistanceType
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "extendUntil, timeLeft, rentPrice")
waitFor(function()
	return player:GetAttribute("Streak") ~= nil and player.Character ~= nil
end, 8)

-- Not VIP: no tag, one free spin.
test:InvokeServer("vip", -1)
settle()
local first = test:InvokeServer("spin", 0)
local second = test:InvokeServer("spin", 0)
report("not VIP: no tag, one free spin", left() <= 0 and tag() == nil and first ~= nil and second == nil,
	string.format("left %d s, tag %s, spins %s then %s", left(), tostring(tag() ~= nil), tostring(first), tostring(second)))

-- The receipt: 30 days, granted once per PurchaseId, stacking.
local stamp = tostring(os.time()) .. "_" .. math.random(1, 1e6)
local decision = remotes.TestBuy:InvokeServer("VIP30", "vip_" .. stamp)
settle()
waitFor(tag, 2)
report("VIP30: 30 days, the tag, no Roblox name", string.find(decision, "PurchaseGranted") ~= nil and math.abs(left() - 30 * DAY) < 5 and tag() ~= nil
	and displayType() == Enum.HumanoidDisplayDistanceType.None, string.format("%s, left %.0f s, tag %s, name %s", decision, left(), tostring(tag() ~= nil), tostring(displayType())))
local name = tag() and tag():FindFirstChild("Name")
local shown = if name then name.Text else "no Name label"
report("the tag reads VIP over the display name", tag() ~= nil and tag().Badge.Text == "VIP" and name ~= nil and name.Text == player.DisplayName, shown)
local before = player:GetAttribute("VipUntil")
decision = remotes.TestBuy:InvokeServer("VIP30", "vip_" .. stamp)
settle()
report("the same receipt again: granted, no more time", string.find(decision, "PurchaseGranted") ~= nil and player:GetAttribute("VipUntil") == before,
	string.format("%s, VipUntil %s -> %s", decision, tostring(before), tostring(player:GetAttribute("VipUntil"))))
decision = remotes.TestBuy:InvokeServer("VIP30", "vip2_" .. stamp)
settle()
report("a second VIP30 adds 30 days", string.find(decision, "PurchaseGranted") ~= nil and math.abs(left() - 60 * DAY) < 5,
	string.format("%s, left %.0f s", decision, left()))

-- VIP: two free spins a day.
test:InvokeServer("vip", 30 * DAY)
settle()
local a = test:InvokeServer("spin", 0)
settle()
local freeAfterOne = player:GetAttribute("FreeSpin")
local b = test:InvokeServer("spin", 0)
settle()
local c = test:InvokeServer("spin", 0)
report("VIP: two free spins, then refused", a ~= nil and b ~= nil and c == nil and freeAfterOne == true and player:GetAttribute("FreeSpin") == false,
	string.format("%s, %s, %s; FreeSpin after one %s, after two %s", tostring(a), tostring(b), tostring(c), tostring(freeAfterOne), tostring(player:GetAttribute("FreeSpin"))))

-- The Shop's VIP card and the Menu badge, in the lobby (the lobby's Shop is open).
player:SetAttribute("TestMenu", "Shop")
local shop = menu:WaitForChild("Shop")
local card = shop:FindFirstChild("VipCard")
waitFor(function()
	return card ~= nil and string.find(card.VipStatus.Text, "days left") ~= nil
end, 2)
report("Shop in the lobby: VIP card while VIP", ReplicatedStorage:GetAttribute("Phase") == "Lobby" and card ~= nil and card.Visible and string.find(card.VipStatus.Text, "days left") ~= nil and card.VipBuy.Text == "+30 days R$199"
	and menu.VipBadge.Visible, if card then card.VipStatus.Text .. " / " .. card.VipBuy.Text .. " / badge " .. tostring(menu.VipBadge.Visible) else "no VipCard")
test:InvokeServer("vip", -1)
settle()
waitFor(function()
	return card ~= nil and card.VipBuy.Text == "R$199"
end, 2)
report("VIP ended: R$199, no badge, no tag", card ~= nil and card.VipBuy.Text == "R$199" and not menu.VipBadge.Visible and tag() == nil
	and displayType() == Enum.HumanoidDisplayDistanceType.Viewer, if card then card.VipBuy.Text .. " / badge " .. tostring(menu.VipBadge.Visible) .. " / tag " .. tostring(tag() ~= nil) else "no VipCard")
local passTop = shop:FindFirstChild("LanternSkinsCard")
local link = shop:FindFirstChild("SkinsLink")
local page = shop.AbsoluteSize.Y / menu.UIScale.Scale
local bottom = if link then link.Position.Y.Offset + link.Size.Y.Offset else -1
report("the Shop fits its page", passTop ~= nil and link ~= nil and bottom <= page + 1, string.format("link ends at %d, page %d", bottom, math.floor(page)))
player:SetAttribute("TestMenu", "Close")

-- Level 1 before the first checkpoint: the Shop stays closed.
remotes.TestGoToLevel:FireServer(1)
waitFor(function()
	return ReplicatedStorage:GetAttribute("Phase") == "Run"
end, 8)
task.wait(1)
player:SetAttribute("TestMenu", "Shop")
task.wait(0.5)
local note = shop:FindFirstChild("ShopNote")
report("Level 1 before the first checkpoint: Shop closed", note ~= nil and note.Visible and card ~= nil and not card.Visible,
	string.format("Phase %s, Level %s, CheckpointOrder %s", tostring(ReplicatedStorage:GetAttribute("Phase")), tostring(ReplicatedStorage:GetAttribute("Level")), tostring(player:GetAttribute("CheckpointOrder"))))
player:SetAttribute("TestMenu", "Close")

print(string.format("[M34Check] done: %d failed", failed))
