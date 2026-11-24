-- M28Check (PLAN.md M28): paste into the Command Bar after BuildLevels and BuildDecor (edit mode).
-- Fails on z-fighting: two visible block Parts that can show in the same world, top faces at the
-- same height (within 0.02), overlapping from above, different colour or material, and no third
-- part covering the overlap. Movers are checked at rest and at their end pose.
-- ponytail: block Parts turned only by multiples of 90 degrees about Y; meshes, balls and side faces are not checked.
local CS = game:GetService("CollectionService")
local failed = 0
local function world(p) -- decor carries its world tag on the Decor_Day / Decor_Night model
	while p and p ~= workspace do
		if CS:HasTag(p, "DayOnly") then
			return "D"
		elseif CS:HasTag(p, "NightOnly") then
			return "N"
		end
		p = p.Parent
	end
	return "B"
end
-- {lo, hi} world box for a pose, or nil when the pose is not a quarter turn about Y.
local function box(size, cf)
	local look = cf.LookVector
	if math.abs(look.Y) > 1e-3 or math.abs(cf.UpVector.Y - 1) > 1e-3 or math.abs(look.X * look.Z) > 1e-3 then
		return nil
	end
	local s = if math.abs(look.X) > 0.5 then Vector3.new(size.Z, size.Y, size.X) else size
	return { cf.Position - s / 2, cf.Position + s / 2 }
end
for _, lvl in workspace.Levels:GetChildren() do
	local items = {}
	for _, p in lvl:GetDescendants() do
		if p:IsA("Part") and p.Shape == Enum.PartType.Block and p.Transparency < 0.5 then
			local poses = { p.CFrame }
			local offset = p:GetAttribute("MoveOffset")
			if CS:HasTag(p, "Mover") and offset then
				table.insert(poses, (p.CFrame + offset) * CFrame.Angles(0, math.rad(p:GetAttribute("TurnDegrees") or 0), 0))
			end
			for k, cf in poses do
				local b = box(p.Size, cf)
				if b then
					table.insert(items, { p = p, lo = b[1], hi = b[2], w = world(p), pose = k })
				end
			end
		end
	end
	local c = 0
	for i = 1, #items do
		local a = items[i]
		for j = i + 1, #items do
			local b = items[j]
			local x0, x1 = math.max(a.lo.X, b.lo.X), math.min(a.hi.X, b.hi.X)
			local z0, z1 = math.max(a.lo.Z, b.lo.Z), math.min(a.hi.Z, b.hi.Z)
			if a.p ~= b.p and (a.w == b.w or a.w == "B" or b.w == "B") and math.abs(a.hi.Y - b.hi.Y) < 0.02 and x1 - x0 > 0.1 and z1 - z0 > 0.1
				and (a.p.Color ~= b.p.Color or a.p.Material ~= b.p.Material) then
				local covered = false
				for _, q in items do
					if q ~= a and q ~= b and (q.w == "B" or q.w == a.w or q.w == b.w) and q.lo.Y <= a.hi.Y + 0.02 and q.hi.Y > a.hi.Y + 0.1
						and q.lo.X <= x0 and q.hi.X >= x1 and q.lo.Z <= z0 and q.hi.Z >= z1 then
						covered = true
						break
					end
				end
				if not covered then
					c += 1
					failed += 1
					print(string.format("[M28Check] FAIL  %s %s(%s pose %d) | %s(%s pose %d) top %.2f, overlap %.1f x %.1f",
						lvl.Name, a.p.Name, a.w, a.pose, b.p.Name, b.w, b.pose, a.hi.Y, x1 - x0, z1 - z0))
				end
			end
		end
	end
	print(string.format("[M28Check] %s  %s  %d flush pairs, %d poses", if c == 0 then "PASS" else "FAIL", lvl.Name, c, #items))
end
print(string.format("[M28Check] done: %d failed", failed))
