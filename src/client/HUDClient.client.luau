-- HUDClient (LocalScript) -> StarterGui.HUD.HUDClient
-- Milestones M3, M5, M8 and M9: the Reset button, the respawn fade, the toast (also used as
-- the "level complete" banner and for the zone toasts), the run timer and the Finish screen.
-- Contract: PLAN.md 2.6 and 5.3 (script 6); design/art-audio.md 9.2.
-- Not built yet: menu (M10), hints and callouts (M11).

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

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestReset = remotes:WaitForChild("RequestReset") :: RemoteEvent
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
-- ponytail: "Again" only closes the screen until Level Select (M10) can start a new run.
againButton.Activated:Connect(function()
	finish.Visible = false
end)

local function onNotify(kind: string, data: any)
	if kind == "RunFinished" then
		showFinish(tonumber(data.ms) or 0, data.ranked == true)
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
