local SMF_STATE = { name = nil, guid = nil, emulated = false, token = nil }
local SMF_UI = {}

local function SMMsg(key, fallback)
    local v = getglobal(key)
    if ( type(v) == "string" and v ~= "" ) then return v end
    return fallback or ""
end

local function say(text)
    if ( type(DEFAULT_CHAT_FRAME) == "table" and DEFAULT_CHAT_FRAME.AddMessage ) then
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99[SuperMacro]|r " .. tostring(text))
    end
end

local function Fmt(template, value)
    if ( type(template) == "string" and string.find(template, "%s", 1, true) ) then
        local ok, res = pcall(string.format, template, tostring(value or ""))
        if ( ok ) then return res end
    end
    return tostring(value or "")
end

local function playerKey()
    return (UnitName("player") or "") .. " of " .. (GetRealmName() or "")
end

local function savedMap(create)
    if ( type(SM_VARS) ~= "table" ) then
        if ( not create ) then return nil end
        SM_VARS = {}
    end
    if ( type(SM_VARS.focus) ~= "table" ) then
        if ( not create ) then return nil end
        SM_VARS.focus = {}
    end
    return SM_VARS.focus
end

local function saveState()
    local map = savedMap(true)
    if ( not map ) then return end
    if ( SMF_STATE.name ) then
        map[playerKey()] = { name = SMF_STATE.name, guid = SMF_STATE.guid }
    else
        map[playerKey()] = nil
    end
end

local function nativeExists()
    if ( type(UnitExists) ~= "function" ) then return false end
    local ok, ex = pcall(UnitExists, "focus")
    return (ok and ex) and true or false
end

local function nativeName()
    if ( not nativeExists() ) then return nil end
    local ok, n = pcall(UnitName, "focus")
    if ( ok and type(n) == "string" and n ~= "" ) then return n end
    return nil
end

local function unitGUID(token)
    if ( type(UnitGUID) ~= "function" ) then return nil end
    local ok, g = pcall(UnitGUID, token)
    if ( ok and type(g) == "string" and g ~= "" ) then return g end
    return nil
end

local function callFocusUnit(token)
    if ( type(token) ~= "string" or token == "" ) then return false end
    local sp = rawget(_G, "SP")
    if ( type(sp) == "table" and type(sp.FocusUnit) == "function" ) then
        local ok = pcall(sp.FocusUnit, token)
        if ( ok and nativeExists() ) then return true end
    end
    if ( type(rawget(_G, "FocusUnit")) == "function" ) then
        local ok = pcall(rawget(_G, "FocusUnit"), token)
        if ( ok and nativeExists() ) then return true end
    end
    return false
end

local function callClearFocus()
    local sp = rawget(_G, "SP")
    if ( type(sp) == "table" and type(sp.ClearFocus) == "function" ) then
        pcall(sp.ClearFocus)
    end
    if ( type(rawget(_G, "ClearFocus")) == "function" ) then
        pcall(rawget(_G, "ClearFocus"))
    end
end

local function matchUnit(token, st)
    if ( type(token) ~= "string" or token == "" ) then return false end
    local ok, ex = pcall(UnitExists, token)
    if ( not ok or not ex ) then return false end
    if ( st.guid ) then
        local g = unitGUID(token)
        if ( g and g == st.guid ) then return true end
    end
    if ( st.name ) then
        local nok, n = pcall(UnitName, token)
        if ( nok and n == st.name ) then return true end
    end
    return false
end

local function candidateTokens()
    local list = { "target", "targettarget", "targettargettarget", "mouseover", "pet", "pettarget" }
    for i = 1, 4 do
        list[#list + 1] = "party" .. i
        list[#list + 1] = "partypet" .. i
    end
    for i = 1, 40 do
        list[#list + 1] = "raid" .. i
        list[#list + 1] = "raidpet" .. i
    end
    for i = 1, 8 do
        list[#list + 1] = "boss" .. i
    end
    for i = 1, 40 do
        list[#list + 1] = "nameplate" .. i
    end
    if ( type(C_NamePlate) == "table" and type(C_NamePlate.GetNamePlates) == "function" ) then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ( ok and type(plates) == "table" ) then
            for i = 1, #plates do
                local p = plates[i]
                local tk = type(p) == "table" and (p.namePlateUnitToken or p.unit) or nil
                if ( type(tk) == "string" and tk ~= "" ) then list[#list + 1] = tk end
            end
        end
    end
    return list
end

local function resolveEmulatedToken()
    if ( not SMF_STATE.name and not SMF_STATE.guid ) then return nil end
    if ( SMF_STATE.token and matchUnit(SMF_STATE.token, SMF_STATE) ) then return SMF_STATE.token end
    local list = candidateTokens()
    for i = 1, #list do
        local tk = list[i]
        if ( matchUnit(tk, SMF_STATE) ) then
            SMF_STATE.token = tk
            return tk
        end
    end
    SMF_STATE.token = nil
    return nil
end

local function syncFromNative()
    if ( not nativeExists() ) then return false end
    local n = nativeName()
    if ( n ) then
        SMF_STATE.name = n
        SMF_STATE.guid = unitGUID("focus")
        SMF_STATE.emulated = false
        SMF_STATE.token = nil
        saveState()
    end
    return true
end

local UpdateHealth
local function UpdateUI()
    local f = SMF_UI.frame
    if ( not f ) then return end
    local token = SuperMacro_GetFocusToken()
    local nm = SuperMacro_GetFocusName()
    if ( not nm and token ) then
        local ok, n = pcall(UnitName, token)
        if ( ok and type(n) == "string" and n ~= "" ) then nm = n end
    end
    if ( not nm ) then
        f:Hide()
        return
    end
    f:Show()
    if ( SMF_UI.name ) then
        SMF_UI.name:SetText(nm)
        if ( token ) then
            SMF_UI.name:SetTextColor(1, 0.82, 0)
        else
            SMF_UI.name:SetTextColor(0.62, 0.62, 0.62)
        end
    end
    if ( token ) then
        UpdateHealth(token)
    elseif ( SMF_UI.bar ) then
        SMF_UI.bar:SetMinMaxValues(0, 1)
        SMF_UI.bar:SetValue(0)
    end
end

UpdateHealth = function(token)
    if ( not SMF_UI.bar ) then return end
    token = token or SuperMacro_GetFocusToken()
    if ( not token ) then return end
    local ok1, hp = pcall(UnitHealth, token)
    local ok2, mx = pcall(UnitHealthMax, token)
    if ( not ok1 or not ok2 or type(hp) ~= "number" or type(mx) ~= "number" or mx <= 0 ) then return end
    SMF_UI.bar:SetMinMaxValues(0, mx)
    SMF_UI.bar:SetValue(hp)
    local dead = false
    if ( type(UnitIsDead) == "function" ) then
        local dok, d = pcall(UnitIsDead, token)
        dead = (dok and d) and true or false
    end
    if ( dead ) then
        SMF_UI.bar:SetStatusBarColor(0.45, 0.45, 0.45)
    else
        SMF_UI.bar:SetStatusBarColor(0.15, 0.7, 0.3)
    end
end

local function savePosition(f)
    if ( type(SM_VARS) ~= "table" or not f or not f.GetPoint ) then return end
    local point, _, relPoint, x, y = f:GetPoint(1)
    if ( type(point) == "string" and type(x) == "number" and type(y) == "number" ) then
        SM_VARS.focusUI = { point = point, relPoint = relPoint or point, x = x, y = y }
    end
end

local function restorePosition(f)
    local pos = (type(SM_VARS) == "table") and SM_VARS.focusUI
    if ( type(pos) == "table" and type(pos.x) == "number" and type(pos.y) == "number" ) then
        f:ClearAllPoints()
        f:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or pos.point or "CENTER", pos.x, pos.y)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 260, 180)
    end
end

local function createUI()
    if ( SMF_UI.frame ) then return SMF_UI.frame end
    local f = CreateFrame("Button", "SuperMacroFocusFrame", UIParent)
    if ( not f ) then return nil end
    f:SetWidth(170)
    f:SetHeight(40)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:SetFrameStrata("MEDIUM")
    restorePosition(f)

    local border = f:CreateTexture(nil, "BORDER")
    border:SetAllPoints(f)
    border:SetTexture(1, 1, 1, 0.28)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    bg:SetTexture(0, 0, 0, 0.62)

    local bar = CreateFrame("StatusBar", "SuperMacroFocusHealthBar", f)
    bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 3, 3)
    bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
    bar:SetHeight(13)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(1)
    bar:SetStatusBarColor(0.15, 0.7, 0.3)
    SMF_UI.bar = bar

    local name = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    name:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -4)
    name:SetPoint("TOPRIGHT", f, "TOPRIGHT", -5, -4)
    name:SetJustifyH("LEFT")
    name:SetTextColor(1, 0.82, 0)
    name:SetShadowOffset(1, -1)
    SMF_UI.name = name

    f:SetScript("OnMouseDown", function(self, button)
        if ( button == "LeftButton" and type(IsShiftKeyDown) == "function" and IsShiftKeyDown() ) then
            self:StartMoving()
            self.smfDragging = true
        end
    end)
    f:SetScript("OnMouseUp", function(self, button)
        if ( self.smfDragging ) then
            self:StopMovingOrSizing()
            self.smfDragging = nil
            self.smfSkipClick = true
            savePosition(self)
        end
    end)
    f:SetScript("OnClick", function(self, button)
        if ( self.smfSkipClick ) then
            self.smfSkipClick = nil
            return
        end
        if ( button == "RightButton" ) then
            SuperMacro_ClearFocus()
        else
            SuperMacro_TargetFocus()
        end
    end)
    f:SetScript("OnEnter", function(self)
        if ( type(GameTooltip) == "table" and GameTooltip.AddLine ) then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(SMMsg("SM_FOCUS_TOOLTIP", "Focus"), 1, 0.82, 0)
            GameTooltip:AddLine(SMMsg("SM_FOCUS_HINT_1", "Left-click: target focus"), 1, 1, 1)
            GameTooltip:AddLine(SMMsg("SM_FOCUS_HINT_2", "Right-click: clear focus"), 1, 1, 1)
            GameTooltip:AddLine(SMMsg("SM_FOCUS_HINT_3", "Shift+drag: move frame"), 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    f:SetScript("OnLeave", function()
        if ( type(GameTooltip) == "table" and GameTooltip.Hide ) then GameTooltip:Hide() end
    end)

    f:Hide()
    SMF_UI.frame = f
    return f
end

function SuperMacro_GetFocusToken()
    if ( nativeExists() ) then return "focus" end
    if ( SMF_STATE.name or SMF_STATE.guid ) then return resolveEmulatedToken() end
    return nil
end

function SuperMacro_GetFocusName()
    local n = nativeName()
    if ( n ) then return n end
    if ( SMF_STATE.name ) then return SMF_STATE.name end
    return nil
end

function SuperMacro_SetFocus(unit)
    unit = unit or "target"
    if ( type(unit) ~= "string" or unit == "" ) then return false end
    local ok, ex = pcall(UnitExists, unit)
    if ( not ok or not ex ) then return false end
    local nok, n = pcall(UnitName, unit)
    if ( not nok or type(n) ~= "string" or n == "" ) then return false end
    local g = unitGUID(unit)

    SMF_STATE.name = n
    SMF_STATE.guid = g
    SMF_STATE.token = unit
    if ( callFocusUnit(unit) ) then
        SMF_STATE.emulated = false
        SMF_STATE.token = nil
        local fn = nativeName()
        if ( fn ) then SMF_STATE.name = fn end
        local fg = unitGUID("focus")
        if ( fg ) then SMF_STATE.guid = fg end
    else
        SMF_STATE.emulated = true
    end
    saveState()
    createUI()
    UpdateUI()
    return true
end

function SuperMacro_ClearFocus()
    callClearFocus()
    SMF_STATE.name = nil
    SMF_STATE.guid = nil
    SMF_STATE.emulated = false
    SMF_STATE.token = nil
    saveState()
    UpdateUI()
end

function SuperMacro_TargetFocus()
    local token = SuperMacro_GetFocusToken()
    if ( not token ) then return false end
    local sp = rawget(_G, "SP")
    if ( type(sp) == "table" and type(sp.TargetUnit) == "function" ) then
        local ok = pcall(sp.TargetUnit, token)
        if ( ok ) then return true end
    end
    if ( type(rawget(_G, "TargetUnit")) == "function" ) then
        local ok = pcall(rawget(_G, "TargetUnit"), token)
        return ok and true or false
    end
    return false
end

function SuperMacro_RefreshFocusUI()
    createUI()
    UpdateUI()
end

local function restoreFocus()
    if ( syncFromNative() ) then
        UpdateUI()
        return
    end
    local map = savedMap(false)
    local saved = map and map[playerKey()]
    if ( type(saved) == "table" and type(saved.name) == "string" and saved.name ~= "" ) then
        SMF_STATE.name = saved.name
        SMF_STATE.guid = saved.guid
        SMF_STATE.emulated = true
        SMF_STATE.token = nil
        local tk = resolveEmulatedToken()
        if ( tk and callFocusUnit(tk) ) then
            SMF_STATE.emulated = false
            SMF_STATE.token = nil
            local fg = unitGUID("focus")
            if ( fg ) then SMF_STATE.guid = fg end
            saveState()
        end
    else
        SMF_STATE.name = nil
        SMF_STATE.guid = nil
        SMF_STATE.emulated = false
        SMF_STATE.token = nil
    end
    createUI()
    UpdateUI()
end

local function initFocus()
    createUI()
    restoreFocus()
end

local function doSetFrom(unit, label)
    if ( SuperMacro_SetFocus(unit) ) then
        say(Fmt(SMMsg("SM_FOCUS_SET", "Focus set: %s"), SuperMacro_GetFocusName() or label or unit))
    else
        say(SMMsg("SM_FOCUS_NO_TARGET", "No target to set as focus"))
    end
end

SLASH_SUPERMACROFOCUS1 = "/focus"
SLASH_SUPERMACROFOCUS2 = "/smfocus"
SlashCmdList["SUPERMACROFOCUS"] = function(msg)
    if ( not SMF_UI.frame ) then initFocus() end
    local arg = string.lower(string.gsub(msg or "", "^%s*(.-)%s*$", "%1"))
    if ( arg == "" or arg == "target" ) then
        doSetFrom("target")
    elseif ( arg == "mouseover" or arg == "mouse" ) then
        doSetFrom("mouseover")
    elseif ( arg == "clear" or arg == "off" or arg == "none" ) then
        SuperMacro_ClearFocus()
        say(SMMsg("SM_FOCUS_CLEARED", "Focus cleared"))
    elseif ( arg == "go" or arg == "targetfocus" ) then
        if ( not SuperMacro_TargetFocus() ) then
            say(SMMsg("SM_FOCUS_NO_FOCUS", "No focus set (use /focus)"))
        end
    else
        say(SMMsg("SM_FOCUS_USAGE", "Usage: /focus [mouseover] | /clearfocus | /targetfocus"))
    end
end

SLASH_CLEARFOCUS1 = "/clearfocus"
SlashCmdList["CLEARFOCUS"] = function()
    if ( not SMF_UI.frame ) then initFocus() end
    SuperMacro_ClearFocus()
    say(SMMsg("SM_FOCUS_CLEARED", "Focus cleared"))
end

SLASH_TARGETFOCUS1 = "/targetfocus"
SlashCmdList["TARGETFOCUS"] = function()
    if ( not SMF_UI.frame ) then initFocus() end
    if ( not SuperMacro_TargetFocus() ) then
        say(SMMsg("SM_FOCUS_NO_FOCUS", "No focus set (use /focus)"))
    end
end

local SMF_ev = CreateFrame("Frame")
local function smfReg(evName)
    if ( type(SMF_ev.RegisterEvent) == "function" ) then
        pcall(SMF_ev.RegisterEvent, SMF_ev, evName)
    end
end
local SMF_EVENTS = {
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_FOCUS_CHANGED",
    "UNIT_HEALTH", "UNIT_NAME_UPDATE", "PLAYER_TARGET_CHANGED",
    "UPDATE_MOUSEOVER_UNIT", "GROUP_ROSTER_UPDATE",
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
}
for i = 1, #SMF_EVENTS do smfReg(SMF_EVENTS[i]) end

SMF_ev:SetScript("OnEvent", function(self, event, arg1)
    if ( event == "PLAYER_LOGIN" ) then
        initFocus()
    elseif ( event == "PLAYER_ENTERING_WORLD" ) then
        createUI()
        restoreFocus()
    elseif ( event == "PLAYER_FOCUS_CHANGED" ) then
        if ( nativeExists() ) then
            syncFromNative()
        elseif ( SMF_STATE.name and not SMF_STATE.emulated ) then
            SMF_STATE.name = nil
            SMF_STATE.guid = nil
            SMF_STATE.token = nil
            saveState()
        end
        UpdateUI()
    elseif ( event == "UNIT_HEALTH" ) then
        if ( arg1 == "focus" or (SMF_STATE.token and arg1 == SMF_STATE.token) ) then
            UpdateHealth(arg1)
        end
    elseif ( event == "UNIT_NAME_UPDATE" ) then
        if ( arg1 == "focus" or (SMF_STATE.token and arg1 == SMF_STATE.token) ) then
            createUI()
            UpdateUI()
        end
    else
        if ( SMF_UI.frame ) then
            if ( SMF_STATE.emulated or not SMF_STATE.name ) then
                UpdateUI()
            end
        end
    end
end)
