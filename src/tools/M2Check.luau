-- M2Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M2 checks from PLAN.md
-- (2.2 cooldown, 2.3 blocking, 3.6 lighting, 2.12 music) and prints one line per check.
-- It presses "switch" through the Studio-only TestSwitch hook in WorldClient. About 20 seconds.

local Lighting = game:GetService("Lighting")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local C = require(ReplicatedStorage.Shared).C
local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local flash = player.PlayerGui.HUD.Flash
local skies = ReplicatedStorage.Skies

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
	print(string.format("[M2Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

local function press()
	player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
end

local function near(a, b)
	if typeof(a) == "Color3" and typeof(b) == "Color3" then
		return math.abs(a.R - b.R) < 0.003 and math.abs(a.G - b.G) < 0.003 and math.abs(a.B - b.B) < 0.003
	elseif typeof(a) == "number" and typeof(b) == "number" then
		return math.abs(a - b) < 0.001
	end
	return a == b
end

-- Compares a list of { name, object, property, wanted } and returns the ones that are wrong.
local function mismatches(rows)
	local wrong = {}
	for _, row in rows do
		local ok, actual = pcall(function()
			return row[2][row[3]]
		end)
		if not ok or not near(actual, row[4]) then
			table.insert(wrong, string.format("%s is %s, wanted %s", row[1], tostring(actual), tostring(row[4])))
		end
	end
	return wrong
end

local worldChanges, denials = 0, 0
local worldConnection = player:GetAttributeChangedSignal("World"):Connect(function()
	worldChanges += 1
end)
local logConnection = LogService.MessageOut:Connect(function(message)
	if string.sub(message, 1, 8) == "[Denied]" then
		denials += 1
	end
end)

local function goToDay()
	task.wait(0.6)
	if player:GetAttribute("World") ~= "Day" then
		press()
		task.wait(1)
	end
end

-- 1. Cooldown (PLAN.md 2.2): 10 presses in 2 seconds give at most 4 switches.
goToDay()
worldChanges = 0
for _ = 1, 10 do
	press()
	task.wait(0.2)
end
task.wait(1)
report(
	"cooldown (2.2)",
	worldChanges >= 1 and worldChanges <= 4,
	worldChanges .. " switches from 10 presses in 2 s (allowed: 1 to 4)"
)

-- 2. Blocking (PLAN.md 2.3): inside a NightOnly block in Day, 5 presses give 5 refusals.
goToDay()
local blockPart = workspace.Levels.M1Test:FindFirstChild("SwitchBlockTest")
if not blockPart then
	report("blocking (2.3)", false, "SwitchBlockTest is missing: run src/tools/BuildM1Course.luau")
else
	local home = root.CFrame
	root.CFrame = CFrame.new(blockPart.Position)
	task.wait(1)
	worldChanges, denials = 0, 0
	for _ = 1, 5 do
		press()
		task.wait(0.7)
	end
	report(
		"blocking (2.3)",
		denials == 5 and worldChanges == 0 and player:GetAttribute("World") == "Day",
		string.format(
			"%d refusals from 5 presses, %d world changes, World = %s",
			denials,
			worldChanges,
			tostring(player:GetAttribute("World"))
		)
	)
	root.CFrame = home
	task.wait(0.6)
end

-- 3. Lighting, gravity, sky, music volumes and effects after a switch each way (PLAN.md 3.6).
for _, target in { "Night", "Day" } do
	press()
	task.wait(1.2)
	local preset = C.Lighting[target]
	local sky = Lighting:FindFirstChildOfClass("Sky")
	local rows = {
		{ "World", { v = player:GetAttribute("World") }, "v", target },
		{ "Gravity", workspace, "Gravity", if target == "Day" then C.GravityDay else C.GravityNight },
		{ "ClockTime", Lighting, "ClockTime", preset.ClockTime },
		{ "sky in Lighting", { v = sky and sky.Name }, "v", target .. "Sky" },
		{ "camera FieldOfView", workspace.CurrentCamera, "FieldOfView", 70 },
		{ "Flash transparency", flash, "BackgroundTransparency", 1 },
		{ "MusicDay.Volume", SoundService.MusicDay, "Volume", if target == "Day" then C.MusicVolume else 0 },
		{ "MusicNight.Volume", SoundService.MusicNight, "Volume", if target == "Night" then C.MusicVolume else 0 },
	}
	for objectName, properties in preset do
		if typeof(properties) == "table" then
			local object = if objectName == "Lighting" then Lighting else Lighting:FindFirstChild(objectName)
			for property, wanted in properties do
				table.insert(rows, { objectName .. "." .. property, object, property, wanted })
			end
		end
	end
	local wrong = mismatches(rows)
	local detail = if #wrong == 0 then #rows .. " values match" else table.concat(wrong, "; ")
	report("switch into " .. target .. " (3.6)", #wrong == 0, detail)
end

-- 4. Fixed lighting and sky values (art-audio 3.1 and 3.3).
local daySky = Lighting:FindFirstChild("DaySky") or skies:FindFirstChild("DaySky")
local nightSky = Lighting:FindFirstChild("NightSky") or skies:FindFirstChild("NightSky")
-- Lighting.Technology is not listed: scripts and the Command Bar cannot read or set it
-- (found 15 Nov 2026). Check it by eye in the Properties window: it must say ShadowMap.
local fixedRows = {
	{ "GlobalShadows", Lighting, "GlobalShadows", true },
	{ "ShadowSoftness", Lighting, "ShadowSoftness", 0.2 },
	{ "Ambient", Lighting, "Ambient", Color3.fromHex("2A2840") },
	{ "EnvironmentDiffuseScale", Lighting, "EnvironmentDiffuseScale", 0.5 },
	{ "EnvironmentSpecularScale", Lighting, "EnvironmentSpecularScale", 0.5 },
	{ "ExposureCompensation", Lighting, "ExposureCompensation", 0 },
	{ "Atmosphere.Offset", Lighting:FindFirstChild("Atmosphere"), "Offset", 0.25 },
	{ "Bloom.Enabled", Lighting:FindFirstChild("Bloom"), "Enabled", true },
	{ "ColorCorrection.Brightness", Lighting:FindFirstChild("ColorCorrection"), "Brightness", 0 },
	{ "DaySky.SunAngularSize", daySky, "SunAngularSize", 28 },
	{ "DaySky.MoonAngularSize", daySky, "MoonAngularSize", 11 },
	{ "DaySky.StarCount", daySky, "StarCount", 0 },
	{ "NightSky.SunAngularSize", nightSky, "SunAngularSize", 21 },
	{ "NightSky.MoonAngularSize", nightSky, "MoonAngularSize", 22 },
	{ "NightSky.StarCount", nightSky, "StarCount", 3000 },
}
local wrongFixed = mismatches(fixedRows)
local fixedDetail = if #wrongFixed == 0 then #fixedRows .. " values match" else table.concat(wrongFixed, "; ")
report("fixed lighting (art-audio 3.1, 3.3)", #wrongFixed == 0, fixedDetail)

-- 5. Music (PLAN.md 2.12): two different tunes, each looping on its own; after 20 switches
-- both still play and only the active one is heard.
local musicDay, musicNight = SoundService.MusicDay, SoundService.MusicNight
if musicDay.SoundId == "" or musicNight.SoundId == "" then
	print("[M2Check] SKIP  music (2.12)  MusicDay or MusicNight has no SoundId yet (PLAN.md Q2)")
else
	for _ = 1, 20 do
		press()
		task.wait(0.6)
	end
	task.wait(1) -- the last crossfade (0.6 s) ends
	local active = if player:GetAttribute("World") == "Night" then musicNight else musicDay
	local quiet = if active == musicDay then musicNight else musicDay
	report(
		"music (2.12)",
		musicDay.IsPlaying and musicNight.IsPlaying and near(active.Volume, C.MusicVolume) and near(quiet.Volume, 0),
		string.format("both playing %s, %s at %.2f, the other at %.2f", tostring(musicDay.IsPlaying and musicNight.IsPlaying), active.Name, active.Volume, quiet.Volume)
	)
	-- art-audio Check 9 (a): both files load.
	report(
		"music lengths (art-audio 9a)",
		musicDay.TimeLength > 0 and musicNight.TimeLength > 0,
		string.format("Day %.1f s, Night %.1f s (both must be above 0)", musicDay.TimeLength, musicNight.TimeLength)
	)
end

worldConnection:Disconnect()
logConnection:Disconnect()
print(string.format("[M2Check] done: %d failed", failed))
