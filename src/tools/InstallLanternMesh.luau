-- InstallLanternMesh (PLAN.md M39), written by src/tools/make_lantern.py: do not edit by hand.
-- After File > Import 3D of assets/models/lantern_keeper.obj (units studs, one Model, left in
-- Workspace), paste into the Command Bar (Edit mode). The Model becomes
-- ReplicatedStorage.SkinMeshes.Lantern: its MeshParts anchored, coloured, with attribute Rest
-- (the CFrame from the lantern's Body centre, found from the Origin and Muzzle markers, which are
-- then removed). Prints one [Install] line.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPEC = {
	Lantern = { model = "lantern_keeper", muzzle = Vector3.new(0.0000, 0.0000, -0.5000), parts = {
			Brass = { colour = "F2B53A", material = "Metal", transparency = 0.0, anim = nil },
			Copper = { colour = "E07A2E", material = "Metal", transparency = 0.0, anim = nil },
			Glass = { colour = "FFE2A0", material = "Glass", transparency = 0.35, anim = nil },
			Flame = { colour = "FFC94A", material = "Neon", transparency = 0.0, anim = nil },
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
