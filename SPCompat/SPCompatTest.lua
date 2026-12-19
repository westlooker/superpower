
SPCompatTestResults = SPCompatTestResults or {}

local function pack(...) return { n = select("#", ...), ... } end

local lines, npass, nfail

local function fmt(v)
    local t = type(v)
    if t == "string" then
        if #v > 60 then v = v:sub(1, 60) .. "..." end
        return '"' .. v .. '"'
    elseif t == "table" then
        local n = 0
        for _ in pairs(v) do n = n + 1 end
        return "table(" .. n .. ")"
    elseif t == "boolean" then
        return v and "true" or "false"
    elseif t == "number" then
        if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
        return string.format("%.4f", v)
    elseif v == nil then
        return "nil"
    end
    return t
end

local function detail(r)
    if r.n < 2 then return "无返回值" end
    local p = {}
    for i = 2, math.min(r.n, 8) do p[#p + 1] = fmt(r[i]) end
    return table.concat(p, ", ")
end

local function record(name, ok, msg)
    if ok then npass = npass + 1 else nfail = nfail + 1 end
    lines[#lines + 1] = string.format("[%s] %s :: %s", ok and "通过" or "失败", name, tostring(msg))
end

local function call(name, fn, checker, ...)
    if type(fn) ~= "function" then
        record(name, false, "缺失或不是函数（类型=" .. type(fn) .. ")")
        return nil
    end
    local r = pack(pcall(fn, ...))
    if not r[1] then record(name, false, "Lua 报错：" .. tostring(r[2])) return nil end
    local ok, why = true, ""
    if checker then ok, why = checker(r) end
    local msg = detail(r)
    if why and why ~= "" then msg = msg .. "  <" .. why .. ">" end
    record(name, ok, msg)
    return r
end

local function ty(...)
    local want = { ... }
    return function(r)
        if r.n < 2 then return false, "应为 " .. table.concat(want, "/") .. "，但没有返回值" end
        local t = type(r[2])
        for _, w in ipairs(want) do if t == w then return true, "" end end
        return false, "应为 " .. table.concat(want, "/") .. "，实得 " .. t
    end
end
local function isnil(r)
    if r[2] == nil then return true, "" end
    return false, "应为 nil"
end
local function nonval(r)
    if r.n < 2 or r[2] == nil then return true, "" end
    return false, "应为空或 nil"
end
local function eq1(v)
    return function(r)
        if r[2] == v then return true, "" end
        return false, "应为 " .. fmt(v)
    end
end
local function is01nil(r)
    local v = r[2]
    if v == nil or v == 0 or v == 1 then return true, "" end
    return false, "应为 0/1/nil"
end
local function nonempty_table(r)
    if type(r[2]) ~= "table" then return false, "应为 table" end
    for _ in pairs(r[2]) do return true, "" end
    return true, "（空表）"
end

local function exists_fn(name)
    local g = _G[name]
    local ok = type(g) == "function"
    record(name, ok, "type=" .. type(g))
    return ok
end

local function exists_tbl(name)
    local g = _G[name]
    local ok = type(g) == "table"
    record(name, ok, "type=" .. type(g))
    return ok
end

local function probe_spell()
    local sid, sname
    if type(SPCompat) == "table" and type(SPCompat.ProbeSpellId) == "function" then
        local ok, a, b = pcall(SPCompat.ProbeSpellId)
        if ok then sid, sname = a, b end
    end
    if not sid then sid, sname = 686, "Shadow Bolt" end
    return sid, sname
end

local function probe_entry()
    local e
    local ok, g = pcall(UnitGUID, "target")
    if ok and type(g) == "string" then
        local parts = {}
        for p in string.gmatch(g, "[^-]+") do parts[#parts + 1] = p end
        if parts[1] == "Creature" and parts[6] then e = tonumber(parts[6]) end
    end
    return e or 1
end

local function runChecks(auto, P)
    local magic = rawget(_G, "SP_MAGIC")
    record("SP_MAGIC", magic == "SPCOMPAT-OK", "value=" .. fmt(magic))
    local tick = rawget(_G, "SP_TICK")
    record("SP_TICK", tonumber(tick) ~= nil and tonumber(tick) > 0, "value=" .. fmt(tick))
    local cnt = rawget(_G, "SP_COUNT")
    record("SP_COUNT", tonumber(cnt) ~= nil and tonumber(cnt) >= 0, "value=" .. fmt(cnt))
    local units = rawget(_G, "SP_UNITS")
    if type(units) == "string" and #units > 0 then
        record("SP_UNITS", true, "len=" .. #units .. " sample=" .. fmt(units:sub(1, 80)))
    else
        record("SP_UNITS", false, "type=" .. type(units) .. " value=" .. fmt(units))
    end
    local arrays = rawget(_G, "SP_ARRAYS")
    record("SP_ARRAYS", arrays == nil or type(arrays) == "string", "type=" .. type(arrays) .. " value=" .. fmt(arrays))
    local pguid = rawget(_G, "SP_PGUID")
    record("SP_PGUID", type(pguid) == "number", "value=" .. fmt(pguid))
    local cmd = rawget(_G, "SP_CMD")
    record("SP_CMD", cmd == nil or type(cmd) == "number" or tonumber(cmd) ~= nil, "type=" .. type(cmd) .. " value=" .. fmt(cmd))
    local done = rawget(_G, "SP_DONE")
    record("SP_DONE", done == nil or type(done) == "number" or tonumber(done) ~= nil, "type=" .. type(done) .. " value=" .. fmt(done))

    local SPt = rawget(_G, "SP")
    record("SP table", type(SPt) == "table", "type=" .. type(SPt))
    record("SP.CastSpellByName", type(SPt) == "table" and type(SPt.CastSpellByName) == "function", "type=" .. (type(SPt) == "table" and type(SPt.CastSpellByName) or "n/a"))
    record("SP.CastSpellByID", type(SPt) == "table" and type(SPt.CastSpellByID) == "function", "type=" .. (type(SPt) == "table" and type(SPt.CastSpellByID) or "n/a"))

    local U = rawget(_G, "SPunit")
    record("SPunit function", type(U) == "function", "type=" .. type(U))
    if type(U) == "function" then
        call('SPunit("position","player")', U, function(r) return type(r[2]) == "number" and type(r[3]) == "number" and type(r[4]) == "number", "应为 3 个数字" end, "position", "player")
        call('SPunit("facing")', U, ty("number"), "facing")
        call('SPunit("distanceBetween","player","player")', U, function(r) return r[2] == 0, "应为 0" end, "distanceBetween", "player", "player")
        call('SPunit("inSight","player")', U, eq1(1), "inSight", "player")
        call('SPunit("inSight","target")', U, function(r) return r[2] == nil or r[2] == 0 or r[2] == 1, "应为 0/1/nil" end, "inSight", "target")
        call('SPunit("behind","player","player")', U, isnil, "behind", "player", "player")
        call('SPunit("behind","player","target")', U, ty("boolean", "nil"), "behind", "player", "target")
        call('SPunit("behindThreshold")', U, ty("number"), "behindThreshold")
        call('SPunit("screenPos","player")', U, ty("boolean", "nil"), "screenPos", "player")
        call('SPunit("isOutdoors")', U, is01nil, "isOutdoors")
        local tr = call('SPunit("timer","arm")', U, ty("string"), "timer", "arm", 2000, 0, "__sptest_timer")
        local tid = tr and tr[2] or "__sptest_timer"
        call('SPunit("timer","disarm")', U, eq1(true), "timer", "disarm", tid)
        call('SPunit("target","__invalid__")', U, isnil, "target", "__invalid__")
        call('SPunit("version")（已删）', U, isnil, "version")
        call('SPunit("nop")（已删）', U, isnil, "nop")
        call('SPunit("castAOE")（已删）', U, isnil, "castAOE")
    end

    local Uc = rawget(_G, "SPCompat")
    record("SPCompat table", type(Uc) == "table", "type=" .. type(Uc))
    record("SPCompat.Units table", type(P) == "table", "type=" .. type(P))
    if type(P) == "table" then
        call("Units.Position('player')", P.Position, function(r) return type(r[2]) == "number" and type(r[3]) == "number" and type(r[4]) == "number", "应为 3 个数字" end, "player")
        call("Units.Units()", P.Units, ty("table"))
        call("Units.Facing()", P.Facing, ty("number"))
        call("Units.Distance('player','player')", P.Distance, eq1(0), "player", "player")
        call("Units.DistanceSquared('player','player')", P.DistanceSquared, eq1(0), "player", "player")
        call("Units.IsOutdoors()", P.IsOutdoors, is01nil)
        call("Units.GUID('player')", P.GUID, ty("string"), "player")
        call("Units.Token('player')", P.Token, function(r) return r[2] == "player", "应为 'player'" end, "player")
        call("Units.Entry(guid)", P.Entry, ty("number", "nil"), UnitGUID("player") or "Player-0-0-0-0-0-0")
        call("Units.Attr('player')", P.Attr, ty("table", "nil"), "player")
        call("Units.Attrs()", P.Attrs, ty("table"))
        call("Units.AttrCount()", P.AttrCount, ty("number"))
        call("Units.RefreshAttrs()", P.RefreshAttrs, ty("table"))
        call("Units.Health('player')", P.Health, ty("number"), "player")
        call("Units.HealthMax('player')", P.HealthMax, ty("number"), "player")
        call("Units.Alive('player')", P.Alive, ty("boolean", "nil"), "player")
        call("Units.Dead('player')", P.Dead, ty("boolean", "nil"), "player")
        call("Units.Attackable('player')", P.Attackable, ty("boolean", "nil"), "player")
        call("Units.Enemy('player')", P.Enemy, ty("boolean", "nil"), "player")
        call("Units.Friend('player')", P.Friend, ty("boolean", "nil"), "player")
        call("Units.Reaction('player')", P.Reaction, ty("number", "nil"), "player")
        call("Units.IsPlayer('player')", P.IsPlayer, ty("boolean", "nil"), "player")
        call("Units.Sight('player')", P.Sight, eq1(1), "player")
        call("Units.Sight('target')", P.Sight, is01nil, "target")
        call("Units.Visible('player')", P.Visible, ty("boolean"), "player")
        call("Units.InRange('player')", P.InRange, ty("boolean", "nil"), "player")
        local entry = probe_entry()
        call("Units.ClosestUnit(entry)", P.ClosestUnit, function(r) return r[2] == nil or type(r[2]) == "number", "数字或 nil" end, entry)
        call("Units.ClosestUnitLua(entry)", P.ClosestUnitLua, function(r) return r[2] == nil or type(r[2]) == "number", "数字或 nil" end, entry)
        call("Units.ClosestGameObject(entry)", P.ClosestGameObject, function(r) return r[2] == nil or type(r[2]) == "number", "数字或 nil" end, entry)
        call("Units.Ready()", P.Ready, eq1(true))
        call("Units.SelfTest()", P.SelfTest, ty("table"))
        record("/los slash", type(SlashCmdList) == "table" and type(SlashCmdList["SPLOS"]) == "function", "SlashCmdList.SPLOS=" .. type(SlashCmdList and SlashCmdList["SPLOS"]))
    end

    record("SPCompatSelfTest", type(_G.SPCompatSelfTest) == "function", "type=" .. type(_G.SPCompatSelfTest))
    record("/spcompat slash", type(SlashCmdList) == "table" and type(SlashCmdList["SPCOMPAT"]) == "function", "SlashCmdList.SPCOMPAT=" .. type(SlashCmdList and SlashCmdList["SPCOMPAT"]))
    record("SPCompatResults", SPCompatResults == nil or type(SPCompatResults) == "table", "type=" .. type(SPCompatResults))

    record("SPunitCompat", type(rawget(_G, "SPunitCompat")) == "table", "type=" .. type(rawget(_G, "SPunitCompat")))
    call("SPunitRangeConeFactor()", rawget(_G, "SPunitRangeConeFactor"), ty("number"))

    local compatFns = {
        "GetSpellRecField", "GetSpellRec", "GetSpellNameAndRankForId", "GetSpellIdForName",
        "GetSpellSlotTypeIdForName", "GetSpellIdCooldown", "GetItemIdCooldown",
        "GetPlayerBuff", "GetPlayerBuffTexture", "GetPlayerBuffApplications", "GetPlayerBuffTimeLeft",
        "CancelPlayerBuff", "GetUnitField", "GetUnitData", "FindPlayerItemSlot", "GetBagItem",
        "GetBagItems", "GetEquippedItem", "GetItemIconTexture", "GetItemStatsField",
        "GetItemIdCooldownAlias", "GetCurrentCastingInfo", "GetCastInfo", "GetSpellDuration",
        "UseItemIdOrName", "UseTrinket", "GetTrinkets", "GetTrinketCooldown",
        "CastSpellByNameNoQueue", "QueueSpellByName", "QueueScript", "PlayerIsMoving",
        "PlayerIsSwimming", "TargetByName", "GetUnitGUID", "GetSuperMacroInfo",
        "RunSuperMacro", "ChannelStopCastingNextTick",
    }
    local C = Uc
    local missing = {}
    for _, n in ipairs(compatFns) do
        local gok = type(_G[n]) == "function"
        local cok = type(C) == "table" and type(C[n]) == "function"
        if not (gok and cok) then missing[#missing + 1] = n .. "(g=" .. type(_G[n]) .. ",c=" .. (type(C) == "table" and type(C[n]) or "n/a") .. ")" end
    end
    record("兼容函数 x" .. #compatFns .. "（全局+SPCompat）", #missing == 0, #missing == 0 and "全部存在" or ("缺失：" .. table.concat(missing, "; ")))

    local sid, sname = probe_spell()
    local f = _G
    call("GetSpellRecField(sid,'name')", f.GetSpellRecField, ty("string"), sid, "name")
    call("GetSpellRec(sid)", f.GetSpellRec, ty("table"), sid)
    call("GetSpellNameAndRankForId(sid)", f.GetSpellNameAndRankForId, ty("string"), sid)
    call("GetSpellIdForName(sname)", f.GetSpellIdForName, ty("number"), sname)
    call("GetSpellSlotTypeIdForName(sname)", f.GetSpellSlotTypeIdForName, ty("number", "nil"), sname)
    call("GetSpellIdCooldown(sid)", f.GetSpellIdCooldown, ty("table"), sid)
    call("GetItemIdCooldown(5512)", f.GetItemIdCooldown, ty("table", "nil"), 5512)
    call("GetItemIdCooldownAlias(5512)", f.GetItemIdCooldownAlias, ty("table", "nil"), 5512)
    call("GetPlayerBuff(1,'HELPFUL')", f.GetPlayerBuff, eq1(1), 1, "HELPFUL")
    call("GetPlayerBuff(1,'HARMFUL')", f.GetPlayerBuff, eq1(-1), 1, "HARMFUL")
    call("GetPlayerBuffTexture(1)", f.GetPlayerBuffTexture, ty("number", "string", "nil"), 1)
    call("GetPlayerBuffApplications(1)", f.GetPlayerBuffApplications, ty("number", "nil"), 1)
    call("GetPlayerBuffTimeLeft(1)", f.GetPlayerBuffTimeLeft, ty("number"), 1)
    call("CancelPlayerBuff(nil)", f.CancelPlayerBuff, nonval, nil)
    call("GetUnitField('player','health')", f.GetUnitField, ty("number"), "player", "health")
    call("GetUnitField('player','maxHealth')", f.GetUnitField, ty("number"), "player", "maxHealth")
    call("GetUnitField('player','power')", f.GetUnitField, ty("number"), "player", "power")
    call("GetUnitField('player','aura')", f.GetUnitField, ty("table"), "player", "aura")
    call("GetUnitField('player','baseAttackTime')", f.GetUnitField, ty("number", "nil"), "player", "baseAttackTime")
    call("GetUnitField('player','resistances')", f.GetUnitField, ty("table"), "player", "resistances")
    call("GetUnitField('player','modCastSpeed')（已删）", f.GetUnitField, isnil, "player", "modCastSpeed")
    call("GetUnitData('player')", f.GetUnitData, ty("table"), "player")
    call("FindPlayerItemSlot('__nope__')", f.FindPlayerItemSlot, ty("nil"), "__nope__")
    call("GetBagItem(0,1)", f.GetBagItem, ty("number", "nil"), 0, 1)
    call("GetBagItems()", f.GetBagItems, ty("table"))
    call("GetEquippedItem(13)", f.GetEquippedItem, ty("number", "nil"), 13)
    call("GetItemIconTexture(5512)", f.GetItemIconTexture, ty("string", "nil"), 5512)
    call("GetItemStatsField(5512,'stat')", f.GetItemStatsField, ty("table", "nil"), 5512, "stat")
    call("GetCurrentCastingInfo()", f.GetCurrentCastingInfo, ty("number", "nil"))
    call("GetCastInfo()", f.GetCastInfo, ty("table", "nil"))
    call("GetSpellDuration(sid)", f.GetSpellDuration, ty("number", "nil"), sid)
    call("UseItemIdOrName('__nope__')", f.UseItemIdOrName, eq1(false), "__nope__")
    call("GetTrinkets()", f.GetTrinkets, ty("table"))
    call("GetTrinketCooldown(13)", f.GetTrinketCooldown, ty("table", "nil"), 13)
    record("QueueScript（仅验存在）", type(_G.QueueScript) == "function", "跳过调用：会执行脚本")
    call("PlayerIsMoving()", f.PlayerIsMoving, ty("boolean"))
    call("PlayerIsSwimming()", f.PlayerIsSwimming, ty("boolean"))
    call("GetUnitGUID('player')", f.GetUnitGUID, ty("string"), "player")
    call("GetSuperMacroInfo()", f.GetSuperMacroInfo, isnil)
    call("RunSuperMacro()", f.RunSuperMacro, eq1(false))
    call("GetSpellCastTimeInfo(sname)", f.GetSpellCastTimeInfo, ty("string", "nil"), sname)
    for _, n in ipairs({"UseTrinket", "CastSpellByNameNoQueue", "QueueSpellByName", "TargetByName", "ChannelStopCastingNextTick"}) do
        record(n .. "（仅验存在）", type(_G[n]) == "function", "跳过调用：有副作用")
    end
    local api = rawget(_G, "SPAPI")
    record("SPAPI", type(api) == "table", "type=" .. type(api))
    if type(api) == "table" then
        local bad = {}
        for _, n in ipairs({"GetSpellField", "GetSpellRecord", "GetSpellNameById", "GetSpellIdFromName", "GetUnitFieldValue", "FindPlayerItemSlot", "GetItemFieldValue", "GetSpellCastTimeInfo", "GetEffectiveSpellCastTime", "GetEffectiveAttackSpeed"}) do
            if type(api[n]) ~= "function" then bad[#bad + 1] = n end
        end
        record("SPAPI aliases", #bad == 0, #bad == 0 and "全部存在" or ("缺失：" .. table.concat(bad, ",")))
        local ok, v = pcall(api.GetSpellNameById, sid)
        record("SPAPI.GetSpellNameById", ok and type(v) == "string", "value=" .. fmt(ok and v or "err"))
        local ok2, v2 = pcall(api.GetEffectiveAttackSpeed, "getmh")
        record("SPAPI.GetEffectiveAttackSpeed", ok2 and type(v2) == "number", "value=" .. fmt(ok2 and v2 or "err"))
    end

    SPCompatTestResults = {
        time = date and date("%Y-%m-%d %H:%M:%S") or "?",
        auto = auto and true or false,
        auto_done = true,
        pass = npass,
        fail = nfail,
        lines = lines,
    }
    print(string.format("SPCompat 自检：通过=%d 失败=%d（明细见存档变量 SPCompatTestResults）", npass, nfail))
    local shown = 0
    for i = 1, #lines do
        if lines[i]:find("[失败]", 1, true) == 1 and shown < 10 then print(lines[i]); shown = shown + 1 end
    end
    if shown == 0 then print("SPCompat 自检：全部通过") end
    return npass, nfail
end

function SPCompatTestRun(auto, onDone)
    lines, npass, nfail = {}, 0, 0
    local P = rawget(_G, "SPCompat") and SPCompat.Units
    local finished = false
    local function finish()
        if finished then return end
        finished = true
        local ok, err = pcall(runChecks, auto, P)
        if not ok then
            record("自检执行", false, "Lua 报错：" .. tostring(err))
            SPCompatTestResults = {
                time = date and date("%Y-%m-%d %H:%M:%S") or "?",
                auto = auto and true or false,
                auto_done = true,
                pass = npass,
                fail = nfail,
                lines = lines,
            }
        end
        if type(onDone) == "function" then pcall(onDone) end
    end
    if type(P) == "table" and type(P.RequestAll) == "function" then
        pcall(P.RequestAll, finish)
    else
        finish()
    end
    return npass, nfail
end

local fired = false
local waited = 0
local autoTicker
local function auto_armed()
    local r = SPCompatTestResults
    return not (type(r) == "table" and r.auto_done)
end
local function autoStep()
    if fired or not auto_armed() then
        if autoTicker and type(autoTicker.Cancel) == "function" then pcall(autoTicker.Cancel, autoTicker) end
        return
    end
    waited = waited + 3
    if rawget(_G, "SP_MAGIC") == "SPCOMPAT-OK" and type(rawget(_G, "SP")) == "table" then
        fired = true
        SPCompatTestRun(true, function()
            if type(ReloadUI) == "function" then ReloadUI() end
        end)
    elseif waited >= 180 then
        fired = true
        if autoTicker and type(autoTicker.Cancel) == "function" then pcall(autoTicker.Cancel, autoTicker) end
        print("SPCompat 自检：DLL 尚未就绪（SP 表缺失），跳过本次自动自检")
    end
end
if type(C_Timer) == "table" and type(C_Timer.NewTicker) == "function" then
    autoTicker = C_Timer.NewTicker(3, autoStep)
else
    local waiter = CreateFrame("Frame")
    local passed = 0
    waiter:SetScript("OnUpdate", function(self, e)
        if fired then self:SetScript("OnUpdate", nil) return end
        passed = passed + e
        if passed < 3 then return end
        passed = 0
        autoStep()
        if fired then self:SetScript("OnUpdate", nil) end
    end)
end

SLASH_SPTEST1 = "/sptest"
SlashCmdList["SPTEST"] = function()
    SPCompatTestRun(false, function()
        print("SPCompat 自检：输入 /reload 重载界面，将结果写入磁盘")
    end)
end
