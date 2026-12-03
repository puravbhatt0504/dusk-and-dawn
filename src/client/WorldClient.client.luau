-- WorldClient (LocalScript) -> StarterPlayer.StarterPlayerScripts.WorldClient
-- Milestones M1 to M9: switch between Day and Night on this player's own screen, ask the
-- server to agree, refuse blocked switches, play the switch effects, outline players who
-- are in the other world, track the last ground spot for the echo, refuse the lantern
-- holder's key, jump-flip (every jump flips the world while SwitchMode is "JumpFlip"),
-- turn the auto-flip clocks, play the sunrise at the end of a run, hide the Star Shards
-- this player already owns, show the other world as ghosts during a hint, and tint other
-- players' outlines with their equipped Outline cosmetic.
-- Contract: PLAN.md sections 2.1 to 2.5, 2.8 to 2.10, 2.12, 3.6 and 5.3 (script 5); design/art-audio.md section 5.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C
local player = Players.LocalPlayer

-- An object the place must contain. Stops this script with a clear message if it is missing.
local function need(parent: Instance, name: string): any
	local found = parent:WaitForChild(name, 10)
	if not found then
		error(
			"[WorldClient] "
				.. parent:GetFullName()
				.. "."
				.. name
				.. " is missing. Run src/tools/SetupPlace.luau in Studio's Command Bar.",
			0
		)
	end
	return found
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local levels = workspace:WaitForChild("Levels")

local remotes = need(ReplicatedStorage, "Remotes")
local requestSwitchRemote: RemoteEvent = need(remotes, "RequestSwitch")
local switchDeniedRemote: RemoteEvent = need(remotes, "SwitchDenied")

local skies = need(ReplicatedStorage, "Skies")
local skyOf = { Day = need(skies, "DaySky"), Night = need(skies, "NightSky") }

-- The four objects whose properties make up a world's lighting preset (C.Lighting).
local lit: { [string]: Instance } = {
	Lighting = Lighting,
	Atmosphere = need(Lighting, "Atmosphere"),
	Bloom = need(Lighting, "Bloom"),
	ColorCorrection = need(Lighting, "ColorCorrection"),
}

local music: { [string]: Sound } = { Day = need(SoundService, "MusicDay"), Night = need(SoundService, "MusicNight") }
local chime: { [string]: Sound } =
	{ Day = need(SoundService, "SfxSwitchDay"), Night = need(SoundService, "SfxSwitchNight") }
local sfxDenied: Sound = need(SoundService, "SfxDenied")
local sfxTick: Sound = need(SoundService, "SfxTick")
local notifyRemote: RemoteEvent = need(remotes, "Notify")

local hud = need(player:WaitForChild("PlayerGui"), "HUD")
local flash: Frame = need(hud, "Flash")
local deniedLabel: TextLabel = need(hud, "Denied")

local FLASH_COLOR = { Day = Color3.fromHex("FFE9A8"), Night = Color3.fromHex("5CE1E6") }
local DENIED_RED = Color3.fromHex("FF5A5A")
local DENIED_TEXT = {
	Cooldown = "Too fast",
	Lantern = "Holding the lantern",
	Auto = "The clock decides",
	JumpOnly = "Jump to switch",
	NoSwitch = "No switching here",
	-- The Portal Lens (PLAN.md 2.14)
	Wall = "Portals only stick to lens walls",
	Room = "Not enough room",
	NoPair = "Shoot the other portal first",
	NoPortals = "No portals here",
	PortalBlocked = "Portal blocked",
	Cube = "Holding a cube",
	Lobby = "Pick Solo or Duo first", -- M29
}
local FIELD_OF_VIEW = 70
local INSTANT = TweenInfo.new(0)
local LIGHTING_TWEEN = TweenInfo.new(C.LightingTween, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local MUSIC_TWEEN = TweenInfo.new(C.MusicCrossfade, Enum.EasingStyle.Linear)

-- Every part that belongs to only one world, and how it was built. Read once from the levels
-- at start; world-tagged parts made later (portals, M16) are added by the tag signals below.
-- ponytail: an untagged part added later inside a tagged Model is not picked up.
local worldParts: { [BasePart]: string } = {}
local built: { [BasePart]: { any } } = {}
-- Lights, particles, beams and guis inside a world part go off with it (PLAN.md 2.1, M15).
-- Decals and Textures are hidden by Transparency (they have no Enabled).
local effects: { [BasePart]: { [Instance]: any } } = {}
local decor: { [BasePart]: boolean } = {} -- parts of Decor_* models: never hint ghosts (M15)
local function isEffect(inst: Instance): boolean
	return inst:IsA("Light")
		or inst:IsA("ParticleEmitter")
		or inst:IsA("Beam")
		or inst:IsA("LayerCollector")
		or inst:IsA("ProximityPrompt") -- a cube's prompt (M17)
end
-- M36 (PLAN.md): the guis, world colours and animation of the lens walls, portals and Dawn
-- Gates. BuildLevels and the server make the parts; nothing here changes what they do.
local hex = Color3.fromHex
local LENS = {
	glass = { Day = hex("2A1C0A"), Night = hex("06202C") },
	trim = { Day = hex("C99A3E"), Night = hex("A7B4C0") },
	ring = { Day = hex("FFD88A"), Night = hex("9FF3F6") },
	lit = { Day = hex("FFE7A8"), Night = hex("DFF9FF") },
	glyph = { Day = hex("FFD36B"), Night = hex("9FF3F6") },
	rune = { Day = hex("F2B53A"), Night = hex("5CE1E6") },
	carve = { Day = hex("1B1E23"), Night = hex("0D131D") },
}
local PORTAL_RIM = { Day = hex("FFF6DC"), Night = hex("EAFFFF") }
local lensGuis: { SurfaceGui } = {} -- LensGui and LensGuiBack: swept, and lit by the aim
local steleGuis: { SurfaceGui } = {}
local portalGuis: { SurfaceGui } = {}
local litWall: BasePart? = nil

local function make(class: string, parent: Instance, props: { [string]: any }?): any
	local inst = Instance.new(class)
	for key, value in props or {} do
		(inst :: any)[key] = value
	end
	inst.Parent = parent
	return inst
end
-- A round Frame centred on (x, y). With a colour or a `paint` role it is filled.
local function circle(parent: Instance, name: string, size: number, x: number, y: number, colour: Color3?, paint: string?): Frame
	local frame = make("Frame", parent, {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		Position = UDim2.fromOffset(x, y),
		BorderSizePixel = 0,
		BackgroundColor3 = colour or Color3.new(1, 1, 1),
		BackgroundTransparency = if colour or paint then 0 else 1,
	})
	frame:SetAttribute("Paint", paint)
	make("UICorner", frame, { CornerRadius = UDim.new(0.5, 0) })
	return frame
end
local function stroke(parent: Instance, thickness: number, colour: Color3?, paint: string?, transparency: number?): UIStroke
	local line = make("UIStroke", parent, { Thickness = thickness, Color = colour or Color3.new(1, 1, 1), Transparency = transparency or 0 })
	line:SetAttribute("Paint", paint)
	return line
end
local function fade(a: number, b: number): NumberSequence -- opaque to a, see-through from b
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(a, 0), NumberSequenceKeypoint.new(b, 1), NumberSequenceKeypoint.new(1, 1) })
end
local function sunGlyph(parent: Instance, x: number, y: number, r: number, paint: string)
	local holder = make("Frame", parent, { Name = "Sun", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(r * 5, r * 5), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1 })
	stroke(circle(holder, "Disc", r * 2, r * 2.5, r * 2.5), math.max(2, r * 0.22), nil, paint)
	for i = 0, 7 do
		local a = i * math.pi / 4
		make("Frame", holder, {
			Name = "Ray",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(math.max(2, r * 0.22), r * 0.6),
			Position = UDim2.fromOffset(r * 2.5 + 1.8 * r * math.sin(a), r * 2.5 - 1.8 * r * math.cos(a)),
			Rotation = math.deg(a),
			BorderSizePixel = 0,
		}):SetAttribute("Paint", paint)
	end
end
local function moonGlyph(parent: Instance, x: number, y: number, r: number, paint: string)
	-- a crescent: a thick ring whose right side fades out
	make("UIGradient", stroke(circle(parent, "Moon", r * 2, x, y), r * 0.45, nil, paint), { Transparency = fade(0.45, 0.8) })
end

local function lensFace(panel: BasePart, face: Enum.NormalId, name: string)
	local sg = make("SurfaceGui", panel, { Name = name, Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(400, 400), LightInfluence = 0, ClipsDescendants = true })
	local glass = make("Frame", sg, { Name = "Glass", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundTransparency = 0.15, ZIndex = 0 })
	glass:SetAttribute("Paint", "glass")
	make("UIGradient", glass, {
		Rotation = 90,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(0.6, 0.6, 0.6)), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.new(0.45, 0.45, 0.45)) }),
	})
	for i, scale in { 0.29, 0.52, 0.77, 1.02 } do
		stroke(circle(sg, "Ring" .. i, 400 * scale, 200, 200), 3, nil, "ring", 0.65)
	end
	sunGlyph(sg, 200, 200, 25, "glyph")
	moonGlyph(sg, 200, 200, 34, "glyph")
	for i, at in { { 22, 22 }, { 378, 22 }, { 22, 378 }, { 378, 378 } } do
		circle(sg, "Gem" .. i, 14, at[1], at[2], nil, "glyph")
	end
	make("Frame", sg, {
		Name = "Sweep",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(90, 640),
		Position = UDim2.fromScale(-0.3, 0.5),
		Rotation = 18,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	table.insert(lensGuis, sg)
end
-- The slab above the frame: an engraved sun or moon and a band of glowing runes.
local function dressStele(panel: BasePart, slab: BasePart)
	local sg = make("SurfaceGui", panel, {
		Name = "SteleGui",
		Adornee = slab,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(240, slab.Size.Y * 20),
		LightInfluence = 0,
		ClipsDescendants = true,
	})
	local emblem = make("Frame", sg, { Name = "Emblem", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(120, 64), BackgroundTransparency = 1 })
	stroke(circle(emblem, "Ring", 56, 40, 40), 4, nil, "carve", 0.2)
	sunGlyph(emblem, 40, 40, 8, "carve")
	moonGlyph(emblem, 40, 40, 12, "carve")
	local runes = make("Frame", sg, { Name = "Runes", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(190, 16), Position = UDim2.fromOffset(120, 116), BackgroundTransparency = 1 })
	for i, angle in { 0, 25, 0, -30, 0, 40, 0, 0, -25, 0, 30, 0, -40, 0 } do
		make("Frame", runes, {
			Name = "Rune",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(3, if angle == 0 then 16 else 12),
			Position = UDim2.fromOffset(7 + (i - 1) * 13.5, 8),
			Rotation = angle,
			BorderSizePixel = 0,
		}):SetAttribute("Paint", "rune")
	end
	table.insert(steleGuis, sg)
end
local function dressLens(panel: Instance)
	if not panel:IsA("BasePart") or panel:FindFirstChild("LensGui") then
		return
	end
	lensFace(panel, Enum.NormalId.Front, "LensGui")
	local slab = string.sub(panel.Name, 1, 6) == "Panel_" and panel.Parent and panel.Parent:FindFirstChild("Mono_" .. string.sub(panel.Name, 7))
	if slab and slab:IsA("BasePart") then
		dressStele(panel, slab)
	else
		lensFace(panel, Enum.NormalId.Back, "LensGuiBack") -- a free panel is shot from both sides
	end
end
-- Colour one lens or stele gui for a world; `lit` while the crosshair is on its wall.
local function paint(sg: SurfaceGui, w: string, lit: boolean)
	for _, d in sg:GetDescendants() do
		local role = d:GetAttribute("Paint")
		if role then
			local colour = if lit and role == "ring" then LENS.lit[w] else LENS[role][w]
			if d:IsA("UIStroke") then
				d.Color = colour
				if role == "ring" then
					d.Transparency = if lit then 0 else 0.65
				end
			else
				(d :: Frame).BackgroundColor3 = colour
			end
		end
		if d.Name == "Sun" or d.Name == "Moon" then
			(d :: Frame).Visible = (d.Name == "Sun") == (w == "Day")
		end
	end
	sg.Brightness = if lit then 2.5 else 1
end
local function styleLens(w: string)
	for _, wall in CollectionService:GetTagged("PortalWall") do
		if wall:IsA("BasePart") then
			wall.Color = LENS.glass[w]
		end
	end
	for _, trim in CollectionService:GetTagged("LensTrim") do
		if trim:IsA("BasePart") then
			trim.Color = LENS.trim[w]
		end
	end
	for _, sg in lensGuis do
		paint(sg, w, sg.Parent == litWall)
	end
	for _, sg in steleGuis do
		paint(sg, w, false)
	end
end

-- A portal (server part, 4 x 7): a lens-shaped opening, the overlap of two circles of radius
-- 406.25 whose centres are 412.5 apart, with a burning rim and a view of the world you come out
-- in. A SurfaceGui cannot mask a shape, so the view is 4-pixel rows cut to the lens, and the gui
-- clips to the face (which leaves of each rim circle only its edge of the lens). The part itself
-- is not drawn.
local function lensHalf(y: number): number -- half the lens's width at canvas row y: 0 at 0 and 700, 200 at 350
	return math.max(0, math.sqrt(math.max(0, 406.25 ^ 2 - (y - 350) ^ 2)) - 206.25)
end
local PORTAL_VIEW = { -- sky at the top, 0.62 down and the bottom; hills { centre x, centre y, radius, colour }
	Night = { sky = { hex("081A30"), hex("1D4170"), hex("060C18") }, hills = { { 200, 1000, 470, hex("0B1426") } } },
	Day = { sky = { hex("9FD3F1"), hex("E3EEDC"), hex("F6E3B9") }, hills = { { 110, 1040, 540, hex("9BBD86") }, { 330, 1080, 520, hex("7DA35A") } } },
}
local function dressPortal(part: BasePart)
	if part:FindFirstChild("PortalGui") then
		return
	end
	local own = if CollectionService:HasTag(part, "DayOnly") then "Day" else "Night"
	local shows = Shared.other(own)
	local colour = C.PortalColor[own]
	part.LocalTransparencyModifier = 1
	local sg = make("SurfaceGui", part, { Name = "PortalGui", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(400, 700), LightInfluence = 0, Brightness = 2, ClipsDescendants = true })
	local root = make("Frame", sg, { Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 700), BackgroundTransparency = 1 })
	local open = make("UIScale", root, { Name = "Open", Scale = 0 })
	local view = make("Frame", root, { Name = "View", Size = UDim2.fromOffset(400, 700), BackgroundTransparency = 1 })
	view:SetAttribute("Shows", shows)
	local look = PORTAL_VIEW[shows]
	local function span(name: string, x0: number, x1: number, y: number, tint: Color3)
		x0, x1 = math.ceil(x0), math.floor(x1) -- offsets are whole pixels: round inward
		if x1 - x0 >= 1 then
			make("Frame", view, { Name = name, Position = UDim2.fromOffset(x0, y), Size = UDim2.fromOffset(x1 - x0, 4), BackgroundColor3 = tint, BorderSizePixel = 0 })
		end
	end
	for y = 0, 696, 4 do
		local h = math.min(lensHalf(y), lensHalf(y + 4)) -- the narrower end, so no row pokes out of the lens
		local t = (y + 2) / 700
		span("Sky", 200 - h, 200 + h, y, if t < 0.62 then look.sky[1]:Lerp(look.sky[2], t / 0.62) else look.sky[2]:Lerp(look.sky[3], (t - 0.62) / 0.38))
		for _, hill in look.hills do
			local dy = y + 2 - hill[2]
			if math.abs(dy) < hill[3] then
				local w = math.sqrt(hill[3] ^ 2 - dy ^ 2)
				span("Hill", math.max(200 - h, hill[1] - w), math.min(200 + h, hill[1] + w), y, hill[4])
			end
		end
	end
	-- The scenery stays inside the lens: nothing here is cut.
	if shows == "Night" then
		local rng = Random.new(7)
		local stars = 0
		while stars < 16 do
			local x, y = rng:NextInteger(20, 380), rng:NextInteger(40, 470)
			if math.abs(x - 200) < lensHalf(y) - 12 then
				stars += 1
				circle(view, "Star", rng:NextInteger(3, 6), x, y, hex("DFF4FF")).BackgroundTransparency = rng:NextNumber(0, 0.4)
			end
		end
		circle(view, "MoonGlow", 140, 265, 175, hex("BFE9FF")).BackgroundTransparency = 0.75
		circle(view, "MoonDisc", 80, 265, 175, hex("EAF7FF"))
		for _, r in { { 160, 22, 100, 540 }, { 235, 22, 64, 540 }, { 190, 84, 14, 440 } } do -- two pillars and a broken lintel
			make("Frame", view, { Name = "Ruin", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(r[1], r[4]), Size = UDim2.fromOffset(r[2], r[3]), BackgroundColor3 = look.hills[1][4], BorderSizePixel = 0 })
		end
	else
		circle(view, "SunGlow", 150, 130, 180, hex("FFF3C4")).BackgroundTransparency = 0.55
		circle(view, "SunDisc", 90, 130, 180, hex("FFF6D6"))
	end
	for i, row in { { 300, 30, 0.55 }, { 200, 20, 0.6 } } do
		make("UIGradient", stroke(circle(view, "Swirl" .. i, row[1], 200, 350), row[2], colour, nil, row[3]), { Transparency = fade(0, 0.5) })
	end
	-- The rim: each circle's own edge, drawn inside it (a stroke grows outward, so inset it).
	for _, row in { { "GlowA", -412.5, 26, colour, 0.25 }, { "GlowB", 0, 26, colour, 0.25 }, { "RimA", -412.5, 7, PORTAL_RIM[own], 0 }, { "RimB", 0, 7, PORTAL_RIM[own], 0 } } do
		local t = row[3]
		local ring = make("Frame", root, { Name = row[1], Position = UDim2.fromOffset(row[2] + t, -56.25 + t), Size = UDim2.fromOffset(812.5 - 2 * t, 812.5 - 2 * t), BackgroundTransparency = 1, ZIndex = 2 })
		make("UICorner", ring, { CornerRadius = UDim.new(0.5, 0) })
		stroke(ring, t, row[4], nil, row[5])
	end
	local burst = circle(root, "Flash", 10, 200, 350, Color3.new(1, 1, 1))
	TweenService:Create(open, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(burst, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(380, 380), BackgroundTransparency = 1 }):Play()
	make("PointLight", part, { Name = "PortalLight", Color = colour, Range = 12, Brightness = 2.5 })
	make("ParticleEmitter", part, {
		Name = "Motes",
		Color = ColorSequence.new(colour, PORTAL_RIM[own]),
		LightEmission = 1,
		Size = NumberSequence.new(0.16, 0),
		Transparency = NumberSequence.new(0.1, 1),
		Lifetime = NumberRange.new(0.8, 1.6),
		Rate = 12,
		Speed = NumberRange.new(0.3, 1.2),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Front,
		Acceleration = if own == "Day" then Vector3.new(0, 2.5, 0) else Vector3.new(0, -0.6, 0), -- embers rise, frost drifts
	})
	table.insert(portalGuis, sg)
end

local function track(inst: Instance)
	if inst:IsA("BasePart") and not worldParts[inst] then
		local partWorld = Shared.partWorld(inst)
		if partWorld ~= "Both" then
			worldParts[inst] = partWorld
			built[inst] = { inst.Transparency, inst.CanTouch }
			Shared.rememberPart(inst)
			if CollectionService:HasTag(inst, "Portal") then
				dressPortal(inst) -- before the effects are collected, so they hide with it
			end
			local model = inst:FindFirstAncestorWhichIsA("Model")
			decor[inst] = model ~= nil and string.find(model.Name, "^Decor_") ~= nil
			for _, child in inst:GetDescendants() do
				if isEffect(child) then
					effects[inst] = effects[inst] or {}
					effects[inst][child] = (child :: any).Enabled
				elseif child:IsA("Decal") then -- Texture is a Decal subclass
					effects[inst] = effects[inst] or {}
					effects[inst][child] = child.Transparency
				end
			end
		end
	end
end
for _, wall in CollectionService:GetTagged("PortalWall") do
	dressLens(wall) -- before tracking, so a world wall's guis hide with it
end
for _, inst in levels:GetDescendants() do
	track(inst)
end

-- Show or hide one part on this client only. CanQuery is left alone (PLAN.md 2.1).
-- During a hint a hidden part is a ghost: see-through but still not solid (PLAN.md showHint).
local collected: { [BasePart]: boolean } = {} -- Star Shard parts this player already owns
local hinting = false
local function setVisible(part: BasePart, on: boolean)
	local ghost = not on and hinting and not collected[part] and not decor[part]
	on = on and not collected[part]
	local original = built[part]
	part.Transparency = if on then original[1] elseif ghost then math.max(original[1], C.HintGhostTransparency) else 1
	part.CanCollide = on and Shared.isSolid(part)
	part.CanTouch = on and original[2]
	for effect, start in effects[part] or {} do
		if effect:IsA("Decal") then
			effect.Transparency = if on then start else 1
		else
			(effect :: any).Enabled = on and start
		end
	end
end

-- Flash, chime and a small camera pulse (art-audio section 5, steps S1 to S3).
local function playSwitchFx(newWorld: string)
	flash.BackgroundColor3 = FLASH_COLOR[newWorld]
	flash.BackgroundTransparency = 0.4
	TweenService:Create(flash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()

	chime[newWorld].TimePosition = 0
	chime[newWorld]:Play()

	local camera = workspace.CurrentCamera
	if camera then
		local out = TweenService:Create(camera, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			FieldOfView = FIELD_OF_VIEW + 6,
		})
		out.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				TweenService
					:Create(camera, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
						FieldOfView = FIELD_OF_VIEW,
					})
					:Play()
			end
		end)
		out:Play()
	end
end

-- Red flash, thunk and a reason shown for 1 second (art-audio section 5, steps D1 to D3).
local deniedCount = 0
local function showDenied(text: string)
	flash.BackgroundColor3 = DENIED_RED
	flash.BackgroundTransparency = 0.6
	TweenService:Create(flash, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()

	sfxDenied.TimePosition = 0
	sfxDenied:Play()

	print("[Denied] " .. text)
	deniedCount += 1
	local mine = deniedCount
	deniedLabel.Text = text
	deniedLabel.TextTransparency = 0
	deniedLabel.Visible = true
	task.delay(0.8, function()
		if mine == deniedCount then
			TweenService:Create(deniedLabel, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		end
	end)
	task.delay(1, function()
		if mine == deniedCount then
			deniedLabel.Visible = false
		end
	end)
end

local world: string? = nil

-- How one other player looks on this screen (PLAN.md 2.10): in my world, normal; in the
-- other world, see-through with an outline in their world's colour. Body colours and
-- clothes are never changed.
local OUTLINE_COLOR = { Day = C.OutlineDay, Night = C.OutlineNight }

local function refreshOutline(other: Player)
	local character = other.Character
	if other == player or not character then
		return
	end
	local otherWorld = other:GetAttribute("World")
	local apart = OUTLINE_COLOR[otherWorld] ~= nil and otherWorld ~= world
	for _, inst in character:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.LocalTransparencyModifier = if apart then C.OtherWorldTransparency else 0
		end
	end
	local outline = character:FindFirstChild("WorldOutline") :: Highlight?
	if apart then
		if not outline then
			outline = Instance.new("Highlight")
			outline.Name = "WorldOutline"
			outline.FillTransparency = 1
			outline.OutlineTransparency = 0
			outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			outline.Parent = character
		end
		outline.OutlineColor = OUTLINE_COLOR[otherWorld]
		-- An Outline cosmetic only tints the inside; the gold or blue outline always stays.
		local tint = Shared.cosmetic("Outline", other:GetAttribute("EqOutline") or "Default")
		outline.FillColor = if tint and tint.color then tint.color else Color3.new(1, 1, 1)
		outline.FillTransparency = if tint and tint.color then 0.8 else 1
	elseif outline then
		outline:Destroy()
	end
end

local function refreshOutlines()
	for _, other in Players:GetPlayers() do
		refreshOutline(other)
	end
end

-- Make this client show `newWorld`. With `animate` the lighting and music glide and the
-- switch effects play; without it everything snaps (first load, or a refused switch).
local function applyWorld(newWorld: string, animate: boolean)
	if newWorld == world then
		return
	end
	world = newWorld

	-- Parts first, then gravity, so a player in the air never sees a half-switched world.
	for part, partWorld in worldParts do
		setVisible(part, partWorld == newWorld)
	end
	styleLens(newWorld) -- M36: brass and amber by Day, pewter and blue-black at Night
	workspace.Gravity = if newWorld == "Day" then C.GravityDay else C.GravityNight

	-- The clock and the sky change at once, under the flash; the rest is tweened.
	local preset = C.Lighting[newWorld]
	Lighting.ClockTime = preset.ClockTime
	skyOf[newWorld].Parent = Lighting
	skyOf[Shared.other(newWorld)].Parent = skies
	-- A zero-length tween, not a plain assignment: it replaces any tween still running
	-- on the same property, so a snap back cannot be overwritten by an older glide.
	for name, object in lit do
		TweenService:Create(object, if animate then LIGHTING_TWEEN else INSTANT, preset[name]):Play()
	end
	for trackWorld, sound in music do
		TweenService:Create(sound, if animate then MUSIC_TWEEN else INSTANT, {
			Volume = if trackWorld == newWorld then C.MusicVolume else 0,
		}):Play()
	end

	refreshOutlines()
	if animate then
		playSwitchFx(newWorld)
	end
	local lens = player.Character and player.Character:FindFirstChild("Portal Gun")
	local core = lens and lens:FindFirstChild("Core")
	if core and core:IsA("BasePart") then
		core.Color = C.PortalColor[newWorld] -- M20: the Lens glows in your world's colour
	end
	print(string.format("[World] %s, gravity %.1f", newWorld, workspace.Gravity))
end

applyWorld("Day", false)

-- World-tagged parts made during play (portals, beams) and cubes that change world (M17) show
-- in their world only. A part whose tags change is put back as built, then tracked again, so
-- it works whichever of the two tag signals comes first.
local function retrack(inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	if worldParts[inst] then
		setVisible(inst, true)
		worldParts[inst], built[inst], effects[inst], decor[inst] = nil, nil, nil, nil
	end
	if inst:IsDescendantOf(workspace) then -- a destroyed part (a redrawn beam) is just forgotten
		track(inst)
		if worldParts[inst] then
			setVisible(inst, worldParts[inst] == world)
		end
	end
end
for _, tag in { "DayOnly", "NightOnly" } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(retrack)
	for _, inst in CollectionService:GetTagged(tag) do -- made before this player joined
		if inst:IsA("BasePart") and not worldParts[inst] then
			track(inst)
			if worldParts[inst] then
				setVisible(inst, worldParts[inst] == world)
			end
		end
	end
	CollectionService:GetInstanceRemovedSignal(tag):Connect(retrack)
end

-- A shard this player owns (the Shards attribute, saved, PLAN.md 5.7) is hidden for them in
-- both worlds. A shard may be a Part or a Model.
local function refreshShards()
	local owned = string.split(player:GetAttribute("Shards") or "", ",")
	for _, shard in CollectionService:GetTagged("StarShard") do
		local mine = table.find(owned, shard:GetAttribute("ShardId")) ~= nil
		local parts = if shard:IsA("BasePart") then { shard } else shard:GetDescendants()
		for _, part in parts do
			if part:IsA("BasePart") and part:IsDescendantOf(levels) then
				if not built[part] then
					built[part] = { part.Transparency, part.CanTouch }
					Shared.rememberPart(part)
				end
				collected[part] = mine
				local partWorld = worldParts[part]
				setVisible(part, partWorld == nil or partWorld == world)
			end
		end
	end
end
refreshShards()
player:GetAttributeChangedSignal("Shards"):Connect(refreshShards)

-- Keep other players' outlines right when they switch, respawn or put on new parts.
local function watchPlayer(other: Player)
	if other == player then
		return
	end
	local function watchCharacter(character: Model)
		refreshOutline(other)
		character.DescendantAdded:Connect(function(inst)
			if inst:IsA("BasePart") then
				refreshOutline(other)
			end
		end)
	end
	for _, name in { "World", "EqOutline" } do
		other:GetAttributeChangedSignal(name):Connect(function()
			refreshOutline(other)
		end)
	end
	other.CharacterAdded:Connect(watchCharacter)
	if other.Character then
		watchCharacter(other.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, other in Players:GetPlayers() do
	watchPlayer(other)
end

-- Both tunes always play, each looping on its own (different tunes since 19 Nov 2026, PLAN.md
-- 2.12); only their volumes change. The first one fades in.
for _, sound in music do
	sound.Looped = true
	sound:Play()
end
music.Day.Volume = 0
TweenService:Create(music.Day, TweenInfo.new(1.5, Enum.EasingStyle.Linear), { Volume = C.MusicVolume }):Play()

-- Where the player last stood on solid ground, and in which world (PLAN.md 2.5). It goes
-- to the server with every switch request, so a solo player's echo is left there.
local lastGroundCFrame: CFrame? = nil
local lastGroundWorld: string? = nil
local function trackGround()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	-- FloorMaterial still names the floor for a few frames after take-off, so the state is
	-- checked too; without it the echo was left 8 studs up (M4Check, 16 Nov 2026).
	local state = humanoid and humanoid:GetState()
	if
		humanoid
		and root
		and humanoid.FloorMaterial ~= Enum.Material.Air
		and state ~= Enum.HumanoidStateType.Jumping
		and state ~= Enum.HumanoidStateType.Freefall
	then
		lastGroundCFrame = (root :: BasePart).CFrame
		lastGroundWorld = world
	end
end
RunService.Heartbeat:Connect(trackGround)

-- The player asks to switch: cause "Key" (E, gamepad Y, touch) or "Jump" (a jump-flip).
-- The client switches at once so it feels instant, then tells the server, which either
-- agrees or refuses (PLAN.md 2.2). In a linked pair the server swaps the partner too.
local lastSwitchTime = -math.huge
local function requestSwitch(cause: string)
	local now = os.clock()
	if now - lastSwitchTime < (if cause == "Jump" then C.JumpFlipCooldown else C.SwitchCooldown) then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	-- The lantern holder cannot switch by key (PLAN.md 2.7). The server refuses it too.
	if ReplicatedStorage:GetAttribute("Phase") == "Lobby" then
		showDenied(DENIED_TEXT.Lobby) -- M29; the server refuses it too
		return
	elseif cause == "Key" and player:GetAttribute("HoldingLantern") then
		showDenied(DENIED_TEXT.Lantern)
		return
	elseif cause == "Key" and player:GetAttribute("HoldingCube") then
		showDenied(DENIED_TEXT.Cube)
		return
	end
	-- Zone rules (PLAN.md 2.8, 2.9), set by the server.
	local mode = player:GetAttribute("SwitchMode")
	if mode == "AutoFlip" then
		showDenied(DENIED_TEXT.Auto)
		return
	elseif mode == "NoSwitch" then
		showDenied(DENIED_TEXT.NoSwitch)
		return
	elseif mode == "JumpFlip" and cause == "Key" then
		showDenied(DENIED_TEXT.JumpOnly)
		return
	end
	local target = Shared.other(world :: string)
	if Shared.wouldBlock((root :: BasePart).CFrame, target) then
		showDenied("Can't switch here") -- the cooldown does not start (PLAN.md 2.3)
		return
	end
	lastSwitchTime = now
	local groundCFrame, groundWorld = lastGroundCFrame, lastGroundWorld -- from before the switch
	applyWorld(target, true)
	requestSwitchRemote:FireServer(cause, groundCFrame, groundWorld)
end

-- The server refused: go back to the world it says we are in.
local function onDenied(reason: string, serverWorld: string)
	applyWorld(serverWorld, false)
	showDenied(DENIED_TEXT[reason] or "Can't switch here")
end
switchDeniedRemote.OnClientEvent:Connect(onDenied)

-- The server changed our world (its answer to a request, or later a respawn or the clock).
-- ponytail: with a ping above the 0.5 s cooldown, the answer to an earlier press can arrive
-- after a later press and flicker the world once. Count unanswered requests if that shows up.
local function onWorldAttr()
	local serverWorld = player:GetAttribute("World")
	if serverWorld == "Day" or serverWorld == "Night" then
		applyWorld(serverWorld, true)
	end
end
player:GetAttributeChangedSignal("World"):Connect(onWorldAttr)

-- M57 (owner, 3 Dec 2026: "switch buttons h"): a phone's round action button wrapped "Switch" as
-- "Switc" / "h". The title stays on one line and shrinks to fit, never above its own size. The
-- button is made a moment after BindAction, and never on a computer, so look for it a few times;
-- a SetPosition made before it existed was sometimes dropped (Switch and View sat on the default
-- ring around Jump, View over it), so the position is set again once it does.
local function setTouchButton(action: string, title: string, position: UDim2)
	ContextActionService:SetTitle(action, title)
	ContextActionService:SetPosition(action, position)
	task.spawn(function()
		for _ = 1, 20 do
			local button = ContextActionService:GetButton(action)
			local label = button and button:FindFirstChild("ActionTitle")
			if label and label:IsA("TextLabel") then
				if not label:FindFirstChildOfClass("UITextSizeConstraint") then
					Instance.new("UITextSizeConstraint", label).MaxTextSize = label.TextSize
				end
				label.TextWrapped = false
				label.TextScaled = true
				ContextActionService:SetPosition(action, position)
				return
			end
			task.wait(0.1)
		end
	end)
end

-- Keyboard E, gamepad Y and a touch button all call the same function.
ContextActionService:BindAction("SwitchWorld", function(_, state)
	if state == Enum.UserInputState.Begin then
		requestSwitch("Key")
	end
end, true, Enum.KeyCode.E, Enum.KeyCode.ButtonY)
setTouchButton("SwitchWorld", "Switch", UDim2.new(1, -200, 1, -150))

-- M57 (owner, 3 Dec 2026: "add sprint button to shift", "allow sprinting in open world levels
-- only"): hold Shift, gamepad L3 or the Sprint button (phones, shown only on the open islands) to
-- run at SprintSpeed; Shared.walkSpeed decides each frame (ground only, C.SprintLevels only).
-- Shift is sunk, so it no longer toggles Roblox's shift lock in third person.
local sprintHeld = false
local function bindSprint()
	local level, phase = ReplicatedStorage:GetAttribute("Level"), ReplicatedStorage:GetAttribute("Phase")
	local island = phase ~= "Lobby" and C.SprintLevels[level] == true
	ContextActionService:BindActionAtPriority("Sprint", function(_, state)
		sprintHeld = state == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Sink
	end, island, Enum.ContextActionPriority.High.Value, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL3)
	if island then
		setTouchButton("Sprint", "Sprint", UDim2.new(1, -270, 1, -190))
	end
end
bindSprint()
ReplicatedStorage:GetAttributeChangedSignal("Level"):Connect(bindSprint)
ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(bindSprint)
RunService.Heartbeat:Connect(function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
		local speed = Shared.walkSpeed(ReplicatedStorage:GetAttribute("Level"), ReplicatedStorage:GetAttribute("Phase"), sprintHeld, grounded)
		if humanoid.WalkSpeed ~= speed then
			humanoid.WalkSpeed = speed
		end
	end
end)

-- Jump-flip (PLAN.md 2.8): while SwitchMode is "JumpFlip", every take-off flips the world.
-- Walking off a ledge is Freefall, not Jumping, so it flips nothing. A blocked flip shows
-- the flash; the jump itself still happens.
local function watchJumps(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Jumping and player:GetAttribute("SwitchMode") == "JumpFlip" then
			requestSwitch("Jump")
		end
	end)
end
player.CharacterAdded:Connect(watchJumps)
if player.Character then
	task.spawn(watchJumps, player.Character)
end

-- M47 (players: R6 jumps look bad): Roblox's R6 Animate shows its jump pose for a fixed 0.3 s
-- after take-off, then the fall pose. Built for Day gravity (rise 0.26 s); a Night jump rises
-- 0.51 s, so an R6 body flails in the fall pose while still going up. For an R6 own character
-- this client plays the same jump animation (from Animate.jump) at Movement priority, over
-- Animate's Core tracks, while the body is in the air and rising, and stops it at the apex, where
-- Animate's fall pose is already playing underneath. Physics untouched, R15 untouched.
-- The Studio check M47Check turns it off with the player attribute TestR6PoseOff.
local function r6AirPose(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	if humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		return
	end
	local animate = character:WaitForChild("Animate", 5)
	local jumpValue = animate and animate:WaitForChild("jump", 5)
	local jumpAnim = jumpValue and jumpValue:FindFirstChildOfClass("Animation")
	local animator = humanoid:WaitForChild("Animator", 5) :: Animator?
	local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if not (jumpAnim and animator and root) then
		return
	end
	local track = animator:LoadAnimation(jumpAnim)
	track.Name = "R6Rise"
	track.Priority = Enum.AnimationPriority.Movement
	track.Looped = true
	local playing = false
	local connection
	connection = RunService.Heartbeat:Connect(function()
		if not character.Parent then
			connection:Disconnect()
			return
		end
		local state = humanoid:GetState()
		local rising = (state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall)
			and root.AssemblyLinearVelocity.Y > 0
			and not player:GetAttribute("TestR6PoseOff")
		if rising ~= playing then
			playing = rising
			if rising then
				track:Play(0.1)
			else
				track:Stop(0.2)
			end
		end
	end)
end
player.CharacterAdded:Connect(r6AirPose)
if player.Character then
	task.spawn(r6AirPose, player.Character)
end

-- The auto-flip clocks (PLAN.md spinClocks): each FlipClock hand turns clockwise, as seen
-- from the dial's front, once every two phases, from where it was built. One second before
-- a flip the hand glows, and a player inside an AutoFlip zone hears one tick.
type Clock = { model: Model, base: CFrame, parts: { [BasePart]: Enum.Material } }
local clocks: { Clock } = {}
for _, model in CollectionService:GetTagged("FlipClock") do
	if model:IsA("Model") and model.PrimaryPart then
		local parts = {}
		for _, inst in model:GetDescendants() do
			if inst:IsA("BasePart") then
				parts[inst] = inst.Material
			end
		end
		table.insert(clocks, { model = model, base = model:GetPivot(), parts = parts })
	end
end
local lastToFlip = math.huge
local function spinClocks()
	local t = workspace:GetServerTimeNow()
	local toFlip = Shared.secondsToFlip(t)
	local glowing = toFlip <= C.FlipWarning
	local angle = (t % (2 * C.FlipInterval)) / (2 * C.FlipInterval) * 360
	for _, clock in clocks do
		-- Turning by a negative angle about the dial's normal (+Z) is clockwise from the front.
		clock.model:PivotTo(clock.base * CFrame.Angles(0, 0, -math.rad(angle)))
		for part, material in clock.parts do
			part.Material = if glowing then Enum.Material.Neon else material
		end
	end
	if toFlip <= C.FlipWarning and lastToFlip > C.FlipWarning and player:GetAttribute("SwitchMode") == "AutoFlip" then
		sfxTick.TimePosition = 0
		sfxTick:Play()
	end
	lastToFlip = toFlip
end
if #clocks > 0 then
	RunService.RenderStepped:Connect(spinClocks)
end

-- M54 ember plates (level-9-cinder-isles.md 4.1): while one counts down (HoldUntil, server
-- time) it blinks and ticks once a second, twice a second in the last 2 s, if you see it.
local emberPlates: { [BasePart]: Color3 } = {}
local emberBeat: { [BasePart]: number } = {}
for _, plate in CollectionService:GetTagged("Plate") do
	local hold = plate:GetAttribute("HoldTime")
	if plate:IsA("BasePart") and typeof(hold) == "number" and hold > 0 then
		emberPlates[plate] = plate.Color
	end
end
if next(emberPlates) then
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		for plate, colour in emberPlates do
			local untilAt = plate:GetAttribute("HoldUntil")
			local left = if typeof(untilAt) == "number" then untilAt - now else 0
			if left > 0 then
				local beat = math.ceil(left * (if left <= 2 then 2 else 1))
				plate.Color = if beat % 2 == 0 then hex("FFE7A8") else colour
				if beat ~= emberBeat[plate] then
					emberBeat[plate] = beat
					if Shared.visibleIn(plate, player:GetAttribute("World") or "Day") then
						sfxTick.TimePosition = 0
						sfxTick:Play()
					end
				end
			elseif emberBeat[plate] then
				emberBeat[plate] = nil
				plate.Color = colour
			end
		end
	end)
end

-- The end of a run (PLAN.md playSunrise): the sun comes up over 4 seconds. The server has
-- already put everyone in Day; applying Day here first means a late World change cannot
-- snap the clock back to 14.5 halfway through.
local function playSunrise()
	applyWorld("Day", true)
	Lighting.ClockTime = 5.5
	TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { ClockTime = 14.5 }):Play()
end
-- M36: the level clear at the Dawn Gate (PLAN.md playGateClear).
local function playGateClear(level: number)
	local folder = levels:FindFirstChild("Level" .. tostring(level))
	local gate = folder and folder:FindFirstChild("DawnGate")
	local dais = gate and gate:FindFirstChild("Gate_Dais")
	if not (folder and dais and dais:IsA("BasePart")) then
		return
	end
	local quick = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, child in folder:GetChildren() do
		if child:IsA("BasePart") and CollectionService:HasTag(child, "Exit") then
			local colour, see = child.Color, child.Transparency
			child.Color, child.Transparency = hex("FFE7A8"), 0.2
			TweenService:Create(child, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Color = colour, Transparency = see }):Play()
			local streaks = child:FindFirstChild("Streaks")
			if streaks and streaks:IsA("ParticleEmitter") then
				streaks:Emit(40)
			end
		end
	end
	local ring = Instance.new("Part")
	ring.Name = "GateRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = hex("FFE7A8")
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Size = Vector3.new(0.2, 2, 2)
	ring.CFrame = dais.CFrame * CFrame.new(0.25, 0, 0) -- the dais's +X is up
	ring.Parent = workspace.CurrentCamera
	TweenService:Create(ring, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, 46, 46), Transparency = 1 }):Play()
	task.delay(1, ring.Destroy, ring)
	local motes = dais:FindFirstChild("Motes")
	if motes and motes:IsA("ParticleEmitter") then
		local speed, spread = motes.Speed, motes.SpreadAngle
		motes.Speed, motes.SpreadAngle = NumberRange.new(6, 12), Vector2.new(70, 70)
		motes:Emit(60)
		motes.Speed, motes.SpreadAngle = speed, spread
	end
	local beam = dais:FindFirstChild("SkyBeam")
	if beam and beam:IsA("Beam") then
		local out = TweenService:Create(beam, quick, { Width0 = 9, Width1 = 16 })
		out.Completed:Once(function()
			TweenService:Create(beam, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Width0 = 2.5, Width1 = 5 }):Play()
		end)
		out:Play()
	end
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0.3
	TweenService:Create(flash, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

notifyRemote.OnClientEvent:Connect(function(kind, data)
	if kind == "RunFinished" then
		playSunrise()
	elseif kind == "LevelComplete" and typeof(data) == "table" and typeof(data.level) == "number" then
		playGateClear(data.level)
	elseif kind == "Portal" and typeof(data) == "table" and typeof(data.speed) == "Vector3" then
		-- Out of a portal (PLAN.md 2.14): this device owns the character, so it sets the speed.
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity = data.speed
		end
	end
end)

-- The portal gun (PLAN.md 2.14, M19, M23). The tool is still called `Lens`. A click (gamepad R2,
-- a tap) shoots at what is under the screen centre (the mouse is locked there in first person; on
-- a touch screen without a mouse, the centre too). The aim skips parts this client has hidden,
-- so it lands where you see. Everything below except the FireServer is cosmetic (M23).
local shootPortalRemote: RemoteEvent = need(remotes, "ShootPortal")
local Debris = game:GetService("Debris")
local GREY = Color3.fromHex("8A8A99")
local GUN_VIEW = CFrame.new(1.6, -1.65, -3.2) * CFrame.Angles(0, math.rad(8), 0) -- turned in toward the crosshair
local gun = { view = nil :: Model?, raise = 0, recoil = 0, swayX = 0, swayY = 0, lastLook = nil :: Vector3?, lastFire = -math.huge, muzzle = Vector3.zero, flash = 0, inspect = nil :: number? }
-- M38: F (gamepad DPadRight) turns the held gun over to look at it, as in a tactical shooter: in
-- to the middle showing its left side, a flip to its right side, then back. Firing or putting the
-- gun away ends it. Keyframes { seconds, offset from GUN_VIEW }, eased between.
local INSPECT = {
	{ 0, CFrame.identity },
	{ 0.45, CFrame.new(-0.9, 0.45, 0.4) * CFrame.Angles(math.rad(10), math.rad(65), math.rad(20)) },
	{ 1.25, CFrame.new(-0.9, 0.5, 0.4) * CFrame.Angles(math.rad(5), math.rad(80), math.rad(28)) },
	{ 1.65, CFrame.new(-1.4, 0.35, 0.3) * CFrame.Angles(math.rad(-10), math.rad(-85), math.rad(-20)) }, -- swung back through forward (165 degrees, not via the camera)
	{ 2.35, CFrame.new(-1.35, 0.3, 0.3) * CFrame.Angles(math.rad(-5), math.rad(-92), math.rad(-25)) },
	{ 2.8, CFrame.identity },
}
local function inspectPose(t: number): CFrame? -- nil once it is over
	for i = 2, #INSPECT do
		local a, b = INSPECT[i - 1], INSPECT[i]
		if t < b[1] then
			return a[2]:Lerp(b[2], TweenService:GetValue((t - a[1]) / (b[1] - a[1]), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		end
	end
	return nil
end
local function inspectGun()
	if gun.view then -- first person with the gun out
		gun.inspect = os.clock()
	end
end

local function sfx(name: string)
	local sound = SoundService:FindFirstChild(name) -- made only once the owner uploads it (M23)
	if sound and sound:IsA("Sound") then
		SoundService:PlayLocalSound(sound)
	end
end

-- First visible part along the screen-centre ray, at most PortalRange away.
local function aimRay(): (Vector3, RaycastResult?)
	local camera = workspace.CurrentCamera
	local size = camera.ViewportSize
	local ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	local params = RaycastParams.new()
	local skip: { Instance } = { player.Character :: Instance, camera }
	params.FilterType = Enum.RaycastFilterType.Exclude
	for _ = 1, 8 do
		params.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(ray.Origin, ray.Direction * C.PortalRange, params)
		if not hit then
			break
		end
		local part = hit.Instance
		if part:IsA("BasePart") and (part.Transparency >= 1 or part.LocalTransparencyModifier >= 1) and not part.CanCollide then
			table.insert(skip, part) -- hidden by this client (2.1) or an invisible zone
		else
			return hit.Position, hit
		end
	end
	return ray.Origin + ray.Direction * C.PortalRange, nil
end

local function impact(at: Vector3, colour: Color3, count: number)
	local spot = Instance.new("Part")
	spot.Name = "Impact"
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
	spot.Transparency = 1
	spot.Size = Vector3.one * 0.2
	spot.Position = at
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(colour)
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.35, 0)
	sparks.Lifetime = NumberRange.new(0.25, 0.5)
	sparks.Speed = NumberRange.new(8, 16)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 4
	sparks.Enabled = false
	sparks.Parent = spot
	spot.Parent = workspace.CurrentCamera
	sparks:Emit(count)
	Debris:AddItem(spot, 1)
end

local function fire()
	local now = os.clock()
	if now - gun.lastFire < C.PortalCooldown then
		return -- the server would refuse it too (Portals.shoot)
	end
	gun.lastFire = now
	gun.inspect = nil
	local aim, hit = aimRay()
	shootPortalRemote:FireServer(aim)
	-- Cosmetic guess of the server's answer (2.14): a lens wall face that is near vertical.
	local sticks = hit ~= nil and CollectionService:HasTag(hit.Instance, "PortalWall") and math.abs(hit.Normal.Y) < 0.3
	local colour = C.PortalColor[world]
	gun.recoil = 1
	gun.flash = 0.06
	sfx("SfxGunFire")
	local view = gun.view
	local handle = view and view:FindFirstChild("Handle") :: BasePart?
	local real = player.Character and player.Character:FindFirstChild("Portal Gun")
	local realHandle = real and real:FindFirstChild("Handle") :: BasePart?
	local from = if handle then handle.CFrame * gun.muzzle elseif realHandle then realHandle.Position else workspace.CurrentCamera.CFrame.Position
	-- M31: the Shot effect; M32: a worn Mythic gun fires its own
	Shared.drawBolt(from, aim, colour, Shared.firedShot(player:GetAttribute("EqGun"), player:GetAttribute("EqShot")), function()
		if sticks then
			impact(aim, colour, 20)
			sfx("SfxPortalOpen")
		else
			impact(aim, GREY, 8)
			sfx("SfxGunDenied")
		end
	end)
end

local mouse = player:GetMouse()
local function watchLens(character: Model)
	mouse.TargetFilter = character -- aim past your own body
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child.Name == "Portal Gun" then
			gun.raise = 1 -- every equip raises the gun into view
			if not child:GetAttribute("Wired") then
				child:SetAttribute("Wired", true)
				child.Activated:Connect(fire)
			end
		end
	end)
end
player.CharacterAdded:Connect(watchLens)
if player.Character then
	watchLens(player.Character)
end

-- M36, each frame: light the lens wall under the crosshair while the gun is held, sweep the
-- lenses, turn the portal swirls and the gates' keystones and rune rings.
local spinners: { { any } } = {}
for _, folder in levels:GetChildren() do
	local gate = folder:FindFirstChild("DawnGate")
	for _, row in { { "Gate_Keystone", "KeyGui", 40 }, { "Gate_Dais", "RuneGui", -8 } } do
		local holder = gate and gate:FindFirstChild(row[1])
		local sg = holder and holder:FindFirstChild(row[2])
		local spin = sg and sg:FindFirstChild("Spin")
		if spin then
			table.insert(spinners, { spin, row[3] })
		end
	end
end
local function lightWall(wall: BasePart?)
	if wall == litWall then
		return
	end
	local old = litWall
	litWall = wall
	for _, sg in lensGuis do
		if sg.Parent == old or sg.Parent == wall then
			paint(sg, world :: string, sg.Parent == wall)
		end
	end
end
RunService.RenderStepped:Connect(function()
	local held = player.Character and player.Character:FindFirstChild("Portal Gun")
	local wall: BasePart? = nil
	if held and held:IsA("Tool") then
		local _, hit = aimRay()
		if hit and CollectionService:HasTag(hit.Instance, "PortalWall") then
			wall = hit.Instance :: BasePart
		end
	end
	lightWall(wall)
	local now = os.clock()
	for i, sg in lensGuis do
		local t = ((now + i * 0.7) % 5.5) / 5.5
		local x = if t < 0.55 then -0.3 + 1.6 * TweenService:GetValue(t / 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut) else 1.3
		(sg :: any).Sweep.Position = UDim2.fromScale(x, 0.5)
	end
	for i = #portalGuis, 1, -1 do
		local sg = portalGuis[i]
		if sg:IsDescendantOf(workspace) then
			local view = (sg :: any).Root.View
			view.Swirl1.Rotation = now * 90 % 360
			view.Swirl2.Rotation = -now * 140 % 360
		else
			table.remove(portalGuis, i) -- the portal was shot again or the level reset
		end
	end
	for _, row in spinners do
		row[1].Rotation = now * row[2] % 360
	end
end)

-- Owner, 24 Nov 2026: "allow the user to switch between fpp and tpp modes". V (gamepad R3)
-- toggles first person (M19, the default) and an over-the-shoulder third person. Third person is
-- Roblox's own camera (Classic, zoom held at 11, the Humanoid's CameraOffset on the right
-- shoulder; it turns with the mouse or right stick and stops short of walls itself), with the
-- mouse locked on the crosshair and the body turned to the view.
-- M43b (owner, 27 Nov 2026: "im in tpp mode and cant control camera even by homding right
-- click"): third person used to drive a Scriptable camera, and Studio kept the mouse locked for the
-- Custom camera of first person but not for it, so third person is a Custom camera too.
-- M57: Shift is the sprint key and is sunk, so it no longer toggles Roblox's shift lock; the
-- choice is not saved.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterPlayer = game:GetService("StarterPlayer")
local SHOULDER = Vector3.new(2, 1.5, 0) -- Humanoid.CameraOffset in third person: right and up
local ZOOM = 11 -- studs behind the shoulder
local view3 = { on = false, relock = false }
-- Roblox's first-person transparency leaves the body hidden (1) and only re-applies on a change,
-- so this client shows the body in third person and hides it again on the way back.
local function bodyHidden(hidden: boolean)
	for _, p in (player.Character and player.Character:GetDescendants() or {}) do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end
local function setThirdPerson(on: boolean)
	view3.on = on
	bodyHidden(not on)
	if on then
		player.CameraMaxZoomDistance = ZOOM -- max first, so min never passes it
		player.CameraMinZoomDistance = ZOOM
		player.CameraMode = Enum.CameraMode.Classic
	else
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		player.CameraMinZoomDistance = StarterPlayer.CameraMinZoomDistance
		player.CameraMaxZoomDistance = StarterPlayer.CameraMaxZoomDistance
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = not on
		humanoid.CameraOffset = if on then SHOULDER else Vector3.zero
	end
	view3.relock = true
end
ContextActionService:BindAction("ToggleView", function(_, state)
	if state == Enum.UserInputState.Begin then
		setThirdPerson(not view3.on)
	end
end, true, Enum.KeyCode.V, Enum.KeyCode.ButtonR3)
setTouchButton("ToggleView", "View", UDim2.new(1, -270, 1, -110))
-- M43 (owner, 26 Nov 2026: "sometimes the camera gets locked in tpp and i gotta switch back out
-- in fpp and hold right click to unlock camera"): the engine lets go of the mouse when the window
-- loses focus or the Roblox menu opens, and a MouseBehavior written with the same value every
-- frame never asks for it back. So after either one, and on every V, the mouse is let go for one
-- frame (`relock`) and the lock is taken again; in both views.
UserInputService.WindowFocused:Connect(function()
	view3.relock = true
end)
GuiService.MenuClosed:Connect(function()
	view3.relock = true
end)
player.CharacterAdded:Connect(function(character)
	if view3.on then
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.AutoRotate = false
		humanoid.CameraOffset = SHOULDER
	end
end)
RunService:BindToRenderStep("ThirdPerson", Enum.RenderPriority.Camera.Value + 1, function()
	if view3.relock then
		view3.relock = false
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default -- this frame only (M43)
			return
		end
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (view3.on and root) then
		return
	end
	-- the Menu or Finish screen shows the pointer (HUDClient), otherwise it stays on the crosshair
	local free = UserInputService.MouseIconEnabled
	UserInputService.MouseBehavior = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	local _, yaw = workspace.CurrentCamera.CFrame:ToOrientation()
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
end)

-- M19 and M23: in first person a held tool hangs below the view, so while the gun is held this
-- client hides the real tool and draws a copy of it (`Camera.LensView`, anchored, not
-- queryable) at the bottom right of the camera, with raise, sway, bob, recoil and a muzzle flash.
-- Others still see the real tool in your hand.
RunService:BindToRenderStep("LensView", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local character = player.Character
	local lens = character and character:FindFirstChild("Portal Gun")
	local camera = workspace.CurrentCamera
	-- third person shows the real gun in your hand (ThirdPerson, above)
	-- M30b: the Inspect copy (HUDClient) takes the screen while the player attribute Inspecting is set
	if view3.on or player:GetAttribute("Inspecting") or not (character and lens and lens:IsA("Tool") and lens:FindFirstChild("Handle")) then
		gun.inspect = nil
		if gun.view then
			gun.view:Destroy()
			gun.view = nil
		end
		return
	end
	if not gun.view or gun.view.Parent == nil then
		local copy = Instance.new("Model")
		copy.Name = "LensView"
		for _, p in lens:GetChildren() do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c:ClearAllChildren()
				c.Anchored = true
				c.CanQuery = false
				c.CastShadow = false
				c.Parent = copy
			end
		end
		copy.PrimaryPart = copy:FindFirstChild("Handle") :: BasePart
		local skinMuzzle = Shared.dressGun(copy, player:GetAttribute("EqGun")) -- M30: the clones lost the skin's particles
		local muzzle = (lens :: any).Handle:FindFirstChild("Muzzle")
		-- M32: a Mythic model has its own muzzle
		gun.muzzle = skinMuzzle or if muzzle and muzzle:IsA("Attachment") then muzzle.Position else Vector3.new(0, 0.85, -2)
		local flash = Instance.new("Part")
		flash.Name = "Flash"
		flash.Shape = Enum.PartType.Ball
		flash.Size = Vector3.one * 0.45
		flash.Material = Enum.Material.Neon
		flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CanTouch, flash.CastShadow = true, false, false, false, false
		local light = Instance.new("PointLight")
		light.Range = 10
		light.Brightness = 3
		light.Parent = flash
		flash.Parent = copy
		copy.Parent = camera
		gun.view = copy
	end
	for _, p in lens:GetDescendants() do -- M32: the SkinModel too
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		end
	end
	local view = gun.view :: Model
	local colour = C.PortalColor[world]
	local core = view:FindFirstChild("Core")
	if core and core:IsA("BasePart") then
		core.Color = colour
	end
	-- sway: lag the turn by a spring, at most 4 degrees
	local look = camera.CFrame.LookVector
	if gun.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(gun.lastLook)
		gun.swayX = math.clamp(gun.swayX + d.X * 0.6, -math.rad(4), math.rad(4))
		gun.swayY = math.clamp(gun.swayY + d.Y * 0.6, -math.rad(4), math.rad(4))
	end
	gun.lastLook = look
	local settle = math.exp(-12 * dt)
	gun.swayX *= settle
	gun.swayY *= settle
	-- bob while walking on the ground: 0.05 studs at 2 steps per second
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local walking = humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.1 and humanoid.FloorMaterial ~= Enum.Material.Air
	local bob = if walking then 0.05 * math.sin(os.clock() * 2 * math.pi * 2) else 0
	gun.raise = math.max(0, gun.raise - dt / 0.25)
	gun.recoil = math.max(0, gun.recoil - dt / 0.2)
	local offset = CFrame.new(0, bob - gun.raise, 0.3 * gun.recoil) * CFrame.Angles(math.rad(5) * gun.recoil + gun.swayY, gun.swayX, 0)
	local pose = gun.inspect and inspectPose(os.clock() - gun.inspect)
	if not pose then
		gun.inspect = nil
	end
	view:PivotTo(camera.CFrame * GUN_VIEW * (pose or CFrame.identity) * offset)
	local flash = view:FindFirstChild("Flash") :: BasePart
	gun.flash = math.max(0, gun.flash - dt)
	flash.Color = colour
	flash.Transparency = if gun.flash > 0 then 0 else 1
	local light = flash:FindFirstChildOfClass("PointLight") :: PointLight
	light.Color = colour
	light.Enabled = gun.flash > 0
	flash.CFrame = (view.PrimaryPart :: BasePart).CFrame * CFrame.new(gun.muzzle)
end)

ContextActionService:BindAction("InspectGun", function(_, state)
	if state == Enum.UserInputState.Begin then
		inspectGun()
	end
end, false, Enum.KeyCode.F, Enum.KeyCode.DPadRight)

-- M30: a new gun skin rebuilds the view; GunPrism parts (any player's gun) cycle the rainbow.
player:GetAttributeChangedSignal("EqGun"):Connect(function()
	if gun.view then
		gun.view:Destroy()
		gun.view = nil
	end
end)
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local colour = Color3.fromHSV(now * 0.25 % 1, 0.75, 1)
	for _, part in CollectionService:GetTagged("GunPrism") do
		if part:IsA("BasePart") then
			part.Color = colour
		end
	end
	-- M30b: GunCycle parts blend through their skin's `cycle` colours, one a second.
	for _, part in CollectionService:GetTagged("GunCycle") do
		local item = part:IsA("BasePart") and Shared.cosmetic("Gun", part:GetAttribute("CycleSkin") or "")
		if item and item.cycle then
			local count = #item.cycle
			local at = now % count
			local from = math.floor(at)
			part.Color = item.cycle[from + 1]:Lerp(item.cycle[(from + 1) % count + 1], at - from)
		end
	end
	-- M32: Mythic model parts that float and turn, on any gun or copy (Shared.skinPose): a tool's
	-- part by its SkinWeld, an anchored copy's by its CFrame.
	for _, part in CollectionService:GetTagged("SkinAnim") do
		local handle = part.Parent and part.Parent.Parent and part.Parent.Parent:FindFirstChild("Handle")
		if part:IsA("BasePart") and handle and handle:IsA("BasePart") then
			local pose = Shared.skinPose(part:GetAttribute("Rest"), part:GetAttribute("SpinPivot"), part:GetAttribute("Spin"), part:GetAttribute("Bob"), part:GetAttribute("Phase") or 0, now)
			local weld = part:FindFirstChild("SkinWeld")
			if weld and weld:IsA("Weld") then
				weld.C0 = pose
			else
				part.CFrame = handle.CFrame * pose
			end
		end
	end
end)

-- A hint (PLAN.md showHint): for `seconds` the other world's parts show as ghosts. A switch
-- during the hint keeps it right, because setVisible checks `hinting`. HUDClient fires HintNow.
local hintCount = 0
local function showHint(seconds: number)
	hintCount += 1
	local mine = hintCount
	local function redraw()
		for part, partWorld in worldParts do
			setVisible(part, partWorld == world)
		end
	end
	hinting = true
	redraw()
	task.delay(seconds, function()
		if mine == hintCount then
			hinting = false
			redraw()
		end
	end)
end
local hintNow: BindableEvent = need(hud, "HintNow")
hintNow.Event:Connect(showHint)

-- Studio only, for testing.
if RunService:IsStudio() then
	-- Test hook: changing this attribute acts like pressing E (src/tools/M2Check.luau uses it).
	player:GetAttributeChangedSignal("TestSwitch"):Connect(function()
		requestSwitch("Key")
	end)
	-- M36Check: plays a level's clear at its Dawn Gate.
	player:GetAttributeChangedSignal("TestGateClear"):Connect(function()
		playGateClear(player:GetAttribute("TestGateClear") or 0)
	end)
	-- M38Check: acts like pressing F.
	player:GetAttributeChangedSignal("TestInspect"):Connect(inspectGun)

	-- Jump meter: prints every jump, for the rulers in PLAN.md 3.1 and milestone M8.
	local jump: { root: BasePart, from: Vector3, time: number, world: string, peakY: number }? = nil

	local function watch(character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		local root = character:WaitForChild("HumanoidRootPart") :: BasePart
		humanoid.StateChanged:Connect(function(_, state)
			if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
				if not jump then
					jump = {
						root = root,
						from = root.Position,
						time = os.clock(),
						world = world :: string,
						peakY = root.Position.Y,
					}
				end
			elseif jump and (state == Enum.HumanoidStateType.Landed or state == Enum.HumanoidStateType.Dead) then
				local airTime = os.clock() - jump.time
				if state == Enum.HumanoidStateType.Landed and airTime > 0.2 then
					local position = root.Position
					print(
						string.format(
							"[Jump] %s -> %s  height %.2f  air %.2f s  distance %.2f  landed %+.2f",
							jump.world,
							world :: string,
							jump.peakY - jump.from.Y,
							airTime,
							((position - jump.from) * Vector3.new(1, 0, 1)).Magnitude,
							position.Y - jump.from.Y
						)
					)
				end
				jump = nil
			end
		end)
	end

	RunService.Heartbeat:Connect(function()
		if jump then
			jump.peakY = math.max(jump.peakY, jump.root.Position.Y)
		end
	end)
	if player.Character then
		watch(player.Character)
	end
	player.CharacterAdded:Connect(watch)
end
