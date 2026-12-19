SPCompatResults = SPCompatResults or {}

local function safeCall(name, ...)
    local fn = _G[name]
    if type(fn) ~= "function" then return false, "未安装" end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return false, tostring(a) end
    if a == nil and b == nil and c == nil then return true, "nil" end
    local s = tostring(a)
    if b ~= nil then s = s .. ", " .. tostring(b) end
    if c ~= nil then s = s .. ", " .. tostring(c) end
    if #s > 80 then s = s:sub(1, 80) .. "..." end
    return true, s
end

local function layout(fn, ...)
    local ok
    local a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12
    ok, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 = pcall(fn, ...)
    if not ok then return "ERR:" .. tostring(a1) end
    local vals = { a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 }
    local parts = {}
    for i = 1, 12 do
        local v = vals[i]
        if v ~= nil then
            local s = tostring(v)
            if #s > 24 then s = s:sub(1, 24) .. "~" end
            parts[#parts + 1] = i .. ":" .. type(v) .. "=" .. s
        end
    end
    if #parts == 0 then return "ALL_NIL" end
    return table.concat(parts, "|")
end

function SPCompatSelfTest()
    local C = SPCompat
    SPCompatResults = {}
    SPCompatResults.time = date("%Y-%m-%d %H:%M:%S")
    SPCompatResults.interface = select(4, GetBuildInfo())
    local r = SPCompatResults

    local sid, sname = C.ProbeSpellId()
    r.probeSpellId = sid
    r.probeSpellName = sname
    r.probeSpellInfoLayout = layout(GetSpellInfo, sid)
    r.probeUnitBuffLayout = layout(UnitBuff, "player", 1)
    r.probeUnitDebuffLayout = layout(UnitDebuff, "player", 1)
    r.probeGetItemStatsLayout = layout(GetItemStats, "item:5512")
    r.probeSPunit_distance = layout(SPunit, "distanceBetween", "player", "target")
    r.probeSPunit_inSight = layout(SPunit, "inSight", "player", "target")
    r.probeSPunit_behind = layout(SPunit, "behind", "player", "target")
    r.probeSPunit_target = layout(SPunit, "target", "nearestEnemy")
    r.probeSPunit_status = layout(SPunit, "status")
    r.probeSPunit_nop = layout(SPunit, "nop", "nop")
    r.probeSPunit_version = layout(SPunit, "version")
    r.probeSPunit_player = layout(SPunit, "player")
    r.probeUnitPosition_player = layout(UnitPosition, "player")
    r.probeUnitPosition_target = layout(UnitPosition, "target")
    r.probeUnitDistanceSquared_player = layout(UnitDistanceSquared, "player")
    r.probeUnitDistanceSquared_target = layout(UnitDistanceSquared, "target")
    r.probeUnitDistanceSquared_party1 = layout(UnitDistanceSquared, "party1")
    r.probeCalculateDistance_1 = layout(CalculateDistance, 0, 0, 3, 4)
    r.probeCalculateDistanceSq_1 = layout(CalculateDistanceSq, 0, 0, 3, 4)
    r.probeCreateVector3D = layout(CreateVector3D, 1, 2, 3)
    r.probeIsOutdoors = layout(IsOutdoors)
    r.probeGetPlayerFacing = layout(GetPlayerFacing)
    r.probeClosestUnitPosition = layout(ClosestUnitPosition, 1)
    r.probeClosestGameObjectPosition = layout(ClosestGameObjectPosition, 1)

    local tg = UnitGUID("target")
    r.probeTargetGuid = tg or "NO_TARGET"
    r.probeSelfGuid = UnitGUID("player")
    local entry = nil
    if tg then
        local fields = { strsplit("-", tg) }
        if fields[1] == "Creature" or fields[1] == "GameObject" then
            entry = tonumber(fields[6])
        end
    end
    r.probeTargetEntryId = entry
    r.probeClosestUnitPosition_byTarget = entry and layout(ClosestUnitPosition, entry) or "NO_ENTRY_ID"
    r.probeClosestGameObjectPosition_byTarget = layout(ClosestGameObjectPosition, entry or 1)
    r.probeUnitPosition_target_v2 = layout(UnitPosition, "target")
    r.probeSPunit_distance_v2 = layout(SPunit, "distanceBetween", "player", "target")

    local cases = {
        {"GetSpellRecField", "GetSpellRecField", sid, "name"},
        {"GetSpellRecField.rank", "GetSpellRecField", sid, "rank"},
        {"GetSpellRecField.icon", "GetSpellRecField", sid, "spellIconID"},
        {"GetSpellRecField.school", "GetSpellRecField", sid, "school"},
        {"GetSpellRec", "GetSpellRec", sid},
        {"GetSpellNameAndRankForId", "GetSpellNameAndRankForId", sid},
        {"GetSpellIdForName", "GetSpellIdForName", sname},
        {"GetSpellSlotTypeIdForName", "GetSpellSlotTypeIdForName", sname},
        {"GetSpellIdCooldown", "GetSpellIdCooldown", sid},
        {"GetItemIdCooldown", "GetItemIdCooldown", 5512},
        {"GetPlayerBuff", "GetPlayerBuff", 1, "HELPFUL"},
        {"GetPlayerBuffTexture", "GetPlayerBuffTexture", 1},
        {"GetPlayerBuffApplications", "GetPlayerBuffApplications", 1},
        {"GetPlayerBuffTimeLeft", "GetPlayerBuffTimeLeft", 1},
        {"GetUnitField.aura", "GetUnitField", "player", "aura"},
        {"GetUnitField.health", "GetUnitField", "player", "health"},
        {"GetUnitField.maxHealth", "GetUnitField", "player", "maxHealth"},
        {"GetUnitField.baseAttackTime", "GetUnitField", "player", "baseAttackTime"},
        {"GetUnitData", "GetUnitData", "player"},
        {"FindPlayerItemSlot", "FindPlayerItemSlot", 5512},
        {"GetBagItem", "GetBagItem", 0, 1},
        {"GetBagItems", "GetBagItems"},
        {"GetEquippedItem", "GetEquippedItem", 13},
        {"GetItemIconTexture", "GetItemIconTexture", 5512},
        {"GetItemStatsField", "GetItemStatsField", 5512, "stat"},
        {"GetCurrentCastingInfo", "GetCurrentCastingInfo"},
        {"GetCastInfo", "GetCastInfo"},
        {"GetSpellDuration", "GetSpellDuration", sid},
        {"UseItemIdOrName", "UseItemIdOrName", 5512},
        {"GetTrinkets", "GetTrinkets"},
        {"GetTrinketCooldown", "GetTrinketCooldown", 13},
        {"PlayerIsMoving", "PlayerIsMoving"},
        {"PlayerIsSwimming", "PlayerIsSwimming"},
        {"GetUnitGUID", "GetUnitGUID", "player"},
        {"GetSuperMacroInfo", "GetSuperMacroInfo"},
        {"GetSpellCastTimeInfo", "GetSpellCastTimeInfo", sname},
        {"SPunit.distance", "SPunit", "distanceBetween", "player", "target"},
        {"SPunit.inSight", "SPunit", "inSight", "player", "target"},
        {"SPunit.behind", "SPunit", "behind", "player", "target"},
        {"SPunit.target", "SPunit", "target", "nearestEnemy"},
    }

    local counts = { OK = 0, PARTIAL = 0, NO = 0 }
    for _, c in ipairs(cases) do
        local ok, val
        ok, val = safeCall(c[2], select(3, unpack(c)))
        local level = (C.Status[c[2]] and C.Status[c[2]].level) or "?"
        r[c[1]] = { level = level, ok = ok, value = val }
        if counts[level] then counts[level] = counts[level] + 1 end
    end
    r.counts = counts

    local total = 0
    for _ in pairs(C.Status) do total = total + 1 end
    r.totalInstalled = total

    DEFAULT_CHAT_FRAME:AddMessage(string.format(
        "SPCompat 自检：正常=%d 部分可用=%d 不可用=%d（已安装=%d）→ 已写入存档变量",
        counts.OK, counts.PARTIAL, counts.NO, total))
end

SLASH_SPCOMPAT1 = "/spcompat"
SlashCmdList["SPCOMPAT"] = function(msg)
    SPCompatSelfTest()
    DEFAULT_CHAT_FRAME:AddMessage("SPCompat 自检结果已写入存档变量")
end
