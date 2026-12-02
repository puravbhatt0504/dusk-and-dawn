-- Shop (ModuleScript) -> ServerScriptService.Shop
-- Milestone M11: developer product receipts (Skip Level, Hint), game pass ownership and
-- which cosmetics a player may wear. M30: gun skins, the Portal Crate, Dust and crafting.
-- Contract: PLAN.md 5.3 script 4 and 5.9; design/monetization.md sections 2 and 3.
-- While an id in Shared.C.Products or Shared.C.Passes is 0 (not made on the Creator
-- Dashboard yet) that product cannot be bought and that pass reads as not owned.
-- The player attribute `Passes` ("FlashPack,Trails") tells the player's own Shop and
-- Wardrobe what they own. M34: VIP (Rewards.addVip; M51: for gems). M35: one-day rentals of
-- Legendary and Mythic gun skins; attribute `Rent<id>` is a rental's end (os.time).
-- M51: Dawn Gems. The pack receipts add gems; Shop.buyWithGems (remote BuyWithGems) spends them
-- on skins, crate pulls, rentals and VIP at Shared.gemPrice. Attribute `Gems`.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C
local Data = require(script.Parent:WaitForChild("Data"))

local Shop = {}

local owned: { [Player]: { [string]: boolean } } = {}
local handlers: { skipLevel: (Player) -> boolean, grantHint: (Player) -> () }? = nil

-- Does the player own this pass? Asked once per player and pass, then remembered; a failed
-- question is not remembered, so it is asked again next time.
function Shop.owns(player: Player, passKey: string): boolean
	if Shared.ownsAll(player.UserId) then -- M49: the owner has every pass and crate skin
		return true
	end
	local mine = owned[player]
	if not mine then
		mine = {}
		owned[player] = mine
	end
	if mine[passKey] == nil then
		local id = C.Passes[passKey]
		if not id or id == 0 then
			return false
		end
		local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
		if not ok then
			return false
		end
		mine[passKey] = result
	end
	return mine[passKey]
end

local function refreshPasses(player: Player)
	local keys = {}
	for key in C.Passes do
		if Shop.owns(player, key) then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	if player.Parent then
		player:SetAttribute("Passes", table.concat(keys, ","))
	end
end

-- M30: a crate skin is owned through its own pass, or from a crate or Dust (saved gunSkins).
function Shop.ownsSkin(player: Player, id: string): boolean
	local data = Data.get(player)
	return (data ~= nil and data.gunSkins[id] == true) or Shop.owns(player, id)
end

-- M35: a rental still running. Not ownership: crates, crafting and rewards ignore it.
function Shop.rented(player: Player, id: string): boolean
	local data = Data.get(player)
	return data ~= nil and (data.rentals[id] or 0) > os.time()
end

-- The rule itself is Shared.canWear, so the Wardrobe on the client shows the same locks.
function Shop.canEquip(player: Player, slot: string, id: string): boolean
	return Shared.canWear(slot, id, function(key)
		return if Shared.crateItem(key) then Shop.ownsSkin(player, key) or Shop.rented(player, key) else Shop.owns(player, key)
	end, if Shared.ownsAll(player.UserId) then math.huge else Shared.shardCount(player:GetAttribute("Shards")))
end

-- The player attributes GunSkins ("GunArctic,GunEmber", from crates and Dust) and Dust.
function Shop.refreshSkins(player: Player)
	local data = Data.get(player)
	if not data or not player.Parent then
		return
	end
	local ids = {}
	for id in data.gunSkins do
		table.insert(ids, id)
	end
	table.sort(ids)
	player:SetAttribute("GunSkins", table.concat(ids, ","))
	player:SetAttribute("Dust", data.dust)
	player:SetAttribute("Gems", data.gems) -- M51, and the packs bought before ("Pack80,Pack400")
	local packs = {}
	for key in data.gemPacks do
		table.insert(packs, key)
	end
	table.sort(packs)
	player:SetAttribute("GemPacks", table.concat(packs, ","))
	for id, ends in data.rentals do -- M35 (an ended one goes in expireRentals)
		player:SetAttribute("Rent" .. id, ends)
	end
end

local function toast(player: Player, text: string)
	local notify = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Notify")
	if notify then
		notify:FireClient(player, "Toast", { text = text })
	end
end
local function nameOf(id: string): string
	return (Shared.cosmetic("Gun", id) :: any).name or id
end

-- M35: one more day of a skin (on top of any left), worn at once.
function Shop.giveRental(player: Player, id: string)
	local data = Data.get(player) :: any
	data.rentals[id] = Shared.extendUntil(data.rentals[id] or 0, os.time(), C.RentSeconds)
	Shop.refreshSkins(player)
	local h = handlers :: any
	h.equip(player, "Gun", id)
	toast(player, string.format("Rented %s: %s", nameOf(id), Shared.timeLeft(data.rentals[id] - os.time())))
end

-- M35: rents a Legendary or Mythic skin the player does not own, paid with "Sparks" or (M51)
-- "Gems", and rents it at once. true when done.
function Shop.rent(player: Player, id: string, how: string): boolean
	local data = Data.get(player)
	local price = Shared.rentPrice(id)
	if not data or not price or not handlers or Shop.ownsSkin(player, id) then
		return false
	end
	if how == "Sparks" then
		if data.sparks < price.sparks then
			return false
		end
		data.sparks -= price.sparks
		player:SetAttribute("Sparks", data.sparks)
	elseif how == "Gems" then
		if data.gems < price.gems then
			return false
		end
		data.gems -= price.gems
	else
		return false
	end
	Shop.giveRental(player, id)
	Data.save(player)
	return true
end

-- M35: takes out the rentals that have ended and returns their ids. A worn one the player
-- does not own goes back to Default.
function Shop.expireRentals(player: Player): { string }
	local data = Data.get(player)
	local ended = {}
	if not data then
		return ended
	end
	for id, ends in data.rentals do
		if ends <= os.time() then
			table.insert(ended, id)
		end
	end
	for _, id in ended do
		data.rentals[id] = nil
		player:SetAttribute("Rent" .. id, nil)
		if player:GetAttribute("EqGun") == id and not Shop.ownsSkin(player, id) then
			(handlers :: any).equip(player, "Gun", "Default")
		end
		toast(player, "Your " .. nameOf(id) .. " rental ended")
	end
	return ended
end

-- Gives a crate item: new, or a duplicate worth its tier's Dust (M31: also for rewards).
function Shop.giveItem(player: Player, id: string): (boolean, number)
	local data = Data.get(player) :: any
	local duplicate = Shop.ownsSkin(player, id)
	local dust = 0
	if duplicate then
		dust = (Shared.rarity((Shared.crateItem(id) :: any).rarity) :: any).dust
		data.dust += dust
	else
		data.gunSkins[id] = true
	end
	Shop.refreshSkins(player)
	return duplicate, dust
end

-- Opens one crate ("Portal" by default, M31 "Spark") for a roll 0 <= r < 1.
function Shop.openCrate(player: Player, r: number, crate: string?): (string?, boolean, number)
	if not Data.get(player) then
		return nil, false, 0
	end
	local id = Shared.rollCrate(r, crate)
	local duplicate, dust = Shop.giveItem(player, id)
	print(string.format("[Shop] %s crate for %s: %s%s", crate or "Portal", player.Name, id, if duplicate then " (duplicate +" .. dust .. " Dust)" else ""))
	return id, duplicate, dust
end

-- M51: spends Dawn Gems. The price is always Shared.gemPrice(kind, arg), never the client's.
-- "Skin" (a gun id): a crate skin not owned, into gunSkins. "Crate" (1 or 10): that many Portal
-- Crate pulls where paid random items are allowed (CratesAllowed); Notify "Crate" with the
-- rarest pull for the reel, and for 10 also `pulls`, `new` and the total `dust`. "Rent" (a gun
-- id): Shop.rent "Gems". "Vip": 30 more days (Rewards.addVip). Refused, nothing taken: unknown
-- kind or arg, too few gems, a skin owned, crates not allowed, VIP not saveable. true when done.
function Shop.buyWithGems(player: Player, kind: string, arg: any): boolean
	local data = Data.get(player)
	local cost = Shared.gemPrice(kind, arg)
	if not data or not cost or not handlers or data.gems < cost then
		return false
	elseif kind == "Rent" then
		return Shop.rent(player, arg, "Gems")
	elseif kind == "Skin" and Shop.ownsSkin(player, arg) then
		return false
	elseif kind == "Crate" and player:GetAttribute("CratesAllowed") ~= true then
		return false
	end
	data.gems -= cost -- taken first, so nothing that yields below can spend it twice
	if kind == "Vip" and not (handlers :: any).vip(player) then
		data.gems += cost
		Shop.refreshSkins(player)
		return false
	elseif kind == "Skin" then
		data.gunSkins[arg] = true
		toast(player, "Bought " .. nameOf(arg) .. "!")
	elseif kind == "Crate" then
		local shown = { id = nil :: string?, duplicate = false, dust = 0, pulls = arg, new = 0 }
		local rank = 0
		for _ = 1, arg do
			local id, duplicate, dust = Shop.openCrate(player, Random.new():NextNumber())
			local tier = table.find(Shared.Rarities, Shared.rarity((Shared.crateItem(id :: string) :: any).rarity)) or 0
			if tier > rank then
				rank, shown.id, shown.duplicate = tier, id, duplicate
			end
			shown.dust += dust
			shown.new += if duplicate then 0 else 1
		end
		local notify = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Notify")
		if notify then
			notify:FireClient(player, "Crate", shown)
		end
	end
	Shop.refreshSkins(player)
	Data.save(player)
	return true
end

-- Crafts a crate skin the player does not own for its tier's Dust. true when it did.
function Shop.craft(player: Player, id: string): boolean
	local data = Data.get(player)
	local item = Shared.cosmetic("Gun", id)
	local tier = item and not item.source and Shared.rarity(item.rarity) -- M31: earned items cannot be crafted
	if not data or not tier or Shop.ownsSkin(player, id) or data.dust < tier.craft then
		return false
	end
	data.dust -= tier.craft
	data.gunSkins[id] = true
	Shop.refreshSkins(player)
	Data.save(player)
	return true
end

-- Roblox's rule on paid random items: no crate where they are restricted (M30). A failed
-- question counts as restricted, except in Studio (no policy there to ask).
local function refreshPolicy(player: Player)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	local allowed = if ok then not info.ArePaidRandomItemsRestricted else RunService:IsStudio()
	if player.Parent then
		player:SetAttribute("CratesAllowed", allowed)
	end
end

-- Grants one developer product purchase. key is a key of C.Products, or nil for a product
-- this game does not know.
function Shop.grant(userId: number, key: string?, purchaseId: string): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(userId)
	if not player or not Data.get(player) or not handlers then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox offers the receipt again later
	end
	local pack = Shared.gemsFor(key or "", false) ~= nil -- M51: a Dawn Gem pack counts only once saved
	if Data.hasPurchase(player, purchaseId) then
		if pack and not Data.save(player) then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- granted here, not saved yet
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted -- granted before
	end
	local done = false
	if pack then
		local data = Data.get(player) :: any
		if data._failed then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- the gems could not be saved
		end
		local first = not data.gemPacks[key]
		local gems = Shared.gemsFor(key :: string, first) :: number
		data.gems += gems
		data.gemPacks[key] = true
		Shop.refreshSkins(player)
		toast(player, string.format("+%d Dawn Gems%s", gems, if first then " (first buy: double!)" else ""))
		done = true
	elseif key == "AdSpin" then -- M31: a rewarded video ad watched to the end
		done = (handlers :: any).adSpin(player)
	elseif key == "SkipLevel" then
		done = handlers.skipLevel(player)
	elseif key == "Hint" then
		handlers.grantHint(player)
		done = true
	else
		warn("[Shop] a receipt for a product this game does not know: " .. tostring(key))
	end
	if not done then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Data.addPurchase(player, purchaseId)
	if not Data.save(player) and pack then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- M51: the gems stay; the retry finds the PurchaseId and saves
	end
	print(string.format("[Shop] granted %s to %s", tostring(key), player.Name))
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function productKey(productId: number): string?
	for key, id in C.Products do
		if id ~= 0 and id == productId then
			return key
		end
	end
	return nil
end

local function processReceipt(info): Enum.ProductPurchaseDecision
	return Shop.grant(info.PlayerId, productKey(info.ProductId), info.PurchaseId)
end

function Shop.init(given: { skipLevel: (Player) -> boolean, grantHint: (Player) -> () })
	handlers = given
	MarketplaceService.ProcessReceipt = processReceipt
	-- A pass bought in this server counts at once, without rejoining.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, id in C.Passes do
			if id == passId then
				owned[player] = owned[player] or {}
				owned[player][key] = true
			end
		end
		refreshPasses(player)
	end)
	Players.PlayerAdded:Connect(refreshPasses)
	Players.PlayerAdded:Connect(refreshPolicy)
	for _, player in Players:GetPlayers() do
		task.spawn(refreshPasses, player)
		task.spawn(refreshPolicy, player)
	end
	-- M35: the Wardrobe's Rent buttons, one request a second; ended rentals every 15 s.
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local lastRent: { [Player]: number } = {}
	local requestRent = remotes:WaitForChild("RequestRent") :: RemoteEvent
	requestRent.OnServerEvent:Connect(function(player, id, how)
		if typeof(id) ~= "string" or typeof(how) ~= "string" or os.clock() - (lastRent[player] or -math.huge) < 1 then
			return
		end
		lastRent[player] = os.clock()
		Shop.rent(player, id, how)
	end)
	-- M51: every gem purchase, one a second (made here, so the place needs no new SetupPlace run).
	local lastGems: { [Player]: number } = {}
	local buyWithGems = (remotes:FindFirstChild("BuyWithGems") or Instance.new("RemoteEvent")) :: RemoteEvent
	buyWithGems.Name = "BuyWithGems"
	buyWithGems.Parent = remotes
	buyWithGems.OnServerEvent:Connect(function(player, kind, arg)
		if typeof(kind) ~= "string" or os.clock() - (lastGems[player] or -math.huge) < 1 then
			return
		end
		lastGems[player] = os.clock()
		Shop.buyWithGems(player, kind, arg)
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			for _, player in Players:GetPlayers() do
				Shop.expireRentals(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		lastRent[player] = nil
		lastGems[player] = nil
	end)
	-- Studio only: src/tools/M35Check.luau rents without the remote's cooldown and ends a rental now.
	if RunService:IsStudio() then
		local test = Instance.new("RemoteFunction")
		test.Name = "TestRent"
		test.Parent = remotes
		test.OnServerInvoke = function(player, action, id, how)
			local data = Data.get(player)
			if not data or typeof(id) ~= "string" then
				return nil
			elseif action == "rent" then
				return Shop.rent(player, id, tostring(how))
			elseif action == "end" and data.rentals[id] then
				data.rentals[id] = os.time() - 1
				return Shop.expireRentals(player)
			end
			return nil
		end
	end
end

return Shop
