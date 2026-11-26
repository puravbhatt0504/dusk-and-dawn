-- InstallSkinMeshes (PLAN.md M33), written by src/tools/make_mythics.py: do not edit by hand.
-- After File > Import 3D of assets/models/mythic_<key>.obj (units studs, one Model each, left in
-- Workspace), paste into the Command Bar (Edit mode). Each Model becomes
-- ReplicatedStorage.SkinMeshes.<GunId>: its MeshParts anchored, coloured, with attribute Rest
-- (the CFrame from the Handle, found from the Origin and Muzzle markers, which are then removed)
-- and, for moving pieces, Spin, Bob, Phase and SpinPivot. Prints one [Install] line per gun.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPEC = {
	GunCrown = { model = "mythic_crown", muzzle = Vector3.new(0.0000, 1.1000, -2.9875), parts = {
			Lacquer = { colour = "1B1712", material = "Metal", transparency = 0.0, anim = nil },
			Grip = { colour = "221B14", material = "SmoothPlastic", transparency = 0.0, anim = nil },
			Gold = { colour = "FFC21A", material = "Metal", transparency = 0.0, anim = nil },
			Seam = { colour = "FFD24A", material = "Neon", transparency = 0.0, anim = nil },
			Ruby = { colour = "FF2E4D", material = "Neon", transparency = 0.0, anim = nil },
			Crown = { colour = "FFD24A", material = "Metal", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 60.0000, 0.0000), bob = Vector3.new(0.0000, 0.0600, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 1.9500, 0.2000) } },
			CrownGems = { colour = "FF2E4D", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 60.0000, 0.0000), bob = Vector3.new(0.0000, 0.0600, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 1.9500, 0.2000) } },
		} },
	GunStarforged = { model = "mythic_starforged", muzzle = Vector3.new(0.0000, 0.0000, -3.3875), parts = {
			Navy = { colour = "1C3A7E", material = "SmoothPlastic", transparency = 0.0, anim = nil },
			Gold = { colour = "FFC21A", material = "Metal", transparency = 0.0, anim = nil },
			Orb = { colour = "4B8BFF", material = "Neon", transparency = 0.0, anim = nil },
			Glow = { colour = "8FD0FF", material = "Neon", transparency = 0.0, anim = nil },
			Star = { colour = "FFFFFF", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 120.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.0000, -3.3875) } },
			StarGold = { colour = "FFD24A", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 120.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.0000, -3.3875) } },
			Orbit = { colour = "FFE9A8", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, -240.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.0000, -3.3875) } },
		} },
	GunPrism = { model = "mythic_prism", muzzle = Vector3.new(0.0000, 0.9125, -3.1250), parts = {
			Spine = { colour = "D8E0EA", material = "Metal", transparency = 0.0, anim = nil },
			Crystal = { colour = "D6F0FF", material = "Glass", transparency = 0.55, anim = nil },
			CoreRear = { colour = "FFB89A", material = "Neon", transparency = 0.2, anim = nil },
			Spec1 = { colour = "FF4D4D", material = "Neon", transparency = 0.0, anim = nil },
			Spec2 = { colour = "FF9A2A", material = "Neon", transparency = 0.0, anim = nil },
			Spec3 = { colour = "FFE066", material = "Neon", transparency = 0.0, anim = nil },
			Spec4 = { colour = "3EFFB0", material = "Neon", transparency = 0.0, anim = nil },
			Spec5 = { colour = "5CE1E6", material = "Neon", transparency = 0.0, anim = nil },
			Spec6 = { colour = "4B9BFF", material = "Neon", transparency = 0.0, anim = nil },
			Prism = { colour = "FFFFFF", material = "Glass", transparency = 0.1, anim = { spin = Vector3.new(0.0000, 90.0000, 0.0000), bob = Vector3.new(0.0000, 0.0500, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.8750, -1.0000) } },
			PrismCore = { colour = "FFE08A", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 90.0000, 0.0000), bob = Vector3.new(0.0000, 0.0500, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.8750, -1.0000) } },
			Beam = { colour = "FFFFFF", material = "Neon", transparency = 0.0, anim = nil },
		} },
	GunVoid = { model = "mythic_void", muzzle = Vector3.new(0.0000, 0.9500, -3.3750), parts = {
			PlateRear = { colour = "1A1418", material = "Metal", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0400), phase = 0, pivot = nil } },
			LightRear = { colour = "FF2E4D", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0400), phase = 0, pivot = nil } },
			PlateFront = { colour = "1A1418", material = "Metal", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, -0.0400), phase = 0, pivot = nil } },
			LightFront = { colour = "FF2E4D", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, -0.0400), phase = 0, pivot = nil } },
			Grip = { colour = "1A1418", material = "Metal", transparency = 0.0, anim = nil },
			LightGrip = { colour = "FF2E4D", material = "Neon", transparency = 0.0, anim = nil },
			ArcUp = { colour = "1A1418", material = "Metal", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 0.0000), bob = Vector3.new(0.0000, 0.0400, 0.0000), phase = 0, pivot = nil } },
			ArcDown = { colour = "1A1418", material = "Metal", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 0.0000), bob = Vector3.new(0.0000, -0.0400, 0.0000), phase = 0, pivot = nil } },
			Hole = { colour = "000000", material = "Neon", transparency = 0.0, anim = nil },
			Disc = { colour = "FF2E4D", material = "Neon", transparency = 0.15, anim = nil },
			DiscHot = { colour = "FFB020", material = "Neon", transparency = 0.0, anim = nil },
			Sparks = { colour = "FFB020", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 200.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.9250, -1.1000) } },
		} },
	GunSolarFlare = { model = "mythic_solar", muzzle = Vector3.new(0.0000, 0.9250, -3.2750), parts = {
			Ceramic = { colour = "F3EEE6", material = "SmoothPlastic", transparency = 0.0, anim = nil },
			Enamel = { colour = "FF7A1A", material = "SmoothPlastic", transparency = 0.0, anim = nil },
			Gold = { colour = "FFC21A", material = "Metal", transparency = 0.0, anim = nil },
			Fins = { colour = "2A1A10", material = "SmoothPlastic", transparency = 0.0, anim = nil },
			FinGlow = { colour = "FF8A1F", material = "Neon", transparency = 0.0, anim = nil },
			Sun = { colour = "FFB020", material = "Neon", transparency = 0.0, anim = nil },
			Flare = { colour = "FFF2B0", material = "Neon", transparency = 0.1, anim = nil },
			Gyro = { colour = "FFD24A", material = "Metal", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 90.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.9500, -0.3000) } },
			GyroGlow = { colour = "FFE9A8", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, -60.0000, 0.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.9500, -0.3000) } },
		} },
	GunEclipse = { model = "mythic_eclipse", muzzle = Vector3.new(0.0000, 0.7875, -3.1125), parts = {
			Blade = { colour = "141414", material = "Metal", transparency = 0.0, anim = nil },
			Gold = { colour = "FFC21A", material = "Metal", transparency = 0.0, anim = nil },
			Edge = { colour = "FFD24A", material = "Neon", transparency = 0.0, anim = nil },
			Moon = { colour = "000000", material = "Neon", transparency = 0.0, anim = nil },
			Corona = { colour = "FFC21A", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 40.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.7875, -3.1125) } },
			Flash = { colour = "FFFFFF", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 0.0000, 40.0000), bob = Vector3.new(0.0000, 0.0000, 0.0000), phase = 0, pivot = Vector3.new(0.0000, 0.7875, -3.1125) } },
			Halo = { colour = "FFC21A", material = "Neon", transparency = 0.8, anim = nil },
			Shard1 = { colour = "FFD24A", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 60.0000, 0.0000), bob = Vector3.new(0.0000, 0.0500, 0.0000), phase = 2, pivot = nil } },
			Shard2 = { colour = "FFD24A", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 60.0000, 0.0000), bob = Vector3.new(0.0000, 0.0500, 0.0000), phase = 4, pivot = nil } },
			Shard3 = { colour = "FFD24A", material = "Neon", transparency = 0.0, anim = { spin = Vector3.new(0.0000, 60.0000, 0.0000), bob = Vector3.new(0.0000, 0.0500, 0.0000), phase = 6, pivot = nil } },
		} },
}
local store = ReplicatedStorage:FindFirstChild("SkinMeshes") or Instance.new("Folder")
store.Name = "SkinMeshes"
store.Parent = ReplicatedStorage
for gunId, spec in SPEC do
	local model = workspace:FindFirstChild(spec.model, true)
	if not model then
		print("[Install] SkinMeshes " .. gunId .. ": no " .. spec.model .. " in Workspace, skipped")
		continue
	end
	local origin, muzzle = model:FindFirstChild("Origin", true), model:FindFirstChild("Muzzle", true)
	assert(origin and muzzle, gunId .. ": the Origin and Muzzle markers are missing")
	-- the importer may turn the model round (M23 did): pick the turn that puts the muzzle in front
	local fix = CFrame.new()
	if (origin.CFrame:ToObjectSpace(muzzle.CFrame).Position - spec.muzzle).Magnitude > 0.05 then
		fix = CFrame.Angles(0, math.pi, 0)
	end
	local miss = (fix * origin.CFrame:ToObjectSpace(muzzle.CFrame)).Position - spec.muzzle
	assert(miss.Magnitude < 0.05, gunId .. ": the muzzle marker is " .. tostring(miss) .. " off after the turn")
	local old = store:FindFirstChild(gunId)
	if old then
		old:Destroy()
	end
	local out = Instance.new("Model")
	out.Name = gunId
	local count = 0
	for name, part in spec.parts do
		local mesh = model:FindFirstChild(name, true)
		assert(mesh and mesh:IsA("MeshPart"), gunId .. ": no MeshPart " .. name)
		mesh.Color = Color3.fromHex(part.colour)
		mesh.Material = (Enum.Material :: any)[part.material]
		mesh.Transparency = part.transparency
		mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow, mesh.Massless = true, false, false, false, false, true
		mesh:SetAttribute("Rest", fix * origin.CFrame:ToObjectSpace(mesh.CFrame))
		if part.anim then
			mesh:SetAttribute("Spin", part.anim.spin)
			mesh:SetAttribute("Bob", part.anim.bob)
			mesh:SetAttribute("Phase", part.anim.phase)
			mesh:SetAttribute("SpinPivot", part.anim.pivot or mesh:GetAttribute("Rest").Position)
		end
		mesh.Parent = out
		count += 1
	end
	out.Parent = store
	model:Destroy()
	print(string.format("[Install] SkinMeshes %s: %d MeshParts%s", gunId, count, if fix == CFrame.new() then "" else ", turned round"))
end
