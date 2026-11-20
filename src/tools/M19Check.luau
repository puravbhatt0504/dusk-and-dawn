-- M19Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M19 checks from PLAN.md
-- (first person only): camera mode, camera in the head, the crosshair dot, the Lens in view.
-- About 5 seconds, solo. Needs SetupPlace run first. `M2Check` to `M18Check` are run on their own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M19Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

report("camera mode", player.CameraMode == Enum.CameraMode.LockFirstPerson, tostring(player.CameraMode))

task.wait(1)
local head = player.Character:WaitForChild("Head")
local gap = (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude
report("camera in the head", gap < 1.5, string.format("%.2f studs from the head (limit 1.5)", gap))

local dot = player.PlayerGui:WaitForChild("HUD"):FindFirstChild("Crosshair")
local dotText = "missing"
if dot then
	dotText = string.format("visible %s, AnchorPoint %s, Position %s", tostring(dot.Visible), tostring(dot.AnchorPoint), tostring(dot.Position))
end
report("crosshair dot", dot ~= nil and dot.Visible and dot.AnchorPoint == Vector2.new(0.5, 0.5) and dot.Position == UDim2.fromScale(0.5, 0.5), dotText)

-- The Lens is given on the test course (level 0) and on the portal levels.
ReplicatedStorage.Remotes.TestGoToLevel:FireServer(0)
task.wait(2)
local lens = player.Backpack:WaitForChild("Lens", 5) or player.Character:FindFirstChild("Lens")
if lens then
	player.Character.Humanoid:EquipTool(lens)
	task.wait(1)
	local worst, count = 0, 0
	for _, p in lens:GetDescendants() do
		if p:IsA("BasePart") then
			count += 1
			worst = math.max(worst, p.LocalTransparencyModifier)
		end
	end
	report("Lens in view", count > 0 and worst < 0.1, string.format("%d parts, highest LocalTransparencyModifier %.2f (limit 0.1)", count, worst))
else
	report("Lens in view", false, "no Lens in the Backpack on the test course")
end

print(string.format("[M19Check] done: %d failed", failed))
