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
local lens = player.Backpack:WaitForChild("Portal Gun", 5) or player.Character:FindFirstChild("Portal Gun")
if lens then
	player.Character.Humanoid:EquipTool(lens)
	task.wait(1)
	-- The real tool is hidden on this client and a copy is drawn in front of the camera.
	local camera = workspace.CurrentCamera
	local view = camera:FindFirstChild("LensView")
	local barrel = view and view:FindFirstChild("Barrel")
	local onScreen, x, y = false, 0, 0
	if barrel then
		local point, visible = camera:WorldToViewportPoint(barrel.Position)
		onScreen, x, y = visible, point.X / camera.ViewportSize.X, point.Y / camera.ViewportSize.Y
	end
	local hidden = true
	for _, p in lens:GetChildren() do
		if p:IsA("BasePart") and p.LocalTransparencyModifier < 0.99 then
			hidden = false
		end
	end
	report(
		"Lens in view",
		onScreen and x > 0.5 and y > 0.5 and hidden,
		string.format("LensView barrel on screen %s at %.2f, %.2f of the screen (wanted the bottom right quarter), real tool hidden %s", tostring(onScreen), x, y, tostring(hidden))
	)
else
	report("Lens in view", false, "no Lens in the Backpack on the test course")
end

print(string.format("[M19Check] done: %d failed", failed))
