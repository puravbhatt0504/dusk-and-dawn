-- M29DuoCheck (PLAN.md M29): Test -> Clients and Servers with 2 players, then paste the whole
-- file into the SERVER window's Command Bar. Moves the characters itself. Prints PASS or FAIL
-- per line, then "done". About 15 seconds.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local pad = workspace.Lobby.DuoPad
local spawnPad = workspace.Lobby.LobbySpawn

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M29DuoCheck] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function put(player, at)
	player.Character:PivotTo(CFrame.new(at))
end
local function flat(a, b)
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end
local list = Players:GetPlayers()
assert(#list == 2, "start 2 players (Clients and Servers)")
local a, b = list[1], list[2]

-- Start from the lobby (a fresh test session), both off the pad.
put(a, spawnPad.Position + Vector3.new(-3, 4, 0))
put(b, spawnPad.Position + Vector3.new(3, 4, 0))
task.wait(1)
report("both in the lobby", RS:GetAttribute("Phase") == "Lobby" and RS:GetAttribute("Mode") == "Duo", string.format("Phase %s, Mode %s", tostring(RS:GetAttribute("Phase")), tostring(RS:GetAttribute("Mode"))))

-- One player alone on the Duo pad never starts.
put(a, pad.Position + Vector3.new(-3, 4, 0))
task.wait(6.5)
report("one on the Duo pad waits", RS:GetAttribute("Phase") == "Lobby", "Phase " .. tostring(RS:GetAttribute("Phase")) .. " after 6.5 s")

-- The second joins: the run starts after about 5 s, both on Level 1's first pad.
put(b, pad.Position + Vector3.new(3, 4, 0))
local t = os.clock()
while RS:GetAttribute("Phase") ~= "Run" and os.clock() - t < 10 do
	task.wait(0.1)
end
local took = os.clock() - t
task.wait(1.5)
local cp0 = workspace.Levels.Level1.CP0_Pad
local da = flat(a.Character:GetPivot().Position, cp0.Position)
local db = flat(b.Character:GetPivot().Position, cp0.Position)
report("two on the Duo pad start a duo run", RS:GetAttribute("Phase") == "Run" and took > 4.5 and took < 6.5 and RS:GetAttribute("Mode") == "Duo"
	and RS:GetAttribute("RunRanked") == true and RS:GetAttribute("Level") == 1 and da < 8 and db < 8,
	string.format("started after %.1f s, Mode %s, ranked %s, %.1f and %.1f studs from CP0_Pad", took, tostring(RS:GetAttribute("Mode")),
		tostring(RS:GetAttribute("RunRanked")), da, db))
print(string.format("[M29DuoCheck] done: %d failed", failed))
