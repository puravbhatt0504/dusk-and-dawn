-- HUDClient (LocalScript) -> StarterGui.HUD.HUDClient
-- Milestones M3, M5, M8 to M11: the Reset button, the respawn fade, the toast (also used as
-- the "level complete" banner and for the zone toasts), the run timer, the Finish screen,
-- the Menu with Level Select, Skip, Shop, Crates (M30) and Wardrobe, the Hint button and the callouts.
-- Contract: PLAN.md 2.6, 2.11 and 5.3 (script 6); design/art-audio.md 9.2 and 9.4;
-- design/monetization.md section 2 (where each product is offered, and where it never is).

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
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
local INK = Color3.fromHex("15171C") -- M30b: graphite, no purple (owner)
local PAPER = Color3.fromHex("FFF8EC")
local GOLD = Color3.fromHex("F2B53A") -- SolaraGold
local CARD = Color3.fromHex("242830") -- M30: menu cards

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
	Crates = menu:WaitForChild("Crates"),
	Wardrobe = menu:WaitForChild("Wardrobe"),
	Rewards = menu:WaitForChild("Rewards"), -- M31
}
local tabs: { [string]: TextButton } = {
	Levels = menu:WaitForChild("TabLevels"),
	Shop = menu:WaitForChild("TabShop"),
	Crates = menu:WaitForChild("TabCrates"),
	Wardrobe = menu:WaitForChild("TabWardrobe"),
	Rewards = menu:WaitForChild("TabRewards"),
}
local menuScale = menu:WaitForChild("UIScale") :: UIScale
local backdrop = hud:WaitForChild("Backdrop") :: Frame
local levelButtons: { TextButton } = {}
for n = 1, 10 do -- SetupPlace makes Level1 to Level10 (PLAN.md M18, M54)
	levelButtons[n] = pages.Levels:WaitForChild("Level" .. n)
end
local skipButton = pages.Levels:WaitForChild("SkipButton") :: TextButton
local skipNote = pages.Levels:WaitForChild("SkipNote") :: TextLabel
local hintButton = hud:WaitForChild("HintButton") :: TextButton
-- M57 (owner, 3 Dec 2026: "shift reset menu and hint to top right corner", "shift hint button
-- below menu button"): Reset and Menu side by side in the top bar's band (GuiService.TopbarInset),
-- Menu in the corner, and Hint (hidden outside a run) under Menu. The old column (y 176 to 324) ran
-- into Jump on a phone. The row is 200 wide, so it clears the centred Timer / Skip tutorial (180
-- wide) down to a 596-wide screen; where it meets the centred PvP queue banner (500 wide: a phone),
-- the banner drops below the band. Under Menu is where a computer shows the Roblox player list, so
-- Hint joins the row (left of Reset) wherever the 320-wide row still clears Skip tutorial: 836 wide
-- and up (computers, tablets, big phones). An iPhone 7 (667) keeps Hint under Menu.
local function placeCornerButtons()
	local band = GuiService.TopbarInset.Max.Y
	local y = math.max(4, (band - 44) / 2)
	local width = hud.AbsoluteSize.X
	local rowLeft = width - 24 - menuButton.Size.X.Offset - resetButton.Size.X.Offset
	menuButton.Position = UDim2.new(1, -16, 0, y)
	resetButton.Position = UDim2.new(1, -24 - menuButton.Size.X.Offset, 0, y)
	if rowLeft - 8 - hintButton.Size.X.Offset >= width / 2 + 98 then
		hintButton.Position = UDim2.new(0, rowLeft - 8, 0, y)
	else
		hintButton.Position = UDim2.new(1, -16, 0, y + 52)
	end
	local queue = hud:FindFirstChild("PvpQueue")
	if queue and queue:IsA("GuiObject") then
		queue.Position = UDim2.new(0.5, 0, 0, if width / 2 + 258 > rowLeft then band + 8 else 16)
	end
end
placeCornerButtons()
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeCornerButtons)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeCornerButtons)
local hintNow = hud:WaitForChild("HintNow") :: BindableEvent
local calloutButtons: { [string]: TextButton } = {
	Switch = hud:WaitForChild("CalloutSwitch"),
	Wait = hud:WaitForChild("CalloutWait"),
}
local calloutBanner = hud:WaitForChild("CalloutBanner") :: TextLabel
local sfxShard = SoundService:WaitForChild("SfxShard") :: Sound
local sfxCallout = SoundService:WaitForChild("SfxCallout") :: Sound
local sfxTick = SoundService:WaitForChild("SfxTick") :: Sound
local pvpResult: any = hud:WaitForChild("PvpResult") -- M43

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
-- in play the Crosshair is the aim. M53: Ctrl turns the pointer on and off in play too; a
-- visible Modal button is what lets first person give the mouse up (as the Menu's Close does).
local pointerFree = Instance.new("TextButton")
pointerFree.Name = "PointerFree"
pointerFree.Size = UDim2.new(0, 0, 0, 0)
pointerFree.BackgroundTransparency = 1
pointerFree.Text = ""
pointerFree.Modal = true
pointerFree.Visible = false
pointerFree.Parent = hud
ContextActionService:BindAction("FreePointer", function(_, state)
	if state == Enum.UserInputState.Begin then
		pointerFree.Visible = not pointerFree.Visible
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl)
local controlsCard: Frame? = nil -- M50: made with the tutorial code below
RunService.RenderStepped:Connect(function()
	UserInputService.MouseIconEnabled = menu.Visible
		or finish.Visible
		or pvpResult.Visible
		or pointerFree.Visible
		or player:GetAttribute("Inspecting") == true
		or (controlsCard ~= nil and controlsCard.Visible)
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

-- The Menu (PLAN.md openMenu): five tabs (M30, M31 Rewards), each showing its own page and hiding the
-- others; the active tab is gold. Levels above the highest LevelReached of the players present
-- are greyed out.
local function showTab(name: string)
	for key, page in pages do
		page.Visible = key == name
	end
	for key, tab in tabs do
		local on = key == name
		tab.BackgroundColor3 = if on then GOLD else INK
		tab.BackgroundTransparency = if on then 0 else 0.6
		tab.TextColor3 = if on then INK else PAPER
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
-- M44: the Menu (620 x 520) shrinks to fit the screen with 12 to spare on each side, never grows,
-- so Close (bottom right) is on a phone too: 812 x 375 -> 0.675; 1280 x 720 and up -> 1.
-- Studio only: the attribute TestViewport (a Vector2) stands in for the screen (M44Check).
local function menuFit(): number
	local size = if RunService:IsStudio() and typeof(player:GetAttribute("TestViewport")) == "Vector2" then player:GetAttribute("TestViewport") else hud.AbsoluteSize
	return math.min(1, (size.X - 24) / 620, (size.Y - 24) / 520)
end
-- M57: on a phone the Roblox buttons (top left; GuiService.TopbarInset is the free part of that
-- bar) covered the Menu's title, so the Menu moves right just enough to clear them, never past
-- 12 from the right edge. 874 x 402 at fit 0.727: left 212 < 268 -> 56 right. A computer: 0.
local function menuShift(fit: number): number
	local size, inset = hud.AbsoluteSize, GuiService.TopbarInset
	local left, top = size.X / 2 - 310 * fit, size.Y / 2 - 260 * fit
	if top >= inset.Max.Y or left >= inset.Min.X + 8 then
		return 0
	end
	return math.max(0, math.min(inset.Min.X + 8 - left, size.X / 2 - 310 * fit - 12))
end
local function placeMenu(fit: number)
	menu.Position = UDim2.new(0.5, menuShift(fit), 0.5, 0)
end
local function openMenu()
	refreshLevels()
	showTab("Levels")
	menu.Visible = true
	local fit = menuFit()
	placeMenu(fit)
	menuScale.Scale = 0.92 * fit -- M30: a small pop in
	TweenService:Create(menuScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()
end
for _, signal in { hud:GetPropertyChangedSignal("AbsoluteSize"), player:GetAttributeChangedSignal("TestViewport") } do
	signal:Connect(function() -- a phone turned, a window resized
		menuScale.Scale = menuFit()
		placeMenu(menuScale.Scale)
	end)
end
menu:GetPropertyChangedSignal("Visible"):Connect(function()
	backdrop.Visible = menu.Visible
end)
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
	timer.Visible = run and ReplicatedStorage:GetAttribute("Level") ~= C.TutorialLevel -- M50: no clock in the tutorial
	hintButton.Visible = run
	lobbyButton.Visible = run
end
refreshPhase()
ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(refreshPhase)
ReplicatedStorage:GetAttributeChangedSignal("Level"):Connect(refreshPhase)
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

-- Passes owned, plus (M30) the crate skins owned from crates or Dust.
local function ownedPasses(): { string }
	local owned = string.split(player:GetAttribute("Passes") or "", ",")
	for _, id in string.split(player:GetAttribute("GunSkins") or "", ",") do
		table.insert(owned, id)
	end
	if Shared.ownsAll(player.UserId) then -- M49: the owner has every pass and crate skin
		for key in Shared.C.Passes do
			table.insert(owned, key)
		end
		for _, slot in { "Gun", "Shot" } do
			for _, item in Shared.Cosmetics[slot] do
				if item.rarity then
					table.insert(owned, item.id)
				end
			end
		end
	end
	return owned
end
-- M35: seconds left on a rental of this skin (0 or less: none). M34: the same for VIP.
local function rentLeft(id: string): number
	return (player:GetAttribute("Rent" .. id) or 0) - workspace:GetServerTimeNow()
end
local function vipLeft(): number
	return (player:GetAttribute("VipUntil") or 0) - workspace:GetServerTimeNow()
end
local function wearable(slot: string, id: string): boolean
	local owned = ownedPasses()
	return Shared.canWear(slot, id, function(passKey)
		return table.find(owned, passKey) ~= nil or rentLeft(passKey) > 0
	end, if Shared.ownsAll(player.UserId) then math.huge else Shared.shardCount(player:GetAttribute("Shards")))
end
-- M44: the one Robux purchase path of the Shop, Crates and Wardrobe buttons: the pass's own
-- Roblox window (Roblox charges and checks; Shop.owns reads it). Owned: nothing; id 0: a toast.
local function promptPass(key: string)
	if table.find(ownedPasses(), key) then
		return
	end
	if (C.Passes[key] or 0) == 0 then
		warn("[HUD] the " .. key .. " pass id is not set (Shared.C.Passes)")
		showToast("Not on sale yet", 2)
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, C.Passes[key])
end

-- M30: a rounded card behind a group of menu items.
local function card(parent: Instance, name: string, position: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = CARD
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	frame.ZIndex = 31
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
	frame.Parent = parent
	return frame
end
-- M48: a gun skin's rendered icon (Shared.SkinImages) filling `parent`, or nil while its image
-- is not uploaded (""). M48 Shots: a Shot's (Shared.ShotImages); `slot` "Shot" settles "Default".
local function skinIcon(parent: GuiObject, id: string, slot: string?): ImageLabel?
	local image = if slot == "Shot" then Shared.ShotImages[id] else Shared.SkinImages[id] or Shared.ShotImages[id]
	if not image or image == "" then
		return nil
	end
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.Size = UDim2.fromScale(1, 1)
	icon.BackgroundTransparency = 1
	icon.Image = image
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = parent.ZIndex
	icon.Parent = parent
	return icon
end
local function goldButton(button: TextButton)
	button.BackgroundColor3 = GOLD
	button.BackgroundTransparency = 0
	button.TextColor3 = INK
end
local function scroller(parent: Instance, name: string, position: UDim2, size: UDim2, gap: number): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.Position = position
	list.Size = size
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = GOLD
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ZIndex = 31
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = parent
	return list
end

-- M51: Dawn Gems. The balance sits at the Menu's top right (cyan, left of the VIP badge). Every
-- gem purchase first asks in GemConfirm, which shows the price and the balance; Yes fires
-- BuyWithGems(kind, arg) and the server checks the price and the balance again. Too few gems:
-- the box says so and "Get Gems" opens the Shop tab's packs.
local GEM = Color3.fromHex("5CE1E6") -- LunaraCyan, no purple
local buyWithGems = remotes:WaitForChild("BuyWithGems") :: RemoteEvent -- made by Shop.init
local function gems(): number
	return player:GetAttribute("Gems") or 0
end
local gemBadge = Instance.new("TextLabel")
gemBadge.Name = "GemBadge"
gemBadge.AnchorPoint = Vector2.new(1, 0)
gemBadge.Position = UDim2.new(1, -84, 0, 16)
gemBadge.Size = UDim2.new(0, 132, 0, 26)
gemBadge.BackgroundColor3 = GEM
gemBadge.TextColor3 = INK
gemBadge.Font = Enum.Font.GothamBlack
gemBadge.TextSize = 15
gemBadge.Text = "0 Gems"
gemBadge.ZIndex = 32
Instance.new("UICorner", gemBadge).CornerRadius = UDim.new(0, 8)
gemBadge.Parent = menu
local gemConfirm = Instance.new("Frame")
gemConfirm.Name = "GemConfirm"
gemConfirm.Size = UDim2.new(1, 0, 1, 0)
gemConfirm.BackgroundColor3 = INK
gemConfirm.BackgroundTransparency = 0.05
gemConfirm.BorderSizePixel = 0
gemConfirm.ZIndex = 50
gemConfirm.Active = true -- the menu under it takes no clicks
gemConfirm.Visible = false
Instance.new("UICorner", gemConfirm).CornerRadius = UDim.new(0, 18)
gemConfirm.Parent = menu
local confirmText = menuItem(gemConfirm, "ConfirmText", "", UDim2.new(0, 40, 0, 140), UDim2.new(1, -80, 0, 120), 24, true)
confirmText.TextXAlignment = Enum.TextXAlignment.Center
confirmText.TextWrapped = true
local confirmYes = menuItem(gemConfirm, "ConfirmYes", "", UDim2.new(0.5, -170, 0, 290), UDim2.new(0, 160, 0, 48), 20)
goldButton(confirmYes)
local confirmNo = menuItem(gemConfirm, "ConfirmNo", "Cancel", UDim2.new(0.5, 10, 0, 290), UDim2.new(0, 160, 0, 48), 20)
for _, child in { confirmText, confirmYes, confirmNo } do
	child.ZIndex = 51
end
local confirmed: (() -> ())? = nil
-- ("Skin", "GunEmber") -> "Ember"; ("Rent", "GunCrown") -> "Crown for 1 day"; ("Crate", 10) ->
-- "10 crate pulls"; ("Vip") -> "30 days of VIP".
local function gemThing(kind: string, arg: any): string
	local item = typeof(arg) == "string" and Shared.cosmetic("Gun", arg)
	if kind == "Crate" then
		return if arg == 1 then "1 crate pull" else arg .. " crate pulls"
	elseif kind == "Vip" then
		return C.VipDays .. " days of VIP"
	end
	return (if item then item.name else tostring(arg)) .. (if kind == "Rent" then " for 1 day" else "")
end
-- "Buy Ember for 600 Dawn Gems?\nYou have 1300." or "Ember costs 600 Dawn Gems.\nYou have 200.";
-- nothing for a thing gems cannot buy.
local function askGems(kind: string, arg: any)
	local cost = Shared.gemPrice(kind, arg)
	if not cost then
		return
	end
	local what = gemThing(kind, arg)
	if gems() >= cost then
		confirmText.Text = string.format("Buy %s for %d Dawn Gems?\nYou have %d.", what, cost, gems())
		confirmYes.Text = "Yes, buy"
		confirmed = function()
			buyWithGems:FireServer(kind, arg)
		end
	else
		confirmText.Text = string.format("%s costs %d Dawn Gems.\nYou have %d.", what, cost, gems())
		confirmYes.Text = "Get Gems"
		confirmed = function()
			showTab("Shop")
		end
	end
	gemConfirm.Visible = true
end
confirmYes.Activated:Connect(function()
	gemConfirm.Visible = false
	local go = confirmed
	confirmed = nil
	if go then
		go()
	end
end)
confirmNo.Activated:Connect(function()
	gemConfirm.Visible = false
	confirmed = nil
end)
-- M51: a gem pack's own Roblox window (Roblox shows the Robux price and charges; the receipt adds the gems).
local function promptPack(key: string)
	if (C.Products[key] or 0) == 0 then
		warn("[HUD] the " .. key .. " product id is not set (Shared.C.Products)")
		showToast("Not on sale yet", 2)
		return
	end
	MarketplaceService:PromptProductPurchase(player, C.Products[key])
end

-- M30b: a gun skin's line: "Ember  Epic  Owned", "...  Locked: crate, Craft 150 or 600 Gems", "Jade  Free".
-- M31: Shot effects too, and earned items: "Supernova  Mythic  Locked: Spark Crate".
local SOURCE_LOCK = { spark = "Spark Crate", login = "login day 21", wheel = "wheel jackpot", hof = "Hall of Fame" }
local function skinStatus(id: string): string
	local item = (Shared.crateItem(id) or Shared.cosmetic("Gun", id)) :: { [string]: any }
	local tier = Shared.rarity(item.rarity)
	local name = item.name or "Default"
	if not tier then
		return name .. "  Free"
	elseif table.find(ownedPasses(), id) then
		return string.format("%s  %s  Owned", name, tier.key)
	elseif rentLeft(id) > 0 then -- M35
		return string.format("%s  %s  Rented: %s", name, tier.key, Shared.timeLeft(rentLeft(id)))
	elseif item.source then
		return string.format("%s  %s  Locked: %s", name, tier.key, SOURCE_LOCK[item.source])
	end
	return string.format("%s  %s  Locked: crate, Craft %d or %d Gems", name, tier.key, tier.craft, tier.gems)
end

-- M31: a Shot effect's streak as parts, for a ViewportFrame (which draws no Trail): the bolt
-- ball and two glowing segments in the trail colours, beside a gun built around `centre`.
local function addStreak(gun: Instance, id: string, centre: Vector3, length: number)
	local item = Shared.cosmetic("Shot", id)
	if not item or not item.trail then
		return
	end
	local streak = Instance.new("Model")
	streak.Name = "Streak"
	local width = math.max(0.12, (item.width or 0.24) * 0.5)
	local x, y = centre.X + length * 0.3, centre.Y + length * 0.18
	for index, colour in { item.trail[1], item.trail[2] } do
		local part = Instance.new("Part")
		part.Name = "Glow" .. index
		part.Anchored = true
		part.Material = Enum.Material.Neon
		part.Color = colour
		part.Transparency = (index - 1) * 0.35
		part.Size = Vector3.new(width, width, length * 0.5)
		part.CFrame = CFrame.new(x, y, centre.Z + (index - 1.5) * length * 0.5)
		part.Parent = streak
	end
	local ball = Instance.new("Part")
	ball.Name = "Ball"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.Material = Enum.Material.Neon
	ball.Color = C.PortalColor.Day
	ball.Size = Vector3.one * (item.size or 0.35) * 1.3
	ball.Position = Vector3.new(x, y, centre.Z - length * 0.5)
	ball.Parent = streak
	streak.Parent = gun
end

-- M30b Inspect (CS-style): the Menu steps aside and a dressed copy of the gun turns in front of
-- the camera, in the world, so its particles show (a ViewportFrame draws none).
local gunTemplate = ReplicatedStorage:FindFirstChild("GunPreview") :: Model? -- made by SetupPlace
local gunCentre, gunLength = Vector3.zero, 3
if gunTemplate then
	local box, size = gunTemplate:GetBoundingBox() -- built with the Handle at the origin
	gunCentre, gunLength = box.Position, math.max(size.X, size.Y, size.Z)
end
local inspectBar = Instance.new("Frame")
inspectBar.Name = "InspectBar"
inspectBar.AnchorPoint = Vector2.new(0.5, 1)
inspectBar.Position = UDim2.new(0.5, 0, 1, -96) -- above the hotbar
inspectBar.Size = UDim2.new(0, 560, 0, 84)
inspectBar.BackgroundColor3 = CARD
inspectBar.BackgroundTransparency = 0.1
inspectBar.BorderSizePixel = 0
inspectBar.ZIndex = 30 -- the HUD sorts ZIndex globally: below its 31 children
inspectBar.Visible = false
Instance.new("UICorner", inspectBar).CornerRadius = UDim.new(0, 16)
local inspectRim = Instance.new("UIStroke")
inspectRim.Color = GOLD
inspectRim.Thickness = 2
inspectRim.Transparency = 0.35
inspectRim.Parent = inspectBar
inspectBar.Parent = hud
local inspectName = menuItem(inspectBar, "InspectName", "", UDim2.new(0, 18, 0, 10), UDim2.new(1, -150, 0, 30), 26, true)
local inspectStatus = menuItem(inspectBar, "InspectStatus", "", UDim2.new(0, 18, 0, 46), UDim2.new(1, -150, 0, 22), 15, true)
local backButton = menuItem(inspectBar, "BackButton", "Back", UDim2.new(1, -124, 0.5, -22), UDim2.new(0, 108, 0, 44), 20)
backButton.BackgroundColor3 = GOLD
backButton.BackgroundTransparency = 0
backButton.TextColor3 = INK
backButton.Modal = true -- frees the first-person mouse

local inspectModel: Model? = nil
local inspectFrom = "Levels"
local inspectShot: string? = nil -- M31: a Shot effect fires past the gun every 0.8 s
local lastInspectShot = 0
local function stopInspect()
	if inspectModel then
		inspectModel:Destroy()
		inspectModel = nil
	end
	inspectShot = nil
	inspectBar.Visible = false
	player:SetAttribute("Inspecting", nil)
end
local function inspect(id: string)
	local item = Shared.crateItem(id) or Shared.cosmetic("Gun", id)
	local _, slot = Shared.crateItem(id)
	if not gunTemplate or not item then
		return
	end
	for key, page in pages do
		if page.Visible then
			inspectFrom = key
		end
	end
	stopInspect()
	menu.Visible = false
	local model = gunTemplate:Clone()
	model.Name = "Inspect"
	inspectShot = if slot == "Shot" then id else item.shot -- M32: a Mythic gun fires its own shot
	Shared.dressGun(model, if slot == "Shot" then player:GetAttribute("EqGun") or "Default" else id)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		end
	end
	model.Parent = workspace.CurrentCamera
	inspectModel = model
	local tier = Shared.rarity(item.rarity)
	inspectName.Text = item.name or "Default"
	inspectName.TextColor3 = if tier then tier.color else PAPER
	inspectStatus.Text = skinStatus(id)
	inspectBar.Visible = true
	player:SetAttribute("Inspecting", true)
end
backButton.Activated:Connect(function()
	stopInspect()
	openMenu()
	showTab(inspectFrom)
end)
RunService.RenderStepped:Connect(function()
	if inspectModel then
		local spin = os.clock() * 0.2 * 2 * math.pi -- 0.2 turns a second
		local eye = workspace.CurrentCamera.CFrame
		inspectModel:PivotTo(eye * CFrame.new(0, 0, -1.1 * gunLength) * CFrame.Angles(math.rad(15), spin, 0) * CFrame.new(-gunCentre))
		if inspectShot and os.clock() - lastInspectShot > 0.8 then
			lastInspectShot = os.clock()
			local from = (eye * CFrame.new(0.5 * gunLength, -0.3 * gunLength, -0.8 * gunLength)).Position
			Shared.drawBolt(from, (eye * CFrame.new(0, 0, -120)).Position, C.PortalColor[player:GetAttribute("World") or "Day"], inspectShot, function() end)
		end
	end
end)

-- Shop (M51: a scrolling list `List`): the Dawn Gem packs, VIP (for gems), one card per pass and
-- the Crates link. A pack or pass button opens Roblox's own purchase window; an owned pass reads
-- "Owned". In Level 1 before the first checkpoint nothing is offered.
local shopList = scroller(pages.Shop, "List", UDim2.new(), UDim2.new(1, 0, 1, 0), 6)
local shopButtons: { [string]: TextButton } = {}
local passByKey: { [string]: { [string]: any } } = {}
-- M51: five pack cards in a row: the gems, the bonus, "First buy: x2!" until that pack is bought.
local packRow = Instance.new("Frame")
packRow.Name = "GemPacks"
packRow.Size = UDim2.new(1, -10, 0, 104)
packRow.BackgroundTransparency = 1
packRow.ZIndex = 31
packRow.LayoutOrder = 1
packRow.Parent = shopList
local packFirst: { [string]: TextButton } = {}
for index, pack in Shared.GemPacks do
	local box = card(packRow, pack.key .. "Card", UDim2.new((index - 1) / 5, 0, 0, 0), UDim2.new(0.2, -6, 1, 0))
	local amount = menuItem(box, "Amount", pack.gems .. " Gems", UDim2.new(0, 6, 0, 6), UDim2.new(1, -12, 0, 22), 17, true)
	amount.TextXAlignment = Enum.TextXAlignment.Center
	amount.TextColor3 = GEM
	local bonus = menuItem(box, "Bonus", if pack.bonus > 0 then "+" .. pack.bonus .. "% bonus" else "", UDim2.new(0, 6, 0, 30), UDim2.new(1, -12, 0, 16), 13, true)
	bonus.TextXAlignment = Enum.TextXAlignment.Center
	local first = menuItem(box, "First", "First buy: x2!", UDim2.new(0, 6, 0, 48), UDim2.new(1, -12, 0, 16), 13, true)
	first.TextXAlignment = Enum.TextXAlignment.Center
	first.TextColor3 = GOLD
	packFirst[pack.key] = first
	local buy = menuItem(box, pack.key, "R$" .. pack.robux, UDim2.new(0, 6, 1, -38), UDim2.new(1, -12, 0, 32), 16)
	goldButton(buy)
	buy.Activated:Connect(function()
		promptPack(pack.key)
	end)
end
-- M34: VIP: the perks, the time left and the button (M51: 600 gems, asked first).
local vipCard = card(shopList, "VipCard", UDim2.new(), UDim2.new(1, -10, 0, 52))
vipCard.LayoutOrder = 2
local vipRim = Instance.new("UIStroke")
vipRim.Color = GOLD
vipRim.Thickness = 2
vipRim.Parent = vipCard
menuItem(vipCard, "VipTitle", "VIP", UDim2.new(0, 14, 0, 4), UDim2.new(0, 50, 0, 24), 20, true).TextColor3 = GOLD
local vipStatus = menuItem(vipCard, "VipStatus", "", UDim2.new(0, 64, 0, 4), UDim2.new(1, -240, 0, 24), 15, true)
menuItem(vipCard, "VipInfo", "Gold VIP tag and name, and a second free spin every day.", UDim2.new(0, 14, 0, 28), UDim2.new(1, -190, 0, 20), 14, true).TextTransparency = 0.25
local vipBuy = menuItem(vipCard, "VipBuy", C.VipGems .. " Gems", UDim2.new(1, -166, 0, 7), UDim2.new(0, 154, 0, 38), 16)
goldButton(vipBuy)
vipBuy.Activated:Connect(function()
	askGems("Vip")
end)
local vipBadge = Instance.new("TextLabel") -- top right of the Menu while VIP
vipBadge.Name = "VipBadge"
vipBadge.AnchorPoint = Vector2.new(1, 0)
vipBadge.Position = UDim2.new(1, -20, 0, 16)
vipBadge.Size = UDim2.new(0, 56, 0, 26)
vipBadge.BackgroundColor3 = GOLD
vipBadge.TextColor3 = INK
vipBadge.Font = Enum.Font.GothamBlack
vipBadge.TextSize = 16
vipBadge.Text = "VIP"
vipBadge.ZIndex = 32
vipBadge.Visible = false
Instance.new("UICorner", vipBadge).CornerRadius = UDim.new(0, 8)
vipBadge.Parent = menu
for index, pass in Shared.Passes do
	passByKey[pass.key] = pass
	local row = card(shopList, pass.key .. "Card", UDim2.new(), UDim2.new(1, -10, 0, 52))
	row.LayoutOrder = 2 + index
	menuItem(row, pass.key .. "Name", pass.name, UDim2.new(0, 14, 0, 4), UDim2.new(1, -130, 0, 24), 20, true)
	menuItem(row, pass.key .. "Info", pass.info, UDim2.new(0, 14, 0, 28), UDim2.new(1, -130, 0, 20), 15, true).TextTransparency = 0.25
	local buy = menuItem(row, pass.key, "R$" .. pass.price, UDim2.new(1, -106, 0, 6), UDim2.new(0, 94, 0, 40), 20)
	goldButton(buy)
	buy.Activated:Connect(function()
		promptPass(pass.key)
	end)
	shopButtons[pass.key] = buy
end
local skinsLink = menuItem(shopList, "SkinsLink", "Gun skins and Portal Crates  >", UDim2.new(), UDim2.new(1, -10, 0, 44), 20)
skinsLink.LayoutOrder = 10
skinsLink.Activated:Connect(function()
	showTab("Crates")
end)
local shopNote = menuItem(shopList, "ShopNote", "The shop opens after the first checkpoint.", UDim2.new(), UDim2.new(1, -10, 0, 24), 16, true)
shopNote.LayoutOrder = 0

local function refreshShop()
	local early = ReplicatedStorage:GetAttribute("Phase") ~= "Lobby" -- the lobby's Shop is open (owner, 25 Nov 2026)
		and ReplicatedStorage:GetAttribute("Level") == 1
		and (player:GetAttribute("CheckpointOrder") or 0) == 0
	for _, child in shopList:GetChildren() do
		if child:IsA("GuiObject") then
			child.Visible = not early
		end
	end
	shopNote.Visible = early
	gemBadge.Text = gems() .. " Gems" -- M51
	local bought = string.split(player:GetAttribute("GemPacks") or "", ",")
	for key, first in packFirst do
		first.Visible = not table.find(bought, key)
	end
	local left = vipLeft()
	vipStatus.Text = if left > 0 then "VIP: " .. Shared.timeLeft(left) else "30 days, no auto-renew"
	vipBuy.Text = if left > 0 then "+30 days " .. C.VipGems .. " Gems" else C.VipGems .. " Gems"
	vipBadge.Visible = left > 0
	local owned = ownedPasses()
	for key, button in shopButtons do
		local has = table.find(owned, key) ~= nil
		button.Text = if has then "Owned" else "R$" .. passByKey[key].price
		button.Active = not has
		button.AutoButtonColor = not has
	end
end

-- M30 Crates: the Portal Crate card (open, Dust, the odds of each tier) and a list of every
-- crate skin with its own chance, Buy (M51: its gems) and Craft (Dust). Where Roblox restricts
-- paid random items (CratesAllowed false) a note replaces the pull buttons.
local craftRemote = remotes:WaitForChild("CraftSkin") :: RemoteEvent
local crateCard = card(pages.Crates, "CrateCard", UDim2.new(0, 0, 0, 0), UDim2.new(0, 200, 1, 0))
menuItem(crateCard, "CrateTitle", "Portal Crate", UDim2.new(0, 14, 0, 10), UDim2.new(1, -28, 0, 28), 22, true).TextColor3 = GOLD
local crateInfo = menuItem(crateCard, "CrateInfo", "One random gun skin. A skin you already own gives Dust.", UDim2.new(0, 14, 0, 40), UDim2.new(1, -28, 0, 40), 14, true)
crateInfo.TextWrapped = true
crateInfo.TextYAlignment = Enum.TextYAlignment.Top
-- M51: 1 pull or 10 (the price of 9), for gems, asked first.
local openCrate = menuItem(crateCard, "OpenCrate", "1 pull\n" .. C.CrateGems .. " Gems", UDim2.new(0, 14, 0, 88), UDim2.new(0.5, -17, 0, 48), 14)
local openCrate10 = menuItem(crateCard, "OpenCrate10", "10 pulls\n" .. C.Crate10Gems .. " Gems", UDim2.new(0.5, 3, 0, 88), UDim2.new(0.5, -17, 0, 48), 14)
for count, button in { [1] = openCrate, [10] = openCrate10 } do
	goldButton(button)
	button.Activated:Connect(function()
		askGems("Crate", count)
	end)
end
local regionNote = menuItem(crateCard, "RegionNote", "Crates are not available where you live. Buy or craft skins instead.", UDim2.new(0, 14, 0, 84), UDim2.new(1, -28, 0, 56), 14, true)
regionNote.TextWrapped = true
regionNote.TextYAlignment = Enum.TextYAlignment.Top
local dustLabel = menuItem(crateCard, "DustLabel", "Dust: 0", UDim2.new(0, 14, 0, 146), UDim2.new(1, -28, 0, 24), 18, true)
for index, tier in Shared.Rarities do
	local odds = menuItem(crateCard, "Odds" .. tier.key, string.format("%s   %g%%", tier.key, tier.weight), UDim2.new(0, 14, 0, 178 + (index - 1) * 22), UDim2.new(1, -28, 0, 20), 15, true)
	odds.TextColor3 = tier.color
end
local oddsNote = menuItem(crateCard, "OddsNote", "Odds are fixed and the same for everyone.", UDim2.new(0, 14, 0, 270), UDim2.new(1, -28, 0, 40), 13, true)
oddsNote.TextWrapped = true
oddsNote.TextTransparency = 0.3

local skinList = scroller(pages.Crates, "SkinList", UDim2.new(0, 212, 0, 0), UDim2.new(1, -212, 1, 0), 6)
local skinRows: { [string]: { buy: TextButton, craft: TextButton, tier: { [string]: any } } } = {}
for index, odds in Shared.crateOdds() do
	local item = Shared.cosmetic("Gun", odds.id) :: { [string]: any }
	local tier = Shared.rarity(odds.rarity) :: { [string]: any }
	local row = card(skinList, odds.id, UDim2.new(), UDim2.new(1, -10, 0, 52))
	row.LayoutOrder = index
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.new(0, 6, 0, 6)
	bar.Size = UDim2.new(0, 6, 1, -12)
	bar.BackgroundColor3 = tier.color
	bar.BorderSizePixel = 0
	bar.ZIndex = 32
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	bar.Parent = row
	local icon = skinIcon(row, odds.id) -- M48: the skin's picture left of its name
	if icon then
		icon.Position, icon.Size, icon.ScaleType = UDim2.new(0, 16, 0, 0), UDim2.new(0, 80, 1, 0), Enum.ScaleType.Crop
	end
	local nameX = if icon then 100 else 20
	menuItem(row, "SkinName", item.name .. "  >", UDim2.new(0, nameX, 0, 4), UDim2.new(1, -170 - nameX, 0, 24), 18, true)
	local look = menuItem(row, "Inspect", "", UDim2.new(0, 0, 0, 0), UDim2.new(1, -170, 1, 0), 14, true) -- M30b: the name opens Inspect
	look.Active = true
	look.ZIndex = 33
	look.Activated:Connect(function()
		inspect(odds.id)
	end)
	menuItem(row, "Chance", string.format("%s  %.2f%%", tier.key, odds.chance), UDim2.new(0, nameX, 0, 28), UDim2.new(1, -170 - nameX, 0, 18), 14, true).TextColor3 = tier.color
	local buy = menuItem(row, "Buy", tier.gems .. " Gems", UDim2.new(1, -164, 0, 8), UDim2.new(0, 76, 0, 36), 13)
	local craft = menuItem(row, "Craft", "Craft " .. tier.craft, UDim2.new(1, -82, 0, 8), UDim2.new(0, 76, 0, 36), 15)
	buy.Activated:Connect(function()
		if not table.find(ownedPasses(), odds.id) then
			askGems("Skin", odds.id)
		end
	end)
	craft.Activated:Connect(function()
		if not table.find(ownedPasses(), odds.id) and (player:GetAttribute("Dust") or 0) >= tier.craft then
			craftRemote:FireServer(odds.id) -- the server checks the same
		end
	end)
	skinRows[odds.id] = { buy = buy, craft = craft, tier = tier }
end

local function refreshCrates()
	local allowed = player:GetAttribute("CratesAllowed") == true
	openCrate.Visible = allowed
	openCrate10.Visible = allowed
	regionNote.Visible = not allowed
	local dust = player:GetAttribute("Dust") or 0
	dustLabel.Text = "Dust: " .. dust
	local owned = ownedPasses()
	for id, row in skinRows do
		local has = table.find(owned, id) ~= nil
		row.buy.Text = if has then "Owned" else row.tier.gems .. " Gems"
		row.buy.Active = not has
		row.buy.AutoButtonColor = not has
		row.craft.Visible = not has
		local afford = dust >= row.tier.craft
		row.craft.Active = afford
		row.craft.TextTransparency = if afford then 0 else 0.6
	end
end

-- The reel (CS-style): 40 cards drawn with the true odds, the result at card 34, scrolled under
-- the centre marker in 5 s. Only the result is placed; nothing is staged as a near miss.
local REEL_CARDS, REEL_WIN, CARD_W, STEP, WINDOW_W = 40, 34, 110, 116, 588 -- WINDOW_W: Menu 620 - 32
local reel = Instance.new("Frame")
reel.Name = "Reel"
reel.Size = UDim2.new(1, 0, 1, 0)
reel.BackgroundColor3 = INK
reel.BackgroundTransparency = 0.02
reel.BorderSizePixel = 0
reel.ZIndex = 40
reel.Active = true -- the menu under it takes no clicks while it spins
reel.Visible = false
Instance.new("UICorner", reel).CornerRadius = UDim.new(0, 18)
reel.Parent = menu
local window = Instance.new("Frame")
window.Name = "Window"
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.new(0.5, 0, 0.42, 0)
window.Size = UDim2.new(0, WINDOW_W, 0, 130)
window.BackgroundColor3 = Color3.fromHex("0C0E11")
window.BorderSizePixel = 0
window.ClipsDescendants = true
window.ZIndex = 41
Instance.new("UICorner", window).CornerRadius = UDim.new(0, 12)
window.Parent = reel
local strip = Instance.new("Frame")
strip.Name = "Strip"
strip.Size = UDim2.new(0, REEL_CARDS * STEP, 1, -20)
strip.BackgroundTransparency = 1
strip.ZIndex = 42
strip.Parent = window
local marker = Instance.new("Frame")
marker.Name = "Marker"
marker.AnchorPoint = Vector2.new(0.5, 0)
marker.Position = UDim2.new(0.5, 0, 0, 0)
marker.Size = UDim2.new(0, 4, 1, 0)
marker.BackgroundColor3 = GOLD
marker.BorderSizePixel = 0
marker.ZIndex = 45
marker.Parent = window
local reelResult = menuItem(reel, "Result", "", UDim2.new(0, 16, 0.42, 80), UDim2.new(1, -32, 0, 40), 26, true)
reelResult.TextXAlignment = Enum.TextXAlignment.Center
reelResult.ZIndex = 41
local reelClose = menuItem(reel, "ReelClose", "Nice!", UDim2.new(0.5, -170, 1, -72), UDim2.new(0, 160, 0, 48), 22)
goldButton(reelClose)
reelClose.ZIndex = 41
reelClose.Activated:Connect(function()
	reel.Visible = false
end)
local reelWon = "Default"
local reelInspect = menuItem(reel, "ReelInspect", "Inspect", UDim2.new(0.5, 10, 1, -72), UDim2.new(0, 160, 0, 48), 22)
reelInspect.ZIndex = 41
reelInspect.Activated:Connect(function()
	reel.Visible = false
	inspect(reelWon)
end)

local reelCount = 0
-- M30b: the reel cards' camera, side-on to the gun (square card, field of view 30).
local reelEye = CFrame.lookAt(gunCentre + Vector3.new(gunLength * 2.1, gunLength * 0.35, 0), gunCentre)
local function playReel(id: string, duplicate: boolean, dust: number, crate: string?, pulls: number?, new: number?)
	local won = Shared.crateItem(id)
	if not won then
		return
	end
	reelCount += 1
	local mine = reelCount
	strip:ClearAllChildren()
	local faces = {}
	for n = 1, REEL_CARDS do
		local item = if n == REEL_WIN then won else Shared.crateItem(Shared.rollCrate(math.random(), crate)) :: { [string]: any }
		local tier = Shared.rarity(item.rarity) :: { [string]: any }
		-- M30b: each card shows the skin's gun (owner: "previews of the skin instead of the names")
		local face = Instance.new("ViewportFrame")
		face.Name = "Card" .. n
		face.Position = UDim2.new(0, (n - 1) * STEP, 0, 0)
		face.Size = UDim2.new(0, CARD_W, 1, 0)
		face.BackgroundColor3 = CARD:Lerp(tier.color, 0.25)
		face.BorderSizePixel = 0
		face.Ambient = Color3.fromRGB(170, 170, 180)
		face.LightDirection = Vector3.new(-1, -1, -0.5)
		face.ZIndex = 43
		Instance.new("UICorner", face).CornerRadius = UDim.new(0, 10)
		local eye = Instance.new("Camera")
		eye.FieldOfView = 30
		eye.CFrame = reelEye
		eye.Parent = face
		face.CurrentCamera = eye
		if skinIcon(face, item.id) then -- M48: the rendered icon; the 3D gun only while it has none
			face.CurrentCamera = nil
		elseif gunTemplate then
			local gunCopy = gunTemplate:Clone()
			local isShot = Shared.cosmetic("Shot", item.id) ~= nil -- M31: a Shot card is a plain gun with its streak
			Shared.dressGun(gunCopy, if isShot then "Default" else item.id)
			if isShot then
				addStreak(gunCopy, item.id, gunCentre, gunLength)
			end
			gunCopy.Parent = face
		end
		local band = Instance.new("Frame")
		band.Name = "Band"
		band.AnchorPoint = Vector2.new(0, 1)
		band.Position = UDim2.new(0, 0, 1, 0)
		band.Size = UDim2.new(1, 0, 0, 8)
		band.BackgroundColor3 = tier.color
		band.BorderSizePixel = 0
		band.ZIndex = 44
		band.Parent = face
		local rim = Instance.new("UIStroke")
		rim.Color = tier.color
		rim.Thickness = 4
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Parent = face
		face.Parent = strip
		faces[n] = face
	end
	strip.Position = UDim2.new(0, 0, 0, 10)
	reelResult.Text = ""
	reelClose.Visible = false
	reelInspect.Visible = false
	reelWon = id
	reel.Visible = true
	local target = WINDOW_W / 2 - ((REEL_WIN - 1) * STEP + CARD_W / 2)
	local tween = TweenService:Create(strip, TweenInfo.new(5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, target, 0, 10) })
	local lastCard = 0
	-- Only the cards inside the window are drawn: a ViewportFrame re-renders its gun whenever
	-- it moves, and 40 at once made the reel stutter at 30 fps (owner, 24 Nov 2026).
	local function cull()
		local x = strip.Position.X.Offset
		for n, face in faces do
			local left = x + (n - 1) * STEP
			face.Visible = left > -CARD_W and left < WINDOW_W
		end
	end
	cull()
	local ticking = RunService.RenderStepped:Connect(function()
		cull()
		local under = math.floor((WINDOW_W / 2 - strip.Position.X.Offset) / STEP)
		if under ~= lastCard then
			lastCard = under
			sfxTick.TimePosition = 0
			sfxTick:Play()
		end
	end)
	tween.Completed:Once(function()
		ticking:Disconnect()
		if mine ~= reelCount then
			return
		end
		local tier = Shared.rarity(won.rarity) :: { [string]: any }
		local many = (pulls or 1) > 1 -- M51: "Best of 10: Crown (Mythic)! 3 new, +45 Dust"
		reelResult.TextSize = if many then 20 else 26
		reelResult.Text = if many then string.format("Best of %d: %s (%s)! %d new, +%d Dust", pulls :: number, won.name, tier.key, new or 0, dust)
			elseif duplicate then string.format("Duplicate %s: +%d Dust", won.name, dust) else string.format("You got %s (%s)!", won.name, tier.key)
		reelResult.TextColor3 = tier.color
		reelClose.Visible = true
		reelInspect.Visible = true
		sfxShard.TimePosition = 0
		sfxShard:Play()
	end)
	tween:Play()
end

-- Wardrobe (M30: a scrolling list): the gun preview, then per slot a title, its swatches
-- (wrapping) and a note. The equipped swatch has a bright rim; a locked one is dimmed and the
-- note says how to unlock it. A locked pass swatch only switches to the Shop tab; neither it nor
-- a locked gun skin opens a purchase window by itself. M30b: a Gun swatch under the mouse, or the
-- last one clicked (locked ones too), shows in the preview, with its status, Inspect and Get it.
local wardrobeList = scroller(pages.Wardrobe, "List", UDim2.new(), UDim2.new(1, 0, 1, 0), 8)
local preview = Instance.new("ViewportFrame")
preview.Name = "GunPreview"
preview.Size = UDim2.new(1, -10, 0, 150)
preview.BackgroundColor3 = CARD
preview.BackgroundTransparency = 0.1
preview.Ambient = Color3.fromRGB(170, 170, 185)
preview.LightDirection = Vector3.new(-1, -1, -0.5)
preview.ZIndex = 31
preview.LayoutOrder = 0
Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 12)
local previewCamera = Instance.new("Camera")
previewCamera.FieldOfView = 30
previewCamera.Parent = preview
preview.CurrentCamera = previewCamera
preview.Parent = wardrobeList
local previewTemplate = ReplicatedStorage:FindFirstChild("GunPreview") -- made by SetupPlace
local previewModel = previewTemplate and previewTemplate:Clone() :: Model?
local previewCentre = Vector3.zero
if previewModel then
	previewModel.Parent = preview
	local box, size = previewModel:GetBoundingBox()
	previewCentre = box.Position
	local distance = math.max(size.X, size.Y, size.Z) * 1.5
	previewCamera.CFrame = CFrame.lookAt(previewCentre + Vector3.new(distance, distance * 0.25, 0), previewCentre)
end
local previewNote = menuItem(preview, "PreviewNote", "", UDim2.new(0, 14, 1, -30), UDim2.new(1, -260, 0, 22), 15, true)
local inspectButton = menuItem(preview, "InspectButton", "Inspect", UDim2.new(1, -112, 1, -48), UDim2.new(0, 100, 0, 38), 17)
local getButton = menuItem(preview, "GetButton", "Get it", UDim2.new(1, -220, 1, -48), UDim2.new(0, 100, 0, 38), 17)
goldButton(getButton)
-- M35: rent the previewed Legendary or Mythic skin for a day (the server checks the price).
local rentRemote = remotes:WaitForChild("RequestRent") :: RemoteEvent
local rentLabel = menuItem(preview, "RentLabel", "Rent 1 day", UDim2.new(1, -232, 0, 8), UDim2.new(0, 220, 0, 18), 14, true)
rentLabel.TextXAlignment = Enum.TextXAlignment.Right
local rentGems = menuItem(preview, "RentGems", "", UDim2.new(1, -232, 0, 28), UDim2.new(0, 106, 0, 34), 16) -- M51
goldButton(rentGems)
local rentSparks = menuItem(preview, "RentSparks", "", UDim2.new(1, -118, 0, 28), UDim2.new(0, 106, 0, 34), 15)
for _, child in { previewNote, inspectButton, getButton, rentLabel, rentGems, rentSparks } do
	child.ZIndex = 32 -- over the viewport (31)
end
local hoverPreview: string? = nil
local pickedPreview: string? = nil
local function previewId(): string
	return hoverPreview or pickedPreview or player:GetAttribute("EqGun") or "Default"
end
local function refreshPreview()
	local id = previewId()
	local item, slot = Shared.crateItem(id)
	if previewModel then
		Shared.dressGun(previewModel, if slot == "Shot" then player:GetAttribute("EqGun") or "Default" else id)
		local old = previewModel:FindFirstChild("Streak") -- M31: a Shot shows its streak
		if old then
			old:Destroy()
		end
		if slot == "Shot" then
			addStreak(previewModel, id, previewCentre, gunLength)
		end
	end
	previewNote.Text = skinStatus(id)
	getButton.Visible = item ~= nil and not table.find(ownedPasses(), id)
	-- M44: a crate skin that is not earned crafts here: "Craft 60", or "Need 60 Dust" (inert).
	local tier = item and not item.source and Shared.rarity(item.rarity)
	local afford = tier and (player:GetAttribute("Dust") or 0) >= tier.craft
	getButton.Text = if not tier then "Get it" elseif afford then "Craft " .. tier.craft else "Need " .. tier.craft .. " Dust"
	getButton.TextTransparency = if tier and not afford then 0.4 else 0
	local price = Shared.rentPrice(id)
	for _, child in { rentLabel, rentGems, rentSparks } do
		child.Visible = price ~= nil and not table.find(ownedPasses(), id)
	end
	if price then
		rentLabel.Text = if rentLeft(id) > 0 then "Add 1 day" else "Rent 1 day"
		rentGems.Text = price.gems .. " Gems"
		rentSparks.Text = price.sparks .. " Sparks"
		rentSparks.TextTransparency = if (player:GetAttribute("Sparks") or 0) >= price.sparks then 0 else 0.6
	end
end
rentGems.Activated:Connect(function()
	askGems("Rent", previewId())
end)
rentSparks.Activated:Connect(function()
	local price = Shared.rentPrice(previewId())
	if price and (player:GetAttribute("Sparks") or 0) >= price.sparks then
		rentRemote:FireServer(previewId(), "Sparks")
	end
end)
inspectButton.Activated:Connect(function()
	inspect(previewId())
end)
getButton.Activated:Connect(function()
	local id = previewId()
	local item = Shared.crateItem(id)
	local tier = item and not item.source and Shared.rarity(item.rarity)
	if tier then -- M44: the Crates tab's Craft remote; Shop.craft checks Dust and ownership again
		if not table.find(ownedPasses(), id) and (player:GetAttribute("Dust") or 0) >= tier.craft then
			craftRemote:FireServer(id)
		end
	elseif item then
		showTab("Rewards") -- M31: earned items come from Rewards
	end
end)
RunService.RenderStepped:Connect(function()
	if previewModel and menu.Visible and pages.Wardrobe.Visible then
		previewModel:PivotTo(CFrame.new(previewCentre) * CFrame.Angles(0, os.clock() * 0.8, 0) * CFrame.new(-previewCentre))
	end
end)

-- M44: what a Wardrobe strip sells, as (key, price text): a crate skin for its gems (M51), a pass
-- item for its pass's Robux; nil for earned items (`source`), Star Shard items and the free ones.
-- FlashPetals -> ("FlashPack", "R$99"); GunEmber -> ("GunEmber", "600 Gems"); GunAurora -> nil; OutlineRose -> nil.
local function wardrobeOffer(item: { [string]: any }): (string?, string?)
	local gemsPrice = Shared.gemPrice("Skin", item.id)
	if gemsPrice then -- only Gun crate skins have one
		return item.id, gemsPrice .. " Gems"
	elseif item.pass and not item.rarity then
		return item.pass, "R$" .. passByKey[item.pass].price
	end
	return nil, nil
end
local swatches: { [string]: { [string]: TextButton } } = {}
local slotNotes: { [string]: TextButton } = {}
for row, slot in Shared.Slots do
	local section = Instance.new("Frame")
	section.Name = slot
	section.BackgroundTransparency = 1
	section.Size = UDim2.new(1, -10, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.LayoutOrder = row
	section.ZIndex = 31
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = section
	section.Parent = wardrobeList
	local heading = menuItem(section, slot .. "Title", slot, UDim2.new(), UDim2.new(1, 0, 0, 20), 17, true)
	heading.LayoutOrder = 1
	heading.TextColor3 = GOLD
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, 0, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = 2
	grid.ZIndex = 31
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0, 84, 0, 64) -- M44: 44 swatch + the 20 tall strip
	gridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid
	grid.Parent = section
	swatches[slot] = {}
	for index, item in Shared.Cosmetics[slot] do
		local short = item.name or (string.gsub(item.id, "^" .. slot, ""))
		local swatch = menuItem(grid, item.id, short, UDim2.new(), UDim2.new(), 14)
		swatch.LayoutOrder = index
		swatch.TextWrapped = true
		local color = item.color or (item.colors and item.colors[1]) or item.body or (item.trail and item.trail[1])
		if color then
			swatch.BackgroundColor3 = color
			swatch.TextColor3 = if color.R + color.G + color.B > 1.3 then INK else PAPER
		end
		local icon = (slot == "Gun" or slot == "Shot") and skinIcon(swatch, item.id, slot)
		if icon then -- M48: the skin's picture, its name over the bottom edge, both above M44's 20 tall Buy strip
			icon.ScaleType = Enum.ScaleType.Crop
			icon.Size = UDim2.new(1, 0, 1, -20)
			swatch.BackgroundColor3, swatch.Text = CARD, ""
			local label = menuItem(swatch, "Name", short, UDim2.new(0, 4, 1, -36), UDim2.new(1, -8, 0, 14), 12, true)
			label.TextStrokeTransparency = 0.2
			label.Interactable = false -- clicks reach the swatch
			label.ZIndex = swatch.ZIndex + 1
		end
		local tier = Shared.rarity(item.rarity)
		if tier then
			swatch:SetAttribute("RimColor", tier.color)
			swatch:FindFirstChildOfClass("UIStroke").Color = tier.color
		end
		local previews = slot == "Gun" or (slot == "Shot" and item.id ~= "Default") -- M31: Shot too
		if previews then
			swatch.MouseEnter:Connect(function()
				hoverPreview = item.id
				refreshPreview()
			end)
			swatch.MouseLeave:Connect(function()
				if hoverPreview == item.id then
					hoverPreview = nil
					refreshPreview()
				end
			end)
		end
		swatch.Activated:Connect(function()
			if previews then
				pickedPreview = item.id
				refreshPreview()
			end
			if wearable(slot, item.id) then
				equipRemote:FireServer(slot, item.id)
			elseif item.pass and not item.rarity then
				showTab("Shop")
			end
		end)
		swatches[slot][item.id] = swatch
		-- M44: the strip under the name: Worn, Equip, Buy (R$ promptPass, M51 gems askGems), or why it cannot be bought.
		swatch.TextYAlignment = Enum.TextYAlignment.Top
		Instance.new("UIPadding", swatch).PaddingTop = UDim.new(0, 4)
		local strip = menuItem(swatch, "Buy", "", UDim2.new(0, 0, 1, -20), UDim2.new(1, 0, 0, 20), 13)
		strip.ZIndex = 32
		strip.Activated:Connect(function()
			local key = wardrobeOffer(item)
			if wearable(slot, item.id) then
				equipRemote:FireServer(slot, item.id)
			elseif key and C.Passes[key] then
				promptPass(key)
			elseif key then
				askGems("Skin", key) -- M51
			end
		end)
	end
	slotNotes[slot] = menuItem(section, slot .. "Note", "", UDim2.new(), UDim2.new(1, 0, 0, 16), 14, true)
	slotNotes[slot].LayoutOrder = 3
end

local function refreshWardrobe()
	refreshPreview()
	for _, slot in Shared.Slots do
		local equipped = player:GetAttribute("Eq" .. slot)
		local locks = {}
		for _, item in Shared.Cosmetics[slot] do
			local swatch = swatches[slot][item.id]
			local open = wearable(slot, item.id)
			local stroke = swatch:FindFirstChildOfClass("UIStroke") :: UIStroke
			swatch.TextTransparency = if open then 0 else 0.6
			swatch.BackgroundTransparency = if open then 0.15 else 0.6
			local icon, label = swatch:FindFirstChild("Icon") :: ImageLabel?, swatch:FindFirstChild("Name") :: TextButton?
			if icon and label then -- M48
				icon.ImageTransparency = if open then 0 else 0.55
				label.TextTransparency = swatch.TextTransparency
			end
			stroke.Thickness = if item.id == equipped then 3 else 2
			stroke.Transparency = if item.id == equipped then 0 else 0.7
			swatch:SetAttribute("RimT", stroke.Transparency)
			local strip = swatch:FindFirstChild("Buy") :: TextButton
			local _, price = wardrobeOffer(item)
			local live = open and item.id ~= equipped or (not open and price ~= nil)
			strip.Text = if open then (if item.id == equipped then "Worn" else "Equip")
				elseif price then price
				elseif item.source == "spark" then "Crate only"
				elseif item.source == "hof" then "Hall of Fame"
				elseif item.source then "Rewards"
				else item.shards .. " Shards"
			strip.Active, strip.AutoButtonColor = live, live
			strip.BackgroundColor3 = if price and not open then GOLD else INK
			strip.TextColor3 = if price and not open then INK else PAPER
			strip.BackgroundTransparency = if live then 0 else 0.5
			strip.TextTransparency = if live then 0 else 0.35
			if not open then
				local lock = if item.source == "hof" then "Hall of Fame" elseif item.source then "earned (Rewards tab)" elseif item.rarity then "crate skins (Crates tab)" elseif item.pass then passByKey[item.pass].name .. " pass" else item.shards .. " Star Shards"
				if not table.find(locks, lock) then
					table.insert(locks, lock)
				end
			end
		end
		slotNotes[slot].Text = if #locks > 0 then "Locked: " .. table.concat(locks, ", ") else ""
	end
end

-- M31 Rewards: the wheel (left), the Spark Crate and the login track (right). The page is
-- 588 x 344. The wheel's wedges are thin bars every 3 degrees (no image assets); its
-- children turn with it (GuiObject.Rotation is inherited).
local AdService = game:GetService("AdService")
local SocialService = game:GetService("SocialService")
local spinRemote = remotes:WaitForChild("SpinWheel") :: RemoteEvent
local sparkCrateRemote = remotes:WaitForChild("OpenSparkCrate") :: RemoteEvent
local watchAdRemote = remotes:WaitForChild("WatchAd") :: RemoteEvent
local WHEEL = 196
local WEDGE = { Color3.fromHex("2A2F38"), Color3.fromHex("3A404B") }
local wheel = Instance.new("Frame")
wheel.Name = "Wheel"
wheel.Position = UDim2.new(0, (280 - WHEEL) / 2, 0, 4)
wheel.Size = UDim2.new(0, WHEEL, 0, WHEEL)
wheel.BackgroundColor3 = WEDGE[1]
wheel.BorderSizePixel = 0
wheel.ZIndex = 31
Instance.new("UICorner", wheel).CornerRadius = UDim.new(1, 0)
local wheelRim = Instance.new("UIStroke")
wheelRim.Color = GOLD
wheelRim.Thickness = 3
wheelRim.Parent = wheel
wheel.Parent = pages.Rewards
local function turned(parent: Instance, name: string, angle: number): Frame -- a full-size layer turned about the centre
	local layer = Instance.new("Frame")
	layer.Name = name
	layer.Size = UDim2.new(1, 0, 1, 0)
	layer.BackgroundTransparency = 1
	layer.Rotation = angle
	layer.ZIndex = 31
	layer.Parent = parent
	return layer
end
for n, segment in Shared.Wheel do
	local layer = turned(wheel, "Segment" .. n, (n - 1) * 45)
	local colour = if segment.kind == "jackpot" then Color3.fromHex("C1121F") elseif segment.kind == "crate" or segment.kind == "shot" then Color3.fromHex("1F5C4A") else WEDGE[n % 2 + 1]
	for degrees = 1.5, 45, 3 do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.new(0.5, 0, 0.5, 0)
		bar.Size = UDim2.new(0, 7, 1, -4)
		bar.Rotation = degrees
		bar.BackgroundColor3 = colour
		bar.BorderSizePixel = 0
		bar.ZIndex = 31
		local half = Instance.new("UIGradient") -- only the half from the centre to the rim shows
		half.Rotation = 90
		half.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) })
		half.Parent = bar
		bar.Parent = layer
	end
	local mid = turned(layer, "Mid", 22.5)
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0.2, 0)
	label.Size = UDim2.new(0, 58, 0, 30)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.TextWrapped = true
	label.TextColor3 = if segment.kind == "jackpot" then Color3.fromHex("FFE9A8") else PAPER
	label.Text = string.gsub(segment.label, " ", "\n")
	label.ZIndex = 32
	label.Parent = mid
end
local hub = Instance.new("Frame")
hub.Name = "Hub"
hub.AnchorPoint = Vector2.new(0.5, 0.5)
hub.Position = UDim2.new(0.5, 0, 0.5, 0)
hub.Size = UDim2.new(0, 26, 0, 26)
hub.BackgroundColor3 = GOLD
hub.ZIndex = 33
Instance.new("UICorner", hub).CornerRadius = UDim.new(1, 0)
hub.Parent = wheel
-- M37: the lobby's Spin Wheel shows a copy of this wheel on LobbyDecor's WheelScreen, and the
-- LobbySpin models (the fountain disc, the armory guns) turn here, the same on every screen.
local lobbyWheel: Frame? = nil
local spinNow: (() -> ())? = nil -- set below, with the Spin button
task.spawn(function()
	local decor = workspace:WaitForChild("LobbyDecor", 30)
	local screen = decor and decor:FindFirstChild("WheelScreen", true)
	if not screen then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "LobbyWheel"
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(WHEEL + 8, WHEEL + 8)
	gui.LightInfluence = 0
	local copy = wheel:Clone()
	copy.AnchorPoint = Vector2.new(0.5, 0.5)
	copy.Position = UDim2.new(0.5, 0, 0.5, 0)
	copy.Parent = gui
	gui.Parent = screen
	lobbyWheel = copy
	-- The lobby wheel opens the Rewards tab and spins at once when a spin is left (F, gamepad X, or a tap).
	local base = screen.Parent:FindFirstChild("WheelBase")
	if base then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SpinPrompt"
		prompt.ActionText = "Spin"
		prompt.ObjectText = "Daily Spin"
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = base
		prompt.Triggered:Connect(function()
			openMenu()
			showTab("Rewards")
			if spinNow then
				spinNow()
			end
		end)
	end
end)
-- Owner, 2 Dec 2026 ("let players buy skins in lobby and from showcase in lobby"): each Mythic
-- Armory gun opens the Wardrobe with that gun in the preview (its Rent and Craft buttons), and the
-- armory sign opens the Wardrobe to browse and buy any skin. The buying itself is the Wardrobe's.
local function lobbyPrompt(parent: Instance, action: string, object: string, key: Enum.KeyCode, pad: Enum.KeyCode, skin: string?)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShopPrompt"
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = pad
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	prompt.Triggered:Connect(function()
		openMenu()
		showTab("Wardrobe")
		pickedPreview = skin or pickedPreview
		wardrobeList.CanvasPosition = Vector2.zero -- the preview is at the top
		refreshWardrobe()
	end)
	return prompt
end
task.spawn(function()
	local decor = workspace:WaitForChild("LobbyDecor", 30)
	local armory = decor and decor:FindFirstChild("MythicArmory")
	if not armory then
		return
	end
	for _, gun in armory:GetChildren() do
		local id = string.match(gun.Name, "^ArmoryGun_(.+)$")
		local handle = id and gun:FindFirstChildWhichIsA("BasePart", true)
		if handle then
			local item = Shared.crateItem(id)
			lobbyPrompt(handle, "Rent or craft", item and item.name or id, Enum.KeyCode.F, Enum.KeyCode.ButtonX, id)
		end
	end
	local sign = armory:FindFirstChild("ArmorySign")
	if sign then
		lobbyPrompt(sign, "Browse skins", "Wardrobe", Enum.KeyCode.G, Enum.KeyCode.DPadUp).UIOffset = Vector2.new(0, 90) -- under the sign's text
	end
end)
RunService.RenderStepped:Connect(function()
	local t = workspace:GetServerTimeNow()
	for _, model in CollectionService:GetTagged("LobbySpin") do
		local centre, offset, rate = model:GetAttribute("SpinCentre"), model:GetAttribute("SpinOffset"), model:GetAttribute("SpinRate")
		if model:IsA("PVInstance") and typeof(centre) == "CFrame" and typeof(offset) == "CFrame" and type(rate) == "number" then
			model:PivotTo(centre * CFrame.Angles(0, (rate * t) % (2 * math.pi), 0) * offset)
		end
	end
	if lobbyWheel then
		lobbyWheel.Rotation = -(20 * t) % 360
	end
end)
local pointer = Instance.new("TextLabel")
pointer.Name = "Pointer"
pointer.AnchorPoint = Vector2.new(0.5, 0)
pointer.Position = UDim2.new(0, 140, 0, -10)
pointer.Size = UDim2.new(0, 28, 0, 24)
pointer.BackgroundTransparency = 1
pointer.Font = Enum.Font.GothamBold
pointer.TextSize = 26
pointer.TextColor3 = GOLD
pointer.Text = "▼"
pointer.ZIndex = 34
pointer.Parent = pages.Rewards
local wheelResult = menuItem(pages.Rewards, "WheelResult", "", UDim2.new(0, 0, 0, 202), UDim2.new(0, 280, 0, 24), 17, true)
wheelResult.TextXAlignment = Enum.TextXAlignment.Center
local spinButton = menuItem(pages.Rewards, "SpinButton", "Free spin", UDim2.new(0, 30, 0, 230), UDim2.new(0, 220, 0, 40), 20)
local adButton = menuItem(pages.Rewards, "AdButton", "Watch an ad: +1 spin", UDim2.new(0, 30, 0, 276), UDim2.new(0, 220, 0, 30), 15)
local inviteButton = menuItem(pages.Rewards, "InviteButton", "Invite friends: +1 spin each", UDim2.new(0, 30, 0, 312), UDim2.new(0, 220, 0, 30), 15)

local spinning = false
local wheelTicks = 0
local function spinTo(prize: { [string]: any })
	local index = tonumber(prize.index) or 1
	spinning = true
	wheelResult.Text = ""
	local start = wheel.Rotation % 360
	wheel.Rotation = start
	local stop = (360 - ((index - 1) * 45 + 22.5)) % 360 + (math.random() - 0.5) * 30 -- anywhere inside the segment
	local target = start + 360 * 5 + (stop - start) % 360
	local lastTick = math.floor(start / 45)
	local ticking = RunService.RenderStepped:Connect(function()
		local now = math.floor(wheel.Rotation / 45)
		if now ~= lastTick then
			lastTick = now
			sfxTick.TimePosition = 0
			sfxTick:Play()
		end
	end)
	wheelTicks += 1
	local mine = wheelTicks
	local tween = TweenService:Create(wheel, TweenInfo.new(4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = target })
	tween.Completed:Once(function()
		ticking:Disconnect()
		if mine ~= wheelTicks then
			return
		end
		spinning = false
		local item = if prize.id then Shared.crateItem(prize.id) else nil
		local tier = item and Shared.rarity(item.rarity)
		wheelResult.Text = tostring(prize.text)
		wheelResult.TextColor3 = if tier then tier.color else GOLD
		sfxShard.TimePosition = 0
		sfxShard:Play()
		if prize.id and Shared.Wheel[index].kind == "crate" then -- the free Spark Crate opens on the reel
			task.wait(0.8)
			playReel(prize.id, prize.duplicate == true, tonumber(prize.dust) or 0, "Spark")
		end
	end)
	tween:Play()
end
spinNow = function()
	if not spinning and (player:GetAttribute("FreeSpin") == true or (player:GetAttribute("Spins") or 0) > 0) then
		spinRemote:FireServer()
	end
end
spinButton.Activated:Connect(spinNow)
adButton.Activated:Connect(function()
	watchAdRemote:FireServer() -- the server checks the cap, the region and the product id
end)
inviteButton.Activated:Connect(function()
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and can then
		local options = Instance.new("ExperienceInviteOptions")
		options.PromptMessage = "Play Dusk & Dawn with me! We both get a spin."
		pcall(SocialService.PromptGameInvite, SocialService, player, options)
	else
		showToast("Invites are not available here", C.ToastSeconds)
	end
end)

-- The Spark card: balance, Open, the tier odds and how Sparks are earned today.
local sparkCard = card(pages.Rewards, "SparkCard", UDim2.new(0, 292, 0, 0), UDim2.new(0, 296, 0, 166))
menuItem(sparkCard, "SparkTitle", "Spark Crate", UDim2.new(0, 14, 0, 8), UDim2.new(0, 140, 0, 26), 20, true).TextColor3 = GOLD
local sparksLabel = menuItem(sparkCard, "SparksLabel", "Sparks: 0", UDim2.new(1, -150, 0, 8), UDim2.new(0, 136, 0, 26), 18, true)
sparksLabel.TextXAlignment = Enum.TextXAlignment.Right
local openSpark = menuItem(sparkCard, "OpenSparkCrate", "Open Spark Crate (" .. C.SparkCrateCost .. ")", UDim2.new(0, 14, 0, 40), UDim2.new(1, -28, 0, 40), 18)
openSpark.Activated:Connect(function()
	if (player:GetAttribute("Sparks") or 0) >= C.SparkCrateCost then
		sparkCrateRemote:FireServer()
	end
end)
for index, tier in Shared.Rarities do
	local odds = menuItem(sparkCard, "SparkOdds" .. tier.key, string.format("%s %g%%", tier.key, tier.weight), UDim2.new(0, ({ 14, 78, 142, 232 })[index], 0, 86), UDim2.new(0, 88, 0, 18), 13, true)
	odds.TextColor3 = tier.color
end
local earnNote = menuItem(sparkCard, "EarnNote", "", UDim2.new(0, 14, 0, 108), UDim2.new(1, -28, 0, 52), 13, true)
earnNote.TextWrapped = true
earnNote.TextYAlignment = Enum.TextYAlignment.Top

-- The login track: 21 days in rows of 7; 7, 14 and 21 give a skin, a Shot effect and Dawnbreaker.
local loginCard = card(pages.Rewards, "LoginCard", UDim2.new(0, 292, 0, 174), UDim2.new(0, 296, 0, 170))
local loginTitle = menuItem(loginCard, "LoginTitle", "Day 1 of " .. C.StreakDays, UDim2.new(0, 14, 0, 8), UDim2.new(1, -28, 0, 24), 18, true)
loginTitle.TextColor3 = GOLD
local MILESTONE = { [7] = "Skin", [14] = "Shot", [21] = "Excl." }
local dayCells: { TextLabel } = {}
for day = 1, C.StreakDays do
	local cell = Instance.new("TextLabel")
	cell.Name = "Day" .. day
	cell.Position = UDim2.new(0, 12 + (day - 1) % 7 * 40, 0, 38 + (day - 1) // 7 * 42)
	cell.Size = UDim2.new(0, 36, 0, 36)
	cell.BackgroundColor3 = INK
	cell.BorderSizePixel = 0
	cell.Font = Enum.Font.GothamBold
	cell.TextSize = if MILESTONE[day] then 11 else 14
	cell.Text = MILESTONE[day] or tostring(day)
	cell.ZIndex = 32
	Instance.new("UICorner", cell).CornerRadius = UDim.new(0, 8)
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = cell
	cell.Parent = loginCard
	dayCells[day] = cell
end

local adReady = false
local function refreshRewards()
	local free = player:GetAttribute("FreeSpin") == true
	local spins = player:GetAttribute("Spins") or 0
	spinButton.Text = if free then "Free spin" elseif spins > 0 then "Spin (" .. spins .. ")" else "No spins"
	if free or spins > 0 then
		goldButton(spinButton)
	else
		spinButton.BackgroundColor3 = INK
		spinButton.BackgroundTransparency = 0.6
		spinButton.TextColor3 = PAPER
	end
	adButton.Visible = adReady and player:GetAttribute("CratesAllowed") == true and (player:GetAttribute("AdSpinsLeft") or 0) > 0
	local sparks = player:GetAttribute("Sparks") or 0
	sparksLabel.Text = "Sparks: " .. sparks
	local afford = sparks >= C.SparkCrateCost
	if afford then
		goldButton(openSpark)
	else
		openSpark.BackgroundColor3 = INK
		openSpark.BackgroundTransparency = 0.6
		openSpark.TextColor3 = PAPER
	end
	earnNote.Text = string.format("Earn Sparks: login +%d a day, level +%d, Star Shard +%d. From levels and shards today: %d left.",
		C.DailySparks, C.LevelSparks, C.ShardSparks, player:GetAttribute("PlaySparksLeft") or C.PlaySparksCap)
	local streak = player:GetAttribute("Streak") or 0
	loginTitle.Text = string.format("Day %d of %d", math.max(streak, 1), C.StreakDays)
	for day, cell in dayCells do
		local done = day <= streak
		cell.BackgroundColor3 = if done then GOLD else INK
		cell.TextColor3 = if done then INK elseif MILESTONE[day] then GOLD else PAPER
		local rim = cell:FindFirstChildOfClass("UIStroke") :: UIStroke
		rim.Color = if day == streak then PAPER else GOLD
		rim.Thickness = if day == streak then 3 else 1
		rim.Transparency = if day == streak then 0 else 0.7
	end
end
-- Rewarded ads: asked when the tab opens (Roblox serves them only to some players and places).
tabs.Rewards.Activated:Connect(function()
	task.spawn(function()
		local ok, result = pcall(AdService.GetAdAvailabilityNowAsync, AdService, Enum.AdFormat.RewardedVideo)
		adReady = ok and result.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
		refreshRewards()
	end)
end)

-- M30: every menu button lights its rim gold under the mouse.
local hovered: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function hoverRim(button: Instance)
	if hovered[button] or not button:IsA("TextButton") or not button.Active then
		return
	end
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if not stroke then
		return
	end
	hovered[button] = true
	button.MouseEnter:Connect(function()
		stroke.Color = GOLD
		stroke.Transparency = 0
	end)
	button.MouseLeave:Connect(function()
		stroke.Color = button:GetAttribute("RimColor") or PAPER
		stroke.Transparency = button:GetAttribute("RimT") or 0.7
	end)
end
for _, child in menu:GetDescendants() do
	hoverRim(child)
end
menu.DescendantAdded:Connect(function(child)
	task.defer(hoverRim, child)
end)

-- Skip (design/monetization.md 2.1): only in the Menu, only after SkipShowAfter seconds in
-- the level, never once the run is finished and never while this player holds the lantern.
local function refreshSkip()
	local start = ReplicatedStorage:GetAttribute("LevelStart")
	local show = typeof(start) == "number"
		and workspace:GetServerTimeNow() - start >= C.SkipShowAfter
		and finishedMs == nil
		and player:GetAttribute("HoldingLantern") ~= true
		and ReplicatedStorage:GetAttribute("Phase") ~= "Lobby" -- M29
		and ReplicatedStorage:GetAttribute("PvpRace") == nil -- M43: no Skip in a race
		and ReplicatedStorage:GetAttribute("Level") ~= C.TutorialLevel -- M50: the tutorial has its own free Skip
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
		refreshCrates()
		refreshWardrobe()
		refreshRewards()
	end
end
menu:GetPropertyChangedSignal("Visible"):Connect(refreshMenu)
for _, name in { "Passes", "Shards", "EqFlash", "EqOutline", "EqTrail", "EqLantern", "EqGun", "GunSkins", "Dust", "CratesAllowed", "CheckpointOrder", "HoldingLantern", "EqShot", "Sparks", "Spins", "FreeSpin", "Streak", "PlaySparksLeft", "AdSpinsLeft", "VipUntil", "Gems", "GemPacks" } do
	player:GetAttributeChangedSignal(name):Connect(refreshMenu)
end
for _, name in { "Level", "Phase" } do -- the Shop opens by Level and Phase
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refreshMenu)
end
player.AttributeChanged:Connect(function(name) -- M35: Rent<id>
	if string.sub(name, 1, 4) == "Rent" then
		refreshMenu()
	end
end)

-- M34: a VIP's name in chat gets a gold [VIP] in front.
TextChatService.OnIncomingMessage = function(message: TextChatMessage)
	local sender = message.TextSource and Players:GetPlayerByUserId(message.TextSource.UserId)
	if sender and (sender:GetAttribute("VipUntil") or 0) > workspace:GetServerTimeNow() then
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = '<font color="#F2B53A">[VIP] ' .. message.PrefixText .. "</font>"
		return properties
	end
	return nil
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

-- M31: "+30 Sparks" under the toast, gold, for 2.5 s (the toast itself stays free).
local sparkPop = Instance.new("TextLabel")
sparkPop.Name = "SparkPop"
sparkPop.AnchorPoint = Vector2.new(0.5, 0)
sparkPop.Position = UDim2.new(0.5, 0, 0, 120)
sparkPop.Size = UDim2.new(0, 200, 0, 28)
sparkPop.BackgroundTransparency = 1
sparkPop.Font = Enum.Font.GothamBold
sparkPop.TextSize = 22
sparkPop.TextColor3 = GOLD
sparkPop.TextStrokeTransparency = 0.4
sparkPop.Visible = false
sparkPop.Parent = hud
local sparkPops = 0
local function showSparks(amount: number)
	sparkPops += 1
	local mine = sparkPops
	sparkPop.Text = "+" .. amount .. " Sparks"
	sparkPop.Visible = true
	task.delay(2.5, function()
		if mine == sparkPops then
			sparkPop.Visible = false
		end
	end)
end

-- M43: PvP (design/pvp/pvp-mockup.html, race bar A). The queue banner in the lobby; in a race
-- the twin bars under the timer, the wait panel, 3, 2, 1, GO! (GO for 1 s) and the result.
local showQueue: (data: any) -> ()
local showResult: (data: any) -> ()
do
	local queue = hud:WaitForChild("PvpQueue") :: Frame
	local queueText = queue:WaitForChild("Text") :: TextLabel
	local cancelButton = queue:WaitForChild("CancelButton") :: TextButton
	local bar = hud:WaitForChild("PvpBar") :: Frame
	local centre: any = hud:WaitForChild("PvpCenter")
	local count = hud:WaitForChild("PvpCount") :: TextLabel
	local times = pvpResult:WaitForChild("Times") :: Frame
	local cancelRemote = remotes:WaitForChild("PvpCancel") :: RemoteEvent
	local SMALL = '\n<font size="14" transparency="0.3">%s</font>'
	local function row(name: string)
		local line = bar:WaitForChild(name)
		return { who = line:WaitForChild("Who") :: TextLabel, fill = line:WaitForChild("Track"):WaitForChild("Fill") :: Frame, percent = line:WaitForChild("Percent") :: TextLabel }
	end
	local you, rival = row("You"), row("Rival")
	local function setRow(r: any, name: string, progress: any)
		local p = math.clamp(tonumber(progress) or 0, 0, 1)
		r.who.Text = name
		r.fill.Size = UDim2.new(p, 0, 1, 0)
		r.percent.Text = math.floor(p * 100 + 0.5) .. "%"
	end

	local state, since, rating, found = "Off", 0, C.PvpStartRating, ""
	local function cancel()
		if state == "Searching" then
			cancelRemote:FireServer()
		end
	end
	cancelButton.Activated:Connect(cancel)
	showQueue = function(data: any)
		state = tostring(data.state)
		queue.Visible = state ~= "Off"
		if state == "Searching" then
			since = os.clock()
			rating = tonumber(data.rating) or rating
			ContextActionService:BindAction("PvpCancel", function(_, input)
				if input == Enum.UserInputState.Begin then
					cancel()
				end
			end, false, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
		else
			ContextActionService:UnbindAction("PvpCancel")
		end
		found = if state == "Found"
			then string.format('Rival found: <font color="#5CE1E6">%s</font> (%d)', tostring(data.rival), tonumber(data.rivalRating) or C.PvpStartRating) .. string.format(SMALL, "Sending you to the race...")
			else ""
		cancelButton.Text = if state == "Found" then "Ready" else "Cancel  C"
		cancelButton.BackgroundColor3 = if state == "Found" then GOLD else INK
		cancelButton.TextColor3 = if state == "Found" then INK else PAPER
	end

	local lastCount = ""
	RunService.RenderStepped:Connect(function()
		if state == "Searching" then
			local s = math.floor(os.clock() - since)
			queueText.Text = string.format("Finding a rival... %d:%02d", s // 60, s % 60) .. string.format(SMALL, "Your rating " .. rating .. " \u{B7} any level 2 to 7")
		elseif state == "Found" then
			queueText.Text = found
		end
		local racing = ReplicatedStorage:GetAttribute("PvpRace") ~= nil
		bar.Visible = racing
		toast.Position = UDim2.new(0.5, 0, 0, if racing then 140 else 72) -- below the bars
		local raceState = ReplicatedStorage:GetAttribute("PvpState")
		local startAt = ReplicatedStorage:GetAttribute("PvpStartAt")
		local left = if racing and raceState ~= "Waiting" and typeof(startAt) == "number" then startAt - workspace:GetServerTimeNow() else math.huge
		local name = tostring(ReplicatedStorage:GetAttribute("PvpRival") or "Rival")
		centre.Visible = racing and (raceState == "Waiting" or (raceState == "Countdown" and left > 3))
		local shown = if left > 0 and left <= 3 then tostring(math.ceil(left)) elseif left <= 0 and left > -1 then "GO!" else ""
		count.Visible = shown ~= ""
		if shown ~= lastCount then
			lastCount = shown
			count.Text = shown
			count.TextColor3 = if shown == "GO!" then GOLD else PAPER
			if shown ~= "" then
				sfxTick.TimePosition = 0
				sfxTick:Play()
			end
		end
		if not racing then
			return
		end
		setRow(you, "You", player:GetAttribute("PvpProgress"))
		setRow(rival, name, ReplicatedStorage:GetAttribute("PvpRivalProgress"))
		if centre.Visible then
			local n = ReplicatedStorage:GetAttribute("Level") or 2
			local title = levelButtons[n] and string.gsub(levelButtons[n].Text, "^%d+%s+", "")
			centre.Eyebrow.Text = if ReplicatedStorage:GetAttribute("PvpRated") then "PVP RACE \u{B7} RATED" else "PVP RACE \u{B7} FRIENDLY"
			centre.Vs.Text = string.format('<font color="#F2B53A">You</font> vs <font color="#5CE1E6">%s</font>', name)
			centre.Level.Text = "Level " .. n .. (if title then " \u{B7} " .. title else "")
			centre.Status.Text = if raceState == "Waiting" then "Waiting for " .. name .. "..." else name .. " is here. Get ready!"
		end
	end)

	showResult = function(data: any)
		local outcome = tostring(data.outcome)
		local name = tostring(ReplicatedStorage:GetAttribute("PvpRival") or "Rival")
		pvpResult.Title.Text = tostring(data.text)
		pvpResult.Title.TextColor3 = if outcome == "Won" then GOLD else PAPER
		times.Visible = data.reason == "Finished" or data.reason == "TimeUp"
		local function cell(label: string, ms: any, colour: string, none: string): string
			return string.format('<font size="14" transparency="0.35">%s</font>\n<font color="%s">%s</font>', label, colour, if tonumber(ms) then Shared.formatTime(ms) else none)
		end
		times.You.Text = cell("You", data.ms, "#F2B53A", "did not finish")
		times.Rival.Text = cell(name, data.rivalMs, "#5CE1E6", if outcome == "Won" then "still racing" else "did not finish")
		local change = tonumber(data.change) or 0
		local colour = if change > 0 then "#7BD88F" elseif change < 0 then "#FF7A6B" else "#9AA0AA"
		local signed = if change > 0 then "+" .. change elseif change < 0 then tostring(change) else "\u{B1}0"
		pvpResult.Rating.Text = if data.rated == true
			then string.format('Rating %d <font color="%s">(%s)</font>', tonumber(data.rating) or 0, colour, signed)
			else "Friendly race"
		pvpResult.Visible = true
	end
	pvpResult.LobbyButton.Activated:Connect(function()
		pvpResult.Visible = false
		requestLobby:FireServer()
	end)
	pvpResult.StayButton.Activated:Connect(function()
		pvpResult.Visible = false
	end)
	ReplicatedStorage:GetAttributeChangedSignal("PvpRace"):Connect(function()
		pvpResult.Visible = false -- a new race, or back in the lobby
		if ReplicatedStorage:GetAttribute("PvpRace") ~= nil then
			showQueue({ state = "Off" }) -- in Studio the race runs in the lobby server
		end
	end)
end

----------------------------------------------------------------------------------------
-- M50: the tutorial. Its signs and the Controls card name the keys of the player's device;
-- a free Skip button replaces the timer there; the Menu has a Tutorial card and a Controls button.
----------------------------------------------------------------------------------------

local tutorialRemote = remotes:WaitForChild("Tutorial") :: RemoteEvent
local function inTutorial(): boolean
	return ReplicatedStorage:GetAttribute("Level") == C.TutorialLevel and ReplicatedStorage:GetAttribute("Phase") ~= "Lobby"
end
-- "Keyboard", "Touch" or "Gamepad". Studio only: the attribute TestInput stands in (M50Check).
local function deviceKind(): string
	local test = RunService:IsStudio() and player:GetAttribute("TestInput")
	if test == "Keyboard" or test == "Touch" or test == "Gamepad" then
		return test
	end
	return Shared.inputKind(UserInputService:GetLastInputType(), UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

-- Signs: parts tagged TutorialSign with a Station attribute (BuildTutorial); a tag, so a sign
-- that streams in later is written too.
local function writeSign(sign: Instance)
	local label = sign:FindFirstChildWhichIsA("TextLabel", true)
	local k = sign:GetAttribute("Station")
	if label and typeof(k) == "number" then
		label.Text = Shared.tutorialSign(k, deviceKind(), ReplicatedStorage:GetAttribute("Mode") or "Solo")
	end
end
CollectionService:GetInstanceAddedSignal("TutorialSign"):Connect(writeSign)

-- The Controls card: 620 x 340, two columns of Shared.controlRows, shrunk like the Menu (M44).
local card = Instance.new("Frame")
card.Name = "ControlsCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(620, 340)
card.BackgroundColor3 = INK
card.BackgroundTransparency = 0.05
card.ZIndex = 40
card.Visible = false
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 18)
local cardStroke = Instance.new("UIStroke", card)
cardStroke.Color = GOLD
cardStroke.Thickness = 2
local cardScale = Instance.new("UIScale", card)
local cardTitle = Instance.new("TextLabel")
cardTitle.Name = "Title"
cardTitle.BackgroundTransparency = 1
cardTitle.Position = UDim2.fromOffset(24, 12)
cardTitle.Size = UDim2.new(1, -48, 0, 34)
cardTitle.Font = Enum.Font.FredokaOne
cardTitle.TextSize = 26
cardTitle.TextColor3 = GOLD
cardTitle.TextXAlignment = Enum.TextXAlignment.Left
cardTitle.ZIndex = 41
cardTitle.Parent = card
local gotIt = menuItem(card, "GotIt", "Got it", UDim2.new(0.5, -80, 1, -56), UDim2.fromOffset(160, 44), 20) -- a Close clone: Modal frees the mouse
gotIt.ZIndex = 41
card.Parent = hud
controlsCard = card
local function cardText(name: string, text: string, x: number, y: number, width: number, colour: Color3): TextLabel
	local label = card:FindFirstChild(name) :: TextLabel? or Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(width, 30)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = colour
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.ZIndex = 41
	if not label:FindFirstChildOfClass("UITextSizeConstraint") then
		Instance.new("UITextSizeConstraint", label).MaxTextSize = 20
	end
	label.Parent = card
	return label
end
local CARD_TITLE = { Keyboard = "Controls: computer", Touch = "Controls: phone or tablet", Gamepad = "Controls: controller" }
local function cardFit(): number
	local size = if RunService:IsStudio() and typeof(player:GetAttribute("TestViewport")) == "Vector2" then player:GetAttribute("TestViewport") else hud.AbsoluteSize
	return math.min(1, (size.X - 24) / 620, (size.Y - 24) / 340)
end
local function refreshCard()
	local kind = deviceKind()
	cardTitle.Text = CARD_TITLE[kind]
	local rows = Shared.controlRows(kind)
	for i = 1, #Shared.ControlRows do
		local row = rows[i]
		local x, y = 24 + (i - 1) // 8 * 290, 50 + (i - 1) % 8 * 29 -- M57: 8 rows a column; the 8th ends at 281, above Got it (284)
		cardText("Action" .. i, if row then row[1] else "", x, y, 136, PAPER).Visible = row ~= nil
		cardText("Key" .. i, if row then row[2] else "", x + 140, y, 140, GOLD).Visible = row ~= nil
	end
	cardScale.Scale = cardFit()
end
local function showControls()
	menu.Visible = false -- the card never covers the Menu's Close (M44)
	refreshCard()
	card.Visible = true
end
gotIt.Activated:Connect(function()
	card.Visible = false
end)
menu:GetPropertyChangedSignal("Visible"):Connect(function()
	if menu.Visible then
		card.Visible = false
	end
end)
for _, signal in { hud:GetPropertyChangedSignal("AbsoluteSize"), player:GetAttributeChangedSignal("TestViewport") } do
	signal:Connect(function()
		cardScale.Scale = cardFit()
	end)
end
-- M57 (owner, 3 Dec 2026: "the buttons should hide when we open menu"): on a phone the round
-- action buttons (Switch, View, Sprint: ContextActionGui) drew over the Menu and took its taps.
-- While the Menu or the Controls card is open they, the thumbstick and Jump are hidden. So is the
-- hotbar: its "Portal Gun" slot drew over the Menu's Controls button (a held gun stays held).
local function touchButtonsFollowMenu()
	local open = menu.Visible or card.Visible
	local actions = player.PlayerGui:FindFirstChild("ContextActionGui")
	if actions and actions:IsA("ScreenGui") then
		actions.Enabled = not open
	end
	GuiService.TouchControlsEnabled = not open
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not open)
end
menu:GetPropertyChangedSignal("Visible"):Connect(touchButtonsFollowMenu)
card:GetPropertyChangedSignal("Visible"):Connect(touchButtonsFollowMenu)

-- Skip: top centre where the timer is; every player present must press it (the server counts).
local skipTutorial = menuItem(hud, "SkipTutorial", "Skip tutorial", UDim2.new(0.5, -90, 0, 16), UDim2.fromOffset(180, 44), 20)
skipTutorial.Modal = false
skipTutorial.ZIndex = 5
skipTutorial.Activated:Connect(function()
	tutorialRemote:FireServer("Skip")
end)

-- The Menu: a Tutorial card in the free slot after Level 10 (M54; after Level 7 until then),
-- and Controls in the bottom row.
local tutorialCard = levelButtons[7]:Clone()
tutorialCard.Name = "TutorialCard"
tutorialCard.Text = "?    Tutorial"
tutorialCard.Position = UDim2.new(0, 0, 0, 230)
tutorialCard.Active = true -- refreshLevels greys only levelButtons
tutorialCard.AutoButtonColor = true
tutorialCard.TextTransparency = 0
tutorialCard.Parent = pages.Levels
tutorialCard.Activated:Connect(function()
	menu.Visible = false
	tutorialRemote:FireServer("Play")
end)
local controlsButton = menuItem(menu, "ControlsButton", "Controls", UDim2.new(0, 148, 1, -56), UDim2.fromOffset(140, 44), 20)
controlsButton.Modal = false
controlsButton.Activated:Connect(showControls)

local lastKind = ""
local function refreshTutorial()
	local kind = deviceKind()
	for _, sign in CollectionService:GetTagged("TutorialSign") do
		writeSign(sign)
	end
	if card.Visible and kind ~= lastKind then
		refreshCard()
	end
	lastKind = kind
	skipTutorial.Visible = inTutorial()
end
local wasTutorial = false
local function onLevel()
	refreshTutorial()
	if inTutorial() and not wasTutorial then
		task.delay(1, showControls) -- after the move's fade
	elseif not inTutorial() then
		card.Visible = false
	end
	wasTutorial = inTutorial()
end
onLevel()
for _, name in { "Level", "Phase" } do
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(onLevel)
end
ReplicatedStorage:GetAttributeChangedSignal("Mode"):Connect(refreshTutorial)
UserInputService.LastInputTypeChanged:Connect(function()
	if deviceKind() ~= lastKind then
		refreshTutorial()
	end
end)
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("TestInput"):Connect(refreshTutorial)
end

local function onNotify(kind: string, data: any)
	if kind == "PvpQueue" then
		showQueue(data)
	elseif kind == "PvpResult" then
		showResult(data)
	elseif kind == "RunFinished" then
		showFinish(tonumber(data.ms) or 0, data.ranked == true, data.skipped == true)
	elseif kind == "Hint" then
		local seconds = tonumber(data.seconds) or C.HintSeconds
		hintNow:Fire(seconds)
		-- M50: in the tutorial the hint repeats the station's sign, in this device's keys
		local text = if inTutorial()
			then Shared.tutorialSign(player:GetAttribute("CheckpointOrder") or 0, deviceKind(), ReplicatedStorage:GetAttribute("Mode") or "Solo")
			else tostring(data.text)
		showToast(text, seconds)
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
	elseif kind == "Crate" then -- M30: the reel for a crate just bought
		if not menu.Visible then
			openMenu()
		end
		showTab(if data.crate == "Spark" then "Rewards" else "Crates")
		playReel(tostring(data.id), data.duplicate == true, tonumber(data.dust) or 0, data.crate, tonumber(data.pulls), tonumber(data.new))
	elseif kind == "Sparks" then
		showSparks(tonumber(data.amount) or 0)
	elseif kind == "Wheel" then -- M31: the wheel turns to the server's segment
		if not menu.Visible then
			openMenu()
		end
		showTab("Rewards")
		spinTo(data)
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

-- Studio only, for testing: setting the attribute TestMenu to "Levels", "Shop", "Crates",
-- "Wardrobe" or "Rewards" opens the Menu on that tab, "Close" closes it (src/tools/M10Check.luau).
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
	-- M30b: TestPreview = a Gun id previews it as a click on a locked swatch would; TestInspect =
	-- a Gun id inspects it, "" presses Back (src/tools/M30Check.luau).
	player:GetAttributeChangedSignal("TestPreview"):Connect(function()
		pickedPreview = player:GetAttribute("TestPreview")
		refreshPreview()
	end)
	-- M51: TestAsk = "Skin GunEmber", "Crate 10", "Rent GunCrown" or "Vip" asks as that button would.
	player:GetAttributeChangedSignal("TestAsk"):Connect(function()
		local kind, arg = string.match(player:GetAttribute("TestAsk") or "", "^(%a+) ?(%w*)$")
		if kind then
			askGems(kind, tonumber(arg) or (if arg ~= "" then arg else nil))
		end
	end)
	player:GetAttributeChangedSignal("TestInspect"):Connect(function()
		local id = player:GetAttribute("TestInspect")
		if id == "" then
			stopInspect()
			openMenu()
			showTab(inspectFrom)
		elseif typeof(id) == "string" then
			inspect(id)
		end
	end)
end
