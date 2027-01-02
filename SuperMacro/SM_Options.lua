SuperMacroOptionsFrameCheckButtons = { };
SuperMacroOptionsFrameCheckButtons["SM_HIDE_ACTION"] = { index = 1, var = "hideAction"};
SuperMacroOptionsFrameCheckButtons["SM_MACRO_TIP_1"] = { index = 2, var = "macroTip1"};
SuperMacroOptionsFrameCheckButtons["SM_MINIMAP"] = { index = 4, var = "minimap"};
SuperMacroOptionsFrameCheckButtons["SM_REPLACE_ICON"] = { index = 5, var = "replaceIcon"};
SuperMacroOptionsFrameCheckButtons["SM_CHECK_COOLDOWN"] = { index = 6, var = "checkCooldown"};
SuperMacroOptionsFrameCheckButtons["SM_SHOW_MENU"] = { index = 7, var = "showMenu"};
SuperMacroOptionsFrameCheckButtons["SM_SMBAR_DEBUG"] = { index = 8, var = "smbarDebug"};

SuperMacroOptionsFrameColorSwatches = { };
SuperMacroOptionsFrameColorSwatches["SM_PRINT_COLOR"] = { index = 1, var = "printColor", exampleText=SM_PRINT_COLOR_EXAMPLE_TEXT};

SuperMacroOptionsFrameEditBoxes = { };
SuperMacroOptionsFrameEditBoxes["SM_WINDOW_WIDTH"] = { index = 1, var = "windowWidth"};
SuperMacroOptionsFrameEditBoxes["SM_WINDOW_HEIGHT"] = { index = 2, var = "windowHeight"};
SuperMacroOptionsFrameEditBoxes["SM_EDITBOX_FONT_SIZE"] = { index = 3, var = "editBoxFontSize"};
SuperMacroOptionsFrameEditBoxes["SM_SPELL_QUEUE_WINDOW"] = { index = 4, var = "spellQueueWindow"};

local function SMOptionsSetWhiteText(fs)
    if ( not fs ) then return end
    if ( fs.SetTextColor ) then fs:SetTextColor(1, 1, 1) end
    if ( fs.SetShadowOffset ) then fs:SetShadowOffset(0, 0) end
end

local function SMOptionsHideSliderText(slider)
    if ( not slider ) then return end
    local name = slider:GetName()
    local raw = getglobal(name.."Text")
    local low = getglobal(name.."Low")
    local high = getglobal(name.."High")
    if ( raw ) then raw:Hide() end
    if ( low ) then low:Hide() end
    if ( high ) then high:Hide() end
    local label = getglobal(name.."Label")
    if ( not label ) then
        label = slider:CreateFontString(name.."Label", "ARTWORK", "GameFontNormal")
        label:SetPoint("LEFT", slider, "LEFT", 0, 14)
    end

    local key = "SM_WINDOW_HEIGHT"
    if ( name == "SuperMacroOptionsFrameEditBox1" ) then
        key = "SM_WINDOW_WIDTH"
    elseif ( name == "SuperMacroOptionsFrameEditBox3" ) then
        key = "SM_EDITBOX_FONT_SIZE"
    elseif ( name == "SuperMacroOptionsFrameEditBox4" ) then
        key = "SM_SPELL_QUEUE_WINDOW"
    end
    if ( getglobal(key) ) then label:SetText(TEXT(getglobal(key))) end
    SMOptionsSetWhiteText(label)
end

SMOptionsQueueWindowMax = 400

function SuperMacroOptions_RefreshQueueText(slider)
    if ( not slider or not slider.GetName ) then return end
    local name = slider:GetName()
    if ( not name ) then return end
    local val = getglobal(name.."Value")
    if ( not val ) then
        val = slider:CreateFontString(name.."Value", "OVERLAY")
        if ( val ) then
            local path = ( STANDARD_TEXT_FONT and STANDARD_TEXT_FONT ~= "" ) and STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
            if ( not pcall(val.SetFont, val, path, 11) ) then pcall(val.SetFont, val, "Fonts\\FRIZQT__.TTF", 11) end
            if ( val.SetShadowOffset ) then val:SetShadowOffset(0, 0) end
            val:SetPoint("LEFT", slider, "RIGHT", 8, 0)
            val:SetTextColor(1, 1, 1)
        end
    end
    if ( val ) then
        local v = math.floor((slider:GetValue() or 0) + 0.5)
        val:SetText(tostring(v).." ms")
    end
end

function SuperMacroOptionsFrame_OnShow()
    local optionsFrame = SuperMacroOptionsFrame

    if ( not optionsFrame.savedLeft or not optionsFrame.savedTop ) then
        optionsFrame:ClearAllPoints()
        if ( SuperMacroFrame and SuperMacroFrame:IsVisible() ) then
            optionsFrame:SetPoint("CENTER", SuperMacroFrame, "CENTER", 0, 0)
        else
            optionsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
        optionsFrame.savedLeft = optionsFrame:GetLeft()
        optionsFrame.savedTop = optionsFrame:GetTop()
    end
    optionsFrame:ClearAllPoints()
    optionsFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", optionsFrame.savedLeft, optionsFrame.savedTop)

    SuperMacroFrameText:ClearFocus();
    SuperMacroFrameSuperText:ClearFocus();

    SM_PlaySound("igMainMenuOption")

    SuperMacroEditButton:Disable();
    SuperMacroDeleteButton:Disable();
    SuperMacroNewAccountButton:Disable();
    SuperMacroNewCharacterButton:Disable();

    for k, v in pairs(SuperMacroOptionsFrameCheckButtons) do
        local button = getglobal("SuperMacroOptionsFrameCheckButton"..v.index);
        local string = getglobal("SuperMacroOptionsFrameCheckButton"..v.index.."Text");
        local checked;
        checked = SM_VARS[v.var];

        button:SetChecked(checked and checked ~= 0);
        string:SetText(TEXT(getglobal(k)));
        SMOptionsSetWhiteText(string);
        if ( string and string.ClearAllPoints and string.SetPoint ) then
            string:ClearAllPoints();
            string:SetPoint("LEFT", button, "RIGHT", 5, 0);
        end
    end
    SMOptionsSetWhiteText(getglobal("SuperMacroOptionsTitleText"));

    for k, v in pairs(SuperMacroOptionsFrameColorSwatches) do
        local button = getglobal("SuperMacroOptionsFrameColorSwatch"..v.index);
        button.var = v.var;
        local string = getglobal("SuperMacroOptionsFrameColorSwatch"..v.index.."Text");
        string:SetText(TEXT(getglobal(k)));
        SMOptionsSetWhiteText(string);
        button.r = SM_VARS[v.var].r;
        button.g = SM_VARS[v.var].g;
        button.b = SM_VARS[v.var].b;
        getglobal(button:GetName().."NormalTexture"):SetVertexColor( button.r, button.g, button.b );
        button.opacity = 1;
        local example = getglobal("SuperMacroOptionsFrameColorSwatch"..v.index.."ExampleText");
        if ( v.exampleText ) then
            example:SetText(v.exampleText);
            example:SetTextColor(button.r, button.g, button.b);
        end
    end

    local maxW = math.floor(UIParent:GetRight())
    local maxH = math.floor(UIParent:GetTop())
    local wSlider = getglobal("SuperMacroOptionsFrameEditBox1")
    local hSlider = getglobal("SuperMacroOptionsFrameEditBox2")
    if ( wSlider and wSlider.SetMinMaxValues ) then
        wSlider:SetMinMaxValues(1090, maxW)
        wSlider:SetValueStep(1)
        wSlider:SetValue(SM_VARS.windowWidth or 1090)
        SMOptionsHideSliderText(wSlider)
    end
    if ( hSlider and hSlider.SetMinMaxValues ) then
        hSlider:SetMinMaxValues(512, maxH)
        hSlider:SetValueStep(1)
        hSlider:SetValue(SM_VARS.windowHeight or 512)
        SMOptionsHideSliderText(hSlider)
    end

    local fontSlider = getglobal("SuperMacroOptionsFrameEditBox3")
    if ( fontSlider and fontSlider.SetMinMaxValues ) then
        fontSlider:SetMinMaxValues(6, 32)
        fontSlider:SetValueStep(1)
        fontSlider:SetValue(SM_VARS.editBoxFontSize or 10)
        SMOptionsHideSliderText(fontSlider)
    end

    local qSlider = getglobal("SuperMacroOptionsFrameEditBox4")
    if ( qSlider and qSlider.SetMinMaxValues ) then
        local cur = 400
        if ( type(GetSpellQueueWindow) == "function" ) then
            local ok, v = pcall(GetSpellQueueWindow)
            if ( ok and tonumber(v) ) then cur = tonumber(v) end
        end
        local qmax = ( tonumber(SMOptionsQueueWindowMax) or 400 )
        if ( qmax < 0 ) then qmax = 400 end
        if ( cur > qmax ) then cur = qmax end
        qSlider:SetMinMaxValues(0, qmax)
        qSlider:SetValueStep(10)
        if ( qSlider.SetObeyStepOnDrag ) then pcall(qSlider.SetObeyStepOnDrag, qSlider, true) end
        qSlider:SetValue(cur)
        SMOptionsHideSliderText(qSlider)
        SuperMacroOptions_RefreshQueueText(qSlider)
    end
end

function SuperMacroOptionsFrame_SaveSettings()
    local wSlider = getglobal("SuperMacroOptionsFrameEditBox1")
    local hSlider = getglobal("SuperMacroOptionsFrameEditBox2")
    local width  = (wSlider and wSlider.GetValue) and wSlider:GetValue() or SM_VARS.windowWidth
    local height = (hSlider and hSlider.GetValue) and hSlider:GetValue() or SM_VARS.windowHeight
    local fontSlider = getglobal("SuperMacroOptionsFrameEditBox3")
    local font   = (fontSlider and fontSlider.GetValue) and fontSlider:GetValue() or SM_VARS.editBoxFontSize

    if ( width and width > 0 ) then SM_VARS.windowWidth = width end
    if ( height and height > 0 ) then SM_VARS.windowHeight = height end
    if ( font and font >= 6 and font <= 32 ) then SM_VARS.editBoxFontSize = font end

    local qSlider = getglobal("SuperMacroOptionsFrameEditBox4")
    if ( qSlider and qSlider.GetValue and type(SetCVar) == "function" ) then
        local qmax = ( tonumber(SMOptionsQueueWindowMax) or 400 )
        local qv = math.floor((qSlider:GetValue() or 0) + 0.5)
        if ( qv < 0 ) then qv = 0 elseif ( qv > qmax ) then qv = qmax end
        pcall(SetCVar, "SpellQueueWindow", qv)
        if ( type(GetSpellQueueWindow) == "function" ) then
            local okg, real = pcall(GetSpellQueueWindow)
            if ( okg and tonumber(real) ) then qv = tonumber(real) end
        end
        SM_VARS.spellQueueWindow = qv
    end

    for _, v in pairs(SuperMacroOptionsFrameCheckButtons) do
        local btn = getglobal("SuperMacroOptionsFrameCheckButton"..v.index)
        if ( btn and btn.GetChecked ) then
            SM_VARS[v.var] = btn:GetChecked() and 1 or 0
        end
    end

    SuperMacroUpdateConfig()
    if ( HideActionText ) then HideActionText() end
    if ( ToggleSMMinimap ) then ToggleSMMinimap() end
    if ( ToggleSMMenu ) then ToggleSMMenu() end

    if ( wSlider and wSlider.SetValue ) then wSlider:SetValue(SM_VARS.windowWidth) end
    if ( hSlider and hSlider.SetValue ) then hSlider:SetValue(SM_VARS.windowHeight) end
    if ( fontSlider and fontSlider.SetValue ) then fontSlider:SetValue(SM_VARS.editBoxFontSize) end
    if ( qSlider and qSlider.SetValue and SM_VARS.spellQueueWindow ) then qSlider:SetValue(SM_VARS.spellQueueWindow) end

    if ( DEFAULT_CHAT_FRAME ) then
        DEFAULT_CHAT_FRAME:AddMessage("|cffd7b54a超级宏|r 设置已保存");
    end
end

function SuperMacroOptionsFrame_OnHide()
    SM_PlaySound("igMainMenuOptionCheckBoxOff");
    SuperMacroEditButton:Enable();
    SuperMacroDeleteButton:Enable();
    SuperMacroNewAccountButton:Enable();
    SuperMacroNewCharacterButton:Enable();
    local picker = getglobal("SuperMacroColorPickerFrame");
    if ( picker and picker:IsShown() ) then picker:Hide() end;
    SuperMacroUpdateConfig();
    SuperMacroFrame_Update();
end

function SuperMacroOptionsFrameColorSwatch_OnLoad()
end

local SMCP_PAL = {
    bg     = { 0.055, 0.059, 0.071, 0.97 },
    panel  = { 0.086, 0.094, 0.114, 0.98 },
    field  = { 0.034, 0.038, 0.048, 0.96 },
    line   = { 0.15,  0.165, 0.196, 1.0 },
    ink    = { 0.91,  0.90,  0.88 },
    mute   = { 0.55,  0.56,  0.60 },
    accent = { 0.82,  0.66,  0.18 },
}

local function smcpFontPath()
    if ( STANDARD_TEXT_FONT and STANDARD_TEXT_FONT ~= "" ) then return STANDARD_TEXT_FONT end
    return "Fonts\\FRIZQT__.TTF"
end

local function smcpLabel(parent, text, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local ok = pcall(fs.SetFont, fs, smcpFontPath(), size)
    if ( not ok ) then pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", size) end
    if ( fs.SetShadowOffset ) then fs:SetShadowOffset(0, 0) end
    fs:SetTextColor(SMCP_PAL.ink[1], SMCP_PAL.ink[2], SMCP_PAL.ink[3])
    fs:SetText(text or "")
    return fs
end

local function smcpSkinButton(b, primary)
    local text
    local regs = { b:GetRegions() }
    for i = 1, #regs do
        local r = regs[i]
        if ( r and r.GetObjectType ) then
            if ( r:GetObjectType() == "FontString" ) then
                if ( not text ) then text = r end
            elseif ( r.Hide ) then
                pcall(r.Hide, r)
            end
        end
    end
    if ( b.SetNormalTexture ) then pcall(b.SetNormalTexture, b, "") end
    if ( b.SetPushedTexture ) then pcall(b.SetPushedTexture, b, "") end
    if ( b.SetHighlightTexture ) then pcall(b.SetHighlightTexture, b, "") end
    if ( b.SetDisabledTexture ) then pcall(b.SetDisabledTexture, b, "") end
    local col = primary and SMCP_PAL.accent or SMCP_PAL.line
    local fill = primary and SMCP_PAL.accent or SMCP_PAL.panel
    local outer = b:CreateTexture(nil, "BACKGROUND")
    outer:SetColorTexture(col[1], col[2], col[3], 1)
    outer:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    outer:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    local bg = b:CreateTexture(nil, "BORDER")
    bg:SetColorTexture(fill[1], fill[2], fill[3], 1)
    bg:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    local hov = b:CreateTexture(nil, "ARTWORK")
    hov:SetColorTexture(1, 1, 1, 0.09)
    hov:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hov:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    hov:Hide()
    if ( text ) then
        local ok = pcall(text.SetFont, text, smcpFontPath(), 11)
        if ( not ok ) then pcall(text.SetFont, text, "Fonts\\FRIZQT__.TTF", 11) end
        if ( text.SetShadowOffset ) then text:SetShadowOffset(0, 0) end
        if ( primary ) then
            text:SetTextColor(0.08, 0.07, 0.04)
        else
            text:SetTextColor(SMCP_PAL.ink[1], SMCP_PAL.ink[2], SMCP_PAL.ink[3])
        end
    end
    if ( b.HookScript ) then
        b:HookScript("OnEnter", function() hov:Show() end)
        b:HookScript("OnLeave", function() hov:Hide() end)
    end
end

local function smcpSwatchPreview(p)
    local r, g, b = p.smR / 255, p.smG / 255, p.smB / 255
    if ( p.smPreview ) then p.smPreview:SetColorTexture(r, g, b, 1) end
    if ( p.smExample and p.smExample.SetTextColor ) then p.smExample:SetTextColor(r, g, b) end
    if ( p.smRVal ) then p.smRVal:SetText(tostring(math.floor(p.smR + 0.5))) end
    if ( p.smGVal ) then p.smGVal:SetText(tostring(math.floor(p.smG + 0.5))) end
    if ( p.smBVal ) then p.smBVal:SetText(tostring(math.floor(p.smB + 0.5))) end
    local btn = p.swatch
    if ( btn ) then
        local nm = btn.GetName and btn:GetName()
        if ( nm ) then
            local tex = getglobal(nm .. "NormalTexture")
            if ( tex and tex.SetVertexColor ) then pcall(tex.SetVertexColor, tex, r, g, b) end
            local ex = getglobal(nm .. "ExampleText")
            if ( ex and ex.SetTextColor ) then ex:SetTextColor(r, g, b) end
        end
    end
end

local function smcpSetRGB(p, r, g, b, moveSliders)
    p.smR = math.floor(r * 255 + 0.5)
    p.smG = math.floor(g * 255 + 0.5)
    p.smB = math.floor(b * 255 + 0.5)
    if ( p.smR < 0 ) then p.smR = 0 elseif ( p.smR > 255 ) then p.smR = 255 end
    if ( p.smG < 0 ) then p.smG = 0 elseif ( p.smG > 255 ) then p.smG = 255 end
    if ( p.smB < 0 ) then p.smB = 0 elseif ( p.smB > 255 ) then p.smB = 255 end
    if ( moveSliders ) then
        p.smUpdating = true
        if ( p.smSR ) then p.smSR:SetValue(p.smR) end
        if ( p.smSG ) then p.smSG:SetValue(p.smG) end
        if ( p.smSB ) then p.smSB:SetValue(p.smB) end
        p.smUpdating = false
    end
    smcpSwatchPreview(p)
end

local function smcpAddSlider(p, key, labelText, y)
    local name = "SuperMacroColorPickerSlider" .. key
    local s = CreateFrame("Slider", name, p, "OptionsSliderTemplate")
    s:SetWidth(200)
    s:SetHeight(16)
    s:SetPoint("TOPLEFT", p, "TOPLEFT", 96, y)
    s:SetMinMaxValues(0, 255)
    s:SetValueStep(1)
    if ( s.SetObeyStepOnDrag ) then pcall(s.SetObeyStepOnDrag, s, true) end
    local raw = getglobal(name .. "Text")
    local low = getglobal(name .. "Low")
    local high = getglobal(name .. "High")
    if ( raw ) then raw:Hide() end
    if ( low ) then low:Hide() end
    if ( high ) then high:Hide() end
    local lbl = smcpLabel(p, labelText, 11)
    lbl:SetPoint("RIGHT", s, "LEFT", -10, 0)
    local val = smcpLabel(p, "255", 11)
    val:SetPoint("LEFT", s, "RIGHT", 10, 0)
    s:SetScript("OnValueChanged", function(self, value)
        if ( p.smUpdating ) then return end
        local v = math.floor((value or 0) + 0.5)
        if ( v < 0 ) then v = 0 elseif ( v > 255 ) then v = 255 end
        if ( key == "R" ) then
            p.smR = v; if ( p.smRVal ) then p.smRVal:SetText(tostring(v)) end
        elseif ( key == "G" ) then
            p.smG = v; if ( p.smGVal ) then p.smGVal:SetText(tostring(v)) end
        else
            p.smB = v; if ( p.smBVal ) then p.smBVal:SetText(tostring(v)) end
        end
        local sw = p.swatch
        local r, g, b = p.smR / 255, p.smG / 255, p.smB / 255
        if ( p.smPreview ) then p.smPreview:SetColorTexture(r, g, b, 1) end
        if ( p.smExample and p.smExample.SetTextColor ) then p.smExample:SetTextColor(r, g, b) end
        if ( sw ) then
            local nm = sw.GetName and sw:GetName()
            if ( nm ) then
                local tex = getglobal(nm .. "NormalTexture")
                if ( tex and tex.SetVertexColor ) then pcall(tex.SetVertexColor, tex, r, g, b) end
                local ex = getglobal(nm .. "ExampleText")
                if ( ex and ex.SetTextColor ) then ex:SetTextColor(r, g, b) end
            end
        end
    end)
    return s, val
end

local function smcpEnsure()
    local p = getglobal("SuperMacroColorPickerFrame")
    if ( p ) then return p end
    p = CreateFrame("Frame", "SuperMacroColorPickerFrame", UIParent)
    p:SetWidth(360)
    p:SetHeight(270)
    p:SetFrameStrata("TOOLTIP")
    p:EnableMouse(true)
    p:SetMovable(true)
    p:RegisterForDrag("LeftButton")
    p:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    p:Hide()
    p:SetScript("OnDragStart", function(self) self:StartMoving() end)
    p:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    local bg = p:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(p)
    bg:SetColorTexture(SMCP_PAL.bg[1], SMCP_PAL.bg[2], SMCP_PAL.bg[3], 0.99)
    local function edge(p1, p2, w, h)
        local t = p:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(SMCP_PAL.line[1], SMCP_PAL.line[2], SMCP_PAL.line[3], 1)
        if ( w ) then t:SetWidth(w) end
        if ( h ) then t:SetHeight(h) end
        t:SetPoint(p1, p, p1, 0, 0)
        t:SetPoint(p2, p, p2, 0, 0)
    end
    edge("TOPLEFT", "TOPRIGHT", nil, 1)
    edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    edge("TOPLEFT", "BOTTOMLEFT", 1, nil)
    edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
    local acc = p:CreateTexture(nil, "OVERLAY")
    acc:SetPoint("TOPLEFT", p, "TOPLEFT", 1, -1)
    acc:SetPoint("TOPRIGHT", p, "TOPRIGHT", -1, -1)
    acc:SetHeight(2)
    acc:SetColorTexture(SMCP_PAL.accent[1], SMCP_PAL.accent[2], SMCP_PAL.accent[3], 0.85)

    local title = smcpLabel(p, TEXT(getglobal("SM_COLOR_PICKER_TITLE") or "选择打印颜色"), 14)
    title:SetPoint("TOP", p, "TOP", 0, -16)

    local x = CreateFrame("Button", nil, p)
    x:SetWidth(18)
    x:SetHeight(18)
    x:SetPoint("TOPRIGHT", p, "TOPRIGHT", -8, -8)
    local xbg = x:CreateTexture(nil, "BACKGROUND")
    xbg:SetAllPoints(x)
    xbg:SetColorTexture(SMCP_PAL.panel[1], SMCP_PAL.panel[2], SMCP_PAL.panel[3], 1)
    local xfs = smcpLabel(x, "X", 11)
    xfs:SetPoint("CENTER", x, "CENTER", 0, 0)
    x:SetScript("OnClick", function() p:Hide() end)
    if ( x.HookScript ) then
        x:HookScript("OnEnter", function() xbg:SetColorTexture(0.32, 0.12, 0.11, 1); xfs:SetTextColor(1, 0.90, 0.88) end)
        x:HookScript("OnLeave", function() xbg:SetColorTexture(SMCP_PAL.panel[1], SMCP_PAL.panel[2], SMCP_PAL.panel[3], 1); xfs:SetTextColor(SMCP_PAL.ink[1], SMCP_PAL.ink[2], SMCP_PAL.ink[3]) end)
    end

    p.smSR, p.smRVal = smcpAddSlider(p, "R", TEXT(getglobal("SM_COLOR_PICKER_RED") or "红 R"), -60)
    p.smSG, p.smGVal = smcpAddSlider(p, "G", TEXT(getglobal("SM_COLOR_PICKER_GREEN") or "绿 G"), -102)
    p.smSB, p.smBVal = smcpAddSlider(p, "B", TEXT(getglobal("SM_COLOR_PICKER_BLUE") or "蓝 B"), -144)

    local sw = p:CreateTexture(nil, "ARTWORK")
    sw:SetWidth(48)
    sw:SetHeight(18)
    sw:SetPoint("TOPLEFT", p, "TOPLEFT", 44, -186)
    sw:SetColorTexture(1, 1, 1, 1)
    local swBorder = p:CreateTexture(nil, "OVERLAY")
    swBorder:SetPoint("TOPLEFT", sw, "TOPLEFT", -1, 1)
    swBorder:SetPoint("BOTTOMRIGHT", sw, "BOTTOMRIGHT", 1, -1)
    swBorder:SetColorTexture(SMCP_PAL.line[1], SMCP_PAL.line[2], SMCP_PAL.line[3], 1)
    p.smPreview = sw
    local ex = smcpLabel(p, SM_PRINT_COLOR_EXAMPLE_TEXT or "", 11)
    ex:SetPoint("LEFT", sw, "RIGHT", 10, 0)
    ex:SetWidth(240)
    ex:SetJustifyH("LEFT")
    p.smExample = ex

    local okBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    okBtn:SetWidth(88)
    okBtn:SetHeight(22)
    okBtn:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -16, 18)
    okBtn:SetText(TEXT(getglobal("SM_COLOR_PICKER_OK") or "确定"))
    smcpSkinButton(okBtn, true)
    okBtn:SetScript("OnClick", function()
        local var = p.smVar
        local r, g, b = p.smR / 255, p.smG / 255, p.smB / 255
        if ( var and SM_VARS and SM_VARS[var] ) then
            SM_VARS[var].r, SM_VARS[var].g, SM_VARS[var].b = r, g, b
        end
        if ( p.swatch ) then
            p.swatch.r, p.swatch.g, p.swatch.b = r, g, b
        end
        p.smCommitted = true
        p:Hide()
    end)

    local cancelBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    cancelBtn:SetWidth(76)
    cancelBtn:SetHeight(22)
    cancelBtn:SetPoint("BOTTOMRIGHT", okBtn, "BOTTOMLEFT", -8, 0)
    cancelBtn:SetText(TEXT(getglobal("SM_COLOR_PICKER_CANCEL") or "取消"))
    smcpSkinButton(cancelBtn, false)
    cancelBtn:SetScript("OnClick", function() p:Hide() end)

    p:SetScript("OnHide", function(self)
        if ( self.smVar and not self.smCommitted and self.smOrig ) then
            smcpSetRGB(self, self.smOrig.r, self.smOrig.g, self.smOrig.b, true)
        end
        self.smCommitted = nil
    end)

    if ( UISpecialFrames and tinsert ) then pcall(tinsert, UISpecialFrames, "SuperMacroColorPickerFrame") end
    return p
end

function SuperMacroOptions_OpenColorPicker(this)
    if ( not this or not this.var ) then return end
    local p = smcpEnsure()
    p.swatch = this
    p.smVar = this.var
    local c = SM_VARS[this.var] or { r = 1, g = 1, b = 1 }
    local r, g, b = c.r or 1, c.g or 1, c.b or 1
    p.smOrig = { r = r, g = g, b = b }
    p.smCommitted = nil
    p:ClearAllPoints()
    p:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    smcpSetRGB(p, r, g, b, true)
    p:Show()
end

function HideActionText()
    local func=ActionButton1Name.Show;
    if ( SM_VARS.hideAction == 1 ) then
        func = ActionButton1Name.Hide;
    elseif ( SM_VARS.hideAction == 0 ) then
        func = ActionButton1Name.Show;
    end

    for i = 1,12 do
        if ( getglobal("ActionButton"..i) ) then
            func(getglobal("ActionButton"..i.."Name"));
        else
            break;
        end
        if ( getglobal("BonusActionButton"..i.."Name")) then
            func(getglobal("BonusActionButton"..i.."Name"));
        end
        if ( getglobal("MultiBarBottomLeftButton"..i.."Name") ) then
            func(getglobal("MultiBarBottomLeftButton"..i.."Name"));
            func(getglobal("MultiBarBottomRightButton"..i.."Name"))
            func(getglobal("MultiBarLeftButton"..i.."Name"));
            func(getglobal("MultiBarRightButton"..i.."Name"));
        end
    end

    for i = 1,72 do
        if ( getglobal("FUActionButton"..i) ) then
            func(getglobal("FUActionButton"..i.."Name"));
        else
            break;
        end
    end

    for i = 1,120 do
        if ( getglobal("DiscordActionButton"..i.."Name")) then
            func(getglobal("DiscordActionButton"..i.."Name"));
        else
            break;
        end
    end
    if ( SuperMacroBar and SuperMacroBar.SyncLabels ) then pcall(SuperMacroBar.SyncLabels) end
end

function ToggleSMMenu()

    local btn = getglobal("GameMenuButtonSuperMacro")
    if ( not btn ) then return end
    if ( SM_VARS.showMenu == 1 ) then
        btn:Show();
    else
        btn:Hide();
    end
end

function ToggleSMWordWrap()
    if ( not SuperMacroFrameText.SetNonSpaceWrap ) then
        SM_WORDWRAP = "DOESN'T WORK YET";
        return;
    end
    if ( SM_VARS.wordWrap == 1 ) then
        SuperMacroFrameText:SetNonSpaceWrap(1);
        SuperMacroFrameSuperText:SetNonSpaceWrap(1);
    else
        SuperMacroFrameText:SetNonSpaceWrap(0);
        SuperMacroFrameSuperText:SetNonSpaceWrap(0);
    end
end
