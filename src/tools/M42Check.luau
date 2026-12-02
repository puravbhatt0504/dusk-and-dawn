-- M42Check (PLAN.md M42): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). Level 6, Frost Isles: the layout facts, then each site solved the
-- way its hint says, with real shots, switches and walk-ins. Prints one PASS or FAIL line per
-- check, then "done". About 60 seconds. Uses the Studio-only TestGoToLevel and TestSwitch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = require(ReplicatedStorage.Shared)
local remotes = ReplicatedStorage.Remotes
local player = Players.LocalPlayer
local O = Vector3.new(3000, 0, 0)
local V = Vector3.new

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M42Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end

local okSelf, problem = pcall(Shared.selfTest)
report("Shared self-test", okSelf, tostring(problem or "ok"))

-- Every Notify heard while the check runs (as M40Check).
local got = {}
local conn = remotes.Notify.OnClientEvent:Connect(function(kind, data)
	table.insert(got, { kind = kind, text = if type(data) == "table" then tostring(data.text) else "" })
end)
local function heard(kind, text, from, seconds)
	local t = os.clock()
	repeat
		for i = from + 1, #got do
			if got[i].kind == kind and got[i].text == text then
				return true
			end
		end
		task.wait(0.05)
	until os.clock() - t > seconds
	return false
end

local mark = #got
remotes.TestGoToLevel:FireServer(6)
heard("Toast", Shared.sealText("", nil), mark, 6)
local six = workspace.Levels.Level6
local function get(name)
	return six:FindFirstChild(name, true)
end
local function world()
	return player:GetAttribute("World") or "Day"
end
local function root(): BasePart
	return player.Character.HumanoidRootPart
end
local function worldOf(p)
	return if p and CollectionService:HasTag(p, "DayOnly") then "Day" elseif p and CollectionService:HasTag(p, "NightOnly") then "Night" else "Both"
end

-- Terrain above KillY (-50) at this spot (from y 60 down, water ignored).
local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { workspace.Terrain }
onlyTerrain.IgnoreWater = true
local function land(x, z)
	local hit = workspace:Raycast(O + V(x, 60, z), V(0, -200, 0), onlyTerrain)
	return hit ~= nil and hit.Position.Y > -50
end

-- 1. The floes: Day, Night, Day, 8 wide, gaps of 4, and the only way off the hub.
local f1, f2, f3 = get("Floe1"), get("Floe2"), get("Floe3")
local floesOk = f1 and f2 and f3 and worldOf(f1) == "Day" and worldOf(f2) == "Night" and worldOf(f3) == "Day"
	and f2.Size.X == 8 and math.abs(f2.Position.Z - f1.Position.Z - 12) < 0.01 and math.abs(f3.Position.Z - f2.Position.Z - 12) < 0.01
local channel = 0
for z = -184, -152, 2 do
	channel += if land(12, z) then 1 else 0
end
report("floes", floesOk and channel == 0 and land(12, -194) and land(12, -142),
	string.format("worlds and gaps %s, terrain in the channel at %d spots, hub %s, shelf %s", tostring(floesOk), channel, tostring(land(12, -194)), tostring(land(12, -142))))

-- 2. The moat round the dais: no terrain for z 154..172, ground under the plate and the walk-in spot.
local moat = 0
for _, x in { 40, 52 } do
	for z = 154, 172, 2 do
		moat += if land(x, z) then 1 else 0
	end
end
report("moat", moat == 0 and land(52, 204) and land(40, 186) and land(40, 140), string.format("terrain in the moat at %d spots", moat))

-- 3. The pillars: tops 20 and 40, at least 20 apart (no night jump crosses).
local p1, p2 = get("Pillar_A1"), get("Pillar_A2")
local top1, top2 = p1.Position.Y + p1.Size.Y / 2, p2.Position.Y + p2.Size.Y / 2
local dx = math.max(0, math.abs(p2.Position.X - p1.Position.X) - (p1.Size.X + p2.Size.X) / 2)
local dz = math.max(0, math.abs(p2.Position.Z - p1.Position.Z) - (p1.Size.Z + p2.Size.Z) / 2)
local apart = math.sqrt(dx * dx + dz * dz)
report("pillars", top1 == 20 and top2 == 40 and apart >= 20, string.format("tops %.1f and %.1f, %.1f apart", top1, top2, apart))

-- 4. The watcher: the plate inside the sweep, the walk-in spot outside its reach.
local sweeper = get("Sweeper_Watcher_B")
local beam = sweeper and sweeper:FindFirstChild("Beam")
local pivot = sweeper and sweeper.PrimaryPart
local plateB, nearB = get("PlateSeal_B"), get("Panel_B_Near")
local toPlate = plateB.Position - pivot.Position
local plateAngle = math.deg(math.atan2(toPlate.X, -toPlate.Z))
local exitSpot = nearB.Position + nearB.CFrame.LookVector * (nearB.Size.Z / 2 + 3.5)
local exitFar = (Vector3.new(exitSpot.X, 0, exitSpot.Z) - Vector3.new(pivot.Position.X, 0, pivot.Position.Z)).Magnitude
report("watcher",
	sweeper:GetAttribute("SweepDegrees") == 120 and beam and beam.Size.Z == 22 and worldOf(beam) == "Day" and CollectionService:HasTag(beam, "Hazard")
		and Vector3.new(toPlate.X, 0, toPlate.Z).Magnitude < 22 and math.abs(plateAngle) <= 60 and exitFar >= 25,
	string.format("plate %.1f from the pivot at %.0f degrees, the walk-in spot %.1f away", Vector3.new(toPlate.X, 0, toPlate.Z).Magnitude, plateAngle, exitFar))

-- The Lens in hand, then the helpers that play the level.
local lens = player.Backpack:WaitForChild("Portal Gun", 5) or player.Character:FindFirstChild("Portal Gun")
if lens and lens.Parent ~= player.Character then
	player.Character.Humanoid:EquipTool(lens)
	task.wait(0.5)
end
local function mine(w: string): BasePart?
	for _, portal in workspace:WaitForChild("Portals"):GetChildren() do
		if portal:GetAttribute("OwnerUserId") == player.UserId and portal:GetAttribute("World") == w then
			return portal
		end
	end
	return nil
end
local function stand(at: Vector3, look: Vector3)
	root().CFrame = CFrame.lookAt(O + at, O + Vector3.new(look.X, at.Y, look.Z))
	root().AssemblyLinearVelocity = Vector3.zero
	task.wait(0.4)
end
local function goTo(w: string)
	if world() ~= w then
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		local t = os.clock()
		repeat
			task.wait(0.05)
		until world() == w or os.clock() - t > 2
		task.wait(0.3)
	end
end
-- Shoots at a panel's front face (`lift` above its centre); true when this world's portal is on it.
local function shoot(name: string, lift: number?): boolean
	local panel = get("Panel_" .. name)
	local front = panel.Position + panel.CFrame.LookVector * (panel.Size.Z / 2)
	remotes.ShootPortal:FireServer(front + Vector3.new(0, lift or 0, 0))
	task.wait(0.8) -- also more than PortalCooldown
	local portal = mine(world())
	return portal ~= nil and (portal.Position - front).Magnitude < 5
end
-- Into my portal of this world; true when the world changed.
local function walkIn(): boolean
	local w = world()
	local portal = mine(w)
	if not portal then
		return false
	end
	local spot = portal.Position + portal.CFrame.LookVector * 1.5 - Vector3.new(0, 1.5, 0)
	root().CFrame = CFrame.lookAt(spot, spot - portal.CFrame.LookVector)
	local t = os.clock()
	repeat
		task.wait(0.05)
	until world() ~= w or os.clock() - t > 2
	task.wait(0.5)
	return world() ~= w
end
local function y()
	return root().Position.Y - O.Y
end

-- 5. Gold: Night portal on A_Mid, E, Day portal on A_Low, walk in; then A_High, E, A_Mid, walk in.
stand(V(276, 3.5, -196), V(330, 0, -200))
task.wait(0.6)
goTo("Night")
stand(V(290, 3, -200), V(336, 0, -206))
local g1 = shoot("A_Mid", 3)
goTo("Day")
local g2 = shoot("A_Low")
local in1 = walkIn()
local onP1 = world() == "Night" and y() > 21 and y() < 26
stand(V(348, 23.5, -196), V(392, 0, -236))
local g3 = shoot("A_High", 3)
goTo("Day")
stand(V(331, 23.5, -206), V(336, 0, -206))
local g4 = shoot("A_Mid")
local in2 = walkIn()
local onP2 = world() == "Night" and y() > 41 and y() < 46
mark = #got
stand(V(388, 43.5, -244), V(388, 0, -250))
local gold = heard("Toast", Shared.sealText("A", "A"), mark, 3)
report("gold solved", g1 and g2 and in1 and onP1 and g3 and g4 and in2 and onP2 and gold,
	string.format("shots %s %s %s %s, walk-ins %s %s, on pillar 1 %s, on pillar 2 %s, toast %s", tostring(g1), tostring(g2), tostring(g3), tostring(g4), tostring(in1), tostring(in2), tostring(onP1), tostring(onP2), tostring(gold)))

-- 6. Teal: Night portal on B_Near, Day portal on B_Far, walk in by day; on the plate at night,
-- switch to Day while the beam is 45 or more degrees away and swinging further.
stand(V(80, 3.5, 96), V(40, 0, 140))
task.wait(0.6)
goTo("Night")
stand(V(40, 3, 140), V(40, 0, 190))
local t1 = shoot("B_Near")
goTo("Day")
local t2 = shoot("B_Far")
local t3 = walkIn()
local onDais = world() == "Night" and (root().Position - (O + V(40, 3, 186.5))).Magnitude < 6
stand(V(52, 3.5, 204), V(52, 0, 190))
local function angle()
	local look = pivot.CFrame.LookVector
	return math.abs(math.deg(math.atan2(look.X, -look.Z)))
end
local prev, started, away = angle(), os.clock(), false
repeat
	task.wait()
	local a = angle()
	away = a >= 45 and a > prev
	prev = a
until away or os.clock() - started > 8
local before = root().Position
mark = #got
goTo("Day")
local teal = heard("Toast", Shared.sealText("AB", "B"), mark, 2)
local stayed = (root().Position - before).Magnitude < 4
stand(V(40, 3, 186.5), V(40, 0, 180))
goTo("Night")
report("teal solved", t1 and t2 and t3 and onDais and away and teal and stayed,
	string.format("shots %s %s, walk-in %s, on the dais at night %s, beam away %s, toast %s, not respawned %s", tostring(t1), tostring(t2), tostring(t3), tostring(onDais), tostring(away), tostring(teal), tostring(stayed)))

-- 7. Violet: Night portal on C_West, Day portal on C_North: both receivers lit at once.
stand(V(250, 3.5, 116), V(283, 0, 160))
task.wait(0.6)
goTo("Night")
stand(V(283, 3, 160), V(299, 0, 160))
local v1 = shoot("C_West")
goTo("Day")
stand(V(340, 3, 116), V(340, 0, 101))
mark = #got
local v2 = shoot("C_North")
local recvN, recvD = get("Receiver_C_Night"), get("Receiver_C_Day")
local t = os.clock()
repeat
	task.wait(0.05)
until (recvN:GetAttribute("Lit") and recvD:GetAttribute("Lit")) or os.clock() - t > 3
local violet = heard("Toast", Shared.sealText("ABC", "C"), mark, 3)
report("violet solved", v1 and v2 and recvN:GetAttribute("Lit") == true and recvD:GetAttribute("Lit") == true and violet,
	string.format("shots %s %s, night receiver %s, day receiver %s, toast %s", tostring(v1), tostring(v2), tostring(recvN:GetAttribute("Lit")), tostring(recvD:GetAttribute("Lit")), tostring(violet)))

-- 8. The gates sink and the bridge is open.
task.wait(3)
local low = {}
for _, site in { "A", "B", "C" } do
	local gate = get("SealGate_" .. site)
	table.insert(low, string.format("%s %.1f", site, gate.Position.Y - O.Y))
	if gate.Position.Y - O.Y > 9 - 15 then
		low.closed = true
	end
end
local bridge = get("Pass_Floor") -- M54: the vault's passage replaced Bridge_Exit; it runs along its x axis
local along = RaycastParams.new()
along.FilterType = Enum.RaycastFilterType.Include
along.FilterDescendantsInstances = { six }
local hit = workspace:Raycast(Vector3.new(bridge.Position.X, O.Y + 4, bridge.Position.Z) - bridge.CFrame.RightVector * 15, bridge.CFrame.RightVector * 50, along)
local blocked = hit ~= nil and string.find(hit.Instance.Name, "^SealGate_") ~= nil
report("gates open", not low.closed and not blocked, "gate heights " .. table.concat(low, ", ") .. ", the bridge ray hits " .. (if hit then hit.Instance.Name else "nothing"))

conn:Disconnect()
print(string.format("[M42Check] done: %d failed", failed))
