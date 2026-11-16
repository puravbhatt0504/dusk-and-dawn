-- M4Check: NOT a game script. Press Play, then straight away paste the whole file into
-- Studio's Command Bar (it runs on the client) and press Enter. It runs the milestone M4
-- checks from PLAN.md (2.5 echo, 4.1 mode, 5.5 plates and movers) on the test course and
-- prints one line per check. About 75 seconds with one player; it needs a fresh Play session.
-- With two players (Test tab: server and 2 clients) it runs the short duo checks instead:
-- no echo ever appears, and plates still work.
-- Not checked here (read it in the Output): the server prints exactly one
-- "[GameServer] builder error" warning at start, for the plate named PlateBroken.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(ReplicatedStorage.Shared).C
local player = Players.LocalPlayer
local character = player.Character
local root = character.HumanoidRootPart
local humanoid = character.Humanoid
local remotes = ReplicatedStorage.Remotes
local echoFolder = workspace.Echoes
local course = workspace.Levels.M1Test
local spawnPad, plateDay, gate, plateA, plateB, latchDoor =
	course.M1Spawn, course.PlateDay, course.Gate, course.PlateA, course.PlateB, course.LatchDoor
local gateY, doorY = gate.Position.Y, latchDoor.Position.Y

-- Since M5 the test course is level 0, not the level a server starts on: ask the server
-- (Studio-only remote, see GameServer) to move everyone there first.
if ReplicatedStorage:GetAttribute("Level") ~= 0 then
	ReplicatedStorage.Remotes.TestGoToLevel:FireServer(0)
	task.wait(1.5)
end

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M4Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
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
local function echoCount()
	return #echoFolder:GetChildren()
end
-- The one echo's world, or "none".
local function echoWorld()
	local echo = echoFolder:GetChildren()[1]
	return if echo then tostring(echo:GetAttribute("World")) else "none"
end
local function flat(a, b)
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end
-- Drop the character onto a spot `dx` studs east of a part's centre.
local function standAt(part, dx)
	root.CFrame = CFrame.new(part.Position + Vector3.new(dx or 0, 6, 0))
	task.wait(1.2)
end
local function pressed(plate)
	return plate:GetAttribute("Pressed") == true
end
local function lifted(part, restY)
	return part.Position.Y - restY
end
local function yes(value)
	return if value then "yes" else "no"
end

local respawns = 0
local notifyConnection = remotes.Notify.OnClientEvent:Connect(function(kind)
	if kind == "Respawn" then
		respawns += 1
	end
end)
-- Jump off the course and wait to be put back on the checkpoint.
local function fallOff()
	local before = respawns
	root.CFrame = CFrame.new(spawnPad.Position + Vector3.new(-40, 5, 0))
	local started = os.clock()
	while respawns == before and os.clock() - started < 10 do
		task.wait(0.1)
	end
	task.wait(1.5)
end

local mode = tostring(ReplicatedStorage:GetAttribute("Mode"))

if #Players:GetPlayers() >= 2 then
	------------------------------------------------------------------------------------
	-- Two players: no echo ever appears; plates still work (PLAN.md 2.5, M4 check).
	------------------------------------------------------------------------------------
	local most = 0
	for index = 1, 6 do
		root.CFrame = CFrame.new(spawnPad.Position + Vector3.new(20 + index * 12, 6, -6))
		task.wait(0.5)
		press()
		task.wait(0.6)
		most = math.max(most, echoCount())
	end
	report("duo: no echo (2.5)", mode == "Duo" and most == 0, "Mode " .. mode .. " (wanted Duo), most echoes seen after 6 switches: " .. most)
	goTo("Day")
	standAt(plateDay)
	task.wait(1.5)
	local wasPressed, wasLifted = pressed(plateDay), lifted(gate, gateY)
	standAt(gate, 12)
	task.wait(1.5)
	report(
		"duo: plate and gate (5.5)",
		wasPressed and math.abs(wasLifted - 12) < 0.1 and not pressed(plateDay) and math.abs(lifted(gate, gateY)) < 0.1,
		string.format("on the plate: pressed %s, gate up %.1f (wanted 12); off it: pressed %s, gate up %.1f (wanted 0)", yes(wasPressed), wasLifted, yes(pressed(plateDay)), lifted(gate, gateY))
	)
else
	------------------------------------------------------------------------------------
	-- 1. Stand on a Day plate, press E: echo on the plate, gate stays open (M4 check).
	------------------------------------------------------------------------------------
	if world() ~= "Day" or echoCount() ~= 0 then
		report("fresh start", false, "World " .. world() .. ", echoes " .. echoCount() .. ": stop, press Play again, run this first")
	end
	standAt(plateDay)
	task.wait(1.5)
	local plateOn, neon, gateUp = pressed(plateDay), plateDay.Material == Enum.Material.Neon, lifted(gate, gateY)
	report(
		"plate lifts the gate (5.5)",
		mode == "Solo" and plateOn and neon and math.abs(gateUp - 12) < 0.1,
		string.format("Mode %s, plate pressed %s, glowing %s, gate up %.1f (wanted 12)", mode, yes(plateOn), yes(neon), gateUp)
	)

	press()
	task.wait(1.2)
	local echo = echoFolder:GetChildren()[1]
	local wrongLook = {}
	local onPlate = -1
	if echo then
		onPlate = flat(echo:GetPivot().Position, plateDay.Position)
		for _, inst in echo:GetDescendants() do
			if inst:IsA("BasePart") and (inst.Transparency < 0.5 or not inst.Anchored or inst.CanCollide or inst.CanTouch or inst.CanQuery) then
				table.insert(wrongLook, inst.Name)
			end
		end
		local outline = echo:FindFirstChildOfClass("Highlight")
		if not outline or outline.OutlineColor:ToHex() ~= C.OutlineDay:ToHex() then
			table.insert(wrongLook, "outline is not Day gold")
		end
	end
	standAt(gate, 12)
	task.wait(1.5)
	report(
		"echo holds the Day plate (2.5)",
		world() == "Night" and echoCount() == 1 and echoWorld() == "Day" and onPlate >= 0 and onPlate < 1.5 and pressed(plateDay) and math.abs(lifted(gate, gateY) - 12) < 0.1,
		string.format(
			"World %s, %d echo in %s, %.1f studs from the plate centre; after walking away: plate pressed %s, gate up %.1f (wanted 12)",
			world(),
			echoCount(),
			echoWorld(),
			onPlate,
			yes(pressed(plateDay)),
			lifted(gate, gateY)
		)
	)
	local lookDetail = if #wrongLook == 0 then "half see-through, still, walk-through, gold outline" else "wrong: " .. table.concat(wrongLook, ", ")
	report("echo look (art-audio check 7)", echo ~= nil and #wrongLook == 0, lookDetail)

	------------------------------------------------------------------------------------
	-- 2. Switch back: the Day echo goes, a Night echo is left, the gate closes.
	------------------------------------------------------------------------------------
	press()
	task.wait(2.7)
	report(
		"switching back replaces the echo (2.5)",
		world() == "Day" and echoCount() == 1 and echoWorld() == "Night" and not pressed(plateDay) and math.abs(lifted(gate, gateY)) < 0.1,
		string.format("World %s, %d echo in %s, plate pressed %s, gate up %.1f (wanted 0)", world(), echoCount(), echoWorld(), yes(pressed(plateDay)), lifted(gate, gateY))
	)

	------------------------------------------------------------------------------------
	-- 3. A Night player standing where the Day-only plate is does not press it (2.4).
	------------------------------------------------------------------------------------
	press()
	task.wait(1.2)
	standAt(plateDay)
	report("Night player on a Day plate (2.4)", world() == "Night" and not pressed(plateDay), "World " .. world() .. ", plate pressed " .. yes(pressed(plateDay)) .. " (wanted no)")

	------------------------------------------------------------------------------------
	-- 4. Jump off the plate and switch in the air: the echo is left on the plate.
	------------------------------------------------------------------------------------
	goTo("Day")
	standAt(plateDay)
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	task.wait(0.15)
	press()
	task.wait(1.5)
	report(
		"switch in the air leaves the echo on the plate (2.5)",
		echoCount() == 1 and echoWorld() == "Day" and pressed(plateDay),
		string.format("%d echo in %s, plate pressed %s (wanted 1, Day, yes)", echoCount(), echoWorld(), yes(pressed(plateDay)))
	)

	------------------------------------------------------------------------------------
	-- 5. Jump, switch, switch back before landing: no echo at all.
	------------------------------------------------------------------------------------
	goTo("Day")
	standAt(gate, 12)
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	task.wait(0.15)
	press()
	task.wait(0.52)
	local inAir, between = humanoid.FloorMaterial == Enum.Material.Air, echoCount()
	press()
	task.wait(1.2)
	report(
		"two switches in one jump leave no echo (2.5)",
		inAir and between == 1 and world() == "Day" and echoCount() == 0,
		string.format("still in the air at the second switch: %s, echoes between the switches %d (wanted 1), echoes after %d (wanted 0), World %s", yes(inAir), between, echoCount(), world())
	)

	------------------------------------------------------------------------------------
	-- 6. 20 switches in random places: never more than one echo (the 2.5 check).
	------------------------------------------------------------------------------------
	local most, withEcho = 0, 0
	for index = 1, 20 do
		root.CFrame = CFrame.new(spawnPad.Position + Vector3.new(math.random(0, 250), 6, math.random(-45, 5)))
		task.wait(0.35)
		if index % 3 == 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			task.wait(0.2)
		end
		press()
		task.wait(0.45)
		most = math.max(most, echoCount())
		if echoCount() == 1 then
			withEcho += 1
		end
	end
	report("never more than one echo in 20 switches (2.5)", most <= 1, string.format("most echoes at once %d (wanted at most 1); an echo was there after %d of the 20", most, withEcho))

	------------------------------------------------------------------------------------
	-- 7. Reset always removes the echo, even one in the other world (2.6).
	------------------------------------------------------------------------------------
	task.wait(1)
	goTo("Night")
	standAt(gate, 12)
	press()
	task.wait(1.2)
	local beforeReset, beforeWorld = echoCount(), echoWorld()
	remotes.RequestReset:FireServer()
	task.wait(2)
	report(
		"Reset removes the echo (2.6)",
		beforeReset == 1 and beforeWorld == "Night" and world() == "Day" and echoCount() == 0,
		string.format("before: %d echo in %s, player in Day; after Reset: %d echoes (wanted 0), World %s", beforeReset, beforeWorld, echoCount(), world())
	)

	------------------------------------------------------------------------------------
	-- 8. A respawn keeps an echo in the other world and removes one in the same world (2.5).
	------------------------------------------------------------------------------------
	goTo("Night")
	standAt(gate, 12)
	press()
	task.wait(1.2)
	local keptBefore = echoWorld()
	fallOff()
	local keptAfter, keptWorld = echoCount(), world()
	press()
	task.wait(1.2)
	local goneBefore = echoWorld()
	fallOff()
	report(
		"respawn and the echo (2.5)",
		keptBefore == "Night" and keptWorld == "Day" and keptAfter == 1 and goneBefore == "Day" and world() == "Day" and echoCount() == 0,
		string.format(
			"Night echo, respawn into %s: %d echo left (wanted 1). Day echo, respawn into %s: %d left (wanted 0)",
			keptWorld,
			keptAfter,
			world(),
			echoCount()
		)
	)

	------------------------------------------------------------------------------------
	-- 9. Two plates on one signal, and Latch: the door needs both, then stays up (5.5, 5.6).
	------------------------------------------------------------------------------------
	goTo("Day")
	standAt(plateA)
	task.wait(1.5)
	local onePlate = lifted(latchDoor, doorY)
	press()
	task.wait(1.2)
	standAt(plateB)
	task.wait(1.5)
	local bothPlates = lifted(latchDoor, doorY)
	standAt(gate, 12)
	task.wait(1.5)
	report(
		"two plates and Latch (5.5, 5.6)",
		math.abs(onePlate) < 0.1 and math.abs(bothPlates - 12) < 0.1 and not pressed(plateB) and math.abs(lifted(latchDoor, doorY) - 12) < 0.1,
		string.format(
			"door up %.1f with one plate (wanted 0), %.1f with the echo on A and the player on B (wanted 12), %.1f after stepping off (wanted 12, it latches)",
			onePlate,
			bothPlates,
			lifted(latchDoor, doorY)
		)
	)
end

notifyConnection:Disconnect()
print(string.format("[M4Check] done: %d failed", failed))
