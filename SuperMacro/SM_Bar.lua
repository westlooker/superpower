local SB = {}
SuperMacroBar = SB

SB.VERSION = "3.3"
SB.BUTTON_PREFIXES = {
    "ActionButton",
    "BonusActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarRightButton",
    "MultiBarLeftButton",
    "MultiBar5Button",
    "MultiBar6Button",
    "MultiBar7Button",
}
SB.buttons = {}
SB.buttonList = {}
SB.byId = {}
SB.frames = {}
SB.busy = false
SB.dragging = nil
SB.pendDrag = nil

local MACRO_PREFIX = "/run SuperMacroBar_Click("

local function debugOn()
    return ( type(SM_VARS) == "table" and SM_VARS.smbarDebug == 1 ) and true or false
end

local function out(msg)
    if ( not debugOn() ) then return end
    if ( DEFAULT_CHAT_FRAME ) then
        DEFAULT_CHAT_FRAME:AddMessage("|cff66ff66[SuperMacroBar]|r " .. tostring(msg))
    end
end
SB.out = out

local function dbg(msg)
    if ( debugOn() ) then out("[dbg] " .. tostring(msg)) end
end

function SB.LabelVisible()
    return not ( type(SM_VARS) == "table" and SM_VARS.hideAction == 1 )
end

function SB.ApplyLabel(f)
    if ( not f or not f.smbLabel ) then return end
    if ( SB.LabelVisible() ) then
        f.smbLabel:Show()
    else
        f.smbLabel:Hide()
    end
end

function SB.SyncLabels()
    for _, f in pairs(SB.frames) do
        SB.ApplyLabel(f)
    end
end

function SB.InCombat()
    if ( InCombatLockdown ) then return InCombatLockdown() and true or false end
    return ( UnitAffectingCombat and UnitAffectingCombat("player") ) and true or false
end

local function playerKey()
    return UnitName("player") .. " of " .. GetRealmName()
end

function SB.Map()
    if ( type(SM_ACTION_SUPER) ~= "table" ) then SM_ACTION_SUPER = {} end
    local k = playerKey()
    if ( type(SM_ACTION_SUPER[k]) ~= "table" ) then SM_ACTION_SUPER[k] = {} end
    return SM_ACTION_SUPER[k]
end

local function forceMapOf(key, create)
    if ( type(SM_VARS) ~= "table" ) then SM_VARS = {} end
    if ( create and type(SM_VARS.smbarForce) ~= "table" ) then SM_VARS.smbarForce = {} end
    local fm = type(SM_VARS.smbarForce) == "table" and SM_VARS.smbarForce[key] or nil
    if ( create and type(fm) ~= "table" ) then
        fm = {}
        SM_VARS.smbarForce[key] = fm
    end
    return fm
end

local function isForced(pid)
    local fm = forceMapOf(playerKey(), false)
    if ( not ( fm and fm[pid] ) ) then return false end
    local map = SB.mapRef or SB.Map()
    local name = map[pid]
    if ( not ( SM_SUPER and name and SM_SUPER[name] ) ) then
        fm[pid] = nil
        return false
    end
    return true
end

local function setForced(pid, v)
    local fm = forceMapOf(playerKey(), v and true or false)
    if ( fm ) then fm[pid] = v or nil end
end

local function slotBtnMap(create)
    if ( type(SM_VARS) ~= "table" ) then SM_VARS = {} end
    if ( create and type(SM_VARS.smbarSlotBtn) ~= "table" ) then SM_VARS.smbarSlotBtn = {} end
    local k = playerKey()
    local m = type(SM_VARS.smbarSlotBtn) == "table" and SM_VARS.smbarSlotBtn[k] or nil
    if ( create and type(m) ~= "table" ) then
        m = {}
        SM_VARS.smbarSlotBtn[k] = m
    end
    return m
end

local function setSlotBtn(pid, btnName)
    if ( not pid ) then return end
    local m = slotBtnMap(btnName and true or false)
    if ( m ) then m[pid] = btnName end
end

local function getSlotBtn(pid)
    if ( not pid ) then return nil end
    local m = slotBtnMap(false)
    return m and m[pid] or nil
end

local function superExists(name)
    return ( name and SM_SUPER and SM_SUPER[name] ) and true or false
end

local function nativePickupAction()
    return SM_NativePickupAction or PickupAction
end

local function nativePlaceAction()
    return SM_NativePlaceAction or PlaceAction
end

local function nativeGetActionText(id)
    local ok, v = pcall(function()
        if ( SM_NativeGetActionText ) then return SM_NativeGetActionText(id) end
        return nil
    end)
    if ( ok ) then return v end
    return nil
end

local function nativeGetActionTexture(id)
    local ok, v = pcall(function()
        if ( SM_NativeGetActionTexture ) then return SM_NativeGetActionTexture(id) end
        return nil
    end)
    if ( ok ) then return v end
    return nil
end

local function nativeHasAction(id)
    if ( not id ) then return false end
    if ( nativeGetActionTexture(id) ) then return true end
    if ( nativeGetActionText(id) ) then return true end
    return false
end

local function pidOf(btn)
    if ( not btn ) then return nil end
    local id
    if ( type(btn.action) == "number" and btn.action > 0 ) then
        id = btn.action
    end
    if ( (not id or id <= 0) and ActionButton_GetPagedID ) then
        local ok, v = pcall(ActionButton_GetPagedID, btn)
        if ( ok and type(v) == "number" and v > 0 ) then id = v end
    end
    if ( (not id or id <= 0) and btn.GetID ) then
        local ok, v = pcall(btn.GetID, btn)
        if ( ok and type(v) == "number" and v > 0 ) then id = v end
    end
    if ( id and id > 0 ) then
        btn.smbPagedId = id
        return id
    end
    return nil
end
SB.PidOf = pidOf

local function smbTrim(s)
    if ( not s ) then return "" end
    return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

local function smbParseDirectives(body)
    local res = { showtooltip = false, tipArg = nil, show = nil }
    if ( not body ) then return res end
    for raw in string.gmatch(body .. "\n", "([^\n]*)\n") do
        local line = smbTrim(raw)
        if ( string.sub(line, 1, 1) == "#" ) then
            local low = string.lower(line)
            if ( string.find(low, "^#showtooltip") ) then
                res.showtooltip = true
                local arg = smbTrim(string.sub(line, 13))
                if ( arg ~= "" and not res.tipArg ) then res.tipArg = arg end
            elseif ( low == "#show" or string.find(low, "^#show%s") ) then
                local arg = smbTrim(string.sub(line, 6))
                if ( arg ~= "" and not res.show ) then res.show = arg end
            end
        end
    end
    return res
end

local SM_ACTION_CMDS = {
    cast = true, use = true, castsequence = true, castrandom = true,
    userandom = true, equip = true, equipslot = true, useitem = true,
}

local function smbFirstActionTarget(body)
    if ( not body ) then return nil end
    for raw in string.gmatch(body .. "\n", "([^\n]*)\n") do
        local line = smbTrim(raw)
        local cmd, rest = string.match(line, "^(/%a+)%s*(.*)$")
        if ( cmd ) then
            local c = string.lower(string.sub(cmd, 2))
            if ( SM_ACTION_CMDS[c] ) then
                while ( true ) do
                    local s = string.match(rest, "^%s*%b[]%s*(.*)$")
                    if ( s ) then rest = s else break end
                end
                local first = string.match(rest, "^([^,;]+)")
                first = smbTrim(first or "")
                local target = nil
                for tok in string.gmatch(first, "%S+") do
                    if ( string.find(tok, "=", 1, true) ) then
                        target = nil
                    else
                        target = tok
                        break
                    end
                end
                if ( target ) then
                    target = string.gsub(target, "^!", "")
                    if ( target ~= "" ) then return target end
                end
            end
        end
    end
    return nil
end

local function smbPack(...)
    local t = {}
    local n = select("#", ...)
    for i = 1, n do t[i] = select(i, ...) end
    return t, n
end

local function smbResolveSpell(target)
    if ( not target or not GetSpellInfo ) then return nil end
    local t = string.match(target, "^[Ss][Pp][Ee][Ll][Ll]:%s*(.+)$") or target
    local r, n = smbPack(GetSpellInfo(t))
    local name = r[1]
    if ( not name ) then return nil end
    local id, icon = nil, nil
    for i = 2, n do
        local v = r[i]
        if ( not icon ) then
            if ( type(v) == "number" and v >= 1000 ) then
                icon = v
            elseif ( type(v) == "string" and (string.find(v, "\\", 1, true) or string.find(v, "/", 1, true)) ) then
                icon = v
            end
        end
    end
    if ( type(r[n]) == "number" and r[n] > 0 ) then id = r[n] end
    return id, name, icon
end

local function smbResolveItem(target)
    if ( not target or not GetItemInfo ) then return nil end
    local pref = string.match(target, "^[Ii][Tt][Ee][Mm]:%s*(.+)$")
    local id, nameGuess = nil, nil
    if ( pref ) then
        id = tonumber(pref)
        if ( not id ) then nameGuess = smbTrim(pref) end
    elseif ( tonumber(target) ) then
        id = tonumber(target)
    end
    local r, n = smbPack(GetItemInfo(id or nameGuess or target))
    local name = r[1]
    if ( not name ) then return nil end
    local tex = r[10]
    if ( type(tex) ~= "string" and type(tex) ~= "number" ) then tex = nil end
    if ( id ) then return id, name, tex end
    return nil, name, tex
end

local function smbDirectiveTarget(supername)
    if ( not superExists(supername) ) then return nil end
    local _, _, body = GetSuperMacroInfo(supername)
    local dir = smbParseDirectives(body)
    if ( not dir.showtooltip and not dir.show ) then return nil end
    return dir.show or dir.tipArg or smbFirstActionTarget(body)
end

local function smbIconForTarget(target)
    if ( not target ) then return nil end
    if ( string.find(string.lower(target), "^item:", 1) ) then
        local _, _, tex = smbResolveItem(target)
        if ( tex ) then return tex end
    end
    local _, _, icon = smbResolveSpell(target)
    if ( icon ) then return icon end
    local _, _, tex = smbResolveItem(target)
    return tex
end

local function smbDirectiveIcon(supername)
    return smbIconForTarget(smbDirectiveTarget(supername))
end

local function superTexture(name)
    if ( not superExists(name) ) then return nil end
    local _, tex, body = GetSuperMacroInfo(name)
    local dir = smbParseDirectives(body)
    local explicit = dir.show or dir.tipArg
    if ( explicit ) then
        local icon = smbIconForTarget(explicit)
        if ( icon ) then return icon end
    end
    if ( not tex or tex == "" ) then
        if ( dir.show or dir.showtooltip ) then
            return smbIconForTarget(smbFirstActionTarget(body))
        end
        return nil
    end
    if ( SM_ResolveMacroIcon ) then
        local ok, r = pcall(SM_ResolveMacroIcon, tex)
        if ( ok and r ) then return r end
    end
    return tex
end

local function superBody(name)
    if ( not superExists(name) ) then return nil end
    local _, _, body = GetSuperMacroInfo(name)
    return body
end

local function smbItemIdOf(target)
    if ( not target ) then return nil end
    local id = smbResolveItem(target)
    if ( id ) then return id end
    local t = string.match(target, "^[Ii][Tt][Ee][Mm]:%s*(.+)$") or target
    local fn = GetItemInfoInstant or GetItemInfo
    if ( fn ) then
        local ok, v = pcall(fn, t)
        if ( ok and type(v) == "number" and v > 0 ) then return v end
    end
    return nil
end

local function smbCooldownInfo(supername)
    if ( not superExists(supername) ) then return nil end
    local _, _, body = GetSuperMacroInfo(supername)
    if ( not body ) then return nil end
    local target = smbFirstActionTarget(body)
    if ( not target ) then
        local dir = smbParseDirectives(body)
        target = dir.show or dir.tipArg
    end
    if ( not target ) then return nil end
    if ( string.find(string.lower(target), "^item:", 1) ) then
        local iid = smbItemIdOf(target)
        if ( iid ) then return { kind = "item", id = iid } end
        return nil
    end
    local sid, sname = smbResolveSpell(target)
    if ( sid or sname ) then return { kind = "spell", id = sid, name = sname or target } end
    local iid = smbItemIdOf(target)
    if ( iid ) then return { kind = "item", id = iid } end
    return nil
end

local function smbSpellCooldown(id, name)
    if ( id and C_Spell and C_Spell.GetSpellCooldown ) then
        local ok, r = pcall(C_Spell.GetSpellCooldown, id)
        if ( ok and type(r) == "table" ) then
            local s = r.startTime or r.start
            if ( type(s) == "number" ) then return s, r.duration or 0 end
        end
    end
    if ( GetSpellCooldown ) then
        local function try(v)
            if ( v == nil ) then return false end
            local ok, s, d = pcall(GetSpellCooldown, v)
            if ( ok and type(s) == "number" and type(d) == "number" and (d > 0 or s > 0) ) then
                return true, s, d
            end
            return false
        end
        local hit, s, d = try(name)
        if ( hit ) then return s, d end
        hit, s, d = try(id)
        if ( hit ) then return s, d end
    end
    return 0, 0
end

local function smbItemCooldown(id)
    if ( not id ) then return 0, 0 end
    local fn = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if ( not fn ) then return 0, 0 end
    local ok, a, b = pcall(fn, id)
    if ( not ok ) then return 0, 0 end
    if ( type(a) == "table" ) then
        local s = a.startTime or a.start
        if ( type(s) == "number" ) then return s, a.duration or 0 end
        return 0, 0
    end
    if ( type(a) == "number" ) then return a, b or 0 end
    return 0, 0
end

local function macroTextFor(id)
    return MACRO_PREFIX .. tostring(id) .. ")"
end

local function nativeHooksEnsure(b)
    if ( not b or b.smbHooked ) then return end
    if ( not b.HookScript ) then return end
    b.smbHooked = true
    b:HookScript("OnMouseDown", function(self, button)
        if ( button ~= "LeftButton" ) then return end
        if ( SB.InCombat() ) then return end
        if ( SB.dragging or SB.pendDrag ) then return end
        local pid = pidOf(self)
        if ( not pid ) then return end
        local map = SB.mapRef or SB.Map()
        local name = map[pid]
        if ( not superExists(name) ) then return end
        local x, y = GetCursorPosition()
        SB.pendDrag = { pid = pid, name = name, x = x, y = y }
        dbg("native hook mousedown btn=" .. tostring(self:GetName()) .. " pid=" .. tostring(pid) .. " [" .. tostring(name) .. "]")
    end)
    b:HookScript("OnClick", function(self, button)
        if ( button ~= "LeftButton" ) then return end
        if ( SB.dragging ) then return end
        if ( SB.justHandled and (GetTime() - SB.justHandled) < 0.25 ) then return end
        local pid = pidOf(self)
        if ( not pid ) then return end
        local map = SB.mapRef or SB.Map()
        local name = SB.BoundNameOf and SB.BoundNameOf(pid) or map[pid]
        if ( not superExists(name) ) then return end
        dbg("native hook click btn=" .. tostring(self:GetName()) .. " pid=" .. tostring(pid) .. " [" .. tostring(name) .. "]")
        if ( RunSuperMacro ) then RunSuperMacro(name) end
        if ( SB.KickCooldownDriver ) then SB.KickCooldownDriver(3.0) end
    end)
end

function SB.CollectButtons()
    local list = {}
    local byId = {}
    local n = 0
    for p = 1, table.getn(SB.BUTTON_PREFIXES) do
        local prefix = SB.BUTTON_PREFIXES[p]
        for i = 1, 12 do
            local b = getglobal(prefix .. i)
            if ( b and not b.smbSkip ) then
                local id = pidOf(b)
                if ( id ) then
                    b.smbGroup = prefix
                    b.smbIdx = i
                    n = n + 1
                    list[n] = b
                    if ( not byId[id] ) then byId[id] = b end
                    nativeHooksEnsure(b)
                end
            end
        end
    end
    SB.buttons = list
    SB.buttonList = list
    SB.byId = byId
end

function SB.ButtonsForPid(pid)
    local res = {}
    if ( not pid ) then return res end
    local n = 0
    for i = 1, table.getn(SB.buttonList) do
        local b = SB.buttonList[i]
        if ( pidOf(b) == pid ) then
            n = n + 1
            res[n] = b
        end
    end
    return res
end

function SB.ButtonByPagedId(pid)
    if ( not pid ) then return nil end
    for i = 1, table.getn(SB.buttonList) do
        local b = SB.buttonList[i]
        if ( pidOf(b) == pid ) then return b end
    end
    return SB.byId[pid]
end

local function boundButton(pid)
    if ( not pid ) then return nil end
    local bn = getSlotBtn(pid)
    if ( bn ) then
        local b = getglobal(bn)
        if ( b and b.GetLeft and not b.smbSkip ) then return b end
    end
    return SB.ButtonByPagedId(pid)
end
SB.BoundButton = boundButton

local function visibleRect(b)
    if ( not b or not b.IsShown or not b:IsShown() ) then return nil end
    local l, r, t, bo = b:GetLeft(), b:GetRight(), b:GetTop(), b:GetBottom()
    if ( not l or not r or not t or not bo ) then return nil end
    return l, r, t, bo
end

local function rectOf(b)
    return visibleRect(b)
end

local function ptSize(point, w, h)
    local dx, dy = w * 0.5, h * 0.5
    if ( string.find(point, "LEFT", 1, true) ) then dx = 0 end
    if ( string.find(point, "RIGHT", 1, true) ) then dx = w end
    if ( string.find(point, "TOP", 1, true) ) then dy = h end
    if ( string.find(point, "BOTTOM", 1, true) ) then dy = 0 end
    return dx, dy
end

local function rectFromPoints(b, depth, seen)
    if ( not b or not b.GetPoint ) then return nil end
    local l, r, t, bo = visibleRect(b)
    if ( l ) then return l, r, t, bo end
    local par = b.GetParent and b:GetParent() or nil
    local guard = 0
    while ( par and par ~= UIParent and guard < 8 ) do
        if ( par.IsShown and not par:IsShown() ) then return nil end
        par = par.GetParent and par:GetParent() or nil
        guard = guard + 1
    end
    depth = depth or 0
    if ( depth > 16 ) then return nil end
    seen = seen or {}
    if ( seen[b] ) then return nil end
    seen[b] = true
    local w = (b.GetWidth and b:GetWidth()) or 0
    local h = (b.GetHeight and b:GetHeight()) or 0
    if ( w <= 0 or h <= 0 ) then return nil end
    for i = 1, 4 do
        local ok, point, rel, relPoint, x, y = pcall(b.GetPoint, b, i)
        if ( not ok or not point ) then break end
        if ( rel and rel.GetLeft ) then
            local rl, rr, rt, rb = visibleRect(rel)
            if ( not rl ) then
                rl, rr, rt, rb = rectFromPoints(rel, depth + 1, seen)
            end
            if ( rl ) then
                local rw, rh = rr - rl, rt - rb
                local ax, ay = ptSize(relPoint or point, rw, rh)
                local tx, ty = rl + ax + (x or 0), rb + ay + (y or 0)
                local bx, by = ptSize(point, w, h)
                local bl, bb = tx - bx, ty - by
                if ( bl and bb ) then return bl, bl + w, bb + h, bb end
            end
        end
    end
    return nil
end

function SB.ButtonRect(b)
    if ( not b ) then return nil end
    local l, r, t, bo = visibleRect(b)
    if ( l ) then return l, r, t, bo end
    l, r, t, bo = rectFromPoints(b)
    if ( l ) then return l, r, t, bo end
    local grp = b.smbGroup
    local idx = b.smbIdx
    if ( not idx and b.GetID ) then idx = b:GetID() end
    if ( not grp or not idx or idx <= 0 ) then return nil end
    local ref, ref2 = nil, nil
    for i = 1, table.getn(SB.buttonList) do
        local o = SB.buttonList[i]
        if ( o.smbGroup == grp and o.smbIdx and o.smbIdx ~= idx ) then
            local ol, orr, ot, ob = visibleRect(o)
            if ( ol ) then
                if ( not ref ) then
                    ref = { idx = o.smbIdx, l = ol, r = orr, t = ot, b = ob }
                elseif ( o.smbIdx ~= ref.idx ) then
                    ref2 = { idx = o.smbIdx, l = ol, r = orr, t = ot, b = ob }
                    break
                end
            end
        end
    end
    if ( not ref ) then return nil end
    local vertical = ( string.find(grp, "MultiBarRightButton", 1, true) or string.find(grp, "MultiBarLeftButton", 1, true) ) and true or false
    local step
    if ( ref2 ) then
        local di = ref2.idx - ref.idx
        if ( vertical ) then
            step = (ref2.t - ref.t) / di
        else
            step = (ref2.l - ref.l) / di
        end
    elseif ( vertical ) then
        step = -((ref.t - ref.b) + 6)
    else
        step = (ref.r - ref.l) + 6
    end
    if ( vertical ) then
        local t0 = ref.t - (ref.idx - 1) * step
        local h = ref.t - ref.b
        local nt = t0 + (idx - 1) * step
        return ref.l, ref.r, nt, nt - h
    end
    local l0 = ref.l - (ref.idx - 1) * step
    local w = ref.r - ref.l
    local nl = l0 + (idx - 1) * step
    return nl, nl + w, ref.t, ref.b
end

local function boundNameOf(pid)
    if ( not pid ) then return nil end
    local map = SB.mapRef or SB.Map()
    local name = map[pid]
    if ( superExists(name) ) then return name end
    local f = SB.frames[pid]
    if ( f and superExists(f.smbName) ) then
        map[pid] = f.smbName
        return f.smbName
    end
    return nil
end
SB.BoundNameOf = boundNameOf

local SLOT_HI_TEX = "Interface\\Buttons\\WHITE8X8"

local function ensureSlotHi(b)
    if ( not SB.slotFrames ) then SB.slotFrames = {} end
    local f = SB.slotFrames[b]
    if ( f ) then return f end
    f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("MEDIUM")
    f:SetFrameLevel(480)
    f:EnableMouse(false)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(SLOT_HI_TEX)
    bg:SetVertexColor(0.25, 0.9, 0.4, 0.20)
    bg:SetAllPoints(f)
    local edges = {
        { "TOPLEFT", "TOPRIGHT", "TOPRIGHT", true },
        { "BOTTOMLEFT", "BOTTOMRIGHT", "BOTTOMRIGHT", true },
        { "TOPLEFT", "BOTTOMLEFT", "BOTTOMLEFT", false },
        { "TOPRIGHT", "BOTTOMRIGHT", "BOTTOMRIGHT", false },
    }
    for i = 1, table.getn(edges) do
        local e = edges[i]
        local t = f:CreateTexture(nil, "BORDER")
        t:SetTexture(SLOT_HI_TEX)
        t:SetVertexColor(0.45, 1.0, 0.55, 0.85)
        t:SetPoint(e[1], f, e[1], 0, 0)
        t:SetPoint(e[2], f, e[2], 0, 0)
        if ( e[4] ) then t:SetHeight(1) else t:SetWidth(1) end
    end
    f:Hide()
    SB.slotFrames[b] = f
    return f
end

function SB.HideDropSlots()
    if ( SB.slotShown ) then
        for i = 1, table.getn(SB.slotShown) do
            SB.slotShown[i]:Hide()
        end
        SB.slotShown = nil
    end
end

function SB.ShowDropSlots()
    SB.HideDropSlots()
    if ( not SB.dragging ) then return end
    local list = {}
    local map = SB.mapRef or SB.Map()
    for i = 1, table.getn(SB.buttonList) do
        local b = SB.buttonList[i]
        local pid = pidOf(b)
        if ( pid and not (map[pid] and superExists(map[pid])) and not nativeHasAction(pid) ) then
            local l, r, t, bo = SB.ButtonRect(b)
            if ( l ) then
                local f = ensureSlotHi(b)
                f:ClearAllPoints()
                f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, bo)
                f:SetWidth(r - l)
                f:SetHeight(t - bo)
                f:Show()
                list[table.getn(list) + 1] = f
            end
        end
    end
    if ( table.getn(list) > 0 ) then SB.slotShown = list end
end

local function ensureDragIcon()
    if ( SB.dragIcon ) then return SB.dragIcon end
    local f = CreateFrame("Frame", "SuperMacroBarCursor", UIParent)
    f:SetWidth(36)
    f:SetHeight(36)
    f:SetFrameStrata("TOOLTIP")
    f:EnableMouse(false)
    local t = f:CreateTexture("SuperMacroBarCursorIcon", "ARTWORK")
    t:SetAllPoints(f)
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f:Hide()
    f:SetScript("OnUpdate", function(self)
        if ( SB.dragging and SB.dragging.click and (GetTime() - SB.dragging.click) > 0.35 ) then
            dbg("click timeout")
            SB.dragging = nil
            SB.HideDropSlots()
            self:Hide()
            return
        end
        if ( SB.dragging and not SB.dragging.click and not self.smbDownSeen and IsMouseButtonDown and IsMouseButtonDown("LeftButton") ) then
            self.smbDownSeen = true
        end
        if ( SB.dragging and not SB.dragging.click and self.smbDownSeen and IsMouseButtonDown and not IsMouseButtonDown("LeftButton") ) then
            dbg("release poll")
            SB.Drop()
            return
        end
        if ( not self:IsShown() ) then return end
        local x, y = GetCursorPosition()
        if ( not x ) then return end
        local s = UIParent:GetEffectiveScale()
        if ( not s or s <= 0 ) then s = 1 end
        x = x / s
        y = y / s
        self:ClearAllPoints()
        self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x - 8, y - 8)
    end)
    SB.dragIcon = f
    return f
end

local function showDragIcon(supername)
    local f = ensureDragIcon()
    f.smbDownSeen = nil
    local t = getglobal("SuperMacroBarCursorIcon")
    local tex = superTexture(supername)
    if ( t and tex ) then
        t:SetTexture(tex)
        t:Show()
    end
    if ( not f:IsShown() ) then f:Show() end
end

local function hideDragIcon()
    if ( SB.dragIcon ) then SB.dragIcon:Hide() end
end

function SB.Pickup(supername, isClick)
    if ( not superExists(supername) ) then
        dbg("Pickup not exists " .. tostring(supername))
        return false
    end
    if ( SB.InCombat() ) then
        dbg("combat: cannot drag super macro")
        return true
    end
    SB.dragging = { name = supername, from = nil }
    if ( isClick ) then SB.dragging.click = GetTime() end
    showDragIcon(supername)
    SB.ShowDropSlots()
    dbg("Pickup [" .. tostring(supername) .. "] click=" .. tostring(isClick))
    return true
end

function SB.PickupClick(supername)
    return SB.Pickup(supername, true)
end

local function rectHit(b, x, y, pad)
    local l, r, t, bo = visibleRect(b)
    if ( not l ) then return false end
    pad = pad or 0
    return ( x >= l - pad and x <= r + pad and y >= bo - pad and y <= t + pad )
end

local function buttonAtCursor()
    local rawX, rawY = GetCursorPosition()
    if ( not rawX ) then return nil end
    local s = UIParent:GetEffectiveScale()
    if ( not s or s <= 0 ) then s = 1 end
    local ux, uy = rawX / s, rawY / s
    local pad = 5
    local best, bestD = nil, nil
    for i = 1, table.getn(SB.buttonList) do
        local b = SB.buttonList[i]
        local l, r, t, bo = SB.ButtonRect(b)
        if ( l ) then
            local exact = ( ux >= l and ux <= r and uy >= bo and uy <= t )
            local near = exact or ( ux >= l - pad and ux <= r + pad and uy >= bo - pad and uy <= t + pad )
            if ( near ) then
                local cx, cy = (l + r) * 0.5, (t + bo) * 0.5
                local dx, dy = ux - cx, uy - cy
                local d = dx * dx + dy * dy
                if ( exact ) then d = 0 end
                if ( not best or d < bestD ) then best = b; bestD = d end
            end
        end
    end
    local fm = GetMouseFocus and GetMouseFocus() or nil
    if ( best ) then
        SB.cursorDbg = "hit=" .. tostring(best:GetName()) .. " pid=" .. tostring(pidOf(best))
            .. " hidden=" .. tostring(not (best.IsShown and best:IsShown()))
            .. " raw=(" .. string.format("%.0f,%.0f", rawX, rawY) .. ") ui=(" .. string.format("%.0f,%.0f", ux, uy) .. ") scale=" .. string.format("%.2f", s)
        return best
    end
    SB.cursorDbg = "miss raw=(" .. string.format("%.0f,%.0f", rawX, rawY) .. ") ui=(" .. string.format("%.0f,%.0f", ux, uy)
        .. ") scale=" .. string.format("%.2f", s) .. " focus=" .. tostring(fm and fm.GetName and fm:GetName())
        .. " n=" .. tostring(table.getn(SB.buttonList))
    return nil
end

local function deleteCursor()
    pcall(function()
        if ( DeleteCursorItem ) then pcall(DeleteCursorItem) end
        if ( ClearCursor ) then ClearCursor() end
    end)
end

local function clearNativeSlot(pid)
    if ( not pid ) then return false end
    if ( not nativeHasAction(pid) ) then return true end
    local pickup = nativePickupAction()
    if ( not pickup ) then return false end
    pcall(function()
        if ( ClearCursor ) then ClearCursor() end
        pickup(pid)
    end)
    deleteCursor()
    return not nativeHasAction(pid)
end
SB.ClearNativeSlot = clearNativeSlot

local function nativeSwap(srcPid, dstPid)
    if ( not srcPid or not dstPid ) then return end
    local pu, pl = nativePickupAction(), nativePlaceAction()
    if ( not pu or not pl ) then return end
    pcall(function()
        if ( ClearCursor ) then ClearCursor() end
        pu(srcPid)
        pl(dstPid)
    end)
end

local function positionFrame(f, pid)
    local nb = boundButton(pid)
    if ( not nb ) then return false end
    local l, r, t, bo = SB.ButtonRect(nb)
    if ( not l ) then return false end
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, bo)
    f:SetWidth(r - l)
    f:SetHeight(t - bo)
    return true
end

local function tipFilled()
    if ( GameTooltip.NumLines ) then
        local ok, n = pcall(GameTooltip.NumLines, GameTooltip)
        if ( ok and type(n) == "number" ) then return n > 0 end
    end
    return true
end

local function addSpellTooltip(target)
    local id, name = smbResolveSpell(target)
    if ( not id and not name ) then return false end
    if ( id and GameTooltip.SetSpellByID ) then
        GameTooltip:ClearLines()
        pcall(GameTooltip.SetSpellByID, GameTooltip, id)
        if ( tipFilled() ) then return true end
    end
    if ( id and GameTooltip.SetHyperlink ) then
        GameTooltip:ClearLines()
        pcall(GameTooltip.SetHyperlink, GameTooltip, "spell:" .. tostring(id))
        if ( tipFilled() ) then return true end
    end
    if ( name ) then
        GameTooltip:ClearLines()
        GameTooltip:SetText(name, 1, 1, 1)
        return true
    end
    return false
end

local function addItemTooltip(target)
    local id, name = smbResolveItem(target)
    if ( not id and not name ) then return false end
    if ( id and GameTooltip.SetItemByID ) then
        GameTooltip:ClearLines()
        pcall(GameTooltip.SetItemByID, GameTooltip, id)
        if ( tipFilled() ) then return true end
    end
    if ( id and GameTooltip.SetHyperlink ) then
        GameTooltip:ClearLines()
        pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. tostring(id) .. ":0:0:0:0:0:0:0")
        if ( tipFilled() ) then return true end
    end
    if ( name ) then
        GameTooltip:ClearLines()
        GameTooltip:SetText(name, 1, 1, 1)
        return true
    end
    return false
end

local function frameTooltip(self)
    local name = self.smbName
    if ( not name or not GameTooltip ) then return end
    local body = superBody(name)
    local dir = smbParseDirectives(body)
    local tip1 = type(SM_VARS) == "table" and SM_VARS.macroTip1 == 1
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    if ( tip1 ) then
        local target = dir.tipArg or smbFirstActionTarget(body)
        if ( target ) then
            local done
            if ( string.find(string.lower(target), "^item:", 1) ) then
                done = addItemTooltip(target) or addSpellTooltip(target)
            else
                done = addSpellTooltip(target) or addItemTooltip(target)
            end
            if ( done ) then
                GameTooltip:Show()
                return
            end
        end
    end
    GameTooltip:AddLine(name, 1, 1, 1)
    GameTooltip:Show()
end

function SB.OnDropToFrame(f)
    if ( SB.dragging ) then
        dbg("frame receiveDrag")
        SB.Drop()
        return
    end
    local pid = f.smbPid
    if ( not pid ) then return end
    if ( SB.InCombat() ) then return end
    local map = SB.mapRef or SB.Map()
    local name = map[pid]
    if ( not superExists(name) ) then
        local fr = SB.frames[pid]
        if ( fr and superExists(fr.smbName) ) then name = fr.smbName end
    end
    if ( not superExists(name) ) then return end
    local pl = nativePlaceAction()
    if ( pl ) then pcall(pl, pid) end
    if ( nativeHasAction(pid) ) then
        map[pid] = nil
        setForced(pid, nil)
        setSlotBtn(pid, nil)
        dbg("frame native drop onto " .. tostring(pid) .. " -> unbind")
    end
    SB.Refresh()
end

local function syncLabelStyle(fs, nb, f)
    if ( not fs or not f ) then return end
    local nf
    if ( nb and nb.GetName ) then
        local nn = nb:GetName()
        if ( nn ) then nf = getglobal(nn .. "Name") end
    end
    local w
    if ( nf ) then
        if ( nf.GetWidth ) then
            local okw, nw = pcall(nf.GetWidth, nf)
            if ( okw and type(nw) == "number" ) then w = nw end
        end
        if ( nf.GetFontObject and fs.SetFontObject ) then
            local fo = nf:GetFontObject()
            if ( fo ) then pcall(fs.SetFontObject, fs, fo) end
        end
        if ( nf.GetTextColor and fs.SetTextColor ) then
            local okc, r, g, b = pcall(nf.GetTextColor, nf)
            if ( okc and r ) then pcall(fs.SetTextColor, fs, r, g, b) end
        end
        if ( nf.GetPoint and fs.ClearAllPoints and fs.SetPoint ) then
            local okp, point, rel, relPoint, xo, yo = pcall(nf.GetPoint, nf)
            if ( okp and point ) then
                pcall(function()
                    fs:ClearAllPoints()
                    fs:SetPoint(point, f, relPoint or point, xo or 0, yo or 0)
                end)
            end
        end
    end
    if ( w == nil ) then w = 36 end
    pcall(fs.SetWidth, fs, w)
    pcall(fs.SetWordWrap, fs, false)
    pcall(fs.SetNonSpaceWrap, fs, false)
end

local cdDriver = CreateFrame("Frame", "SuperMacroBarCDDriver", UIParent)
SB.cdDriver = cdDriver
SB.cdHoldUntil = 0
SB.cdAcc = 0
SB.cdAny = false
SB.cdRunning = false

local SMB_CD_ALPHA = 0.55

local function smbFormatCd(rem)
    if ( rem > 99 ) then return "X" end
    if ( rem > 10 ) then
        local v = math.ceil(rem)
        if ( v > 99 ) then return "X" end
        return tostring(v)
    end
    if ( rem >= 1.5 ) then
        return string.format("%.1f", math.ceil(rem * 2) / 2)
    end
    local v = math.ceil(rem * 10) / 10
    if ( v < 0.1 ) then v = 0.1 end
    return string.format("%.1f", v)
end
SB.FormatCd = smbFormatCd

local function smbCdFontSize(h, str)
    local n = string.len(str or "")
    local ratio = 0.64
    if ( n >= 4 ) then
        ratio = 0.42
    elseif ( n == 3 ) then
        ratio = 0.50
    elseif ( n == 2 ) then
        ratio = 0.58
    end
    local size = math.floor(h * ratio + 0.5)
    if ( size < 8 ) then size = 8 end
    return size
end

local function ensureCdText(f)
    if ( f.smbCdText ~= nil ) then return f.smbCdText or nil end
    local tf = CreateFrame("Frame", nil, f)
    tf:SetAllPoints(f)
    tf:SetFrameLevel((f:GetFrameLevel() or 1) + 2)
    local fs = tf:CreateFontString(nil, "OVERLAY")
    local h = f:GetHeight() or 36
    local size = smbCdFontSize(h, "0")
    local ok = false
    if ( fs.SetFont ) then
        ok = pcall(fs.SetFont, fs, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "OUTLINE")
    end
    if ( not ok ) then
        f.smbCdText = false
        pcall(tf.Hide, tf)
        return nil
    end
    f.smbCdFontSize = size
    fs:SetPoint("CENTER", f, "CENTER", 0, 0)
    pcall(fs.SetJustifyH, fs, "CENTER")
    pcall(fs.SetJustifyV, fs, "MIDDLE")
    if ( fs.SetTextColor ) then pcall(fs.SetTextColor, fs, 1, 0.95, 0.8) end
    if ( fs.SetWordWrap ) then pcall(fs.SetWordWrap, fs, false) end
    pcall(fs.Hide, fs)
    f.smbCdTextFrame = tf
    f.smbCdText = fs
    return fs
end

local function ensureCdShade(f)
    if ( f.smbCdShade ) then return f.smbCdShade end
    local sh = f:CreateTexture(nil, "OVERLAY")
    sh:SetTexture("Interface\\Buttons\\WHITE8X8")
    sh:SetVertexColor(0, 0, 0, SMB_CD_ALPHA)
    sh:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
    sh:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    sh:SetHeight(0)
    if ( sh.SetDrawLayer ) then pcall(sh.SetDrawLayer, sh, "OVERLAY", 6) end
    if ( sh.SetSnapToPixelGrid ) then pcall(sh.SetSnapToPixelGrid, sh, false) end
    if ( sh.SetTexelSnappingBias ) then pcall(sh.SetTexelSnappingBias, sh, 0) end
    sh:Hide()
    f.smbCdShade = sh
    return sh
end

local function hideCdArt(f)
    if ( f.smbCdText and f.smbCdText ~= false and f.smbCdText:IsShown() ) then f.smbCdText:Hide() end
    if ( f.smbCdShade and f.smbCdShade:IsShown() ) then f.smbCdShade:Hide() end
    f.smbCdActive = nil
    f.smbCdTextStr = nil
end

local function updateFrameCd(f, s, d, now)
    local rem = 0
    if ( d and d > 0 and s and s > 0 ) then
        rem = s + d - now
    end
    if ( rem <= 0 ) then
        if ( f.smbCdActive ) then hideCdArt(f) end
        return false
    end
    local endAt = now + rem + 0.25
    if ( endAt > (SB.cdHoldUntil or 0) ) then SB.cdHoldUntil = endAt end
    local frac = rem / d
    local sh = ensureCdShade(f)
    local h = f:GetHeight()
    if ( not h or h <= 0 ) then h = 36 end
    local hh = (h - 4) * frac
    if ( hh < 1 ) then hh = 1 end
    sh:SetHeight(hh)
    if ( not sh:IsShown() ) then sh:Show() end
    local fs = ensureCdText(f)
    if ( fs ) then
        local str = smbFormatCd(rem)
        local want = smbCdFontSize(h, str)
        if ( str ~= f.smbCdTextStr ) then
            if ( want ~= f.smbCdFontSize and fs.SetFont ) then
                local oks = pcall(fs.SetFont, fs, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", want, "OUTLINE")
                if ( oks ) then f.smbCdFontSize = want end
            end
            fs:SetText(str)
            f.smbCdTextStr = str
        end
        if ( not fs:IsShown() ) then fs:Show() end
    end
    f.smbCdActive = true
    f.smbCdFrac = frac
    return true
end

function SB.UpdateCooldowns(now)
    now = now or GetTime()
    local cache = {}
    local any = false
    for _, f in pairs(SB.frames) do
        local info = f.smbCdInfo
        if ( not info ) then
            if ( f.smbCdActive ) then hideCdArt(f) end
        elseif ( f:IsShown() ) then
            local key = info.kind .. ":" .. tostring(info.id or info.name or "")
            local hit = cache[key]
            local s, d
            if ( hit ) then
                s, d = hit[1], hit[2]
            else
                if ( info.kind == "spell" ) then
                    s, d = smbSpellCooldown(info.id, info.name)
                else
                    s, d = smbItemCooldown(info.id)
                end
                cache[key] = { s, d }
            end
            if ( updateFrameCd(f, s, d, now) ) then any = true end
        elseif ( f.smbCdActive ) then
            hideCdArt(f)
        end
    end
    SB.cdAny = any
    return any
end

local function cdDriverOnUpdate(self, elapsed)
    SB.cdAcc = (SB.cdAcc or 0) + (elapsed or 0)
    if ( SB.cdAcc < 0.05 ) then return end
    SB.cdAcc = 0
    local now = GetTime()
    local any = SB.UpdateCooldowns(now)
    if ( not any and now > (SB.cdHoldUntil or 0) ) then
        self:SetScript("OnUpdate", nil)
        SB.cdRunning = false
    end
end

function SB.KickCooldownDriver(seconds)
    local now = GetTime()
    local keep = now + (seconds or 0)
    if ( keep > (SB.cdHoldUntil or 0) ) then SB.cdHoldUntil = keep end
    if ( not SB.cdRunning ) then
        SB.cdRunning = true
        SB.cdAcc = 0
        cdDriver:SetScript("OnUpdate", cdDriverOnUpdate)
    end
end

function SB.RefreshCooldowns()
    local now = GetTime()
    local any = SB.UpdateCooldowns(now)
    if ( any ) then SB.KickCooldownDriver(0) end
    return any
end

local cdEv = CreateFrame("Frame", "SuperMacroBarCDEventFrame", UIParent)
SB.eventFrame = cdEv
local CD_EVENTS = {
    "SPELL_UPDATE_COOLDOWN",
    "ACTIONBAR_UPDATE_COOLDOWN",
    "BAG_UPDATE_COOLDOWN",
    "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_START",
    "UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED",
    "SPELLS_CHANGED",
    "PLAYER_ENTERING_WORLD",
}
for i = 1, table.getn(CD_EVENTS) do
    pcall(cdEv.RegisterEvent, cdEv, CD_EVENTS[i])
end
cdEv:SetScript("OnEvent", function(self, event, arg1)
    if ( event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_SPELLCAST_START"
        or event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED"
        or event == "UNIT_SPELLCAST_INTERRUPTED" ) then
        if ( arg1 and arg1 ~= "player" ) then return end
    end
    SB.RefreshCooldowns()
end)

local function ensureFrame(pid)
    local f = SB.frames[pid]
    if ( f ) then return f end
    if ( SB.InCombat() ) then return nil end
    f = CreateFrame("CheckButton", "SuperMacroBarButton" .. tostring(pid), UIParent, "SecureActionButtonTemplate")
    f.smbPid = pid
    f:SetWidth(36)
    f:SetHeight(36)
    f:SetFrameStrata("HIGH")
    f:SetFrameLevel(600)
    f:EnableMouse(true)
    pcall(function() f:RegisterForClicks("LeftButtonUp") end)
    pcall(function() f:RegisterForDrag("LeftButton") end)
    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(f)
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if ( tex.SetDrawLayer ) then pcall(tex.SetDrawLayer, tex, "ARTWORK", 7) end
    local fs = f:CreateFontString(nil, "OVERLAY")
    local okFont = pcall(fs.SetFontObject, fs, GameFontNormalSmall)
    if ( not okFont or not GameFontNormalSmall ) then
        if ( STANDARD_TEXT_FONT ) then pcall(fs.SetFont, fs, STANDARD_TEXT_FONT, 10, "OUTLINE") end
    end
    fs:SetPoint("BOTTOM", f, "BOTTOM", 0, 2)
    if ( fs.SetTextColor ) then fs:SetTextColor(1, 1, 1) end
    if ( fs.SetJustifyH ) then fs:SetJustifyH("CENTER") end
    f.smbTex = tex
    f.smbLabel = fs
    syncLabelStyle(fs, boundButton(pid), f)
    f:SetScript("OnEnter", frameTooltip)
    f:SetScript("OnLeave", function(self)
        if ( GameTooltip and GameTooltip:IsOwned(self) ) then GameTooltip:Hide() end
    end)
    f:SetScript("OnReceiveDrag", function(self)
        SB.OnDropToFrame(self)
    end)
    f:SetScript("OnDragStart", function(self)
        if ( SB.justHandled and (GetTime() - SB.justHandled) < 0.15 ) then return end
        local id = self.smbPid
        local name = boundNameOf(id)
        if ( superExists(name) ) then
            if ( SB.InCombat() ) then return end
            SB.pendDrag = nil
            SB.dragging = { name = name, from = id }
            showDragIcon(name)
            SB.ShowDropSlots()
            dbg("frame dragStart pid=" .. tostring(id) .. " [" .. tostring(name) .. "]")
        end
    end)
    f:SetScript("OnMouseDown", function(self, button)
        if ( button ~= "LeftButton" ) then return end
        if ( SB.InCombat() ) then return end
        local id = self.smbPid
        local name = boundNameOf(id)
        if ( superExists(name) ) then
            local x, y = GetCursorPosition()
            SB.pendDrag = { pid = id, name = name, x = x, y = y }
        end
    end)
    f:Hide()
    SB.frames[pid] = f
    return f
end

function SB.CleanNativeButtons()
    for i = 1, table.getn(SB.buttonList) do
        local b = SB.buttonList[i]
        if ( b and b.GetAttribute and b.SetAttribute ) then
            local mt = b:GetAttribute("macrotext")
            if ( type(mt) == "string" and string.sub(mt, 1, string.len(MACRO_PREFIX)) == MACRO_PREFIX ) then
                pcall(function()
                    b:SetAttribute("type", "action")
                    b:SetAttribute("macrotext", nil)
                end)
                if ( ActionButton_Update ) then pcall(ActionButton_Update, b) end
            end
        end
    end
end

function SB.Refresh(silent)
    SB.mapRef = SB.Map()
    if ( SB.InCombat() ) then
        SB.pendingRefresh = true
        return
    end
    SB.CollectButtons()
    SB.CleanNativeButtons()
    local map = SB.mapRef
    for pid, name in pairs(map) do
        if ( not superExists(name) ) then
            map[pid] = nil
            setForced(pid, nil)
            setSlotBtn(pid, nil)
        elseif ( nativeHasAction(pid) and not isForced(pid) ) then
            dbg("native action on bound slot " .. tostring(pid) .. " -> unbind")
            map[pid] = nil
            setForced(pid, nil)
            setSlotBtn(pid, nil)
        end
    end
    local fm0 = forceMapOf(playerKey(), false)
    if ( fm0 ) then
        local stale = {}
        for pid in pairs(fm0) do
            if ( not map[pid] ) then stale[table.getn(stale) + 1] = pid end
        end
        for i = 1, table.getn(stale) do fm0[stale[i]] = nil end
    end
    local active = {}
    for pid, name in pairs(map) do
        local nb = boundButton(pid)
        if ( nb ) then
            local f = ensureFrame(pid)
            if ( f ) then
                local mt = macroTextFor(pid)
                if ( f:GetAttribute("type") ~= "macro" or f:GetAttribute("macrotext") ~= mt ) then
                    pcall(function()
                        f:SetAttribute("macrotext", mt)
                        f:SetAttribute("type", "macro")
                    end)
                end
                f.smbName = name
                f.smbCdInfo = smbCooldownInfo(name)
                local tex = superTexture(name)
                if ( tex ) then
                    f.smbTex:SetTexture(tex)
                    f.smbTex:Show()
                else
                    f.smbTex:Hide()
                end
                syncLabelStyle(f.smbLabel, nb, f)
                f.smbLabel:SetText(name)
                SB.ApplyLabel(f)
                if ( positionFrame(f, pid) ) then
                    if ( not f:IsShown() ) then f:Show() end
                    active[pid] = true
                end
            end
        end
    end
    for pid, f in pairs(SB.frames) do
        if ( not active[pid] and f:IsShown() ) then
            f:Hide()
            hideCdArt(f)
        end
    end
    SB.pendingRefresh = nil
    SB.RefreshCooldowns()
end

function SB.DropOnButton(btn, d)
    if ( not btn or not d ) then return end
    local bn = btn.GetName and btn:GetName() or nil
    local pid = pidOf(btn)
    if ( not pid ) then
        dbg("cannot drop: button " .. tostring(bn) .. " has no action id")
        return
    end
    local map = SB.mapRef or SB.Map()
    local from = d.from
    dbg("DropOnButton " .. tostring(bn) .. " pid=" .. tostring(pid) .. " from=" .. tostring(from)
        .. " targetName=" .. tostring(map[pid]) .. " hasNative=" .. tostring(nativeHasAction(pid))
        .. " fromNative=" .. tostring(from and nativeHasAction(from)))
    if ( from == pid ) then
        dbg("DropOnButton: same slot, no-op")
        return
    end
    if ( SB.InCombat() ) then
        dbg("combat: cannot modify action bar")
        return
    end
    local targetName = map[pid]
    if ( targetName and not superExists(targetName) ) then
        targetName = nil
        map[pid] = nil
        setForced(pid, nil)
        setSlotBtn(pid, nil)
    end
    if ( targetName ) then
        map[pid] = d.name
        if ( from ) then map[from] = targetName end
        setSlotBtn(pid, bn)
        SB.Refresh()
        if ( from ) then
            dbg("swap pid=" .. tostring(from) .. "<->" .. tostring(pid) .. " [" .. tostring(d.name) .. "] / [" .. tostring(targetName) .. "]")
        else
            dbg("replaced [" .. tostring(targetName) .. "] with [" .. tostring(d.name) .. "] at pid=" .. tostring(pid) .. " " .. tostring(bn))
        end
        return
    end
    if ( nativeHasAction(pid) ) then
        local pickup = nativePickupAction()
        if ( pickup ) then
            pcall(function()
                if ( ClearCursor ) then ClearCursor() end
                pickup(pid)
            end)
            deleteCursor()
        end
        if ( nativeHasAction(pid) ) then
            dbg("slot " .. tostring(pid) .. " (" .. tostring(bn) .. ") has a native action that cannot be cleared -> force overlay")
            if ( from ) then
                map[from] = nil
                setForced(from, nil)
                setSlotBtn(from, nil)
            end
            map[pid] = d.name
            setForced(pid, true)
            setSlotBtn(pid, bn)
            SB.Refresh()
            return
        end
    end
    if ( from ) then
        map[from] = nil
        setForced(from, nil)
        setSlotBtn(from, nil)
    end
    map[pid] = d.name
    setSlotBtn(pid, bn)
    setForced(pid, nil)
    SB.Refresh()
    if ( from ) then
        dbg("moved [" .. tostring(d.name) .. "] pid=" .. tostring(from) .. "->" .. tostring(pid) .. " " .. tostring(bn))
    else
        dbg("placed [" .. tostring(d.name) .. "] at pid=" .. tostring(pid) .. " " .. tostring(bn))
    end
end

function SB.Drop()
    local d = SB.dragging
    SB.dragging = nil
    SB.HideDropSlots()
    SB.pendDrag = nil
    SB.justHandled = GetTime()
    hideDragIcon()
    if ( not d ) then
        dbg("Drop: nothing dragging")
        return
    end
    local map = SB.mapRef or SB.Map()
    local btn = buttonAtCursor()
    dbg("Drop [" .. tostring(d.name) .. "] from=" .. tostring(d.from) .. " btn=" .. tostring(btn and btn:GetName()) .. " " .. tostring(SB.cursorDbg))
    if ( not btn ) then
        if ( d.from ) then
            map[d.from] = nil
            setForced(d.from, nil)
            setSlotBtn(d.from, nil)
            SB.Refresh()
            dbg("removed [" .. tostring(d.name) .. "]")
        end
        return
    end
    SB.DropOnButton(btn, d)
end

function SB.DropOnId(id)
    local d = SB.dragging
    SB.dragging = nil
    SB.HideDropSlots()
    SB.pendDrag = nil
    SB.justHandled = GetTime()
    hideDragIcon()
    if ( not d ) then return end
    local btn = boundButton(id)
    if ( btn ) then
        SB.DropOnButton(btn, d)
    elseif ( d.from ) then
        local map = SB.mapRef or SB.Map()
        map[d.from] = nil
        setForced(d.from, nil)
        setSlotBtn(d.from, nil)
        SB.Refresh()
    end
end

function SuperMacroBar_Click(id)
    local num = tonumber(id)
    if ( not num ) then return end
    if ( SB.dragging ) then
        SB.DropOnId(num)
        return
    end
    if ( SB.justHandled and (GetTime() - SB.justHandled) < 0.25 ) then return end
    local map = SB.mapRef or SB.Map()
    local name = map[num]
    if ( not superExists(name) ) then
        local f = SB.frames[num]
        if ( f and superExists(f.smbName) ) then
            name = f.smbName
            map[num] = name
        end
    end
    if ( superExists(name) ) then
        if ( RunSuperMacro ) then RunSuperMacro(name) end
        SB.KickCooldownDriver(3.0)
    elseif ( name ) then
        map[num] = nil
        setSlotBtn(num, nil)
        SB.pendingRefresh = true
    end
end

function SuperMacroBar_DropDragging()
    if ( SB.dragging ) then
        dbg("panel dragStop")
        SB.Drop()
    end
end

local SMBAR_FILL_KEY = "酩酊的水长东 of Basin of Stars"

local function fillBody(idx)
    local head = "#showtooltip 魔爆术\n/cast 魔爆术\n"
    local pad = {}
    local total = string.len(head)
    local k = 0
    while ( total < 900 ) do
        k = k + 1
        local line = "# P" .. string.format("%03d", idx) .. "-" .. tostring(k) .. " " .. string.rep("x", 32) .. "\n"
        pad[#pad + 1] = line
        total = total + string.len(line)
    end
    return head .. table.concat(pad)
end

function SB.FillTest(slots)
    slots = tonumber(slots) or 96
    if ( slots < 1 ) then slots = 1 end
    if ( slots > 120 ) then slots = 120 end
    if ( SB.InCombat() ) then
        out("combat: cannot fill, leave combat first")
        return
    end
    if ( type(SM_SUPER) ~= "table" ) then SM_SUPER = {} end
    if ( type(SM_VARS) ~= "table" ) then SM_VARS = {} end
    if ( type(SM_ACTION_SUPER) ~= "table" ) then SM_ACTION_SUPER = {} end
    if ( type(SM_ACTION_SUPER[SMBAR_FILL_KEY]) ~= "table" ) then SM_ACTION_SUPER[SMBAR_FILL_KEY] = {} end
    if ( type(SM_VARS.smbarFillBackup) ~= "table" ) then SM_VARS.smbarFillBackup = {} end
    if ( not SM_VARS.smbarFillBackup[SMBAR_FILL_KEY] ) then
        local oldMap, oldForce = {}, {}
        for k, v in pairs(SM_ACTION_SUPER[SMBAR_FILL_KEY]) do oldMap[k] = v end
        local fmOld = type(SM_VARS.smbarForce) == "table" and SM_VARS.smbarForce[SMBAR_FILL_KEY] or nil
        if ( type(fmOld) == "table" ) then
            for k, v in pairs(fmOld) do oldForce[k] = v end
        end
        SM_VARS.smbarFillBackup[SMBAR_FILL_KEY] = { map = oldMap, force = oldForce }
    end
    local created = 0
    for i = 1, slots do
        local name = string.format("S%03d", i)
        local tex = nil
        if ( i > 1 ) then tex = 132089 end
        SM_SUPER[name] = { name, tex, fillBody(i) }
        created = created + 1
    end
    if ( SuperMacroMarkOrderedDirty ) then pcall(SuperMacroMarkOrderedDirty) end
    if ( SuperMacroEnsureOrdered ) then pcall(SuperMacroEnsureOrdered) end
    if ( type(SM_VARS.smbarSlotBtn) == "table" ) then SM_VARS.smbarSlotBtn[SMBAR_FILL_KEY] = nil end
    if ( SuperMacroFrame_Update ) then pcall(SuperMacroFrame_Update) end
    local map = SM_ACTION_SUPER[SMBAR_FILL_KEY]
    for k in pairs(map) do map[k] = nil end
    local fm = forceMapOf(SMBAR_FILL_KEY, true)
    for k in pairs(fm) do fm[k] = nil end
    for i = 1, slots do
        local name = string.format("S%03d", i)
        map[i] = name
        fm[i] = true
    end
    if ( playerKey() == SMBAR_FILL_KEY ) then
        SB.mapRef = SB.Map()
        SB.Refresh()
        if ( SuperMacroFrame_Update ) then pcall(SuperMacroFrame_Update) end
        out("filled " .. tostring(created) .. " super macros on slots 1.." .. tostring(slots) .. " for current character")
    else
        out("filled " .. tostring(created) .. " super macros for [" .. SMBAR_FILL_KEY .. "], current=" .. tostring(playerKey()))
    end
end

function SB.UnfillTest()
    if ( SB.InCombat() ) then
        out("combat: cannot unfill, leave combat first")
        return
    end
    local bk = type(SM_VARS) == "table" and type(SM_VARS.smbarFillBackup) == "table" and SM_VARS.smbarFillBackup[SMBAR_FILL_KEY] or nil
    if ( type(SM_ACTION_SUPER) ~= "table" ) then SM_ACTION_SUPER = {} end
    local restored = 0
    if ( bk and type(bk.map) == "table" ) then
        local map = {}
        for k, v in pairs(bk.map) do map[k] = v; restored = restored + 1 end
        SM_ACTION_SUPER[SMBAR_FILL_KEY] = map
    else
        SM_ACTION_SUPER[SMBAR_FILL_KEY] = {}
    end
    if ( type(SM_VARS) == "table" ) then
        if ( type(SM_VARS.smbarForce) == "table" ) then SM_VARS.smbarForce[SMBAR_FILL_KEY] = nil end
        if ( type(bk) == "table" and type(bk.force) == "table" ) then
            local f = {}
            local any = false
            for k, v in pairs(bk.force) do f[k] = v; any = true end
            if ( any ) then
                if ( type(SM_VARS.smbarForce) ~= "table" ) then SM_VARS.smbarForce = {} end
                SM_VARS.smbarForce[SMBAR_FILL_KEY] = f
            end
        end
        if ( type(SM_VARS.smbarFillBackup) == "table" ) then SM_VARS.smbarFillBackup[SMBAR_FILL_KEY] = nil end
    end
    if ( type(SM_SUPER) == "table" ) then
        for i = 1, 120 do
            local name = string.format("S%03d", i)
            if ( SM_SUPER[name] ) then SM_SUPER[name] = nil end
        end
    end
    if ( SuperMacroMarkOrderedDirty ) then pcall(SuperMacroMarkOrderedDirty) end
    if ( SuperMacroEnsureOrdered ) then pcall(SuperMacroEnsureOrdered) end
    if ( type(SM_VARS) == "table" and type(SM_VARS.smbarSlotBtn) == "table" ) then SM_VARS.smbarSlotBtn[SMBAR_FILL_KEY] = nil end
    if ( playerKey() == SMBAR_FILL_KEY ) then
        SB.mapRef = SB.Map()
        SB.Refresh()
        if ( SuperMacroFrame_Update ) then pcall(SuperMacroFrame_Update) end
    end
    out("unfilled; restored bindings=" .. tostring(restored))
end

function SB.Unbind(pid)
    local map = SB.mapRef or SB.Map()
    if ( map[pid] ) then
        map[pid] = nil
        setForced(pid, nil)
        setSlotBtn(pid, nil)
        SB.Refresh()
        return true
    end
    return false
end

function SB.MigrateLegacy()
    if ( SB.InCombat() ) then
        SB.pendingMigrate = true
        return
    end
    SB.pendingMigrate = nil
    SB.CollectButtons()
    local map = SB.Map()
    SB.mapRef = map
    local cleaned = 0
    for pid, supername in pairs(map) do
        if ( not superExists(supername) ) then
            map[pid] = nil
        elseif ( nativeHasAction(pid) ) then
            local txt = nativeGetActionText(pid)
            if ( txt and string.sub(txt, 1, 4) == "SMSP" ) then
                if ( clearNativeSlot(pid) ) then cleaned = cleaned + 1 end
            end
        end
    end
    local carriers = type(SM_VARS) == "table" and SM_VARS.superCarriers
    if ( type(carriers) == "table" ) then
        for sname, cname in pairs(carriers) do
            local idx = GetMacroIndexByName and GetMacroIndexByName(cname)
            if ( idx and idx > 0 and DeleteMacro ) then pcall(DeleteMacro, idx) end
            carriers[sname] = nil
        end
    end
    SB.Refresh()
    if ( cleaned > 0 ) then out("legacy slots cleaned: " .. tostring(cleaned)) end
end

local lastSync = 0
local function tick()
    local p = SB.pendDrag
    if ( p ) then
        local down = IsMouseButtonDown and IsMouseButtonDown("LeftButton")
        if ( not down ) then
            SB.pendDrag = nil
        elseif ( not SB.dragging ) then
            local x, y = GetCursorPosition()
            local s = UIParent:GetEffectiveScale() or 1
            if ( x and p.x and ((x - p.x) * (x - p.x) + (y - p.y) * (y - p.y)) > (12 * s) * (12 * s) ) then
                SB.pendDrag = nil
                if ( superExists(p.name) ) then
                    SB.dragging = { name = p.name, from = p.pid }
                    showDragIcon(p.name)
                    SB.ShowDropSlots()
                    dbg("pendDrag start pid=" .. tostring(p.pid) .. " [" .. tostring(p.name) .. "]")
                end
            end
        else
            SB.pendDrag = nil
        end
    end
    if ( not SB.InCombat() and (GetTime() - lastSync) > 0.25 ) then
        lastSync = GetTime()
        if ( SB.mapRef ) then
            for pid, f in pairs(SB.frames) do
                if ( f:IsShown() ) then positionFrame(f, pid) end
            end
        end
    end
end

function SB.Init()
    SB.mapRef = SB.Map()
    SB.CollectButtons()
    if ( not SB.InCombat() ) then
        SB.Refresh()
    else
        SB.pendingRefresh = true
    end
end

local ev = CreateFrame("Frame", "SuperMacroBarTickFrame", UIParent)
SB.tickFrame = ev
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:SetScript("OnEvent", function(self, event, arg1)
    if ( event == "ADDON_LOADED" ) then
        if ( arg1 == "SuperMacro" ) then
            SB.Init()
        end
    elseif ( event == "PLAYER_ENTERING_WORLD" ) then
        SB.mapRef = SB.Map()
        SB.CollectButtons()
        if ( SB.pendingMigrate and SB.MigrateLegacy ) then SB.MigrateLegacy() end
        if ( not SB.InCombat() ) then SB.Refresh() end
    elseif ( event == "PLAYER_REGEN_ENABLED" ) then
        if ( SB.pendingMigrate and SB.MigrateLegacy ) then SB.MigrateLegacy() end
        if ( not SB.InCombat() ) then SB.Refresh() end
    elseif ( event == "PLAYER_REGEN_DISABLED" ) then
        SB.pendDrag = nil
        if ( SB.dragging ) then
            SB.dragging = nil
            SB.HideDropSlots()
            hideDragIcon()
        end
    end
end)
ev:SetScript("OnUpdate", function() tick() end)

local function shownOf(r)
    if ( not r or not r.IsShown ) then return nil end
    local ok, v = pcall(r.IsShown, r)
    if ( ok ) then return v end
    return nil
end

SLASH_SMBAR1 = "/smbar"
SlashCmdList["SMBAR"] = function(msg)
    local raw = msg or ""
    local lower = string.lower(raw)
    if ( lower == "diag" ) then
        SB.CollectButtons()
        local map = SB.mapRef or SB.Map()
        local nf = 0
        for _ in pairs(SB.frames) do nf = nf + 1 end
        out("version " .. SB.VERSION .. " buttons=" .. tostring(table.getn(SB.buttonList)) .. " frames=" .. tostring(nf))
        local count = 0
        for pid, name in pairs(map) do
            count = count + 1
            local f = SB.frames[pid]
            local nb = boundButton(pid)
            local nl, nr, nt, nbo = nb and SB.ButtonRect(nb) or nil
            out("bind " .. tostring(pid) .. " -> " .. tostring(name)
                .. " super=" .. tostring(superExists(name))
                .. " native=" .. tostring(nativeHasAction(pid))
                .. " nativeText=" .. tostring(nativeGetActionText(pid))
                .. " nativeTex=" .. tostring(nativeGetActionTexture(pid)))
            if ( f ) then
                local fl, fr, ft, fbo = rectOf(f)
                out("  frame " .. tostring(f:GetName()) .. " shown=" .. tostring(f:IsShown())
                    .. " alpha=" .. tostring(f:GetAlpha())
                    .. " type=" .. tostring(f.GetAttribute and f:GetAttribute("type"))
                    .. " mt=" .. tostring(f.GetAttribute and f:GetAttribute("macrotext"))
                    .. " tex=" .. tostring(f.smbTex:GetTexture())
                    .. " rect=" .. tostring(fl and string.format("%.0f,%.0f,%.0f,%.0f", fl, fr, ft, fbo)))
            else
                out("  frame=nil")
            end
            out("  nativeBtn=" .. tostring(nb and nb:GetName()) .. " shown=" .. tostring(nb and nb:IsShown())
                .. " rect=" .. tostring(nl and string.format("%.0f,%.0f,%.0f,%.0f", nl, nr, nt, nbo))
                .. " type=" .. tostring(nb and nb.GetAttribute and nb:GetAttribute("type"))
                .. " mt=" .. tostring(nb and nb.GetAttribute and nb:GetAttribute("macrotext")))
        end
        out("binds=" .. tostring(count)
            .. " DeleteCursorItem=" .. tostring(DeleteCursorItem ~= nil)
            .. " ClearCursor=" .. tostring(ClearCursor ~= nil)
            .. " SM_NativePickupAction=" .. tostring(SM_NativePickupAction ~= nil)
            .. " SM_NativePlaceAction=" .. tostring(SM_NativePlaceAction ~= nil)
            .. " UseActionHooked=" .. tostring(UseAction == SM_SuperUseAction))
        out("page=" .. tostring(GetActionBarPage and GetActionBarPage())
            .. " main=" .. tostring(MainMenuBar and MainMenuBar:IsShown())
            .. " mbbl=" .. tostring(MultiBarBottomLeft and MultiBarBottomLeft:IsShown())
            .. " mbbr=" .. tostring(MultiBarBottomRight and MultiBarBottomRight:IsShown())
            .. " mbr=" .. tostring(MultiBarRight and MultiBarRight:IsShown())
            .. " mbl=" .. tostring(MultiBarLeft and MultiBarLeft:IsShown()))
    elseif ( lower == "where" ) then
        local rawX, rawY = GetCursorPosition()
        local s = UIParent:GetEffectiveScale() or 1
        local fm = GetMouseFocus and GetMouseFocus() or nil
        local hit = buttonAtCursor()
        out("cursor raw=(" .. string.format("%.0f,%.0f", rawX or 0, rawY or 0) .. ") ui=(" .. string.format("%.0f,%.0f", (rawX or 0) / s, (rawY or 0) / s) .. ") scale=" .. string.format("%.2f", s) .. " focus=" .. tostring(fm and fm.GetName and fm:GetName()) .. " hit=" .. tostring(hit and hit:GetName()) .. " " .. tostring(SB.cursorDbg))
        for i = 1, table.getn(SB.buttonList) do
            local b = SB.buttonList[i]
            local bl, br, bt, bb = SB.ButtonRect(b)
            if ( bl ) then
                out("btn " .. tostring(b:GetName()) .. " pid=" .. tostring(pidOf(b)) .. " shown=" .. tostring(b:IsShown())
                    .. " rect=" .. string.format("%.0f,%.0f,%.0f,%.0f", bl, br, bt, bb))
            end
        end
    elseif ( string.sub(lower, 1, 6) == "tiplog" ) then
        if ( type(SM_VARS) ~= "table" ) then SM_VARS = {} end
        local arg = string.gsub(string.sub(lower, 7), "^%s*(.-)%s*$", "%1")
        if ( arg == "on" ) then
            SM_VARS.smTipTrace = 1
            if ( not SB.iconHooked and hooksecurefunc ) then
                SB.iconHooked = true
                for p = 1, table.getn(SB.BUTTON_PREFIXES) do
                    local prefix = SB.BUTTON_PREFIXES[p]
                    for i = 1, 12 do
                        local t = getglobal(prefix .. i .. "Icon")
                        if ( t and t.SetTexture ) then
                            pcall(hooksecurefunc, t, "SetTexture", function(self, tex)
                                if ( not SM_VARS or SM_VARS.smTipTrace ~= 1 ) then return end
                                SM_TIP_TRACE = SM_TIP_TRACE or {}
                                table.insert(SM_TIP_TRACE, { t = GetTime(), tag = "native", tex = tostring(tex), stack = (debugstack and debugstack(2, 8, 1)) or "" })
                                if ( table.getn(SM_TIP_TRACE) > 12 ) then table.remove(SM_TIP_TRACE, 1) end
                            end)
                        end
                    end
                end
            end
            out("tiplog on: hover the macro once, then /smbar tiplog")
        elseif ( arg == "off" ) then
            SM_VARS.smTipTrace = 0
            out("tiplog off")
        else
            local tr = SM_TIP_TRACE or {}
            out("tiplog entries=" .. tostring(table.getn(tr)))
            for i = 1, table.getn(tr) do
                local e = tr[i]
                if ( e.tag == "native" ) then
                    out(i .. " " .. string.format("%.2f", e.t or 0) .. " native tex=" .. tostring(e.tex) .. " | " .. tostring(e.stack))
                else
                    out(i .. " " .. string.format("%.2f", e.t or 0) .. " hook m=" .. tostring(e.m) .. " hd=" .. tostring(e.hd) .. " dt=" .. tostring(e.dt) .. " di=" .. tostring(e.di) .. " ic=" .. tostring(e.ic) .. " btn=" .. tostring(e.btn))
                end
            end
        end
    elseif ( lower == "cd" ) then
        out("driver running=" .. tostring(SB.cdRunning) .. " any=" .. tostring(SB.cdAny) .. " hold=" .. tostring(SB.cdHoldUntil and string.format("%.1f", SB.cdHoldUntil - GetTime()) or "nil"))
        SB.RefreshCooldowns()
        local n = 0
        for pid, f in pairs(SB.frames) do
            if ( f.smbCdInfo and n < 12 ) then
                n = n + 1
                local s, d = 0, 0
                if ( f.smbCdInfo.kind == "spell" ) then
                    s, d = smbSpellCooldown(f.smbCdInfo.id, f.smbCdInfo.name)
                else
                    s, d = smbItemCooldown(f.smbCdInfo.id)
                end
                local rem = 0
                if ( s and d and d > 0 and s > 0 ) then rem = s + d - GetTime() end
                out("cd pid=" .. tostring(pid) .. " " .. tostring(f.smbCdInfo.kind) .. " id=" .. tostring(f.smbCdInfo.id)
                    .. " name=" .. tostring(f.smbCdInfo.name) .. " s=" .. string.format("%.2f", s or 0)
                    .. " d=" .. string.format("%.2f", d or 0) .. " rem=" .. string.format("%.2f", rem)
                    .. " active=" .. tostring(f.smbCdActive) .. " frac=" .. tostring(f.smbCdFrac and string.format("%.2f", f.smbCdFrac) or "nil")
                    .. " shade=" .. tostring(f.smbCdShade and f.smbCdShade:IsShown())
                    .. " txt=" .. tostring(f.smbCdText and f.smbCdText ~= false and f.smbCdText:GetText() or "nil"))
            end
        end
    elseif ( lower == "probe" ) then
        SB.CollectButtons()
        local focus = GetMouseFocus and GetMouseFocus() or nil
        local rawX, rawY = GetCursorPosition()
        local s = UIParent:GetEffectiveScale() or 1
        local ux, uy = (rawX or 0) / s, (rawY or 0) / s
        out("probe cursor ui=(" .. string.format("%.0f,%.0f", ux, uy) .. ") focus=" .. tostring(focus and focus.GetName and focus:GetName()))
        local best, bestD
        for i = 1, table.getn(SB.buttonList) do
            local b = SB.buttonList[i]
            local l, r, t, bo = SB.ButtonRect(b)
            if ( l and ux >= l - 4 and ux <= r + 4 and uy >= bo - 4 and uy <= t + 4 ) then
                local cx, cy = (l + r) * 0.5, (t + bo) * 0.5
                local d = (ux - cx) * (ux - cx) + (uy - cy) * (uy - cy)
                if ( not bestD or d < bestD ) then best, bestD = b, d end
            end
        end
        if ( best ) then
            local pid = pidOf(best)
            local map = SB.mapRef or SB.Map()
            local f = pid and SB.frames[pid]
            local nl, nr, nt, nbo = SB.ButtonRect(best)
            out("probe btn=" .. tostring(best:GetName()) .. " pid=" .. tostring(pid) .. " rect=" .. tostring(nl and string.format("%.0f,%.0f,%.0f,%.0f", nl, nr, nt, nbo))
                .. " map=" .. tostring(map[pid]) .. " slotBtn=" .. tostring(getSlotBtn(pid))
                .. " shown=" .. tostring(best:IsShown()) .. " lvl=" .. tostring(best:GetFrameLevel())
                .. " strata=" .. tostring(best:GetFrameStrata()) .. " hooked=" .. tostring(best.smbHooked))
            if ( f ) then
                local fl, fr, ft, fbo = rectOf(f)
                out("probe frame=" .. tostring(f:GetName()) .. " pid=" .. tostring(f.smbPid) .. " name=" .. tostring(f.smbName)
                    .. " shown=" .. tostring(f:IsShown()) .. " lvl=" .. tostring(f:GetFrameLevel())
                    .. " strata=" .. tostring(f:GetFrameStrata())
                    .. " mouse=" .. tostring(f.IsMouseEnabled and f:IsMouseEnabled())
                    .. " rect=" .. tostring(fl and string.format("%.0f,%.0f,%.0f,%.0f", fl, fr, ft, fbo))
                    .. " mt=" .. tostring(f.GetAttribute and f:GetAttribute("macrotext")))
            else
                out("probe frame=nil")
            end
        else
            out("probe no action bar button under cursor")
        end
    elseif ( lower == "btns" ) then
        SB.CollectButtons()
        local seen = {}
        for p = 1, table.getn(SB.BUTTON_PREFIXES) do
            local prefix = SB.BUTTON_PREFIXES[p]
            local pids = {}
            local shownN, nilN, dupN = 0, 0, 0
            for i = 1, 12 do
                local b = getglobal(prefix .. i)
                if ( b ) then
                    local id = pidOf(b)
                    if ( not id ) then
                        nilN = nilN + 1
                    else
                        if ( seen[id] ) then dupN = dupN + 1 end
                        seen[id] = (seen[id] or 0) + 1
                        pids[table.getn(pids) + 1] = tostring(id)
                    end
                    if ( b.IsShown and b:IsShown() ) then shownN = shownN + 1 end
                end
            end
            out(prefix .. " shown=" .. tostring(shownN) .. " nilpid=" .. tostring(nilN)
                .. " dup=" .. tostring(dupN) .. " pids=" .. table.concat(pids, ","))
        end
        local n = 0
        for id, c in pairs(seen) do if ( c > 1 ) then n = n + 1; out("dup pid " .. tostring(id) .. " x" .. tostring(c)) end end
        out("buttons=" .. tostring(table.getn(SB.buttonList)) .. " dupPids=" .. tostring(n))
    elseif ( lower == "refresh" ) then
        SB.Refresh()
        out("refreshed")
    elseif ( lower == "clearlegacy" ) then
        SB.MigrateLegacy()
        out("migrate done")
    elseif ( string.sub(lower, 1, 6) == "unbind" ) then
        local id = tonumber(string.match(raw, "(%d+)"))
        if ( id and SB.Unbind(id) ) then
            out("unbound " .. tostring(id))
        else
            out("no binding at " .. tostring(id))
        end
    elseif ( string.sub(lower, 1, 3) == "try" ) then
        local id = tonumber(string.match(raw, "(%d+)"))
        if ( id ) then
            dbg("try slot " .. tostring(id))
            SuperMacroBar_Click(id)
        end
    elseif ( lower == "debug on" ) then
        if ( type(SM_VARS) == "table" ) then SM_VARS.smbarDebug = 1 end
        out("debug on")
    elseif ( lower == "debug off" ) then
        out("debug off")
        if ( type(SM_VARS) == "table" ) then SM_VARS.smbarDebug = 0 end
    elseif ( lower == "clear" ) then
        local map = SB.Map()
        for pid in pairs(map) do map[pid] = nil end
        local fm = forceMapOf(playerKey(), false)
        if ( fm ) then for pid in pairs(fm) do fm[pid] = nil end end
        if ( type(SM_VARS) == "table" and type(SM_VARS.smbarSlotBtn) == "table" ) then SM_VARS.smbarSlotBtn[playerKey()] = nil end
        SB.Refresh()
        out("all bindings cleared for this character")
    elseif ( lower == "filltest" or lower == "fill" or string.sub(lower, 1, 9) == "filltest " or string.sub(lower, 1, 5) == "fill " ) then
        local n = tonumber(string.match(raw, "(%d+)")) or 96
        SB.FillTest(n)
    elseif ( lower == "unfill" ) then
        SB.UnfillTest()
    else
        out("commands: /smbar diag | /smbar where | /smbar probe | /smbar btns | /smbar refresh | /smbar clear | /smbar unbind <id> | /smbar try <id> | /smbar cd | /smbar filltest [n] | /smbar unfill")
    end
end
