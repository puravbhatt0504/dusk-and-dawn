-- M17Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M17 checks from PLAN.md
-- (cubes and lasers, 2.14) on the M17 strip of the test course and prints one line per check.
-- About 30 seconds, solo. Needs SetupPlace and BuildM1Course run first. The two-player
-- checks print SKIP: do them by hand.

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local O = Vector3.new(0, 100, -600) -- BuildM1Course ORIGIN; the ground top is y = 100
local lane = workspace.Levels.M1Test

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M17Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function world()
	return player:GetAttribute("World") or "Day"
end
local function root(): BasePart
	return player.Character.HumanoidRootPart
end
-- Wait up to `limit` seconds for `test()`; returns whether it came true and how long it took.
local function within(limit: number, test: () -> boolean): (boolean, number)
	local started = os.clock()
	while not test() do
		if os.clock() - started > limit then
			return false, limit
		end
		task.wait()
	end
	return true, os.clock() - started
end

-- Always: resetLevel clears every portal and sends the cube home, so a second run starts clean.
remotes.TestGoToLevel:FireServer(0)
task.wait(2)
local cube = lane:FindFirstChild("CubeNight")
if not cube or not lane:FindFirstChild("ReceiverDay") then
	report("M17 strip", false, "CubeNight or ReceiverDay is missing: run src/tools/BuildM1Course.luau")
	return
end
local receiver, gateCube, gateLaser = lane.ReceiverDay, lane.GateCube, lane.GateLaser
local home = O + Vector3.new(10, 1.5, -52) -- where BuildM1Course puts it
local gateCubeY, gateLaserY = gateCube.Position.Y, gateLaser.Position.Y

local lens = player.Backpack:WaitForChild("Portal Gun", 5) or player.Character:FindFirstChild("Portal Gun")
if not lens then
	report("Lens", false, "no Lens in the Backpack")
	return
end
player.Character.Humanoid:EquipTool(lens)
task.wait(0.5)

local denials = {}
local logConnection = LogService.MessageOut:Connect(function(message)
	if string.sub(message, 1, 9) == "[Denied] " then
		table.insert(denials, string.sub(message, 10))
	end
end)
local function goTo(w: string)
	if world() ~= w then
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		task.wait(1.2)
	end
end
-- Stand at (x, z) on the ground (lane coordinates) facing (fx, fz). A carried cube is then
-- CubeHoldDistance in front, at the height of the root (y 103, the beam's line is 103.5).
local function stand(x, z, fx, fz)
	local at = O + Vector3.new(x, 3, z)
	local dir = Vector3.new(fx, 0, fz).Unit
	root().CFrame = CFrame.lookAt(at, at + dir)
	root().AssemblyLinearVelocity = Vector3.zero
	-- The camera keeps its own direction when the character is moved; turn it the same way, or
	-- the cube can end up behind it and its prompt stays hidden (seen in Studio, 19 Nov 2026).
	workspace.CurrentCamera.CFrame = CFrame.lookAt(at - dir * 10 + Vector3.new(0, 4, 0), at + dir * 4)
	task.wait(0.4)
end
local function holding(): boolean
	return player:GetAttribute("HoldingCube") == true
end
-- F on the cube: the same as the player's own key press (ProximityPrompt, HoldDuration 0).
-- A scripted press can land while the client is still choosing which prompt to show (after a
-- teleport) and then does nothing (seen in Studio, 19 Nov 2026), so press again, up to 3 times,
-- until carrying changes. Every pressF in this file means to take or to drop.
local function pressF()
	local prompt = cube:FindFirstChildOfClass("ProximityPrompt")
	local before = holding()
	for _ = 1, 3 do
		if prompt then
			prompt:InputHoldBegin()
			task.wait()
			prompt:InputHoldEnd()
		end
		if within(0.6, function()
			return holding() ~= before
		end) then
			break
		end
	end
	task.wait(0.2)
end
-- Walk into a portal: stand 1.5 in front of it, facing it, and wait for the world change.
local function walkInto(portal: BasePart): boolean
	local before = world()
	local spot = portal.Position + portal.CFrame.LookVector * 1.5
	spot = Vector3.new(spot.X, O.Y + 3, spot.Z)
	root().CFrame = CFrame.lookAt(spot, spot - portal.CFrame.LookVector)
	return (within(1.5, function()
		return world() ~= before
	end))
end
local function mine(w: string): BasePart?
	for _, portal in workspace:WaitForChild("Portals"):GetChildren() do
		if portal:GetAttribute("OwnerUserId") == player.UserId and portal:GetAttribute("World") == w then
			return portal
		end
	end
	return nil
end
-- Stand at (x, z) facing west and shoot `aim` (lane coordinates) until this world's portal is
-- on the east face there. A shot right after a teleport can leave from where the server last
-- saw the player (seen in Studio, 19 Nov 2026), so stand and shoot again, up to 3 times.
local function shootFrom(x: number, z: number, aim: Vector3, w: string): BasePart?
	for _ = 1, 3 do
		stand(x, z, -1, 0)
		task.wait(0.6)
		remotes.ShootPortal:FireServer(O + aim)
		if within(1.5, function()
			local p = mine(w)
			return p ~= nil and math.abs(p.Position.X - O.X - aim.X) < 0.5 and p.CFrame.LookVector.X > 0.9
		end) then
			break
		end
	end
	return mine(w)
end

-- 1. The pair: Night portal on wall A, Day portal on wall B. The Night beam only reaches the
-- Day receiver through it.
goTo("Night")
local nightPortal = shootFrom(8, -48, Vector3.new(2, 5, -48), "Night")
task.wait(0.5)
local litBefore = receiver:GetAttribute("Lit") == true
goTo("Day")
local dayPortal = shootFrom(68, -48, Vector3.new(62, 5, -48), "Day")
local lit, litTime = within(1, function() -- 0.5 s after the pair exists (2.14), and slack
	return receiver:GetAttribute("Lit") == true
end)
local gateUp = within(1, function()
	return gateLaser.Position.Y > gateLaserY + 11
end)
report(
	"beam through the pair lights the Day receiver, gate opens",
	nightPortal ~= nil and dayPortal ~= nil and not litBefore and lit and gateUp,
	string.format("pair %s, lit before the pair %s, lit after %.2f s, gate up %s", tostring(nightPortal ~= nil and dayPortal ~= nil), tostring(litBefore), litTime, tostring(gateUp))
)
if not nightPortal or not dayPortal then
	logConnection:Disconnect()
	print(string.format("[M17Check] done: %d failed (no pair, the rest needs it)", failed + 1))
	return
end

-- 2. Carry the Night cube; the key is refused while holding it.
goTo("Night")
stand(10, -48, 0, -1)
pressF()
report("F picks the cube up", holding(), "HoldingCube " .. tostring(holding()))
table.clear(denials)
player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
task.wait(1.2)
report("key refused while holding a cube", world() == "Night" and table.find(denials, "Holding a cube") ~= nil, "World " .. world() .. ", refusals: " .. table.concat(denials, ", "))

-- A Lens shot stops at the cube you carry, as at any cube (owner, 19 Nov 2026). Facing wall A
-- the cube is between you and the wall; without the cube the Night portal would move to z -46.5.
stand(8, -48, -1, 0)
task.wait(1) -- the server must see you (and the cube) turned to the wall before the shot
table.clear(denials)
remotes.ShootPortal:FireServer(O + Vector3.new(2, 4, -46.5))
task.wait(1)
local stayed = mine("Night") ~= nil and math.abs(mine("Night").Position.Z - nightPortal.Position.Z) < 0.1
report("shot stops at a carried cube", holding() and stayed and table.find(denials, "Portals only stick to lens walls") ~= nil, string.format("Night portal z %.1f (was %.1f), refusals: %s", mine("Night") and mine("Night").Position.Z - O.Z or 0, nightPortal.Position.Z - O.Z, table.concat(denials, ", ")))

-- 3. Through the pair with it, and onto the Day plate: the gate goes up 12.
local through = walkInto(nightPortal)
task.wait(0.3)
report("carried cube goes through with you", through and world() == "Day" and Shared.partWorld(cube) == "Day", "World " .. world() .. ", cube in " .. Shared.partWorld(cube))
stand(69, -49, 0, -1) -- the cube over the plate (x 66..72, z -55..-51)
pressF()
stand(69, -44, 0, -1) -- step off: only the cube is on the plate
local opened = within(2, function()
	return gateCube.Position.Y > gateCubeY + 11
end)
report("cube presses the Day plate (gate up 12)", not holding() and opened, string.format("gate %.1f above where it was built", gateCube.Position.Y - gateCubeY))

-- 4. A cube in the beam turns the receiver off; out of it, on again.
stand(69, -49, 0, -1)
pressF()
stand(75, -44, 0, -1) -- the cube at (75, 103, -48), in the beam
local off, offTime = within(0.5, function()
	return receiver:GetAttribute("Lit") ~= true
end)
stand(75, -42, 0, -1) -- the cube at z -46, out of the beam
local on = within(0.5, function()
	return receiver:GetAttribute("Lit") == true
end)
report("cube in the beam turns the receiver off", holding() and off and on, string.format("off after %.2f s, on again %s", offTime, tostring(on)))

-- 5. Let go of it in front of the Day portal: it comes out of the Night portal within 1 s.
stand(67.5, -48, -1, 0) -- the cube 4 to the west, 1.4 in front of the Day portal on B
pressF()
stand(75, -44, 0, -1)
local passed, passTime = within(1, function()
	return Shared.partWorld(cube) == "Night"
end)
report("loose cube through a portal", passed and cube.Position.X - O.X < 30, string.format("in %s after %.2f s, x %.1f", Shared.partWorld(cube), passTime, cube.Position.X - O.X))

-- 6. On the server a loose Night cube falls through a DayOnly shelf (collision groups, 2.14).
goTo("Night")
task.wait(1.5) -- the cube slides to a stop near wall A
stand(cube.Position.X - O.X, cube.Position.Z - O.Z + 3, 0, -1)
pressF()
stand(35, -46, 0, -1) -- the cube at (35, 103, -50), inside the shelf (y 103..104)
pressF()
stand(35, -42, 0, -1)
task.wait(1.5)
local y = cube.Position.Y - O.Y
report("loose Night cube falls through the DayOnly shelf", not holding() and y < 2.5, string.format("cube centre %.2f above the ground (resting on the ground is 1.5)", y))

-- 7. Off the course: home within 2 s, in its own world.
stand(35, -48, 0, -1)
pressF()
stand(-4, -53, 0, -1) -- the cube at z -57, past the ground's edge (-55)
pressF()
local back, backTime = within(2.5, function() -- the fall to KillY is about 0.7 s
	return (cube.Position - home).Magnitude < 0.5
end)
report("cube off the course is home within 2 s", back and backTime <= 2 and Shared.partWorld(cube) == "Night", string.format("home %s after %.2f s, in %s", tostring(back), backTime, Shared.partWorld(cube)))

-- 8. Two players.
print("[M17Check] SKIP  each player has their own pair  by hand (Test tab: server and 2 clients)")
print("[M17Check] SKIP  A's cube through B's pair  by hand: A carries a cube into B's portal")

stand(10, -44, 0, -1)
logConnection:Disconnect()
print(string.format("[M17Check] done: %d failed", failed))
