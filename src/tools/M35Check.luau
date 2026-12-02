-- M35Check (PLAN.md M35): press Play (1 player; it starts with no crate skins and no Dust and puts
-- the saved data back at the end), then paste the whole file into the Command Bar (it runs on the client). One-day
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
rewards:InvokeServer("keep") -- the saved data is put back at the end
rewards:InvokeServer("fresh") -- no crate skins, no Dust
settle()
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

-- M51: gems rent at once (75 for a Legendary); too few gems are refused. The gems end as they were.
local gemsBefore = rewards:InvokeServer("gems", (player:GetAttribute("Gems") or 0) + 75) - 75
done = rent:InvokeServer("rent", "GunGalaxy", "Gems")
settle()
report("75 gems rent GunGalaxy for a day", done == true and attr("Gems") == gemsBefore and math.abs(left("GunGalaxy") - DAY) < 5,
	string.format("%s, Gems %d (was %d), left %.0f s", tostring(done), attr("Gems"), gemsBefore, left("GunGalaxy")))
rewards:InvokeServer("gems", 149)
done = rent:InvokeServer("rent", "GunVoid", "Gems")
settle()
report("149 gems: a Mythic (150) is refused", done == false and attr("Gems") == 149 and player:GetAttribute("RentGunVoid") == nil, string.format("%s, Gems %d", tostring(done), attr("Gems")))
rewards:InvokeServer("gems", gemsBefore)

-- The Wardrobe.
player:SetAttribute("TestMenu", "Wardrobe")
local preview = menu:WaitForChild("Wardrobe"):FindFirstChild("GunPreview", true)
player:SetAttribute("TestPreview", "GunGalaxy")
settle()
report("Wardrobe: Galaxy rent buttons and Rented note", preview ~= nil and preview.RentGems.Visible and preview.RentGems.Text == "75 Gems" and preview.RentSparks.Text == "150 Sparks"
	and string.find(preview.PreviewNote.Text, "Rented") ~= nil, if preview then preview.RentGems.Text .. " / " .. preview.RentSparks.Text .. " / " .. preview.PreviewNote.Text else "no GunPreview")
player:SetAttribute("TestPreview", "GunArctic")
settle()
report("Wardrobe: no rent buttons for Arctic", preview ~= nil and not preview.RentGems.Visible and not preview.RentSparks.Visible, if preview then tostring(preview.RentGems.Visible) else "no GunPreview")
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

report("saved data put back", rewards:InvokeServer("restore") == true, "restore")
print(string.format("[M35Check] done: %d failed", failed))
