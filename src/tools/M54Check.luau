-- M54Check (PLAN.md M54): build Levels 8 to 10 first, press Play (1 player), then paste the whole
-- file into the Command Bar (it runs on the client). Levels 8 to 10: the layout counts, the exit
-- vaults sealed, Level 8's hub and three sites solved with real shots, switches and echoes
-- (mirrors), Level 9's ember plate timing, Level 10's clock bridge and lantern-only exit. Prints
-- one PASS or FAIL line per check, then "done". About 70 seconds. Uses the Studio-only
-- TestGoToLevel, TestSwitch and TestLatch. Saves nothing (no level is completed, no shard taken).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = require(ReplicatedStorage.Shared)
local remotes = ReplicatedStorage.Remotes
local player = Players.LocalPlayer
local V = Vector3.new

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M54Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end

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
local function waitFor(test, seconds)
	local t = os.clock()
	repeat
		if test() then
			return true
		end
		task.wait(0.05)
	until os.clock() - t > seconds
	return test()
end

local folder, O -- the level being checked and its origin
local function get(name)
	return folder:FindFirstChild(name, true)
end
local function world()
	return player:GetAttribute("World") or "Day"
end
local function root(): BasePart
	return player.Character.HumanoidRootPart
end
local function worldOf(p)
	return if CollectionService:HasTag(p, "DayOnly") then "Day" elseif CollectionService:HasTag(p, "NightOnly") then "Night" else "Both"
end
local function stand(at: Vector3, look: Vector3?)
	look = look or (at + V(1, 0, 0))
	root().CFrame = CFrame.lookAt(O + at, O + V(look.X, at.Y, look.Z))
	root().AssemblyLinearVelocity = Vector3.zero
	task.wait(0.4)
end
local function goTo(w: string)
	if world() ~= w then
		player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
		waitFor(function()
			return world() == w
		end, 2)
	end
end
local function mine(w: string): BasePart?
	for _, portal in workspace:WaitForChild("Portals"):GetChildren() do
		if portal:GetAttribute("OwnerUserId") == player.UserId and portal:GetAttribute("World") == w then
			return portal
		end
	end
	return nil
end
local function shoot(name: string): boolean
	local panel = get("Panel_" .. name)
	local front = panel.Position + panel.CFrame.LookVector * (panel.Size.Z / 2)
	remotes.ShootPortal:FireServer(front)
	task.wait(0.8)
	local portal = mine(world())
	return portal ~= nil and (portal.Position - front).Magnitude < 5
end
local function lit(name)
	return get(name):GetAttribute("Lit") == true
end
local function arrive(n: number)
	local mark = #got
	remotes.TestGoToLevel:FireServer(n)
	local ok = heard("Toast", Shared.sealText("", nil, n), mark, 6)
	folder = workspace.Levels["Level" .. n]
	O = V(({ [5] = 2400, [6] = 3000, [8] = 5000, [9] = 5700, [10] = 6400 })[n], 0, 0)
	task.wait(0.5)
	return ok
end

-- Tagged parts of the folder, and the Signal names its plates, receivers and movers use.
local function counts()
	local c = { Checkpoint = 0, Cube = 0, LaserEmitter = 0, LaserReceiver = 0, PortalWall = 0, Mirror = 0, Pedestal = 0, Zone = 0, ember = 0, signals = 0 }
	local names = {}
	for _, p in folder:GetDescendants() do
		for tag in c do
			if CollectionService:HasTag(p, tag) then
				c[tag] += 1
			end
		end
		local signal = p:GetAttribute("Signal")
		if signal and not names[signal] then
			names[signal] = true
			c.signals += 1
		end
		if (p:GetAttribute("HoldTime") or 0) > 0 then
			c.ember += 1
		end
	end
	return c
end
local function countText(c)
	return string.format("checkpoints %d, signals %d, cubes %d, emitters %d, receivers %d, walls %d, mirrors %d, pedestals %d, zones %d, ember %d",
		c.Checkpoint, c.signals, c.Cube, c.LaserEmitter, c.LaserReceiver, c.PortalWall, c.Mirror, c.Pedestal, c.Zone, c.ember)
end

-- Level 8, 12.3: 26 rays from the Dawn Gate each stop on a vault part first (or, going down, the
-- ground under the floor); nothing tagged inside; every vault part untagged and solid.
local function vaultSealed(G: Vector3, turn: number?)
	local spin = CFrame.Angles(0, math.rad(turn or 0), 0) -- M54: Level 6's vault is turned -90
	G = O + G
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, folder:FindFirstChild("DawnGate"), workspace:FindFirstChild("Lasers"), workspace:FindFirstChild("Echoes") }
	local leaks = {}
	for dx = -1, 1 do
		for dy = -1, 1 do
			for dz = -1, 1 do
				if dx ~= 0 or dy ~= 0 or dz ~= 0 then
					local hit = workspace:Raycast(G + spin * V(30, 4, 0), V(dx, dy, dz).Unit * 200, params)
					local name = if hit then hit.Instance.Name else "nothing"
					local inVault = hit ~= nil and hit.Instance:IsDescendantOf(folder) and (string.find(name, "^Vault_") or string.find(name, "^Pass_") or string.find(name, "^SealGate_")) ~= nil
					if not (inVault or (hit and hit.Instance == workspace.Terrain and dy < 0)) then
						table.insert(leaks, string.format("(%d,%d,%d) %s", dx, dy, dz, name))
					end
				end
			end
		end
	end
	local inside, loose = {}, {}
	for _, p in folder:GetDescendants() do
		if p:IsA("BasePart") then
			local at = spin:Inverse() * (p.Position - G)
			for _, tag in { "PortalWall", "Checkpoint", "Pedestal", "Cube", "Plate" } do
				if CollectionService:HasTag(p, tag) and at.X > -28 and at.X < 44 and math.abs(at.Z) < 18 then
					table.insert(inside, p.Name)
				end
			end
			local vaultPart = string.find(p.Name, "^Vault_") or string.find(p.Name, "^Pass_") or string.find(p.Name, "^SealGate_")
			if vaultPart and (worldOf(p) ~= "Both" or not p.CanCollide or CollectionService:HasTag(p, "PortalWall")) then
				table.insert(loose, p.Name)
			end
		end
	end
	return #leaks == 0 and #inside == 0 and #loose == 0,
		string.format("leaks: %s; inside: %s; not untagged and solid: %s", table.concat(leaks, ", "), table.concat(inside, ", "), table.concat(loose, ", "))
end
-- 12.4: what a ray down the passage, from its mouth to the exit, hits first.
local function passageHit(G: Vector3, turn: number?): string
	local spin = CFrame.Angles(0, math.rad(turn or 0), 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(O + G + spin * V(-34, 4, 0), spin * V(64, 0, 0), params)
	return if hit then hit.Instance.Name else "nothing"
end

-- Every hint of Levels 8 to 10 is there and at most 160 characters; Level Select has 10 cards.
local hintsBad = {}
for level, orders in { [8] = { 0, 1, 2, 3 }, [9] = { 0, 1, 2, 3 }, [10] = { 0, 1, 2, 3, 10, 11, 12, 13 } } do
	for _, order in orders do
		for _, mode in { "Solo", "Duo" } do
			local entry = Shared.Hints[level][order]
			local text = Shared.hintText(level, order, mode)
			if entry == nil or #text > 160 then
				table.insert(hintsBad, level .. "/" .. order .. " " .. mode)
			end
		end
	end
end
report("hints 8 to 10", #hintsBad == 0, "bad: " .. table.concat(hintsBad, ", "))
local cards = 0
local page = player.PlayerGui.HUD.Menu.Levels
for n = 1, 10 do
	cards += if page:FindFirstChild("Level" .. n) then 1 else 0
end
report("Level Select has 10 cards", cards == 10 and page.Level10.Text == "10    Dawnspire", cards .. " cards")

local function holdLens() -- the Lens comes with Levels 5 and up
	local lens = player.Character:FindFirstChild("Portal Gun") or player.Backpack:WaitForChild("Portal Gun", 5)
	if lens and lens.Parent ~= player.Character then
		player.Character.Humanoid:EquipTool(lens)
		task.wait(0.5)
	end
end

----------------------------------------------------------------------------------------
-- Level 8: Mirage Mesas
----------------------------------------------------------------------------------------
report("Level 8 goal toast", arrive(8), "sealText with ember")
local c8 = counts()
local mirrorsOk = true
for _, m in CollectionService:GetTagged("Mirror") do
	if m:IsDescendantOf(folder) and worldOf(m) == "Both" then
		mirrorsOk = false
	end
end
report("Level 8 counts", c8.Checkpoint == 4 and c8.signals == 8 and c8.Cube == 1 and c8.LaserEmitter == 4 and c8.LaserReceiver == 4 and c8.PortalWall == 8 and c8.Mirror == 5 and mirrorsOk,
	countText(c8) .. ", every mirror in one world " .. tostring(mirrorsOk))
local sealed8, why8 = vaultSealed(V(392, 0, -30))
report("Level 8 vault sealed", sealed8, why8)
holdLens()

-- Hub: the echo on the sun plate turns the night mirror; the receiver lights, the gate sinks and stays.
local gate8 = get("Gate_Hub")
local gateY = gate8.Position.Y
local darkFirst = not lit("Receiver_Hub")
stand(V(0, 3.5, 220))
goTo("Night")
local hubLit = waitFor(function()
	return lit("Receiver_Hub")
end, 4)
local gateDown = waitFor(function()
	return gate8.Position.Y <= gateY - 30
end, 4)
goTo("Day") -- the echo goes, the mirror turns back; the gate is latched
task.wait(2)
report("Level 8 hub", darkFirst and hubLit and gateDown and gate8.Position.Y <= gateY - 30,
	string.format("dark at first %s, lit %s, gate down %s, still down %s", tostring(darkFirst), tostring(hubLit), tostring(gateDown), tostring(gate8.Position.Y <= gateY - 30)))

-- A: Day portal where the sun lamp lands, Night portal on A_Throw; the night mirror turns the beam north.
stand(V(60, 3.5, -164))
task.wait(0.6)
goTo("Day")
stand(V(20, 3, -206), V(40, 0, -200))
local a1 = shoot("A_Catch")
goTo("Night")
stand(V(82, 3, -236), V(60, 0, -240))
local mark = #got
local a2 = shoot("A_Throw")
local aLit = waitFor(function()
	return lit("Receiver_A")
end, 2)
local gold = heard("Toast", Shared.sealText("A", "A", 8), mark, 3)
report("Level 8 gold (Heliograph)", a1 and a2 and aLit and gold, string.format("shots %s %s, receiver %s, toast %s", tostring(a1), tostring(a2), tostring(aLit), tostring(gold)))

-- B: the echo holds the moon plate across the chasm (as the cube would), you the sun plate.
stand(V(296, 3.5, 120))
task.wait(0.6)
goTo("Night")
stand(V(404, 3.5, 112))
goTo("Day")
task.wait(1.5)
local bDark = not lit("Receiver_B")
mark = #got
stand(V(284, 3.5, 100))
local bLit = waitFor(function()
	return lit("Receiver_B")
end, 3)
local teal = heard("Toast", Shared.sealText("AB", "B", 8), mark, 3)
report("Level 8 teal (Twin Turn)", bDark and bLit and teal, string.format("dark with one plate %s, lit with both %s, toast %s", tostring(bDark), tostring(bLit), tostring(teal)))
local beforeC = ""
waitFor(function() -- gates A and B take a moment to sink
	beforeC = passageHit(V(392, 0, -30))
	return beforeC == "SealGate_C"
end, 4)
report("Level 8 exit shut before ember", beforeC == "SealGate_C", "the passage ray hits " .. beforeC)

-- C: Night portal on C_Catch, Day portal on C_Throw; the echo on the islet's moon plate turns the day mirror.
stand(V(240, 3.5, -164))
task.wait(0.6)
goTo("Night")
stand(V(222, 3, -186), V(240, 0, -190))
local c1 = shoot("C_Catch")
goTo("Day")
stand(V(282, 3, -216), V(260, 0, -220))
local c2 = shoot("C_Throw")
task.wait(0.5)
local cDark = not lit("Receiver_C")
goTo("Night")
stand(V(154, 3.5, -230))
task.wait(0.6) -- past the 0.5 s switch cooldown since goTo("Night"), or the switch below can be refused
mark = #got
player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1) -- to Day: the islet is gone, so onto the raft at once
waitFor(function()
	return world() == "Day"
end, 2)
stand(V(170, 3.5, -230))
local cLit = waitFor(function()
	return lit("Receiver_C")
end, 3)
local ember = heard("Toast", Shared.sealText("ABC", "C", 8), mark, 3)
report("Level 8 ember (Mirage Stones)", c1 and c2 and cDark and cLit and ember,
	string.format("shots %s %s, dark before the plate %s, lit %s, toast %s", tostring(c1), tostring(c2), tostring(cDark), tostring(cLit), tostring(ember)))
local gatesDown = waitFor(function()
	for _, site in { "A", "B", "C" } do
		if get("SealGate_" .. site).Position.Y - O.Y > 5 - 10 then
			return false
		end
	end
	return true
end, 4)
local afterC = passageHit(V(392, 0, -30))
report("Level 8 exit open", gatesDown and afterC == "ExitPortal", string.format("gates down %s, the passage ray hits %s", tostring(gatesDown), afterC))

----------------------------------------------------------------------------------------
-- Level 9: Cinder Isles
----------------------------------------------------------------------------------------
report("Level 9 goal toast", arrive(9), "")
local c9 = counts()
report("Level 9 counts", c9.Checkpoint == 4 and c9.signals == 5 and c9.Cube == 0 and c9.LaserEmitter == 1 and c9.LaserReceiver == 1 and c9.PortalWall == 4 and c9.ember == 4, countText(c9))
local sealed9, why9 = vaultSealed(V(392, 0, 215))
report("Level 9 vault sealed", sealed9, why9)
local lavaBad = {}
for _, p in folder:GetChildren() do
	if string.find(p.Name, "^Lava_") then
		local crust = folder:FindFirstChild("Crust_" .. string.sub(p.Name, 6))
		if not (CollectionService:HasTag(p, "Hazard") and worldOf(p) == "Night" and crust and worldOf(crust) == "Day"
			and crust.Size.X == p.Size.X and crust.Size.Z == p.Size.Z and math.abs(crust.Position.Y - p.Position.Y - 1.5) < 0.01) then
			table.insert(lavaBad, p.Name)
		end
	end
end
report("Level 9 lava under crust", #lavaBad == 0 and folder:FindFirstChild("Lava_Caldera") ~= nil, "bad: " .. table.concat(lavaBad, ", "))

-- Hub: the ember plate stays pressed 6 s after you step off, the gate with it, and it blinks.
local fuse = get("PlateFuse_Hub")
local gate9 = get("Gate_Hub")
local gate9Y = gate9.Position.Y
goTo("Day")
stand(V(12, 3.5, 216))
local onIt = waitFor(function()
	return fuse:GetAttribute("Pressed") == true
end, 2)
stand(V(30, 3.5, 250))
local left = os.clock()
local untilAt = fuse:GetAttribute("HoldUntil")
local holdOk = typeof(untilAt) == "number" and math.abs(untilAt - workspace:GetServerTimeNow() - 6) < 1
local built = fuse.Color
local blinked = waitFor(function()
	return fuse.Color ~= built
end, 2.5)
task.wait(math.max(0, 5 - (os.clock() - left)))
local stillOn = fuse:GetAttribute("Pressed") == true and gate9.Position.Y < gate9Y - 25
task.wait(math.max(0, 7 - (os.clock() - left)))
local offAt7 = fuse:GetAttribute("Pressed") == false
task.wait(math.max(0, 8.5 - (os.clock() - left)))
local gateBack = gate9.Position.Y > gate9Y - 1
report("Level 9 ember plate", onIt and holdOk and blinked and stillOn and offAt7 and gateBack,
	string.format("pressed %s, HoldUntil in 6 s %s, blinked %s, on and gate down at 5 s %s, off at 7 s %s, gate back at 8.5 s %s",
		tostring(onIt), tostring(holdOk), tostring(blinked), tostring(stillOn), tostring(offAt7), tostring(gateBack)))

----------------------------------------------------------------------------------------
-- Level 10: Dawnspire
----------------------------------------------------------------------------------------
report("Level 10 goal toast", arrive(10), "")
local c10 = counts()
local exit10 = get("ExitPortal")
report("Level 10 counts", c10.Checkpoint == 4 and c10.Pedestal == 4 and c10.signals == 3 and c10.Cube == 1 and c10.LaserEmitter == 0 and c10.LaserReceiver == 0 and c10.PortalWall == 4 and c10.Zone == 3
	and exit10:GetAttribute("NeedsLantern") == true, countText(c10) .. ", NeedsLantern " .. tostring(exit10:GetAttribute("NeedsLantern")))
local sealed10, why10 = vaultSealed(V(392, 0, -30))
report("Level 10 vault sealed", sealed10, why10)
-- 12.4: planks 40 long, rest stones untagged, Zone_Cw covers P11, P12 and every plank.
local zoneCw = get("Zone_Cw")
local function inZone(p)
	local at = zoneCw.CFrame:PointToObjectSpace(p.Position)
	return math.abs(at.X) <= zoneCw.Size.X / 2 and math.abs(at.Y) <= zoneCw.Size.Y / 2 and math.abs(at.Z) <= zoneCw.Size.Z / 2
end
local clockBad = {}
for _, name in { "Cw_D1", "Cw_N1", "Cw_D2", "Cw_Rest1", "Cw_Rest2", "P11", "P12" } do
	local p = get(name)
	local plank = string.find(name, "^Cw_[DN]") ~= nil
	local rest = string.find(name, "^Cw_Rest") ~= nil
	if not p or not inZone(p) or (plank and p.Size.X ~= 40) or (rest and #CollectionService:GetTags(p) > 0) then
		table.insert(clockBad, name)
	end
end
report("Level 10 clock bridge", #clockBad == 0, "bad: " .. table.concat(clockBad, ", "))
-- 12.2: all three seals open, a player without the lantern at the gate 5 times: still Level 10.
for _, site in { "A", "B", "C" } do
	remotes.TestLatch:FireServer("L10_Seal" .. site)
end
local open10 = waitFor(function()
	return passageHit(V(392, 0, -30)) == "ExitPortal"
end, 5)
for _ = 1, 5 do
	root().CFrame = exit10.CFrame
	task.wait(0.4)
	stand(V(400, 3.5, -30))
end
task.wait(1)
report("Level 10 lantern-only exit", open10 and ReplicatedStorage:GetAttribute("Level") == 10,
	string.format("passage open %s, level now %s", tostring(open10), tostring(ReplicatedStorage:GetAttribute("Level"))))

----------------------------------------------------------------------------------------
-- M54 follow-up: the vault on Levels 5 and 6 (shut with no seal lit, open with all three)
----------------------------------------------------------------------------------------
for _, v in { { 5, V(392, 0, -24), 0 }, { 6, V(170, 0, 150), -90 } } do
	local n, G, turn = v[1], v[2], v[3]
	arrive(n)
	local sealed, why = vaultSealed(G, turn)
	report("Level " .. n .. " vault sealed", sealed, why)
	local shut = passageHit(G, turn)
	for _, site in { "A", "B", "C" } do
		remotes.TestLatch:FireServer("L" .. n .. "_Seal" .. site)
	end
	local opened = waitFor(function()
		return passageHit(G, turn) == "ExitPortal"
	end, 5)
	report("Level " .. n .. " vault passage", shut == "SealGate_A" and opened,
		string.format("shut hits %s, open after the seals %s", shut, tostring(opened)))
end

remotes.TestGoToLevel:FireServer(1)
conn:Disconnect()
print(string.format("[M54Check] done: %d failed", failed))
