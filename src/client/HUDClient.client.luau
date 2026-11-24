-- HUDClient (LocalScript) -> StarterGui.HUD.HUDClient
-- Milestones M3, M5, M8 to M11: the Reset button, the respawn fade, the toast (also used as
-- the "level complete" banner and for the zone toasts), the run timer, the Finish screen,
-- the Menu with Level Select, Skip, Shop and Wardrobe, the Hint button and the callouts.
-- Contract: PLAN.md 2.6, 2.11 and 5.3 (script 6); design/art-audio.md 9.2 and 9.4;
-- design/monetization.md section 2 (where each product is offered, and where it never is).

local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C
local player = Players.LocalPlayer
local INK = Color3.fromHex("1E1B2E")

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
for n = 1, 7 do -- SetupPlace makes Level1 to Level7 (PLAN.md M18)
	levelButtons[n] = pages.Levels:WaitForChild("Level" .. n)
end
local skipButton = pages.Levels:WaitForChild("SkipButton") :: TextButton
local skipNote = pages.Levels:WaitForChild("SkipNote") :: TextLabel
local hintButton = hud:WaitForChild("HintButton") :: TextButton
local hintNow = hud:WaitForChild("HintNow") :: BindableEvent
local calloutButtons: { [string]: TextButton } = {
	Switch = hud:WaitForChild("CalloutSwitch"),
	Wait = hud:WaitForChild("CalloutWait"),
}
local calloutBanner = hud:WaitForChild("CalloutBanner") :: TextLabel
local sfxShard = SoundService:WaitForChild("SfxShard") :: Sound
local sfxCallout = SoundService:WaitForChild("SfxCallout") :: Sound

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestReset = remotes:WaitForChild("RequestReset") :: RemoteEvent
local requestLevel = remotes:WaitForChild("RequestLevel") :: RemoteEvent
local requestHint = remotes:WaitForChild("RequestHint") :: RemoteEvent
local calloutRemote = remotes:WaitForChild("Callout") :: RemoteEvent
local equipRemote = remotes:WaitForChild("Equip") :: RemoteEvent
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
-- The system pointer shows only while the Menu or the Finish screen frees the mouse (M19);
-- in play the Crosshair is the aim.
RunService.RenderStepped:Connect(function()
	UserInputService.MouseIconEnabled = menu.Visible or finish.Visible
end)
ReplicatedStorage:GetAttributeChangedSignal("RunStart"):Connect(function()
	finishedMs = nil -- a new run
	finish.Visible = false
end)

-- The Finish screen appears while the sun comes up (WorldClient plays the sunrise). A run
-- ended by a Skip on Level 5 shows "Skipped" instead of a time.
local function showFinish(ms: number, ranked: boolean, skipped: boolean)
	finishedMs = ms
	finishTime.Text = if skipped then "Skipped" else Shared.formatTime(ms)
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

-- M29: the lobby has no timer, hint or Skip; the Menu's Lobby button leads back to it.
local lobbyButton = menu:WaitForChild("LobbyButton") :: TextButton
local requestLobby = remotes:WaitForChild("RequestLobby") :: RemoteEvent
lobbyButton.Activated:Connect(function()
	menu.Visible = false
	requestLobby:FireServer()
end)
local function refreshPhase()
	local run = ReplicatedStorage:GetAttribute("Phase") ~= "Lobby"
	timer.Visible = run
	hintButton.Visible = run
	lobbyButton.Visible = run
end
refreshPhase()
ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(refreshPhase)
menuButton.Activated:Connect(toggleMenu)
ContextActionService:BindAction("OpenMenu", function(_, state)
	if state == Enum.UserInputState.Begin then
		toggleMenu()
	end
end, false, Enum.KeyCode.M, Enum.KeyCode.DPadUp)

-- A button or label for the Shop and Wardrobe pages, cloned from the Close button so it has
-- the HUD panel look (the rows are made from Shared.Passes and Shared.Cosmetics).
local function menuItem(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, textSize: number, label: boolean?): TextButton
	local item = closeButton:Clone()
	item.Name = name
	item.Text = text
	item.Position = position
	item.Size = size
	item.TextSize = textSize
	if label then
		item.Active = false
		item.AutoButtonColor = false
		item.Selectable = false
		item.BackgroundTransparency = 1
		item.TextXAlignment = Enum.TextXAlignment.Left
		item:FindFirstChildOfClass("UIStroke").Enabled = false
	end
	item.Parent = parent
	return item
end

local function ownedPasses(): { string }
	return string.split(player:GetAttribute("Passes") or "", ",")
end
local function wearable(slot: string, id: string): boolean
	local owned = ownedPasses()
	return Shared.canWear(slot, id, function(passKey)
		return table.find(owned, passKey) ~= nil
	end, Shared.shardCount(player:GetAttribute("Shards")))
end

-- Shop: one row per pass. The price button opens Roblox's own purchase window; an owned pass
-- reads "Owned". In Level 1 before the first checkpoint no pass is offered.
local shopButtons: { [string]: TextButton } = {}
local passByKey: { [string]: { [string]: any } } = {}
for index, pass in Shared.Passes do
	passByKey[pass.key] = pass
	local y = (index - 1) * 64
	menuItem(pages.Shop, pass.key .. "Name", pass.name, UDim2.new(0, 0, 0, y), UDim2.new(1, -100, 0, 24), 20, true)
	menuItem(pages.Shop, pass.key .. "Info", pass.info, UDim2.new(0, 0, 0, y + 26), UDim2.new(1, -100, 0, 20), 16, true)
	local buy = menuItem(pages.Shop, pass.key, "R$" .. pass.price, UDim2.new(1, -88, 0, y + 4), UDim2.new(0, 88, 0, 40), 20)
	buy.Activated:Connect(function()
		if table.find(ownedPasses(), pass.key) then
			return
		end
		if C.Passes[pass.key] == 0 then
			warn("[HUD] the " .. pass.key .. " pass id is not set (Shared.C.Passes)")
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, C.Passes[pass.key])
	end)
	shopButtons[pass.key] = buy
end
local shopNote = menuItem(pages.Shop, "ShopNote", "The shop opens after the first checkpoint.", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 24), 16, true)

local function refreshShop()
	local early = ReplicatedStorage:GetAttribute("Level") == 1 and (player:GetAttribute("CheckpointOrder") or 0) == 0
	for _, child in pages.Shop:GetChildren() do
		if child:IsA("GuiObject") then
			child.Visible = not early
		end
	end
	shopNote.Visible = early
	local owned = ownedPasses()
	for key, button in shopButtons do
		local has = table.find(owned, key) ~= nil
		button.Text = if has then "Owned" else "R$" .. passByKey[key].price
		button.Active = not has
		button.AutoButtonColor = not has
	end
end

-- Wardrobe: one row of swatches per slot. The equipped one has a bright stroke; a locked one
-- is dimmed and the line under the row says how to unlock it. A locked pass swatch only
-- switches to the Shop tab; it never opens a purchase window by itself.
local swatches: { [string]: { [string]: TextButton } } = {}
local slotNotes: { [string]: TextButton } = {}
for row, slot in Shared.Slots do
	local y = (row - 1) * 80
	menuItem(pages.Wardrobe, slot .. "Title", slot, UDim2.new(0, 0, 0, y), UDim2.new(1, 0, 0, 18), 16, true)
	local frame = Instance.new("Frame")
	frame.Name = slot
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.new(0, 0, 0, y + 20)
	frame.Size = UDim2.new(1, 0, 0, 44)
	frame.ZIndex = 31
	frame.Parent = pages.Wardrobe
	swatches[slot] = {}
	for index, item in Shared.Cosmetics[slot] do
		local short = (string.gsub(item.id, "^" .. slot, ""))
		local swatch = menuItem(frame, item.id, short, UDim2.new(0, (index - 1) * 72, 0, 0), UDim2.new(0, 68, 0, 44), 14)
		local color = item.color or (item.colors and item.colors[1])
		if color then
			swatch.BackgroundColor3 = color
			swatch.TextColor3 = INK
		end
		swatch.Activated:Connect(function()
			if wearable(slot, item.id) then
				equipRemote:FireServer(slot, item.id)
			elseif item.pass then
				showTab("Shop")
			end
		end)
		swatches[slot][item.id] = swatch
	end
	slotNotes[slot] = menuItem(pages.Wardrobe, slot .. "Note", "", UDim2.new(0, 0, 0, y + 64), UDim2.new(1, 0, 0, 14), 14, true)
end

local function refreshWardrobe()
	for _, slot in Shared.Slots do
		local equipped = player:GetAttribute("Eq" .. slot)
		local locks = {}
		for _, item in Shared.Cosmetics[slot] do
			local swatch = swatches[slot][item.id]
			local open = wearable(slot, item.id)
			local stroke = swatch:FindFirstChildOfClass("UIStroke") :: UIStroke
			swatch.TextTransparency = if open then 0 else 0.6
			swatch.BackgroundTransparency = if open then 0.15 else 0.6
			stroke.Thickness = if item.id == equipped then 3 else 2
			stroke.Transparency = if item.id == equipped then 0 else 0.7
			if not open then
				local lock = if item.pass then passByKey[item.pass].name .. " pass" else item.shards .. " Star Shards"
				if not table.find(locks, lock) then
					table.insert(locks, lock)
				end
			end
		end
		slotNotes[slot].Text = if #locks > 0 then "Locked: " .. table.concat(locks, ", ") else ""
	end
end

-- Skip (design/monetization.md 2.1): only in the Menu, only after SkipShowAfter seconds in
-- the level, never once the run is finished and never while this player holds the lantern.
local function refreshSkip()
	local start = ReplicatedStorage:GetAttribute("LevelStart")
	local show = typeof(start) == "number"
		and workspace:GetServerTimeNow() - start >= C.SkipShowAfter
		and finishedMs == nil
		and player:GetAttribute("HoldingLantern") ~= true
		and ReplicatedStorage:GetAttribute("Phase") ~= "Lobby" -- M29
	skipButton.Visible = show
	skipNote.Visible = show
	skipButton.Text = if ReplicatedStorage:GetAttribute("Mode") == "Duo" then "Skip for both R$35" else "Skip level R$35"
end
skipButton.Activated:Connect(function()
	menu.Visible = false
	if C.Products.SkipLevel == 0 then
		warn("[HUD] the SkipLevel product id is not set (Shared.C.Products)")
		return
	end
	MarketplaceService:PromptProductPurchase(player, C.Products.SkipLevel)
end)

local function refreshMenu()
	if menu.Visible then
		refreshSkip()
		refreshShop()
		refreshWardrobe()
	end
end
menu:GetPropertyChangedSignal("Visible"):Connect(refreshMenu)
for _, name in { "Passes", "Shards", "EqFlash", "EqOutline", "EqTrail", "EqLantern", "CheckpointOrder", "HoldingLantern" } do
	player:GetAttributeChangedSignal(name):Connect(refreshMenu)
end

-- Hint (PLAN.md onHintButton): the server decides free or paid. The label follows FreeHints
-- and never blinks or changes colour (design/monetization.md section 4).
local function refreshHintButton()
	hintButton.Text = if player:GetAttribute("FreeHints") == 0 then "Hint R$10" else "Hint"
end
refreshHintButton()
player:GetAttributeChangedSignal("FreeHints"):Connect(refreshHintButton)
local function onHintButton()
	requestHint:FireServer()
end
hintButton.Activated:Connect(onHintButton)
ContextActionService:BindAction("AskHint", function(_, state)
	if state == Enum.UserInputState.Begin then
		onHintButton()
	end
end, false, Enum.KeyCode.H, Enum.KeyCode.DPadDown)

-- Callouts (PLAN.md 2.11): duo only. A bubble over the caller's head for everyone, and a
-- banner with a sound on the partner's screen. The server enforces the same cooldown.
local CALLOUT_TEXT = { Switch = "Switch!", Wait = "Wait!" }
local lastCallout = -math.huge
local function callout(kind: string)
	if ReplicatedStorage:GetAttribute("Mode") ~= "Duo" or os.clock() - lastCallout < C.CalloutCooldown then
		return
	end
	lastCallout = os.clock()
	calloutRemote:FireServer(kind)
end
for kind, button in calloutButtons do
	button.Activated:Connect(function()
		callout(kind)
	end)
end
for kind, keys in { Switch = { Enum.KeyCode.Q, Enum.KeyCode.DPadLeft }, Wait = { Enum.KeyCode.R, Enum.KeyCode.DPadRight } } do
	ContextActionService:BindAction("Callout" .. kind, function(_, state)
		if state == Enum.UserInputState.Begin then
			callout(kind)
		end
	end, false, table.unpack(keys))
end
local function refreshCalloutButtons()
	for _, button in calloutButtons do
		button.Visible = ReplicatedStorage:GetAttribute("Mode") == "Duo"
	end
end
refreshCalloutButtons()
ReplicatedStorage:GetAttributeChangedSignal("Mode"):Connect(refreshCalloutButtons)

local bannerCount = 0
calloutRemote.OnClientEvent:Connect(function(userId: number, kind: string)
	local text = CALLOUT_TEXT[kind]
	local caller = Players:GetPlayerByUserId(userId)
	if not text or not caller then
		return
	end
	local head = caller.Character and caller.Character:FindFirstChild("Head")
	if head then
		pcall(TextChatService.DisplayBubble, TextChatService, head, text) -- needs bubble chat on
	end
	if caller == player then
		return
	end
	sfxCallout.TimePosition = 0
	sfxCallout:Play()
	bannerCount += 1
	local mine = bannerCount
	calloutBanner.Text = caller.DisplayName .. ": " .. text
	calloutBanner.Visible = true
	task.delay(C.CalloutShowTime, function()
		if mine == bannerCount then
			calloutBanner.Visible = false
		end
	end)
end)

local function onNotify(kind: string, data: any)
	if kind == "RunFinished" then
		showFinish(tonumber(data.ms) or 0, data.ranked == true, data.skipped == true)
	elseif kind == "Hint" then
		local seconds = tonumber(data.seconds) or C.HintSeconds
		hintNow:Fire(seconds)
		showToast(tostring(data.text), seconds)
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
