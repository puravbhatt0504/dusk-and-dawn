-- HUDClient (LocalScript) -> StarterGui.HUD.HUDClient
-- Milestones M3, M5, M8 to M10: the Reset button, the respawn fade, the toast (also used as
-- the "level complete" banner and for the zone toasts), the run timer, the Finish screen
-- and the Menu with Level Select.
-- Contract: PLAN.md 2.6 and 5.3 (script 6); design/art-audio.md 9.2.
-- Not built yet: the Shop and Wardrobe pages, hints and callouts (M11).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C

local hud = script.Parent
local fade = hud:WaitForChild("Fade") :: Frame
local resetButton = hud:WaitForChild("ResetButton") :: TextButton
local toast = hud:WaitForChild("Toast") :: TextLabel
local toastStroke = toast:WaitForChild("UIStroke") :: UIStroke
local timer = hud:WaitForChild("Timer") :: TextLabel
local finish = hud:WaitForChild("Finish") :: Frame
local finishTime = finish:WaitForChild("TimeLabel") :: TextLabel
local finishRank = finish:WaitForChild("RankLabel") :: TextLabel
local againButton = finish:WaitForChild("AgainButton") :: TextButton
local menuButton = hud:WaitForChild("MenuButton") :: TextButton
local menu = hud:WaitForChild("Menu") :: Frame
local closeButton = menu:WaitForChild("CloseButton") :: TextButton
local pages: { [string]: Frame } = {
	Levels = menu:WaitForChild("Levels"),
	Shop = menu:WaitForChild("Shop"),
	Wardrobe = menu:WaitForChild("Wardrobe"),
}
local tabs: { [string]: TextButton } = {
	Levels = menu:WaitForChild("TabLevels"),
	Shop = menu:WaitForChild("TabShop"),
	Wardrobe = menu:WaitForChild("TabWardrobe"),
}
local levelButtons: { TextButton } = {}
for n = 1, 5 do
	levelButtons[n] = pages.Levels:WaitForChild("Level" .. n)
end
local sfxShard = game:GetService("SoundService"):WaitForChild("SfxShard") :: Sound

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestReset = remotes:WaitForChild("RequestReset") :: RemoteEvent
local requestLevel = remotes:WaitForChild("RequestLevel") :: RemoteEvent
local notify = remotes:WaitForChild("Notify") :: RemoteEvent

local FADE = TweenInfo.new(C.RespawnFade, Enum.EasingStyle.Linear)

-- Black out, then clear again. The server moves the player while the screen is black.
local function respawnFade()
	local out = TweenService:Create(fade, FADE, { BackgroundTransparency = 0 })
	out.Completed:Once(function()
		TweenService:Create(fade, FADE, { BackgroundTransparency = 1 }):Play()
	end)
	out:Play()
end

-- Toast: fades in over 0.2 s, stays `seconds`, fades out over 0.3 s (art-audio 9.2).
-- A newer toast replaces an older one at once.
local toastCount = 0
local function fadeToast(time: number, hidden: boolean): Tween
	local info = TweenInfo.new(time, Enum.EasingStyle.Linear)
	TweenService:Create(toastStroke, info, { Transparency = if hidden then 1 else 0.7 }):Play()
	local tween = TweenService:Create(toast, info, {
		BackgroundTransparency = if hidden then 1 else 0.15,
		TextTransparency = if hidden then 1 else 0,
	})
	tween:Play()
	return tween
end
local function showToast(text: string, seconds: number)
	toastCount += 1
	local mine = toastCount
	toast.Text = text
	toast.Visible = true
	fadeToast(0.2, false)
	task.delay(0.2 + seconds, function()
		if mine ~= toastCount then
			return
		end
		fadeToast(0.3, true).Completed:Once(function()
			if mine == toastCount then
				toast.Visible = false
			end
		end)
	end)
end

-- The run timer (PLAN.md updateTimer): time since RunStart, held still once the run ends.
local finishedMs: number? = nil
local function updateTimer()
	local start = ReplicatedStorage:GetAttribute("RunStart")
	if finishedMs then
		timer.Text = Shared.formatTime(finishedMs)
	elseif typeof(start) == "number" then
		timer.Text = Shared.formatTime(math.max(0, workspace:GetServerTimeNow() - start) * 1000)
	end
end
RunService.RenderStepped:Connect(updateTimer)
ReplicatedStorage:GetAttributeChangedSignal("RunStart"):Connect(function()
	finishedMs = nil -- a new run
	finish.Visible = false
end)

-- The Finish screen appears while the sun comes up (WorldClient plays the sunrise).
local function showFinish(ms: number, ranked: boolean)
	finishedMs = ms
	finishTime.Text = Shared.formatTime(ms)
	finishRank.Text = if ranked then "Ranked" else "Unranked"
	task.delay(2, function()
		if finishedMs == ms then
			finish.Visible = true
		end
	end)
end
-- "Again" starts a new run on Level 1 (Level Select of Level 1 is ranked, PLAN.md 5.8).
againButton.Activated:Connect(function()
	finish.Visible = false
	requestLevel:FireServer(1)
end)

-- The Menu (PLAN.md openMenu): three tabs, each showing its own page and hiding the others.
-- Levels above the highest LevelReached of the players present are greyed out.
local function showTab(name: string)
	for key, page in pages do
		page.Visible = key == name
	end
	for key, tab in tabs do
		tab.BackgroundTransparency = if key == name then 0 else 0.5
	end
end
local function highestReached(): number
	local highest = 1
	for _, other in Players:GetPlayers() do
		highest = math.max(highest, other:GetAttribute("LevelReached") or 1)
	end
	return highest
end
local function refreshLevels()
	local highest = highestReached()
	for n, button in levelButtons do
		local open = n <= highest
		button.Active = open
		button.AutoButtonColor = open
		button.TextTransparency = if open then 0 else 0.6
	end
end
local function openMenu()
	refreshLevels()
	showTab("Levels")
	menu.Visible = true
end
local function toggleMenu()
	if menu.Visible then
		menu.Visible = false
	else
		openMenu()
	end
end
for n, button in levelButtons do
	button.Activated:Connect(function()
		if n <= highestReached() then
			menu.Visible = false
			requestLevel:FireServer(n)
		end
	end)
end
for key, tab in tabs do
	tab.Activated:Connect(function()
		showTab(key)
	end)
end
closeButton.Activated:Connect(function()
	menu.Visible = false
end)
menuButton.Activated:Connect(toggleMenu)
ContextActionService:BindAction("OpenMenu", function(_, state)
	if state == Enum.UserInputState.Begin then
		toggleMenu()
	end
end, false, Enum.KeyCode.M, Enum.KeyCode.DPadUp)

local function onNotify(kind: string, data: any)
	if kind == "RunFinished" then
		showFinish(tonumber(data.ms) or 0, data.ranked == true)
	elseif kind == "Shard" then
		sfxShard.TimePosition = 0
		sfxShard:Play()
		showToast("Star Shard found!", C.ToastSeconds)
	elseif kind == "Respawn" then
		respawnFade()
	elseif kind == "Toast" then
		showToast(tostring(data.text), C.ToastSeconds)
	elseif kind == "Checkpoint" then
		showToast("Checkpoint", C.ToastSeconds)
	elseif kind == "LevelComplete" then
		-- The level banner is the toast, held until the team moves on.
		showToast("Level " .. tostring(data.level) .. " complete!", C.LevelCompleteDelay)
	end
end
notify.OnClientEvent:Connect(onNotify)

-- A toast when the zone rule under the player changes (PLAN.md onSwitchMode).
local SWITCH_MODE_TOAST = {
	JumpFlip = "Jump to switch",
	Linked = "Linked! Either of you swaps both",
	AutoFlip = "The clock decides",
}
local player = Players.LocalPlayer
local function onSwitchMode()
	local text = SWITCH_MODE_TOAST[player:GetAttribute("SwitchMode")]
	if text then
		showToast(text, C.ToastSeconds)
	end
end
player:GetAttributeChangedSignal("SwitchMode"):Connect(onSwitchMode)

-- Reset: back to the checkpoint. The server enforces the same 2 second cooldown.
local lastReset = -math.huge
local function reset()
	local now = os.clock()
	if now - lastReset < C.ResetCooldown then
		return
	end
	lastReset = now
	requestReset:FireServer()
end

resetButton.Activated:Connect(reset)
ContextActionService:BindAction("ResetToCheckpoint", function(_, state)
	if state == Enum.UserInputState.Begin then
		reset()
	end
end, false, Enum.KeyCode.Backspace, Enum.KeyCode.ButtonR1)

-- Studio only, for testing: setting the attribute TestMenu to "Levels", "Shop" or
-- "Wardrobe" opens the Menu on that tab, "Close" closes it (src/tools/M10Check.luau).
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("TestMenu"):Connect(function()
		local wanted = player:GetAttribute("TestMenu")
		if wanted == "Close" then
			menu.Visible = false
		elseif pages[wanted] then
			openMenu()
			showTab(wanted)
		end
	end)
end
