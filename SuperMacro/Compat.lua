
local C = {}
SPCompat = C
C.Status = {}
C.Version = "2.0"

local idByName = {}
local nameById = {}
local function mark(name, level, note)
    C.Status[name] = { level = level, note = note or "" }
end
local function install(name, fn, level, note)
    C[name] = fn
    _G[name] = fn
    mark(name, level, note)
end

local function safeIdForName(name)
    if not name or name == "" then return nil end
    if idByName[name] then return idByName[name] end
    local ok, n, r, i, ct, minr, maxr, sid = pcall(GetSpellInfo, name)
    if ok and sid and sid > 0 then idByName[name] = sid; return sid end
    for tab = 1, GetNumSpellTabs() do
        local tabName, tabTex, offset, numSpells = GetSpellTabInfo(tab)
        for j = 1, numSpells do
            local index = offset + j
            local bookName = GetSpellBookItemName(index, "spell")
            if bookName == name then
                local sok, sn, sr, si, sct, sminr, smaxr, ssid = pcall(GetSpellInfo, index, "spell")
                if sok and ssid and ssid > 0 then idByName[name] = ssid; return ssid end
            end
        end
    end
    return nil
end
C.SafeIdForName = safeIdForName

local function safeNameForId(id)
    if not id or id == 0 then return nil end
    if nameById[id] then return nameById[id] end
    local ok, n = pcall(GetSpellInfo, id)
    if ok and n then nameById[id] = n; return n end
    return nil
end

local function probeSpellId()
    for tab = 1, GetNumSpellTabs() do
        local tabName, tabTex, offset, numSpells = GetSpellTabInfo(tab)
        for j = 1, numSpells do
            local index = offset + j
            local ok, n, r, icon, ct, minr, maxr, sid = pcall(GetSpellInfo, index, "spell")
            if ok and sid and sid > 0 and n then return sid, n end
        end
    end
    return 686, safeNameForId(686)
end
C.ProbeSpellId = probeSpellId

install("GetSpellRecField", function(spellId, field)
    if not spellId or spellId == 0 then return nil end
    local ok, name, rank, icon, castTime, minRange, maxRange = pcall(GetSpellInfo, spellId)
    if not ok or not name then return nil end
    if field == "name" then return name end
    if field == "rank" then
        if rank == nil or rank == "" then
            local ok2, sub = pcall(GetSpellSubtext, spellId)
            if ok2 and type(sub) == "string" then rank = sub end
        end
        return rank
    end
    if field == "spellIconID" then return icon end
    if field == "castTime" then return castTime end
    if field == "minRange" then return minRange end
    if field == "maxRange" then return maxRange end
    local rec = SpellDBC and SpellDBC[spellId]
    if rec then
        if field == "school" or field == "School" then return rec[1] end
        if field == "dispel" or field == "Dispel" then return rec[2] end
        if field == "mechanic" or field == "Mechanic" then return rec[3] end
        if field == "stackAmount" or field == "StackAmount" then return rec[4] end
        if field == "rangeIndex" or field == "RangeIndex" then return rec[5] end
    end
    return nil
end, "OK", "name/rank/icon/castTime via GetSpellInfo + 5 DBC fields from SpellDBC.lua static table")

install("GetSpellRec", function(spellId, useCopy)
    if not spellId or spellId == 0 then return nil end
    local ok, name, rank, icon, castTime, minRange, maxRange = pcall(GetSpellInfo, spellId)
    if not ok or not name then return nil end
    local rec = SpellDBC and SpellDBC[spellId]
    return { name = name, rank = rank, spellIconID = icon, castTime = castTime,
             minRange = minRange, maxRange = maxRange,
             school = rec and rec[1] or nil, dispel = rec and rec[2] or nil,
             mechanic = rec and rec[3] or nil, stackAmount = rec and rec[4] or nil,
             rangeIndex = rec and rec[5] or nil }
end, "OK", "GetSpellInfo + SpellDBC.lua static fields")

install("GetSpellNameAndRankForId", function(spellId)
    local n = safeNameForId(spellId)
    if not n then return nil end
    local ok, name, rank = pcall(GetSpellInfo, spellId)
    return name, rank
end, "OK", "GetSpellInfo(id) provides name + rank")

install("GetSpellIdForName", function(name)
    return safeIdForName(name)
end, "OK", "GetSpellInfo(name) + spellbook scan")

install("GetSpellSlotTypeIdForName", function(name)
    if not name then return nil end
    local slot = nil
    for i = 1, GetNumSpellTabs() do
        local tabName, tabTex, offset, numSpells = GetSpellTabInfo(i)
        for j = 1, numSpells do
            local index = offset + j
            local n, rank = GetSpellBookItemName(index, "spell")
            if n == name then slot = index; break end
        end
        if slot then break end
    end
    if not slot then return nil end
    return slot, "spell", safeIdForName(name)
end, "PARTIAL", "spellbook scan; bookType/id via GetSpellInfo")

local function wrapCooldown(start, duration, enable)
    local now = GetTime()
    local startS = start or 0
    local durS = duration or 0
    local remainingMs = (startS > 0) and math.max(0, (startS + durS - now) * 1000) or 0
    local onCd = (startS > 0 and remainingMs > 0) and 1 or 0
    return {
        isOnCooldown = onCd,
        cooldownRemainingMs = remainingMs,
        individualStartS = startS,
        individualDurationMs = durS * 1000,
        individualRemainingMs = remainingMs,
        isOnIndividualCooldown = onCd,
        categoryId = 0, categoryStartS = startS,
        categoryDurationMs = durS * 1000, categoryRemainingMs = remainingMs,
        isOnCategoryCooldown = onCd,
        gcdCategoryId = 0, gcdCategoryStartS = startS,
        gcdCategoryDurationMs = durS * 1000, gcdCategoryRemainingMs = remainingMs,
        isOnGcdCategoryCooldown = onCd,
    }
end

install("GetSpellIdCooldown", function(spellId)
    if not spellId or spellId == 0 then return nil end
    local name = safeNameForId(spellId)
    if not name then return nil end
    local ok, start, duration, enable = pcall(GetSpellCooldown, name)
    if not ok then return nil end
    return wrapCooldown(start, duration, enable)
end, "PARTIAL", "start/duration via GetSpellCooldown; GCD/category/individual split not distinguishable")

install("GetItemIdCooldown", function(itemId)
    if not itemId or itemId == 0 then return nil end
    local ok, start, duration, enable = pcall(GetItemCooldown, itemId)
    if not ok then return nil end
    return wrapCooldown(start, duration, enable)
end, "PARTIAL", "start/duration via GetItemCooldown; item metadata unavailable")

local function unitBuffInfo(unit, idx, harmful)
    local fn = harmful and UnitDebuff or UnitBuff
    local ok
    local a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12
    if harmful then
        ok, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 = pcall(fn, unit, idx)
    else
        ok, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 = pcall(fn, unit, idx)
    end
    if not ok or not a1 then return nil end
    local name, rank, icon, count, dtype, dur, exp, sid
    if type(a2) == "number" or (type(a2) == "string" and a2:find("^Interface\\")) then
        name, rank, icon, count, dtype, dur, exp, sid = a1, nil, a2, a3, a4, a5, a6, a10
    else
        name, rank, icon, count, dtype, dur, exp, sid = a1, a2, a3, a4, a5, a6, a7, a11
    end
    return name, rank, icon, count, dtype, dur, tonumber(exp) or 0, sid
end
C.UnitBuffInfo = unitBuffInfo

local function buffInfo(id)
    if not id then return nil end
    local idx = math.abs(id)
    if idx == 0 then return nil end
    return unitBuffInfo("player", idx, id < 0)
end
C.BuffInfo = buffInfo

install("GetPlayerBuff", function(index, filter)
    if not index then return nil end
    if filter == "HARMFUL" or filter == "DEBUFF" then return -index end
    return index
end, "OK", "index-based slot ids, HELPFUL positive / HARMFUL negative")

install("GetPlayerBuffTexture", function(id)
    local n, r, icon = buffInfo(id)
    return icon
end, "OK", "UnitBuff/UnitDebuff icon")

install("GetPlayerBuffApplications", function(id)
    local n, r, icon, count = buffInfo(id)
    return count
end, "OK", "UnitBuff/UnitDebuff stack count")

install("GetPlayerBuffTimeLeft", function(id)
    local n, r, icon, count, dtype, dur, exp = buffInfo(id)
    if not exp or exp == 0 then return 0 end
    return math.max(0, exp - GetTime())
end, "OK", "expirationTime - GetTime()")

install("CancelPlayerBuff", function(id)
    local n = buffInfo(id)
    if not n then return end
    CancelUnitBuff("player", math.abs(id))
end, "PARTIAL", "CancelUnitBuff by index")

install("GetUnitField", function(unit, field)
    unit = unit or "player"
    if field == "aura" then
        local res = {}
        local i = 1
        while true do
            local n, r, icon, count, dtype, dur, exp, sid = unitBuffInfo(unit, i, false)
            if not n then break end
            res[i] = sid or 0
            i = i + 1
        end
        local j = 1
        while true do
            local n, r, icon, count, dtype, dur, exp, sid = unitBuffInfo(unit, j, true)
            if not n then break end
            res[32 + j] = sid or 0
            j = j + 1
        end
        return res
    end
    if field == "health" then return UnitHealth(unit) end
    if field == "maxHealth" then return UnitHealthMax(unit) end
    if field == "power" then return UnitPower(unit) end
    if field == "maxPower" then return UnitPowerMax(unit) end
    if field == "baseAttackTime" then
        local a = UnitAttackSpeed(unit); return a and a * 1000 or nil
    end
    if field == "offhandAttackTime" then
        local a, b = UnitAttackSpeed(unit); return b and b * 1000 or nil
    end
    if field == "rangedAttackTime" then
        local _, _, s = UnitRangedDamage(unit); return s and s * 1000 or nil
    end
    if field == "resistances" then
        local t = {}
        for s = 1, 6 do t[s] = UnitResistance(unit, s) end
        return t
    end
    return nil
end, "PARTIAL", "health/power/aura/attack-speed OK")

install("GetUnitData", function(unit)
    unit = unit or "player"
    return {
        health = UnitHealth(unit), maxHealth = UnitHealthMax(unit),
        power = UnitPower(unit), maxPower = UnitPowerMax(unit),
        level = UnitLevel(unit), name = UnitName(unit),
        guid = UnitGUID(unit),
        aura = C.GetUnitField(unit, "aura"),
    }
end, "PARTIAL", "Lua-visible fields only; GUID/memory descriptor fields unavailable")

install("FindPlayerItemSlot", function(itemIdOrName)
    if not itemIdOrName then return nil, nil end
    for bag = 0, 4 do
        local num = GetContainerNumSlots(bag)
        if num and num > 0 then
            for slot = 1, num do
                local link = GetContainerItemLink(bag, slot)
                if link then
                    local id = tonumber(link:match("item:(%d+)"))
                    local name = GetItemInfo(link)
                    if (tonumber(itemIdOrName) and id == tonumber(itemIdOrName))
                       or (type(itemIdOrName) == "string" and name == itemIdOrName) then
                        return bag, slot
                    end
                end
            end
        end
    end
    return nil, nil
end, "OK", "bag scan via GetContainerItemLink / GetItemInfo")

install("GetBagItem", function(bag, slot)
    local link = GetContainerItemLink(bag, slot)
    if not link then return nil end
    return tonumber(link:match("item:(%d+)"))
end, "OK", "item id from container link")

install("GetBagItems", function()
    local res = {}
    for bag = 0, 4 do
        local num = GetContainerNumSlots(bag)
        if num and num > 0 then
            for slot = 1, num do
                local id = GetBagItem(bag, slot)
                if id then res[#res + 1] = id end
            end
        end
    end
    return res
end, "OK", "bag scan")

install("GetEquippedItem", function(slot)
    local link = GetInventoryItemLink("player", slot)
    if not link then return nil end
    return tonumber(link:match("item:(%d+)"))
end, "OK", "item id from inventory link")

install("GetItemIconTexture", function(itemId)
    local name, link, rarity, level, minLevel, type, subType, stack, icon = GetItemInfo(itemId)
    return icon
end, "OK", "GetItemInfo icon")

install("GetItemStatsField", function(itemId, field)
    local name, link = GetItemInfo(itemId)
    if not link then return nil end
    local stats = GetItemStats(link)
    if not stats then return nil end
    if field == nil or field == "stat" or field == "stats" then return stats end
    if stats[field] ~= nil then return stats[field] end
    local constant = _G[field]
    if type(constant) == "string" and stats[constant] ~= nil then return stats[constant] end
    return nil
end, "PARTIAL", "GetItemStats(link) exposes stat deltas; raw DBC fields such as displayInfoID unavailable")

install("GetItemIdCooldownAlias", GetItemIdCooldown, "OK", "alias")

install("GetCurrentCastingInfo", function()
    local name, text, texture, startTime, endTime, trade, castID, notInterruptible, spellId = UnitCastingInfo("player")
    if spellId and spellId > 0 then
        return spellId, 0, 0, 1, 0, 0, 0
    end
    local cname, ctext, ctexture, cstart, cend, ctrade, cspellId = UnitChannelInfo("player")
    if cspellId and cspellId > 0 then
        return cspellId, 0, 0, 0, 1, 0, 0
    end
    return nil
end, "PARTIAL", "spellId + casting/channeling flags; detailed timing not available")

install("GetCastInfo", function()
    local castId, visId, autoId, casting, channeling = GetCurrentCastingInfo()
    if not castId then return nil end
    return { spellId = castId, castType = channeling == 1 and 3 or 0 }
end, "PARTIAL", "spellId + castType only; no timings")

install("GetSpellDuration", function(spellId)
    local name = safeNameForId(spellId)
    if not name then return nil end
    local cname, ctext, ctexture, cstart, cend, ctrade, cspellId = UnitChannelInfo("player")
    if cspellId == spellId and cend and cstart then return cend - cstart end
    return nil
end, "PARTIAL", "only while channeling that spell")

install("UseItemIdOrName", function(itemIdOrName)
    local bag, slot = FindPlayerItemSlot(itemIdOrName)
    if bag and slot then UseContainerItem(bag, slot); return true end
    return false
end, "OK", "FindPlayerItemSlot + UseContainerItem")

install("UseTrinket", function(slot)
    slot = slot or 13
    UseInventoryItem(slot)
end, "OK", "UseInventoryItem")

install("GetTrinkets", function()
    local t = {}
    for _, s in ipairs({13, 14}) do
        local id = GetEquippedItem(s)
        if id then t[#t + 1] = id end
    end
    return t
end, "OK", "equipped trinket ids")

install("GetTrinketCooldown", function(slot)
    slot = slot or 13
    local id = GetEquippedItem(slot)
    if not id then return nil end
    return GetItemIdCooldown(id)
end, "PARTIAL", "via equipped trinket id")

install("CastSpellByNameNoQueue", function(name)
    CastSpellByName(name)
end, "OK", "direct CastSpellByName")

install("QueueSpellByName", function(name)
    CastSpellByName(name)
end, "PARTIAL", "no queue system; casts immediately")

install("QueueScript", function(text)
    local f = loadstring(text)
    if f then f() end
end, "PARTIAL", "immediate execution, no queue")

install("PlayerIsMoving", function()
    local speed = GetUnitSpeed("player")
    return speed and speed > 0
end, "OK", "GetUnitSpeed")

install("PlayerIsSwimming", function()
    return IsSwimming()
end, "OK", "IsSwimming")

install("TargetByName", function(name, exact)
    TargetUnit(name)
end, "PARTIAL", "TargetUnit; name matching semantics differ")

install("GetUnitGUID", function(unit)
    return UnitGUID(unit or "target")
end, "OK", "UnitGUID")

install("ChannelStopCastingNextTick", function()
    SpellStopCasting()
end, "PARTIAL", "stops channel immediately")

SPAPI = SPAPI or {}
local API = SPAPI

API.GetSpellField = C.GetSpellRecField
API.GetSpellRecord = C.GetSpellRec
API.GetSpellNameById = function(id) return safeNameForId(id) end
API.GetSpellIdFromName = safeIdForName
API.GetUnitFieldValue = C.GetUnitField
API.FindPlayerItemSlot = C.FindPlayerItemSlot
API.GetItemFieldValue = C.GetItemStatsField

function API.GetSpellCastTimeInfo(spellName)
    local id = safeIdForName(spellName)
    if not id then return nil end
    local name, rank, icon, castTime = GetSpellInfo(id)
    if not name then return nil end
    if castTime and castTime > 0 then return "cast", castTime / 1000, "GetSpellInfo" end
    return "instant", 0, "GetSpellInfo"
end
_G.GetSpellCastTimeInfo = API.GetSpellCastTimeInfo
mark("GetSpellCastTimeInfo", "PARTIAL", "base cast time via GetSpellInfo; haste not applied")

mark("getcast", "PARTIAL", "base cast time via GetSpellInfo; no haste")
mark("getchannel", "PARTIAL", "channel time only while actively channeling that spell")

function API.GetEffectiveSpellCastTime(spellName, kind)
    local castType, value = API.GetSpellCastTimeInfo(spellName)
    if not castType then return nil end
    return value or 0
end

function API.GetEffectiveAttackSpeed(kind)
    if kind == "getmh" then return UnitAttackSpeed("player") end
    if kind == "getoh" then local _, off = UnitAttackSpeed("player"); return off end
    if kind == "getranged" then local _, _, s = UnitRangedDamage("player"); return s end
    return nil
end
mark("getmh", "OK", "UnitAttackSpeed")
mark("getoh", "OK", "UnitAttackSpeed offhand")
mark("getranged", "OK", "UnitRangedDamage")

C.Ready = true
