-- HUDClient (LocalScript) -> StarterGui.HUD.HUDClient
-- Milestones M3 and M5: the Reset button, the respawn fade, the toast (also used as the
-- "level complete" banner).
-- Contract: PLAN.md 2.6 and 5.3 (script 6); design/art-audio.md 9.2.
-- Not built yet: timer and finish (M9), menu (M10), hints and callouts (M11).

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local C = require(ReplicatedStorage:WaitForChild("Shared")).C

local hud = script.Parent
local fade = hud:WaitForChild("Fade") :: Frame
local resetButton = hud:WaitForChild("ResetButton") :: TextButton
local toast = hud:WaitForChild("Toast") :: TextLabel
local toastStroke = toast:WaitForChild("UIStroke") :: UIStroke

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

local function onNotify(kind: string, data: any)
	if kind == "Respawn" then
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
