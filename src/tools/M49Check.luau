-- M49Check (PLAN.md M49): the owner has every cosmetic. Press Play (1 player, the experience's
-- owner), Server Command Bar: workspace:SetAttribute("TestOwnsAll", true)
-- then paste the whole file into the client Command Bar. Equips every item of every slot, checks
-- every Wardrobe card says Equip or Worn, puts the looks back. Prints one PASS or FAIL line per
-- check, then "done". About 30 seconds. Stop Play afterwards (the attribute is gone with it).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local equip = ReplicatedStorage.Remotes.Equip

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M49Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(test, seconds)
	local t = os.clock()
	while not test() and os.clock() - t < seconds do
		task.wait(0.05)
	end
	return test()
end

-- The rule: the owner with the Studio attribute, nobody else, and nobody in Studio without it.
report("owner, TestOwnsAll set", Shared.ownsAll(player.UserId), "UserId == CreatorId " .. tostring(player.UserId == game.CreatorId))
report("someone else", not Shared.ownsAll(1), "UserId 1")
workspace:SetAttribute("TestOwnsAll", nil) -- this client only; the server keeps its own
report("Studio without the attribute: off", not Shared.ownsAll(player.UserId), "locks stay for the other checks")
workspace:SetAttribute("TestOwnsAll", true)

-- The server lets the owner wear every item of every slot.
local before, refused, total = {}, {}, 0
for _, slot in Shared.Slots do
	before[slot] = player:GetAttribute("Eq" .. slot)
	for _, item in Shared.Cosmetics[slot] do
		total += 1
		equip:FireServer(slot, item.id)
		if not waitFor(function()
			return player:GetAttribute("Eq" .. slot) == item.id
		end, 1) then
			table.insert(refused, item.id)
		end
	end
end
report("server: every item equips", #refused == 0, string.format("%d items, refused: %s", total, table.concat(refused, ",")))
for slot, id in before do
	equip:FireServer(slot, id)
end
waitFor(function()
	return player:GetAttribute("EqShot") == before.Shot and player:GetAttribute("EqGun") == before.Gun
end, 2)

-- The Wardrobe shows every card open.
player:SetAttribute("TestMenu", "Wardrobe")
task.wait(0.5)
local wardrobe = player.PlayerGui.HUD.Menu.Wardrobe
local locked, cards = {}, 0
for _, slot in Shared.Slots do
	local grid = wardrobe:FindFirstChild(slot, true)
	grid = grid and grid:FindFirstChild("Grid")
	for _, item in Shared.Cosmetics[slot] do
		local card = grid and grid:FindFirstChild(item.id)
		local strip = card and card:FindFirstChild("Buy")
		if strip then
			cards += 1
			if strip.Text ~= "Equip" and strip.Text ~= "Worn" then
				table.insert(locked, item.id .. " \"" .. strip.Text .. "\"")
			end
		end
	end
end
report("Wardrobe: every card Equip or Worn", cards > 0 and #locked == 0, string.format("%d cards, locked: %s", cards, table.concat(locked, ", ")))
player:SetAttribute("TestMenu", nil)

local back = {}
for slot, id in before do
	if player:GetAttribute("Eq" .. slot) ~= id then
		table.insert(back, slot)
	end
end
report("looks put back", #back == 0, if #back == 0 then "as before" else "not back: " .. table.concat(back, ","))
print(string.format("[M49Check] done: %d failed", failed))
