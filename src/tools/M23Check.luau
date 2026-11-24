-- M23Check (PLAN.md M23): paste into the Command Bar during Play (client view). Goes to Level 5
-- for the gun unless it is on a Lens level or the test course. Prints PASS, FAIL or SKIP per line, then "done".
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M23Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local level = game:GetService("ReplicatedStorage"):GetAttribute("Level")
if not (level == 0 or (typeof(level) == "number" and level >= 5)) then
	game:GetService("ReplicatedStorage").Remotes.TestGoToLevel:FireServer(5) -- a Lens level (as M16Check does)
	task.wait(3)
	character = player.Character or player.CharacterAdded:Wait()
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
end
local lens = character:FindFirstChild("Portal Gun") or player.Backpack:WaitForChild("Portal Gun", 5)
if not lens then
	print("[M23Check] FAIL  gun  no Lens tool on Level 5")
	return
end
local handle = lens:WaitForChild("Handle") :: BasePart
report("muzzle", handle:FindFirstChild("Muzzle") ~= nil, "Handle.Muzzle attachment")

-- 1. The mesh gun, once PortalGunMesh is imported (the Handle is then an invisible part and
-- every other part a MeshPart welded to it).
local barrel = lens:FindFirstChild("Barrel")
if barrel and barrel:IsA("MeshPart") then
	local bad = {}
	for _, p in lens:GetChildren() do
		if p:IsA("BasePart") and p ~= handle then
			local weld = p:FindFirstChildOfClass("WeldConstraint")
			if not (p:IsA("MeshPart") and weld and weld.Part0 == handle) then
				table.insert(bad, p.Name)
			end
		end
	end
	report("mesh gun", #bad == 0, "parts that are not welded MeshParts: " .. (if #bad == 0 then "none" else table.concat(bad, ", ")))
else
	print("[M23Check] SKIP  mesh gun  PortalGunMesh not imported yet (build-checklists 4.5d)")
end

-- 2. Recoil and the bolt.
humanoid:EquipTool(lens)
task.wait(0.6) -- the raise is over after 0.25 s
local view = camera:WaitForChild("LensView", 2) :: Model?
if not view then
	report("view", false, "no Camera.LensView after equipping")
	return
end
local function rel()
	return camera.CFrame:PointToObjectSpace(view:GetPivot().Position)
end
local bolts = 0
local conn = camera.ChildAdded:Connect(function(child)
	if child.Name == "Bolt" then
		bolts += 1
	end
end)
local rest = rel()
local t0 = os.clock()
lens:Activate()
RunService.RenderStepped:Wait()
RunService.RenderStepped:Wait()
local kicked = rel()
report("bolt", bolts == 1 and os.clock() - t0 <= 0.1, string.format("%d bolt(s) after %.3f s", bolts, os.clock() - t0))
report("recoil", kicked.Z - rest.Z >= 0.2, string.format("moved back %.2f studs", kicked.Z - rest.Z))
task.wait(0.4)
local back = (rel() - rest).Magnitude
report("recoil returns", back <= 0.05, string.format("%.3f studs from rest after 0.4 s", back))

-- 3. Cooldown: two clicks 0.2 s apart make one bolt.
task.wait(0.7)
bolts = 0
lens:Activate()
task.wait(0.2)
lens:Activate()
task.wait(0.3)
report("cooldown", bolts == 1, string.format("%d bolt(s) from two clicks 0.2 s apart", bolts))
conn:Disconnect()
print(string.format("[M23Check] done: %d failed", failed))
