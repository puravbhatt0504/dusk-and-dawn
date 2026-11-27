-- M40Check (PLAN.md M40): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). The island seal toasts and hints on Levels 5 and 6. Prints one PASS
-- or FAIL line per check, then "done". About 15 seconds. Uses the Studio-only TestGoToLevel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local remotes = ReplicatedStorage.Remotes
local player = Players.LocalPlayer

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M40Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end

-- Every Notify heard while the check runs.
local got = {}
local conn = remotes.Notify.OnClientEvent:Connect(function(kind, data)
	table.insert(got, { kind = kind, text = if type(data) == "table" then tostring(data.text) else "" })
end)
-- Waits up to `seconds` for a Notify of this kind and text, heard after the first `from`.
local function heard(kind, text, from, seconds)
	local t = os.clock()
	repeat
		for i = from + 1, #got do
			if got[i].kind == kind and got[i].text == text then
				return true
			end
		end
		task.wait(0.05)
	until os.clock() - t > seconds
	return false
end
local function since(from)
	local list = {}
	for i = from + 1, #got do
		table.insert(list, got[i].kind .. ": " .. got[i].text)
	end
	return if #list == 0 then "nothing" else table.concat(list, " | ")
end
local function standOn(part)
	player.Character:PivotTo(CFrame.new(part.Position + Vector3.new(0, 3.5, 0)))
end

-- Level 5: the goal on arrival.
local mark = #got
remotes.TestGoToLevel:FireServer(5)
report("goal toast on Level 5", heard("Toast", Shared.sealText("", nil), mark, 4), since(mark))

-- The gold seal: site A's pad, then its plate on the sun deck, in Day.
local five = workspace.Levels.Level5
standOn(five:FindFirstChild("CP1_Pad", true))
task.wait(0.6)
mark = #got
standOn(five:FindFirstChild("PlateSeal_A", true))
local gold = heard("Toast", Shared.sealText("A", "A"), mark, 3)
report("gold seal toast", gold and player:GetAttribute("World") == "Day", string.format("world %s; %s", tostring(player:GetAttribute("World")), since(mark)))

-- A hint at the lit site says what is left.
mark = #got
remotes.RequestHint:FireServer()
report("lit site hint", heard("Hint", Shared.sealText("A", nil), mark, 2), since(mark))

-- Level 6 (M42): the gold seal is a Night plate on the tall pillar.
mark = #got
remotes.TestGoToLevel:FireServer(6)
heard("Toast", Shared.sealText("", nil), mark, 4) -- the arrival is over
local six = workspace.Levels.Level6
standOn(six:FindFirstChild("CP1_Pad", true))
task.wait(0.6)
if (player:GetAttribute("World") or "Day") ~= "Night" then
	player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
	task.wait(1.2)
end
mark = #got
standOn(six:FindFirstChild("PlateSeal_A", true))
local gold6 = heard("Toast", Shared.sealText("A", "A"), mark, 3)
report("gold seal toast on Level 6", gold6 and player:GetAttribute("World") == "Night", string.format("world %s; %s", tostring(player:GetAttribute("World")), since(mark)))

conn:Disconnect()
print(string.format("[M40Check] done: %d failed", failed))
