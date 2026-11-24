-- M11Check: NOT a game script. Press Play, then paste the whole file into Studio's Command
-- Bar (it runs on the client) and press Enter. It runs the milestone M11 checks from PLAN.md
-- (hint texts, free hint, hint ghosts, Skip receipts, a repeated receipt, equipping, callout
-- cooldown, Shop and Wardrobe rows) and prints one line per check. About 40 seconds, solo.
-- Product ids are 0 until they are made on the Creator Dashboard, so receipts are faked
-- with the Studio-only TestBuy hook. Done by hand once the ids are set: a real Studio test
-- purchase of Skip and of Hint (V16), the Skip button appearing after 180 s, and the 2.11
-- check with two players (Q pressed 5 times in 2 s shows the partner's banner at most twice).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local hud = player.PlayerGui.HUD
local menu = hud.Menu

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M11Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function levelNow()
	return ReplicatedStorage:GetAttribute("Level")
end
local function mode()
	return ReplicatedStorage:GetAttribute("Mode") or "Solo"
end
local toastTexts = {}
local toastConnection = hud.Toast:GetPropertyChangedSignal("Text"):Connect(function()
	table.insert(toastTexts, hud.Toast.Text)
end)
local function seen(text)
	local count = 0
	for _, t in toastTexts do
		if t == text then
			count += 1
		end
	end
	return count
end
-- Parts of the other world drawn as ghosts (Transparency 0.7) right now.
local function ghosts()
	local other = Shared.other(player:GetAttribute("World") or "Day")
	local count = 0
	for _, part in workspace.Levels:GetDescendants() do
		if part:IsA("BasePart") and Shared.partWorld(part) == other and math.abs(part.Transparency - Shared.C.HintGhostTransparency) < 0.01 then
			count += 1
		end
	end
	return count
end

-- 1. The pure functions, including the hint texts, on this client too.
local ok, problem = pcall(Shared.selfTest)
report("Shared self-test", ok, tostring(problem or "ok"))

-- 2. The free hint: no window, the text of the checkpoint, ghosts, then "Hint R$10".
remotes.TestGoToLevel:FireServer(1)
task.wait(1.5)
local freeBefore = player:GetAttribute("FreeHints")
local wanted = Shared.hintText(1, player:GetAttribute("CheckpointOrder") or 0, mode())
remotes.RequestHint:FireServer()
task.wait(0.6)
report(
	"free hint",
	freeBefore == 1 and player:GetAttribute("FreeHints") == 0 and seen(wanted) == 1 and hud.HintButton.Text == "Hint R$10",
	string.format("FreeHints %s -> %s, text seen %d time(s), button '%s'", tostring(freeBefore), tostring(player:GetAttribute("FreeHints")), seen(wanted), hud.HintButton.Text)
)
local during = ghosts()
report("hint shows the other world", during > 0, during .. " ghost parts")

-- 3. Pressing Hint while the hint shows does nothing.
remotes.RequestHint:FireServer()
task.wait(0.6)
report("hint ignored while showing", seen(wanted) == 1 and seen("Hint purchase (no product id yet)") == 0, string.format("text seen %d, purchase toast seen %d", seen(wanted), seen("Hint purchase (no product id yet)")))

-- 4. After the hint: the ghosts are gone and a press goes to the purchase window.
task.wait(Shared.C.HintSeconds - 0.5)
local after = ghosts()
remotes.RequestHint:FireServer()
task.wait(0.6)
report("ghosts gone after the hint", after == 0, after .. " ghost parts left")
report("then a press asks to buy", seen("Hint purchase (no product id yet)") == 1, "purchase toast seen " .. seen("Hint purchase (no product id yet)") .. " (with a real id the window opens instead)")

-- 5. A paid hint arrives with its receipt.
local stamp = tostring(os.time()) .. "_" .. math.random(1, 1e6)
local decision = remotes.TestBuy:InvokeServer("Hint", "hint_" .. stamp)
task.wait(0.6)
report("hint receipt", string.find(decision, "PurchaseGranted") ~= nil and seen(wanted) == 2, decision .. ", text seen " .. seen(wanted))
task.wait(Shared.C.HintSeconds)

-- 6. Skip: toast, the team moves after about 3 s, the run is unranked.
local asked = os.clock()
decision = remotes.TestBuy:InvokeServer("SkipLevel", "skip_" .. stamp)
local moved = nil
while os.clock() - asked < 5 do
	if levelNow() == 2 then
		moved = os.clock() - asked
		break
	end
	task.wait()
end
report(
	"Skip moves the team",
	string.find(decision, "PurchaseGranted") ~= nil and moved ~= nil and moved >= 2.5 and seen("Moving to Level 2") >= 1 and ReplicatedStorage:GetAttribute("RunRanked") == false,
	string.format("%s, moved after %s s, RunRanked %s", decision, if moved then string.format("%.2f", moved) else "never", tostring(ReplicatedStorage:GetAttribute("RunRanked")))
)
report("Skip unlocks the next level", (player:GetAttribute("LevelReached") or 1) >= 2, "LevelReached " .. tostring(player:GetAttribute("LevelReached")))
report("free hint back on a new level", player:GetAttribute("FreeHints") == 1, "FreeHints " .. tostring(player:GetAttribute("FreeHints")))

-- 7. The same receipt again is granted once only (V16); a buyer not here is NotProcessedYet.
task.wait(1)
decision = remotes.TestBuy:InvokeServer("SkipLevel", "skip_" .. stamp)
task.wait(4)
report("repeated receipt", string.find(decision, "PurchaseGranted") ~= nil and levelNow() == 2, decision .. ", Level " .. tostring(levelNow()))
decision = remotes.TestBuy:InvokeServer("SkipLevel", "away_" .. stamp, 1)
report("buyer not in the server", string.find(decision, "NotProcessedYet") ~= nil, decision)

-- 8. Skip on the last level (7 since M18) ends the run as "Skipped".
remotes.TestGoToLevel:FireServer(7)
task.wait(1.5)
decision = remotes.TestBuy:InvokeServer("SkipLevel", "skip5_" .. stamp)
task.wait(2.5)
report("Skip on the last level", hud.Finish.Visible and hud.Finish.TimeLabel.Text == "Skipped" and hud.Finish.RankLabel.Text == "Unranked", string.format("%s, Finish visible %s, '%s' '%s'", decision, tostring(hud.Finish.Visible), hud.Finish.TimeLabel.Text, hud.Finish.RankLabel.Text))
remotes.TestGoToLevel:FireServer(1)
task.wait(1.5)

-- 9. Equip: allowed looks are taken, locked or unknown ones refused.
local shards = Shared.shardCount(player:GetAttribute("Shards"))
local passes = player:GetAttribute("Passes") or ""
remotes.Equip:FireServer("Trail", "TrailSunribbon")
remotes.Equip:FireServer("Flash", "FlashNope")
remotes.Equip:FireServer("Hat", "Default")
remotes.Equip:FireServer("Outline", "OutlineRose")
task.wait(1)
local trailWanted = if string.find(passes, "Trails") then "TrailSunribbon" else "None"
local roseWanted = if shards >= 2 then "OutlineRose" else "Default"
report(
	"equip rules",
	player:GetAttribute("EqTrail") == trailWanted and player:GetAttribute("EqOutline") == roseWanted and player:GetAttribute("EqFlash") ~= "FlashNope",
	string.format("EqTrail %s (wanted %s), EqOutline %s (wanted %s, %d shards), EqFlash %s", tostring(player:GetAttribute("EqTrail")), trailWanted, tostring(player:GetAttribute("EqOutline")), roseWanted, shards, tostring(player:GetAttribute("EqFlash")))
)
remotes.Equip:FireServer("Outline", "Default")
remotes.Equip:FireServer("Trail", "None")

-- 10. Callouts: 5 in 2 s reach everyone at most twice; an unknown kind never.
local heard = 0
local calloutConnection = remotes.Callout.OnClientEvent:Connect(function(userId)
	if userId == player.UserId then
		heard += 1
	end
end)
task.wait(Shared.C.CalloutCooldown)
for _ = 1, 5 do
	remotes.Callout:FireServer("Switch")
	task.wait(0.4)
end
remotes.Callout:FireServer("Hello")
task.wait(0.5)
calloutConnection:Disconnect()
report("callout cooldown", heard >= 1 and heard <= 2, heard .. " callouts sent out (wanted 1 or 2)")
report("callout buttons hidden in solo", mode() == "Duo" or not hud.CalloutSwitch.Visible, "Mode " .. mode() .. ", CalloutSwitch visible " .. tostring(hud.CalloutSwitch.Visible))

-- 11. The Menu: Skip hidden in the first 180 s, four Shop rows, 67 Wardrobe swatches (21, and
-- M30's 28 gun looks, M31's 6 guns and 12 Shots; since M30 the rows sit in cards and the swatches in a scrolling list).
player:SetAttribute("TestMenu", "Levels")
task.wait(0.3)
report("Skip hidden early", not menu.Levels.SkipButton.Visible, "SkipButton visible " .. tostring(menu.Levels.SkipButton.Visible))
local rows = 0
for _, pass in Shared.Passes do
	if menu.Shop:FindFirstChild(pass.key, true) then
		rows += 1
	end
end
local swatchCount = 0
for _, slot in Shared.Slots do
	for _, child in menu.Wardrobe:FindFirstChild(slot, true).Grid:GetChildren() do
		swatchCount += if child:IsA("TextButton") then 1 else 0
	end
end
report("Shop and Wardrobe rows", rows == 4 and swatchCount == 67, string.format("%d Shop rows (wanted 4), %d swatches (wanted 67)", rows, swatchCount))
player:SetAttribute("TestMenu", "Close")

toastConnection:Disconnect()
print(string.format("[M11Check] done: %d failed", failed))
