local PAL = {
    bg     = { 0.055, 0.059, 0.071, 0.97 },
    panel  = { 0.086, 0.094, 0.114, 0.98 },
    field  = { 0.034, 0.038, 0.048, 0.96 },
    line   = { 0.15,  0.165, 0.196, 1.0 },
    ink    = { 0.91,  0.90,  0.88 },
    mute   = { 0.55,  0.56,  0.60 },
    accent = { 0.82,  0.66,  0.18 },
}

local function SetFontSafe(fs, bold, size)
    if ( fs and fs.SetShadowOffset ) then fs:SetShadowOffset(0, 0) end
end

local function SkinBorder(frame)
    if ( not frame or frame.smBordered or not frame.CreateTexture ) then return frame and frame.smBorderTex end
    frame.smBordered = true
    frame.smBorderTex = {}
    local function edge(p1, p2, w, h)
        local t = frame:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(PAL.line[1], PAL.line[2], PAL.line[3], PAL.line[4])
        if ( w ) then t:SetWidth(w) end
        if ( h ) then t:SetHeight(h) end
        t:SetPoint(p1, frame, p1, 0, 0)
        t:SetPoint(p2, frame, p2, 0, 0)
        frame.smBorderTex[#frame.smBorderTex+1] = t
        return t
    end
    edge("TOPLEFT", "TOPRIGHT", nil, 1)
    edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    edge("TOPLEFT", "BOTTOMLEFT", 1, nil)
    edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
    return frame.smBorderTex
end

local function SkinFill(frame, col)
    if ( not frame or not frame.CreateTexture ) then return end
    local tex = frame.smFill
    if ( not tex ) then
        tex = frame:CreateTexture(nil, "BACKGROUND")
        tex:SetAllPoints(frame)
        frame.smFill = tex
    end
    tex:SetColorTexture(col[1], col[2], col[3], col[4])
    SkinBorder(frame)
end

local function SkinButton(b, primary)
    if ( not b or b.smSkinned ) then return end
    b.smSkinned = true
    local text
    local nativeTex = {}
    local regs = { b:GetRegions() }
    for i = 1, #regs do
        local r = regs[i]
        if ( r and r.GetObjectType ) then
            if ( r:GetObjectType() == "FontString" ) then
                if ( not text ) then text = r end
            else
                nativeTex[#nativeTex+1] = r
            end
        end
    end
    local function clearNativeTextures()
        if ( b.SetNormalTexture ) then pcall(b.SetNormalTexture, b, "") end
        if ( b.SetPushedTexture ) then pcall(b.SetPushedTexture, b, "") end
        if ( b.SetHighlightTexture ) then pcall(b.SetHighlightTexture, b, "") end
        if ( b.SetDisabledTexture ) then pcall(b.SetDisabledTexture, b, "") end
        for i = 1, #nativeTex do
            if ( nativeTex[i].Hide ) then pcall(nativeTex[i].Hide, nativeTex[i]) end
        end
    end
    clearNativeTextures()

    local col = primary and PAL.accent or PAL.line
    local fillCol = primary and PAL.accent or PAL.panel
    local outer = b:CreateTexture(nil, "BACKGROUND")
    outer:SetColorTexture(col[1], col[2], col[3], 1)
    outer:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    outer:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    local bg = b:CreateTexture(nil, "BORDER")
    bg:SetColorTexture(fillCol[1], fillCol[2], fillCol[3], 1)
    bg:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    local hov = b:CreateTexture(nil, "ARTWORK")
    hov:SetColorTexture(1, 1, 1, 0.09)
    hov:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hov:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    hov:Hide()

    if ( text ) then
        SetFontSafe(text, true, 11)
        if ( primary ) then
            text:SetTextColor(0.08, 0.07, 0.04)
        else
            text:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3])
        end
    end
    b:SetScript("OnEnter", function() hov:Show() end)
    b:SetScript("OnLeave", function() hov:Hide() end)
    local oe, od = b.Enable, b.Disable
    b.Enable = function(s)
        if ( oe ) then oe(s) end
        clearNativeTextures()
        outer:SetAlpha(1); bg:SetAlpha(1)
        if ( text ) then
            if ( primary ) then text:SetTextColor(0.08, 0.07, 0.04)
            else text:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
        end
    end
    b.Disable = function(s)
        if ( od ) then od(s) end
        clearNativeTextures()
        outer:SetAlpha(0.35); bg:SetAlpha(0.35)
        if ( text ) then text:SetTextColor(0.35, 0.36, 0.40) end
    end
end

local function SkinTab(tab, active)
    if ( not tab or not tab.CreateTexture ) then return end
    if ( not tab.smTabBg ) then
        if ( tab.GetRegions ) then
            local regs = { tab:GetRegions() }
            for i = 1, #regs do
                local r = regs[i]
                if ( r and r.GetObjectType and r:GetObjectType() == "FontString" ) then
                    if ( not tab.smTabText ) then tab.smTabText = r end
                end
            end
        end
        local bg = tab:CreateTexture(nil, "BACKGROUND")
        bg:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, 0)
        bg:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 0)
        tab.smTabBg = bg
        SkinBorder(tab)
    end

    if ( tab.GetRegions ) then
        local regs = { tab:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            if ( r and r ~= tab.smTabBg and r ~= tab.smTabText and r.Hide ) then
                local own = false
                if ( tab.smBorderTex ) then
                    for j = 1, #tab.smBorderTex do
                        if ( r == tab.smBorderTex[j] ) then own = true; break end
                    end
                end
                if ( not own and r.GetObjectType and r:GetObjectType() ~= "FontString" ) then
                    pcall(r.Hide, r)
                end
            end
        end
    end
    local bg = tab.smTabBg
    if ( bg ) then
        if ( active ) then
            bg:SetColorTexture(PAL.accent[1], PAL.accent[2], PAL.accent[3], 1)
        else
            bg:SetColorTexture(PAL.panel[1], PAL.panel[2], PAL.panel[3], 1)
        end
    end
    local text = tab.smTabText
    if ( text ) then
        if ( active ) then text:SetTextColor(0.08, 0.07, 0.04)
        else text:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
    end
end

local function SkinFonts(frame)
    if ( not frame or not frame.GetRegions ) then return end
    local regions = { frame:GetRegions() }
    for i = 1, #regions do
        local r = regions[i]
        if ( r.GetObjectType and r:GetObjectType() == "FontString" ) then
            SetFontSafe(r, false, 11)
            if ( r.SetTextColor ) then r:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
        end
    end
end

local function SkinCloseButton(btn, hostFrame)
    if ( not btn or btn.smCloseSkinned ) then return end
    btn.smCloseSkinned = true
    if ( btn.GetRegions ) then
        local regs = { btn:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            if ( r and r.Hide ) then pcall(r.Hide, r) end
        end
    end
    if ( btn.SetNormalTexture ) then pcall(btn.SetNormalTexture, btn, "") end
    if ( btn.SetPushedTexture ) then pcall(btn.SetPushedTexture, btn, "") end
    if ( btn.SetHighlightTexture ) then pcall(btn.SetHighlightTexture, btn, "") end
    if ( btn.SetDisabledTexture ) then pcall(btn.SetDisabledTexture, btn, "") end
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    bg:SetColorTexture(PAL.panel[1], PAL.panel[2], PAL.panel[3], 1)
    SkinBorder(btn)
    local x = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    x:SetPoint("CENTER", btn, "CENTER", 0, 0)
    x:SetText("X")
    x:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3])
    SetFontSafe(x, true, 11)
    if ( btn.HookScript ) then
        btn:HookScript("OnEnter", function()
            bg:SetColorTexture(0.32, 0.12, 0.11, 1)
            x:SetTextColor(1, 0.90, 0.88)
        end)
        btn:HookScript("OnLeave", function()
            bg:SetColorTexture(PAL.panel[1], PAL.panel[2], PAL.panel[3], 1)
            x:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3])
        end)
    end
    if ( hostFrame ) then
        btn:ClearAllPoints()
        btn:SetPoint("TOPRIGHT", hostFrame, "TOPRIGHT", -6, -6)
    end
end

local function SkinMacroSlot(btn)
    if ( not btn or btn.smSlotSkinned ) then return end
    btn.smSlotSkinned = true
    local icon
    if ( btn.GetNormalTexture ) then icon = btn:GetNormalTexture() end
    local iconName = btn.GetName and (btn:GetName() .. "Icon") or nil
    local iconGlobal = iconName and getglobal(iconName) or nil
    if ( not icon ) then icon = iconGlobal end
    if ( btn.SetHighlightTexture ) then pcall(btn.SetHighlightTexture, btn, "") end
    if ( btn.SetCheckedTexture ) then pcall(btn.SetCheckedTexture, btn, "") end
    if ( btn.SetDisabledTexture ) then pcall(btn.SetDisabledTexture, btn, "") end
    if ( btn.SetPushedTexture ) then pcall(btn.SetPushedTexture, btn, "") end
    local idText
    if ( btn.GetRegions ) then
        local regs = { btn:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            if ( r and r.GetObjectType ) then
                if ( r:GetObjectType() == "FontString" ) then
                    if ( r.SetTextColor ) then r:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
                    SetFontSafe(r, false, 10)
                    local nm = r.GetName and r:GetName() or ""
                    if ( string.find(nm, "ID$") ) then idText = r end
                elseif ( r ~= icon and r ~= iconGlobal and r.Hide ) then
                    pcall(r.Hide, r)
                end
            end
        end
    end
    if ( idText and idText.GetFont and idText.SetFont ) then
        local path, size, flags = idText:GetFont()
        if ( path ) then pcall(idText.SetFont, idText, path, 10, flags) end
        if ( idText.SetTextColor ) then idText:SetTextColor(PAL.mute[1], PAL.mute[2], PAL.mute[3]) end
    end
    local outer = btn:CreateTexture(nil, "BACKGROUND")
    outer:SetPoint("CENTER", btn, "CENTER", 0, 0)
    outer:SetWidth(40); outer:SetHeight(40)
    outer:SetColorTexture(PAL.line[1], PAL.line[2], PAL.line[3], 1)
    btn.smSlotOuter = outer
    local inner = btn:CreateTexture(nil, "BORDER")
    inner:SetPoint("CENTER", btn, "CENTER", 0, 0)
    inner:SetWidth(38); inner:SetHeight(38)
    inner:SetColorTexture(PAL.field[1], PAL.field[2], PAL.field[3], 1)
    local function apply(checked)
        if ( checked and checked ~= 0 ) then
            outer:SetColorTexture(PAL.accent[1], PAL.accent[2], PAL.accent[3], 0.85)
        else
            outer:SetColorTexture(PAL.line[1], PAL.line[2], PAL.line[3], 1)
        end
    end
    local oc = btn.SetChecked
    if ( oc ) then
        btn.SetChecked = function(self, v)
            oc(self, v)
            apply(self.GetChecked and self:GetChecked())
        end
    end
    apply(btn.GetChecked and btn:GetChecked())
    if ( btn.HookScript ) then
        btn:HookScript("OnEnter", function() inner:SetColorTexture(0.075, 0.083, 0.10, 1) end)
        btn:HookScript("OnLeave", function() inner:SetColorTexture(PAL.field[1], PAL.field[2], PAL.field[3], 1) end)
    end
end

local function SkinEditBox(eb)
    if ( not eb or eb.smEditSkinned ) then return end
    eb.smEditSkinned = true
    if ( eb.GetRegions ) then
        local regs = { eb:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            if ( r and r.GetObjectType ) then
                if ( r:GetObjectType() == "FontString" ) then
                    if ( r.SetTextColor ) then r:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
                    SetFontSafe(r, false, 11)
                elseif ( r.Hide ) then
                    pcall(r.Hide, r)
                end
            end
        end
    end
    local bg = eb:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(eb)
    bg:SetColorTexture(PAL.field[1], PAL.field[2], PAL.field[3], 1)
    SkinBorder(eb)
    if ( eb.SetTextColor ) then pcall(eb.SetTextColor, eb, PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
    if ( eb.GetName ) then
        local lbl = getglobal(eb:GetName() .. "Text")
        if ( lbl and lbl ~= eb and lbl.SetTextColor ) then
            lbl:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3])
        end
    end
end

local function SkinCheckButton(cb)
    if ( not cb or cb.smCheckSkinned ) then return end
    cb.smCheckSkinned = true
    if ( cb.GetRegions ) then
        local regs = { cb:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            if ( r and r.GetObjectType ) then
                if ( r:GetObjectType() == "FontString" ) then
                    if ( r.SetTextColor ) then r:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
                    SetFontSafe(r, false, 11)
                elseif ( r.Hide ) then
                    pcall(r.Hide, r)
                end
            end
        end
    end
    if ( cb.SetNormalTexture ) then pcall(cb.SetNormalTexture, cb, "") end
    if ( cb.SetPushedTexture ) then pcall(cb.SetPushedTexture, cb, "") end
    if ( cb.SetHighlightTexture ) then pcall(cb.SetHighlightTexture, cb, "") end
    if ( cb.SetCheckedTexture ) then pcall(cb.SetCheckedTexture, cb, "") end
    if ( cb.SetDisabledCheckedTexture ) then pcall(cb.SetDisabledCheckedTexture, cb, "") end

    local box = cb:CreateTexture(nil, "BACKGROUND")
    box:SetPoint("CENTER", cb, "CENTER", 0, 0)
    box:SetWidth(18); box:SetHeight(18)
    box:SetColorTexture(PAL.line[1], PAL.line[2], PAL.line[3], 1)
    local inner = cb:CreateTexture(nil, "BORDER")
    inner:SetPoint("CENTER", cb, "CENTER", 0, 0)
    inner:SetWidth(16); inner:SetHeight(16)
    inner:SetColorTexture(PAL.field[1], PAL.field[2], PAL.field[3], 1)
    local mark = cb:CreateTexture(nil, "ARTWORK")
    mark:SetPoint("CENTER", cb, "CENTER", 0, 0)
    mark:SetWidth(10); mark:SetHeight(10)
    mark:SetColorTexture(PAL.accent[1], PAL.accent[2], PAL.accent[3], 1)
    cb.smCheckMark = mark

    if ( cb.GetName ) then
        local lbl = getglobal(cb:GetName() .. "Text")
        if ( lbl and lbl.SetTextColor ) then
            lbl:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3])
            SetFontSafe(lbl, false, 11)
        end
    end

    local function sync()
        local on = cb.GetChecked and cb:GetChecked()
        if ( on and on ~= 0 ) then mark:Show() else mark:Hide() end
    end
    if ( cb.HookScript ) then
        cb:HookScript("OnShow", sync)
        cb:HookScript("OnClick", sync)
    end
    local oc = cb.SetChecked
    if ( oc ) then
        cb.SetChecked = function(self, v)
            oc(self, v)
            sync()
        end
    end
    sync()
end

local function SkinPanelFrame(f)
    if ( not f or not f.CreateTexture or f.smPanelSkinned ) then return end
    f.smPanelSkinned = true
    if ( f.GetRegions ) then
        local regs = { f:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            if ( r and r.GetObjectType ) then
                if ( r:GetObjectType() == "FontString" ) then
                    if ( r.SetTextColor ) then r:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
                    if ( r.SetShadowOffset ) then r:SetShadowOffset(0, 0) end
                elseif ( r.Hide ) then
                    pcall(r.Hide, r)
                end
            end
        end
    end
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(PAL.bg[1], PAL.bg[2], PAL.bg[3], 0.99)
    SkinBorder(f)
    local accent = f:CreateTexture(nil, "OVERLAY")
    accent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    accent:SetHeight(2)
    accent:SetColorTexture(PAL.accent[1], PAL.accent[2], PAL.accent[3], 0.85)
end

local function SkinOptionsFrame()
    local f = getglobal("SuperMacroOptionsFrame")
    if ( not f ) then return end
    SkinPanelFrame(f)
    for i = 1, 8 do
        pcall(SkinCheckButton, getglobal("SuperMacroOptionsFrameCheckButton" .. i))
    end

    pcall(SkinButton, getglobal("SuperMacroOptionsExitButton"), false)
    pcall(SkinButton, getglobal("SuperMacroOptionsSaveButton"), false)
    local swatchLabel = getglobal("SuperMacroOptionsFrameColorSwatch1Text")
    if ( swatchLabel and swatchLabel.SetTextColor ) then
        swatchLabel:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3])
    end
    local title = getglobal("SuperMacroOptionsTitleText")
    if ( title ) then
        SetFontSafe(title, true, 14)
        if ( title.SetTextColor ) then title:SetTextColor(PAL.ink[1], PAL.ink[2], PAL.ink[3]) end
    end
    pcall(SkinCloseButton, getglobal("SuperMacroOptionsCloseButton"), f)
end

local function SkinPopupFrame()
    local f = getglobal("SuperMacroPopupFrame")
    if ( not f ) then return end
    SkinPanelFrame(f)
    pcall(SkinEditBox, getglobal("SuperMacroPopupEditBox"))
end

local function installSkin()
    local main = getglobal("SuperMacroFrame")
    if ( main and main.CreateTexture and not main.smBackdrop ) then
        local bg = main:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(main)
        bg:SetColorTexture(PAL.bg[1], PAL.bg[2], PAL.bg[3], PAL.bg[4])
        SkinBorder(main)
        local acc = { 0, 0.78, 0.90 }
        local _, cls = UnitClass("player")
        local cc = {
            WARRIOR={0.78,0.61,0.43}, PALADIN={0.96,0.55,0.73}, HUNTER={0.67,0.83,0.45},
            ROGUE={1.00,0.96,0.41}, PRIEST={1,1,1}, SHAMAN={0,0.44,0.87}, MAGE={0.41,0.80,0.94},
            WARLOCK={0.58,0.51,0.79}, DRUID={1.00,0.49,0.04},
        }
        acc = cc[cls] or acc
        local stripe = main:CreateTexture(nil, "OVERLAY")
        stripe:SetPoint("TOPLEFT", main, "TOPLEFT", 1, -1)
        stripe:SetPoint("TOPRIGHT", main, "TOPRIGHT", -1, -1)
        stripe:SetHeight(3)
        stripe:SetColorTexture(acc[1], acc[2], acc[3], 0.9)
        main.smBackdrop = bg
    end

    SkinFill(getglobal("SuperMacroFrameMainBackground"), PAL.panel)
    local editBg = {
        "SuperMacroFrameTextBackground",
        "SuperMacroFrameSuperTextBackground",
        "SuperMacroFrameExtendTextBackground",
    }
    for _, name in ipairs(editBg) do
        SkinFill(getglobal(name), PAL.field)
    end

    pcall(SkinButton, getglobal("SuperMacroSaveExtendButton"), false)
    local buttons = {
        "SuperMacroNewAccountButton", "SuperMacroNewCharacterButton",
        "SuperMacroEditButton", "SuperMacroOptionsButton",
        "SuperMacroSaveButton", "SuperMacroSaveSuperButton", "SuperMacroNewSuperButton",
        "SuperMacroExitSuperButton", "SuperMacroExitButton",
        "SuperMacroDeleteExtendButton", "SuperMacroToggleExtendButton",
        "SuperMacroPopupCancelButton", "SuperMacroPopupOkayButton",
        "SuperMacroDeleteButton", "SuperMacroDeleteSuperButton",
    }
    for _, name in ipairs(buttons) do
        pcall(SkinButton, getglobal(name), false)
    end

    local selBg = getglobal("SuperMacroFrameSelectedMacroBackground")
    if ( selBg and selBg.SetTexture ) then pcall(selBg.SetTexture, selBg, "") end
    for i = 1, 36 do
        pcall(SkinMacroSlot, getglobal("SuperMacroButton" .. i))
    end
    for i = 1, 60 do
        pcall(SkinMacroSlot, getglobal("SuperMacroSuperButton" .. i))
    end
    pcall(SkinMacroSlot, getglobal("SuperMacroFrameSelectedMacroButton"))
    pcall(SkinMacroSlot, getglobal("SuperMacroFrameSelectedMacroSuperButton"))

    local tabShown = ( SM_VARS and SM_VARS.tabShown ) or "regular"
    pcall(SkinTab, getglobal("SuperMacroFrameTab1"), tabShown ~= "super")
    pcall(SkinTab, getglobal("SuperMacroFrameTab2"), tabShown == "super")

    pcall(SkinCloseButton, getglobal("SuperMacroFrameCloseButton"), main)
    pcall(SkinOptionsFrame)
    pcall(SkinPopupFrame)

    pcall(SkinFonts, getglobal("SuperMacroFrame"))
    local mainTitle = getglobal("SuperMacroFrameTitle")
    if ( mainTitle and mainTitle.SetTextColor ) then
        mainTitle:SetTextColor(0.95, 0.95, 0.95)
    end
end

local patchedUpdateTabs = false

local function bind(frame, script, fn)
    if ( not frame or not frame.SetScript ) then return false end
    return pcall(frame.SetScript, frame, script, fn)
end

local function installHandlers()
    if ( not patchedUpdateTabs and PanelTemplates_UpdateTabs ) then
        patchedUpdateTabs = true
        local origUpdateTabs = PanelTemplates_UpdateTabs
        PanelTemplates_UpdateTabs = function(frame)
            local r = origUpdateTabs(frame)
            if ( frame == SuperMacroFrame and SM_VARS ) then
                local shown = SM_VARS.tabShown or "regular"
                pcall(SkinTab, getglobal("SuperMacroFrameTab1"), shown ~= "super")
                pcall(SkinTab, getglobal("SuperMacroFrameTab2"), shown == "super")
            end
            return r
        end
    end
    local function tabOnClick(self, tabIndex)
        if ( SuperMacroFrame_SaveCurrentText ) then SuperMacroFrame_SaveCurrentText() end
        if ( PanelTemplates_Tab_OnClick ) then pcall(PanelTemplates_Tab_OnClick, self) end
        if ( PanelTemplates_SetTab ) then pcall(PanelTemplates_SetTab, SuperMacroFrame, tabIndex) end
        if ( SM_VARS ) then SM_VARS.tabShown = (tabIndex == 1) and "regular" or "super" end
        pcall(SkinTab, getglobal("SuperMacroFrameTab1"), tabIndex == 1)
        pcall(SkinTab, getglobal("SuperMacroFrameTab2"), tabIndex == 2)
        if ( SuperMacroFrame_Update ) then SuperMacroFrame_Update() end
        if ( SuperMacroUpdateExtendSelection ) then SuperMacroUpdateExtendSelection() end
    end
    bind(getglobal("SuperMacroFrameTab1"), "OnClick", function(self) tabOnClick(self, 1) end)
    bind(getglobal("SuperMacroFrameTab2"), "OnClick", function(self) tabOnClick(self, 2) end)

    bind(getglobal("SuperMacroFrame"), "OnDragStart", function(self)
        if ( not self ) then return end
        if ( SuperMacroFrame ) then
            SuperMacroFrame.isDragging = 1
            SuperMacroFrame.needsUpdateAfterDrag = nil
            SuperMacroFrame.updateConfigAfterDrag = nil
        end
        if ( SuperMacroFrame_ClearEditFocusForDrag ) then SuperMacroFrame_ClearEditFocusForDrag() end
        if ( self.StartMoving ) then self:StartMoving() end
    end)
    bind(getglobal("SuperMacroFrame"), "OnDragStop", function(self)
        if ( not self ) then return end
        if ( self.StopMovingOrSizing ) then self:StopMovingOrSizing() end
        if ( SuperMacroFrame ) then
            SuperMacroFrame.isDragging = nil
            if ( SuperMacroFrame.needsUpdateAfterDrag and SuperMacroFrame_Update ) then SuperMacroFrame_Update() end
            if ( SuperMacroFrame.updateConfigAfterDrag and SuperMacroUpdateConfig ) then SuperMacroUpdateConfig() end
            SuperMacroFrame.needsUpdateAfterDrag = nil
            SuperMacroFrame.updateConfigAfterDrag = nil
        end
    end)

    local opt = getglobal("SuperMacroOptionsFrame")
    if ( opt ) then
        if ( opt.RegisterForDrag ) then pcall(opt.RegisterForDrag, opt, "LeftButton") end
        bind(opt, "OnDragStart", function(self)
            if ( not self ) then return end
            if ( self.StartMoving ) then self:StartMoving() end
        end)
        bind(opt, "OnDragStop", function(self)
            if ( not self ) then return end
            if ( self.StopMovingOrSizing ) then self:StopMovingOrSizing() end
            if ( self.GetLeft and self.GetTop ) then
                self.savedLeft = self:GetLeft()
                self.savedTop = self:GetTop()
            end
        end)
    end

    local function fixFauxScroll(frameName, rowHeight, updateFn)
        local sf = getglobal(frameName)
        if ( not sf ) then return end
        if ( sf.EnableMouseWheel ) then pcall(sf.EnableMouseWheel, sf, true) end
        bind(sf, "OnVerticalScroll", function(self, offset)
            if ( FauxScrollFrame_OnVerticalScroll ) then
                pcall(FauxScrollFrame_OnVerticalScroll, self or sf, offset or 0, rowHeight, updateFn)
            end
        end)
        local sb = getglobal(frameName .. "ScrollBar")
        if ( sb ) then
            bind(sb, "OnValueChanged", function(self, value)
                if ( FauxScrollFrame_OnVerticalScroll ) then
                    pcall(FauxScrollFrame_OnVerticalScroll, sf, value or 0, rowHeight, updateFn)
                end
            end)
        end
        bind(sf, "OnMouseWheel", function(self, delta)
            local bar = getglobal(frameName .. "ScrollBar")
            if ( not bar or not delta ) then return end
            local maxV = 0
            local minV = 0
            if ( bar.GetMinMaxValues ) then minV, maxV = bar:GetMinMaxValues() end
            local cur = 0
            if ( bar.GetValue ) then cur = bar:GetValue() or 0 end
            local nv = cur - delta * rowHeight
            if ( nv < minV ) then nv = minV end
            if ( nv > maxV ) then nv = maxV end
            if ( bar.SetValue ) then pcall(bar.SetValue, bar, nv) end
        end)
    end
    fixFauxScroll("SuperMacroPopupScrollFrame", MACRO_ICON_ROW_HEIGHT, SuperMacroPopupFrame_Update)
    fixFauxScroll("SuperMacroFrameSuperScrollFrame", MACRO_ROW_HEIGHT, SuperMacroFrame_Update)

    bind(getglobal("SuperMacroPopupOkayButton"), "OnDragStart", function(self)
        if ( self and self.StartMoving ) then self:StartMoving() end
    end)
    bind(getglobal("SuperMacroPopupOkayButton"), "OnDragStop", function(self)
        if ( self and self.StopMovingOrSizing ) then self:StopMovingOrSizing() end
    end)
    bind(getglobal("SuperMacroMinimapButton"), "OnDragStart", function(self)
        if ( self and self.StartMoving ) then self:StartMoving() end
        if ( self ) then self.isMoving = true end
    end)
    bind(getglobal("SuperMacroMinimapButton"), "OnDragStop", function(self)
        if ( self and self.StopMovingOrSizing ) then self:StopMovingOrSizing() end
        if ( self ) then self.isMoving = false end
    end)
end

local function install()
    installSkin()
    installHandlers()
    if ( SuperMacro_RefreshSCRMBadge ) then pcall(SuperMacro_RefreshSCRMBadge) end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function()
    pcall(install)
end)
