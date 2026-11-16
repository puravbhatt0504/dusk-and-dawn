-- M3Check: NOT a game script. Press Play, then straight away paste the whole file into
-- Studio's Command Bar (it runs on the client) and press Enter. It runs the milestone M3
-- checks from PLAN.md (2.4 worlds on the server, 2.6 hazards and checkpoints, 2.10 outlines)
-- on the test course and prints one line per check. About 45 seconds with one player.
-- It needs a fresh Play session: the player must still be on checkpoint 0.
--
-- With two players (Test tab: server and 2 clients) it does the outline check first: run it
-- in client 1, wait for the READY line, then switch the other player 4 times by running
-- this in client 2's Command Bar:
--   local p = game.Players.LocalPlayer for i = 1, 4 do p:SetAttribute("TestSwitch", (p:GetAttribute("TestSwitch") or 0) + 1) task.wait(1.2) end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(ReplicatedStorage.Shared).C
local player = Players.LocalPlayer
local character = player.Character
local root = character.HumanoidRootPart
local humanoid = character.Humanoid
local hud = player.PlayerGui.HUD
local fade = hud.Fade
local remotes = ReplicatedStorage.Remotes
local course = workspace.Levels.M1Test
local spawnPad, checkpoint1, checkpoint2, hazard =
	course.M1Spawn, course.Checkpoint_1, course.Checkpoint_2, course.HazardDay

-- Since M5 the test course is level 0, not the level a server starts on: ask the server
-- (Studio-only remote, see GameServer) to move everyone there first.
if ReplicatedStorage:GetAttribute("Level") ~= 0 then
	ReplicatedStorage.Remotes.TestGoToLevel:FireServer(0)
	task.wait(1.5)
end

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M3Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

local function press()
	player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
end
local function world()
	return tostring(player:GetAttribute("World"))
end
local function order()
	return tostring(player:GetAttribute("CheckpointOrder"))
end
-- Distance on the ground between the character and a part.
local function away(part)
	return ((root.Position - part.Position) * Vector3.new(1, 0, 1)).Magnitude
end
-- Drop the character onto a spot `dx` studs east of a part's centre.
local function standAt(part, dx)
	root.CFrame = CFrame.new(part.Position + Vector3.new(dx or 0, 6, 0))
	task.wait(1.2)
end

local respawns, minFade = 0, 1
local notifyConnection = remotes.Notify.OnClientEvent:Connect(function(kind)
	if kind == "Respawn" then
		respawns += 1
	end
end)
local fadeConnection = fade:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
	minFade = math.min(minFade, fade.BackgroundTransparency)
end)

-- Walk to a spot `dx` studs east of the hazard's centre. Stops at once if a respawn starts.
local function walkPastHazard(dx)
	local before = respawns
	local arrived = false
	local connection = humanoid.MoveToFinished:Once(function()
		arrived = true
	end)
	humanoid:MoveTo(Vector3.new(hazard.Position.X + dx, root.Position.Y, hazard.Position.Z))
	local started = os.clock()
	while not arrived and respawns == before and os.clock() - started < 6 do
		task.wait()
	end
	connection:Disconnect()
	humanoid:MoveTo(root.Position)
end

----------------------------------------------------------------------------------------
-- 0. Outlines (PLAN.md 2.10): only with a second player.
----------------------------------------------------------------------------------------
local other = nil
for _, candidate in Players:GetPlayers() do
	if candidate ~= player then
		other = candidate
	end
end
if not (other and other.Character) then
	print("[M3Check] SKIP  outlines (2.10)  needs a second player (Test tab: server and 2 clients)")
else
	-- Everything about the other player's look that must NOT change.
	local function look()
		local items = {}
		for _, inst in other.Character:GetDescendants() do
			if inst:IsA("BasePart") then
				table.insert(items, inst.Name .. "=" .. inst.Color:ToHex())
			elseif inst:IsA("Shirt") then
				table.insert(items, "Shirt=" .. inst.ShirtTemplate)
			elseif inst:IsA("Pants") then
				table.insert(items, "Pants=" .. inst.PantsTemplate)
			end
		end
		table.sort(items)
		return table.concat(items, ",")
	end
	local lookBefore = look()
	local had = other.Character:FindFirstChild("WorldOutline") ~= nil
	local toggles, wrong = 0, {}
	if had then
		table.insert(wrong, "an outline was already showing at the start")
	end
	print("[M3Check] READY  outlines: switch the OTHER player 4 times now (watching for 120 s)")
	local started = os.clock()
	while toggles < 4 and os.clock() - started < 120 do
		task.wait(0.1)
		local outline = other.Character:FindFirstChild("WorldOutline")
		if (outline ~= nil) ~= had then
			had = outline ~= nil
			toggles += 1
			local head = other.Character:FindFirstChild("Head")
			local modifier = head and head.LocalTransparencyModifier or -1
			if outline then
				local wanted = if other:GetAttribute("World") == "Night" then C.OutlineNight else C.OutlineDay
				if outline.OutlineColor:ToHex() ~= wanted:ToHex() then
					table.insert(wrong, "outline colour " .. outline.OutlineColor:ToHex() .. ", wanted " .. wanted:ToHex())
				end
				if outline.FillTransparency ~= 1 or outline.DepthMode ~= Enum.HighlightDepthMode.AlwaysOnTop then
					table.insert(wrong, "outline settings")
				end
				if math.abs(modifier - C.OtherWorldTransparency) > 0.01 then
					table.insert(wrong, "see-through value " .. modifier .. " with outline on")
				end
			elseif math.abs(modifier) > 0.01 then
				table.insert(wrong, "see-through value " .. modifier .. " with outline off")
			end
		end
	end
	if look() ~= lookBefore then
		table.insert(wrong, "body colours or clothes changed")
	end
	local detail = toggles .. " outline changes from 4 switches (wanted 4), colours and clothes unchanged"
	if #wrong > 0 then
		detail = toggles .. " outline changes; " .. table.concat(wrong, "; ")
	end
	report("outlines (2.10)", toggles == 4 and #wrong == 0, detail)
	task.wait(1)
end

----------------------------------------------------------------------------------------
-- 1. Hazard in Day (PLAN.md 2.6), from checkpoint 0. Also the facing rule (V23).
----------------------------------------------------------------------------------------
if order() ~= "0" or world() ~= "Day" then
	report("fresh start", false, "CheckpointOrder " .. order() .. ", World " .. world() .. ": stop, press Play again, run this first")
end
standAt(hazard, -8)
respawns, minFade = 0, 1
walkPastHazard(8)
task.wait(2)
local facing = root.CFrame.LookVector
report(
	"hazard in Day (2.6)",
	respawns == 1 and away(spawnPad) < 3 and world() == "Day" and minFade < 0.05 and fade.BackgroundTransparency == 1,
	string.format(
		"%d respawn (wanted 1), %.1f studs from checkpoint 0, World %s, fade went to %.2f and is back at %.2f",
		respawns,
		away(spawnPad),
		world(),
		minFade,
		fade.BackgroundTransparency
	)
)
report(
	"respawn faces along the route (V23)",
	facing.X > 0.9,
	string.format("facing (%.2f, %.2f, %.2f), wanted about (1, 0, 0) = east", facing.X, facing.Y, facing.Z)
)

----------------------------------------------------------------------------------------
-- 2. Checkpoints only move forward (PLAN.md 2.6).
----------------------------------------------------------------------------------------
standAt(checkpoint1)
local afterFirst = order()
standAt(spawnPad)
report(
	"checkpoints never go back (2.6)",
	afterFirst == "1" and order() == "1",
	"after touching 1: " .. afterFirst .. "; after touching 0 again: " .. order() .. " (wanted 1 and 1)"
)

----------------------------------------------------------------------------------------
-- 3. In Night, a Day-only hazard does nothing (PLAN.md 2.4).
----------------------------------------------------------------------------------------
press()
task.wait(1.2)
standAt(hazard, -8)
respawns = 0
walkPastHazard(8)
walkPastHazard(-8)
walkPastHazard(8)
task.wait(1)
report(
	"Night player through a Day hazard (2.4)",
	world() == "Night" and respawns == 0 and away(hazard) < 12 and away(spawnPad) > 30,
	string.format("World %s, 3 walks through, %d respawns (wanted 0), %.1f studs from the hazard", world(), respawns, away(hazard))
)

----------------------------------------------------------------------------------------
-- 4. Reset goes to the latest checkpoint, in its StartWorld, once per 2 seconds (2.6).
----------------------------------------------------------------------------------------
standAt(checkpoint2)
local afterSecond = order()
if world() ~= "Day" then
	press()
	task.wait(1.2)
end
standAt(checkpoint1)
respawns = 0
remotes.RequestReset:FireServer()
task.wait(0.5)
remotes.RequestReset:FireServer()
task.wait(2.5)
local height = root.Position.Y - (checkpoint2.Position.Y + checkpoint2.Size.Y / 2)
report(
	"Reset (2.6)",
	afterSecond == "2" and respawns == 1 and away(checkpoint2) < 3 and world() == "Night" and height > 0 and height < 8,
	string.format(
		"checkpoint %s (wanted 2), 2 Reset requests gave %d respawn (wanted 1), %.1f studs from checkpoint 2, World %s (its StartWorld is Night)",
		afterSecond,
		respawns,
		away(checkpoint2),
		world()
	)
)

----------------------------------------------------------------------------------------
-- 5. Falling below KillY (2.6), and the fall speed is gone after the move.
----------------------------------------------------------------------------------------
respawns = 0
root.CFrame = CFrame.new(spawnPad.Position + Vector3.new(-40, 5, 0))
local fellBelow, speedAfter = false, -1
local fallStarted = os.clock()
while os.clock() - fallStarted < 10 do
	task.wait()
	local y = root.Position.Y
	if y < spawnPad.Position.Y - 20 then
		fellBelow = true
	elseif fellBelow and y > spawnPad.Position.Y - 5 then
		speedAfter = math.abs(root.AssemblyLinearVelocity.Y)
		break
	end
end
task.wait(1.5)
report(
	"KillY (2.6)",
	fellBelow and respawns == 1 and away(checkpoint2) < 3 and speedAfter >= 0 and speedAfter < 30,
	string.format(
		"fell off the course, %d respawn (wanted 1), %.1f studs from checkpoint 2, falling speed right after the move %.1f (wanted under 30)",
		respawns,
		away(checkpoint2),
		speedAfter
	)
)

----------------------------------------------------------------------------------------
-- 6. The Roblox menu's "Reset Character" also ends at the checkpoint (2.6).
----------------------------------------------------------------------------------------
standAt(checkpoint1)
local newCharacter = nil
local characterConnection = player.CharacterAdded:Once(function(added)
	newCharacter = added
end)
humanoid.Health = 0
local diedAt = os.clock()
while not newCharacter and os.clock() - diedAt < 15 do
	task.wait(0.1)
end
characterConnection:Disconnect()
if not newCharacter then
	report("Reset Character (2.6)", false, "no new character within 15 s")
else
	root = newCharacter:WaitForChild("HumanoidRootPart")
	character = newCharacter
	task.wait(2)
	report(
		"Reset Character (2.6)",
		away(checkpoint2) < 3 and world() == "Night",
		string.format("new character is %.1f studs from checkpoint 2, World %s (wanted Night)", away(checkpoint2), world())
	)
end

----------------------------------------------------------------------------------------
-- 7. Reset button and the no-bumping group (art-audio 9.2, PLAN.md 2.10).
----------------------------------------------------------------------------------------
local button = hud:FindFirstChild("ResetButton")
local outside = 0
for _, inst in character:GetDescendants() do
	if inst:IsA("BasePart") and inst.CollisionGroup ~= "Characters" then
		outside += 1
	end
end
report(
	"Reset button and collision group",
	button ~= nil and button.Visible and button.Text == "Reset" and outside == 0,
	string.format("button %s, %d body parts outside the Characters group (wanted 0)", if button then "present" else "missing", outside)
)

notifyConnection:Disconnect()
fadeConnection:Disconnect()
print(string.format("[M3Check] done: %d failed", failed))
