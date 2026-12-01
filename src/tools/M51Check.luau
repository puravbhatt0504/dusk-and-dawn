-- M51Check (PLAN.md M51): press Play (1 player, Studio API access on), then paste the whole file
-- into the Command Bar (it runs on the client). Dawn Gems: the pack receipts (first buy double,
-- granted once, refused when the load failed), the confirm box, and gems spent on a skin, 10
-- crate pulls, a rental and VIP, with every forged or unaffordable request refused. Prints one
-- PASS or FAIL line per check, then "done". About 50 seconds. Uses the Studio-only TestRewards
-- (gems, failed, keep, restore), TestBuy, TestMenu and TestAsk hooks. It keeps the saved data at
-- the start and puts it back at the end (Studio Play saves to the real DataStore).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local test = remotes.TestRewards
local buy = remotes.BuyWithGems
local menu = player.PlayerGui.HUD.Menu
local DAY = 86400

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M51Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(check, seconds)
	local t = os.clock()
	while not check() and os.clock() - t < seconds do
		task.wait(0.1)
	end
	return check()
end
local function gems()
	return player:GetAttribute("Gems") or 0
end
local function owns(id)
	return table.find(string.split(player:GetAttribute("GunSkins") or "", ","), id) ~= nil
end
local function setGems(n, forgetPacks)
	test:InvokeServer("gems", n, forgetPacks)
	waitFor(function()
		return gems() == n
	end, 2)
end
-- Fires one gem purchase (the server takes one a second) and waits for the gems to change.
local function spend(kind, arg)
	local before = gems()
	task.wait(1.1)
	buy:FireServer(kind, arg)
	waitFor(function()
		return gems() ~= before
	end, 2)
	task.wait(0.3) -- the other attributes of the same purchase
end
local function unowned(tier)
	for _, item in Shared.Cosmetics.Gun do
		if item.rarity == tier and not item.source and not owns(item.id) and (player:GetAttribute("Rent" .. item.id) or 0) <= workspace:GetServerTimeNow() then
			return item.id
		end
	end
	return nil
end
local function ask(text)
	player:SetAttribute("TestAsk", "")
	player:SetAttribute("TestAsk", text)
	task.wait(0.2)
	return menu.GemConfirm
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "gemsFor, gemPrice, the pack bonuses")
waitFor(function()
	return player:GetAttribute("Gems") ~= nil
end, 8)

-- Keep the saved data; everything below is put back at the end.
local start = { gems = gems(), skins = player:GetAttribute("GunSkins"), dust = player:GetAttribute("Dust"), vip = player:GetAttribute("VipUntil"), gun = player:GetAttribute("EqGun") }
report("kept the saved data", test:InvokeServer("keep") == true, string.format("Gems %d, Dust %s", start.gems, tostring(start.dust)))

-- Packs: the first buy of a pack doubles, the same PurchaseId is granted once.
setGems(0, true)
local stamp = tostring(os.time()) .. "_" .. math.random(1, 1e6)
local first = remotes.TestBuy:InvokeServer("Pack400", "p400_" .. stamp)
task.wait(0.3)
report("first Pack400: 2600 gems", string.find(first, "PurchaseGranted") ~= nil and gems() == 2600 and string.find(player:GetAttribute("GemPacks") or "", "Pack400") ~= nil,
	string.format("%s, Gems %d, GemPacks %s", first, gems(), tostring(player:GetAttribute("GemPacks"))))
local again = remotes.TestBuy:InvokeServer("Pack400", "p400_" .. stamp)
task.wait(0.3)
report("the same receipt again: granted, no more gems", string.find(again, "PurchaseGranted") ~= nil and gems() == 2600, string.format("%s, Gems %d", again, gems()))
local second = remotes.TestBuy:InvokeServer("Pack400", "p400b_" .. stamp)
task.wait(0.3)
report("second Pack400: 1300 more", string.find(second, "PurchaseGranted") ~= nil and gems() == 3900, string.format("%s, Gems %d", second, gems()))
remotes.TestBuy:InvokeServer("Pack80", "p80_" .. stamp)
task.wait(0.3)
report("first Pack80: 480", gems() == 4380, "Gems " .. gems())
test:InvokeServer("failed", true)
local refused = remotes.TestBuy:InvokeServer("Pack800", "p800_" .. stamp)
test:InvokeServer("failed", false)
task.wait(0.3)
report("a failed load: not processed, no gems", string.find(refused, "NotProcessedYet") ~= nil and gems() == 4380, string.format("%s, Gems %d", refused, gems()))

-- The Shop shows the packs; a bought pack loses its "First buy: x2!".
player:SetAttribute("TestMenu", "Shop")
task.wait(0.5)
local packs = menu.Shop.List:FindFirstChild("GemPacks")
local p400, p1700 = packs and packs:FindFirstChild("Pack400Card"), packs and packs:FindFirstChild("Pack1700Card")
local shown = if p400 and p1700 then string.format("%s / %s / %s / first %s %s / badge %s", p400.Pack400.Text, p400.Amount.Text, p1700.Bonus.Text, tostring(p400.First.Visible), tostring(p1700.First.Visible), menu.GemBadge.Text) else "no GemPacks row"
report("Shop: packs, prices, first-buy tags", p400 ~= nil and p1700 ~= nil and p400.Pack400.Text == "R$400" and p400.Amount.Text == "1300 Gems" and p1700.Bonus.Text == "+18% bonus"
	and not p400.First.Visible and p1700.First.Visible and menu.GemBadge.Text == "4380 Gems", shown)

-- The confirm box shows the price and the balance before anything is spent.
local rare = unowned("Rare")
local box = ask("Skin " .. tostring(rare))
report("confirm: price and balance, nothing spent", rare ~= nil and box.Visible and string.find(box.ConfirmText.Text, "300 Dawn Gems") ~= nil and string.find(box.ConfirmText.Text, "4380") ~= nil
	and box.ConfirmYes.Text == "Yes, buy" and gems() == 4380, string.format("%s: \"%s\" / %s", tostring(rare), box.ConfirmText.Text, box.ConfirmYes.Text))
box.Visible = false
setGems(100)
box = ask("Vip")
report("confirm: too few gems says so", box.Visible and string.find(box.ConfirmText.Text, "costs 600 Dawn Gems") ~= nil and box.ConfirmYes.Text == "Get Gems", "\"" .. box.ConfirmText.Text .. "\" / " .. box.ConfirmYes.Text)
box.Visible = false
player:SetAttribute("TestAsk", "")
setGems(4380)

-- A skin for its tier's gems, once.
if rare then
	spend("Skin", rare)
	report("Rare skin for 300 gems", owns(rare) and gems() == 4080, string.format("%s owned %s, Gems %d", rare, tostring(owns(rare)), gems()))
	spend("Skin", rare)
	report("an owned skin again: refused", gems() == 4080, "Gems " .. gems())
else
	report("Rare skin for 300 gems", false, "no unowned Rare crate skin")
end

-- Forged requests: no price, so nothing is taken.
for _, row in { { "Skin", "GunAurora" }, { "Skin", "GunJade" }, { "Crate", 3 }, { "Crate", -10 }, { "Rent", "GunArctic" }, { "Gems", 100 } } do
	spend(row[1], row[2])
end
report("forged requests refused (earned, free, 3 pulls, -10 pulls, Rare rent, unknown)", gems() == 4080, "Gems " .. gems())

-- Ten pulls for 1440; the reel lands on the best one and says what all ten gave.
local skinsBefore, dustBefore = player:GetAttribute("GunSkins"), player:GetAttribute("Dust")
spend("Crate", 10)
local result = menu.Reel.Result
local reelOk = waitFor(function()
	return string.find(result.Text, "^Best of 10") ~= nil
end, 8)
report("10 pulls for 1440 gems", gems() == 2640 and (player:GetAttribute("GunSkins") ~= skinsBefore or player:GetAttribute("Dust") ~= dustBefore) and reelOk,
	string.format("Gems %d, reel \"%s\"", gems(), result.Text))
menu.Reel.Visible = false
setGems(159)
spend("Crate", 1)
report("159 gems: one pull (160) refused", gems() == 159, "Gems " .. gems())

-- A rental for gems.
setGems(150)
local mythic = unowned("Mythic")
if mythic then
	spend("Rent", mythic)
	local left = (player:GetAttribute("Rent" .. mythic) or 0) - workspace:GetServerTimeNow()
	report("Mythic rental for 150 gems", gems() == 0 and math.abs(left - DAY) < 5, string.format("%s, Gems %d, left %.0f s", mythic, gems(), left))
else
	report("Mythic rental for 150 gems", false, "no unowned Mythic crate skin")
end

-- VIP for gems.
setGems(600)
local vipBefore = math.max(player:GetAttribute("VipUntil") or 0, workspace:GetServerTimeNow())
spend("Vip")
report("VIP for 600 gems: 30 more days", gems() == 0 and math.abs((player:GetAttribute("VipUntil") or 0) - vipBefore - 30 * DAY) < 5,
	string.format("Gems %d, VipUntil - before %.0f s", gems(), (player:GetAttribute("VipUntil") or 0) - vipBefore))
spend("Vip")
report("no gems: VIP refused", gems() == 0, "Gems " .. gems())

-- Put everything back.
player:SetAttribute("TestMenu", "Close")
local saved = test:InvokeServer("restore")
remotes.Equip:FireServer("Gun", start.gun)
waitFor(function()
	return gems() == start.gems and player:GetAttribute("EqGun") == start.gun
end, 3)
report("saved data put back", saved == true and gems() == start.gems and player:GetAttribute("GunSkins") == start.skins and player:GetAttribute("Dust") == start.dust
	and player:GetAttribute("VipUntil") == start.vip and (mythic == nil or player:GetAttribute("Rent" .. mythic) == nil) and player:GetAttribute("EqGun") == start.gun,
	string.format("saved %s, Gems %d, Dust %s, EqGun %s", tostring(saved), gems(), tostring(player:GetAttribute("Dust")), tostring(player:GetAttribute("EqGun"))))

print(string.format("[M51Check] done: %d failed", failed))
