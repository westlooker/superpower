
local P = SPCompat.Units
if type(P) ~= "table" then return end

local UX = {}
local timers = {}
local timerSeq = 0
local enemyCursor = 0
local rangeConeFactor = 1.0
local behindThreshold = math.pi / 2

local function tok(x)
    return P.Token(x or "player")
end

local function minBy(list, fn)
    local best, bestVal = nil, nil
    for _, u in ipairs(list) do
        local v = fn(u)
        if v ~= nil and (bestVal == nil or v < bestVal) then best, bestVal = u, v end
    end
    return best
end

local function maxBy(list, fn)
    local best, bestVal = nil, nil
    for _, u in ipairs(list) do
        local v = fn(u)
        if v ~= nil and (bestVal == nil or v > bestVal) then best, bestVal = u, v end
    end
    return best
end

local function enemies()
    local out, seen = {}, {}
    local list = { "target", "mouseover" }
    if C_NamePlate and C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and plates then
            for i = 1, #plates do
                local u = plates[i]
                if type(u) == "table" then u = u.namePlateUnitToken or u.UnitToken or u.unit end
                if type(u) == "string" then list[#list + 1] = u end
            end
        end
    end
    for _, u in ipairs(list) do
        if u and not seen[u] and UnitExists(u) and UnitCanAttack("player", u)
            and not UnitIsDeadOrGhost(u) then
            seen[u] = true
            out[#out + 1] = u
        end
    end
    return out
end

local function targetGuid(u)
    local g = P.GUID(u)
    if g then return g end
    return u
end

local function doTarget(u)
    return nil
end

function UX.position(unit)
    return P.Position(unit or "player")
end

function UX.facing(unit)
    return P.Facing(unit)
end

function UX.isOutdoors()
    return P.IsOutdoors()
end

function UX.distanceBetween(a, b, mode)
    local ax, ay, az = P.Position(a)
    local bx, by, bz = P.Position(b)
    if not ax or not bx then return nil end
    az, bz = az or 0, bz or 0
    local dx, dy, dz = ax - bx, ay - by, az - bz
    local length = math.sqrt(dx * dx + dy * dy + dz * dz)
    if mode == "meleeAutoAttack" and math.abs(dz) < 6.0 then
        local flat = math.sqrt(dx * dx + dy * dy)
        local reach = math.max(1.5 + 1.5 + 1.3333334, 5.0)
        return math.max(0, flat - reach)
    elseif mode == "meleeAutoAttack" then
        return length
    elseif mode == "AoE" or mode == "chains" then
        return length
    else
        return length
    end
end

function UX.inSight(a, b)
    return P.Sight(b or a or "target")
end

function UX.screenPos(unit, padding)
    local u = tok(unit)
    if not u or not UnitExists(u) then return nil end
    local pad = tonumber(padding) or 0
    local np = C_NamePlate and C_NamePlate.GetNamePlateForUnit
        and C_NamePlate.GetNamePlateForUnit(u) or nil
    if np and np.GetCenter then
        local ok, x, y = pcall(np.GetCenter, np)
        if ok and type(x) == "number" then
            local scale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
            local sw, sh
            if GetScreenWidth then sw, sh = GetScreenWidth(), GetScreenHeight() end
            if not sw or sw <= 0 then
                sw = WorldFrame and WorldFrame.GetWidth and WorldFrame:GetWidth() or 1920
                sh = WorldFrame and WorldFrame.GetHeight and WorldFrame:GetHeight() or 1080
            end
            local px, py = x * scale, y * scale
            if px >= -pad and px <= sw + pad and py >= -pad and py <= sh + pad then
                return true
            end
            return nil
        end
    end
    local px, py = P.Position("player")
    local ux2, uy2 = P.Position(u)
    local f = P.Facing()
    if not px or not ux2 or not f then return nil end
    local dx, dy = ux2 - px, uy2 - py
    local d2 = dx * dx + dy * dy
    if d2 > 60 * 60 then return nil end
    if d2 < 1 then return true end
    local d = math.sqrt(d2)
    local cosv = (dx * math.sin(f) + dy * math.cos(f)) / d
    if cosv > 1 then cosv = 1 elseif cosv < -1 then cosv = -1 end
    if math.acos(cosv) <= math.rad(55) then return true end
    return nil
end

function UX.behind(a, b)
    if a == b then return nil end
    local ax, ay = P.Position(a)
    local bx, by = P.Position(b)
    if not ax or not bx then return nil end
    local f = P.Facing(b)
    if not f then return nil end
    local dx, dy = ax - bx, ay - by
    local norm = math.sqrt(dx * dx + dy * dy)
    if norm < 1e-4 then return nil end
    local fx, fy = math.sin(f), math.cos(f)
    local cosv = (dx * fx + dy * fy) / norm
    if cosv > 1 then cosv = 1 elseif cosv < -1 then cosv = -1 end
    return math.acos(cosv) >= behindThreshold
end

function UX.behindThreshold(sub, v)
    local val
    if type(sub) == "string" and string.lower(sub) == "set" then
        val = tonumber(v)
    else
        val = tonumber(sub)
    end
    if val then
        if val < 0 then val = 0 elseif val > math.pi then val = math.pi end
        behindThreshold = val
    end
    return behindThreshold
end

local tickFrame
local function callNamed(name)
    local fn = _G[name]
    if type(fn) == "function" then pcall(fn) end
end
local function stopFallbackIfIdle()
    if not tickFrame then return end
    local any = false
    for _, t in pairs(timers) do
        if not t.handle then any = true break end
    end
    if not any then
        tickFrame:SetScript("OnUpdate", nil)
        tickFrame:Hide()
    end
end
local function ensureFallback()
    if not tickFrame then
        tickFrame = CreateFrame("Frame")
        tickFrame:SetScript("OnUpdate", function(self, e)
            for id, t in pairs(timers) do
                if not t.handle then
                    t.left = t.left - e
                    if t.left <= 0 then
                        if t.repeating then t.left = t.repeatDelay else timers[id] = nil end
                        callNamed(t.name)
                    end
                end
            end
        end)
    end
    tickFrame:Show()
end

function UX.timer(action, a, b, c)
    if action == "arm" then
        local delay = tonumber(a) or 0
        local repeatMs = tonumber(b) or 0
        local name = c or "SPTimer"
        timerSeq = timerSeq + 1
        local id = name .. "#" .. timerSeq
        local ent = { delay = delay / 1000, repeatDelay = repeatMs / 1000,
                      repeating = repeatMs > 0, left = delay / 1000, name = name }
        if type(C_Timer) == "table" and type(C_Timer.NewTimer) == "function" then
            if repeatMs > 0 then
                ent.handle = C_Timer.NewTicker(repeatMs / 1000, function() callNamed(name) end)
            else
                ent.handle = C_Timer.NewTimer(delay / 1000, function()
                    timers[id] = nil
                    callNamed(name)
                end)
            end
        else
            ensureFallback()
        end
        timers[id] = ent
        return id
    elseif action == "disarm" or action == "cancel" then
        local t = timers[a]
        if t and t.handle and type(t.handle.Cancel) == "function" then
            pcall(t.handle.Cancel, t.handle)
        end
        timers[a] = nil
        stopFallbackIfIdle()
        return true
    end
    return nil
end

local targetCodes = {
    nearestEnemy = 1,
    nearestEnemyInCycle = 1,
    nextEnemyInCycle = 1,
    previousEnemyInCycle = 1,
    nextEnemyConsideringDistance = 1,
    previousEnemyConsideringDistance = 1,
    nextMarkedEnemyInCycle = 1,
    previousMarkedEnemyInCycle = 1,
    mostHP = 1,
    worldBoss = 1,
}

local function pickTarget(mode)
    local code = targetCodes[mode] or tonumber(mode)
    if not code or code <= 0 then return nil end
    if type(P.RequestTarget) == "function" then
        if P.RequestTarget(code) then return true end
        return nil
    end
    _G.SP_CMD = code
    return true
end

function UX.target(sub, value)
    if sub == "rangeCone" then
        rangeConeFactor = tonumber(value) or rangeConeFactor
        return true
    end
    return pickTarget(sub)
end

local function pack(...)
    return { n = select("#", ...), ... }
end

local spCommands = {
    position = UX.position, facing = UX.facing, isOutdoors = UX.isOutdoors,
    distanceBetween = UX.distanceBetween, inSight = UX.inSight, behind = UX.behind,
    behindThreshold = UX.behindThreshold, screenPos = UX.screenPos,
    timer = UX.timer, target = UX.target,
}

_G.SPunit = function(cmd, ...)
    local fn = type(cmd) == "string" and spCommands[cmd] or nil
    if type(fn) ~= "function" then return nil end
    local r = pack(pcall(fn, ...))
    if not r[1] then return nil end
    if r.n < 2 then return nil end
    return unpack(r, 2, r.n)
end

_G.SPunitRangeConeFactor = function() return rangeConeFactor end

UX.timers = timers
_G.SPunitCompat = UX
