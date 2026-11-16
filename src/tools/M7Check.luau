-- M7Check: NOT a game script. Press Play, then paste the whole file into Studio's Command
-- Bar (it runs on the client) and press Enter. It runs the milestone M7 checks (PLAN.md 2.7
-- the lantern; design/levels/level-3-the-relay.md, section 12) on Level 3 and prints one
-- line per check. About 60 seconds. With two players run it in one client window only; the
-- echo check is skipped (SKIP).
-- It moves the character from pedestal to pedestal itself and presses the pedestal prompts
-- by script (ProximityPrompt:InputHoldBegin); it does not play the level. A real F key
-- press, the jumps while carrying the lantern, and E9 (the holder leaves the server: the
-- lantern is back on its pedestal within 1 s) are done by hand.
-- Not checked here (read it in the Output): the server prints no "[GameServer] builder
-- error" that names Level3.

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local humanoid = player.Character.Humanoid
local remotes = ReplicatedStorage.Remotes
local toast = player.PlayerGui.HUD.Toast
local echoFolder = workspace.Echoes
local level3 = nil
for _, folder in workspace.Levels:GetChildren() do
	if folder:GetAttribute("LevelIndex") == 3 then
		level3 = folder
	end
end
local lantern = level3.Lantern
local P1, P2, P3, P4 = level3.P1, level3.P2, level3.P3, level3.P4
local gate = level3.Gate_1

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M7Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function skip(name, why)
	print(string.format("[M7Check] SKIP  %s  %s", name, why))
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
local function holding()
	return player:GetAttribute("HoldingLantern") == true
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
local function standAt(part)
	root.CFrame = CFrame.new(part.Position + Vector3.new(0, 6, 0))
	task.wait(1.2)
end
-- Stand on the floor 5 studs south of a pedestal and press its prompt.
local function useAt(pedestal)
	root.CFrame = CFrame.new(pedestal.Position + Vector3.new(0, 2, 5))
	task.wait(0.8)
	local prompt = pedestal:FindFirstChildOfClass("ProximityPrompt")
	prompt:InputHoldBegin()
	task.wait(0.1)
	prompt:InputHoldEnd()
	task.wait(0.8)
end
local function promptOf(pedestal)
	return pedestal:FindFirstChildOfClass("ProximityPrompt")
end
-- Is the lantern standing on this pedestal?
local function lanternOn(pedestal)
	local position = lantern.PrimaryPart.Position
	return flat(position, pedestal.Position) < 1 and math.abs(position.Y - (pedestal.Position.Y + 3.5)) < 0.5
end
local function yes(value)
	return if value then "yes" else "no"
end

local respawns, completes = 0, 0
local notifyConnection = remotes.Notify.OnClientEvent:Connect(function(kind)
	if kind == "Respawn" then
		respawns += 1
	elseif kind == "LevelComplete" then
		completes += 1
	end
end)
local toastTexts = {}
local toastConnection = toast:GetPropertyChangedSignal("Text"):Connect(function()
	table.insert(toastTexts, toast.Text)
end)
local lanternFlashes = 0
local logConnection = LogService.MessageOut:Connect(function(message)
	if message == "[Denied] Holding the lantern" then
		lanternFlashes += 1
	end
end)
local function toastsOf(text)
	local count = 0
	for _, seen in toastTexts do
		if seen == text then
			count += 1
		end
	end
	return count
end

-- A fresh Level 3, asked for through the Studio-only remote.
remotes.TestGoToLevel:FireServer(3)
task.wait(1.5)
local solo = ReplicatedStorage:GetAttribute("Mode") == "Solo"
report(
	"start: lantern on P1",
	levelNow() == 3 and order() == 0 and lanternOn(P1) and promptOf(P1).Enabled and promptOf(P1).ActionText == "Take lantern" and not promptOf(P2).Enabled,
	string.format(
		"Level %s, lantern on P1 %s, P1 prompt '%s' shown %s, P2 prompt shown %s (wanted no)",
		tostring(levelNow()),
		yes(lanternOn(P1)),
		promptOf(P1).ActionText,
		yes(promptOf(P1).Enabled),
		yes(promptOf(P2).Enabled)
	)
)

-- 1. Take: the lantern is in the hand, and it can be placed on P1 or any later pedestal.
useAt(P1)
report(
	"take at P1",
	holding() and (lantern.PrimaryPart.Position - root.Position).Magnitude < 6 and promptOf(P1).ActionText == "Place lantern" and promptOf(P2).Enabled,
	string.format(
		"HoldingLantern %s, lantern %.1f studs from the body, P1 prompt '%s', P2 prompt shown %s",
		yes(holding()),
		(lantern.PrimaryPart.Position - root.Position).Magnitude,
		promptOf(P1).ActionText,
		yes(promptOf(P2).Enabled)
	)
)

-- 2. The holder cannot switch: three presses, three flashes, world unchanged (PLAN.md 2.7).
goTo("Day") -- does nothing while holding; the world should already be Day
lanternFlashes = 0
local worldBefore = world()
for _ = 1, 3 do
	press()
	task.wait(0.7)
end
report(
	"holder cannot switch",
	lanternFlashes == 3 and world() == worldBefore and #echoFolder:GetChildren() == 0,
	string.format("%d 'Holding the lantern' flashes (wanted 3), world %s -> %s, echoes %d", lanternFlashes, worldBefore, world(), #echoFolder:GetChildren())
)

-- 3. Place at P2: a checkpoint for everyone; Reset lands on the pedestal.
useAt(P2)
local placed = not holding() and lanternOn(P2) and order() == 2
remotes.RequestReset:FireServer()
task.wait(1.5)
report(
	"place at P2 saves the checkpoint",
	placed and toastsOf("Checkpoint") >= 1 and flat(root.Position, P2.Position) < 3 and root.Position.Y > 5,
	string.format(
		"lantern on P2 %s, checkpoint %s (wanted 2), toast 'Checkpoint' %s, Reset put the player %.1f studs from P2 at height %.1f",
		yes(lanternOn(P2)),
		tostring(order()),
		yes(toastsOf("Checkpoint") >= 1),
		flat(root.Position, P2.Position),
		root.Position.Y
	)
)

-- 4. Forward only: holding it at P1 (earlier than LastPedestal) there is no prompt, and
-- pressing anyway leaves the lantern in the hand.
useAt(P2)
local tookAgain = holding()
local hiddenAtP1 = not promptOf(P1).Enabled
useAt(P1)
report(
	"cannot place on an earlier pedestal",
	tookAgain and hiddenAtP1 and holding() and not lanternOn(P1),
	string.format("took it at P2 %s, P1 prompt hidden %s, still holding after pressing at P1 %s", yes(tookAgain), yes(hiddenAtP1), yes(holding()))
)

-- 5. A fall while holding: the lantern is back on LastPedestal (P2) and the hand is empty.
respawns = 0
root.CFrame = CFrame.new(P2.Position + Vector3.new(18, 2, 13)) -- over chasm 1, beside the bridge
local fellAt = os.clock()
while holding() and os.clock() - fellAt < 4 do
	task.wait()
end
local lostAfter = os.clock() - fellAt
task.wait(1.5)
report(
	"a fall returns the lantern",
	not holding() and lanternOn(P2) and respawns == 1 and flat(root.Position, P2.Position) < 3 and toastsOf("The lantern returned to its pedestal") == 1,
	string.format(
		"hand empty after %.2f s, lantern on P2 %s, respawns %d, player %.1f studs from P2, toast seen %s",
		lostAfter,
		yes(lanternOn(P2)),
		respawns,
		flat(root.Position, P2.Position),
		yes(toastsOf("The lantern returned to its pedestal") == 1)
	)
)

-- 6. The hand-off: place at P3, switch, take: now carrying it in Night.
useAt(P2)
useAt(P3)
local orderAtP3 = order()
goTo("Night")
useAt(P3)
report(
	"hand-off at P3",
	orderAtP3 == 3 and world() == "Night" and holding(),
	string.format("checkpoint %s after placing (wanted 3), then world %s and HoldingLantern %s", tostring(orderAtP3), world(), yes(holding()))
)

-- 7. Gate 1 is open only while its Night plate is pressed; solo, the echo keeps it pressed.
useAt(P4) -- place: the hands are free again
goTo("Night")
standAt(level3.PlateNight_1)
task.wait(0.5)
local openY = gate.Position.Y
if solo then
	press() -- into Day: the echo stays on the Night plate
	task.wait(1.2)
	standAt(P4)
	local heldByEcho = math.abs(gate.Position.Y - -11) < 0.1 and #echoFolder:GetChildren() == 1
	remotes.RequestReset:FireServer() -- Reset removes the echo, so the gate closes
	task.wait(2.5)
	report(
		"gate held by the echo, closed by Reset",
		math.abs(openY - -11) < 0.1 and heldByEcho and math.abs(gate.Position.Y - 10) < 0.1,
		string.format("gate y %.1f on the plate (wanted -11), still open with the echo on it %s, y %.1f after Reset (wanted 10)", openY, yes(heldByEcho), gate.Position.Y)
	)
else
	standAt(P4)
	task.wait(1.5)
	report(
		"gate opens on the plate and closes off it",
		math.abs(openY - -11) < 0.1 and math.abs(gate.Position.Y - 10) < 0.1,
		string.format("gate y %.1f on the plate (wanted -11), y %.1f after stepping off (wanted 10)", openY, gate.Position.Y)
	)
	skip("gate held by the echo", "two players: no echo")
end

-- 8. The exit only counts for the holder.
local exit = level3.ExitPortal
toastTexts = {}
root.CFrame = CFrame.new(exit.Position)
humanoid:MoveTo(exit.Position + Vector3.new(0, -3, 3))
task.wait(2)
humanoid:MoveTo(root.Position) -- stop walking towards the portal
local refused = levelNow() == 3 and completes == 0 and toastsOf("Bring the lantern") >= 1
useAt(P4)
local carrying = holding()
local entered = os.clock()
root.CFrame = CFrame.new(exit.Position)
humanoid:MoveTo(exit.Position + Vector3.new(0, -3, -3))
local arrived = nil
while os.clock() - entered < 5 do
	if levelNow() == 4 then
		arrived = os.clock() - entered
		break
	end
	task.wait()
end
humanoid:MoveTo(root.Position) -- stop walking towards the portal
task.wait(1)
local arrivedText = if arrived then string.format("%.2f", arrived) else "never"
report(
	"exit needs the lantern",
	refused and carrying and arrived ~= nil and arrived <= 3 and completes == 1 and not holding(),
	string.format(
		"without it: 'Bring the lantern' toast and no completion %s; with it: Level 4 after %s s (limit 3), completions %d, hand empty afterwards %s",
		yes(refused),
		arrivedText,
		completes,
		yes(not holding())
	)
)

-- 9. Starting Level 3 again puts the lantern back on P1.
remotes.TestGoToLevel:FireServer(3)
task.wait(1.5)
report(
	"level reset returns the lantern to P1",
	lanternOn(P1) and order() == 0 and not holding() and promptOf(P1).ActionText == "Take lantern" and math.abs(gate.Position.Y - 10) < 0.1,
	string.format("lantern on P1 %s, checkpoint %s, P1 prompt '%s', gate y %.1f", yes(lanternOn(P1)), tostring(order()), promptOf(P1).ActionText, gate.Position.Y)
)

notifyConnection:Disconnect()
toastConnection:Disconnect()
logConnection:Disconnect()
print(string.format("[M7Check] done: %d failed", failed))
