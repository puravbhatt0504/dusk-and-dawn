-- Shop (ModuleScript) -> ServerScriptService.Shop
-- Milestone M11: developer product receipts (Skip Level, Hint), game pass ownership and
-- which cosmetics a player may wear. M30: gun skins, the Portal Crate, Dust and crafting.
-- Contract: PLAN.md 5.3 script 4 and 5.9; design/monetization.md sections 2 and 3.
-- While an id in Shared.C.Products or Shared.C.Passes is 0 (not made on the Creator
-- Dashboard yet) that product cannot be bought and that pass reads as not owned.
-- The player attribute `Passes` ("FlashPack,Trails") tells the player's own Shop and
-- Wardrobe what they own.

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

-- The rule itself is Shared.canWear, so the Wardrobe on the client shows the same locks.
function Shop.canEquip(player: Player, slot: string, id: string): boolean
	return Shared.canWear(slot, id, function(key)
		return if Shared.crateItem(key) then Shop.ownsSkin(player, key) else Shop.owns(player, key)
	end, Shared.shardCount(player:GetAttribute("Shards")))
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
	if Data.hasPurchase(player, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- granted before
	end
	local done = false
	if key == "GunCrate" then
		local data = Data.get(player) :: any
		if data._failed and not RunService:IsStudio() then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- the skin could not be saved
		end
		local id, duplicate, dust = Shop.openCrate(player, Random.new():NextNumber())
		local notify = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Notify")
		if notify then
			notify:FireClient(player, "Crate", { id = id, duplicate = duplicate, dust = dust })
		end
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
	Data.save(player)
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
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
end

return Shop
