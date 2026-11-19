-- M8Check: NOT a game script. Press Play, then paste the whole file into Studio's Command
-- Bar (it runs on the client) and press Enter. It runs the milestone M8 checks from PLAN.md
-- (zones, jump-flip, linked switching) on Level 4 and prints one line per check. About 25 s.
-- With two players (Test tab: server and 2 clients): first walk the OTHER player onto
-- L4_Dock1 by hand, then run this in one client window; the pair checks need both in the zone.
-- It moves the character itself; it does not play the level. The Level 4 beats, the Rim
-- climb, the Seesaw ruler (level document section 6) and V25 on a phone are done by hand.
-- Not checked here (read it in the Output): no "[GameServer] builder error" naming Level4.

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local humanoid = player.Character.Humanoid
local remotes = ReplicatedStorage.Remotes
local echoFolder = workspace.Echoes
local level4 = workspace.Levels.Level4

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M8Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function skip(name, why)
	print(string.format("[M8Check] SKIP  %s  %s", name, why))
end

local function world(who)
	return tostring((who or player):GetAttribute("World"))
end
local function mode(who)
	return tostring((who or player):GetAttribute("SwitchMode"))
end
local function press()
	player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
end
local function standAt(part)
	root.CFrame = CFrame.new(part.Position + Vector3.new(0, part.Size.Y / 2 + 3, 0))
	task.wait(1)
end
-- One jump in place; returns once the character is on the ground again (or after 2.5 s).
local function jumpOnce()
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	local started = os.clock()
	task.wait(0.2)
	while humanoid.FloorMaterial == Enum.Material.Air and os.clock() - started < 2.5 do
		task.wait()
	end
	task.wait(0.3)
end

local denials = 0
local logConnection = LogService.MessageOut:Connect(function(message)
	if string.find(message, "[Denied] Jump to switch", 1, true) then
		denials += 1
	end
end)

-- Only when not on Level 4 already: a move puts everyone, the partner too, back on the start.
if ReplicatedStorage:GetAttribute("Level") ~= 4 then
	remotes.TestGoToLevel:FireServer(4)
	task.wait(2)
end

-- 1. Outside the zone (the start deck) the rule is Normal.
report("start deck is Normal", ReplicatedStorage:GetAttribute("Level") == 4 and mode() == "Normal", string.format("Level %s, SwitchMode %s", tostring(ReplicatedStorage:GetAttribute("Level")), mode()))

local others = {}
for _, other in Players:GetPlayers() do
	if other ~= player then
		table.insert(others, other)
	end
end
local partner = others[1]

-- 2. Into the zone. Solo, or a partner outside the zone: jump-flip.
standAt(level4.L4_Dock1)
if not partner then
	report("Dock1 is JumpFlip (solo)", mode() == "JumpFlip", "SwitchMode " .. mode())

	-- 3. The key does nothing in jump-flip.
	local before = world()
	for _ = 1, 3 do
		press()
		task.wait(0.6)
	end
	report("E refused in jump-flip", world() == before and denials == 3, string.format("world %s -> %s, 'Jump to switch' flashes %d (wanted 3)", before, world(), denials))

	-- 4. Ten jumps, ten flips, no echo (PLAN.md 2.8 check).
	local flips, echoesSeen = 0, 0
	for _ = 1, 10 do
		local was = world()
		jumpOnce()
		if world() ~= was then
			flips += 1
		end
		echoesSeen = math.max(echoesSeen, #echoFolder:GetChildren())
	end
	report("10 jumps give 10 flips", flips == 10 and echoesSeen == 0, string.format("flips %d (wanted 10), most echoes seen %d (wanted 0)", flips, echoesSeen))
else
	skip("Dock1 is JumpFlip (solo)", "two players")
	skip("E refused in jump-flip", "two players")
	skip("10 jumps give 10 flips", "two players")
	local otherRoot = partner.Character and partner.Character:FindFirstChild("HumanoidRootPart")
	if mode() == "Linked" and mode(partner) == "Linked" then
		task.wait(0.6)
		local chainSeen = (root:FindFirstChild("PairChain") or (otherRoot and otherRoot:FindFirstChild("PairChain"))) ~= nil
		report("pair formed", world() ~= world(partner) and chainSeen, string.format("worlds %s / %s, chain %s", world(), world(partner), tostring(chainSeen)))

		-- 5. Five presses 0.6 s apart: both change every time and stay apart.
		local good = 0
		for _ = 1, 5 do
			local mine, theirs = world(), world(partner)
			press()
			task.wait(0.6)
			if world() ~= mine and world(partner) ~= theirs and world() ~= world(partner) then
				good += 1
			end
		end
		report("linked swaps", good == 5, string.format("%d of 5 presses swapped both", good))

		-- 6. A jump never flips a pair.
		local was = world()
		jumpOnce()
		report("jump does not flip a pair", world() == was, string.format("world %s -> %s", was, world()))
	else
		skip("pair formed", string.format("SwitchMode %s / %s: walk the other player onto L4_Dock1 first", mode(), mode(partner)))
	end
end

-- 7. Out of the zone again: Normal, and E switches.
standAt(level4.L4_StartDeck)
local before = world()
press()
task.wait(0.8)
report("back to Normal outside", mode() == "Normal" and world() ~= before, string.format("SwitchMode %s, world %s -> %s", mode(), before, world()))

logConnection:Disconnect()
print(string.format("[M8Check] done: %d failed", failed))
