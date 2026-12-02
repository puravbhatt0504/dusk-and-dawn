-- M24Check (PLAN.md M24, 2.16): paste into the Command Bar after BuildLevels and BuildDecor
-- (edit mode, or Play before any seal is opened). Prints PASS or FAIL per line, then "done".
-- ponytail: "each site solved by script" needs the server (plates, receivers); it is left to
-- the owner's walk-through. Add it as a TestSolve remote if a site breaks unnoticed.
local CollectionService = game:GetService("CollectionService")
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M24Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

local levels = workspace:WaitForChild("Levels")
for _, n in { 5, 6 } do
	local f = levels:FindFirstChild("Level" .. n)
	if not f then
		report("Level" .. n, false, "no folder (run BuildLevels)")
		continue
	end
	local O = Vector3.new((n - 1) * 600, 0, 0)
	local tag = "Level" .. n .. " "

	-- 1. Every part inside the box, anchored unless a cube; at most 1500 parts.
	local count, outside, loose = 0, {}, {}
	for _, p in f:GetDescendants() do
		if p:IsA("BasePart") then
			count += 1
			local r = p.Position - O
			if r.X < -40 or r.X > 440 or r.Z < -280 or r.Z > 280 then
				table.insert(outside, p.Name)
			end
			if not p.Anchored and not CollectionService:HasTag(p, "Cube") then
				table.insert(loose, p.Name)
			end
		end
	end
	report(tag .. "box", #outside == 0, "outside: " .. (if #outside == 0 then "none" else table.concat(outside, ", ", 1, math.min(#outside, 8))))
	report(tag .. "anchored", #loose == 0, "loose: " .. (if #loose == 0 then "none" else table.concat(loose, ", ", 1, math.min(#loose, 8))))
	report(tag .. "parts", count <= 1500, count .. " parts (at most 1500)")

	-- 2. Ground cover: a 10-stud grid of rays from y 200; terrain or any non-hazard part counts.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = CollectionService:GetTagged("Hazard")
	params.IgnoreWater = true
	local hits, rays = 0, 0
	for x = -35, 435, 10 do
		for z = -275, 275, 10 do
			rays += 1
			local hit = workspace:Raycast(O + Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
			if hit and hit.Position.Y > -50 then -- above KillY (M24d beaches lie below it)
				hits += 1
			end
		end
	end
	report(tag .. "ground", hits / rays >= 0.4, string.format("%.0f %% of %d rays hit ground (at least 40)", hits / rays * 100, rays))

	-- 3. Site pads: AnyOrder, the farthest two at least 250 apart.
	local pads, far, noAny = {}, 0, {}
	for order = 1, 3 do
		local pad = f:FindFirstChild("CP" .. order .. "_Pad")
		if pad then
			table.insert(pads, pad.Position)
			if pad:GetAttribute("AnyOrder") ~= true then
				table.insert(noAny, pad.Name)
			end
		else
			table.insert(noAny, "CP" .. order .. "_Pad missing")
		end
	end
	for i = 1, #pads do
		for j = i + 1, #pads do
			far = math.max(far, (pads[i] - pads[j]).Magnitude)
		end
	end
	report(tag .. "site pads", #noAny == 0 and far >= 250, string.format("farthest %.0f apart (at least 250), not AnyOrder: %s", far, if #noAny == 0 then "none" else table.concat(noAny, ", ")))

	-- 4. Each seal: a plate or receiver with its Signal, a latched beacon and gate on it.
	for _, x in { "A", "B", "C" } do
		local signal = "L" .. n .. "_Seal" .. x
		local presser = false
		for _, t in { "Plate", "LaserReceiver" } do
			for _, p in CollectionService:GetTagged(t) do
				presser = presser or (p:IsDescendantOf(f) and p:GetAttribute("Signal") == signal)
			end
		end
		local beacon, gate = f:FindFirstChild("Beacon_" .. x), f:FindFirstChild("SealGate_" .. x)
		local function latched(p)
			return p ~= nil and CollectionService:HasTag(p, "Mover") and p:GetAttribute("Signal") == signal and p:GetAttribute("Latch") == true
		end
		report(tag .. "seal " .. x, presser and latched(beacon) and latched(gate), string.format("%s: presser %s, beacon %s, gate %s", signal, tostring(presser), tostring(latched(beacon)), tostring(latched(gate))))
	end

	-- 5. The exit path is blocked while the gates are shut: a ray along the bridge hits a gate.
	-- M42: along Bridge_Exit's long axis, from 3 short of its start (Level 5: x 369 to 419 at z -24).
	-- M54: Levels 5 and 6 have the vault now; its Pass_Floor runs along its own x axis.
	local along = RaycastParams.new()
	along.FilterType = Enum.RaycastFilterType.Include
	along.FilterDescendantsInstances = { f }
	local bridge = f:FindFirstChild("Pass_Floor") or f:FindFirstChild("Bridge_Exit")
	local axis = if bridge and bridge.Name == "Pass_Floor" then bridge.CFrame.RightVector
		elseif bridge and bridge.Size.Z > bridge.Size.X then bridge.CFrame.LookVector
		else Vector3.xAxis
	local half = if bridge then math.max(bridge.Size.X, bridge.Size.Z) / 2 else 0
	local start = if bridge then Vector3.new(bridge.Position.X, O.Y + 4, bridge.Position.Z) - axis * (half + 3) else O
	local hit = bridge and workspace:Raycast(start, axis * 50, along)
	report(tag .. "exit blocked", hit ~= nil and string.find(hit.Instance.Name, "^SealGate_") ~= nil, "ray along the bridge hits " .. (if hit then hit.Instance.Name else "nothing"))
end
print(string.format("[M24Check] done: %d failed", failed))
