-- M9Check: NOT a game script. Press Play, then paste the whole file into Studio's Command
-- Bar (it runs on the client) and press Enter. It runs the milestone M9 checks from PLAN.md
-- (auto-flip, the clock, the end of the run, the timer) on Level 7 (the Eclipse Tower, Level 5
-- until M18) and prints one line per
-- check. About 40 seconds. Solo or duo; with two players run it in one client window only.
-- It moves the character itself and presses pedestal prompts by script, as M7Check does.
-- Done by hand: the 60 s / 10 flips run of the 2.9 check, hearing SfxTick, a full run from
-- Level 1, the beats of the Level 5 document, V26 (ramps) and V27 (the hand turns clockwise).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage.Shared)
local C = Shared.C
local player = Players.LocalPlayer
local root = player.Character.HumanoidRootPart
local humanoid = player.Character.Humanoid
local remotes = ReplicatedStorage.Remotes
local hud = player.PlayerGui.HUD
local level5 = workspace.Levels.Level7 -- the Eclipse Tower, Level 7 since M18 (the name stays)

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M9Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function world()
	return tostring(player:GetAttribute("World"))
end
local function now()
	return workspace:GetServerTimeNow()
end
local function standAt(part)
	root.CFrame = CFrame.new(part.Position + Vector3.new(0, part.Size.Y / 2 + 3, 0))
	task.wait(0.8)
end

-- 1. The pure functions (Shared.selfTest errors on the first wrong example).
local ok, problem = pcall(Shared.selfTest)
report("Shared self-test", ok, if ok then "flipPhase, secondsToFlip, formatTime examples hold" else tostring(problem))

remotes.TestGoToLevel:FireServer(7)
task.wait(2)

-- 2. Entering the AutoFlip zone sets the clock's world at once.
standAt(level5.L5_K0)
task.wait(0.5)
report(
	"zone gives the phase",
	player:GetAttribute("SwitchMode") == "AutoFlip" and world() == Shared.flipPhase(now()),
	string.format("SwitchMode %s, world %s, phase %s", tostring(player:GetAttribute("SwitchMode")), world(), Shared.flipPhase(now()))
)

-- 3. Standing still for 13 s: 2 flips, each within 0.25 s of a multiple of 6 s.
local flips, worst = 0, 0
local was = world()
local stop = now() + 13
while now() < stop do
	if world() ~= was then
		was = world()
		flips += 1
		local t = now()
		worst = math.max(worst, math.min(t % C.FlipInterval, C.FlipInterval - t % C.FlipInterval))
	end
	task.wait()
end
report("two flips on time", flips == 2 and worst <= 0.25, string.format("flips %d (wanted 2), worst %.2f s from a multiple of 6 (limit 0.25)", flips, worst))

-- 4. The Great Clock's hand: angle (t % 12) / 12 x 360 clockwise from straight up.
local hand = level5.GreatClock_Hand
local offset = hand.Hand.Position - hand.PrimaryPart.Position
local measured = math.deg(math.atan2(offset.X, offset.Y)) % 360
local wanted = (now() % 12) / 12 * 360
local miss = math.abs((measured - wanted + 180) % 360 - 180)
report("clock hand angle", miss <= 3, string.format("hand at %.1f deg, wanted %.1f deg (limit 3)", measured, wanted))

-- 5. The hand glows only in the last second before a flip.
while Shared.secondsToFlip(now()) > 0.6 or Shared.secondsToFlip(now()) < 0.3 do
	task.wait()
end
local glowLate = hand.Hand.Material == Enum.Material.Neon
while Shared.secondsToFlip(now()) > 4 or Shared.secondsToFlip(now()) < 2 do
	task.wait()
end
local glowEarly = hand.Hand.Material == Enum.Material.Neon
report("hand glows before a flip", glowLate and not glowEarly, string.format("Neon 0.3 to 0.6 s before: %s; 2 to 4 s before: %s", tostring(glowLate), tostring(glowEarly)))

-- 6. E does nothing in the zone.
local before = world()
player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
task.wait(0.3)
report("E refused by the clock", world() == before or Shared.secondsToFlip(now()) > 5.6, string.format("world %s -> %s", before, world()))

-- 7. The end of the run: the holder walks into the Eclipse Lamp.
local results = nil
local notifyConnection = remotes.Notify.OnClientEvent:Connect(function(kind, data)
	if kind == "RunFinished" then
		results = data
	end
end)
local pedA = level5.PED_A
root.CFrame = CFrame.new(pedA.Position + Vector3.new(0, 2, 5))
task.wait(0.8)
local prompt = pedA:FindFirstChildOfClass("ProximityPrompt")
prompt:InputHoldBegin()
task.wait(0.1)
prompt:InputHoldEnd()
task.wait(0.8)
local holding = player:GetAttribute("HoldingLantern") == true
local lamp = level5.EclipseLamp
standAt(level5.L5_Altar)
humanoid:MoveTo(lamp.Position)
local started = os.clock()
while not results and os.clock() - started < 6 do
	task.wait()
end
humanoid:MoveTo(root.Position)
task.wait(2.5)
local finishFrame = hud.Finish
local shown = results ~= nil
	and finishFrame.Visible
	and finishFrame.TimeLabel.Text == Shared.formatTime(results.ms)
	and finishFrame.RankLabel.Text == "Unranked" -- TestGoToLevel(7) is a Level Select, so unranked
	and world() == "Day"
report(
	"run finishes",
	holding and shown,
	string.format(
		"held the lantern %s, RunFinished %s, Finish shown %s, time '%s', rank '%s', world %s",
		tostring(holding),
		tostring(results ~= nil),
		tostring(finishFrame.Visible),
		finishFrame.TimeLabel.Text,
		finishFrame.RankLabel.Text,
		world()
	)
)
report("timer stops", hud.Timer.Text == finishFrame.TimeLabel.Text, string.format("timer '%s', finish '%s'", hud.Timer.Text, finishFrame.TimeLabel.Text))
task.wait(2)
local clockTime = game:GetService("Lighting").ClockTime
report("sun rises", clockTime > 5.5 and clockTime < 14.6, string.format("ClockTime %.2f about 4.5 s after the end (5.5 rising to 14.5)", clockTime))

notifyConnection:Disconnect()
print(string.format("[M9Check] done: %d failed", failed))
