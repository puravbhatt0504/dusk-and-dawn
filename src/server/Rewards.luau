-- Rewards (ModuleScript) -> ServerScriptService.Rewards
-- Milestone M31: login track, Sparks, the Spark Crate, the wheel, ad and invite spins.
-- Contract: PLAN.md M31. Days are UTC day numbers, os.time() // 86400.
-- Player attributes: Sparks, Streak, FreeSpin, Spins, PlaySparksLeft, AdSpinsLeft, VipUntil (M34).
-- M34 VIP: 30 days (M51: bought with gems, Shop.buyWithGems); a VIP has a gold tag over the
-- head and a second free spin each day.
-- ponytail: the login reward and the free spin follow the day the player joined; someone
-- playing across UTC midnight gets the new day on their next join.

local AdService = game:GetService("AdService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C
local Data = require(script.Parent:WaitForChild("Data"))
local Shop = require(script.Parent:WaitForChild("Shop"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local notify = remotes:WaitForChild("Notify") :: RemoteEvent

local Rewards = {}

local function today(): number
	return os.time() // 86400
end

local function nameOf(id: string): string
	local item = Shared.crateItem(id)
	return if item then item.name or id else id
end

local function isVip(data: { [string]: any }): boolean
	return data.vipUntil > os.time()
end

-- M34: a VIP's character wears the gold VipTag (a badge over the name) instead of Roblox's
-- own name; it comes off once VIP has ended.
-- ponytail: an ending is noticed at the next refresh or spawn, not to the second.
function Rewards.vipTag(player: Player)
	local data = Data.get(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not head or not humanoid then
		return
	end
	local tag = head:FindFirstChild("VipTag")
	if not isVip(data) then
		if tag then
			tag:Destroy()
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		end
		return
	elseif tag then
		return
	end
	tag = Instance.new("BillboardGui")
	tag.Name = "VipTag"
	tag.Size = UDim2.new(0, 220, 0, 50)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 120
	tag.LightInfluence = 0
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.new(0.5, 0, 0, 0)
	badge.Size = UDim2.new(0, 44, 0, 20)
	badge.BackgroundColor3 = Color3.fromHex("F2B53A")
	badge.TextColor3 = Color3.fromHex("15171C")
	badge.Font = Enum.Font.GothamBlack
	badge.TextSize = 14
	badge.Text = "VIP"
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)
	badge.Parent = tag
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.Position = UDim2.new(0, 0, 0, 22)
	name.Size = UDim2.new(1, 0, 0, 26)
	name.BackgroundTransparency = 1
	name.TextColor3 = Color3.fromHex("FFD24A")
	name.Font = Enum.Font.GothamBold
	name.TextSize = 20
	name.Text = player.DisplayName
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("15171C")
	stroke.Thickness = 1.5
	stroke.Parent = name
	name.Parent = tag
	tag.Parent = head
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
end

-- The attributes the Rewards page reads.
function Rewards.refresh(player: Player)
	local data = Data.get(player)
	if not data or not player.Parent then
		return
	end
	local t = today()
	if Shared.ownsAll(player.UserId) then -- M56: the owner is always VIP (topped up to VipDays left)
		data.vipUntil = math.max(data.vipUntil, os.time() + C.VipDays * 86400)
	end
	player:SetAttribute("Sparks", data.sparks)
	player:SetAttribute("Streak", data.streak)
	player:SetAttribute("VipUntil", data.vipUntil)
	player:SetAttribute("FreeSpin", data.freeSpinDay ~= t or (isVip(data) and data.vipSpinDay ~= t))
	Rewards.vipTag(player)
	player:SetAttribute("Spins", data.spins)
	player:SetAttribute("PlaySparksLeft", C.PlaySparksCap - (if data.playDay == t then data.playSparks else 0))
	player:SetAttribute("AdSpinsLeft", C.AdSpinsPerDay - (if data.adDay == t then data.adCount else 0))
	Shop.refreshSkins(player)
end

-- A random item of this slot, tier list and source that the player does not own, or nil.
local function unowned(player: Player, slot: string, tiers: { string }, source: string?): string?
	local list = {}
	for _, item in Shared.Cosmetics[slot] do
		if item.rarity and table.find(tiers, item.rarity) and item.source == source and not Shop.ownsSkin(player, item.id) then
			table.insert(list, item.id)
		end
	end
	return if #list > 0 then list[math.random(#list)] else nil
end

-- One of these ids the player does not own (picked evenly), or nil.
local function oneOf(player: Player, ids: { string }): string?
	local list = {}
	for _, id in ids do
		if not Shop.ownsSkin(player, id) then
			table.insert(list, id)
		end
	end
	return if #list > 0 then list[math.random(#list)] else nil
end

-- Steps the login track. Returns the day, the reward kind (nil when today was counted
-- already) and the item id given, if any.
function Rewards.login(player: Player): (number, string?, string?)
	local data = Data.get(player) :: any
	local streak, newDay = Shared.loginStep(data.lastLoginDay, data.streak, today())
	data.streak, data.lastLoginDay = streak, today()
	if not newDay then
		Rewards.refresh(player)
		return streak, nil, nil
	end
	local kind = Shared.loginReward(streak)
	local id = nil
	if kind == "skin" then
		id = unowned(player, "Gun", { "Rare", "Epic" }, nil)
	elseif kind == "shot" then
		id = unowned(player, "Shot", { "Rare", "Epic" }, "spark")
	elseif kind == "exclusive" then
		id = oneOf(player, { "GunDawnbreaker" })
	end
	local text
	if id then
		Shop.giveItem(player, id)
		text = string.format("Day %d: %s!", streak, nameOf(id))
	else
		local amount = if kind == "sparks" then C.DailySparks else C.SparkCrateCost -- nothing left to give
		data.sparks += amount
		text = string.format("Day %d: +%d Sparks", streak, amount)
	end
	Data.save(player)
	Rewards.refresh(player)
	task.delay(4, function() -- after the HUD has loaded
		if player.Parent then
			notify:FireClient(player, "Toast", { text = text })
		end
	end)
	return streak, kind, id
end

-- Sparks from levels and shards, under the daily cap. Returns what was given.
function Rewards.play(player: Player, amount: number): number
	local data = Data.get(player)
	if not data then
		return 0
	end
	if data.playDay ~= today() then
		data.playDay, data.playSparks = today(), 0
	end
	local give = Shared.sparksCapped(data.playSparks, amount, C.PlaySparksCap)
	data.playSparks += give
	data.sparks += give
	Rewards.refresh(player)
	if give > 0 then -- its own label, so the shard and level toasts stay
		notify:FireClient(player, "Sparks", { amount = give })
	end
	return give
end

-- Opens a Spark Crate for SparkCrateCost Sparks. Returns the item id, or nil when refused.
function Rewards.openSparkCrate(player: Player, r: number): string?
	local data = Data.get(player)
	if not data or data.sparks < C.SparkCrateCost then
		return nil
	end
	data.sparks -= C.SparkCrateCost
	local id, duplicate, dust = Shop.openCrate(player, r, "Spark")
	Data.save(player)
	Rewards.refresh(player)
	notify:FireClient(player, "Crate", { id = id, duplicate = duplicate, dust = dust, crate = "Spark" })
	return id
end

-- One spin: the free one of today first, then (M34) a VIP's second free one, then a banked
-- one. Returns the segment index and the prize { text, id?, duplicate?, dust? }, or nil when
-- there is no spin.
function Rewards.spin(player: Player, r: number): (number?, { [string]: any }?)
	local data = Data.get(player)
	if not data then
		return nil, nil
	end
	if data.freeSpinDay ~= today() then
		data.freeSpinDay = today()
	elseif isVip(data) and data.vipSpinDay ~= today() then
		data.vipSpinDay = today()
	elseif data.spins > 0 then
		data.spins -= 1
	else
		return nil, nil
	end
	local index = Shared.rollWheel(r)
	local segment = Shared.Wheel[index]
	local prize: { [string]: any } = { text = segment.label }
	local id = nil
	if segment.kind == "crate" then
		id = Shared.rollCrate(Random.new():NextNumber(), "Spark")
	elseif segment.kind == "shot" then
		id = unowned(player, "Shot", { "Rare" }, "spark")
	elseif segment.kind == "jackpot" then
		id = oneOf(player, { "GunEclipse", "ShotEclipse" })
	end
	if id then
		prize.id = id
		prize.duplicate, prize.dust = Shop.giveItem(player, id)
		prize.text = nameOf(id) .. "!"
	elseif segment.kind == "dust" or segment.kind == "jackpot" then
		local amount = segment.amount or 150 -- both Eclipse items owned
		data.dust += amount
		prize.text = "+" .. amount .. " Dust"
	else
		local amount = segment.amount or C.SparkCrateCost -- every Rare effect owned
		data.sparks += amount
		prize.text = "+" .. amount .. " Sparks"
	end
	print(string.format("[Rewards] %s spun %d: %s", player.Name, index, prize.text))
	Data.save(player)
	Rewards.refresh(player)
	prize.index = index
	notify:FireClient(player, "Wheel", prize)
	return index, prize
end

-- The AdSpin receipt (Shop.grant): a rewarded video watched to the end.
function Rewards.adSpin(player: Player): boolean
	local data = Data.get(player)
	if not data or (data._failed and not RunService:IsStudio()) then
		return false -- the spin could not be saved; Roblox offers the receipt again later
	end
	if data.adDay ~= today() then
		data.adDay, data.adCount = today(), 0
	end
	data.adCount += 1
	data.spins += 1
	Rewards.refresh(player)
	notify:FireClient(player, "Toast", { text = "+1 spin" })
	return true
end

-- M34: VipDays more days of VIP, on top of any left (M51: Shop.buyWithGems "Vip").
function Rewards.addVip(player: Player): boolean
	local data = Data.get(player)
	if not data or (data._failed and not RunService:IsStudio()) then
		return false -- VIP could not be saved; Roblox offers the receipt again later
	end
	data.vipUntil = Shared.extendUntil(data.vipUntil, os.time(), C.VipDays * 86400)
	Rewards.refresh(player)
	notify:FireClient(player, "Toast", { text = "VIP: " .. Shared.timeLeft(data.vipUntil - os.time()) })
	return true
end

-- M46: the Hall of Fame VIP (Shared.HallOfFame), once per account, on join. userId is for
-- TestRewards only. true when given.
function Rewards.hallOfFame(player: Player, userId: number?): boolean
	local data = Data.get(player)
	if not data or (data._failed and not RunService:IsStudio()) then
		return false -- could not be saved; tried again on the next join
	end
	local skin = Shared.hallOfFameSkin(data, userId or player.UserId)
	if skin then
		Shop.giveItem(player, skin)
		task.delay(7, function()
			if player.Parent then
				notify:FireClient(player, "Toast", { text = "Hall of Fame! " .. nameOf(skin) .. " is in your Wardrobe" })
			end
		end)
	end
	if not Shared.hallOfFameGrant(data, userId or player.UserId, os.time()) then
		if skin then
			Data.save(player)
		end
		return false
	end
	Data.save(player)
	Rewards.refresh(player)
	task.delay(5, function() -- after the login toast
		if player.Parent then
			notify:FireClient(player, "Toast", { text = "Hall of Fame! VIP: " .. Shared.timeLeft(data.vipUntil - os.time()) })
		end
	end)
	return true
end

-- +1 spin for an invite, at most InviteSpinsPerDay a day. true when given.
function Rewards.inviteSpin(player: Player): boolean
	local data = Data.get(player)
	if not data then
		return false
	end
	if data.inviteDay ~= today() then
		data.inviteDay, data.inviteCount = today(), 0
	end
	if data.inviteCount >= C.InviteSpinsPerDay then
		return false
	end
	data.inviteCount += 1
	data.spins += 1
	Rewards.refresh(player)
	notify:FireClient(player, "Toast", { text = "A friend joined: +1 spin" })
	return true
end

-- Invite spins for players in another server wait in Referrals_v1 until their next join.
local referrals: any = nil
local function referralStore(): DataStore?
	if referrals == nil then
		local ok, store = pcall(DataStoreService.GetDataStore, DataStoreService, "Referrals_v1")
		referrals = if ok then store else false
	end
	return referrals or nil
end

-- A first join through a friend's invite: +1 spin here, +1 for the friend.
function Rewards.invitee(player: Player, inviterId: number)
	local data = Data.get(player)
	if not data or inviterId == player.UserId or inviterId <= 0 then
		return
	end
	data.spins += 1
	Rewards.refresh(player)
	local inviter = Players:GetPlayerByUserId(inviterId)
	if inviter and Data.get(inviter) then
		Rewards.inviteSpin(inviter)
	else
		local store = referralStore()
		if store then
			pcall(store.UpdateAsync, store, "r_" .. inviterId, function(old)
				return (tonumber(old) or 0) + 1
			end)
		end
	end
end

-- ponytail: pending spins over the daily cap are dropped, and a claim whose save then fails
-- is lost; a per-invite ledger fixes both if invites ever matter that much.
local function claimPending(player: Player)
	local store = referralStore()
	if not store then
		return
	end
	local pending = 0
	pcall(store.UpdateAsync, store, "r_" .. player.UserId, function(old)
		pending = tonumber(old) or 0
		return if pending > 0 then 0 else nil
	end)
	for _ = 1, pending do
		Rewards.inviteSpin(player)
	end
end

-- After Data.load: invite as invitee (first join only), pending invite spins, login track.
function Rewards.onLoad(player: Player, data: { [string]: any })
	if data._new then
		data._new = nil
		local ok, join = pcall(player.GetJoinData, player)
		local inviterId = ok and join and join.ReferredByPlayerId
		if typeof(inviterId) == "number" then
			Rewards.invitee(player, inviterId)
		end
	end
	if not data._failed then
		claimPending(player)
	end
	Rewards.login(player)
	Rewards.hallOfFame(player) -- M46
end

local lastAct: { [Player]: number } = {}
local function cooled(player: Player): boolean -- one wheel or crate action per 4 s (the animations)
	if os.clock() - (lastAct[player] or -math.huge) < 4 then
		return false
	end
	lastAct[player] = os.clock()
	return true
end

function Rewards.init()
	local spinWheel = remotes:WaitForChild("SpinWheel") :: RemoteEvent
	spinWheel.OnServerEvent:Connect(function(player)
		if cooled(player) then
			Rewards.spin(player, Random.new():NextNumber())
		end
	end)
	local openSparkCrate = remotes:WaitForChild("OpenSparkCrate") :: RemoteEvent
	openSparkCrate.OnServerEvent:Connect(function(player)
		if cooled(player) then
			Rewards.openSparkCrate(player, Random.new():NextNumber())
		end
	end)
	local watchAd = remotes:WaitForChild("WatchAd") :: RemoteEvent
	watchAd.OnServerEvent:Connect(function(player)
		if player:GetAttribute("CratesAllowed") ~= true or (player:GetAttribute("AdSpinsLeft") or 0) <= 0 or not cooled(player) then
			return
		elseif C.Products.AdSpin == 0 then
			warn("[Rewards] the AdSpin product id is not set (Shared.C.Products.AdSpin)")
			notify:FireClient(player, "Toast", { text = "Ads need the AdSpin product id" })
			return
		end
		local ok, problem = pcall(function()
			local reward = AdService:CreateAdRewardFromDevProductId(C.Products.AdSpin)
			AdService:ShowRewardedVideoAdAsync(player, reward)
		end)
		if not ok then
			warn("[Rewards] ad failed: " .. tostring(problem))
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAct[player] = nil
	end)
	local function watchSpawns(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 5)
			character:WaitForChild("Humanoid", 5)
			Rewards.vipTag(player)
		end)
	end
	Players.PlayerAdded:Connect(watchSpawns)
	for _, player in Players:GetPlayers() do
		watchSpawns(player)
	end

	-- Studio only: src/tools/M31Check.luau drives every reward with chosen rolls.
	if RunService:IsStudio() then
		local kept: { [Player]: { [string]: any } } = {} -- M51: "keep" and "restore"
		local function copy(value: any): any
			if type(value) ~= "table" then
				return value
			end
			local out = {}
			for k, v in value do
				out[k] = copy(v)
			end
			return out
		end
		local test = Instance.new("RemoteFunction")
		test.Name = "TestRewards"
		test.Parent = remotes
		test.OnServerInvoke = function(player, action, a, b)
			local data = Data.get(player) :: any
			if not data then
				return nil
			elseif action == "login" then
				data.lastLoginDay, data.streak = today() + a, b
				return Rewards.login(player)
			elseif action == "spin" then
				return Rewards.spin(player, a)
			elseif action == "spark" then
				return Rewards.openSparkCrate(player, a)
			elseif action == "invitee" then
				return Rewards.invitee(player, a)
			elseif action == "inviter" then
				return Rewards.inviteSpin(player)
			elseif action == "play" then
				return Rewards.play(player, a)
			elseif action == "sparks" then
				data.sparks = a
				Rewards.refresh(player)
				return data.sparks
			elseif action == "vip" then -- M34: VIP for `a` seconds from now, and a fresh day of spins
				data.vipUntil = os.time() + a
				data.freeSpinDay, data.vipSpinDay, data.spins = 0, 0, 0
				Rewards.refresh(player)
				return data.vipUntil
			elseif action == "hof" then -- M46: the Hall of Fame grant as user id `a`; `b` forgets an earlier one
				if b then
					data.hofVip, data.hofSkin = false, false
					data.gunSkins.GunSoundcheck = nil -- so M46Check sees the first grant again
					Shop.refreshSkins(player)
				end
				return Rewards.hallOfFame(player, a), data.vipUntil
			elseif action == "gems" then -- M51: set the Dawn Gems; `b` forgets the packs bought before
				data.gems = a
				if b then
					data.gemPacks = {}
				end
				Rewards.refresh(player)
				return data.gems
			elseif action == "failed" then -- M51: act as if the load failed (`a` true) or not
				data._failed = if a then true else nil
				return data._failed == true
			elseif action == "keep" then -- M51: remember the saved data, so a check can put it back
				kept[player] = copy(data)
				return true
			elseif action == "fresh" then -- no crate skins and no Dust, for the M30/M35/M44 checks (after "keep")
				data.gunSkins, data.dust = {}, 0
				Rewards.refresh(player)
				return true
			elseif action == "restore" then -- M51: the kept data back (receipts granted since stay), saved
				local old = kept[player]
				if not old then
					return false
				end
				for key, value in old do
					if key ~= "purchases" and string.sub(key, 1, 1) ~= "_" then
						data[key] = copy(value)
					end
				end
				data._failed = nil
				for slot, id in data.equipped do -- the looks worn before, as the load shows them
					player:SetAttribute("Eq" .. slot, id)
				end
				for name in player:GetAttributes() do -- rentals made since
					if string.sub(name, 1, 4) == "Rent" and not data.rentals[string.sub(name, 5)] then
						player:SetAttribute(name, nil)
					end
				end
				kept[player] = nil
				Rewards.refresh(player)
				return Data.save(player)
			end
			return nil
		end
	end
end

return Rewards
