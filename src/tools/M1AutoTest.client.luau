-- M1AutoTest: NOT a game script. A temporary LocalScript for milestone M1.
-- Put it in StarterPlayer > StarterPlayerScripts, press Play and do not touch the keyboard.
-- It drives the character over the course built by BuildM1Course.luau and prints the
-- PLAN.md 3.1 ruler results as lines starting with [M1Test]. Takes about 4 minutes.
-- Delete it from the place afterwards, or every Play will run it again.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local player = Players.LocalPlayer
local course = workspace:WaitForChild("Levels"):WaitForChild("M1Test")
local ground = course:WaitForChild("Ground")
local groundTop = ground.Position.Y + ground.Size.Y / 2
local EAST = Vector3.new(1, 0, 0)
local SOUTH = Vector3.new(0, 0, 1)
local FLAT = Vector3.new(1, 0, 1)

local function say(text: string)
	print("[M1Test] " .. text)
end

-- Roblox's own control script sets the walk direction and the jump flag every frame, which
-- would cancel anything this test asks for. So: switch the player's controls off, and set
-- our own walk direction and jump flag every frame, just after the point where it would run.
local wantDirection = Vector3.zero
local wantJump = false
RunService:BindToRenderStep("M1AutoTestDrive", Enum.RenderPriority.Input.Value + 1, function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Move(wantDirection, false)
		if wantJump then
			humanoid.Jump = true
		end
	end
end)

local function currentWorld(): string
	return if workspace.Gravity < 150 then "Night" else "Day"
end

local function switchWorld()
	player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
end

local function ensureWorld(target: string)
	if currentWorld() ~= target then
		switchWorld()
		task.wait(0.3)
	end
	if currentWorld() ~= target then
		say("FAIL could not switch to " .. target)
	end
end

local function top(part: BasePart): number
	return part.Position.Y + part.Size.Y / 2
end

local function body()
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	-- How far the root's centre sits above the floor when standing. Depends on the avatar.
	local stand = humanoid.HipHeight + root.Size.Y / 2
	return character, humanoid, root, stand
end

-- Put the character on a floor at height `floorY` and wait until it stands still.
local function place(x: number, floorY: number, z: number)
	local character, humanoid, root, stand = body()
	wantDirection = Vector3.zero
	wantJump = false
	character:PivotTo(CFrame.new(x, floorY + stand + 0.3, z))
	root.AssemblyLinearVelocity = Vector3.zero
	local started = os.clock()
	repeat
		RunService.Heartbeat:Wait()
	until humanoid.FloorMaterial ~= Enum.Material.Air or os.clock() - started > 3
	task.wait(0.4)
	return humanoid, root, stand
end

-- Walk in `direction`, jump once `shouldJump(position)` is true, and optionally switch worlds
-- `switchAfter` seconds after take-off. Returns nil if the character never left the ground.
local function attempt(x, floorY, z, direction, shouldJump, switchAfter: number?)
	local humanoid, root, stand = place(x, floorY, z)
	local takeoff: Vector3? = nil
	local takeoffTime = 0
	local peakY = 0
	local switched = false
	local started = os.clock()
	wantDirection = direction

	while os.clock() - started < 6 do
		RunService.Heartbeat:Wait()
		local position = root.Position
		local inAir = humanoid.FloorMaterial == Enum.Material.Air
		if not takeoff then
			if shouldJump(position) then
				wantJump = true
			end
			if inAir then
				wantJump = false
				takeoff = position
				takeoffTime = os.clock()
				peakY = position.Y
			end
		else
			peakY = math.max(peakY, position.Y)
			if switchAfter and not switched and os.clock() - takeoffTime >= switchAfter then
				switched = true
				switchWorld()
			end
			if not inAir then
				wantDirection = Vector3.zero
				return {
					height = peakY - takeoff.Y,
					air = os.clock() - takeoffTime,
					distance = ((position - takeoff) * FLAT).Magnitude,
					feetY = position.Y - stand,
					x = position.X,
				}
			end
		end
	end
	wantDirection = Vector3.zero
	wantJump = false
	return nil
end

local function always()
	return true
end

-- Average of `count` flat-ground jumps on the clear strip at z = -18.
local function flat(name: string, world: string, direction: Vector3, switchAfter: number?, count: number)
	local height, air, distance, good = 0, 0, 0, 0
	for _ = 1, count do
		ensureWorld(world)
		local shouldJump = if direction == Vector3.zero
			then always
			else function(position: Vector3)
				return position.X >= 52
			end
		local result = attempt(40, groundTop, -18, direction, shouldJump, switchAfter)
		if result then
			good += 1
			height += result.height
			air += result.air
			distance += result.distance
		end
	end
	if good == 0 then
		say(name .. ": FAIL no jump recorded")
	else
		say(
			string.format(
				"%s: height %.2f  air %.2f s  distance %.2f  (n=%d)",
				name,
				height / good,
				air / good,
				distance / good,
				good
			)
		)
	end
end

-- Jump from the east edge of `from` toward `to`. True if the character ends up standing on `to`.
local function tryGap(world: string, from: BasePart, to: BasePart): boolean
	ensureWorld(world)
	local edge = from.Position.X + from.Size.X / 2
	local result = attempt(edge - 10, top(from), from.Position.Z, EAST, function(position: Vector3)
		return position.X >= edge - 0.8
	end)
	if not result then
		return false
	end
	return result.feetY > top(to) - 0.5 and result.x > to.Position.X - to.Size.X / 2 - 1
end

-- Jump up onto `ledge` from the ground on its north side. True if the character ends up on top.
local function tryLedge(world: string, ledge: BasePart): boolean
	ensureWorld(world)
	local face = ledge.Position.Z - ledge.Size.Z / 2
	local result = attempt(ledge.Position.X, groundTop, face - 11, SOUTH, function(position: Vector3)
		return position.Z >= face - 3
	end)
	if not result then
		return false
	end
	return result.feetY > top(ledge) - 0.5
end

local function tally(tries: number, test: () -> boolean): string
	local passed = 0
	for _ = 1, tries do
		if test() then
			passed += 1
		end
	end
	return passed .. "/" .. tries
end

local function run()
	local started = os.clock()
	say("start, do not touch the keyboard")
	task.wait(2)

	local controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	controls:Disable()

	local _, humanoid, root, stand = body()
	say(
		string.format(
			"avatar: hip height %.2f  root %.1f x %.1f x %.1f  stands %.2f above the floor  JumpPower %d  UseJumpPower %s  WalkSpeed %d",
			humanoid.HipHeight,
			root.Size.X,
			root.Size.Y,
			root.Size.Z,
			stand,
			humanoid.JumpPower,
			tostring(humanoid.UseJumpPower),
			humanoid.WalkSpeed
		)
	)

	-- 0. Does the character obey the test at all? Walk east for 1 second.
	ensureWorld("Day")
	place(40, groundTop, -18)
	local before = root.Position
	wantDirection = EAST
	task.wait(1)
	wantDirection = Vector3.zero
	local walked = ((root.Position - before) * FLAT).Magnitude
	say(string.format("walk probe: %.1f studs in 1 s (expect about 16)", walked))
	if walked < 8 then
		say("ERROR the character does not obey the test; stopping")
		controls:Enable()
		return
	end

	-- 1. Parts belong to a world (PLAN.md 2.1) and gravity follows the world (3.1).
	local dayBlock = course:WaitForChild("DayBlock") :: BasePart
	local nightBlock = course:WaitForChild("NightBlock") :: BasePart
	ensureWorld("Day")
	local dayOk = dayBlock.CanCollide
		and dayBlock.Transparency == 0
		and not nightBlock.CanCollide
		and nightBlock.Transparency == 1
		and math.abs(workspace.Gravity - 196.2) < 0.01
	ensureWorld("Night")
	local nightOk = not dayBlock.CanCollide
		and dayBlock.Transparency == 1
		and nightBlock.CanCollide
		and nightBlock.Transparency == 0
		and math.abs(workspace.Gravity - 98.1) < 0.01
		and Lighting.ClockTime == 0
	say("blocks in Day: " .. (if dayOk then "PASS" else "FAIL") .. "   blocks in Night: " .. (if nightOk then "PASS" else "FAIL"))

	-- 2. Jump numbers on flat ground.
	flat("standing Day", "Day", Vector3.zero, nil, 2)
	flat("standing Night", "Night", Vector3.zero, nil, 2)
	flat("running Day", "Day", EAST, nil, 3)
	flat("running Night", "Night", EAST, nil, 3)
	flat("Day>Night switch at 0.26 s", "Day", EAST, 0.255, 3)
	flat("Night>Day switch at 0.51 s", "Night", EAST, 0.51, 3)

	-- 3. The M1 gap: 10 studs.
	local gapStart = course:WaitForChild("GapStart") :: BasePart
	local gapLanding = course:WaitForChild("GapLanding") :: BasePart
	say(
		"gap 10 (M1 check): Day "
			.. tally(3, function()
				return tryGap("Day", gapStart, gapLanding)
			end)
			.. " (expect 0)   Night "
			.. tally(3, function()
				return tryGap("Night", gapStart, gapLanding)
			end)
			.. " (expect 3)"
	)

	-- 4. Gap ruler: platform i to platform i + 1.
	local gaps = { 6, 8, 10, 12, 15, 17, 19 }
	for _, world in { "Day", "Night" } do
		local line = "gaps " .. world .. ":"
		for index, gap in gaps do
			if world == "Night" or gap <= 12 then
				local from = course:WaitForChild("GapRuler_" .. index) :: BasePart
				local to = course:WaitForChild("GapRuler_" .. index + 1) :: BasePart
				line ..= "  " .. gap .. "=" .. tally(2, function()
					return tryGap(world, from, to)
				end)
			end
		end
		say(line)
	end

	-- 5. Ledge ruler.
	for _, world in { "Day", "Night" } do
		local line = "ledges " .. world .. ":"
		for _, height in { 5, 6, 7, 11, 12, 13 } do
			if world == "Night" or height <= 7 then
				local ledge = course:WaitForChild("Ledge_" .. height) :: BasePart
				line ..= "  " .. height .. "=" .. tally(2, function()
					return tryLedge(world, ledge)
				end)
			end
		end
		say(line)
	end

	ensureWorld("Day")
	place(-28, groundTop + 1, 0)
	controls:Enable()
	say(string.format("DONE in %d s", os.clock() - started))
end

if not player.Character then
	player.CharacterAdded:Wait()
end
local ok, problem = pcall(run)
RunService:UnbindFromRenderStep("M1AutoTestDrive")
if not ok then
	say("ERROR " .. tostring(problem))
end
