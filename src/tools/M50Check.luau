-- M50Check (PLAN.md M50): press Play (1 player, the place has Workspace.Lobby and was built with
-- BuildTutorial), then paste the whole file into the Command Bar (it runs on the client).
-- The tutorial: it starts from the Solo pad for a player without tutorialDone, its signs and
-- the Controls card follow the device, the card fits a 667 x 375 phone and never covers the
-- Menu's Close, the hint is free, the practice shard is not saved, the lantern exit and the
-- Skip both end it on Level 1 with tutorialDone saved, a player with it done starts on
-- Level 1, the Menu's Tutorial replays it. Moves the character by script; about 90 seconds.
-- Studio Play writes the real save: the saved tutorialDone is put back at the end (Studio-only
-- TestTutorial). Prints one PASS or FAIL line per check, then "done: N failed".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local C = Shared.C
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local testTutorial = remotes.TestTutorial
local tutorialRemote = remotes.Tutorial
local hud = player.PlayerGui.HUD

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M50Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function root(): BasePart
	return player.Character:WaitForChild("HumanoidRootPart") :: BasePart
end
local function level()
	return ReplicatedStorage:GetAttribute("Level")
end
local function waitFor(seconds, test)
	local stop = os.clock() + seconds
	while os.clock() < stop do
		if test() then
			return true
		end
		task.wait(0.2)
	end
	return test()
end
local function toLobby()
	if ReplicatedStorage:GetAttribute("Phase") ~= "Lobby" then
		remotes.RequestLobby:FireServer()
		waitFor(6, function()
			return ReplicatedStorage:GetAttribute("Phase") == "Lobby"
		end)
	end
	task.wait(1)
end
-- Stand on the Solo pad until the run starts; returns the level it started on.
local function soloStart()
	local pad = workspace.Lobby.SoloPad
	root().CFrame = pad.CFrame + Vector3.new(0, 3.5, 0)
	waitFor(C.LobbyCountdown + 4, function()
		return ReplicatedStorage:GetAttribute("Phase") == "Run"
	end)
	task.wait(1.5)
	return level()
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "tutorialSign, inputKind, controlRows")

local folder
for _, f in workspace.Levels:GetChildren() do
	if f:GetAttribute("LevelIndex") == C.TutorialLevel then
		folder = f
	end
end
local signs = 0
for _, sign in folder and folder:GetDescendants() or {} do
	signs += if sign:GetAttribute("Station") ~= nil then 1 else 0
end
report("Tutorial folder", folder ~= nil and signs == 13, string.format("LevelIndex %d, %d signs (13 wanted)", C.TutorialLevel, signs))

local original = testTutorial:InvokeServer(nil)
report("saved tutorialDone read", original ~= nil, "was " .. tostring(original))
if original == nil or not folder then
	print("[M50Check] stopped: no loaded save (API access off?) or no Tutorial folder (run BuildTutorial)")
	print(string.format("[M50Check] done: %d failed", failed))
	return
end

-- 1. A new player: the Solo pad starts the tutorial, the Controls card shows, no timer, a Skip.
toLobby()
testTutorial:InvokeServer(false)
report("new player: Solo starts the tutorial", soloStart() == C.TutorialLevel, "Level " .. tostring(level()))
local card = hud:FindFirstChild("ControlsCard")
report("Controls card shows", card ~= nil and waitFor(3, function()
	return card.Visible
end), "visible " .. tostring(card and card.Visible))
if not card then
	testTutorial:InvokeServer(original)
	print("[M50Check] stopped: no HUD.ControlsCard (install the M50 HUDClient)")
	print(string.format("[M50Check] done: %d failed", failed))
	return
end
report("timer hidden, Skip shown", not hud.Timer.Visible and hud.SkipTutorial.Visible, string.format("timer %s, skip %s", tostring(hud.Timer.Visible), tostring(hud.SkipTutorial.Visible)))

-- 2. Signs and the card follow the device (TestInput stands in).
local sign1
for _, sign in folder:GetDescendants() do
	if sign:GetAttribute("Station") == 1 then
		sign1 = sign:FindFirstChildWhichIsA("TextLabel", true)
	end
end
for kind, wanted in { Keyboard = "Press E", Touch = "Tap Switch", Gamepad = "Press Y" } do
	player:SetAttribute("TestInput", kind)
	task.wait(0.3)
	local title = card.Title.Text
	local ctrl = false -- M53: the PC card has the Ctrl row, the others do not
	for _, label in card:GetChildren() do
		ctrl = ctrl or (label:IsA("TextLabel") and label.Visible and label.Text == "Ctrl")
	end
	report("Ctrl row only on the PC card (" .. kind .. ")", ctrl == (kind == "Keyboard"), "Ctrl row " .. tostring(ctrl))
	report("sign 1 and card for " .. kind, string.find(sign1.Text, wanted, 1, true) ~= nil and string.find(title, ({ Keyboard = "computer", Touch = "phone", Gamepad = "controller" })[kind], 1, true) ~= nil, title)
end

-- 3. On a 667 x 375 phone the card fits with 12 to spare; the Menu hides it (its Close stays clear).
player:SetAttribute("TestViewport", Vector2.new(667, 375))
task.wait(0.3)
local scale = card.UIScale.Scale
report("card fits 667 x 375", 620 * scale + 24 <= 667.01 and 340 * scale + 24 <= 375.01, string.format("scale %.3f", scale))
player:SetAttribute("TestMenu", "Levels")
task.wait(0.5)
report("Menu open hides the card", not card.Visible and hud.Menu.Visible, "card " .. tostring(card.Visible))
player:SetAttribute("TestMenu", "Close")
player:SetAttribute("TestViewport", nil)
player:SetAttribute("TestInput", nil)

-- 4. The hint is free here; the practice shard is not saved.
local free = player:GetAttribute("FreeHints")
remotes.RequestHint:FireServer()
task.wait(1)
report("hint free in the tutorial", player:GetAttribute("FreeHints") == free, "FreeHints " .. tostring(free) .. " -> " .. tostring(player:GetAttribute("FreeHints")))
local shards = player:GetAttribute("Shards")
root().CFrame = CFrame.new(folder.StarShard_T.Position)
task.wait(1)
report("practice shard not saved", player:GetAttribute("Shards") == shards and not string.find(shards or "", "T", 1, true), "Shards " .. tostring(player:GetAttribute("Shards")))

-- 5. The lantern into the exit ends it: Level 1, tutorialDone saved.
local stand = folder.P13
root().CFrame = CFrame.new(stand.Position + Vector3.new(0, 2, 5))
task.wait(0.8)
local prompt = stand:FindFirstChildOfClass("ProximityPrompt")
prompt:InputHoldBegin()
task.wait(0.1)
prompt:InputHoldEnd()
local holding = waitFor(2, function()
	return player:GetAttribute("HoldingLantern") == true
end)
report("lantern taken", holding, "HoldingLantern " .. tostring(player:GetAttribute("HoldingLantern")))
local exit = folder.ExitPortal
root().CFrame = CFrame.new(exit.Position - Vector3.new(6, 1, 0))
task.wait(0.3)
player.Character.Humanoid:MoveTo(exit.Position + Vector3.new(4, -1, 0))
local ended = waitFor(8, function()
	return level() == 1
end)
report("exit ends it on Level 1", ended, "Level " .. tostring(level()))
report("tutorialDone saved", testTutorial:InvokeServer(nil) == true and player:GetAttribute("TutorialDone") == true, tostring(player:GetAttribute("TutorialDone")))

-- 6. Done: the Solo pad starts on Level 1.
toLobby()
report("done player: Solo starts Level 1", soloStart() == 1, "Level " .. tostring(level()))

-- 7. The Menu's Tutorial in a run moves the team there; Skip brings it back to that level.
tutorialRemote:FireServer("Play")
report("Menu Tutorial in a run", waitFor(C.MoveDelay + 3, function()
	return level() == C.TutorialLevel
end), "Level " .. tostring(level()))
task.wait(1)
tutorialRemote:FireServer("Skip")
report("Skip goes back to Level 1", waitFor(6, function()
	return level() == 1
end), "Level " .. tostring(level()))

-- 8. A new player's Skip (solo: one vote is everyone) ends it with tutorialDone saved.
toLobby()
testTutorial:InvokeServer(false)
soloStart()
tutorialRemote:FireServer("Skip")
local skipped = waitFor(6, function()
	return level() == 1
end)
report("Skip ends it", skipped and testTutorial:InvokeServer(nil) == true, "Level " .. tostring(level()) .. ", done " .. tostring(player:GetAttribute("TutorialDone")))

-- 9. The Menu's Tutorial in the lobby marks it to play on the next start.
toLobby()
tutorialRemote:FireServer("Play")
task.wait(1)
report("Menu Tutorial in the lobby", testTutorial:InvokeServer(nil) == false, "done " .. tostring(player:GetAttribute("TutorialDone")))

testTutorial:InvokeServer(original)
report("saved tutorialDone put back", testTutorial:InvokeServer(nil) == original, tostring(original))
print(string.format("[M50Check] done: %d failed", failed))
