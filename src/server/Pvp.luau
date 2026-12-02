-- Pvp (ModuleScript) -> ServerScriptService.Pvp
-- M43: the shared state of PvP races (PLAN.md M43). The Random queue, the matches and the race
-- records live in MemoryStore sorted maps, so every server sees them; race messages go over
-- MessagingService, one topic per race. Every write to a record is one UpdateAsync, so two
-- servers never both win. In Studio neither service works without API access (left off on
-- purpose), so local tables with the same calls and expiry, and a local signal, stand in: the
-- same code then runs inside one server.
-- ponytail: matching pairs the two longest waiting, whatever their ratings; add rating bands
-- once the queue is busy enough to have a choice.

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local C = Shared.C

local Pvp = {}
Pvp.forceLevel = nil :: number? -- Studio checks: the next match's level (TestPvp)

local LOCAL = RunService:IsStudio()
local RACE_TTL, MATCH_TTL, LOCK_TTL = 3600, 60, 5

-- Values go through JSON, as MemoryStore stores them, so a caller never holds the stored table.
local function copy(value: any): any
	return if type(value) == "table" then HttpService:JSONDecode(HttpService:JSONEncode(value)) else value
end

-- The MemoryStore sorted map calls this module uses, kept in this server.
local function localMap()
	local rows: { [string]: { value: any, untilAt: number } } = {}
	local function live(key: string)
		local row = rows[key]
		if row and os.clock() >= row.untilAt then
			rows[key] = nil
			return nil
		end
		return row
	end
	local map = {}
	function map:GetAsync(key: string)
		local row = live(key)
		return row and copy(row.value)
	end
	function map:SetAsync(key: string, value: any, ttl: number)
		rows[key] = { value = copy(value), untilAt = os.clock() + ttl }
		return true
	end
	function map:UpdateAsync(key: string, transform: (any) -> any, ttl: number)
		local row = live(key)
		local new = transform(row and copy(row.value))
		if new == nil then
			return nil
		end
		rows[key] = { value = copy(new), untilAt = os.clock() + ttl }
		return copy(new)
	end
	function map:RemoveAsync(key: string)
		rows[key] = nil
	end
	function map:GetRangeAsync(_direction: Enum.SortDirection, count: number)
		local out = {}
		for key in rows do
			local row = live(key)
			if row then
				table.insert(out, { key = key, value = copy(row.value) })
			end
		end
		table.sort(out, function(a, b)
			return a.key < b.key
		end)
		return { table.unpack(out, 1, math.min(count, #out)) }
	end
	return map
end

local function map(name: string): any
	return if LOCAL then localMap() else MemoryStoreService:GetSortedMap(name)
end
local M = { queue = map("PvpQueue_v1"), matches = map("PvpMatches_v1"), races = map("PvpRaces_v1"), lock = map("PvpLock_v1") }

-- One store call; a failure warns and gives nil (the callers treat it as "nothing there").
local function call(store: any, method: string, ...: any): any
	local ok, result = pcall(store[method], store, ...)
	if not ok then
		warn("[Pvp] " .. method .. " failed: " .. tostring(result))
		return nil
	end
	return result
end

local function key(id: number): string
	return "u" .. id
end

local function rivalOf(record: any, id: number): number
	return if record.p[1] == id then record.p[2] else record.p[1]
end

-- The Random queue (key: the user id, so one entry per player however many servers).
function Pvp.join(id: number, name: string, rating: number, now: number)
	call(M.queue, "SetAsync", tostring(id), { n = name, r = rating, t = now }, C.PvpQueueTtl)
end

-- Keeps an entry alive. false when it is gone (matched by another server, or run out): it is
-- never made again here, so a matched player cannot be matched twice.
function Pvp.refresh(id: number, name: string, rating: number, t: number): boolean
	return call(M.queue, "UpdateAsync", tostring(id), function(old)
		if old == nil then
			return nil
		end
		return { n = name, r = rating, t = t }
	end, C.PvpQueueTtl) ~= nil
end

function Pvp.leave(id: number)
	call(M.queue, "RemoveAsync", tostring(id))
end

function Pvp.queued(id: number): boolean
	return call(M.queue, "GetAsync", tostring(id)) ~= nil
end

-- a and b are { id, name, rating }. Returns the race id, or nil when the store failed.
function Pvp.newRace(a: { [string]: any }, b: { [string]: any }, rated: boolean, level: number): string?
	local raceId = HttpService:GenerateGUID(false)
	local record = {
		p = { a.id, b.id },
		n = { [key(a.id)] = a.name, [key(b.id)] = b.name },
		r = { [key(a.id)] = a.rating, [key(b.id)] = b.rating },
		level = level,
		rated = rated,
		ready = {},
		done = {},
	}
	if not call(M.races, "SetAsync", raceId, record, RACE_TTL) then
		return nil
	end
	return raceId
end

-- Pairs the queue, oldest first, when this server gets the lock. Returns the pairs made.
function Pvp.matchOnce(jobId: string, r: number): number
	local held = call(M.lock, "UpdateAsync", "lock", function(old)
		if old ~= nil and old ~= jobId then
			return nil
		end
		return jobId
	end, LOCK_TTL)
	if held ~= jobId then
		return 0
	end
	local list = call(M.queue, "GetRangeAsync", Enum.SortDirection.Ascending, 200) or {}
	table.sort(list, function(x, y)
		return if x.value.t == y.value.t then x.key < y.key else x.value.t < y.value.t
	end)
	local made = 0
	for k = 1, #list - 1, 2 do
		local a, b = list[k], list[k + 1]
		local level = Pvp.forceLevel or Shared.raceLevel((r + made * 0.618034) % 1)
		Pvp.forceLevel = nil
		local raceId = Pvp.newRace(
			{ id = tonumber(a.key), name = a.value.n, rating = a.value.r },
			{ id = tonumber(b.key), name = b.value.n, rating = b.value.r },
			true,
			level
		)
		if raceId then
			for _, entry in { a, b } do
				call(M.matches, "SetAsync", entry.key, raceId, MATCH_TTL)
				call(M.queue, "RemoveAsync", entry.key)
			end
			made += 1
		end
	end
	call(M.lock, "RemoveAsync", "lock")
	return made
end

-- The race this player was matched into, once (only their own lobby server asks).
function Pvp.takeMatch(id: number): string?
	local raceId = call(M.matches, "GetAsync", tostring(id))
	if raceId then
		call(M.matches, "RemoveAsync", tostring(id))
	end
	return raceId
end

function Pvp.getRace(raceId: string): { [string]: any }?
	return call(M.races, "GetAsync", raceId)
end

-- `change` edits the record and returns true to store it. Returns the record as it now is.
local function update(raceId: string, change: ({ [string]: any }) -> boolean): { [string]: any }?
	local seen = nil
	local stored = call(M.races, "UpdateAsync", raceId, function(record)
		seen = record
		if record ~= nil and change(record) then
			return record
		end
		return nil
	end, RACE_TTL)
	return stored or seen
end

function Pvp.ready(raceId: string, id: number, now: number): { [string]: any }?
	return update(raceId, function(record)
		local changed = not record.ready[key(id)]
		record.ready[key(id)] = true
		if not record.startAt and not record.cancelled and record.ready[key(record.p[1])] and record.ready[key(record.p[2])] then
			record.startAt = now + C.PvpCountdown
			changed = true
		end
		return changed
	end)
end

function Pvp.finish(raceId: string, id: number, ms: number): { [string]: any }?
	return update(raceId, function(record)
		if record.cancelled or record.done[key(id)] then
			return false
		end
		record.done[key(id)] = ms
		if record.winner == nil then
			record.winner = id
		end
		return true
	end)
end

function Pvp.forfeit(raceId: string, id: number): { [string]: any }?
	return update(raceId, function(record)
		if record.winner ~= nil or record.cancelled then
			return false
		end
		record.winner = rivalOf(record, id)
		return true
	end)
end

function Pvp.cancel(raceId: string): { [string]: any }?
	return update(raceId, function(record)
		if record.startAt or record.cancelled then
			return false
		end
		record.cancelled = true
		return true
	end)
end

function Pvp.timeUp(raceId: string): { [string]: any }?
	return update(raceId, function(record)
		if record.winner ~= nil or record.cancelled then
			return false
		end
		record.winner = 0
		return true
	end)
end

-- Race messages: { u = userId, k = "p" | "f" | "q", p?, ms? }.
local localTopics: { [string]: BindableEvent } = {}
local function topic(raceId: string): string
	return "PvpR" .. raceId
end

function Pvp.publish(raceId: string, message: { [string]: any })
	if LOCAL then
		local event = localTopics[topic(raceId)]
		if event then
			event:Fire(message)
		end
		return
	end
	local ok, problem = pcall(MessagingService.PublishAsync, MessagingService, topic(raceId), message)
	if not ok then
		warn("[Pvp] publish failed: " .. tostring(problem))
	end
end

function Pvp.subscribe(raceId: string, fn: (any) -> ()): RBXScriptConnection?
	if LOCAL then
		localTopics[topic(raceId)] = localTopics[topic(raceId)] or Instance.new("BindableEvent")
		return localTopics[topic(raceId)].Event:Connect(fn)
	end
	local ok, connection = pcall(MessagingService.SubscribeAsync, MessagingService, topic(raceId), function(message)
		fn(message.Data)
	end)
	if not ok then
		warn("[Pvp] subscribe failed: " .. tostring(connection))
		return nil
	end
	return connection
end

-- The examples from PLAN.md M43, on fresh local tables.
function Pvp.selfTest()
	local live = M
	M = { queue = localMap(), matches = localMap(), races = localMap(), lock = localMap() }
	local ok, problem = pcall(function()
		Pvp.join(1, "A", 1000, 5)
		Pvp.join(2, "B", 1100, 3)
		Pvp.join(3, "C", 900, 9)
		assert(Pvp.matchOnce("job", 0.5) == 1, "matchOnce pairs 2 of 3")
		local race = Pvp.takeMatch(1)
		assert(race ~= nil and Pvp.takeMatch(2) == race, "both get the race")
		assert(Pvp.takeMatch(1) == nil, "a match is taken once")
		assert(Pvp.takeMatch(3) == nil and Pvp.queued(3), "the odd one waits")
		local record = Pvp.getRace(race) :: any
		assert(record.p[1] == 2 and record.p[2] == 1 and record.rated == true, "oldest first, rated")
		assert(record.level >= 2 and record.level <= 10, "level 2 to 10")
		assert((Pvp.ready(race, 2, 100) :: any).startAt == nil, "one ready")
		assert((Pvp.ready(race, 1, 104) :: any).startAt == 104 + C.PvpCountdown, "both ready")
		assert((Pvp.ready(race, 2, 106) :: any).startAt == 104 + C.PvpCountdown, "startAt is set once")
		assert((Pvp.finish(race, 1, 60000) :: any).winner == 1, "the first finish wins")
		assert((Pvp.finish(race, 2, 58000) :: any).winner == 1, "the second finish does not")
		assert((Pvp.forfeit(race, 1) :: any).winner == 1, "a forfeit after the result")
		local a, b = { id = 7, name = "G", rating = 1000 }, { id = 8, name = "H", rating = 1000 }
		local cancelled = Pvp.newRace(a, b, false, 3) :: string
		assert((Pvp.cancel(cancelled) :: any).cancelled == true, "cancel before the start")
		Pvp.ready(cancelled, 7, 1)
		assert((Pvp.ready(cancelled, 8, 2) :: any).startAt == nil, "no start once cancelled")
		local started = Pvp.newRace(a, b, false, 3) :: string
		Pvp.ready(started, 7, 1)
		Pvp.ready(started, 8, 2)
		assert((Pvp.cancel(started) :: any).cancelled == nil, "no cancel once started")
		local left = Pvp.newRace(a, b, false, 3) :: string
		assert((Pvp.forfeit(left, 7) :: any).winner == 8, "a forfeit gives the rival the win")
		assert((Pvp.timeUp(left) :: any).winner == 8, "time up after a result")
		local slow = Pvp.newRace(a, b, false, 3) :: string
		assert((Pvp.timeUp(slow) :: any).winner == 0, "time up: no winner")
		M.lock:SetAsync("lock", "other", LOCK_TTL)
		Pvp.join(4, "D", 1000, 10)
		assert(Pvp.matchOnce("job", 0.5) == 0, "the lock keeps a second server out")
	end)
	M = live
	assert(ok, problem)
	print("[Pvp] self-test ok")
end

return Pvp
