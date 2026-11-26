-- InstallLanternMesh (PLAN.md M39), written by src/tools/make_lantern.py: do not edit by hand.
-- After File > Import 3D of assets/models/lantern_keeper.obj or lantern_extras.obj (M41) (units
-- studs, one Model, left in Workspace), paste into the Command Bar (Edit mode). The Model becomes
-- ReplicatedStorage.SkinMeshes.Lantern or .LanternExtras: its MeshParts anchored, coloured, with
-- attribute Rest (the CFrame from the lantern's Body centre, found from the Origin and Muzzle
-- markers, which are then removed). Then the four looks are built from those (M41). Prints one
-- [Install] line per model and per look.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPEC = {
	Lantern = { model = "lantern_keeper", muzzle = Vector3.new(0.0000, 0.0000, -0.5000), parts = {
			Brass = { colour = "F2B53A", material = "Metal", transparency = 0.0, anim = nil },
			Copper = { colour = "E07A2E", material = "Metal", transparency = 0.0, anim = nil },
			Glass = { colour = "FFE2A0", material = "Glass", transparency = 0.35, anim = nil },
			Flame = { colour = "FFC94A", material = "Neon", transparency = 0.0, anim = nil },
		} },
	LanternExtras = { model = "lantern_extras", muzzle = Vector3.new(0.0000, 0.0000, -0.5000), parts = {
			Petals = { colour = "F2B53A", material = "SmoothPlastic", transparency = 0.0, anim = nil },
			Gears = { colour = "E07A2E", material = "Metal", transparency = 0.0, anim = nil },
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

-- M41: the four Lantern looks, copies of SkinMeshes.Lantern's MeshParts recoloured (a part not
-- named keeps the Keeper's look) plus one MeshPart of SkinMeshes.LanternExtras. Copies, so no upload.
local LOOKS = {
	LanternMoonglass = { extra = nil, parts = { Brass = { colour = "E8F0FF", material = "Metal", transparency = 0 }, Copper = { colour = "4DA3FF", material = "Metal", transparency = 0 }, Glass = { colour = "E8F0FF", material = "Glass", transparency = 0.3 }, Flame = { colour = "5CE1E6", material = "Neon", transparency = 0 } } },
	LanternPaper = { extra = nil, parts = { Brass = { colour = "E07A2E", material = "Wood", transparency = 0 }, Copper = { colour = "E07A2E", material = "Wood", transparency = 0 }, Glass = { colour = "FFF4D6", material = "Fabric", transparency = 0.2 } } },
	LanternSunflower = { extra = "Petals", parts = { Copper = { colour = "E07A2E", material = "SmoothPlastic", transparency = 0 } } },
	LanternClockwork = { extra = "Gears", parts = { Copper = { colour = "F2B53A", material = "Metal", transparency = 0 } } },
}
local base, extras = store:FindFirstChild("Lantern"), store:FindFirstChild("LanternExtras")
assert(base, "no SkinMeshes.Lantern: import lantern_keeper.obj first")
for id, look in LOOKS do
	local out = Instance.new("Model")
	out.Name = id
	for _, mesh in base:GetChildren() do
		local part = mesh:Clone()
		local p = look.parts[part.Name]
		if p then
			part.Color, part.Material, part.Transparency = Color3.fromHex(p.colour), (Enum.Material :: any)[p.material], p.transparency
		end
		part.Parent = out
	end
	if look.extra then
		local extra = extras and extras:FindFirstChild(look.extra)
		assert(extra, id .. ": no SkinMeshes.LanternExtras." .. look.extra .. ": import lantern_extras.obj first")
		extra:Clone().Parent = out
	end
	local old = store:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	out.Parent = store
	print(string.format("[Install] SkinMeshes %s: %d MeshParts", id, #out:GetChildren()))
end
