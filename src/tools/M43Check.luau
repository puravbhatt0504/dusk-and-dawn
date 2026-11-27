-- M43Check (PLAN.md M43): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). Races four times against a fake rival through the Studio-only
-- TestPvp remote, in this server. Prints one PASS or FAIL line per check, then "done". About 2 minutes.
-- ponytail: the teleports, MemoryStore and MessagingService only run in a published game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local test = remotes.TestPvp
local hud = player.PlayerGui.HUD
local lobby = workspace.Lobby

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M43Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function root()
	return player.Character.HumanoidRootPart
end
local function attr(name)
	return ReplicatedStorage:GetAttribute(name)
end
local function waitFor(check, seconds)
	local t = os.clock()
	while not check() and os.clock() - t < seconds do
		task.wait(0.1)
	end
	return check()
end
local queueState, rival, result = nil, nil, nil
local conn = remotes.Notify.OnClientEvent:Connect(function(kind, data)
	if kind == "PvpQueue" then
		queueState, rival = data.state, data.rival
	elseif kind == "PvpResult" then
		result = data
	end
end)
local function toLobby()
	remotes.RequestLobby:FireServer()
	waitFor(function()
		return attr("Phase") == "Lobby" and attr("PvpRace") == nil
	end, 5)
	task.wait(1)
end
-- Queue a fake rival, stand on the Random pad, walk off once searching, wait for the race.
local function race(fakeId)
	toLobby()
	queueState, rival, result = nil, nil, nil
	test:InvokeServer("Queue", fakeId, 1000, 2)
	root().CFrame = CFrame.new(lobby.PvpRandomPad.Position + Vector3.new(0, 4, 0))
	local searching = waitFor(function()
		return queueState == "Searching" or queueState == "Found"
	end, 8)
	root().CFrame = CFrame.new(lobby.LobbySpawn.Position + Vector3.new(0, 4, 0))
	local found = waitFor(function()
		return queueState == "Found"
	end, 5)
	local started = waitFor(function()
		return attr("PvpRace") ~= nil and attr("PvpState") == "Waiting" and attr("Level") == 2
	end, 6)
	task.wait(1)
	return searching, found, started
end
local function go()
	test:InvokeServer("Rival", "ready")
	waitFor(function()
		return attr("PvpState") == "Countdown"
	end, 3)
	waitFor(function()
		return attr("PvpState") == "Racing"
	end, 8)
	task.wait(0.5)
end
local function gotResult(seconds)
	return waitFor(function()
		return result ~= nil
	end, seconds)
end

report("selfTest", test:InvokeServer("SelfTest") == true, "TestPvp SelfTest")

local board = workspace:FindFirstChild("Boards") and workspace.Boards:FindFirstChild("PvpBoard")
local listText = board and board.SurfaceGui.List.Text or ""
report("lobby", lobby:FindFirstChild("PvpFriendPad") and lobby:FindFirstChild("PvpRandomPad") and lobby:FindFirstChild("PvpFriendSign")
	and lobby:FindFirstChild("PvpRandomSign") and string.sub(listText, 1, 11) == "PvP ratings",
	"pads, signs, board List starts " .. string.format("%q", string.sub(listText, 1, 11)))

-- 1. A race won at the exit.
local searching, found, started = race(-1)
report("queue", searching and found and rival == "Rival" and started and root().Anchored,
	string.format("searching %s, found %s (rival %s), race %s, Level %s, state %s, anchored %s", tostring(searching), tostring(found),
		tostring(rival), tostring(attr("PvpRace") ~= nil), tostring(attr("Level")), tostring(attr("PvpState")), tostring(root().Anchored)))
local world = player:GetAttribute("World")
test:InvokeServer("Rival", "ready")
local counting = waitFor(function()
	return attr("PvpState") == "Countdown"
end, 2)
local ahead = (attr("PvpStartAt") or 0) - workspace:GetServerTimeNow()
player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
task.wait(1)
report("countdown", counting and ahead >= 3.5 and ahead <= 6 and player:GetAttribute("World") == world,
	string.format("state %s, GO in %.1f s, World %s -> %s", tostring(attr("PvpState")), ahead, tostring(world), tostring(player:GetAttribute("World"))))
local startAt = attr("PvpStartAt") or 0
waitFor(function()
	return workspace:GetServerTimeNow() > startAt + 1
end, 8)
report("go", attr("PvpState") == "Racing" and attr("RunStart") == startAt and not root().Anchored and hud.PvpBar.Visible,
	string.format("state %s, RunStart = PvpStartAt %s, anchored %s, bar %s", tostring(attr("PvpState")), tostring(attr("RunStart") == startAt),
		tostring(root().Anchored), tostring(hud.PvpBar.Visible)))
test:InvokeServer("Rival", "progress", 0.5)
local moved = waitFor(function()
	return attr("PvpRivalProgress") == 0.5 and hud.PvpBar.Rival.Track.Fill.Size.X.Scale == 0.5
end, 2)
report("rival bar", moved, string.format("PvpRivalProgress %s, fill %.2f, %s", tostring(attr("PvpRivalProgress")),
	hud.PvpBar.Rival.Track.Fill.Size.X.Scale, hud.PvpBar.Rival.Percent.Text))
local exit
for _, part in CollectionService:GetTagged("Exit") do
	if part:IsDescendantOf(workspace.Levels.Level2) then
		exit = part
	end
end
root().CFrame = CFrame.new(exit.Position)
player.Character.Humanoid:MoveTo(exit.Position + Vector3.new(0, -3, 3))
gotResult(4)
task.wait(0.5)
report("win", result and result.outcome == "Won" and result.rating == 1016 and result.change == 16 and player:GetAttribute("PvpRating") == 1016
	and hud.PvpResult.Visible and hud.PvpResult.Title.Text == "You win!",
	string.format("%s, rating %s (%s), PvpRating %s, panel %s %q", tostring(result and result.outcome), tostring(result and result.rating),
		tostring(result and result.change), tostring(player:GetAttribute("PvpRating")), tostring(hud.PvpResult.Visible), hud.PvpResult.Title.Text))

-- 2. A race lost: the rival finishes first.
race(-2)
go()
test:InvokeServer("Rival", "finish", 60000)
gotResult(3)
report("loss", result and result.outcome == "Lost" and result.rating == 999 and result.rivalMs == 60000,
	string.format("%s, rating %s (%s), rival %s ms", tostring(result and result.outcome), tostring(result and result.rating),
		tostring(result and result.change), tostring(result and result.rivalMs)))

-- 3. The rival leaves after GO.
race(-3)
go()
test:InvokeServer("Rival", "quit")
gotResult(3)
report("rival left", result and result.outcome == "Won" and result.reason == "Left",
	string.format("%s (%s), rating %s", tostring(result and result.outcome), tostring(result and result.reason), tostring(result and result.rating)))

-- 4. The rival never gets ready.
local before = player:GetAttribute("PvpRating")
test:InvokeServer("WaitMax", 5)
race(-4)
gotResult(8)
report("no show", result and result.outcome == "Cancelled" and player:GetAttribute("PvpRating") == before,
	string.format("%s (%s), PvpRating %s -> %s", tostring(result and result.outcome), tostring(result and result.reason), tostring(before),
		tostring(player:GetAttribute("PvpRating"))))
test:InvokeServer("WaitMax", 60)

-- 5. Cancel while searching.
toLobby()
queueState = nil
root().CFrame = CFrame.new(lobby.PvpRandomPad.Position + Vector3.new(0, 4, 0))
local queuedOk = waitFor(function()
	return queueState == "Searching"
end, 8)
root().CFrame = CFrame.new(lobby.LobbySpawn.Position + Vector3.new(0, 4, 0))
remotes.PvpCancel:FireServer()
waitFor(function()
	return queueState == "Off"
end, 3)
report("cancel", queuedOk and queueState == "Off" and test:InvokeServer("Queued", player.UserId) == false and not hud.PvpQueue.Visible,
	string.format("searching %s, state %s, queued %s, banner %s", tostring(queuedOk), tostring(queueState),
		tostring(test:InvokeServer("Queued", player.UserId)), tostring(hud.PvpQueue.Visible)))

conn:Disconnect()
print(string.format("[M43Check] done: %d failed", failed))
