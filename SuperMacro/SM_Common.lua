if ( not TEXT ) then
    TEXT = function(t) return t end
end

local SM_MACRO_ICON_CACHE;

function SM_GetMacroIconList()
    if ( SM_MACRO_ICON_CACHE ) then return SM_MACRO_ICON_CACHE end
    local raw;
    if ( GetMacroIcons ) then
        raw = GetMacroIcons();
    end
    if ( type(raw) == "table" ) then
        local clean = {};
        for _, v in ipairs(raw) do
            local t = type(v);
            if ( t == "string" or t == "number" ) then
                clean[#clean + 1] = v;
            end
        end
        if ( #clean > 0 ) then
            SM_MACRO_ICON_CACHE = clean;
            return clean;
        end
    end
    if ( GetNumMacroIcons and GetMacroIconInfo ) then
        local t = {};
        for i = 1, GetNumMacroIcons() do
            local v = GetMacroIconInfo(i);
            if ( v ) then t[#t + 1] = v; end
        end
        SM_MACRO_ICON_CACHE = t;
        return t;
    end
    return {};
end
function SM_GetMacroIconInfo(index)
    if ( GetMacroIconInfo ) then return GetMacroIconInfo(index) end
    local list = SM_GetMacroIconList();
    return list[index];
end

local SM_ICON_PATH_CACHE = {}
function SM_ResolveMacroIcon(value)
    if ( not value ) then return nil end
    local t = type(value)
    if ( t == "number" ) then
        if ( value > 0 ) then return value end
        return nil
    end
    if ( t ~= "string" ) then return nil end
    if ( value == "" ) then return nil end

    local num = tonumber(value)
    if ( num ) then
        if ( num > 0 ) then return num end
        return nil
    end

    if ( string.find(value, "\\", 1, true) ) then
        return value
    end

    local cached = SM_ICON_PATH_CACHE[value]
    if ( cached ~= nil ) then return cached end

    local path = "Interface\\Icons\\"..value
    if ( GetFileIDFromPath ) then
        local ok, id = pcall(GetFileIDFromPath, path)
        if ( ok and id and type(id) == "number" and id > 0 ) then
            SM_ICON_PATH_CACHE[value] = id
            return id
        end
    end
    SM_ICON_PATH_CACHE[value] = path
    return path
end

local SM_REGULAR_INDEX_CACHE, SM_REGULAR_INDEX_STAMP = nil, nil
function SM_GetRegularMacroIndexLists()
    local numAccount, numCharacter = GetNumMacros()
    numAccount, numCharacter = numAccount or 0, numCharacter or 0
    local stamp = numAccount..":"..numCharacter
    if ( SM_REGULAR_INDEX_CACHE and SM_REGULAR_INDEX_STAMP == stamp ) then
        return SM_REGULAR_INDEX_CACHE.account, SM_REGULAR_INDEX_CACHE.character
    end
    local all = {}
    -- 本客户端 GetMacroInfo(index) 仅支持 1..36（18 通用 + 18 角色），越界可能抛错
    for i = 1, 36 do
        local ok, name = pcall(GetMacroInfo, i)
        if ( ok and name and name ~= "" ) then all[#all+1] = i end
    end
    local account, character = {}, {}
    for k, idx in ipairs(all) do
        if ( k <= numAccount ) then
            account[#account+1] = idx
        else
            character[#character+1] = idx
        end
    end
    SM_REGULAR_INDEX_CACHE = { account = account, character = character }
    SM_REGULAR_INDEX_STAMP = stamp
    return account, character
end

function SM_RealMacroIndex(slot)
    local account, character = SM_GetRegularMacroIndexLists()
    if ( slot <= MAX_MACROS ) then return account[slot] end
    return character[slot - MAX_MACROS]
end

function SM_InvalidateRegularMacroIndexCache()
    SM_REGULAR_INDEX_CACHE, SM_REGULAR_INDEX_STAMP = nil, nil
end

function SM_PlaySound(name)
    if ( type(name)~="string" ) then
        if ( PlaySound ) then pcall(PlaySound, name) end
        return
    end

end

local addonDir
local function GetAddonDir()
    if ( addonDir ) then
        return addonDir
    end
    local name = "SuperMacro"
    for i=1, GetNumAddOns() do
        local addonName = GetAddOnInfo(i)
        if addonName == "SuperMacro" then
            name = addonName
            break
        elseif name == "SuperMacro" and string.find(addonName, "SuperMacro") then
            name = addonName
        end
    end
    addonDir = "Interface\\AddOns\\"..name
    return addonDir
end

local function AddCustomHandlerForEditBox(editBox)
    if ( not editBox ) then
        return
    end

    editBox:SetScript("OnTabPressed", function(self)
        (self or this):Insert("  ")
    end)

    local scrollFrame = editBox:GetParent()
    if ( not scrollFrame ) then
        return
    end

    if ( not editBox.textLineNumber ) then
        editBox.textLineNumber = scrollFrame:CreateFontString(nil, "LOW", "GameFontHighlightSmall")
        editBox.textLineNumber:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", -50, -16)
        editBox.textLineNumber:SetJustifyH("LEFT")
    end

    editBox:SetScript("OnCursorChanged", function(self, cursorX, y, width, lineHeight)
        if ( SuperMacroFrame_IsDragging and SuperMacroFrame_IsDragging() ) then
            return
        end
        if not lineHeight or lineHeight <= 0 then
            return
        end
        local lineNumber = math.abs(math.floor(y / lineHeight + 0.5)) + 1
        (self or this).textLineNumber:SetText(string.format("Line: %4d", lineNumber))
    end)
end

local function AddFocusHandlerForEditBox(editBox, focusButton)
    if ( not editBox ) then
        return
    end

    editBox:EnableMouse(true)
    editBox:SetScript("OnMouseDown", function(self)
        (self or this):SetFocus()
    end)

    local scrollFrame = editBox:GetParent()
    if ( scrollFrame ) then
        scrollFrame:EnableMouse(true)
        scrollFrame:SetScript("OnMouseDown", function()
            editBox:SetFocus()
        end)
    end

    if ( focusButton ) then
        focusButton:EnableMouse(false)
    end
end

function SuperMacroInitFrames()
    SuperMacroUpdateConfig()
    AddCustomHandlerForEditBox(SuperMacroFrameText)
    AddFocusHandlerForEditBox(SuperMacroFrameText, SuperMacroFrameTextButton)
    if ( SuperMacroFrameExtendText ) then
        AddCustomHandlerForEditBox(SuperMacroFrameExtendText)
        AddFocusHandlerForEditBox(SuperMacroFrameExtendText, SuperMacroFrameExtendTextButton)
    end
    AddCustomHandlerForEditBox(SuperMacroFrameSuperText)
    AddFocusHandlerForEditBox(SuperMacroFrameSuperText)
end

function SuperMacroHandleEditBox(editBox)
    if ( not editBox or not editBox.GetParent or not editBox:GetParent() ) then
        return
    end
    local scrollBar = getglobal(editBox:GetParent():GetName().."ScrollBar")
    if ( not scrollBar ) then
        return
    end
    editBox:GetParent():UpdateScrollChildRect();

    local _, max = scrollBar:GetMinMaxValues();
    scrollBar.prevMaxValue = scrollBar.prevMaxValue or max

    if math.abs(scrollBar.prevMaxValue - scrollBar:GetValue()) <= 1 then
        scrollBar:SetValue(max);
    end
    if max ~= scrollBar.prevMaxValue then
        scrollBar.prevMaxValue = max
    end
end

local function SM_DefaultFontPath()
    local locale = ( GetLocale and GetLocale() ) or ""
    if ( locale == "zhCN" or locale == "zhTW" or locale == "koKR" ) then
        if ( STANDARD_TEXT_FONT and STANDARD_TEXT_FONT ~= "" ) then return STANDARD_TEXT_FONT end
    end
    return "Fonts\\FRIZQT__.TTF"
end

function SuperMacroUpdateConfig()

    if ( SuperMacroFrame_IsDragging and SuperMacroFrame_IsDragging() ) then
        SuperMacroFrame.updateConfigAfterDrag = 1;
        return;
    end

    local windowSizeXMin = 1090
    local windowSizeYMin = 512
    local windowSizeXMax = math.floor(UIParent:GetRight())
    local windowSizeYMax = math.floor(UIParent:GetTop())

    SM_VARS.windowWidth = tonumber(SM_VARS.windowWidth) or windowSizeXMin
    SM_VARS.windowHeight = tonumber(SM_VARS.windowHeight) or windowSizeYMin
    SM_VARS.editBoxFontSize = tonumber(SM_VARS.editBoxFontSize) or 10
    if ( SM_VARS.editBoxFontSize < 6 or SM_VARS.editBoxFontSize > 32 ) then
        SM_VARS.editBoxFontSize = 10
    end

    SM_VARS.windowWidth = math.max(SM_VARS.windowWidth, windowSizeXMin)
    SM_VARS.windowWidth = math.min(SM_VARS.windowWidth, windowSizeXMax)

    SM_VARS.windowHeight = math.max(SM_VARS.windowHeight, windowSizeYMin)
    SM_VARS.windowHeight = math.min(SM_VARS.windowHeight, windowSizeYMax)

    local editBoxFont = SM_DefaultFontPath()
    if SM_VARS.monoFont == 1 then
        editBoxFont = GetAddonDir().."\\fonts\\UbuntuMono-R.ttf"
    end
    local textFontSize = SM_VARS.editBoxFontSize or 10
    local function SM_SetFontSize(editbox, path, size)
        if ( not editbox or not editbox.SetFont ) then return end
        local ok = pcall(editbox.SetFont, editbox, path, size)
        local applied = ok
        if ( applied and editbox.GetFont ) then
            local okg, fp = pcall(editbox.GetFont, editbox)
            if ( okg and type(fp) == "string" and fp ~= path ) then applied = false end
        end
        if ( not applied ) then
            pcall(editbox.SetFont, editbox, "Fonts\\FRIZQT__.TTF", size)
        end
    end

    local sizeX = SM_VARS.windowWidth
    local sizeY = SM_VARS.windowHeight

    local scrollFrameSizeX = math.min((sizeX - 145) / 2 + 15, 1000)
    local scrollFrameSizeY = sizeY - 413

    local extendScrollFrameSizeX = sizeX - scrollFrameSizeX - 142

    local extendFrameHeight = scrollFrameSizeY
    local extendBgHeight = scrollFrameSizeY
    local extendTextHeight = scrollFrameSizeY - 2

    local superEditScrollFrameSizeX = scrollFrameSizeX
    local superEditScrollFrameSizeY = scrollFrameSizeY

    SuperMacroFrame:SetWidth(sizeX)
    SuperMacroFrame:SetHeight(sizeY)

    SuperMacroFrameMainBackground:SetWidth(sizeX - windowSizeXMin + 1046)
    SuperMacroFrameMainBackground:SetHeight(sizeY - windowSizeYMin + 469)

    SuperMacroFrameScrollFrame:SetWidth(scrollFrameSizeX)
    SuperMacroFrameScrollFrame:SetHeight(scrollFrameSizeY)
    SuperMacroFrameTextBackground:SetWidth(scrollFrameSizeX + 44)

    SuperMacroFrameTextBackground:SetHeight(scrollFrameSizeY)
    SuperMacroFrameText:SetWidth(scrollFrameSizeX - 2)
    SuperMacroFrameText:SetHeight(scrollFrameSizeY)
    SM_SetFontSize(SuperMacroFrameText, editBoxFont, textFontSize)

    if ( SuperMacroFrameExtendScrollFrame ) then
        SuperMacroFrameExtendScrollFrame:SetWidth(extendScrollFrameSizeX)
        SuperMacroFrameExtendScrollFrame:SetHeight(extendFrameHeight)
    end
    if ( SuperMacroFrameExtendTextBackground ) then
        SuperMacroFrameExtendTextBackground:SetWidth(extendScrollFrameSizeX + 44)
        SuperMacroFrameExtendTextBackground:SetHeight(extendBgHeight)
    end
    if ( SuperMacroFrameExtendText ) then
        SuperMacroFrameExtendText:SetWidth(extendScrollFrameSizeX - 4)
        SuperMacroFrameExtendText:SetHeight(extendTextHeight)
        SM_SetFontSize(SuperMacroFrameExtendText, editBoxFont, textFontSize)
    end

    SuperMacroFrameSuperEditScrollFrame:SetWidth(superEditScrollFrameSizeX)
    SuperMacroFrameSuperEditScrollFrame:SetHeight(superEditScrollFrameSizeY)
    SuperMacroFrameSuperTextBackground:SetWidth(superEditScrollFrameSizeX + 44)
    SuperMacroFrameSuperTextBackground:SetHeight(superEditScrollFrameSizeY)
    SuperMacroFrameSuperText:SetWidth(superEditScrollFrameSizeX - 1)
    SuperMacroFrameSuperText:SetHeight(superEditScrollFrameSizeY)
    SM_SetFontSize(SuperMacroFrameSuperText, editBoxFont, textFontSize)

    if ( SuperMacroFrameExtendScrollFrame ) then
        if SM_VARS.tabShown == "regular" then
            SuperMacroFrameExtendScrollFrame:ClearAllPoints()
            SuperMacroFrameExtendScrollFrame:SetPoint("BOTTOMLEFT", "SuperMacroFrameScrollFrame", "BOTTOMRIGHT", 46, 0)
        elseif SM_VARS.tabShown == "super" then
            SuperMacroFrameExtendScrollFrame:ClearAllPoints()

            SuperMacroFrameExtendScrollFrame:SetPoint("BOTTOMLEFT", "SuperMacroFrameSuperEditScrollFrame", "BOTTOMRIGHT", 46, 0)
        end
    end
end
