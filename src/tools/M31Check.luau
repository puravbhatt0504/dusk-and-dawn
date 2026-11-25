-- M31Check (PLAN.md M31): press Play (1 player, a fresh Play: it grants items), then paste the
-- whole file into the Command Bar (it runs on the client). Login track, play Sparks, the Spark
-- Crate, the wheel, invite and ad spins, the Shot slot and the Rewards page. Prints one PASS or
-- FAIL line per check, then "done". About 30 seconds. Uses the Studio-only TestRewards, TestBuy
-- and TestMenu/TestPreview hooks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local test = remotes.TestRewards
local menu = player.PlayerGui.HUD.Menu

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M31Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end
local function waitFor(check, seconds)
	local t = os.clock()
	while not check() and os.clock() - t < seconds do
		task.wait(0.1)
	end
	return check()
end
local function same(a: Color3, b: Color3)
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
end
local function owns(id)
	return table.find(string.split(player:GetAttribute("GunSkins") or "", ","), id) ~= nil
end
local function attr(name)
	return player:GetAttribute(name) or 0
end
local function settle()
	task.wait(0.3) -- attributes replicate
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "Spark rolls, odds, loginStep, loginReward, rollWheel, sparksCapped")
waitFor(function()
	return player:GetAttribute("Streak") ~= nil
end, 8)

-- Login track.
local day, kind, id = test:InvokeServer("login", -1, 6)
settle()
local item = id and Shared.crateItem(id)
report("day 7 gives a Rare or Epic Portal skin", day == 7 and kind == "skin" and item ~= nil and item.source == nil and Shared.cosmetic("Gun", id) ~= nil
	and (item.rarity == "Rare" or item.rarity == "Epic") and owns(id), string.format("day %s, %s, %s", tostring(day), tostring(kind), tostring(id)))
day, kind, id = test:InvokeServer("login", -1, 13)
settle()
item = id and Shared.crateItem(id)
report("day 14 gives a Rare or Epic Spark effect", day == 14 and kind == "shot" and item ~= nil and item.source == "spark" and Shared.cosmetic("Shot", id) ~= nil
	and (item.rarity == "Rare" or item.rarity == "Epic") and owns(id), string.format("day %s, %s, %s", tostring(day), tostring(kind), tostring(id)))
day, kind, id = test:InvokeServer("login", -1, 20)
settle()
report("day 21 gives Dawnbreaker", day == 21 and kind == "exclusive" and id == "GunDawnbreaker" and owns("GunDawnbreaker"), string.format("day %s, %s, %s", tostring(day), tostring(kind), tostring(id)))
local sparks = attr("Sparks")
day, kind = test:InvokeServer("login", -1, 21)
settle()
report("after day 21 the cycle restarts, +40 Sparks", day == 1 and kind == "sparks" and attr("Sparks") == sparks + 40, string.format("day %s, %s, Sparks %d -> %d", tostring(day), tostring(kind), sparks, attr("Sparks")))
sparks = attr("Sparks")
day, kind = test:InvokeServer("login", 0, 5)
settle()
report("same day: nothing given", day == 5 and kind == nil and attr("Sparks") == sparks and attr("Streak") == 5, string.format("day %s, %s, Sparks %d", tostring(day), tostring(kind), attr("Sparks")))
day = test:InvokeServer("login", -2, 9)
report("a missed day resets to 1", day == 1, "day " .. tostring(day))

-- Play Sparks, capped.
local left = attr("PlaySparksLeft")
local got = test:InvokeServer("play", 1000)
local after = test:InvokeServer("play", 30)
settle()
report("play Sparks stop at the cap", got == left and after == 0 and attr("PlaySparksLeft") == 0, string.format("left %d, got %s, then %s, PlaySparksLeft %d", left, tostring(got), tostring(after), attr("PlaySparksLeft")))

-- The Spark Crate.
test:InvokeServer("sparks", 120)
local ember = test:InvokeServer("spark", 0)
test:InvokeServer("sparks", 120)
local star = test:InvokeServer("spark", 0.99)
settle()
local sparksLeft = attr("Sparks")
local refused = test:InvokeServer("spark", 0)
report("Spark Crate: Ember, Starforged, then refused at 0", ember == "ShotEmber" and star == "GunStarforged" and owns("GunStarforged") and sparksLeft == 0 and refused == nil,
	string.format("%s, %s, Sparks %d, then %s", tostring(ember), tostring(star), sparksLeft, tostring(refused)))

-- The wheel.
local spinsBefore = attr("Spins")
sparks = attr("Sparks")
local index, prize = test:InvokeServer("spin", 0)
settle()
report("free spin: segment 1, +15 Sparks", index == 1 and attr("Sparks") == sparks + 15 and player:GetAttribute("FreeSpin") == false,
	string.format("segment %s (%s), Sparks %d -> %d, FreeSpin %s", tostring(index), if prize then prize.text else "-", sparks, attr("Sparks"), tostring(player:GetAttribute("FreeSpin"))))
index = test:InvokeServer("spin", 0)
report("no spin left: refused", spinsBefore == 0 and index == nil, string.format("banked %d, second spin %s", spinsBefore, tostring(index)))

test:InvokeServer("invitee", 1)
settle()
local spinsInvite = attr("Spins")
index, prize = test:InvokeServer("spin", 0.9995)
settle()
report("invitee spin, then the ECLIPSE jackpot", spinsInvite == 1 and index == 8 and (owns("GunEclipse") or owns("ShotEclipse")),
	string.format("Spins %d, segment %s (%s), Eclipse gun %s shot %s", spinsInvite, tostring(index), if prize then prize.text else "-", tostring(owns("GunEclipse")), tostring(owns("ShotEclipse"))))

local given = 0
for _ = 1, 6 do
	given += if test:InvokeServer("inviter") then 1 else 0
end
settle()
report("invite spins: 5 a day", given == 5 and attr("Spins") == 5, string.format("%d given, Spins %d", given, attr("Spins")))

local stamp = tostring(os.time()) .. "_" .. math.random(1, 1e6)
local decision = remotes.TestBuy:InvokeServer("AdSpin", "ad_" .. stamp)
settle()
report("ad receipt: +1 spin", string.find(decision, "PurchaseGranted") ~= nil and attr("Spins") == 6, decision .. ", Spins " .. attr("Spins"))

-- The Shot slot.
remotes.Equip:FireServer("Shot", "ShotEmber")
local equipped = waitFor(function()
	return player:GetAttribute("EqShot") == "ShotEmber"
end, 3)
local camera = workspace.CurrentCamera
local from = camera.CFrame.Position + camera.CFrame.LookVector * 3
Shared.drawBolt(from, from + camera.CFrame.LookVector * 60, Color3.new(1, 1, 1), "ShotEmber", function() end)
local trailOk = false
for _, child in camera:GetChildren() do
	local trail = child.Name == "Bolt" and child:FindFirstChildOfClass("Trail")
	if trail and same(trail.Color.Keypoints[1].Value, Shared.cosmetic("Shot", "ShotEmber").trail[1]) then
		trailOk = true
	end
end
report("ShotEmber worn and drawn", equipped and trailOk, string.format("EqShot %s, Ember trail %s", tostring(player:GetAttribute("EqShot")), tostring(trailOk)))

-- M31b: a Mythic finish has an aura and a glow; Eclipse shots throw lightning, Supernova rings.
local gunCopy = ReplicatedStorage.GunPreview:Clone()
Shared.dressGun(gunCopy, "GunEclipse")
local aura, glow = 0, 0
for _, child in gunCopy:GetDescendants() do
	aura += if child.Name == "SkinAura" then 1 else 0
	glow += if child.Name == "SkinGlow" and child:IsA("PointLight") then 1 else 0
end
gunCopy:Destroy()
report("Eclipse finish: aura and glow", aura == 1 and glow == 1, string.format("SkinAura %d, SkinGlow %d", aura, glow))
local seen = {}
local watch = camera.ChildAdded:Connect(function(child)
	seen[child.Name] = (seen[child.Name] or 0) + 1
end)
Shared.drawBolt(from, from + camera.CFrame.LookVector * 60, Color3.new(1, 1, 1), "ShotEclipse", function() end)
Shared.drawBolt(from, from + camera.CFrame.LookVector * 60, Color3.new(1, 1, 1), "ShotSupernova", function() end)
task.wait(0.4)
watch:Disconnect()
report("Eclipse arcs, Supernova rings and bursts", (seen.BoltArc or 0) >= 6 and (seen.BoltFlare or 0) >= 4,
	string.format("BoltArc %d, BoltFlare %d", seen.BoltArc or 0, seen.BoltFlare or 0))

-- The Rewards page.
task.wait(5) -- the last spin's wheel and reel finish
menu.Reel.Visible = false
player:SetAttribute("TestMenu", "Rewards")
task.wait(0.4)
local page = menu.Rewards
local cells, segments = 0, 0
for n = 1, 21 do
	cells += if page.LoginCard:FindFirstChild("Day" .. n) then 1 else 0
end
for n = 1, 8 do
	segments += if page.Wheel:FindFirstChild("Segment" .. n) then 1 else 0
end
report("Rewards page: 21 days, 8 segments, Day 1 rimmed", page.Visible and cells == 21 and segments == 8 and string.find(page.LoginCard.LoginTitle.Text, "Day 1 of 21") ~= nil
	and same(page.LoginCard.Day1.BackgroundColor3, Color3.fromHex("F2B53A")),
	string.format("visible %s, %d cells, %d segments, \"%s\"", tostring(page.Visible), cells, segments, page.LoginCard.LoginTitle.Text))

local served = nil
local conn = remotes.Notify.OnClientEvent:Connect(function(kindOf, data)
	if kindOf == "Wheel" then
		served = data.text
	end
end)
page.WheelResult.Text = ""
remotes.SpinWheel:FireServer()
local shown = waitFor(function()
	return served ~= nil and page.WheelResult.Text == served
end, 6)
conn:Disconnect()
report("the wheel stops on the prize", shown, string.format("served \"%s\", shown \"%s\", Spins %d", tostring(served), page.WheelResult.Text, attr("Spins")))

player:SetAttribute("TestMenu", "Wardrobe")
task.wait(0.3)
player:SetAttribute("TestPreview", "ShotSupernova")
task.wait(0.3)
local viewport = menu.Wardrobe.List.GunPreview
local gun = viewport:FindFirstChildOfClass("Model")
local note = viewport.PreviewNote.Text
report("locked Supernova previews its streak", string.find(note, "Supernova") ~= nil and string.find(note, "Spark Crate") ~= nil and gun ~= nil and gun:FindFirstChild("Streak") ~= nil and viewport.GetButton.Visible,
	string.format("note \"%s\", streak %s, Get %s", note, tostring(gun ~= nil and gun:FindFirstChild("Streak") ~= nil), tostring(viewport.GetButton.Visible)))
player:SetAttribute("TestPreview", "Default")
player:SetAttribute("TestMenu", "Close")

-- The longest hint fits inside the toast (owner: hint boxes "not filling up the hints").
local longest = ""
for level = 1, 7 do
	for order = 0, 13 do
		for _, mode in { "Solo", "Duo" } do
			local text = Shared.hintText(level, order, mode)
			longest = if #text > #longest then text else longest
		end
	end
end
local toast = player.PlayerGui.HUD.Toast
local oldText, oldVisible = toast.Text, toast.Visible
toast.Text = longest
toast.Visible = true
task.wait(0.2)
report("the longest hint fits the toast", toast.TextWrapped and toast.TextFits and toast.TextBounds.X <= toast.AbsoluteSize.X,
	string.format("%d chars, TextFits %s, box %dx%d", #longest, tostring(toast.TextFits), toast.AbsoluteSize.X, toast.AbsoluteSize.Y))
toast.Text, toast.Visible = oldText, oldVisible
print(string.format("[M31Check] done: %d failed", failed))
