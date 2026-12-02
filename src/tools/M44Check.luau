-- M44Check (PLAN.md M44): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). The Wardrobe's Buy strips and Craft button, and the Menu fitted to a
-- phone screen. Prints one PASS or FAIL line per check, then "done". About 10 seconds. Uses the
-- Studio-only TestMenu, TestPreview, TestCrate, TestViewport and TestRewards hooks: it starts with
-- no crate skins and no Dust, and puts the saved data back at the end.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local hud = player.PlayerGui.HUD
local menu = hud.Menu

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M44Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(test, seconds)
	local t = os.clock()
	while not test() and os.clock() - t < seconds do
		task.wait(0.1)
	end
	return test()
end
local function dust()
	return player:GetAttribute("Dust") or 0
end
local function owns(id)
	return table.find(string.split(player:GetAttribute("GunSkins") or "", ","), id) ~= nil
end
local function strip(id)
	return menu.Wardrobe:FindFirstChild("Gun", true).Grid[id].Buy
end
-- The first crate skin (not earned) of this tier the player does not own.
local function unowned(tier, except)
	for _, item in Shared.Cosmetics.Gun do
		if item.rarity == tier and not item.source and not owns(item.id) and item.id ~= except then
			return item
		end
	end
	return nil
end

waitFor(function()
	return player:GetAttribute("Dust") ~= nil
end, 8)
remotes.TestRewards:InvokeServer("keep")
remotes.TestRewards:InvokeServer("fresh")
task.wait(0.3)
player:SetAttribute("TestMenu", "Wardrobe")
task.wait(0.5)

-- Buy strips.
local mythic = unowned("Mythic")
local price = (Shared.rarity("Mythic") :: any).gems .. " Gems" -- M51
local buy = mythic and strip(mythic.id)
local detail = if buy then string.format("%s strip \"%s\", Active %s", mythic.id, buy.Text, tostring(buy.Active)) else "no unowned Mythic crate skin"
report("unowned priced skin shows Buy", buy ~= nil and buy.Text == price and buy.Active, detail)
local aurora = strip("GunAurora")
report("earned skin: Crate only, no button", owns("GunAurora") or (aurora.Text == "Crate only" and not aurora.Active), string.format("\"%s\", Active %s", aurora.Text, tostring(aurora.Active)))
local worn = player:GetAttribute("EqGun") or "Default"
report("worn skin: Worn, no Buy", strip(worn).Text == "Worn", string.format("%s \"%s\"", worn, strip(worn).Text))
local petals = menu.Wardrobe:FindFirstChild("Flash", true).Grid.FlashPetals.Buy
report("pass item: the Shop's pass price", petals.Text == "R$99" or petals.Text == "Equip" or petals.Text == "Worn", "FlashPetals \"" .. petals.Text .. "\"")

-- Too little Dust: refused, nothing changes.
local before = dust()
if mythic then
	player:SetAttribute("TestPreview", mythic.id)
	task.wait(0.3)
	local get = menu.Wardrobe.List.GunPreview.GetButton
	remotes.CraftSkin:FireServer(mythic.id)
	task.wait(1)
	report("too little Dust: refused", before < 1000 and get.Text == "Need 1000 Dust" and not owns(mythic.id) and dust() == before,
		string.format("Dust %d -> %d, button \"%s\", owned %s", before, dust(), get.Text, tostring(owns(mythic.id))))
else
	report("too little Dust: refused", false, "no unowned Mythic crate skin")
end

-- Enough Dust: one charge of exactly the price, owned, the strip says Equip.
local tries = 0
while dust() < 60 and tries < 12 do -- GunArctic duplicates give 10 each
	remotes.TestCrate:InvokeServer(0)
	tries += 1
	task.wait(0.15)
end
local rare = unowned("Rare", "GunArctic")
if rare then
	player:SetAttribute("TestPreview", rare.id)
	task.wait(0.3)
	local get = menu.Wardrobe.List.GunPreview.GetButton
	local label = get.Text
	before = dust()
	remotes.CraftSkin:FireServer(rare.id)
	remotes.CraftSkin:FireServer(rare.id) -- a double click
	waitFor(function()
		return owns(rare.id)
	end, 3)
	task.wait(0.5)
	report("enough Dust: exactly 60 once, owned", label == "Craft 60" and owns(rare.id) and dust() == before - 60,
		string.format("button \"%s\", Dust %d -> %d, owned %s", label, before, dust(), tostring(owns(rare.id))))
	report("card switches to Equip", strip(rare.id).Text == "Equip", "\"" .. strip(rare.id).Text .. "\"")
else
	report("enough Dust: exactly 60 once, owned", false, "no unowned Rare crate skin")
end

-- The Menu on a phone: Close inside the screen at 812 x 375 and 667 x 375.
local real = hud.AbsoluteSize
for _, screen in { Vector2.new(812, 375), Vector2.new(667, 375) } do
	player:SetAttribute("TestViewport", screen)
	player:SetAttribute("TestMenu", "Close")
	task.wait(0.1)
	player:SetAttribute("TestMenu", "Levels")
	task.wait(0.5)
	-- The Menu is centred, so a point's offset from the real centre is its offset on the phone.
	local close = menu.CloseButton
	local a = close.AbsolutePosition - real / 2 + screen / 2
	local b = a + close.AbsoluteSize
	report(string.format("Close on screen at %dx%d", screen.X, screen.Y), a.X >= 0 and a.Y >= 0 and b.X <= screen.X and b.Y <= screen.Y and close.AbsoluteSize.Y >= 28,
		string.format("Close %d,%d to %d,%d, scale %.3f", a.X, a.Y, b.X, b.Y, menu.UIScale.Scale))
end
player:SetAttribute("TestViewport", nil)
task.wait(0.3)
report("desktop unchanged", real.X < 644 or real.Y < 544 or math.abs(menu.UIScale.Scale - 1) < 0.001, string.format("screen %dx%d, scale %.3f", real.X, real.Y, menu.UIScale.Scale))
local info = ContextActionService:GetBoundActionInfo("OpenMenu")
report("M still toggles the Menu", info.inputTypes ~= nil and table.find(info.inputTypes, Enum.KeyCode.M) ~= nil, "OpenMenu bound")
player:SetAttribute("TestMenu", "Close")
report("saved data put back", remotes.TestRewards:InvokeServer("restore") == true, "restore")

print(string.format("[M44Check] done: %d failed", failed))
