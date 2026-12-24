local currentPageId

local function EnsureExtendTable()
    if ( type(SM_EXTEND) ~= "table" ) then
        SM_EXTEND = {}
    end
end

local function SetCurrentPage(pageId)
    EnsureExtendTable()
    currentPageId = pageId
    if ( not SuperMacroFrameExtendText ) then
        return
    end
    local extendText = ""
    if currentPageId and SM_EXTEND[currentPageId] then
        extendText = SM_EXTEND[currentPageId]
    end
    SuperMacroFrameExtendText:SetText(extendText)
    if ( SuperMacroFrameExtendCharLimitText ) then
        SuperMacroFrameExtendCharLimitText:SetText(format(TEXT(SUPERMACROFRAME_EXTEND_CHAR_LIMIT), SM_utf8len(extendText)))
    end
end

local function SaveCurrentPage()
    EnsureExtendTable()
    if ( not currentPageId or not SuperMacroFrameExtendText ) then
        return
    end

    local text=SuperMacroFrameExtendText:GetText()
    if text and text~="" then
        SM_EXTEND[currentPageId]=text
    else

        SM_EXTEND[currentPageId]=nil
    end

    SuperMacroFrameExtendText:ClearFocus()
end

local SM_EXTEND_BAD = {}
local function RunExtendScript(name, code)
    if ( type(code) ~= "string" or code == "" ) then return end
    if ( not loadstring ) then
        if ( RunScript ) then pcall(RunScript, code) end
        return
    end
    local fn, err = loadstring(code)
    if ( fn ) then
        local ok, runErr = pcall(fn)
        if ( not ok ) then
            if ( SM_EXTEND_BAD[code] ) then return end
            SM_EXTEND_BAD[code] = true
            if ( DEFAULT_CHAT_FRAME ) then
                DEFAULT_CHAT_FRAME:AddMessage("|cffff5555SuperMacro: 扩展脚本 [" .. tostring(name) .. "] 运行出错，已跳过: " .. tostring(runErr))
            end
        end
        return
    end
    if ( SM_EXTEND_BAD[code] ) then return end
    SM_EXTEND_BAD[code] = true
    if ( DEFAULT_CHAT_FRAME ) then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff5555SuperMacro: 扩展脚本 [" .. tostring(name) .. "] 不是有效的 Lua 代码，已跳过: " .. tostring(err or "语法错误"))
    end
end

local function RunAllScripts()
    EnsureExtendTable()
    for m,e in pairs(SM_EXTEND) do
        RunExtendScript(m, e)
    end
end

function SuperMacroInitExtend()
    RunAllScripts()
end

function SuperMacroRunAllExtend()
    SaveCurrentPage()
    RunAllScripts()
end

function SuperMacroSelectExtend(pageId)

    if ( pageId == currentPageId ) then
        return
    end
    SaveCurrentPage()
    SetCurrentPage(pageId)
end

function SuperMacroCopyExtend(fromId, toId)
    EnsureExtendTable()
    assert(fromId ~= toId)
    SaveCurrentPage()

    local text = SM_EXTEND[fromId]
    SM_EXTEND[toId] = text
end

function SuperMacroDeleteExtend(pageId)
    EnsureExtendTable()
    SaveCurrentPage()
    SM_EXTEND[pageId]=nil

    if pageId == currentPageId then
        SetCurrentPage(pageId)
    end
end

function SuperMacroSaveExtendButton_OnClick()
    SuperMacroRunAllExtend()
end

function SuperMacroDeleteExtendButton_OnClick()
    if currentPageId then
        SuperMacroDeleteExtend(currentPageId)
    end
    SuperMacroRunAllExtend()
end

function SuperMacroFrameExtendText_OnTextChanged()
    if ( SuperMacroFrameExtendCharLimitText ) then
        SuperMacroFrameExtendCharLimitText:SetText(format(TEXT(SUPERMACROFRAME_EXTEND_CHAR_LIMIT), SM_utf8len(SuperMacroFrameExtendText:GetText())))
    end
    SuperMacroHandleEditBox(SuperMacroFrameExtendText)
end

function SuperMacroUpdateExtendSelection()
    local pageId
    if ( SM_VARS.tabShown == "super" and SuperMacroFrame.selectedSuper ) then
        pageId = GetOrderedSuperMacroInfo(SuperMacroFrame.selectedSuper)
    elseif ( SuperMacroFrame.selectedMacro ) then
        pageId = GetMacroInfo(SuperMacroFrame.selectedMacro, "name")
    end
    SuperMacroSelectExtend(pageId)
end

function SuperMacroApplyExtendVisibility()
    local show = ( SM_VARS.showExtend ~= 0 );
    local scrollFrame = SuperMacroFrameExtendScrollFrame;
    local background = SuperMacroFrameExtendTextBackground;
    local focusButton = SuperMacroFrameExtendTextButton;
    if ( show ) then
        if ( scrollFrame ) then scrollFrame:Show(); end
        if ( background ) then background:Show(); end
        if ( focusButton ) then focusButton:Show(); end
        if ( SuperMacroToggleExtendButton and HIDE_EXTEND ) then
            SuperMacroToggleExtendButton:SetText(HIDE_EXTEND);
        end
    else
        if ( SuperMacroFrameExtendText ) then SuperMacroFrameExtendText:ClearFocus(); end
        if ( scrollFrame ) then scrollFrame:Hide(); end
        if ( background ) then background:Hide(); end
        if ( focusButton ) then focusButton:Hide(); end
        if ( SuperMacroToggleExtendButton and SHOW_EXTEND ) then
            SuperMacroToggleExtendButton:SetText(SHOW_EXTEND);
        end
    end
end

function SuperMacroToggleExtend()
    SM_VARS.showExtend = ( SM_VARS.showExtend == 0 ) and 1 or 0;
    SuperMacroApplyExtendVisibility();
end

function SuperMacroSetDefaultTooltipColor(frame)

    if ( not frame ) then return end
    if ( frame.SetBackdropBorderColor ) then
        frame:SetBackdropBorderColor(TOOLTIP_DEFAULT_COLOR.r, TOOLTIP_DEFAULT_COLOR.g, TOOLTIP_DEFAULT_COLOR.b);
    end
    if ( frame.SetBackdropColor ) then
        frame:SetBackdropColor(TOOLTIP_DEFAULT_BACKGROUND_COLOR.r, TOOLTIP_DEFAULT_BACKGROUND_COLOR.g, TOOLTIP_DEFAULT_BACKGROUND_COLOR.b);
    end
end
