-- M15Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M15 checks from PLAN.md
-- (decor never changes the puzzle; light and part budgets of art-audio 1.2; lights follow
-- their part's world) and prints one line per check. About 5 seconds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local levels = workspace.Levels

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M15Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

-- 1. Every decor part is no-collide, no-touch, no-query (PLAN.md M15, art-audio 1.2).
-- 2. Per level: at most 24 lights and at most 600 decor parts.
local bad, total, overBudget = {}, 0, {}
for _, folder in levels:GetChildren() do
	local parts, lights = 0, 0
	for _, inst in folder:GetDescendants() do
		if inst:IsA("Light") then
			lights += 1
		elseif inst:IsA("BasePart") then
			local model = inst:FindFirstAncestorWhichIsA("Model")
			if model and string.find(model.Name, "^Decor_") then
				parts += 1
				if inst.CanCollide or inst.CanTouch or inst.CanQuery then
					table.insert(bad, inst:GetFullName())
				end
			end
		end
	end
	total += parts
	if lights > 24 or parts > 600 then
		table.insert(overBudget, string.format("%s %d lights, %d parts", folder.Name, lights, parts))
	end
end
report("decor flags", total > 0 and #bad == 0, string.format("%d decor parts, %d with CanCollide, CanTouch or CanQuery on %s", total, #bad, table.concat(bad, ", ", 1, math.min(#bad, 3))))
report("budgets (art-audio 1.2)", #overBudget == 0, if #overBudget == 0 then "every level has at most 24 lights and 600 decor parts" else table.concat(overBudget, "; "))

-- 3. After a switch, lights inside the other world's parts are off and this world's are on.
local function switchTo(world)
	if player:GetAttribute("World") ~= world then
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		task.wait(1.2)
	end
	return player:GetAttribute("World") == world
end
for _, world in { "Day", "Night" } do
	if not switchTo(world) then
		report("lights in " .. world, false, "the switch to " .. world .. " was refused (stand somewhere open)")
		continue
	end
	local on, off, wrong = 0, 0, 0
	for _, light in levels:GetDescendants() do
		local part = light.Parent
		if light:IsA("Light") and part:IsA("BasePart") then
			local partWorld = Shared.partWorld(part)
			if partWorld == world then
				on += 1
				wrong += if light.Enabled then 0 else 1
			elseif partWorld == Shared.other(world) then
				off += 1
				wrong += if light.Enabled then 1 else 0
			end
		end
	end
	report("lights in " .. world, on + off > 0 and wrong == 0, string.format("%d own-world lights, %d other-world lights, %d wrong", on, off, wrong))
end

print(string.format("[M15Check] done: %d failed", failed))
