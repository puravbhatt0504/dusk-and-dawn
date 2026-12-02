-- Data (ModuleScript) -> ServerScriptService.Data
-- Milestones M10 and M11: saved player data (PLAN.md 5.7), the run-time leaderboards (5.8)
-- and the receipts already granted (V16).
-- Contract: PLAN.md section 5.3, script 3.
-- A load that fails gives the default data marked `_failed`, which is never saved, so a
-- DataStore outage cannot wipe anyone's progress. In Studio this needs Game Settings ->
-- Security -> "Enable Studio Access to API Services"; without it every load fails (and the
-- game still runs on the default data).
-- ponytail: no session lock (PLAN.md Q8): a player in two servers at once can lose a little.

local DataStoreService = game:GetService("DataStoreService")

local Data = {}

-- In a place that was never published, asking for a store errors (found in Studio, 16 Nov
-- 2026). Then nothing is saved: every load is `_failed` and the boards stay empty.
local store, boards = nil, {}
local storesOk, storesProblem = pcall(function()
	store = DataStoreService:GetDataStore("PlayerData_v1")
	-- M56: _v2 since Levels 8 to 10 (2 Dec 2026): a run is 10 levels now, so the 7-level times
	-- stay in _v1 (kept, not shown).
	boards.Solo = DataStoreService:GetOrderedDataStore("SoloTimes_v2")
	boards.Duo = DataStoreService:GetOrderedDataStore("DuoTimes_v2")
	boards.Pvp = DataStoreService:GetOrderedDataStore("PvpRatings_v1") -- M43
end)
if not storesOk then
	store, boards = nil, {}
	warn("[Data] no DataStores here, nothing will be saved: " .. tostring(storesProblem))
end

local loaded: { [any]: { [string]: any } } = {} -- by Player

local function defaults(): { [string]: any }
	return {
		v = 1,
		levelReached = 1,
		shards = {},
		bestSoloMs = 0,
		bestDuoMs = 0,
		equipped = { Flash = "Default", Outline = "Default", Trail = "None", Lantern = "Default", Gun = "Default", Shot = "Default" },
		gunSkins = {}, -- M30: crate items owned (M31: Shot effects too), as a set of ids
		dust = 0, -- M30: from duplicate crate skins, spent on crafting
		-- M31 (Rewards): days are UTC day numbers, os.time() // 86400
		sparks = 0,
		streak = 0,
		lastLoginDay = 0,
		freeSpinDay = 0,
		spins = 0,
		adDay = 0,
		adCount = 0,
		inviteDay = 0,
		inviteCount = 0,
		playDay = 0,
		playSparks = 0,
		vipUntil = 0, -- M34: os.time() when VIP ends
		vipSpinDay = 0, -- M34: the day the VIP's extra spin was used
		hofSkin = false, -- M46: the Hall of Fame skin was given (Shared.hallOfFameSkin)
		hofVip = false, -- M46: the Hall of Fame VIP was given (Shared.hallOfFameGrant)
		tutorialDone = false, -- M50: the tutorial was finished or skipped (old saves get false: they play it once too)
		rentals = {}, -- M35: gun id -> os.time() when the rental ends
		gems = 0, -- M51: Dawn Gems, bought with Robux, spent in Shop.buyWithGems
		gemPacks = {}, -- M51: pack key -> true once bought (the first buy of each gives double)
		tokens = 3,
		tipTotal = 0,
		pvpRating = 1000, -- M43: Shared.C.PvpStartRating; Random races only
		pvpWins = 0,
		pvpLosses = 0,
		pranksOn = true,
		pranksFromAnyone = false,
		purchases = {},
	}
end

local function keyOf(player: Player): string
	return "u_" .. player.UserId
end

-- A new player gets the defaults; a saved one gets their fields over the defaults, so a
-- field added in a later version is always there.
function Data.load(player: Player): { [string]: any }
	local data = defaults()
	local ok, saved = pcall(function()
		return (store :: any):GetAsync(keyOf(player))
	end)
	if not store then
		data._failed = true
	elseif not ok then
		data._failed = true
		warn("[Data] load failed for " .. player.Name .. ": " .. tostring(saved) .. " (this session will not be saved)")
	elseif type(saved) == "table" then
		for key, value in saved do
			data[key] = value
		end
	else
		data._new = true -- M31: nothing saved before, a first join (Rewards clears it)
	end
	loaded[player] = data
	return data
end

function Data.get(player: Player): { [string]: any }?
	return loaded[player]
end

function Data.save(player: Player): boolean
	local data = loaded[player]
	if not data or data._failed or data._new then
		return false -- M31: a first join saves once Rewards.onLoad has seen it
	end
	local ok, problem = pcall(function()
		(store :: any):SetAsync(keyOf(player), data)
	end)
	if not ok then
		warn("[Data] save failed for " .. player.Name .. ": " .. tostring(problem))
	end
	return ok
end

-- levelReached only goes up. Returns the value after the call.
function Data.unlockLevel(player: Player, n: number): number
	local data = loaded[player]
	if not data then
		return 1
	end
	data.levelReached = math.max(data.levelReached, n)
	return data.levelReached
end

-- true the first time this player collects this shard, false after that.
function Data.addShard(player: Player, id: string): boolean
	local data = loaded[player]
	if not data or data.shards[id] then
		return false
	end
	data.shards[id] = true
	return true
end

-- Receipts already granted (PLAN.md V16), so a purchase Roblox reports twice is granted once.
-- `purchases` keeps the last 50 PurchaseIds.
function Data.hasPurchase(player: Player, purchaseId: string): boolean
	local data = loaded[player]
	return data ~= nil and table.find(data.purchases, purchaseId) ~= nil
end

function Data.addPurchase(player: Player, purchaseId: string)
	local data = loaded[player]
	if not data then
		return
	end
	table.insert(data.purchases, purchaseId)
	if #data.purchases > 50 then
		table.remove(data.purchases, 1)
	end
end

-- Keeps the faster time for this key. true when ms beat the stored time (or none existed).
function Data.submitTime(kind: string, key: string, ms: number): boolean
	local board = boards[kind]
	if not board then
		return false
	end
	local better = false
	local ok, problem = pcall(function()
		board:UpdateAsync(key, function(old)
			if type(old) == "number" and old <= ms then
				better = false
				return nil -- keep the old, faster time
			end
			better = true
			return math.floor(ms)
		end)
	end)
	if not ok then
		warn("[Data] submitTime failed: " .. tostring(problem))
	end
	return ok and better
end

-- The fastest n times, fastest first.
function Data.top(kind: string, n: number): { { key: string, ms: number } }
	local out = {}
	if not boards[kind] then
		return out
	end
	local ok, pages = pcall(function()
		return boards[kind]:GetSortedAsync(true, n)
	end)
	if ok then
		for _, entry in pages:GetCurrentPage() do
			table.insert(out, { key = entry.key, ms = entry.value })
		end
	end
	return out
end

-- M43: the player's PvP rating on the ratings board (the newest value, not the best).
function Data.submitRating(userId: number, rating: number)
	if not boards.Pvp then
		return
	end
	local ok, problem = pcall(function()
		boards.Pvp:SetAsync(tostring(userId), math.floor(rating))
	end)
	if not ok then
		warn("[Data] submitRating failed: " .. tostring(problem))
	end
end

-- M43: the n highest ratings, highest first.
function Data.topRatings(n: number): { { key: string, rating: number } }
	local out = {}
	if not boards.Pvp then
		return out
	end
	local ok, pages = pcall(function()
		return boards.Pvp:GetSortedAsync(false, n)
	end)
	if ok then
		for _, entry in pages:GetCurrentPage() do
			table.insert(out, { key = entry.key, rating = entry.value })
		end
	end
	return out
end

-- Saves and forgets the player (they are leaving).
function Data.release(player: Player)
	Data.save(player)
	loaded[player] = nil
end

-- The examples from PLAN.md 5.3 that need no DataStore. GameServer runs this at start.
function Data.selfTest()
	local fake = {} :: any
	loaded[fake] = defaults()
	loaded[fake].levelReached = 2
	assert(Data.unlockLevel(fake, 3) == 3, "unlockLevel(3) from 2")
	assert(Data.unlockLevel(fake, 1) == 3, "unlockLevel(1) keeps 3")
	assert(Data.addShard(fake, "L2") == true, "addShard new")
	assert(Data.addShard(fake, "L2") == false, "addShard again")
	assert(Data.hasPurchase(fake, "p1") == false, "purchase not granted yet")
	Data.addPurchase(fake, "p1")
	assert(Data.hasPurchase(fake, "p1") == true, "purchase granted")
	for n = 2, 51 do
		Data.addPurchase(fake, "p" .. n)
	end
	assert(#loaded[fake].purchases == 50 and not Data.hasPurchase(fake, "p1"), "only the last 50 are kept")
	loaded[fake]._failed = true
	assert(Data.save(fake) == false, "a failed load is never saved")
	loaded[fake] = nil
	print("[Data] self-test ok")
end

return Data
