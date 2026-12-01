-- M47Check (PLAN.md M47): the R6 air pose. Run it twice.
-- The Command Bar cannot set GameSettingsAvatar, so the R6 run swaps the body in Play:
-- Play (1 player), client Command Bar: game.ReplicatedStorage.Remotes.TestGoToLevel:FireServer(0)
-- then the Server Command Bar:
--   local P = game:GetService("Players") local p = P:GetPlayers()[1] local old = p.Character
--   local m = P:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
--   m.Name = p.Name m:PivotTo(old:GetPivot()) p.Character = m m.Parent = workspace old:Destroy()
--   m.HumanoidRootPart:SetNetworkOwner(p)
-- then paste the whole file into the client Command Bar. R15 run: a fresh Play, Level 0, paste again.
-- Jumps in place on the level 0 spawn, in Day and in Night, with the fix off (TestR6PoseOff) and
-- on. Prints one PASS or FAIL line per check, then "done". About 15 s.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local humanoid = player.Character:WaitForChild("Humanoid") :: Humanoid
local root = player.Character.HumanoidRootPart :: BasePart
local r6 = humanoid.RigType == Enum.HumanoidRigType.R6

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M47Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function playing(animName: string): boolean -- a stopped track blending out (WeightTarget 0) does not count
	for _, track in humanoid.Animator:GetPlayingAnimationTracks() do
		if (track.Name == animName or (track.Animation and track.Animation.Name == animName)) and track.WeightTarget > 0 then
			return true
		end
	end
	return false
end

if ReplicatedStorage:GetAttribute("Level") ~= 0 then
	ReplicatedStorage.Remotes.TestGoToLevel:FireServer(0)
	task.wait(1.5)
end
local params = RaycastParams.new()
params.FilterDescendantsInstances = { player.Character }
report("headroom", workspace:Raycast(root.Position, Vector3.new(0, 25, 0), params) == nil, "nothing within 25 above the spawn")
print(string.format("[M47Check] rig %s", tostring(humanoid.RigType)))

local function toWorld(name: string)
	for _ = 1, 3 do
		if player:GetAttribute("World") == name then
			break
		end
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		task.wait(1)
	end
end

-- One jump in place. Returns the peak height of the root above take-off, and what played:
-- `rise` = R6Rise was playing on the last rising frame (the apex), `fall` = Animate's FallAnim was
-- playing once falling at 60 % of the take-off speed, `riseAfter` = R6Rise was playing on any
-- frame after the apex, `landed` = R6Rise or FallAnim still playing 0.5 s after landing.
local function jump()
	while humanoid.FloorMaterial == Enum.Material.Air do
		task.wait()
	end
	task.wait(0.5)
	local fromY, peak = root.Position.Y, 0
	local rise, fall, riseAfter, apexSeen, landedState = false, false, false, false, false
	local conn = humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Landed then
			landedState = true
		end
	end)
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	local started = os.clock()
	task.wait(0.05)
	while not landedState and os.clock() - started < 3 do
		RunService.Heartbeat:Wait()
		peak = math.max(peak, root.Position.Y - fromY)
		local vy = root.AssemblyLinearVelocity.Y
		if vy > 0 and not apexSeen then
			rise = playing("R6Rise")
		elseif vy <= 0 then
			if apexSeen then
				riseAfter = riseAfter or playing("R6Rise")
			end
			apexSeen = true -- one frame of grace for the stop
			if vy < -0.6 * humanoid.JumpPower then
				fall = fall or playing("FallAnim")
			end
		end
	end
	conn:Disconnect()
	task.wait(0.5)
	return peak, rise, fall, riseAfter, playing("R6Rise") or playing("FallAnim")
end

local heights = {}
for _, world in { "Day", "Night" } do
	toWorld(world)
	report("in " .. world, player:GetAttribute("World") == world, "World " .. tostring(player:GetAttribute("World")))
	player:SetAttribute("TestR6PoseOff", true)
	local off = jump()
	player:SetAttribute("TestR6PoseOff", false)
	local on, rise, fall, riseAfter, landed = jump()
	heights[world] = on
	report(world .. " height unchanged", math.abs(on - off) < 0.15, string.format("peak %.2f with the fix, %.2f without", on, off))
	if r6 then
		report(world .. " jump pose at the apex", rise, "R6Rise playing on the last rising frame")
		report(world .. " jump pose gone after the apex", not riseAfter, "R6Rise stopped once falling")
		if world == "Night" then -- Day lands about when Animate's 0.3 s timer runs out
			report("Night fall pose while falling", fall, "Animate's FallAnim playing at 60 % fall speed")
		end
		report(world .. " landing", not landed, "neither R6Rise nor FallAnim 0.5 s after landing")
	else
		report(world .. " R15 untouched", not rise and not riseAfter, "R6Rise never played")
	end
end
report("Night jump twice the Day jump", math.abs(heights.Night / heights.Day - 2) < 0.2, string.format("Day %.2f, Night %.2f", heights.Day, heights.Night))
player:SetAttribute("TestR6PoseOff", nil)
print(string.format("[M47Check] done, %d failed", failed))
