-- M26Check (PLAN.md M26): paste into the Command Bar after BuildLevels (edit mode). Each island
-- site needs a world switch on a world-only part and a portal trip. Prints PASS or FAIL per line.
-- ponytail: checks the pieces are there and in the right world, not that a player solves them
-- (the M24 ponytail stands; the owner plays them).
local CollectionService = game:GetService("CollectionService")
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M26Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function world(p)
	return if p and CollectionService:HasTag(p, "DayOnly") then "Day" elseif p and CollectionService:HasTag(p, "NightOnly") then "Night" else "Both"
end

local levels = workspace:WaitForChild("Levels")
local five, six = levels:FindFirstChild("Level5"), levels:FindFirstChild("Level6")
if not (five and six) then
	report("folders", false, "Level5 or Level6 missing (run BuildLevels)")
	return
end
local function get(f, name)
	return f:FindFirstChild(name, true)
end

-- L5 A: the Day lookout over the Night stack.
local deck, seal = get(five, "Lookout_A"), get(five, "PlateSeal_A")
report("L5 A lookout", deck and world(deck) == "Day" and math.abs(deck.Position.Y + deck.Size.Y / 2 - 10) < 0.1 and world(seal) == "Day"
	and (seal.Position - deck.Position).Magnitude < 6 and world(get(five, "Stack_A")) == "Night",
	string.format("deck %s, plate %s, stack %s", world(deck), world(seal), world(get(five, "Stack_A"))))

-- L5 B: the Day pen round the Day cube.
local pen, cube = true, get(five, "Cube_B")
for _, name in { "PenN_B", "PenS_B", "PenW_B", "PenE_B" } do
	local w = get(five, name)
	pen = pen and w ~= nil and world(w) == "Day" and w.Size.Y >= 11
end
local inside = cube and cube.Position.X > 254 + 2400 and cube.Position.X < 274 + 2400 and cube.Position.Z > 94 and cube.Position.Z < 114
report("L5 B pen", pen and inside and world(cube) == "Day" and world(get(five, "Panel_B_Near")) == "Day", "walls Day and 11+ tall, cube inside and Day, B_Near panel Day")

-- L5 C: the Day shutter in the beam, the Night stones and plate.
local shutter, panel, recv = get(five, "Shutter_C"), get(five, "Panel_C_Out"), get(five, "Receiver_C")
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { shutter, recv }
local hit = panel and workspace:Raycast(panel.Position, panel.CFrame.LookVector * 60, params)
report("L5 C shutter", shutter and world(shutter) == "Day" and shutter:GetAttribute("Signal") == "L5_ShutterC" and hit and hit.Instance == shutter,
	"beam from C_Out hits " .. (if hit then hit.Instance.Name else "nothing"))
local stones = true
for _, name in { "Stone1_C", "Stone2_C", "Islet_C", "PlateShutter_C" } do
	stones = stones and world(get(five, name)) == "Night"
end
report("L5 C stones", stones, "Stone1_C, Stone2_C, Islet_C, PlateShutter_C all Night")

-- L6 (M42, Frost Isles): the world pieces of the floes and each site.
local function worlds(names)
	local ok, seen = true, {}
	for name, want in names do
		ok = ok and world(get(six, name)) == want
		table.insert(seen, name .. " " .. world(get(six, name)))
	end
	table.sort(seen)
	return ok, table.concat(seen, ", ")
end
report("L6 A wall", worlds({ Panel_A_Low = "Day", PlateSeal_A = "Night" }))
report("L6 floes", worlds({ Floe1 = "Day", Floe2 = "Night", Floe3 = "Day", ShardFloe1 = "Night", ShardFloe2 = "Day" }))
local beam6 = get(six, "Sweeper_Watcher_B") and get(six, "Sweeper_Watcher_B"):FindFirstChild("Beam")
local hazardOk = beam6 ~= nil and CollectionService:HasTag(beam6, "Hazard")
local watchOk, watchSeen = worlds({ PlateSeal_B = "Day" })
report("L6 B watcher", hazardOk and world(beam6) == "Day" and watchOk, string.format("Beam %s, Hazard %s, %s", world(beam6), tostring(hazardOk), watchSeen))
report("L6 C lamps", worlds({ Emitter_C_Night = "Night", Emitter_C_Day = "Day", Receiver_C_Night = "Night", Receiver_C_Day = "Day" }))

-- Every seal presser has a world piece (DayOnly or NightOnly, not itself) within 120 studs
-- (a site is at most 120 across, 2.16).
for _, f in { five, six } do
	for _, p in f:GetDescendants() do
		local signal = p:IsA("BasePart") and p:GetAttribute("Signal")
		if signal and string.find(signal, "_Seal") and (CollectionService:HasTag(p, "Plate") or CollectionService:HasTag(p, "LaserReceiver")) then
			local near = false
			for _, q in f:GetDescendants() do
				if q ~= p and q:IsA("BasePart") and world(q) ~= "Both" and (q.Position - p.Position).Magnitude <= 120 then
					near = true
					break
				end
			end
			report(f.Name .. " " .. p.Name .. " world piece", near, signal)
		end
	end
end
print(string.format("[M26Check] done: %d failed", failed))
