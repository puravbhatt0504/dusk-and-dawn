-- M5Check: NOT a game script. Press Play, then paste the whole file into Studio's Command
-- Bar (it runs on the client) and press Enter. It runs the milestone M5 checks from PLAN.md
-- (level flow: exit, level complete, goToLevel, resetLevel, toast) on Level 1 and prints
-- one line per check. About 25 seconds. With two players (Test tab: server and 2 clients)
-- run it in one client window only; the echo and drawbridge checks are skipped (SKIP).
-- It moves the character from place to place itself; it does not play the level. Playing
-- Level 1 from the spawn to the exit, solo and duo, is done by hand (level document, 12).
-- Not checked here (read it in the Output): the server prints no "[GameServer] builder
-- error" that names Level1, one "[Level] level 1 complete" line, and one warning
-- "no folder in Workspace.Levels has LevelIndex = 99" (the last check asks for it).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(ReplicatedStorage.Shared).C
local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local humanoid = player.Character.Humanoid
local remotes = ReplicatedStorage.Remotes
local toast = player.PlayerGui.HUD.Toast
local echoFolder = workspace.Echoes
local level1 = workspace.Levels.Level1
local level2 = nil
for _, folder in workspace.Levels:GetChildren() do
	if folder:GetAttribute("LevelIndex") == 2 then
		level2 = folder
	end
end
local start1, start2 = level1.CP0_Pad, level2.CP0_Pad
local bridge, exit = level1.Drawbridge, level1.ExitPortal

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M5Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function skip(name, why)
	print(string.format("[M5Check] SKIP  %s  %s", name, why))
end

local function levelNow()
	return ReplicatedStorage:GetAttribute("Level")
end
local function order()
	return player:GetAttribute("CheckpointOrder")
end
local function world()
	return tostring(player:GetAttribute("World"))
end
local function press()
	player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
end
local function goTo(wanted)
	if world() ~= wanted then
		press()
		task.wait(1.2)
	end
end
local function flat(a, b)
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end
-- Drop the character onto a part.
local function standAt(part)
	root.CFrame = CFrame.new(part.Position + Vector3.new(0, 6, 0))
	task.wait(1.2)
end
-- Is every player's character standing by this pad?
local function allAt(pad)
	for _, other in Players:GetPlayers() do
		local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if not otherRoot or flat(otherRoot.Position, pad.Position) > 6 or math.abs(otherRoot.Position.Y - pad.Position.Y) > 10 then
			return false
		end
	end
	return true
end
local function yes(value)
	return if value then "yes" else "no"
end

local completes = 0
local notifyConnection = remotes.Notify.OnClientEvent:Connect(function(kind)
	if kind == "LevelComplete" then
		completes += 1
	end
end)
local toastTexts = {}
local toastConnection = toast:GetPropertyChangedSignal("Text"):Connect(function()
	table.insert(toastTexts, toast.Text)
end)

-- Not a fresh session? Ask the server (Studio-only remote) for Level 1 again.
if levelNow() ~= 1 or order() ~= 0 then
	remotes.TestGoToLevel:FireServer(1)
	task.wait(1.5)
end
local solo = ReplicatedStorage:GetAttribute("Mode") == "Solo"

-- 1. The server starts on Level 1, with a ranked run and everyone on its first checkpoint.
report(
	"start on Level 1",
	levelNow() == 1
		and order() == 0
		and allAt(start1)
		and ReplicatedStorage:GetAttribute("RunRanked") == true
		and typeof(ReplicatedStorage:GetAttribute("RunStart")) == "number"
		and typeof(ReplicatedStorage:GetAttribute("LevelStart")) == "number"
		and player:GetAttribute("FreeHints") == 1,
	string.format(
		"Level %s, checkpoint %s, everyone on CP0_Pad %s, RunRanked %s, FreeHints %s",
		tostring(levelNow()),
		tostring(order()),
		yes(allAt(start1)),
		tostring(ReplicatedStorage:GetAttribute("RunRanked")),
		tostring(player:GetAttribute("FreeHints"))
	)
)

-- 2. A new checkpoint shows the toast "Checkpoint".
goTo("Day")
root.CFrame = CFrame.new(level1.CP1_Pad.Position + Vector3.new(0, 4, 0))
task.wait(0.8)
report(
	"checkpoint toast",
	order() == 1 and toast.Visible and toast.Text == "Checkpoint",
	string.format("checkpoint %s, toast visible %s, text '%s'", tostring(order()), yes(toast.Visible), toast.Text)
)

-- 3. Solo: Day plate, switch (the echo holds it), Night plate: the drawbridge rises and stays up.
if solo then
	standAt(level1.PlateGate_Day)
	press()
	task.wait(0.6)
	standAt(level1.PlateGate_Night)
	task.wait(1.6) -- with standAt's wait: 2.8 s since the second plate, the bridge needs 2
	local raised = bridge.Position.Y
	standAt(level1.CP3_Pad)
	report(
		"drawbridge rises and latches",
		math.abs(raised - 10.5) < 0.1 and math.abs(bridge.Position.Y - 10.5) < 0.1,
		string.format("deck y %.2f with both plates held, %.2f after stepping off (wanted 10.50)", raised, bridge.Position.Y)
	)
else
	skip("drawbridge rises and latches", "two players: no echo to hold the first plate")
end

-- 4. Touching the exit: one "level complete", then everyone on Level 2's first checkpoint
-- within 3 seconds, no echo left, checkpoint back to 0.
local echoesBefore = #echoFolder:GetChildren()
local levelStartBefore = ReplicatedStorage:GetAttribute("LevelStart")
local entered = os.clock()
root.CFrame = CFrame.new(exit.Position + Vector3.new(0, -1, 0))
humanoid:MoveTo(exit.Position + Vector3.new(0, -4, 3)) -- a few steps inside the portal
local arrived = nil
while os.clock() - entered < 5 do
	if levelNow() == 2 and allAt(start2) then
		arrived = os.clock() - entered
		break
	end
	task.wait()
end
humanoid:MoveTo(root.Position) -- stop walking towards the portal
task.wait(1)
local bannerSeen = table.find(toastTexts, "Level 1 complete!") ~= nil
local arrivedText = if arrived then string.format("%.2f", arrived) else "never"
report(
	"exit moves the team to Level 2",
	arrived ~= nil and arrived <= 3 and completes == 1 and bannerSeen,
	string.format(
		"arrived after %s s (limit 3), 'level complete' messages %d (wanted 1), banner text seen %s",
		arrivedText,
		completes,
		yes(bannerSeen)
	)
)
report(
	"fresh start on Level 2",
	levelNow() == 2
		and order() == 0
		and world() == "Day"
		and #echoFolder:GetChildren() == 0
		and ReplicatedStorage:GetAttribute("LevelStart") > levelStartBefore,
	string.format(
		"Level %s, checkpoint %s, world %s, echoes %d (before the exit: %d), LevelStart moved on %s",
		tostring(levelNow()),
		tostring(order()),
		world(),
		#echoFolder:GetChildren(),
		echoesBefore,
		yes(ReplicatedStorage:GetAttribute("LevelStart") > levelStartBefore)
	)
)

-- 5. A checkpoint of a level that is not being played does nothing.
standAt(level1.CP2_Pad)
report("other level's checkpoint ignored", order() == 0, string.format("checkpoint %s after standing on Level 1's CP2_Pad", tostring(order())))

-- 6. Going back to Level 1 resets it: drawbridge down and unlatched, plates unpressed.
remotes.TestGoToLevel:FireServer(1)
task.wait(1.5)
local backOnStart = levelNow() == 1 and allAt(start1) and order() == 0
if solo then
	task.wait(1.5)
	report(
		"Level 1 is reset",
		backOnStart
			and math.abs(bridge.Position.Y - -14.5) < 0.1
			and level1.PlateGate_Day:GetAttribute("Pressed") == false
			and level1.PlateGate_Night:GetAttribute("Pressed") == false,
		string.format(
			"Level %s, on CP0_Pad %s, deck y %.2f (wanted -14.50), plates pressed %s / %s",
			tostring(levelNow()),
			yes(allAt(start1)),
			bridge.Position.Y,
			tostring(level1.PlateGate_Day:GetAttribute("Pressed")),
			tostring(level1.PlateGate_Night:GetAttribute("Pressed"))
		)
	)
else
	report("back on Level 1", backOnStart, string.format("Level %s, everyone on CP0_Pad %s", tostring(levelNow()), yes(allAt(start1))))
	skip("Level 1 is reset", "two players: the drawbridge was never raised")
end

-- 7. A level that does not exist changes nothing (the server prints a warning).
remotes.TestGoToLevel:FireServer(99)
task.wait(1)
report("missing level refused", levelNow() == 1 and allAt(start1), string.format("Level %s after asking for 99", tostring(levelNow())))

notifyConnection:Disconnect()
toastConnection:Disconnect()
print(string.format("[M5Check] done: %d failed", failed))
