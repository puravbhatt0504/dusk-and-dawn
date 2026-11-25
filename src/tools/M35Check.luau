-- M35Check (PLAN.md M35): press Play (1 player, a fresh Play: it must not own GunCrown or
-- GunGalaxy), then paste the whole file into the Command Bar (it runs on the client). One-day
-- rentals with Sparks and Robux, the end of a rental, the Wardrobe's Rent buttons and a crate
-- drop while renting. Prints one PASS or FAIL line per check, then "done". About 10 seconds.
-- Uses the Studio-only TestRent, TestRewards, TestBuy, TestCrate, TestMenu and TestPreview hooks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local rent = remotes.TestRent
local rewards = remotes.TestRewards
local menu = player.PlayerGui.HUD.Menu
local DAY = 86400

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M35Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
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
local function owns(id)
	return table.find(string.split(player:GetAttribute("GunSkins") or "", ","), id) ~= nil
end
local function left(id)
	return (player:GetAttribute("Rent" .. id) or 0) - workspace:GetServerTimeNow()
end
local function attr(name)
	return player:GetAttribute(name) or 0
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "rentPrice, extendUntil, timeLeft")
waitFor(function()
	return player:GetAttribute("Streak") ~= nil
end, 8)
report("a fresh Play: GunCrown and GunGalaxy not owned", not owns("GunCrown") and not owns("GunGalaxy"), player:GetAttribute("GunSkins"))

-- Sparks.
rewards:InvokeServer("sparks", 399)
local done = rent:InvokeServer("rent", "GunCrown", "Sparks")
settle()
report("399 Sparks: GunCrown refused", done == false and attr("Sparks") == 399 and player:GetAttribute("RentGunCrown") == nil,
	string.format("%s, Sparks %d, RentGunCrown %s", tostring(done), attr("Sparks"), tostring(player:GetAttribute("RentGunCrown"))))
done = rent:InvokeServer("rent", "GunArctic", "Sparks")
report("a Rare skin is not rentable", done == false, tostring(done))
rewards:InvokeServer("sparks", 800)
done = rent:InvokeServer("rent", "GunCrown", "Sparks")
settle()
report("400 Sparks: GunCrown for a day, worn, not owned", done == true and attr("Sparks") == 400 and math.abs(left("GunCrown") - DAY) < 5
	and player:GetAttribute("EqGun") == "GunCrown" and not owns("GunCrown"),
	string.format("%s, Sparks %d, left %.0f s, EqGun %s, owned %s", tostring(done), attr("Sparks"), left("GunCrown"), tostring(player:GetAttribute("EqGun")), tostring(owns("GunCrown"))))
done = rent:InvokeServer("rent", "GunCrown", "Sparks")
settle()
report("renting again adds a day", done == true and attr("Sparks") == 0 and math.abs(left("GunCrown") - 2 * DAY) < 5,
	string.format("%s, Sparks %d, left %.0f s", tostring(done), attr("Sparks"), left("GunCrown")))

-- Robux: the skin is chosen, then the tier's receipt rents it.
local stamp = tostring(os.time()) .. "_" .. math.random(1, 1e6)
done = rent:InvokeServer("rent", "GunGalaxy", "Robux")
local decision = remotes.TestBuy:InvokeServer("RentLegendary", "rent_" .. stamp)
settle()
report("RentLegendary rents the chosen GunGalaxy", done == true and string.find(decision, "PurchaseGranted") ~= nil and math.abs(left("GunGalaxy") - DAY) < 5,
	string.format("%s, %s, left %.0f s", tostring(done), decision, left("GunGalaxy")))
local before = player:GetAttribute("RentGunGalaxy")
decision = remotes.TestBuy:InvokeServer("RentLegendary", "rent_" .. stamp)
settle()
report("the same receipt again: granted, no more time", string.find(decision, "PurchaseGranted") ~= nil and player:GetAttribute("RentGunGalaxy") == before,
	string.format("%s, %s -> %s", decision, tostring(before), tostring(player:GetAttribute("RentGunGalaxy"))))
decision = remotes.TestBuy:InvokeServer("RentMythic", "rent2_" .. stamp)
report("RentMythic with nothing chosen: not processed", string.find(decision, "NotProcessedYet") ~= nil, decision)

-- The Wardrobe.
player:SetAttribute("TestMenu", "Wardrobe")
local preview = menu:WaitForChild("Wardrobe"):FindFirstChild("GunPreview", true)
player:SetAttribute("TestPreview", "GunGalaxy")
settle()
report("Wardrobe: Galaxy rent buttons and Rented note", preview ~= nil and preview.RentRobux.Visible and preview.RentRobux.Text == "R$25" and preview.RentSparks.Text == "150 Sparks"
	and string.find(preview.PreviewNote.Text, "Rented") ~= nil, if preview then preview.RentRobux.Text .. " / " .. preview.RentSparks.Text .. " / " .. preview.PreviewNote.Text else "no GunPreview")
player:SetAttribute("TestPreview", "GunArctic")
settle()
report("Wardrobe: no rent buttons for Arctic", preview ~= nil and not preview.RentRobux.Visible and not preview.RentSparks.Visible, if preview then tostring(preview.RentRobux.Visible) else "no GunPreview")
player:SetAttribute("TestMenu", "Close")

-- A crate drop of a rented skin is new, not a duplicate.
local id, duplicate = remotes.TestCrate:InvokeServer(0.9999)
settle()
report("crate GunCrown while it is rented: new, owned", id == "GunCrown" and duplicate == false and owns("GunCrown"), string.format("%s, duplicate %s", tostring(id), tostring(duplicate)))

-- The end of a worn rental (GunGalaxy, worn since its receipt).
local function text(list)
	return if type(list) == "table" then table.concat(list, ",") else tostring(list)
end
local worn = player:GetAttribute("EqGun")
local ended = rent:InvokeServer("end", "GunGalaxy")
settle()
report("an ended worn rental comes off", worn == "GunGalaxy" and type(ended) == "table" and table.find(ended, "GunGalaxy") ~= nil
	and player:GetAttribute("EqGun") == "Default" and player:GetAttribute("RentGunGalaxy") == nil, string.format("worn %s, ended %s, EqGun %s", tostring(worn), text(ended), tostring(player:GetAttribute("EqGun"))))
remotes.Equip:FireServer("Gun", "GunCrown")
waitFor(function()
	return player:GetAttribute("EqGun") == "GunCrown"
end, 3)
ended = rent:InvokeServer("end", "GunCrown")
settle()
report("an ended rental of a skin now owned stays on", type(ended) == "table" and table.find(ended, "GunCrown") ~= nil and player:GetAttribute("EqGun") == "GunCrown",
	string.format("ended %s, EqGun %s", text(ended), tostring(player:GetAttribute("EqGun"))))

print(string.format("[M35Check] done: %d failed", failed))
