-- M30Check (PLAN.md M30 and M30b): press Play (1 player), then paste the
-- whole file into the Command Bar (it runs on the client). Gun skins, crates, Dust, crafting,
-- the reel and the restyled Menu. Prints one PASS or FAIL line per check, then "done". About
-- 25 seconds. Uses the Studio-only TestGoToLevel, TestCrate, TestBuy and TestRewards hooks:
-- it starts with no crate skins and no Dust, and puts the saved data back at the end.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local menu = player.PlayerGui.HUD.Menu
local GOLD = Color3.fromHex("F2B53A")

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M30Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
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
local function skins()
	return player:GetAttribute("GunSkins") or ""
end
local function dust()
	return player:GetAttribute("Dust") or 0
end
local function owns(id)
	return table.find(string.split(skins(), ","), id) ~= nil
end
local function fxCount(part)
	local n = 0
	for _, child in part:GetChildren() do
		n += if child.Name == "SkinFx" then 1 else 0
	end
	return n
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "rollCrate and crateOdds examples, odds sum 100")
remotes.TestRewards:InvokeServer("keep")
remotes.TestRewards:InvokeServer("fresh")

remotes.TestGoToLevel:FireServer(5)
waitFor(lens, 8)
task.wait(1)
remotes.Equip:FireServer("Gun", "GunJade")
local jade = Shared.cosmetic("Gun", "GunJade").body
local jadeOk = waitFor(function()
	return player:GetAttribute("EqGun") == "GunJade" and lens() ~= nil and same(lens().Barrel.Color, jade)
end, 3)
report("free colour on the Lens", jadeOk, string.format("EqGun %s, Barrel %s", tostring(player:GetAttribute("EqGun")), if lens() then tostring(lens().Barrel.Color) else "no Lens"))

remotes.Equip:FireServer("Gun", "GunEmber")
task.wait(1)
report("locked skin refused", player:GetAttribute("EqGun") == "GunJade", "EqGun " .. tostring(player:GetAttribute("EqGun")))

local id1, dup1 = remotes.TestCrate:InvokeServer(0)
local id2, dup2, d2 = remotes.TestCrate:InvokeServer(0)
waitFor(function()
	return dust() == 10
end, 2)
report("crate: new, then duplicate +10 Dust", id1 == "GunArctic" and dup1 == false and id2 == "GunArctic" and dup2 == true and d2 == 10 and dust() == 10 and owns("GunArctic"),
	string.format("%s %s, %s %s +%s, Dust %d", tostring(id1), tostring(dup1), tostring(id2), tostring(dup2), tostring(d2), dust()))

for _ = 1, 6 do
	remotes.TestCrate:InvokeServer(0)
end
waitFor(function()
	return dust() == 70
end, 2)
remotes.CraftSkin:FireServer("GunToxic")
local crafted = waitFor(function()
	return owns("GunToxic") and dust() == 10
end, 3)
report("craft GunToxic for 60 Dust", crafted, string.format("GunSkins %s, Dust %d", skins(), dust()))

remotes.CraftSkin:FireServer("GunPrism")
task.wait(1)
report("craft refused below cost", not owns("GunPrism") and dust() == 10, string.format("GunSkins %s, Dust %d", skins(), dust()))

local sakura = remotes.TestCrate:InvokeServer(0.70)
remotes.Equip:FireServer("Gun", "GunSakura")
waitFor(function()
	return player:GetAttribute("EqGun") == "GunSakura"
end, 3)
local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
if lens() and lens().Parent ~= player.Character then
	humanoid:EquipTool(lens())
end
local fxOk = waitFor(function()
	local view = workspace.CurrentCamera:FindFirstChild("LensView")
	return lens() ~= nil and fxCount(lens().Barrel) == 1 and view ~= nil and view:FindFirstChild("Barrel") ~= nil and fxCount(view.Barrel) == 1
end, 4)
local view = workspace.CurrentCamera:FindFirstChild("LensView")
report("Sakura SkinFx on the tool and the view", sakura == "GunSakura" and fxOk,
	string.format("rolled %s, tool fx %d, view fx %s", tostring(sakura), if lens() then fxCount(lens().Barrel) else -1, if view and view:FindFirstChild("Barrel") then fxCount(view.Barrel) else "no view"))
humanoid:UnequipTools()

-- M51: one pull for 160 gems (the gems are put back to what they were).
local gemsBefore = remotes.TestRewards:InvokeServer("gems", (player:GetAttribute("Gems") or 0) + 160) - 160
local before = skins() .. "|" .. dust()
remotes.BuyWithGems:FireServer("Crate", 1)
waitFor(function()
	return player:GetAttribute("Gems") == gemsBefore
end, 3)
report("one crate pull for 160 gems", player:GetAttribute("Gems") == gemsBefore and skins() .. "|" .. dust() ~= before,
	string.format("Gems %s (was %d); %s -> %s", tostring(player:GetAttribute("Gems")), gemsBefore, before, skins() .. "|" .. dust()))

local result = menu.Reel.Result
local reelOk = waitFor(function()
	return menu.Visible and menu.Reel.Visible and (string.find(result.Text, "^You got") ~= nil or string.find(result.Text, "^Duplicate") ~= nil)
end, 7)
report("the reel shows the result", reelOk, "Reel " .. tostring(menu.Reel.Visible) .. ", \"" .. result.Text .. "\"")
-- M30b: every card is a gun preview, and card 34 (the result) wears the won skin
-- (M48: the uploaded icon when the skin has one, else the 3D gun).
local won = nil
for _, item in Shared.Cosmetics.Gun do
	if item.rarity and string.find(result.Text, item.name, 1, true) then
		won = item
	end
end
local cards, previews = 0, 0
for _, card in menu.Reel.Window.Strip:GetChildren() do
	cards += 1
	previews += if card:IsA("ViewportFrame") and (card:FindFirstChildOfClass("Model") or card:FindFirstChild("Icon")) then 1 else 0
end
local winner = menu.Reel.Window.Strip:FindFirstChild("Card34")
local winnerGun = winner and winner:FindFirstChildOfClass("Model")
local winnerIcon = winner and winner:FindFirstChild("Icon")
local iconOk = won ~= nil and winnerIcon ~= nil and winnerIcon.Image == Shared.SkinImages[won.id]
local gunOk = won ~= nil and winnerGun ~= nil and (won.cycleOn == "body" or same(winnerGun.Barrel.Color, won.body))
local bodyOk = iconOk or gunOk
report("reel cards are gun previews", cards == 40 and previews == 40 and bodyOk,
	string.format("%d cards, %d previews, won %s, card 34 %s", cards, previews, if won then won.id else "?", tostring(if winnerIcon then winnerIcon.Image else winnerGun)))
menu.Reel.Visible = false

player:SetAttribute("TestMenu", "Crates")
task.wait(0.3)
local rows, sum = 0, 0
for _, row in menu.Crates.SkinList:GetChildren() do
	if row:IsA("Frame") then
		rows += 1
		sum += tonumber(string.match(row.Chance.Text, "([%d%.]+)%%")) or 0
	end
end
report("Crates lists 22 skins, chances sum 100", rows == 22 and math.abs(sum - 100) < 0.1, string.format("%d rows, sum %.2f", rows, sum))

local tabsOk = true
for _, name in { "TabLevels", "TabShop", "TabCrates", "TabWardrobe" } do
	tabsOk = tabsOk and menu:FindFirstChild(name) ~= nil and (name == "TabCrates") == same(menu[name].BackgroundColor3, GOLD)
end
report("4 tabs, the active one gold", tabsOk, "TabCrates " .. tostring(menu.TabCrates.BackgroundColor3))

player:SetAttribute("CratesAllowed", false) -- only on this client: the server still allows it
task.wait(0.3)
local card = menu.Crates.CrateCard
report("restricted: no Open button", not card.OpenCrate.Visible and card.RegionNote.Visible, string.format("OpenCrate %s, RegionNote %s", tostring(card.OpenCrate.Visible), tostring(card.RegionNote.Visible)))
player:SetAttribute("CratesAllowed", true)

-- M30b: a locked skin previews in the Wardrobe without being worn, and Inspect shows it in the world.
player:SetAttribute("TestMenu", "Wardrobe")
task.wait(0.3)
local wornBefore = player:GetAttribute("EqGun")
player:SetAttribute("TestPreview", "GunCrown")
task.wait(0.3)
local viewport = menu.Wardrobe.List.GunPreview
local shown = viewport:FindFirstChildOfClass("Model")
local crown = Shared.cosmetic("Gun", "GunCrown").body
report("locked GunCrown previews, not worn", shown ~= nil and same(shown.Barrel.Color, crown) and string.find(viewport.PreviewNote.Text, "Crown") ~= nil
	and viewport.GetButton.Visible and player:GetAttribute("EqGun") == wornBefore,
	string.format("Barrel %s, note \"%s\", Get %s, EqGun %s", if shown then tostring(shown.Barrel.Color) else "no model", viewport.PreviewNote.Text,
		tostring(viewport.GetButton.Visible), tostring(player:GetAttribute("EqGun"))))

player:SetAttribute("TestInspect", "GunWyrmfire")
task.wait(0.5)
local inspected = workspace.CurrentCamera:FindFirstChild("Inspect")
local bar = player.PlayerGui.HUD.InspectBar
report("Inspect shows Wyrmfire in the world", inspected ~= nil and fxCount(inspected.Barrel) == 1 and bar.Visible and not menu.Visible
	and string.find(bar.InspectName.Text, "Wyrmfire") ~= nil,
	string.format("model %s, fx %s, bar %s, menu %s", tostring(inspected ~= nil), if inspected then fxCount(inspected.Barrel) else "-", tostring(bar.Visible), tostring(menu.Visible)))
player:SetAttribute("TestInspect", "")
task.wait(0.4)
report("Back ends Inspect", workspace.CurrentCamera:FindFirstChild("Inspect") == nil and not bar.Visible and menu.Visible and menu.Wardrobe.Visible,
	string.format("model %s, bar %s, Wardrobe %s", tostring(workspace.CurrentCamera:FindFirstChild("Inspect") ~= nil), tostring(bar.Visible), tostring(menu.Wardrobe.Visible)))

player:SetAttribute("TestMenu", "Close")
task.wait(0.3)
player:SetAttribute("TestMenu", "Levels")
task.wait(0.4)
local size = player.PlayerGui.HUD.AbsoluteSize -- M44: the Menu pops in to the scale that fits the screen
local fit = math.min(1, (size.X - 24) / 620, (size.Y - 24) / 520)
report("Menu pops in to its fit scale", menu.Visible and math.abs(menu.UIScale.Scale - fit) < 0.01 and player.PlayerGui.HUD.Backdrop.Visible,
	string.format("Scale %.3f (fit %.3f), Backdrop %s", menu.UIScale.Scale, fit, tostring(player.PlayerGui.HUD.Backdrop.Visible)))
player:SetAttribute("TestMenu", "Close")
report("saved data put back", remotes.TestRewards:InvokeServer("restore") == true, "skins " .. skins() .. ", Dust " .. dust())
print(string.format("[M30Check] done: %d failed", failed))
