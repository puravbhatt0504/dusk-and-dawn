-- M29Check (PLAN.md M29): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). Checks the lobby in Studio, where a pad starts the run in this server.
-- Prints one PASS or FAIL line per check, then "done". About 30 seconds.
-- ponytail: the teleports to and from reserved servers only run in a published game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local lobby = workspace.Lobby
local spawnPad, soloPad = lobby.LobbySpawn, lobby.SoloPad

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M29Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function root()
	return player.Character.HumanoidRootPart
end
local function flat(a, b)
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end
local function phase()
	return tostring(ReplicatedStorage:GetAttribute("Phase"))
end
local function standOn(part)
	root().CFrame = CFrame.new(part.Position + Vector3.new(0, 4, 0))
end
local function waitFor(test, seconds)
	local t = os.clock()
	while not test() and os.clock() - t < seconds do
		task.wait(0.1)
	end
	return test()
end

-- Start from the lobby (a run left over from an earlier check goes back first).
remotes.RequestLobby:FireServer()
waitFor(function()
	return phase() == "Lobby" and flat(root().Position, spawnPad.Position) < 8
end, 3)
report("start in the lobby", phase() == "Lobby" and flat(root().Position, spawnPad.Position) < 8,
	string.format("Phase %s, %.1f studs from LobbySpawn", phase(), flat(root().Position, spawnPad.Position)))

local world = player:GetAttribute("World")
player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
task.wait(1)
report("no switching in the lobby", player:GetAttribute("World") == world, string.format("World %s -> %s", tostring(world), tostring(player:GetAttribute("World"))))

remotes.RequestLevel:FireServer(1)
task.wait(3.5)
report("Level Select refused in the lobby", phase() == "Lobby", "Phase " .. phase())

root().CFrame = CFrame.new(spawnPad.Position + Vector3.new(30, -60, 0))
local back = waitFor(function()
	return flat(root().Position, spawnPad.Position) < 8 and root().Position.Y > -5
end, 4)
report("KillY respawns in the lobby", back, string.format("%.1f studs from LobbySpawn", flat(root().Position, spawnPad.Position)))

standOn(soloPad)
task.wait(2)
standOn(spawnPad)
task.wait(5)
report("stepping off cancels", phase() == "Lobby", "Phase " .. phase() .. " 5 s after leaving the pad at 2 s")

standOn(soloPad)
local started = waitFor(function()
	return phase() == "Run"
end, 8)
task.wait(1.5)
local cp0 = workspace.Levels.Level1.CP0_Pad
report("Solo pad starts the run", started and ReplicatedStorage:GetAttribute("Level") == 1 and flat(root().Position, cp0.Position) < 8
	and ReplicatedStorage:GetAttribute("RunRanked") == true,
	string.format("Phase %s, Level %s, %.1f studs from CP0_Pad, ranked %s", phase(), tostring(ReplicatedStorage:GetAttribute("Level")),
		flat(root().Position, cp0.Position), tostring(ReplicatedStorage:GetAttribute("RunRanked"))))

remotes.RequestLobby:FireServer()
local home = waitFor(function()
	return phase() == "Lobby" and flat(root().Position, spawnPad.Position) < 8
end, 4)
report("Menu Lobby goes back", home, string.format("Phase %s, %.1f studs from LobbySpawn", phase(), flat(root().Position, spawnPad.Position)))
print(string.format("[M29Check] done: %d failed", failed))
