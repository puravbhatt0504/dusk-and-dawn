-- M46Check (PLAN.md M46): press Play (1 player), then paste the whole file into the Command Bar
-- (it runs on the client). The Hall of Fame: the grant on a fake player's data with the
-- reporter's UserId, the same through the server (Studio-only TestRewards "hof"), and the board.
-- Prints one PASS or FAIL line per check, then "done". A few seconds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local test = ReplicatedStorage.Remotes.TestRewards
local ID, DAYS = 9269848466, 30 * 86400

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M46Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, tostring(detail)))
end

local ok, problem = pcall(Shared.selfTest)
report("Shared.selfTest", ok, problem or "hallOfFameGrant, hallOfFameText")

-- A fake player with that UserId: 30 days on the first join, nothing on the second.
local now = os.time()
local fake = { vipUntil = 0 }
local first = Shared.hallOfFameGrant(fake, ID, now)
local after = fake.vipUntil
local second = Shared.hallOfFameGrant(fake, ID, now + 60)
report("fake player: first join", first and after == now + DAYS and fake.hofVip == true, string.format("given %s, VipUntil - now %d", tostring(first), after - now))
report("fake player: second join unchanged", not second and fake.vipUntil == after, string.format("given %s, VipUntil %d", tostring(second), fake.vipUntil))
fake = { vipUntil = now + 5 * 86400 }
Shared.hallOfFameGrant(fake, ID, now)
report("fake player with VIP left: extends from its end", fake.vipUntil == now + 5 * 86400 + DAYS, fake.vipUntil - now)
fake = { vipUntil = 0 }
report("another UserId (synodaj, 1413106060): nothing", not Shared.hallOfFameGrant(fake, 1413106060, now) and fake.vipUntil == 0, fake.vipUntil)

-- The server: this player's data granted as that UserId, then again.
test:InvokeServer("vip", -1)
local given, untilA = test:InvokeServer("hof", ID, true)
local again, untilB = test:InvokeServer("hof", ID)
local server = workspace:GetServerTimeNow()
report("server: granted once", given == true and math.abs(untilA - server - DAYS) < 5 and again == false and untilB == untilA,
	string.format("%s then %s, left %.0f s, VipUntil %s -> %s", tostring(given), tostring(again), untilA - server, tostring(untilA), tostring(untilB)))
test:InvokeServer("vip", -1)

-- The skin (Part B): granted once with the VIP, never to another id, dressed, never sold.
local function owns()
	return table.find(string.split(player:GetAttribute("GunSkins") or "", ","), "GunSoundcheck") ~= nil
end
local function settle()
	task.wait(0.3) -- attributes replicate
end
test:InvokeServer("hof", 1413106060, true)
settle()
report("skin: another id does not own it", not owns(), player:GetAttribute("GunSkins"))
test:InvokeServer("hof", ID, true)
settle()
local skinsAfter = player:GetAttribute("GunSkins")
report("skin: first join owns it", owns(), skinsAfter)
test:InvokeServer("hof", ID)
settle()
report("skin: second join unchanged", owns() and player:GetAttribute("GunSkins") == skinsAfter, player:GetAttribute("GunSkins"))
test:InvokeServer("vip", -1)
test:InvokeServer("hof", 1413106060, true) -- Studio saves are real: drop the skin and both hof flags again
local function gun()
	return player.Backpack:FindFirstChild("Portal Gun") or (player.Character and player.Character:FindFirstChild("Portal Gun"))
end
if not gun() then -- the lobby gives no gun; Level 0 does
	ReplicatedStorage.Remotes.TestGoToLevel:FireServer(0)
	task.wait(3)
end
local tool = gun()
if tool then
	local copy = tool:Clone()
	Shared.dressGun(copy, "GunSoundcheck")
	local bits, barrel, core = copy:FindFirstChild("SkinBits"), copy:FindFirstChild("Barrel"), copy:FindFirstChild("Core")
	local count = if bits then #bits:GetChildren() else 0
	local barrelHex = if barrel then barrel.Color:ToHex():upper() else "none"
	local coreHex = if core then core.Color:ToHex():upper() else "none"
	report("skin: dressed", count == 8 and barrelHex == "111216" and barrel.Material == Enum.Material.Glass and coreHex == "FF9CBC",
		string.format("bits %d, barrel %s, core %s", count, barrelHex, coreHex))
	copy:Destroy()
else
	report("skin: dressed", false, "no Portal Gun in the Backpack or character")
end
local sold = Shared.rentPrice("GunSoundcheck") ~= nil
for i = 0, 1000 do
	for _, crate in { "Gun", "Spark" } do -- anything but "Spark" is the Gun crate
		sold = sold or Shared.rollCrate(i / 1000, crate) == "GunSoundcheck"
	end
end
report("skin: not sold", not sold, "rollCrate 0..1 both crates, rentPrice")

-- The board (GameServer writes it every BoardRefresh seconds).
local list = workspace:FindFirstChild("Boards") and workspace.Boards:FindFirstChild("HallOfFameBoard")
list = list and list:FindFirstChild("List", true)
local t = os.clock()
while list and string.find(list.Text, "Syniodaj", 1, true) == nil and os.clock() - t < Shared.C.BoardRefresh + 2 do
	task.wait(0.5)
end
local text = if list then list.Text else "no HallOfFameBoard.List"
report("board lists the entry", list ~= nil and string.find(text, "Hall of Fame\nSyniodaj  Found the Level 5 exit exploit", 1, true) == 1, text)

print(string.format("[M46Check] done: %d failed", failed))
