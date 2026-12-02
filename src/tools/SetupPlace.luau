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
StarterGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor -- phones always play sideways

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

-- M20 and M22: texture image ids, uploaded by the owner (design/build-checklists.md 4.5c: Window,
-- Asset Manager, Bulk Import of assets/textures/*). 0 = not uploaded yet: that row makes nothing
-- and the parts keep Roblox's own material. M22 rows (CC0 ambientCG photo sets, made by
-- src/tools/fetch_textures.py) also become the base override of their material, so every part of
-- that material uses them; metalness is optional there. DD_Cube is used by name (cube helpers).
local MaterialService = game:GetService("MaterialService")
local M = Enum.Material
local TEXTURES = {
	-- name, base material, StudsPerTile, ColorMap, NormalMap, RoughnessMap, MetalnessMap, override
	{ "DD_Cube", M.Metal, 3, 108261377718406, 99465641330956, 110451873692208, 97431297621346, false },
	{ "DD_Grass", M.Grass, 12, 112831663027115, 130773945619971, 111179528262902, 0, true },
	{ "DD_WoodPlanks", M.WoodPlanks, 8, 110203851817056, 115972405824671, 107992502258110, 101126505467575, true },
	{ "DD_Wood", M.Wood, 6, 77792097707589, 89206972340737, 89692417415022, 0, true },
	{ "DD_Brick", M.Brick, 8, 95034689498393, 136971027644783, 114089794166761, 0, true },
	{ "DD_Sandstone", M.Sandstone, 10, 108685480900760, 93537674089791, 113133629668624, 0, true },
	{ "DD_Cobblestone", M.Cobblestone, 8, 118760419692715, 140519133889881, 115740682594136, 0, true },
	{ "DD_Fabric", M.Fabric, 4, 109442167302851, 78413360100032, 91440494367032, 0, true },
	{ "DD_Slate", M.Slate, 10, 78908558036254, 79089070657162, 79577562758263, 0, true },
	{ "DD_Basalt", M.Basalt, 10, 90527596798747, 104159953873379, 95459014658277, 0, true },
	{ "DD_Granite", M.Granite, 8, 76507688972673, 108142248800706, 97020898630447, 0, true },
	{ "DD_Glacier", M.Glacier, 12, 104862940673452, 134324415027534, 81561778664739, 0, true },
	{ "DD_Ice", M.Ice, 12, 82932142081379, 128138765066947, 110587744675371, 0, true },
	{ "DD_Marble", M.Marble, 10, 89055864446209, 73153788506111, 116658279413003, 0, true },
	{ "DD_Metal", M.Metal, 4, 130038852238464, 113607149963483, 73626892117150, 91662374121937, true },
	{ "DD_Limestone", M.Limestone, 8, 79970825272151, 75610106274398, 101021567297818, 0, true },
	{ "DD_LeafyGrass", M.LeafyGrass, 10, 126802082564141, 131793746966667, 109256803277995, 0, true },
	{ "DD_Pebble", M.Pebble, 8, 130281032793564, 137664602888145, 111438300561379, 0, true },
}
for _, row in TEXTURES do
	local name, base, tile, color, normal, rough, metal, override = table.unpack(row)
	if color ~= 0 and normal ~= 0 and rough ~= 0 then
		local variant = ensure(MaterialService, "MaterialVariant", name)
		variant.BaseMaterial = base
		variant.StudsPerTile = tile
		variant.ColorMap = "rbxassetid://" .. color
		variant.NormalMap = "rbxassetid://" .. normal
		variant.RoughnessMap = "rbxassetid://" .. rough
		variant.MetalnessMap = if metal ~= 0 then "rbxassetid://" .. metal else ""
		if override then
			MaterialService:SetBaseMaterialOverride(base, name)
		end
	end
end

-- M16, rebuilt in M20 and M23: the Lens tool (PLAN.md 2.14), the portal gun. GameServer clones
-- it into Backpacks on Lens levels. When the owner has imported assets/models/portal_gun.obj as
-- `ServerStorage.PortalGunMesh` (build-checklists 4.5d), the gun is built from its MeshParts;
-- until then it is the M20 gun of parts. The muzzle points along -Z; `Muzzle` is at its tip.
do
	local ServerStorage = game:GetService("ServerStorage")
	-- The tool's name is what the hotbar shows (owner, 24 Nov 2026: "Portal Gun", not "Lens").
	local oldLens = ServerStorage:FindFirstChild("Lens")
	if oldLens and oldLens:IsA("Tool") then
		oldLens.Name = "Portal Gun"
	end
	local lens = ensure(ServerStorage, "Tool", "Portal Gun")
	lens.ToolTip = "Portal Gun"
	lens.CanBeDropped = false
	local BRASS = Color3.fromHex("E07A2E") -- SolaraEmber
	local mesh = ServerStorage:FindFirstChild("PortalGunMesh")
	local handle: BasePart
	local muzzle: Vector3 -- in the Handle's space
	if mesh and mesh:FindFirstChild("Grip") then
		lens:ClearAllChildren()
		local grip = mesh:FindFirstChild("Grip") :: BasePart
		-- name -> colour, material (PLAN.md M23)
		local look = {
			Grip = { Color3.fromHex("2A2840"), Enum.Material.Metal },
			Body = { Color3.fromHex("E8E2D4"), Enum.Material.Metal },
			Shroud = { Color3.fromHex("33334A"), Enum.Material.Metal },
			Barrel = { Color3.fromHex("4A4A55"), Enum.Material.Metal },
			Prongs = { BRASS, Enum.Material.Metal },
			Rings = { BRASS, Enum.Material.Metal },
			Core = { Color3.fromHex("F2B53A"), Enum.Material.Neon },
			Sight = { Color3.fromHex("1A1A22"), Enum.Material.SmoothPlastic },
			Vents = { Color3.fromHex("3A3A44"), Enum.Material.SmoothPlastic },
		}
		local origin = grip.CFrame
		-- Studio's importer (Front, Top) turned the OBJ round, so the barrel came out on +Z
		-- (24 Nov 2026). Turn it back so the muzzle points along -Z of the Handle either way.
		local barrelSrc = mesh:FindFirstChild("Barrel", true) :: BasePart
		local flip = if origin:PointToObjectSpace(barrelSrc.Position).Z > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
		for _, src in mesh:GetDescendants() do
			if src:IsA("MeshPart") and look[src.Name] then
				local p = src:Clone()
				p:ClearAllChildren()
				p.Name = src.Name
				p.Color, p.Material = look[src.Name][1], look[src.Name][2]
				p.CFrame = flip * origin:ToObjectSpace(src.CFrame) -- the Handle sits at the origin
				p.Parent = lens
			end
		end
		-- An invisible, unrotated Handle at the grip, so the turned grip mesh is just another part.
		handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size = Vector3.new(0.3, 0.3, 0.3)
		handle.Transparency = 1
		handle.CFrame = CFrame.new()
		handle.Parent = lens
		for _, p in lens:GetChildren() do
			if p:IsA("BasePart") and p ~= handle then
				local weld = Instance.new("WeldConstraint")
				weld.Name = "Weld"
				weld.Part0 = handle
				weld.Part1 = p
				weld.Parent = p
			end
		end
		local barrel = lens:FindFirstChild("Barrel") :: BasePart
		muzzle = barrel.Position - Vector3.new(0, 0, barrel.Size.Z / 2) -- Handle at the origin, unrotated
		lens.Grip = CFrame.new(0, 0.1, 0)
	else
		lens.Grip = CFrame.new(0, -0.5, 0)
		handle = ensure(lens, "Part", "Handle")
		handle.Size = Vector3.new(0.45, 1.3, 0.6)
		handle.Color = Color3.fromHex("2A2D33") -- graphite grip (M30b, was violet)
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
		muzzle = Vector3.new(0, 0.85, -2)
	end
	for _, p in lens:GetChildren() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.Massless = true
		end
	end
	ensure(handle, "Attachment", "Muzzle").Position = muzzle
	-- M30: an anchored copy of the gun's parts for the Wardrobe's GunPreview (clients cannot
	-- see ServerStorage).
	local preview = ensure(ReplicatedStorage, "Model", "GunPreview")
	preview:ClearAllChildren()
	for _, p in lens:GetChildren() do
		if p:IsA("BasePart") then
			local c = p:Clone()
			c:ClearAllChildren()
			c.Anchored = true
			c.Parent = preview
		end
	end
	preview.PrimaryPart = preview:FindFirstChild("Handle")
	print(string.format("[SetupPlace] Lens: %s gun, %d parts", if mesh then "mesh" else "parts", #lens:GetChildren()))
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
-- Lighting.Technology cannot be set or read from the Command Bar (tried 15 Nov 2026); this Studio
-- (24 Nov 2026) uses LightingStyle instead, which can: Realistic (M22) gives the sharp
-- Future-style lighting the PBR textures need. ponytail: no phone fallback; VA1 tests one.
Lighting.LightingStyle = Enum.LightingStyle.Realistic
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.2
Lighting.Ambient = Color3.fromHex("2A2840")
Lighting.EnvironmentDiffuseScale = 1 -- M22, was 0.5
Lighting.EnvironmentSpecularScale = 1
Lighting.ExposureCompensation = 0
ensureEffect("Atmosphere", "Atmosphere").Offset = 0.25
ensureEffect("BloomEffect", "Bloom").Enabled = true
local colorCorrection = ensureEffect("ColorCorrectionEffect", "ColorCorrection")
colorCorrection.Enabled = true
colorCorrection.Brightness = 0
-- M25: real clouds in the sky instead of the cream part balls BuildDecor made before.
local clouds = ensure(workspace.Terrain, "Clouds", "Clouds")
clouds.Cover = 0.55
clouds.Density = 0.6
workspace.Terrain.Decoration = true -- M24: grass blades on the island Terrain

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
-- M23: portal gun sounds made by src/tools/make_sfx.py, uploaded by the owner (build-checklists
-- 4.5d). 0 = not uploaded yet: no Sound is made, and WorldClient plays nothing for it.
local SFX = { SfxGunFire = 0, SfxPortalOpen = 0, SfxGunDenied = 0 }
for name, id in SFX do
	if id ~= 0 then
		local sound = ensure(SoundService, "Sound", name)
		sound.SoundId = "rbxassetid://" .. id
		sound.Volume = 0.6
	end
end

-- HUD (art-audio 9.1 and 9.2)
local INK = Color3.fromHex("15171C") -- M30b: graphite, no purple (owner)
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
-- Hints run to ~90 characters (owner, 24 Nov 2026: "not filling up the hints"): the toast wraps
-- and grows down from 44 to fit them.
toast.Size = UDim2.new(0, 520, 0, 44)
toast.AutomaticSize = Enum.AutomaticSize.Y
toast.TextWrapped = true
local toastPad = ensure(toast, "UIPadding", "UIPadding")
toastPad.PaddingLeft, toastPad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
toastPad.PaddingTop, toastPad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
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
-- M30: the gradient and gold rim the Menu has (`dressPanel`, below).
local GOLD = Color3.fromHex("F2B53A") -- SolaraGold
local function dressPanel(frame)
	local gradient = ensure(frame, "UIGradient", "UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromHex("2A2F38"), Color3.fromHex("111317"))
	gradient.Rotation = 90
	frame.BackgroundColor3 = Color3.new(1, 1, 1) -- the gradient gives the colour
	frame.BackgroundTransparency = 0.04
	local rim = ensure(frame, "UIStroke", "UIStroke")
	rim.Color = GOLD
	rim.Thickness = 2
	rim.Transparency = 0.35
end
dressPanel(finish)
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

-- M30 restyle: a dimmed backdrop, a 620 x 520 panel with the gradient and gold rim, a title,
-- four tabs and a UIScale HUDClient tweens on open.
local backdrop = sheet("Backdrop", 29)
backdrop.BackgroundColor3 = INK
backdrop.BackgroundTransparency = 0.45
backdrop.Visible = false
local menu = ensure(hud, "Frame", "Menu")
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Position = UDim2.new(0.5, 0, 0.5, 0)
menu.Size = UDim2.new(0, 620, 0, 520)
menu.BorderSizePixel = 0
menu.Visible = false
menu.ZIndex = 30
ensure(menu, "UICorner", "UICorner").CornerRadius = UDim.new(0, 18)
dressPanel(menu)
ensure(menu, "UIScale", "UIScale")
local title = ensure(menu, "TextLabel", "Title")
title.Position = UDim2.new(0, 20, 0, 12)
title.Size = UDim2.new(1, -40, 0, 34)
title.Text = "DUSK & DAWN"
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 31
panel(title, 26)
title.TextColor3 = GOLD
title.BackgroundTransparency = 1
title.UIStroke.Enabled = false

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
-- M31: five tabs, 110 wide and 118 apart.
for index, row in { { "TabLevels", "Levels" }, { "TabShop", "Shop" }, { "TabCrates", "Crates" }, { "TabWardrobe", "Wardrobe" }, { "TabRewards", "Rewards" } } do
	menuButtonAt(menu, row[1], row[2], UDim2.new(0, 16 + (index - 1) * 118, 0, 56), UDim2.new(0, 110, 0, 40))
end
for _, name in { "Levels", "Shop", "Crates", "Wardrobe", "Rewards" } do
	local page = ensure(menu, "Frame", name)
	page.Position = UDim2.new(0, 16, 0, 108)
	page.Size = UDim2.new(1, -32, 1, -176)
	page.BackgroundTransparency = 1
	page.ZIndex = 31
	page.Visible = name == "Levels"
end
-- Seven since M18; M30: cards in two columns, so Skip and its note fit below. M54: ten, 46
-- apart and 40 tall; HUDClient's Tutorial card is the 11th (six rows end at 270 of the page's 344).
for n, levelTitle in { "First Light", "Sleeping Sentries", "The Relay", "Seesaw", "Lens Workshop", "Frost Isles", "Eclipse Tower", "Mirage Mesas", "Cinder Isles", "Dawnspire" } do
	local card = menuButtonAt(menu.Levels, "Level" .. n, n .. "    " .. levelTitle, UDim2.new((n - 1) % 2 * 0.5, (n - 1) % 2 * 6, 0, (n - 1) // 2 * 46), UDim2.new(0.5, -6, 0, 40))
	card.BackgroundColor3 = Color3.fromHex("242830")
	card.TextXAlignment = Enum.TextXAlignment.Left
	ensure(card, "UIPadding", "UIPadding").PaddingLeft = UDim.new(0, 16)
end
menuButtonAt(menu, "CloseButton", "Close", UDim2.new(1, -176, 1, -56), UDim2.new(0, 160, 0, 44)).Modal = true -- M19: frees the mouse while the Menu is open
-- M29: back to the lobby (hidden while in it).
ensure(remotes, "RemoteEvent", "RequestLobby")
menuButtonAt(menu, "LobbyButton", "Lobby", UDim2.new(0, 16, 1, -56), UDim2.new(0, 120, 0, 44))
-- M30: the crate and craft remotes.
ensure(remotes, "RemoteEvent", "RequestCrate")
ensure(remotes, "RemoteEvent", "CraftSkin")
-- M31: the wheel, the Spark Crate and rewarded ads (the page is drawn by HUDClient).
for _, name in { "SpinWheel", "OpenSparkCrate", "WatchAd" } do
	ensure(remotes, "RemoteEvent", name)
end
ensure(remotes, "RemoteEvent", "PvpCancel") -- M43: leave the Random queue
-- M34 VIP and M35 rentals (the Shop's VIP card and the Wardrobe's Rent buttons).
for _, name in { "RequestVip", "RequestRent" } do
	ensure(remotes, "RemoteEvent", name)
end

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

local skip = menuButtonAt(menu.Levels, "SkipButton", "Skip level R$35", UDim2.new(0, 0, 0, 278), UDim2.new(0, 280, 0, 40))
skip.BackgroundColor3 = Color3.fromHex("F2B53A") -- SolaraGold
skip.TextColor3 = INK
skip.Visible = false
local skipNote = ensure(menu.Levels, "TextLabel", "SkipNote")
skipNote.Position = UDim2.new(0, 0, 0, 322)
skipNote.Size = UDim2.new(1, 0, 0, 20)
skipNote.Text = "Try a free hint first. Skipped runs are not ranked."
skipNote.ZIndex = 31
skipNote.Visible = false
panel(skipNote, 16)
skipNote.BackgroundTransparency = 1
skipNote.UIStroke.Transparency = 1

-- M43: the PvP HUD, as picked on design/pvp/pvp-mockup.html (race bar A, twin bars). HUDClient
-- fills and shows it. Text on a panel: no fill, no rim.
local CYAN = Color3.fromHex("5CE1E6")
local function pvpPanel(name, size, position, zIndex)
	local frame = ensure(hud, "Frame", name)
	frame.AnchorPoint = Vector2.new(0.5, if position.Y.Scale == 0 then 0 else 0.5)
	frame.Position = position
	frame.Size = size
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.ZIndex = zIndex
	ensure(frame, "UICorner", "UICorner").CornerRadius = UDim.new(0, 14)
	dressPanel(frame)
	return frame
end
local function pvpText(parent, name, text, position, size, textSize, colour)
	local label = ensure(parent, "TextLabel", name)
	label.Position = position
	label.Size = size
	label.Text = text
	label.RichText = true
	label.ZIndex = parent.ZIndex + 1
	panel(label, textSize)
	label.BackgroundTransparency = 1
	label.UIStroke.Enabled = false
	label.TextColor3 = colour or PAPER
	return label
end

-- The queue banner, top centre in the lobby: "Finding a rival..." with Cancel, then "Rival found".
local queue = pvpPanel("PvpQueue", UDim2.new(0, 500, 0, 60), UDim2.new(0.5, 0, 0, 16), 25)
pvpText(queue, "Text", "Finding a rival...", UDim2.new(0, 20, 0, 0), UDim2.new(1, -156, 1, 0), 19).TextXAlignment = Enum.TextXAlignment.Left
local cancel = ensure(queue, "TextButton", "CancelButton")
cancel.AnchorPoint = Vector2.new(1, 0.5)
cancel.Position = UDim2.new(1, -12, 0.5, 0)
cancel.Size = UDim2.new(0, 124, 0, 40)
cancel.Text = "Cancel  C"
cancel.ZIndex = 26
panel(cancel, 18)

-- The race bars under the timer: You in gold, the rival in cyan, each a name, a track and a percent.
local bar = pvpPanel("PvpBar", UDim2.new(0, 360, 0, 60), UDim2.new(0.5, 0, 0, 68), 20)
for index, row in { { "You", GOLD }, { "Rival", CYAN } } do
	local line = ensure(bar, "Frame", row[1])
	line.Position = UDim2.new(0, 14, 0, 10 + (index - 1) * 22)
	line.Size = UDim2.new(1, -28, 0, 18)
	line.BackgroundTransparency = 1
	line.ZIndex = 21
	pvpText(line, "Who", row[1], UDim2.new(0, 0, 0, 0), UDim2.new(0, 76, 1, 0), 17, row[2]).TextXAlignment = Enum.TextXAlignment.Left
	line.Who.TextTruncate = Enum.TextTruncate.AtEnd
	local track = ensure(line, "Frame", "Track")
	track.Position = UDim2.new(0, 84, 0.5, -7)
	track.Size = UDim2.new(1, -140, 0, 14)
	track.BackgroundColor3 = PAPER
	track.BackgroundTransparency = 0.86
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.ZIndex = 22
	ensure(track, "UICorner", "UICorner").CornerRadius = UDim.new(1, 0)
	local fill = ensure(track, "Frame", "Fill")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = row[2]
	fill.BorderSizePixel = 0
	fill.ZIndex = 23
	ensure(fill, "UICorner", "UICorner").CornerRadius = UDim.new(1, 0)
	local percent = pvpText(line, "Percent", "0%", UDim2.new(1, -48, 0, 0), UDim2.new(0, 48, 1, 0), 17, row[2])
	percent.TextXAlignment = Enum.TextXAlignment.Right
end

-- The wait panel (both frozen on the start until both are in), then the big 3, 2, 1, GO!.
local centre = pvpPanel("PvpCenter", UDim2.new(0, 460, 0, 170), UDim2.new(0.5, 0, 0.5, 0), 35)
pvpText(centre, "Eyebrow", "PVP RACE", UDim2.new(0, 16, 0, 16), UDim2.new(1, -32, 0, 18), 14, Color3.fromHex("E07A2E"))
pvpText(centre, "Vs", "You vs Rival", UDim2.new(0, 16, 0, 42), UDim2.new(1, -32, 0, 44), 34)
pvpText(centre, "Level", "Level 2", UDim2.new(0, 16, 0, 94), UDim2.new(1, -32, 0, 22), 17).TextTransparency = 0.25
pvpText(centre, "Status", "Waiting for your rival...", UDim2.new(0, 16, 0, 126), UDim2.new(1, -32, 0, 26), 19)
local count = ensure(hud, "TextLabel", "PvpCount")
count.AnchorPoint = Vector2.new(0.5, 0.5)
count.Position = UDim2.new(0.5, 0, 0.46, 0)
count.Size = UDim2.new(0, 200, 0, 110)
count.BackgroundTransparency = 1
count.Font = Enum.Font.FredokaOne
count.TextScaled = false
count.TextSize = 100 -- the most Roblox draws; the UIScale makes it 220
ensure(count, "UIScale", "UIScale").Scale = 2.2
count.TextColor3 = PAPER
count.Text = "3"
count.Visible = false
count.ZIndex = 36
local countRim = ensure(count, "UIStroke", "UIStroke")
countRim.Thickness = 2.5 -- 5.5 after the UIScale
countRim.Color = GOLD

-- The result: the server's text, both times, the rating line, and Lobby or Play on.
local result = pvpPanel("PvpResult", UDim2.new(0, 460, 0, 286), UDim2.new(0.5, 0, 0.5, 0), 40)
local resultTitle = pvpText(result, "Title", "You win!", UDim2.new(0, 24, 0, 18), UDim2.new(1, -48, 0, 84), 34, GOLD)
resultTitle.TextWrapped = true
local times = ensure(result, "Frame", "Times")
times.Position = UDim2.new(0, 24, 0, 110)
times.Size = UDim2.new(1, -48, 0, 64)
times.BackgroundTransparency = 1
times.ZIndex = 41
for index, name in { "You", "Rival" } do
	local cell = pvpText(times, name, "", UDim2.new((index - 1) * 0.5, (index - 1) * 6, 0, 0), UDim2.new(0.5, -6, 1, 0), 24)
	cell.BackgroundTransparency = 0.94
	cell.BackgroundColor3 = PAPER
end
pvpText(result, "Rating", "Rating 1000", UDim2.new(0, 24, 0, 184), UDim2.new(1, -48, 0, 28), 22)
for index, row in { { "LobbyButton", "Lobby" }, { "StayButton", "Play on" } } do
	local button = ensure(result, "TextButton", row[1])
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.new(0.5, (index - 1.5) * 168, 0, 226)
	button.Size = UDim2.new(0, 156, 0, 44)
	button.Text = row[2]
	button.ZIndex = 41
	button.Modal = index == 1 -- M19: frees the first-person mouse while the result shows
	panel(button, 20)
end
result.LobbyButton.BackgroundColor3 = GOLD
result.LobbyButton.TextColor3 = INK

game:GetService("ChangeHistoryService"):SetWaypoint("Setup place")
print("[SetupPlace] done: Remotes, Skies, Lighting, Sounds and StarterGui.HUD are in place")
