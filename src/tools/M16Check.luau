-- M16Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M16 checks from PLAN.md
-- (the Portal Lens, 2.14) on the portal lane of the test course and prints one line per
-- check. About 25 seconds, solo. Needs SetupPlace (ShootPortal, ServerStorage.Lens) and
-- BuildM1Course (the lane) run first. With two players it prints SKIP for the partner check:
-- do that one by hand (the partner walks through your pair).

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
	print(string.format("[M16Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function world()
	return player:GetAttribute("World") or "Day"
end
local function root(): BasePart
	return player.Character.HumanoidRootPart
end

-- 1. The pure functions, including portalSpot and throughPortal.
local ok, problem = pcall(Shared.selfTest)
report("Shared self-test", ok, tostring(problem or "ok"))

if ReplicatedStorage:GetAttribute("Level") ~= 0 then
	remotes.TestGoToLevel:FireServer(0)
	task.wait(2)
end
if not lane:FindFirstChild("LensWall_Both") then
	report("portal lane", false, "LensWall_Both is missing: run src/tools/BuildM1Course.luau")
	return
end

-- The Lens is in the Backpack on the test course; hold it (the server only shoots for a holder).
local lens = player.Backpack:WaitForChild("Portal Gun", 5) or player.Character:FindFirstChild("Portal Gun")
report("Lens given on the test course", lens ~= nil, if lens then "found" else "no Lens in the Backpack")
if not lens then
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
local function mine(w: string): BasePart?
	for _, portal in workspace:WaitForChild("Portals"):GetChildren() do
		if portal:GetAttribute("OwnerUserId") == player.UserId and portal:GetAttribute("World") == w then
			return portal
		end
	end
	return nil
end
local STAND = CFrame.lookAt(O + Vector3.new(-26, 3, -38), O + Vector3.new(-26, 3, -50))
local function stand()
	root().CFrame = STAND
	root().AssemblyLinearVelocity = Vector3.zero
	task.wait(0.4)
end
-- Shoot at the front face (+Z) of a lane wall, 5 above the ground; returns the refusals seen.
local function shoot(wallName: string): { string }
	local wall = lane[wallName]
	table.clear(denials)
	remotes.ShootPortal:FireServer(Vector3.new(wall.Position.X, O.Y + 5, wall.Position.Z + wall.Size.Z / 2))
	task.wait(1) -- also more than PortalCooldown, so the next shot counts
	return table.clone(denials)
end
local function goTo(w: string)
	if world() ~= w then
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		task.wait(1.2)
	end
end

-- 2. Wrong part and too small (2.14).
goTo("Day")
stand()
local seen = shoot("PlainWall")
report("plain wall", #seen == 1 and seen[1] == "Portals only stick to lens walls" and not mine("Day"), "refusals: " .. table.concat(seen, ", "))
seen = shoot("LensWall_Narrow")
report("3-wide lens wall", #seen == 1 and seen[1] == "Not enough room" and not mine("Day"), "refusals: " .. table.concat(seen, ", "))

-- 3. A Day portal, then a walk-in with no pair yet.
seen = shoot("LensWall_Both")
local dayPortal = mine("Day")
local dayLook = if dayPortal then string.format("Transparency %.2f", dayPortal.Transparency) else "missing"
report("Day portal placed and seen in Day", dayPortal ~= nil and #seen == 0 and dayPortal.Transparency < 1, "Day portal " .. dayLook .. ", refusals " .. #seen)
-- Inside the front 3 studs, at the height of the root while standing.
local function inFrontOf(portal: BasePart): CFrame
	local spot = portal.Position + portal.CFrame.LookVector * 1.5
	spot = Vector3.new(spot.X, O.Y + 3, spot.Z)
	return CFrame.lookAt(spot, spot - portal.CFrame.LookVector)
end
if dayPortal then
	table.clear(denials)
	root().CFrame = inFrontOf(dayPortal)
	task.wait(1)
	report(
		"walk-in with one portal refused",
		world() == "Day" and table.find(denials, "Shoot the other portal first") ~= nil,
		"World " .. world() .. ", refusals: " .. table.concat(denials, ", ")
	)
	stand()
end

-- 4. The Night portal; each portal only shows in its own world.
goTo("Night")
seen = shoot("LensWall_Night")
local nightPortal = mine("Night")
local nightLook = if nightPortal then string.format("%.2f", nightPortal.Transparency) else "missing"
dayLook = if dayPortal then string.format("%.2f", dayPortal.Transparency) else "missing"
report(
	"Night portal placed, each portal only in its world",
	nightPortal ~= nil and #seen == 0 and nightPortal.Transparency < 1 and dayPortal ~= nil and dayPortal.Transparency == 1,
	"in Night: Night portal Transparency " .. nightLook .. ", Day portal Transparency " .. dayLook
)

-- 5. 10 walks through the pair: 10 world changes, no echo made.
if dayPortal and nightPortal then
	local changes, newEchoes = 0, 0
	local worldConnection = player:GetAttributeChangedSignal("World"):Connect(function()
		changes += 1
	end)
	local echoConnection = workspace:WaitForChild("Echoes").ChildAdded:Connect(function()
		newEchoes += 1
	end)
	for _ = 1, 10 do
		local before = changes
		root().CFrame = inFrontOf(if world() == "Day" then dayPortal else nightPortal)
		local started = os.clock()
		while changes == before and os.clock() - started < 1.5 do
			task.wait()
		end
		task.wait(0.7) -- PortalCooldown
	end
	worldConnection:Disconnect()
	echoConnection:Disconnect()
	report("10 walks through the pair (2.14)", changes == 10 and newEchoes == 0, string.format("%d world changes (wanted 10), %d echoes made (wanted 0)", changes, newEchoes))
else
	report("10 walks through the pair (2.14)", false, "the pair is missing")
end

-- 6. Someone else using my pair needs a second player.
if #Players:GetPlayers() < 2 then
	print("[M16Check] SKIP  partner uses the pair  needs a second player (Test tab: server and 2 clients)")
else
	print("[M16Check] SKIP  partner uses the pair  by hand: the partner walks into one of your portals")
end

stand()
logConnection:Disconnect()
print(string.format("[M16Check] done: %d failed", failed))
