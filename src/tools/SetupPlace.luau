-- SetupPlace: NOT a game script. Paste the whole file into Studio's Command Bar (edit mode)
-- and press Enter. It creates the place objects the game scripts expect: remotes, skies,
-- lighting objects and fixed values, sounds and the HUD. It grows with each milestone
-- (M2: switching; M3: Reset button, Fade, two more remotes; M5: Toast; M8: AutoJumpEnabled
-- off; M9: Timer, Finish, SfxTick; M10: Menu, MenuButton, RequestLevel, SfxShard; M11:
-- Callout, RequestHint and Equip remotes, SfxCallout, HintButton, HintNow, the callout
-- buttons and banner, SkipButton and SkipNote. The Shop and Wardrobe rows are made by
-- HUDClient from Shared.Passes and Shared.Cosmetics).
-- Contract: PLAN.md 5.1, 5.2, 5.4; design/art-audio.md 3.1, 3.3, 9.1, 9.2.
-- Safe to run again: it reuses what is there and never clears a SoundId.
-- Not done here: the Day lighting preset (WorldClient applies it when the game starts)
-- and the scripts themselves.

-- M15 (PLAN.md Q14): check by eye that MaterialService.Use2022Materials is ticked in the
-- Properties window (it was, 19 Nov 2026): the Command Bar can neither read nor write it.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")

-- Find the child with this name, or make it.
local function ensure(parent, className, name)
	local found = parent:FindFirstChild(name)
	if found and found.ClassName ~= className then
		found.Parent = nil
		found = nil
	end
	if not found then
		found = Instance.new(className)
		found.Name = name
		found.Parent = parent
	end
	return found
end

-- Lighting already has objects of these classes in most templates: reuse and rename them.
local function ensureEffect(className, name)
	local found = Lighting:FindFirstChild(name) or Lighting:FindFirstChildOfClass(className)
	if not found then
		found = Instance.new(className)
		found.Parent = Lighting
	end
	found.Name = name
	return found
end

-- Remotes (PLAN.md 5.4)
local remotes = ensure(ReplicatedStorage, "Folder", "Remotes")
for _, name in { "RequestSwitch", "SwitchDenied", "RequestReset", "Notify", "ShootPortal" } do
	ensure(remotes, "RemoteEvent", name)
end

-- M20: texture image ids, uploaded by the owner (design/build-checklists.md: Window, Asset
-- Manager, Bulk Import of assets/textures/*.png, made by src/tools/make_textures.py). 0 = not
-- uploaded yet: that set's MaterialVariant is not made and the parts show plain Metal.
local TEXTURES = {
	DD_Cube = { ColorMap = 0, NormalMap = 0, RoughnessMap = 0, MetalnessMap = 0, StudsPerTile = 3 },
	DD_Lens = { ColorMap = 0, NormalMap = 0, RoughnessMap = 0, MetalnessMap = 0, StudsPerTile = 2 },
}
for name, set in TEXTURES do
	if set.ColorMap ~= 0 and set.NormalMap ~= 0 and set.RoughnessMap ~= 0 and set.MetalnessMap ~= 0 then
		local variant = ensure(game:GetService("MaterialService"), "MaterialVariant", name)
		variant.BaseMaterial = Enum.Material.Metal
		variant.StudsPerTile = set.StudsPerTile
		for _, map in { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" } do
			variant[map] = "rbxassetid://" .. set[map]
		end
	end
end

-- M16, rebuilt in M20: the Lens tool (PLAN.md 2.14), a lens gun made of parts here (no
-- imported model). GameServer clones it into Backpacks on Lens levels. The tool points along
-- the Handle's -Z; the grip is the Handle, the barrel lies forward and up from it.
do
	local lens = ensure(game:GetService("ServerStorage"), "Tool", "Lens")
	lens.ToolTip = "Portal Lens: click a lens wall"
	lens.CanBeDropped = false
	lens.Grip = CFrame.new(0, -0.5, 0)
	local BRASS = Color3.fromHex("E07A2E") -- SolaraEmber
	local handle = ensure(lens, "Part", "Handle")
	handle.Size = Vector3.new(0.45, 1.3, 0.6)
	handle.Color = Color3.fromHex("6C4AB6") -- LunaraViolet grip
	handle.Material = Enum.Material.Fabric
	handle.CFrame = CFrame.new()
	-- name, shape, size, offset from the Handle, colour, material, transparency
	local rows = {
		{ "Barrel", Enum.PartType.Cylinder, Vector3.new(2.4, 0.7, 0.7), CFrame.new(0, 0.85, -0.7) * CFrame.Angles(0, math.rad(90), 0), BRASS, Enum.Material.Metal, 0 },
		{ "RingBack", Enum.PartType.Cylinder, Vector3.new(0.2, 0.95, 0.95), CFrame.new(0, 0.85, 0.3) * CFrame.Angles(0, math.rad(90), 0), BRASS, Enum.Material.Metal, 0 },
		{ "RingFront", Enum.PartType.Cylinder, Vector3.new(0.25, 1.2, 1.2), CFrame.new(0, 0.85, -1.85) * CFrame.Angles(0, math.rad(90), 0), BRASS, Enum.Material.Metal, 0 },
		{ "Glass", Enum.PartType.Cylinder, Vector3.new(0.1, 1, 1), CFrame.new(0, 0.85, -1.95) * CFrame.Angles(0, math.rad(90), 0), Color3.fromHex("E8F0FF"), Enum.Material.Glass, 0.4 },
		{ "Core", Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0.85, -1.4), Color3.fromHex("F2B53A"), Enum.Material.Neon, 0 },
		{ "Sight", Enum.PartType.Block, Vector3.new(0.12, 0.2, 0.6), CFrame.new(0, 1.28, -0.4), BRASS, Enum.Material.Metal, 0 },
	}
	for _, row in rows do
		local p = ensure(lens, "Part", row[1])
		p.Shape = row[2]
		p.Size = row[3]
		p.CFrame = handle.CFrame * row[4]
		p.Color = row[5]
		p.Material = row[6]
		p.Transparency = row[7]
		local weld = ensure(p, "WeldConstraint", "Weld")
		weld.Part0 = handle
		weld.Part1 = p
	end
	for _, p in lens:GetChildren() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.Massless = true
			if p.Material == Enum.Material.Metal then
				p.MaterialVariant = "DD_Lens"
			end
		end
	end
end

-- Skies (art-audio 3.3). Both wait in ReplicatedStorage.Skies; WorldClient moves one into Lighting.
local skies = ensure(ReplicatedStorage, "Folder", "Skies")
for _, child in Lighting:GetChildren() do
	if child:IsA("Sky") then
		if child.Name == "DaySky" or child.Name == "NightSky" then
			child.Parent = skies
		else
			child.Parent = nil
			print("[SetupPlace] removed the template sky: " .. child.Name)
		end
	end
end
local daySky = ensure(skies, "Sky", "DaySky")
daySky.SunAngularSize = 28
daySky.MoonAngularSize = 11
daySky.StarCount = 0
daySky.CelestialBodiesShown = true
local nightSky = ensure(skies, "Sky", "NightSky")
nightSky.SunAngularSize = 21
nightSky.MoonAngularSize = 22
nightSky.StarCount = 3000
nightSky.CelestialBodiesShown = true

-- Lighting, fixed values (art-audio 3.1)
-- Lighting.Technology cannot be set from a script or the Command Bar (tried 15 Nov 2026).
-- It is checked from the saved file instead: python -I src/tools/read_rbxl.py DuskAndDawn.rbxl
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.2
Lighting.Ambient = Color3.fromHex("2A2840")
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 0.5
Lighting.ExposureCompensation = 0
ensureEffect("Atmosphere", "Atmosphere").Offset = 0.25
ensureEffect("BloomEffect", "Bloom").Enabled = true
local colorCorrection = ensureEffect("ColorCorrectionEffect", "ColorCorrection")
colorCorrection.Enabled = true
colorCorrection.Brightness = 0

-- Sounds (PLAN.md 2.12, M14). Day: a calm APM tune; Night: a different, creepier track (owner,
-- 19 Nov 2026). Both free Roblox-licensed music; each loops on its own (art-audio 8.4).
-- Links in build-checklists.md (with a backup Night track).
local MUSIC = {
	MusicDay = "rbxassetid://9043424065", -- Peaceful Pastures (a)
	MusicNight = "rbxassetid://139332710701596", -- SPOOKY PLACE, Myuu (148 s)
}
for name, id in MUSIC do
	local sound = ensure(SoundService, "Sound", name)
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = 0
end
ensure(SoundService, "Sound", "SfxSwitchDay").Volume = 0.7
ensure(SoundService, "Sound", "SfxSwitchNight").Volume = 0.7
ensure(SoundService, "Sound", "SfxDenied").Volume = 0.4

-- HUD (art-audio 9.1 and 9.2)
local INK = Color3.fromHex("1E1B2E")
local PAPER = Color3.fromHex("FFF8EC")

local hud = ensure(StarterGui, "ScreenGui", "HUD")
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true

-- The panel look every HUD label and button shares.
local function panel(gui, textSize)
	gui.BackgroundColor3 = INK
	gui.BackgroundTransparency = 0.15
	gui.BorderSizePixel = 0
	gui.Font = Enum.Font.FredokaOne
	gui.TextSize = textSize
	gui.TextColor3 = PAPER
	ensure(gui, "UICorner", "UICorner").CornerRadius = UDim.new(0, 12)
	local stroke = ensure(gui, "UIStroke", "UIStroke")
	stroke.Thickness = 2
	stroke.Color = PAPER
	stroke.Transparency = 0.7
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
end

-- A full-screen colour sheet that starts invisible and never takes clicks.
local function sheet(name, zIndex)
	local frame = ensure(hud, "Frame", name)
	frame.AnchorPoint = Vector2.new(0, 0)
	frame.Position = UDim2.new(0, 0, 0, 0)
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.ZIndex = zIndex
	return frame
end

sheet("Flash", 50) -- switch flash, coloured by WorldClient
sheet("Fade", 60).BackgroundColor3 = INK -- respawn fade, driven by HUDClient

local denied = ensure(hud, "TextLabel", "Denied")
denied.AnchorPoint = Vector2.new(0.5, 0.5)
denied.Position = UDim2.new(0.5, 0, 0.62, 0)
denied.Size = UDim2.new(0, 360, 0, 44)
denied.Text = ""
denied.Visible = false
panel(denied, 24)

-- Toast (M5): starts hidden and fully see-through; HUDClient fades it in and out.
local toast = ensure(hud, "TextLabel", "Toast")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 72)
toast.Size = UDim2.new(0, 420, 0, 44)
toast.Text = ""
toast.Visible = false
panel(toast, 22)
toast.BackgroundTransparency = 1
toast.TextTransparency = 1
toast.UIStroke.Transparency = 1

local resetButton = ensure(hud, "TextButton", "ResetButton")
resetButton.AnchorPoint = Vector2.new(1, 0)
resetButton.Position = UDim2.new(1, -16, 0, 176)
resetButton.Size = UDim2.new(0, 88, 0, 44)
resetButton.Text = "Reset"
resetButton.AutoButtonColor = true
panel(resetButton, 20)

-- M9: the run timer (top centre) and the Finish screen.
local timer = ensure(hud, "TextLabel", "Timer")
timer.AnchorPoint = Vector2.new(0.5, 0)
timer.Position = UDim2.new(0.5, 0, 0, 16)
timer.Size = UDim2.new(0, 160, 0, 44)
timer.Text = "0:00.00"
panel(timer, 24)

local finish = ensure(hud, "Frame", "Finish")
finish.AnchorPoint = Vector2.new(0.5, 0.5)
finish.Position = UDim2.new(0.5, 0, 0.5, 0)
finish.Size = UDim2.new(0, 420, 0, 240)
finish.BackgroundColor3 = INK
finish.BackgroundTransparency = 0.1
finish.BorderSizePixel = 0
finish.Visible = false
finish.ZIndex = 40
ensure(finish, "UICorner", "UICorner").CornerRadius = UDim.new(0, 16)
for _, row in { { "TimeLabel", 20, 64, 48, "0:00.00" }, { "RankLabel", 96, 40, 26, "Ranked" } } do
	local label = ensure(finish, "TextLabel", row[1])
	label.Position = UDim2.new(0, 16, 0, row[2])
	label.Size = UDim2.new(1, -32, 0, row[3])
	label.Text = row[5]
	label.ZIndex = 41
	panel(label, row[4])
	label.BackgroundTransparency = 1
	label.UIStroke.Transparency = 1
end
local again = ensure(finish, "TextButton", "AgainButton")
again.AnchorPoint = Vector2.new(0.5, 0)
again.Position = UDim2.new(0.5, 0, 0, 160)
again.Size = UDim2.new(0, 200, 0, 52)
again.Text = "Again"
again.ZIndex = 41
again.Modal = true -- M19: frees the first-person mouse while the Finish screen shows
panel(again, 24)

ensure(SoundService, "Sound", "SfxTick").Volume = 0.5

-- M10: the Menu (Level Select; the Shop and Wardrobe pages are filled in M11), its button,
-- the RequestLevel remote and the shard sound.
ensure(remotes, "RemoteEvent", "RequestLevel")
ensure(SoundService, "Sound", "SfxShard").Volume = 0.6

local menuButton = ensure(hud, "TextButton", "MenuButton")
menuButton.AnchorPoint = Vector2.new(1, 0)
menuButton.Position = UDim2.new(1, -16, 0, 228)
menuButton.Size = UDim2.new(0, 88, 0, 44)
menuButton.Text = "Menu"
panel(menuButton, 20)

local menu = ensure(hud, "Frame", "Menu")
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Position = UDim2.new(0.5, 0, 0.5, 0)
menu.Size = UDim2.new(0, 480, 0, 470)
menu.BackgroundColor3 = INK
menu.BackgroundTransparency = 0.1
menu.BorderSizePixel = 0
menu.Visible = false
menu.ZIndex = 30
ensure(menu, "UICorner", "UICorner").CornerRadius = UDim.new(0, 16)

-- A button inside the menu, with the HUD panel look.
local function menuButtonAt(parent, name, text, position, size)
	local button = ensure(parent, "TextButton", name)
	button.Position = position
	button.Size = size
	button.Text = text
	button.ZIndex = 31
	panel(button, 20)
	return button
end
for index, row in { { "TabLevels", "Levels" }, { "TabShop", "Shop" }, { "TabWardrobe", "Wardrobe" } } do
	menuButtonAt(menu, row[1], row[2], UDim2.new(0, 16 + (index - 1) * 152, 0, 16), UDim2.new(0, 140, 0, 40))
end
for _, name in { "Levels", "Shop", "Wardrobe" } do
	local page = ensure(menu, "Frame", name)
	page.Position = UDim2.new(0, 16, 0, 68)
	page.Size = UDim2.new(1, -32, 1, -136)
	page.BackgroundTransparency = 1
	page.ZIndex = 31
	page.Visible = name == "Levels"
end
-- Seven since M18: rows 36 apart, so the Skip button and its note still fit below.
for n, title in { "First Light", "Sleeping Sentries", "The Relay", "Seesaw", "Lens Workshop", "Mirror Works", "Eclipse Tower" } do
	menuButtonAt(menu.Levels, "Level" .. n, n .. "   " .. title, UDim2.new(0, 0, 0, (n - 1) * 36), UDim2.new(1, 0, 0, 32))
end
menuButtonAt(menu, "CloseButton", "Close", UDim2.new(0.5, -80, 1, -56), UDim2.new(0, 160, 0, 44)).Modal = true -- M19: frees the mouse while the Menu is open

-- M8: a phone must never jump, and so flip the world, by itself (PLAN.md 5.1, V25).
game:GetService("StarterPlayer").AutoJumpEnabled = false

-- M19: first person only (owner, 20 Nov 2026). Roblox hides your own body but not a held
-- Tool, so the Lens stays in view; the mouse is locked to the centre, where the dot is.
do
	local starterPlayer = game:GetService("StarterPlayer")
	starterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	starterPlayer.CameraMinZoomDistance = 0.5
	starterPlayer.CameraMaxZoomDistance = 0.5
	local dot = ensure(hud, "Frame", "Crosshair")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.BackgroundColor3 = PAPER
	dot.BorderSizePixel = 0
	dot.Active = false
	dot.ZIndex = 20
	ensure(dot, "UICorner", "UICorner").CornerRadius = UDim.new(1, 0)
	local ring = ensure(dot, "UIStroke", "UIStroke")
	ring.Thickness = 1.5
	ring.Color = INK
	ring.Transparency = 0.3
end

-- M11: hints, callouts and Skip (PLAN.md 2.11, 5.2; design/art-audio.md 9.4).
for _, name in { "Callout", "RequestHint", "Equip" } do
	ensure(remotes, "RemoteEvent", name)
end
ensure(SoundService, "Sound", "SfxCallout").Volume = 0.6
ensure(hud, "BindableEvent", "HintNow")

local hintButton = ensure(hud, "TextButton", "HintButton")
hintButton.AnchorPoint = Vector2.new(1, 0)
hintButton.Position = UDim2.new(1, -16, 0, 280)
hintButton.Size = UDim2.new(0, 112, 0, 44)
hintButton.Text = "Hint"
panel(hintButton, 20)

-- Shown only in duo, by HUDClient.
for index, row in { { "CalloutSwitch", "Switch!" }, { "CalloutWait", "Wait!" } } do
	local button = ensure(hud, "TextButton", row[1])
	button.AnchorPoint = Vector2.new(0, 0.5)
	button.Position = UDim2.new(0, 16, 0.5, (index - 1.5) * 56)
	button.Size = UDim2.new(0, 112, 0, 44)
	button.Text = row[2]
	button.Visible = false
	panel(button, 20)
end
local banner = ensure(hud, "TextLabel", "CalloutBanner")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 124)
banner.Size = UDim2.new(0, 360, 0, 44)
banner.Text = ""
banner.Visible = false
panel(banner, 22)

local skip = menuButtonAt(menu.Levels, "SkipButton", "Skip level R$35", UDim2.new(0, 0, 0, 256), UDim2.new(0, 280, 0, 40))
skip.BackgroundColor3 = Color3.fromHex("F2B53A") -- SolaraGold
skip.TextColor3 = INK
skip.Visible = false
local skipNote = ensure(menu.Levels, "TextLabel", "SkipNote")
skipNote.Position = UDim2.new(0, 0, 0, 300)
skipNote.Size = UDim2.new(1, 0, 0, 20)
skipNote.Text = "Try a free hint first. Skipped runs are not ranked."
skipNote.ZIndex = 31
skipNote.Visible = false
panel(skipNote, 16)
skipNote.BackgroundTransparency = 1
skipNote.UIStroke.Transparency = 1

game:GetService("ChangeHistoryService"):SetWaypoint("Setup place")
print("[SetupPlace] done: Remotes, Skies, Lighting, Sounds and StarterGui.HUD are in place")
