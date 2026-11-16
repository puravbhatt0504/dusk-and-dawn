-- Shop (ModuleScript) -> ServerScriptService.Shop
-- Milestone M11: developer product receipts (Skip Level, Hint), game pass ownership and
-- which cosmetics a player may wear.
-- Contract: PLAN.md 5.3 script 4 and 5.9; design/monetization.md sections 2 and 3.
-- While an id in Shared.C.Products or Shared.C.Passes is 0 (not made on the Creator
-- Dashboard yet) that product cannot be bought and that pass reads as not owned.
-- The player attribute `Passes` ("FlashPack,Trails") tells the player's own Shop and
-- Wardrobe what they own.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

-- The rule itself is Shared.canWear, so the Wardrobe on the client shows the same locks.
function Shop.canEquip(player: Player, slot: string, id: string): boolean
	return Shared.canWear(slot, id, function(passKey)
		return Shop.owns(player, passKey)
	end, Shared.shardCount(player:GetAttribute("Shards")))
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
	if key == "SkipLevel" then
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
	for _, player in Players:GetPlayers() do
		task.spawn(refreshPasses, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
end

return Shop
