-- M38Check (PLAN.md M38): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). The F inspect of the held gun. Prints one PASS or FAIL line per check,
-- then "done". About 10 seconds. Uses the Studio-only TestGoToLevel and TestInspect hooks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M38Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(test, seconds)
	local t = os.clock()
	while not test() and os.clock() - t < seconds do
		task.wait(0.05)
	end
	return test()
end
local function lens()
	return player.Backpack:FindFirstChild("Portal Gun") or (player.Character and player.Character:FindFirstChild("Portal Gun"))
end
-- where the first-person gun sits, from the camera
local function held()
	local view = camera:FindFirstChild("LensView")
	return view and view.PrimaryPart and camera.CFrame:ToObjectSpace(view.PrimaryPart.CFrame)
end
local function apart(a, b)
	local turn = math.deg(math.acos(math.clamp(a.LookVector:Dot(b.LookVector), -1, 1)))
	return (a.Position - b.Position).Magnitude, turn
end

ReplicatedStorage.Remotes.TestGoToLevel:FireServer(5)
waitFor(lens, 8)
task.wait(1.5)
local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
humanoid:EquipTool(lens())
camera.CameraType = Enum.CameraType.Scriptable -- a still camera: no sway
camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + Vector3.new(1, 0, 0))
waitFor(held, 2)
task.wait(0.6) -- the raise is over
local rest = held()
report("the gun is held in first person", rest ~= nil, rest and tostring(rest.Position))

-- 1. F turns it over and brings it in.
player:SetAttribute("TestInspect", os.clock())
task.wait(0.9)
local mid = held()
local moved, turned = 0, 0
if rest and mid then
	moved, turned = apart(rest, mid)
end
report("F brings the gun in and turns it", moved > 0.5 and turned > 45, string.format("moved %.2f, turned %.0f", moved, turned))

-- 2. It goes back by itself.
task.wait(2.3)
local back = held()
local d, a = 99, 99
if rest and back then
	d, a = apart(rest, back)
end
report("it is back where it was after 2.8 s", d < 0.05 and a < 2, string.format("off %.3f, %.1f degrees", d, a))

-- 3. Putting the gun away ends it.
player:SetAttribute("TestInspect", os.clock())
task.wait(0.5)
humanoid:UnequipTools()
task.wait(0.2)
humanoid:EquipTool(lens())
waitFor(held, 2)
task.wait(0.6) -- 1.3 s in, the inspect would be at its widest
local again = held()
d, a = 99, 99
if rest and again then
	d, a = apart(rest, again)
end
report("putting the gun away ends the inspect", d < 0.05 and a < 2, string.format("off %.3f, %.1f degrees", d, a))

camera.CameraType = Enum.CameraType.Custom
print(string.format("[M38Check] done: %d failed", failed))
