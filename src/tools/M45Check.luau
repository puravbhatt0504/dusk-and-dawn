-- M45Check (PLAN.md M45): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). On Levels 5 and 6 it stands in the exit before the seals are lit and
-- expects no level complete, then lights them and expects one. Prints one PASS or FAIL line per
-- check, then "done". About 40 seconds. Uses the Studio-only TestGoToLevel and TestLatch.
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
	print(string.format("[M45Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end

local got = {} -- every Notify heard: { kind, text, level }
local conn = remotes.Notify.OnClientEvent:Connect(function(kind, data)
	local t = if type(data) == "table" then data else {}
	table.insert(got, { kind = kind, text = tostring(t.text), level = t.level })
end)
local function heard(kind, text, from, seconds)
	local t = os.clock()
	repeat
		for i = from + 1, #got do
			if got[i].kind == kind and (text == nil or got[i].text == text) then
				return got[i]
			end
		end
		task.wait(0.05)
	until os.clock() - t > seconds
	return nil
end

-- Out of the exit, into it (a fresh touch), then back to where the level started, so no stray
-- touch lands while the next check waits (on Level 5 a walk inside the exit did, early).
local function touchExit(exit, home)
	player.Character:PivotTo(CFrame.new(exit.Position + Vector3.new(0, 30, 0)))
	task.wait(0.2)
	player.Character:PivotTo(CFrame.new(exit.Position))
	player.Character.Humanoid:MoveTo(exit.Position + Vector3.new(0, -3, 3))
	task.wait(1)
	player.Character:PivotTo(home)
	player.Character.Humanoid:MoveTo(home.Position)
end

for _, n in { 5, 6 } do
	local folder = workspace.Levels["Level" .. n]
	local exit = folder.ExitPortal
	local gate = folder:FindFirstChild("SealGate_A", true)
	remotes.TestGoToLevel:FireServer(n)
	heard("Toast", Shared.sealText("", nil), #got, 5) -- the arrival is over
	local gateY = gate.Position.Y
	local home = player.Character:GetPivot()

	-- 1. No seal lit: the exit says so and the level does not end.
	local mark = #got
	touchExit(exit, home)
	local toast = heard("Toast", "Light every seal first (0/3)", mark, 2)
	task.wait(1)
	report("L" .. n .. " locked, 0 seals", toast and not heard("LevelComplete", nil, mark, 0) and ReplicatedStorage:GetAttribute("Level") == n,
		string.format("toast %s, Level %s, gate A y %.1f", tostring(toast ~= nil), tostring(ReplicatedStorage:GetAttribute("Level")), gateY))

	-- 2. Two seals lit: still locked.
	remotes.TestLatch:FireServer("L" .. n .. "_SealA")
	remotes.TestLatch:FireServer("L" .. n .. "_SealB")
	task.wait(Shared.C.ToastSeconds + 0.5)
	mark = #got
	touchExit(exit, home)
	toast = heard("Toast", "Light every seal first (2/3)", mark, 2)
	task.wait(1)
	report("L" .. n .. " locked, 2 seals", toast and not heard("LevelComplete", nil, mark, 0), "toast " .. tostring(toast ~= nil))

	-- 3. All three: the gate has sunk and the exit ends the level.
	remotes.TestLatch:FireServer("L" .. n .. "_SealC")
	task.wait(3)
	mark = #got
	touchExit(exit, home)
	local done = heard("LevelComplete", nil, mark, 3)
	report("L" .. n .. " open, 3 seals", done and done.level == n and gate.Position.Y < gateY - 10,
		string.format("LevelComplete %s, gate A y %.1f -> %.1f", tostring(done and done.level), gateY, gate.Position.Y))
end

conn:Disconnect()
print(string.format("[M45Check] done: %d failed", failed))
