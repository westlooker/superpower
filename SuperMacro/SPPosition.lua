
SPCompat = SPCompat or {}
local P = {}
SPCompat.Units = P

local QUEUE = {}
local INFLIGHT = nil
local TICKER = nil
local FALLBACK = nil
local TICKING = false
local SEQ = 0
local CACHE = { pos = {}, sight = {}, sightP = {}, attr = {}, units = {}, unitsAt = 0, range = {}, rangeAt = 0, loot = {}, lootAt = 0, lootR = 0 }
P.Cache = CACHE
P.Caps = { version = 4, coalesce = true, cache = true, priority = true, sync = true }

local POS_TTL = 0.08
local SIGHT_TTL = 0.10
local SIGHT_P_TTL = 0.12
local ATTR_TTL = 0.12
local BULK_TTL = 0.15
local SYNC_TTL = 0.15

local function now()
    if type(GetTime) == "function" then
        local ok, t = pcall(GetTime)
        if ok and type(t) == "number" then return t end
    end
    return 0
end

local function parseUnitString(s)
    local map = {}
    if type(s) ~= "string" then return map end
    for rec in string.gmatch(s, "[^|]+") do
        local g, x, y, z, f, reac, dead, hp, mx, los, dist = string.match(rec,
            "^(%d+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),?([^,]*),?([^,]*)")
        if g then
            local e = { tonumber(x), tonumber(y), tonumber(z), tonumber(f) }
            e.reac = tonumber(reac)
            e.dead = (tonumber(dead) == 1)
            e.hp = tonumber(hp)
            e.max = tonumber(mx)
            e.los = tonumber(los) or 0
            e.dist = tonumber(dist)
            map[tonumber(g)] = e
        end
    end
    return map
end

local function buildAttr(reac, dead, hp, mx)
    if not reac or reac < 1 then return nil end
    return {
        hp = hp,
        max = mx,
        dead = dead and true or false,
        attackable = reac <= 3,
        enemy = reac <= 3,
        friend = reac >= 5,
        reaction = reac,
        isPlayer = false,
    }
end

local function decode(op, req, r)
    if op == 4 then
        local s = rawget(_G, "SP_UNITS")
        local map = parseUnitString(s)
        if type(s) == "string" and #s > 0 then
            CACHE.units = map
            CACHE.unitsAt = now()
        end
        return map
    end
    if op == 7 then
        local s = rawget(_G, "SP_RANGE_UNITS")
        local map = parseUnitString(s)
        if type(s) == "string" and #s > 0 then
            CACHE.range = map
            CACHE.rangeAt = now()
        end
        return map
    end
    if op == 8 then
        local s = rawget(_G, "SP_LOOT")
        local t = {}
        if type(s) == "string" and #s > 0 then
            for rec in string.gmatch(s, "[^|]+") do
                local g, kind, entry, dead, p180, npc, gtype, disp, dist = string.match(rec,
                    "^(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),([%d%.]+)$")
                if g then
                    t[#t + 1] = {
                        g = tonumber(g), guid = tonumber(g), kind = tonumber(kind),
                        entry = tonumber(entry), dead = tonumber(dead), p180 = tonumber(p180),
                        npc = tonumber(npc), gtype = tonumber(gtype), disp = tonumber(disp),
                        dist = tonumber(dist),
                    }
                end
            end
        end
        CACHE.loot = t
        CACHE.lootAt = now()
        CACHE.lootR = req.a
        return t
    end
    if type(r) ~= "string" or r == "" then return nil end
    if op == 1 then
        local x, y, z, f = string.match(r, "^([^,]+),([^,]+),([^,]+),([^,]+)$")
        x, y, z, f = tonumber(x), tonumber(y), tonumber(z), tonumber(f)
        if not x then return nil end
        CACHE.pos[req.a] = { x, y, z, f, t = now() }
        return x, y, z, f
    elseif op == 2 then
        local v = (r == "1" and 1) or (r == "0" and 0) or nil
        if v then CACHE.sight[req.a] = { v = v, t = now() } end
        return v
    elseif op == 6 then
        local v = (r == "1" and 1) or (r == "0" and 0) or nil
        if v then CACHE.sightP[req.a] = { v = v, t = now() } end
        return v
    elseif op == 3 then
        local reac, dead, hp, mx = string.match(r, "^(-?%d+),(%d+),(%d+),(%d+)$")
        if not reac then return nil end
        local e = { reac = tonumber(reac), dead = (dead == "1"), hp = tonumber(hp), mx = tonumber(mx), t = now() }
        CACHE.attr[req.a] = e
        return buildAttr(e.reac, e.dead, e.hp, e.mx)
    elseif op == 9 or op == 10 then
        return r == "1" and true or nil
    end
    return r
end

local function startTicker()
    if TICKER or FALLBACK then return end
    if type(C_Timer) == "table" and type(C_Timer.NewTicker) == "function" then
        local ok, t = pcall(C_Timer.NewTicker, 0.01, function() pcall(P.Tick) end)
        if ok and t then TICKER = t return end
    end
    if FALLBACK == nil and type(CreateFrame) == "function" then
        local f = CreateFrame("Frame")
        f:Hide()
        f:SetScript("OnUpdate", function() pcall(P.Tick) end)
        FALLBACK = f
    end
end

local function stopTicker()
    if TICKER then
        if type(TICKER.Cancel) == "function" then pcall(TICKER.Cancel, TICKER) end
        TICKER = nil
    end
    if FALLBACK then
        pcall(FALLBACK.SetScript, FALLBACK, "OnUpdate", nil)
        FALLBACK = nil
    end
end

local function runLocal(op, cb)
    local SPt = rawget(_G, "SP")
    local ok, r = false, "0"
    if type(SPt) == "table" then
        if op == 10 then
            local cmd = tonumber(rawget(_G, "SP_CMD"))
            if cmd and cmd > 0 and type(SPt.TargetNearestEnemy) == "function" then
                ok = pcall(SPt.TargetNearestEnemy)
            end
            rawset(_G, "SP_CMD", "0")
        elseif op == 11 then
            local tgt = rawget(_G, "SP_TGT")
            if tgt ~= nil and type(SPt.TargetUnit) == "function" then
                ok = pcall(SPt.TargetUnit, tostring(tgt))
            end
        elseif op == 12 then
            local sp = rawget(_G, "SP_SPELL")
            if sp ~= nil and type(SPt.CastSpellByName) == "function" then
                ok = pcall(SPt.CastSpellByName, tostring(sp))
            end
        end
    end
    if ok then
        r = "1"
        local n = (tonumber(rawget(_G, "SP_DONE")) or 0) + 1
        rawset(_G, "SP_DONE", tostring(n))
    end
    if type(cb) == "function" then pcall(cb, r) end
end

local function fresh(t, stamp, ttl)
    return t > 0 and type(stamp) == "number" and stamp > 0
        and t >= stamp and (t - stamp) <= ttl
end

local function cachedResult(op, a, t)
    if op == 1 then
        local e = CACHE.pos[a]
        if e and fresh(t, e.t, POS_TTL) then
            return true, e[1], e[2], e[3], e[4]
        end
        return false
    end
    if op == 2 then
        local e = CACHE.sight[a]
        if e and fresh(t, e.t, SIGHT_TTL) then return true, e.v end
        return false
    end
    if op == 6 then
        local e = CACHE.sightP[a]
        if e and fresh(t, e.t, SIGHT_P_TTL) then return true, e.v end
        return false
    end
    if op == 3 then
        local e = CACHE.attr[a]
        if e and fresh(t, e.t, ATTR_TTL) then
            return true, buildAttr(e.reac, e.dead, e.hp, e.mx)
        end
        return false
    end
    if op == 4 then
        if fresh(t, CACHE.unitsAt, BULK_TTL) then return true, CACHE.units end
        return false
    end
    if op == 7 then
        if fresh(t, CACHE.rangeAt, BULK_TTL) then return true, CACHE.range end
        return false
    end
    if op == 8 then
        if fresh(t, CACHE.lootAt, BULK_TTL) and CACHE.lootR == a then
            return true, CACHE.loot
        end
        return false
    end
    return false
end

local function callCbs(cbs, ok, a, b, c, d)
    if type(cbs) ~= "table" then return end
    for i = 1, #cbs do
        pcall(cbs[i], ok and a or nil, b, c, d)
    end
end

local function addCb(item, cb)
    if type(cb) == "function" then
        item.cbs[#item.cbs + 1] = cb
    end
end

local function enqueue(item, prio)
    if prio then
        table.insert(QUEUE, 1, item)
        return
    end
    QUEUE[#QUEUE + 1] = item
end

local function submit(op, a, b, cb, prio)
    if op == 10 or op == 11 or op == 12 then
        runLocal(op, cb)
        return
    end
    a = a or 0
    b = b or 0
    local t = now()
    local hit, r1, r2, r3, r4 = cachedResult(op, a, t)
    if hit then
        if type(cb) == "function" then pcall(cb, r1, r2, r3, r4) end
        return
    end
    local key = tostring(op) .. ":" .. tostring(a) .. ":" .. tostring(b)
    if INFLIGHT and INFLIGHT.key == key then
        addCb(INFLIGHT, cb)
        return
    end
    for i = 1, #QUEUE do
        local q = QUEUE[i]
        if q.key == key then
            addCb(q, cb)
            if prio and i > 1 then
                table.remove(QUEUE, i)
                table.insert(QUEUE, 1, q)
            end
            return
        end
    end
    local item = { op = op, a = a, b = b, key = key, cbs = {} }
    addCb(item, cb)
    enqueue(item, prio)
    if not TICKER and not FALLBACK then startTicker() end
    if not TICKING then P.Tick() end
end

local function writeRefPoint()
    local pxx, pyy = 0, 0
    if type(_G.UnitPosition) == "function" then
        local okp, ux, uy = pcall(_G.UnitPosition, "player")
        if okp and type(ux) == "number" and type(uy) == "number" then pxx, pyy = ux, uy end
    end
    _G.SP_REQ_PX = pxx
    _G.SP_REQ_PY = pyy
end

function P.Tick()
    if TICKING then return end
    TICKING = true
    local guard = 0
    while guard < 64 do
        guard = guard + 1
        local progressed = false
        if INFLIGHT then
            local resSeq = tonumber(rawget(_G, "SP_RES_SEQ")) or 0
            if resSeq >= INFLIGHT.seq then
                local req = INFLIGHT
                INFLIGHT = nil
                local r = rawget(_G, "SP_RES")
                local ok, a, b, c, d = pcall(decode, req.op, req, r)
                callCbs(req.cbs, ok, a, b, c, d)
                progressed = true
            elseif now() - INFLIGHT.t0 > 3.0 then
                local req = INFLIGHT
                INFLIGHT = nil
                for i = 1, #req.cbs do
                    pcall(req.cbs[i], nil)
                end
                progressed = true
            end
        end
        if not INFLIGHT and #QUEUE > 0 then
            local req = table.remove(QUEUE, 1)
            SEQ = SEQ + 1
            req.seq = SEQ
            req.t0 = now()
            INFLIGHT = req
            writeRefPoint()
            _G.SP_REQ_OP = req.op
            _G.SP_REQ_A = req.a
            _G.SP_REQ_B = req.b
            _G.SP_REQ_SEQ = SEQ
            progressed = true
        end
        if not progressed or INFLIGHT then break end
    end
    if not INFLIGHT and #QUEUE == 0 then stopTicker() end
    TICKING = false
end

function P.Query(op, a, b, cb)
    submit(tonumber(op) or 0, a or 0, b or 0, cb)
end

function P.Pending()
    return INFLIGHT ~= nil or #QUEUE > 0
end

function P.Ready()
    return rawget(_G, "SP_MAGIC") == "SPCOMPAT-OK"
end

function P.EngineNames()
    local sp = rawget(_G, "SP")
    if type(sp) ~= "table" then return {} end
    local t = {}
    for k, v in pairs(sp) do
        if type(v) == "function" then t[#t + 1] = k end
    end
    table.sort(t)
    return t
end

local function guidCounter(g)
    if type(g) ~= "string" then return nil end
    local tail = string.match(g, "([^-]+)$")
    if type(tail) ~= "string" then return nil end
    return tonumber(tail, 16)
end

local function setPlayerGuid()
    if type(_G.UnitGUID) == "function" then
        local ok, pg = pcall(_G.UnitGUID, "player")
        if ok and type(pg) == "string" then
            local c = guidCounter(pg)
            if c then _G.SP_PGUID = c end
        end
    end
end
P.SetPlayerGuid = setPlayerGuid

local function unitGuid(unit)
    if type(unit) ~= "string" then return nil end
    if string.find(unit, "^%a+%-%d+%-") then return unit end
    local g = nil
    if type(_G.UnitGUID) == "function" then
        local ok, gg = pcall(_G.UnitGUID, unit)
        if ok and type(gg) == "string" and gg ~= "" then g = gg end
    end
    return g
end

local function counterOf(x)
    if type(x) == "number" then return x end
    if type(x) ~= "string" then return nil end
    if string.find(x, "^%a+%-%d+%-") then
        return guidCounter(x)
    end
    if type(_G.UnitExists) == "function" and UnitExists(x) then
        return guidCounter(UnitGUID(x))
    end
    return nil
end

local playerZ = 0
local playerZAt = 0
local function playerZFromUnits(px, py, t)
    if t > 0 and playerZAt > 0 and t >= playerZAt and t - playerZAt < 0.25 and playerZ ~= 0 then
        return playerZ
    end
    playerZAt = t
    local best, bd = nil, 1e30
    for _, e in pairs(CACHE.units) do
        if e and type(e[1]) == "number" and type(e[2]) == "number" and type(e[3]) == "number" then
            local dx, dy = e[1] - px, e[2] - py
            local d = dx * dx + dy * dy
            if d < bd then bd = d; best = e[3] end
        end
    end
    if best then playerZ = best end
    return playerZ
end

function P.Position(unit)
    if not unit then unit = "player" end
    local g = unitGuid(unit)
    local c = g and guidCounter(g)
    if c then
        local e = CACHE.pos[c]
        if e then
            if not fresh(now(), e.t, SYNC_TTL) then submit(1, c) end
            return e[1], e[2], e[3]
        end
        submit(1, c)
    end
    if type(_G.UnitPosition) == "function" then
        local ok, x, y, z = pcall(_G.UnitPosition, unit)
        if ok and type(x) == "number" and type(y) == "number" then
            if unit == "player" and (type(z) ~= "number" or z == 0) then
                z = playerZFromUnits(x, y, now())
            end
            return x, y, z or 0
        end
    end
    return nil
end

function P.Facing(unit)
    if unit == nil or unit == "player" then
        if type(_G.GetPlayerFacing) == "function" then
            local ok, f = pcall(_G.GetPlayerFacing)
            if ok and type(f) == "number" then return f end
        end
    end
    local g = unitGuid(unit or "player")
    local c = g and guidCounter(g)
    if c then
        local e = CACHE.pos[c]
        if e then
            if not fresh(now(), e.t, SYNC_TTL) then submit(1, c) end
            return e[4]
        end
        submit(1, c)
    end
    return nil
end

function P.RequestPosition(unit, cb, prio)
    local g = unitGuid(unit or "player")
    local c = g and guidCounter(g)
    if not c then if type(cb) == "function" then cb(nil) end return end
    submit(1, c, 0, cb, prio)
end

function P.RequestFacing(unit, cb)
    local g = unitGuid(unit or "player")
    local c = g and guidCounter(g)
    if not c then if type(cb) == "function" then cb(nil) end return end
    submit(1, c, 0, function(x, y, z, f) if type(cb) == "function" then cb(f) end end)
end

function P.RequestSight(unit, cb)
    local c = counterOf(unit or "target")
    if not c then if type(cb) == "function" then cb(nil) end return end
    submit(2, c, 0, cb)
end

function P.RequestSightP(unit, cb, prio)
    local c = counterOf(unit or "target")
    if not c then if type(cb) == "function" then cb(nil) end return end
    submit(6, c, 0, cb, prio)
end

function P.RequestAttr(unit, cb)
    local c = counterOf(unit)
    if not c then if type(cb) == "function" then cb(nil) end return end
    submit(3, c, 0, cb)
end

function P.RequestUnits(cb)
    submit(4, 0, 0, cb)
end

function P.ScanRange(cb)
    submit(7, 0, 0, cb)
    return CACHE.range
end

function P.ScanLoot(cb, radius, mask)
    local r = tonumber(radius) or 0
    if r < 0 then r = 0 end
    if r > 200 then r = 200 end
    local b = tonumber(mask) or 0
    if b < 0 then b = 0 end
    local sp = rawget(_G, "SP")
    if type(sp) == "table" and type(sp.ScanLootNow) == "function" then
        writeRefPoint()
        _G.SP_REQ_A = r
        _G.SP_REQ_B = b
        local ok, cnt = pcall(sp.ScanLootNow)
        if ok and cnt ~= nil then
            local t = decode(8, { op = 8, a = r }, "1")
            if type(cb) == "function" then pcall(cb, t) end
            return t
        end
    end
    submit(8, r, b, cb, true)
    return CACHE.loot
end

function P.TargetG(g, cb)
    g = tonumber(g)
    if not g or g <= 0 then return nil end
    local sp = rawget(_G, "SP")
    if type(sp) == "table" and type(sp.TargetGNow) == "function" then
        _G.SP_REQ_A = g
        local ok, res = pcall(sp.TargetGNow)
        if ok and res ~= nil then
            local v = (res == "1") and true or nil
            if type(cb) == "function" then pcall(cb, v) end
            return true
        end
    end
    submit(9, g, 0, cb, true)
    return true
end

local SPt = rawget(_G, "SP")
if type(SPt) ~= "table" then
    SPt = {}
    rawset(_G, "SP", SPt)
end
SPt.ScanRange = P.ScanRange
SPt.TargetG = P.TargetG

function P.RequestRescan(cb)
    submit(5, 0, 0, cb)
end

function P.RequestTarget(mode, cb)
    local code = tonumber(mode)
    if not code or code <= 0 then return nil end
    _G.SP_CMD = code
    submit(10, 0, 0, cb)
    return true
end

function P.RequestAll(cb)
    setPlayerGuid()
    local tries = 0
    local function finish() if type(cb) == "function" then pcall(cb) end end
    local function afterUnits()
        local reqs = {}
        local pg = guidCounter(type(_G.UnitGUID) == "function" and UnitGUID("player") or "")
        local tg = guidCounter(type(_G.UnitGUID) == "function" and UnitGUID("target") or "")
        if pg then
            reqs[#reqs + 1] = { 1, pg }
            reqs[#reqs + 1] = { 2, pg }
            reqs[#reqs + 1] = { 3, pg }
        end
        if tg then
            reqs[#reqs + 1] = { 1, tg }
            reqs[#reqs + 1] = { 2, tg }
            reqs[#reqs + 1] = { 3, tg }
        end
        local left = #reqs
        if left == 0 then finish() return end
        for i = 1, #reqs do
            local q = reqs[i]
            submit(q[1], q[2], 0, function()
                left = left - 1
                if left <= 0 then finish() end
            end)
        end
    end
    local function tryUnits()
        submit(4, 0, 0, function(map)
            if (type(map) ~= "table" or next(map) == nil) and tries < 10 then
                tries = tries + 1
                if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
                    C_Timer.After(0.4, function() pcall(tryUnits) end)
                else
                    tryUnits()
                end
                return
            end
            afterUnits()
        end)
    end
    tryUnits()
end

function P.Units()
    if not fresh(now(), CACHE.unitsAt, SYNC_TTL) then submit(4) end
    return CACHE.units
end

function P.GUID(unit)
    if not unit then return nil end
    if type(unit) == "string" and string.find(unit, "^%a+%-%d+%-") then return unit end
    local g = unitGuid(unit)
    if type(g) == "string" then return g end
    return nil
end

function P.DistanceSquared(a, b)
    local x1, y1, z1 = P.Position(a)
    local x2, y2, z2 = P.Position(b)
    if not x1 or not x2 then return nil end
    local dx, dy, dz = x1 - x2, y1 - y2, (z1 or 0) - (z2 or 0)
    return dx * dx + dy * dy + dz * dz
end

function P.Distance(a, b)
    local d2 = P.DistanceSquared(a, b)
    if type(d2) == "number" and d2 >= 0 then return math.sqrt(d2) end
    return nil
end

function P.IsOutdoors()
    if type(_G.IsOutdoors) == "function" then
        local ok, v = pcall(_G.IsOutdoors)
        if ok then
            if type(v) == "number" then return v end
            if type(v) == "boolean" then return v and 1 or 0 end
        end
    end
    return nil
end

function P.ClosestUnit(entry)
    if entry == nil then return nil end
    if type(_G.ClosestUnitPosition) == "function" then
        local ok, cx, cy, cz = pcall(_G.ClosestUnitPosition, entry)
        if ok and type(cx) == "number" then return cx, cy, cz end
    end
    if type(P.ClosestUnitLua) == "function" then return P.ClosestUnitLua(entry) end
    return nil
end

function P.ClosestGameObject(entry)
    if entry == nil then return nil end
    if type(_G.ClosestGameObjectPosition) == "function" then
        local ok, cx, cy, cz = pcall(_G.ClosestGameObjectPosition, entry)
        if ok and type(cx) == "number" then return cx, cy, cz end
    end
    return nil
end

function P.Visible(unit)
    if type(_G.UnitIsVisible) == "function" then
        local ok, v = pcall(_G.UnitIsVisible, unit)
        if ok then return v end
    end
    return nil
end

function P.InRange(unit)
    if type(_G.UnitInRange) == "function" then
        local ok, v = pcall(_G.UnitInRange, unit)
        if ok then return v end
    end
    return nil
end

local function isGuid(s)
    return type(s) == "string" and string.find(s, "^%a+-%d+-") ~= nil
end

local function candidateTokens()
    local t = { "player", "target", "pet", "targettarget", "focus", "mouseover" }
    for i = 1, 4 do t[#t + 1] = "party" .. i end
    for i = 1, 40 do t[#t + 1] = "raid" .. i end
    if C_NamePlate and C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and plates then
            for i = 1, #plates do
                local u = plates[i]
                if type(u) == "string" then
                    t[#t + 1] = u
                elseif type(u) == "table" then
                    t[#t + 1] = u.namePlateUnitToken or u.UnitToken or u.unit
                end
            end
        end
    end
    return t
end

function P.Token(x)
    if x == nil then return nil end
    if not isGuid(x) then
        if UnitExists(x) then return x end
        return x
    end
    for _, u in ipairs(candidateTokens()) do
        if u and UnitExists(u) and UnitGUID(u) == x then return u end
    end
    return nil
end

function P.Entry(guid)
    if type(guid) ~= "string" then return nil end
    local parts = {}
    for p in string.gmatch(guid, "[^-]+") do parts[#parts + 1] = p end
    local head = parts[1]
    if head == "Creature" or head == "Vehicle" or head == "GameObject"
        or head == "Pet" then
        local n = tonumber(parts[6])
        if n and n > 0 then return n end
    end
    return nil
end

function P.ClosestUnitLua(entry)
    entry = tonumber(entry)
    if not entry then return nil end
    local px, py, pz = P.Position("player")
    if not px then return nil end
    local want = {}
    for _, u in ipairs(candidateTokens()) do
        if u and UnitExists(u) then
            local ok, g = pcall(UnitGUID, u)
            if ok and type(g) == "string" and P.Entry(g) == entry then
                local c = guidCounter(g)
                if c then want[c] = true end
            end
        end
    end
    local map = P.Units()
    local bx, by, bz, bd
    for c in pairs(want) do
        local p = map[c]
        if p then
            local dx, dy, dz = p[1] - px, p[2] - py, (p[3] or 0) - (pz or 0)
            local d2 = dx * dx + dy * dy + dz * dz
            if not bd or d2 < bd then bx, by, bz, bd = p[1], p[2], p[3], d2 end
        end
    end
    if bx then return bx, by, bz end
    return nil
end

function P.SelfTest()
    local r = {
        time = date and date("%Y-%m-%d %H:%M:%S") or "unknown",
        dll_ready = P.Ready(),
        engine_names = P.EngineNames(),
    }
    local x, y, z = P.Position("player")
    r.player = { x = x, y = y, z = z }
    r.player_guid = P.GUID("player")
    r.facing = P.Facing()
    r.outdoors = P.IsOutdoors()

    local tguid = P.GUID("target")
    r.target_guid = tguid
    if tguid then
        local tx, ty, tz = P.Position("target")
        r.target = { x = tx, y = ty, z = tz }
        r.distance = P.Distance("player", "target")
        local entry = P.Entry(tguid)
        r.target_entry = entry
        if entry then
            local cx, cy, cz = P.ClosestUnit(entry)
            r.closest = { x = cx, y = cy, z = cz }
        end
    end
    if type(SPCompatResults) == "table" then
        SPCompatResults.Units = r
    end
    return r
end

local function attrFromToken(tok)
    if type(tok) ~= "string" or type(_G.UnitExists) ~= "function" then return nil end
    if not UnitExists(tok) then return nil end
    local g = type(_G.UnitGUID) == "function" and UnitGUID(tok) or nil
    if type(g) ~= "string" then return nil end
    local hp = UnitHealth and UnitHealth(tok) or nil
    local mx = UnitHealthMax and UnitHealthMax(tok) or nil
    local reac = 4
    if type(_G.UnitReaction) == "function" then
        reac = UnitReaction("player", tok) or 4
    end
    local dead = false
    if type(_G.UnitIsDead) == "function" then
        dead = UnitIsDead(tok) and true or false
    end
    if hp ~= nil and hp <= 0 then dead = true end
    local enemy, friend = nil, nil
    if type(_G.UnitCanAttack) == "function" then
        enemy = UnitCanAttack("player", tok) and true or false
    end
    if type(_G.UnitIsEnemy) == "function" then
        enemy = UnitIsEnemy("player", tok) and true or false
    end
    if type(_G.UnitIsFriend) == "function" then
        friend = UnitIsFriend("player", tok) and true or false
    end
    local a = buildAttr(reac, dead, hp, mx)
    if not a then return nil end
    if enemy ~= nil then a.enemy = enemy; a.attackable = enemy end
    if friend ~= nil then a.friend = friend end
    if type(_G.UnitIsPlayer) == "function" then
        local okp, v = pcall(UnitIsPlayer, tok)
        if okp then a.isPlayer = v and true or false end
    end
    return a
end

function P.Attr(x)
    if x == nil then return nil end
    local c = counterOf(x)
    if c then
        local e = CACHE.attr[c]
        if e then
            if not fresh(now(), e.t, SYNC_TTL) then submit(3, c) end
            if fresh(now(), e.t, 2.0) then return buildAttr(e.reac, e.dead, e.hp, e.mx) end
        else
            submit(3, c)
        end
    end
    if type(x) == "string" and not isGuid(x) then
        return attrFromToken(x)
    end
    return nil
end

function P.Attrs()
    local map = P.Units()
    local out = {}
    for c, e in pairs(map) do
        if e.reac and e.reac >= 1 then
            out[c] = buildAttr(e.reac, e.dead, e.hp, e.max)
        end
    end
    return out
end

function P.RefreshAttrs()
    return P.Attrs()
end

function P.AttrCount()
    local n = 0
    for _ in pairs(P.Attrs()) do n = n + 1 end
    return n
end

function P.Health(x) local a = P.Attr(x); return a and a.hp or nil end
function P.HealthMax(x) local a = P.Attr(x); return a and a.max or nil end
function P.Alive(x) local a = P.Attr(x); return a and (not a.dead) or nil end
function P.Dead(x) local a = P.Attr(x); return a and a.dead or nil end
function P.Attackable(x) local a = P.Attr(x); return a and a.attackable or nil end
function P.Reaction(x) local a = P.Attr(x); return a and a.reaction or nil end
function P.IsPlayer(x) local a = P.Attr(x); return a and a.isPlayer or nil end
function P.Enemy(x) local a = P.Attr(x); return a and a.enemy or nil end
function P.Friend(x) local a = P.Attr(x); return a and a.friend or nil end

function P.Sight(x)
    if x == nil then x = "target" end
    local c = counterOf(x)
    if not c then return nil end
    local pc = counterOf("player")
    if pc and c == pc then return 1 end
    local e = CACHE.sight[c]
    if e and now() - (e.t or 0) <= 1.0 then return e.v end
    submit(2, c)
    if e and now() - (e.t or 0) <= 2.0 then return e.v end
    return nil
end

function P.SightP(x)
    if x == nil then x = "target" end
    local c = counterOf(x)
    if not c then return nil end
    local pc = counterOf("player")
    if pc and c == pc then return 1 end
    local e = CACHE.sightP[c]
    if e and now() - (e.t or 0) <= 1.0 then return e.v end
    submit(6, c)
    if e and now() - (e.t or 0) <= 2.0 then return e.v end
    return nil
end

local function clearCache()
    for _, k in ipairs({ "pos", "sight", "sightP", "attr" }) do
        local t = CACHE[k]
        for g in pairs(t) do t[g] = nil end
    end
    CACHE.units = {}
    CACHE.unitsAt = 0
    CACHE.range = {}
    CACHE.rangeAt = 0
    CACHE.loot = {}
    CACHE.lootAt = 0
    CACHE.lootR = 0
    playerZ = 0
    playerZAt = 0
    if INFLIGHT and INFLIGHT.cbs then
        for i = 1, #INFLIGHT.cbs do pcall(INFLIGHT.cbs[i], nil) end
    end
    INFLIGHT = nil
    for i = #QUEUE, 1, -1 do
        local q = table.remove(QUEUE, i)
        if q.cbs then
            for j = 1, #q.cbs do pcall(q.cbs[j], nil) end
        end
    end
    stopTicker()
end
P.ClearCache = clearCache

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("LOADING_SCREEN_ENABLED")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
local selfTestDone = false
local lastAreaRescan = 0
frame:SetScript("OnEvent", function(self, evt)
    if evt == "PLAYER_LOGIN" or evt == "PLAYER_LOGOUT"
        or evt == "PLAYER_ENTERING_WORLD" or evt == "LOADING_SCREEN_ENABLED" then
        clearCache()
    end
    setPlayerGuid()
    if evt == "PLAYER_ENTERING_WORLD" then
        pcall(P.RequestRescan)
        local first = not selfTestDone
        selfTestDone = true
        if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
            C_Timer.After(0.5, function()
                pcall(P.RequestRescan)
                if first then
                    C_Timer.After(0.5, function()
                        pcall(P.RequestAll, function() pcall(P.SelfTest) end)
                    end)
                end
            end)
            C_Timer.After(2.0, function() pcall(P.RequestRescan) end)
        else
            pcall(P.RequestRescan)
        end
    elseif evt == "ZONE_CHANGED_NEW_AREA" then
        local t = now()
        if lastAreaRescan == 0 or t > lastAreaRescan + 1.0 then
            lastAreaRescan = t
            pcall(P.RequestRescan)
        end
    end
end)
P.frame = frame

local function losReport(arg)
    local lim = tonumber(arg) or 60
    local function show()
        local px, py, pz = P.Position("player")
        if not px then print("LOS: 无玩家位置") return end
        local units = P.Units()
        local t = {}
        for c, e in pairs(units) do
            if e and e[1] and e[2] and e[3] then
                local dx, dy, dz = e[1] - px, e[2] - py, e[3] - pz
                local d = math.sqrt(dx * dx + dy * dy + dz * dz)
                if d <= lim then t[#t + 1] = { d, c } end
            end
        end
        table.sort(t, function(a, b) return a[1] < b[1] end)
        print(string.format("LOS magic=%s cnt=%s near=%d (<=%d)", tostring(rawget(_G, "SP_MAGIC")), tostring(rawget(_G, "SP_COUNT")), #t, lim))
        for i = 1, math.min(#t, 25) do
            local d, c = t[i][1], t[i][2]
            local los = P.Sight(c)
            local a = P.Attr(c)
            print(string.format("%5.1f g=%x los=%s hp=%s/%s reac=%s", d, c, tostring(los),
                tostring(a and a.hp), tostring(a and a.max), tostring(a and a.reaction)))
        end
    end
    pcall(P.RequestAll, show)
end
SLASH_SPLOS1 = "/los"
SlashCmdList["SPLOS"] = losReport
