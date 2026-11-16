-- Data (ModuleScript) -> ServerScriptService.Data
-- Milestone M10: saved player data (PLAN.md 5.7) and the run-time leaderboards (5.8).
-- Contract: PLAN.md section 5.3, script 3.
-- A load that fails gives the default data marked `_failed`, which is never saved, so a
-- DataStore outage cannot wipe anyone's progress. In Studio this needs Game Settings ->
-- Security -> "Enable Studio Access to API Services"; without it every load fails (and the
-- game still runs on the default data).
-- ponytail: no session lock (PLAN.md Q8): a player in two servers at once can lose a little.

local DataStoreService = game:GetService("DataStoreService")

local Data = {}

local store = DataStoreService:GetDataStore("PlayerData_v1")
local boards = {
	Solo = DataStoreService:GetOrderedDataStore("SoloTimes_v1"),
	Duo = DataStoreService:GetOrderedDataStore("DuoTimes_v1"),
}

local loaded: { [any]: { [string]: any } } = {} -- by Player

local function defaults(): { [string]: any }
	return {
		v = 1,
		levelReached = 1,
		shards = {},
		bestSoloMs = 0,
		bestDuoMs = 0,
		equipped = { Flash = "Default", Outline = "Default", Trail = "None", Lantern = "Default" },
		tokens = 3,
		tipTotal = 0,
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
		return store:GetAsync(keyOf(player))
	end)
	if not ok then
		data._failed = true
		warn("[Data] load failed for " .. player.Name .. ": " .. tostring(saved) .. " (this session will not be saved)")
	elseif type(saved) == "table" then
		for key, value in saved do
			data[key] = value
		end
	end
	loaded[player] = data
	return data
end

function Data.get(player: Player): { [string]: any }?
	return loaded[player]
end

function Data.save(player: Player): boolean
	local data = loaded[player]
	if not data or data._failed then
		return false
	end
	local ok, problem = pcall(function()
		store:SetAsync(keyOf(player), data)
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

-- Keeps the faster time for this key. true when ms beat the stored time (or none existed).
function Data.submitTime(kind: string, key: string, ms: number): boolean
	local board = boards[kind]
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
	loaded[fake]._failed = true
	assert(Data.save(fake) == false, "a failed load is never saved")
	loaded[fake] = nil
	print("[Data] self-test ok")
end

return Data
