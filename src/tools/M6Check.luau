-- M6Check: NOT a game script. Press Play, then paste the whole file into Studio's Command
-- Bar (it runs on the client) and press Enter. It runs the milestone M6 checks (PLAN.md
-- startSweepers; design/levels/level-2-sleeping-sentries.md, section 12) on Level 2 and
-- prints one line per check. About 70 seconds. It works with one player or two (run it in
-- one client window only).
-- It moves the character from place to place itself; it does not play the level. Playing
-- Level 2 from start to exit, the jump counts and the shard hop are done by hand.
-- Not checked here (read it in the Output): the server prints no "[GameServer] builder
-- error" that names Level2.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local humanoid = player.Character.Humanoid
local remotes = ReplicatedStorage.Remotes
local level2, level3 = nil, nil
for _, folder in workspace.Levels:GetChildren() do
	if folder:GetAttribute("LevelIndex") == 2 then
		level2 = folder
	elseif folder:GetAttribute("LevelIndex") == 3 then
		level3 = folder
	end
end
local sweeper = level2.Sweeper_S1
local pivot, beam = sweeper.Pivot, sweeper.Beam
local sunBridge, moonBridge = level2.SundialBridge, level2.MoonBridge

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M6Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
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
-- Drop the character onto a part, `dx` studs east of its centre.
local function standAt(part, dx)
	root.CFrame = CFrame.new(part.Position + Vector3.new(dx or 0, 6, 0))
	task.wait(1.2)
end
local function yes(value)
	return if value then "yes" else "no"
end
-- How far the beam has swung from pointing south, in degrees.
local function beamAngle()
	local direction = beam.Position - pivot.Position
	return math.deg(math.atan2(direction.X, direction.Z))
end
-- A bridge is open when it lies flat at y -0.5, turned to lie east-west.
local function bridgeOpen(bridge)
	return math.abs(bridge.Position.Y - -0.5) < 0.1 and math.abs(bridge.CFrame.LookVector.X) > 0.99
end
local function bridgeAtRest(bridge)
	return math.abs(bridge.Position.Y - -14.5) < 0.1 and math.abs(bridge.CFrame.LookVector.Z) > 0.99
end

local respawns = 0
local notifyConnection = remotes.Notify.OnClientEvent:Connect(function(kind)
	if kind == "Respawn" then
		respawns += 1
	end
end)

-- A fresh Level 2, asked for through the Studio-only remote.
remotes.TestGoToLevel:FireServer(2)
task.wait(1.5)
report(
	"start on Level 2",
	levelNow() == 2 and order() == 0 and flat(root.Position, level2.CP0_Pad.Position) < 6 and world() == "Day",
	string.format("Level %s, checkpoint %s, world %s", tostring(levelNow()), tostring(order()), world())
)

-- 1. The sentry swings 60 degrees each way, following the server clock (S1: 120 degrees, 8 s).
local degrees, sweepTime = sweeper:GetAttribute("SweepDegrees"), sweeper:GetAttribute("SweepTime")
local widest, errorSum, samples = 0, 0, 0
local sweepStarted = os.clock()
while os.clock() - sweepStarted < sweepTime + 0.5 do
	local angle = beamAngle()
	local expected = degrees / 2 * math.sin(2 * math.pi * workspace:GetServerTimeNow() / sweepTime)
	widest = math.max(widest, math.abs(angle))
	errorSum += math.abs(angle - expected)
	samples += 1
	task.wait()
end
report(
	"sentry sweep",
	widest > degrees / 2 - 3 and widest < degrees / 2 + 1 and errorSum / samples < 12,
	string.format("widest swing %.1f degrees (wanted %d), average distance from the formula %.1f degrees (limit 12)", widest, degrees / 2, errorSum / samples)
)

-- 2. Standing still in the beam's path in Day: sent back. The same in Night: nothing.
local inPath = CFrame.new(pivot.Position + Vector3.new(0, 1, 5))
goTo("Day")
respawns = 0
root.CFrame = inPath
local waited = os.clock()
while respawns == 0 and os.clock() - waited < sweepTime do
	task.wait()
end
task.wait(1.5)
report(
	"Day beam sends you back",
	respawns >= 1 and flat(root.Position, level2.CP0_Pad.Position) < 6,
	string.format("%d respawn(s) while standing still in the beam's path, back on CP0_Pad %s", respawns, yes(flat(root.Position, level2.CP0_Pad.Position) < 6))
)
goTo("Night")
respawns = 0
root.CFrame = inPath
task.wait(sweepTime / 2 + 1) -- the beam passes this spot once every half SweepTime
report("Night player ignores the beam", respawns == 0, string.format("%d respawn(s) in %.0f s in the beam's path (wanted 0)", respawns, sweepTime / 2 + 1))

-- 3. Thorns: harmless in Day, a hazard in Night. Checkpoint 1 first, so the respawn lands there.
goTo("Day")
standAt(level2.CP1_Pad)
respawns = 0
standAt(level2.ThornField_1)
task.wait(1)
local dayRespawns = respawns
press() -- into Night, standing in the thorns
task.wait(1.5)
report(
	"thorns only hurt in Night",
	dayRespawns == 0 and respawns == 1 and order() == 1 and flat(root.Position, level2.CP1_Pad.Position) < 6 and world() == "Day",
	string.format(
		"Day %d respawn(s) (wanted 0), after switching to Night %d (wanted 1), back on checkpoint %s in %s",
		dayRespawns,
		respawns - dayRespawns,
		tostring(order()),
		world()
	)
)

-- 4. The sundial (a Day plate) swings in the Night bridge, which then stays (Latch).
goTo("Day")
standAt(level2.CP2_Pad)
standAt(level2.PlateSun)
task.wait(2.4) -- with standAt's wait: 3.6 s on the plate, the bridge needs 3
local openOnPlate = bridgeOpen(sunBridge)
standAt(level2.CP2_Pad)
report(
	"sundial opens the Night bridge",
	openOnPlate and bridgeOpen(sunBridge),
	string.format("deck y %.2f (wanted -0.50), turned east-west %s, still open after leaving the plate %s", sunBridge.Position.Y, yes(math.abs(sunBridge.CFrame.LookVector.X) > 0.99), yes(bridgeOpen(sunBridge)))
)

-- 5. The Night bridge carries a Night player; switching to Day on it drops you into the sea.
goTo("Night")
root.CFrame = CFrame.new(sunBridge.Position + Vector3.new(0, 5, 0))
task.wait(1.5)
local heldUp = root.Position.Y > 0
respawns = 0
press() -- into Day: the bridge is gone
task.wait(3)
report(
	"Night bridge is only there in Night",
	heldUp and respawns == 1 and order() == 2,
	string.format("stood on it in Night %s, respawns after switching to Day on it %d (wanted 1), checkpoint %s", yes(heldUp), respawns, tostring(order()))
)

-- 6. The moondial (a Night plate) swings in the Day bridge. CP3 starts in Night.
standAt(level2.CP3_Pad)
goTo("Night")
standAt(level2.PlateMoon)
task.wait(2.4)
goTo("Day")
root.CFrame = CFrame.new(moonBridge.Position + Vector3.new(0, 5, 0))
task.wait(1.5)
report(
	"moondial opens the Day bridge",
	bridgeOpen(moonBridge) and root.Position.Y > 0,
	string.format("deck y %.2f (wanted -0.50), turned east-west %s, stood on it in Day %s", moonBridge.Position.Y, yes(math.abs(moonBridge.CFrame.LookVector.X) > 0.99), yes(root.Position.Y > 0))
)

-- 7. A respawn keeps the bridges open; starting the level again closes them.
respawns = 0
remotes.RequestReset:FireServer()
task.wait(1.5)
local openAfterRespawn = bridgeOpen(sunBridge) and bridgeOpen(moonBridge)
local startWorld = world()
remotes.TestGoToLevel:FireServer(2)
task.wait(1.5)
report(
	"latch survives a respawn, not a level reset",
	respawns == 1 and startWorld == "Night" and openAfterRespawn and bridgeAtRest(sunBridge) and bridgeAtRest(moonBridge) and order() == 0,
	string.format(
		"Reset gave %d respawn(s) on checkpoint 3 in %s (wanted Night), bridges open after it %s; after the level reset: decks y %.2f and %.2f (wanted -14.50), checkpoint %s",
		respawns,
		startWorld,
		yes(openAfterRespawn),
		sunBridge.Position.Y,
		moonBridge.Position.Y,
		tostring(order())
	)
)

-- 8. The exit leads to Level 3's first checkpoint within 3 seconds.
goTo("Day")
local exit = level2.ExitPortal
local entered = os.clock()
root.CFrame = CFrame.new(exit.Position)
humanoid:MoveTo(exit.Position + Vector3.new(0, -3, 3)) -- a few steps inside the portal
local arrived = nil
while os.clock() - entered < 5 do
	if levelNow() == 3 and flat(root.Position, level3.CP0_Pad.Position) < 6 then
		arrived = os.clock() - entered
		break
	end
	task.wait()
end
local arrivedText = if arrived then string.format("%.2f", arrived) else "never"
report("exit leads to Level 3", arrived ~= nil and arrived <= 3, string.format("arrived after %s s (limit 3)", arrivedText))

notifyConnection:Disconnect()
print(string.format("[M6Check] done: %d failed", failed))
