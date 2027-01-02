SUPERMACRO_VERSION = "4.0.1";

UIPanelWindows["SuperMacroOptionsFrame"] = { area = "left", pushable = 0, whileDead = 1 };

function SM_AdjustMainFrameForSpellBook()
    if ( not SuperMacroFrame or not SpellBookFrame or not UIParent ) then return; end
    if ( not SuperMacroFrame:IsShown() or not SpellBookFrame:IsShown() ) then return; end
    local sbRight = SpellBookFrame:GetRight();
    local myLeft = SuperMacroFrame:GetLeft();
    if ( not sbRight or not myLeft or myLeft >= sbRight ) then return; end
    SuperMacroFrame:ClearAllPoints();
    SuperMacroFrame:SetPoint("TOPLEFT", SpellBookFrame, "TOPRIGHT", 8, 0);
    local over = SuperMacroFrame:GetRight() - UIParent:GetRight();
    if ( over and over > 8 ) then
        SuperMacroFrame:SetPoint("TOPLEFT", SpellBookFrame, "TOPRIGHT", 8 - over, 0);
    end
end

function SM_ShowMainFrame()
    if ( not SuperMacroFrame ) then return; end
    SuperMacroFrame:Show();
    SuperMacroFrame:Raise();
    SM_AdjustMainFrameForSpellBook();
end

function SM_HideMainFrame()
    if ( SuperMacroFrame ) then SuperMacroFrame:Hide(); end
end

MACRO_ROWS = 3;
MACRO_COLUMNS = 20;
MACROS_REGULAR_SHOWN = 36;
MACROS_SUPER_SHOWN = MACRO_ROWS * MACRO_COLUMNS;
MAX_MACROS = 18;

NUM_MACRO_ICONS_SHOWN = 30;
NUM_ICONS_PER_ROW = 5;
NUM_ICON_ROWS = 6;
MACRO_ROW_HEIGHT = 36;
MACRO_ICON_ROW_HEIGHT = 36;

EXTEND_MAX_LETTERS = 50000;
SUPER_MAX_LETTERS = 50000;
PRINT_COLOR_DEF = {r=1, g=1, b=1};

SM_VARS = {};
SM_EXTEND = {};
SM_SUPER = {};
SM_ORDERED = {};
SM_ACTION = {};
SM_ACTION_SUPER = {};
SM_MACRO_ICON = {};
SM_ACTION_SPELL = {};
SM_ACTION_SPELL.regular = {};
SM_ACTION_SPELL.super = {};
SM_AliasFunctions = {};
SM_AliasFunctions.low = 0;
SM_AliasFunctions.high = 0;
SM_AliasFunctions[0] = function (body) return body; end

function SM_utf8len(str)
    if ( not str ) then
        return 0;
    end
    str = tostring(str);
    local bytes = strlen(str);
    local byteFunc = strbyte or string.byte;
    local count = 0;
    local i = 1;
    while ( i <= bytes ) do
        local c = byteFunc(str, i);
        if ( not c ) then
            break;
        elseif ( c < 128 ) then
            i = i + 1;
        elseif ( c < 224 ) then
            i = i + 2;
        elseif ( c < 240 ) then
            i = i + 3;
        elseif ( c < 248 ) then
            i = i + 4;
        else
            i = i + 1;
        end
        count = count + 1;
    end
    return count;
end

function SuperMacro_GetRegularMacroMaxLetters()
    local maxLetters
    if ( MACROFRAME_CHAR_LIMIT and type(MACROFRAME_CHAR_LIMIT) == "string" ) then
        _, _, maxLetters = string.find(MACROFRAME_CHAR_LIMIT, "/(%d+)")
        if ( not maxLetters ) then
            _, _, maxLetters = string.find(MACROFRAME_CHAR_LIMIT, "最多(%d+)")
        end
        maxLetters = tonumber(maxLetters)
        if ( maxLetters and maxLetters > 0 ) then
            return maxLetters
        end
    end
    maxLetters = tonumber(MACRO_MAX_LETTERS)
    if ( maxLetters and maxLetters > 0 ) then
        return maxLetters
    end
    return 255
end

local SM_ORDERED_DIRTY = 1

local function SuperMacroCopyColor(color)
    if ( type(color) ~= "table" ) then
        return { r = PRINT_COLOR_DEF.r, g = PRINT_COLOR_DEF.g, b = PRINT_COLOR_DEF.b };
    end
    return {
        r = color.r or PRINT_COLOR_DEF.r,
        g = color.g or PRINT_COLOR_DEF.g,
        b = color.b or PRINT_COLOR_DEF.b,
    };
end

local function SuperMacroSortNames(a, b)
    a = string.lower(tostring(a or ""));
    b = string.lower(tostring(b or ""));
    return a < b;
end

local function SuperMacroMarkOrderedDirty()
    SM_ORDERED_DIRTY = 1;
end

local function SuperMacroEnsureSavedTables()
    if ( type(SM_VARS) ~= "table" ) then SM_VARS = {}; end
    if ( type(SM_EXTEND) ~= "table" ) then SM_EXTEND = {}; end
    if ( type(SM_SUPER) ~= "table" ) then
        SM_SUPER = {};
        SuperMacroMarkOrderedDirty();
    end
    if ( type(SM_ACTION_SUPER) ~= "table" ) then SM_ACTION_SUPER = {}; end
    if ( type(SM_ORDERED) ~= "table" ) then
        SM_ORDERED = {};
        SuperMacroMarkOrderedDirty();
    end
    if ( type(SM_ACTION_SPELL) ~= "table" ) then SM_ACTION_SPELL = {}; end
    if ( type(SM_ACTION_SPELL.regular) ~= "table" ) then SM_ACTION_SPELL.regular = {}; end
    if ( type(SM_ACTION_SPELL.super) ~= "table" ) then SM_ACTION_SPELL.super = {}; end
    -- 旧的删除墓碑方案已废弃（根因是客户端服务器同步覆盖本地宏缓存），清掉存档残留字段
    if ( SM_VARS.deletedMacros ) then SM_VARS.deletedMacros = nil; end
end

local function SuperMacroEnsureOrdered()
    SuperMacroEnsureSavedTables();
    if ( SM_ORDERED_DIRTY or not SM_ORDERED ) then
        SM_ORDERED = SortSuperMacroList();
        SM_ORDERED_DIRTY = nil;
    end
end
SuperMacroMarkOrderedDirty = SuperMacroMarkOrderedDirty;
SuperMacroEnsureOrdered = SuperMacroEnsureOrdered;

local function SuperMacroGetPlayerKey()
    return UnitName("player").." of "..GetRealmName();
end

local function SuperMacroGetMacroIconIndex(texture)
    if ( not texture ) then
        return;
    end
    local index = tonumber(texture);
    if ( index and SM_GetMacroIconInfo(index) ) then
        return index;
    end
    if ( SM_MACRO_ICON[texture] ) then
        return SM_MACRO_ICON[texture];
    end
    if ( GetStringAfterLastSlash ) then
        return SM_MACRO_ICON[GetStringAfterLastSlash(texture)];
    end
end

local function SuperMacroSetPopupTexture(texture)
    local index = tonumber(texture);
    if ( index and SM_GetMacroIconInfo(index) ) then
        texture = SM_GetMacroIconInfo(index);
    end
    SuperMacroPopupFrame.selectedTexture = texture;
    SuperMacroPopupFrame.selectedIcon = SuperMacroGetMacroIconIndex(texture);
end

local function SM_GetIconArg(texture)
    if ( not texture ) then return nil end
    if ( type(texture) == "number" ) then return texture end
    if ( type(texture) == "string" ) then
        if ( string.find(texture, "\\", 1, true) and GetFileIDFromPath ) then
            local ok, id = pcall(GetFileIDFromPath, texture);
            if ( ok and id ) then return id end
        end
        if ( GetStringAfterLastSlash ) then return GetStringAfterLastSlash(texture) end
    end
    return texture;
end

local function SuperMacroGetPopupTexture()
    if ( SuperMacroPopupFrame.selectedTexture ) then
        return SuperMacroPopupFrame.selectedTexture;
    end
    if ( SuperMacroPopupFrame.selectedIcon ) then
        return SM_GetMacroIconInfo(SuperMacroPopupFrame.selectedIcon);
    end
end

function SuperMacroFrame_IsDragging()
    return SuperMacroFrame and SuperMacroFrame.isDragging;
end

local function SuperMacroFrame_ClearEditFocusForDrag()
    if ( GameTooltip ) then GameTooltip:Hide(); end
    if ( SM_Tooltip ) then SM_Tooltip:Hide(); end
    if ( SuperMacroFrameText ) then SuperMacroFrameText:ClearFocus(); end
    if ( SuperMacroFrameSuperText ) then SuperMacroFrameSuperText:ClearFocus(); end
    if ( SuperMacroFrameExtendText ) then SuperMacroFrameExtendText:ClearFocus(); end
    if ( SuperMacroPopupEditBox ) then SuperMacroPopupEditBox:ClearFocus(); end
end

local function OnDragStart(self)
    self = self or this;
    if ( not self ) then return; end
    if ( SuperMacroFrame ) then
        SuperMacroFrame.isDragging = 1;
        SuperMacroFrame.needsUpdateAfterDrag = nil;
        SuperMacroFrame.updateConfigAfterDrag = nil;
    end
    SuperMacroFrame_ClearEditFocusForDrag();
    if ( self.StartMoving ) then self:StartMoving(); end
end

local function OnDragStop(self)
    self = self or this;
    if ( self and self.StopMovingOrSizing ) then self:StopMovingOrSizing(); end
    local needsUpdate;
    local needsConfig;
    if ( SuperMacroFrame ) then
        needsUpdate = SuperMacroFrame.needsUpdateAfterDrag;
        needsConfig = SuperMacroFrame.updateConfigAfterDrag;
        SuperMacroFrame.isDragging = nil;
        SuperMacroFrame.needsUpdateAfterDrag = nil;
        SuperMacroFrame.updateConfigAfterDrag = nil;
    end
    if ( needsConfig and SuperMacroUpdateConfig ) then SuperMacroUpdateConfig(); end
    if ( needsUpdate ) then SuperMacroFrame_Update(); end
end

local function createMenuButton()
    if ( _G["GameMenuButtonSuperMacro"] ) then return end
    if ( not GameMenuFrame ) then return end

    local btn = CreateFrame("Button", "GameMenuButtonSuperMacro", GameMenuFrame, "GameMenuButtonTemplate")
    btn:SetText(SUPERMACRO_BUTTON_H or SUPERMACRO_BUTTON)

    if ( btn.GetFontString ) then
        local fs = btn:GetFontString()
        if ( fs and fs.SetTextColor ) then fs:SetTextColor(1.0, 0.82, 0.0) end
    end

    if ( GameMenuButtonMacros ) then
        btn:SetAllPoints(GameMenuButtonMacros)
        GameMenuButtonMacros:Hide()
    else
        local btns = { GameMenuFrame:GetChildren() }
        if ( btns[table.getn(btns)] ) then
            btn:SetPoint("TOP", btns[table.getn(btns)], "BOTTOM", 0, -1)
        end
    end

    btn:SetScript("OnClick", function()
        SM_PlaySound("igMainMenuOption");
        HideUIPanel(GameMenuFrame);
        SM_ShowMainFrame();
    end)
end

local function SuperMacroSelectNearestRegularMacro(preferredIndex)
    local account, character = SM_GetRegularMacroIndexLists();
    local total = #account + #character;
    if ( total == 0 ) then
        SuperMacroFrame_SelectMacro(nil);
        return;
    end

    local all = {};
    for _, idx in ipairs(account) do all[#all+1] = idx; end
    for _, idx in ipairs(character) do all[#all+1] = idx; end
    if ( not preferredIndex ) then
        SuperMacroFrame_SelectMacro(all[1]);
        return;
    end
    local best, bestDiff = all[1], math.abs(all[1]-preferredIndex);
    for _, idx in ipairs(all) do
        local diff = math.abs(idx-preferredIndex);
        if ( diff < bestDiff ) then best, bestDiff = idx, diff; end
    end
    SuperMacroFrame_SelectMacro(best);
end

function SuperMacroFrame_OnLoad()
    PanelTemplates_SetNumTabs(SuperMacroFrame, 2);
    SuperMacroFrame.selectedTab = 1;
    PanelTemplates_UpdateTabs(SuperMacroFrame);
    SuperMacroFrameTitle:SetText(SUPERMACRO_TITLE.." "..SUPERMACRO_VERSION);
    SuperMacroFrameCharacterMacroText:SetText(format(CHARACTER_SPECIFIC_MACROS, UnitName("player")));
    SM_UpdateAction();
    SuperMacroFrame:RegisterEvent("VARIABLES_LOADED");
    SuperMacroFrame:RegisterEvent("TRADE_SKILL_SHOW");
    SuperMacroFrame:RegisterEvent("CRAFT_SHOW");
    SuperMacroFrame:RegisterEvent("PLAYER_ENTERING_WORLD");
    lastActionUsed = nil;
    SuperMacroFrame_SetAccountMacros();
    SM_MACRO_ICON = SM_LoadMacroIcons();
    if ( not Print ) then Print = Printd; end

    SuperMacroFrame:SetMovable(true)
    SuperMacroFrame:EnableMouse(true)
    SuperMacroFrame:RegisterForDrag("LeftButton")
    SuperMacroFrame:SetScript("OnDragStart", OnDragStart)
    SuperMacroFrame:SetScript("OnDragStop", OnDragStop)

    if ( UISpecialFrames ) then
        local hasSpecial = nil;
        for _, frameName in ipairs(UISpecialFrames) do
            if ( frameName == "SuperMacroFrame" ) then hasSpecial = 1; break; end
        end
        if ( not hasSpecial ) then table.insert(UISpecialFrames, "SuperMacroFrame"); end
    end
    if ( SpellBookFrame and SpellBookFrame.HookScript and not SuperMacroFrame.spellBookHooked ) then
        SuperMacroFrame.spellBookHooked = 1;
        SpellBookFrame:HookScript("OnShow", function()
            if ( C_Timer and C_Timer.After ) then
                C_Timer.After(0, SM_AdjustMainFrameForSpellBook);
            else
                SM_AdjustMainFrameForSpellBook();
            end
        end);
    end

    if SM_VARS.tabShown == "regular" then
        SuperMacroDeleteButton:Show()
        SuperMacroSaveButton:Show()
        SuperMacroDeleteSuperButton:Hide()
        SuperMacroSaveSuperButton:Hide()
        SuperMacroNewSuperButton:Hide()
        SuperMacroExitButton:Show()
        if ( SuperMacroExitSuperButton ) then SuperMacroExitSuperButton:Hide() end
    else
        SuperMacroDeleteButton:Hide()
        SuperMacroSaveButton:Hide()
        SuperMacroDeleteSuperButton:Show()
        SuperMacroSaveSuperButton:Show()
        SuperMacroNewSuperButton:Show()
        SuperMacroExitButton:Hide()
        if ( SuperMacroExitSuperButton ) then SuperMacroExitSuperButton:Show() end
    end
end

function SuperMacroFrame_OnShow()
    SuperMacroFrame_Update();
    SM_PlaySound("igCharacterInfoOpen");

    if ( SuperMacroUpdateExtendSelection ) then
        SuperMacroUpdateExtendSelection()
    end
    if ( SuperMacroApplyExtendVisibility ) then
        SuperMacroApplyExtendVisibility()
    end
end

function SuperMacroFrame_SaveCurrentText()
    if ( SM_VARS.tabShown == "super" ) then
        SuperMacroFrame_SaveSuperMacro();
    else
        SuperMacroFrame_SaveMacro();
    end
end

function SuperMacroFrame_OnHide()

    SuperMacroFrameText:ClearFocus();
    SuperMacroFrameSuperText:ClearFocus();
    SuperMacroFrameExtendText:ClearFocus();

    SuperMacroPopupFrame:Hide();
    SuperMacroOptionsFrame:Hide();

    if ColorPickerFrame:IsVisible() then
        ColorPickerFrame:Hide();
    end

    SuperMacroFrame_SaveCurrentText();
    SM_PlaySound("igCharacterInfoClose");
    SuperMacroRunAllExtend()
end

function SuperMacroFrame_SetAccountMacros()
    local numAccountMacros, numCharacterMacros = GetNumMacros();
    local first = SM_RealMacroIndex(1);
    if ( first ) then
        SuperMacroFrame_SelectMacro(first);
    else
        SuperMacroFrame_SetCharacterMacros();
    end
end

function SuperMacroFrame_SetCharacterMacros()
    local first = SM_RealMacroIndex(MAX_MACROS+1);
    if ( first ) then
        SuperMacroFrame_SelectMacro(first);
    else
        SuperMacroFrame_SelectMacro(nil);
    end
end

local function SuperMacroClearSlots(prefix, count)
    for i = 1, count do
        local btn = getglobal(prefix .. i);
        if ( btn ) then
            if ( btn.SetChecked ) then pcall(btn.SetChecked, btn, 0) end
            if ( btn.Hide ) then pcall(btn.Hide, btn) end
        end
        local idText = getglobal(prefix .. i .. "ID");
        if ( idText and idText.SetText ) then idText:SetText(""); end
        local nameText = getglobal(prefix .. i .. "Name");
        if ( nameText and nameText.SetText ) then nameText:SetText(""); end
        local iconTex = getglobal(prefix .. i .. "Icon");
        if ( iconTex and iconTex.SetTexture ) then iconTex:SetTexture(""); end
    end
end

local function SuperMacroShowSlots(prefix, count)
    for i = 1, count do
        local btn = getglobal(prefix .. i);
        if ( btn and btn.Show ) then pcall(btn.Show, btn) end
    end
end

function SuperMacroFrame_ShowFrame( tab )
    if ( tab~="regular" ) then
        if ( SuperMacroFrameRegularFrame:IsShown() ) then
            SuperMacroFrameRegularFrame:Hide();
            SuperMacroClearSlots("SuperMacroButton", 36);
            if ( SuperMacroFrameSelectedMacroButtonIcon ) then
                SuperMacroFrameSelectedMacroButtonIcon:SetTexture("");
            end
        end
    else
        SuperMacroFrameRegularFrame:Show();
        SuperMacroShowSlots("SuperMacroButton", 36);
    end
    if ( tab~="super" ) then
        if ( SuperMacroFrameSuperFrame:IsShown() ) then
            SuperMacroFrameSuperFrame:Hide();
            SuperMacroClearSlots("SuperMacroSuperButton", 60);
            if ( SuperMacroFrameSelectedMacroSuperButtonIcon ) then
                SuperMacroFrameSelectedMacroSuperButtonIcon:SetTexture("");
            end
        end
    else
        SuperMacroEnsureOrdered();
        SuperMacroFrameSuperFrame:Show();
        SuperMacroShowSlots("SuperMacroSuperButton", 60);
    end

    if tab == "regular" then
        SuperMacroDeleteButton:Show()
        SuperMacroSaveButton:Show()
        SuperMacroDeleteSuperButton:Hide()
        SuperMacroSaveSuperButton:Hide()
        SuperMacroNewSuperButton:Hide()
        SuperMacroNewAccountButton:Show()
        SuperMacroNewCharacterButton:Show()
        SuperMacroExitButton:Show()
        if ( SuperMacroExitSuperButton ) then SuperMacroExitSuperButton:Hide() end
    else
        SuperMacroDeleteButton:Hide()
        SuperMacroSaveButton:Hide()
        SuperMacroDeleteSuperButton:Show()
        SuperMacroSaveSuperButton:Show()
        SuperMacroNewSuperButton:Show()
        SuperMacroNewAccountButton:Hide()
        SuperMacroNewCharacterButton:Hide()
        SuperMacroExitButton:Hide()
        if ( SuperMacroExitSuperButton ) then SuperMacroExitSuperButton:Show() end
    end

    SuperMacroUpdateConfig()
end

function SuperMacroFrame_Update()
    if ( SuperMacroFrame_IsDragging and SuperMacroFrame_IsDragging() ) then
        SuperMacroFrame.needsUpdateAfterDrag = 1;
        return;
    end

    if ( SM_VARS.tabShown=="regular" ) then
        SuperMacroFrame_ShowFrame("regular");
        local numMacros;
        local numAccountMacros, numCharacterMacros = GetNumMacros();
        local totalRegularMacros = numAccountMacros + numCharacterMacros;
        local macroButton, macroIcon, macroName;
        local name, texture, body, isLocal;
        local selectedName, selectedBody, selectedIcon;

        if ( totalRegularMacros > 0 and ( not SuperMacroFrame.selectedMacro or not GetMacroInfo(SuperMacroFrame.selectedMacro, "name") ) ) then
            if ( numAccountMacros > 0 and SM_RealMacroIndex(1) ) then
                SuperMacroFrame_SelectMacro(SM_RealMacroIndex(1));
            elseif ( numCharacterMacros > 0 and SM_RealMacroIndex(MAX_MACROS+1) ) then
                SuperMacroFrame_SelectMacro(SM_RealMacroIndex(MAX_MACROS+1));
            end
        end

        if ( SuperMacroPopupFrame:IsVisible() ) then
            SuperMacroEditButton:Disable();
            SuperMacroDeleteButton:Disable();
            SuperMacroSaveButton:Disable();
        else
            SuperMacroEditButton:Enable();
            SuperMacroDeleteButton:Enable();
            SuperMacroSaveButton:Enable();
        end

        if ( not SuperMacroFrame.selectedMacro or totalRegularMacros==0 ) then
            SuperMacroDeleteButton:Disable();
            SuperMacroEditButton:Disable();
            SuperMacroSaveButton:Disable();
            SuperMacroFrameSelectedMacroName:SetText('');
            SuperMacroFrameText:SetText('');
            SuperMacroFrameSelectedMacroButtonIcon:SetTexture('');
        end

        local accountSlots, characterSlots = SM_GetRegularMacroIndexLists();
        for j=0, MAX_MACROS, MAX_MACROS do
            if ( j == 0 ) then numMacros = #accountSlots; else numMacros = #characterSlots; end
            for i=1, MAX_MACROS do
                local slotID = i+j;
                local macroID = SM_RealMacroIndex(slotID);
                getglobal("SuperMacroButton"..slotID.."ID"):SetText(slotID);
                macroButton = getglobal("SuperMacroButton"..slotID);
                macroIcon = getglobal("SuperMacroButton"..slotID.."Icon");
                macroName = getglobal("SuperMacroButton"..slotID.."Name");

                local hiddenCarrier = macroID and SM_IsCarrierMacro and SM_IsCarrierMacro(GetMacroInfo(macroID, "name"));
                if ( macroID and not hiddenCarrier ) then
                    name, texture, body, isLocal = GetMacroInfo(macroID);
                    macroButton:SetID(macroID);
                    macroIcon:SetTexture(SM_ResolveMacroIcon(texture));
                    macroName:SetText(name);
                    macroButton:Enable();

                    if ( macroID == SuperMacroFrame.selectedMacro ) then
                        macroButton:SetChecked(1);
                        SuperMacroFrameSelectedMacroName:SetText(name);
                        SuperMacroFrameText:SetText(body or "");
                        SuperMacroFrameSelectedMacroButton:SetID(macroID);
                        SuperMacroFrameSelectedMacroButtonIcon:SetTexture(SM_ResolveMacroIcon(texture));
                    else
                        macroButton:SetChecked(0);
                    end
                else
                    macroButton:SetID(0);
                    macroButton:SetChecked(0);
                    macroIcon:SetTexture("");
                    macroName:SetText("");
                    macroButton:Disable();
                end
            end
        end

        if ( numAccountMacros == MAX_MACROS ) then
            SuperMacroNewAccountButton:Disable();
        else
            SuperMacroNewAccountButton:Enable();
        end
        if ( numCharacterMacros == MAX_MACROS ) then
            SuperMacroNewCharacterButton:Disable();
        else
            SuperMacroNewCharacterButton:Enable();
        end
    end

    if ( SM_VARS.tabShown=="super" ) then
        SuperMacroFrame_ShowFrame("super");
        local numMacros=SM_SUPER_SIZE or GetNumSuperMacros();
        local macroButton, macroIcon, macroName;
        local name, texture, body;

        if ( numMacros > 0 and ( not SuperMacroFrame.selectedSuper or not GetOrderedSuperMacroInfo(SuperMacroFrame.selectedSuper) ) ) then
            SuperMacroFrame_SelectSuperMacro(1);
        end

        if ( SuperMacroPopupFrame:IsVisible() ) then
            SuperMacroNewSuperButton:Disable();
            SuperMacroSaveSuperButton:Disable();
            SuperMacroDeleteSuperButton:Disable();
            SuperMacroEditButton:Disable();
        else
            SuperMacroNewSuperButton:Enable();
            SuperMacroSaveSuperButton:Enable();
            SuperMacroDeleteSuperButton:Enable();
            SuperMacroEditButton:Enable();
        end

        if ( not SuperMacroFrame.selectedSuper or GetNumSuperMacros()==0) then
            SuperMacroSaveSuperButton:Disable();
            SuperMacroDeleteSuperButton:Disable();
            SuperMacroEditButton:Disable();
            SuperMacroFrameSelectedMacroName:SetText('');
            SuperMacroFrameSuperText:SetText('');
            SuperMacroFrameSelectedMacroSuperButtonIcon:SetTexture('');
        end

        local offset=FauxScrollFrame_GetOffset(SuperMacroFrameSuperScrollFrame);
        local firstmacro = offset*MACRO_COLUMNS+1;
        local lastmacro = firstmacro + MACRO_ROWS*MACRO_COLUMNS -1;

        for i=1, MACROS_SUPER_SHOWN do
            getglobal("SuperMacroSuperButton"..i.."ID"):SetText(firstmacro+i-1);
            macroButton = getglobal("SuperMacroSuperButton"..i);
            macroIcon = getglobal("SuperMacroSuperButton"..i.."Icon");
            macroName = getglobal("SuperMacroSuperButton"..i.."Name");
            local macroID = firstmacro+i-1;
            if ( macroID <= numMacros ) then
                name, texture, body = GetOrderedSuperMacroInfo(macroID);
                macroButton:SetID(macroID);
                macroIcon:SetTexture(SM_ResolveMacroIcon(texture));
                macroName:SetText(name);
                macroButton:Enable();
                if ( macroID == SuperMacroFrame.selectedSuper ) then
                    macroButton:SetChecked(1);
                    SuperMacroFrameSelectedMacroName:SetText(name);
                    SuperMacroFrameSuperText:SetText(body or "");
                    SuperMacroFrameSelectedMacroSuperButtonIcon:SetTexture(SM_ResolveMacroIcon(texture));
                else
                    macroButton:SetChecked(0);
                end
            else
                macroButton:SetChecked(0);
                macroIcon:SetTexture("");
                macroName:SetText("");
                macroButton:Disable();
            end
        end

        FauxScrollFrame_Update(SuperMacroFrameSuperScrollFrame, ceil(numMacros/20), MACRO_ROWS, MACRO_ROW_HEIGHT );
    end
end

function SuperMacroFrame_AddMacroLine(line)
    if ( SuperMacroFrameText:IsVisible() ) then
        local currentText = SuperMacroFrameText:GetText() or "";
        SuperMacroFrameText:SetText(currentText..line);
    end
end

function SuperMacroButton_OnClick( button, self )
    local id=(self or this):GetID();
    SuperMacroFrame_SaveMacro();
    SuperMacroFrame_SelectMacro(id);
    SuperMacroFrame_Update();
    SuperMacroPopupFrame:Hide();
    SuperMacroFrameText:ClearFocus();
    if ( button=="RightButton" ) then
        SuperMacro_RunMacro(id);
    end
    SuperMacroSelectExtend(SuperMacroFrameSelectedMacroName:GetText())
end

function SuperMacroSuperButton_OnClick( button, self )
    local id = (self or this):GetID()
    SuperMacroFrame_SaveSuperMacro()
    SuperMacroFrame_SelectSuperMacro(id)
    SuperMacroFrame_Update()
    SuperMacroPopupFrame:Hide()
    SuperMacroFrameSuperText:ClearFocus()
    if ( button == "RightButton" ) then
        RunSuperMacro(id)
    end
    SuperMacroSelectExtend(SuperMacroFrameSelectedMacroName:GetText())
end

function SuperMacroFrame_SelectSuperMacro(id)
    SuperMacroFrame.selectedSuper = id;
end

function SuperMacroFrame_SelectMacro(id)
    SuperMacroFrame.selectedMacro = id;
end

function SuperMacroNewAccountButton_OnClick()
    SuperMacroFrame_SaveMacro();
    SuperMacroPopupFrame.mode = "newaccount";
    SuperMacroPopupFrame:Show();
end

function SuperMacroNewCharacterButton_OnClick()
    SuperMacroFrame_SaveMacro();
    SuperMacroPopupFrame.mode = "newcharacter";
    SuperMacroPopupFrame:Show();
end

function SuperMacroNewSuperButton_OnClick()
    SuperMacroFrame_SaveSuperMacro();
    SuperMacroPopupFrame.mode = "newsuper";
    SuperMacroPopupFrame:Show();
end

function SuperMacroEditButton_OnClick()
    SuperMacroFrame_SaveCurrentText();
    SuperMacroPopupFrame.mode = "edit";
    SuperMacroPopupFrame.oldname=SuperMacroFrameSelectedMacroName:GetText();
    SuperMacroPopupFrame:Show();
end

function SuperMacroFrame_HideDetails()
    SuperMacroEditButton:Hide();
    SuperMacroFrameCharLimitText:Hide();
    SuperMacroFrameText:Hide();
    SuperMacroFrameSelectedMacroName:Hide();
    SuperMacroFrameSelectedMacroBackground:Hide();
    SuperMacroFrameSelectedMacroButton:Hide();
end

function SuperMacroFrame_ShowDetails()
    SuperMacroEditButton:Show();
    SuperMacroFrameCharLimitText:Show();
    SuperMacroFrameEnterMacroText:Show();
    SuperMacroFrameText:Show();
    SuperMacroFrameSelectedMacroName:Show();
    SuperMacroFrameSelectedMacroBackground:Show();
    SuperMacroFrameSelectedMacroButton:Show();
end

function SuperMacroPopupFrame_OnShow()
    local this = SuperMacroPopupFrame;

    if ( not this.savedLeft or not this.savedTop ) then
        local mainLeft = SuperMacroFrame:GetLeft() or 0;
        local mainTop = SuperMacroFrame:GetTop() or 0;
        local mainWidth = SuperMacroFrame:GetWidth() or 590;
        if ( mainWidth > 800 ) then
            this.savedLeft = mainLeft + mainWidth - 60 - this:GetWidth();
            this.savedTop = mainTop - 10;
        else
            this.savedLeft = mainLeft + mainWidth - 40;
            this.savedTop = mainTop - 40;
        end
    end
    this:ClearAllPoints();
    this:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", this.savedLeft, this.savedTop);
    this.selectedTexture = nil;
    if ( this.mode == "newaccount" or this.mode == "newcharacter" ) then
        SuperMacroPopupEditBox:SetText("");
        SuperMacroFrameText:Hide();
        SuperMacroFrameSelectedMacroButtonIcon:SetTexture("");
    elseif ( this.mode == "newsuper" ) then
        SuperMacroPopupEditBox:SetText("");
        SuperMacroFrameSuperText:Hide();
        SuperMacroFrameSelectedMacroSuperButtonIcon:SetTexture("");
    elseif ( this.mode == "edit" ) then

        local name, texture;
        if ( SM_VARS.tabShown=="regular" ) then
            name, texture = GetMacroInfo(SuperMacroFrame.selectedMacro);
            SuperMacroFrameSelectedMacroButtonIcon:SetTexture(SM_ResolveMacroIcon(texture) or "");
        elseif ( SM_VARS.tabShown=="super" ) then
            name, texture = GetOrderedSuperMacroInfo(SuperMacroFrame.selectedSuper);
            SuperMacroFrameSelectedMacroSuperButtonIcon:SetTexture(SM_ResolveMacroIcon(texture) or "");
        end
        SuperMacroPopupEditBox:SetText(name or "");
        SuperMacroSetPopupTexture(texture);
    end
    if ( this.mode ~= "edit" ) then
        SuperMacroPopupFrame.selectedIcon = nil;
    end
    SuperMacroFrameText:ClearFocus();
    SuperMacroFrameSuperText:ClearFocus();
    SuperMacroPopupEditBox:SetFocus();
    SM_PlaySound("igCharacterInfoOpen");
    SuperMacroPopupFrame_Update();
    SuperMacroPopupOkayButton_Update();
    SuperMacroFrame_Update();

    SuperMacroEditButton:Disable();
    SuperMacroDeleteButton:Disable();
    SuperMacroNewAccountButton:Disable();
    SuperMacroNewCharacterButton:Disable();
end

function SuperMacroPopupFrame_OnHide()
    local this = SuperMacroPopupFrame;
    SM_PlaySound("igCharacterInfoClose");
    if ( this.mode == "newaccount" or this.mode == "newcharacter" ) then
        SuperMacroFrameText:Show();
        SuperMacroFrameText:SetFocus();
    elseif ( this.mode == "newsuper" ) then
        SuperMacroFrameSuperText:Show();
        SuperMacroFrameSuperText:SetFocus();
    end
    SuperMacroEditButton:Enable();
    SuperMacroDeleteButton:Enable();
    local numAccountMacros, numCharacterMacros = GetNumMacros();
    if ( numAccountMacros < MAX_MACROS ) then SuperMacroNewAccountButton:Enable(); end
    if ( numCharacterMacros < MAX_MACROS ) then SuperMacroNewCharacterButton:Enable(); end

    SuperMacroFrame_Update();
end

function SuperMacroPopupFrame_Update()
    local numMacroIcons = getn(SM_GetMacroIconList());
    local macroPopupOffset = FauxScrollFrame_GetOffset(SuperMacroPopupScrollFrame);
    local MAX_SHOWN = 30;
    local NUM_PER_ROW = 5;

    for i = 1, MAX_SHOWN do
        local macroPopupButton = getglobal("SuperMacroPopupButton" .. i);
        local macroPopupIcon = getglobal("SuperMacroPopupButton" .. i .. "Icon");
        local index = (macroPopupOffset * NUM_PER_ROW) + i;

        if index <= numMacroIcons then
            macroPopupIcon:SetTexture(SM_ResolveMacroIcon(SM_GetMacroIconList()[index]));
            macroPopupButton:Show();
        else
            macroPopupIcon:SetTexture("");
            macroPopupButton:Hide();
        end

        if index == SuperMacroPopupFrame.selectedIcon then
            macroPopupButton:SetChecked(1);
        else
            macroPopupButton:SetChecked(nil);
        end
    end

    local totalRows = math.ceil(numMacroIcons / NUM_PER_ROW);
    FauxScrollFrame_Update(SuperMacroPopupScrollFrame, totalRows, NUM_ICON_ROWS, MACRO_ICON_ROW_HEIGHT);
end

function SuperMacroPopupOkayButton_Update()
    if ( (strlen(SuperMacroPopupEditBox:GetText()) > 0) and ( SuperMacroPopupFrame.selectedIcon or SuperMacroPopupFrame.selectedTexture ) ) then
        SuperMacroPopupOkayButton:Enable();
    else
        SuperMacroPopupOkayButton:Disable();
    end
    if ( SuperMacroPopupFrame.mode == "edit" and (strlen(SuperMacroPopupEditBox:GetText()) > 0) ) then
        SuperMacroPopupOkayButton:Enable();
    end
end

function SuperMacroPopupButton_OnClick(self)
    SuperMacroPopupFrame.selectedIcon = (self or this):GetID() + (FauxScrollFrame_GetOffset(SuperMacroPopupScrollFrame) * NUM_ICONS_PER_ROW);
    SuperMacroPopupFrame.selectedTexture = SM_GetMacroIconInfo(SuperMacroPopupFrame.selectedIcon);
    if ( SM_VARS.tabShown=="regular" ) then
        SuperMacroFrameSelectedMacroButtonIcon:SetTexture( SM_ResolveMacroIcon(SuperMacroPopupFrame.selectedTexture) );
    elseif ( SM_VARS.tabShown=="super" ) then
        SuperMacroFrameSelectedMacroSuperButtonIcon:SetTexture( SM_ResolveMacroIcon(SuperMacroPopupFrame.selectedTexture) );
    end
    SuperMacroPopupOkayButton_Update();
    SuperMacroPopupFrame_Update();
end

function SuperMacroPopupOkayButton_OnClick()
    local index = 1;
    local texture = SuperMacroGetPopupTexture();
    local iconIndex = SuperMacroPopupFrame.selectedIcon or SuperMacroGetMacroIconIndex(texture) or 1;
    local macroname=SuperMacroPopupEditBox:GetText();
    local iconArg = texture or SM_GetMacroIconInfo(iconIndex);
    if ( SuperMacroPopupFrame.mode == "newaccount" ) then
        index = CreateMacro(macroname, iconArg, nil, false );
        SM_InvalidateRegularMacroIndexCache();
        SuperMacroFrame_SelectMacro(index);
    elseif ( SuperMacroPopupFrame.mode == "newcharacter" ) then
        index = CreateMacro(macroname, iconArg, nil, true );
        SM_InvalidateRegularMacroIndexCache();
        SuperMacroFrame_SelectMacro(index);
    elseif ( SuperMacroPopupFrame.mode == "newsuper" ) then
        index = CreateSuperMacro(macroname, texture, '');
        SuperMacroFrame_SelectSuperMacro(index);
        SuperMacroSelectExtend(macroname);
    elseif ( SuperMacroPopupFrame.mode == "edit" ) then
        if ( SM_VARS.tabShown=="regular" ) then
            if SuperMacroPopupFrame.oldname ~= macroname then
                SuperMacroCopyExtend(SuperMacroPopupFrame.oldname, macroname)
                if not SameMacroName() then
                    SuperMacroDeleteExtend(SuperMacroPopupFrame.oldname)
                end
            end

            texture = texture or GetMacroInfo(SuperMacroFrame.selectedMacro, "texture");
            index = EditMacro(SuperMacroFrame.selectedMacro, macroname, SM_GetIconArg(texture));
            if ( GetMacroIndexByName(SuperMacroPopupFrame.oldname)==0 ) then
                SM_UpdateActionSpell(SuperMacroPopupFrame.oldname, "regular", '');
            end
            SM_UpdateActionSpell(macroname, "regular", GetMacroInfo(index, "body"));
            SuperMacroFrame_SelectMacro(index);
        elseif ( SM_VARS.tabShown=="super" ) then
            local oldsuper=GetOrderedSuperMacroInfo(SuperMacroFrame.selectedSuper);
            if ( SM_SUPER[macroname] ) then
                macroname=SuperMacroPopupFrame.oldname;
            end
            texture = texture or GetSuperMacroInfo(oldsuper, "texture");
            index = EditSuperMacro(SuperMacroFrame.selectedSuper, macroname, texture);
            SuperMacroFrame_SelectSuperMacro(index);
            SuperMacro_UpdateAction(oldsuper, macroname);
        end
    end
    SuperMacroSelectExtend(macroname)
    SuperMacroPopupFrame:Hide();
    SuperMacroFrame_Update();
end

function SuperMacroOptionsButton_OnClick()
    SuperMacroFrame_SaveCurrentText();
    if ( SuperMacroOptionsFrame:IsVisible() ) then
        SuperMacroOptionsFrame:Hide()
    else
        SuperMacroOptionsFrame:Show()
    end
end

function SuperMacroFrame_SaveMacro()
    if ( SuperMacroFrame.textChanged and SuperMacroFrame.selectedMacro ) then
        EditMacro(SuperMacroFrame.selectedMacro, nil, nil, SuperMacroFrameText:GetText());
        SuperMacroFrame.textChanged = nil;
        SM_UpdateActionSpell( GetMacroInfo(SuperMacroFrame.selectedMacro, "name"), "regular", SuperMacroFrameText:GetText());
    end
end

function SuperMacroFrame_SaveSuperMacro()
    if ( SuperMacroFrame.textChanged and SuperMacroFrame.selectedSuper ) then

        local macroName = GetOrderedSuperMacroInfo(SuperMacroFrame.selectedSuper);
        local macroTexture = SuperMacroFrameSelectedMacroSuperButtonIcon:GetTexture();
        local macroBody = SuperMacroFrameSuperText:GetText();
        if ( not macroName ) then
            SuperMacroFrame.textChanged = nil;
            return;
        end
        SM_SUPER[macroName] = {macroName,macroTexture,macroBody};
        SuperMacroFrame.textChanged = nil;
        SM_UpdateActionSpell(macroName, "super", macroBody);
    end
end

function SuperMacroFrame_OnEvent(event)

    if ( event=="TRADE_SKILL_SHOW") then
        if ( not old_SM_TradeSkillSkillButton_OnClick) then
            old_SM_TradeSkillSkillButton_OnClick = TradeSkillSkillButton_OnClick;
            TradeSkillSkillButton_OnClick = SM_TradeSkillSkillButton_OnClick;
            SM_TradeSkillItem_OnClick();
        end
    end
    if ( event=="CRAFT_SHOW") then
        if ( not old_SM_CraftButton_OnClick) then
            old_SM_CraftButton_OnClick = CraftButton_OnClick;
            CraftButton_OnClick = SM_CraftButton_OnClick;
            SM_CraftItem_OnClick();
        end
    end

    if ( event=="VARIABLES_LOADED" ) then
        SuperMacroEnsureSavedTables();

        if ( not SM_VARS.smDefaults33 ) then
            SM_VARS.smDefaults33 = 1;
            SM_VARS.hideAction = 1;
            SM_VARS.macroTip1 = 1;
            SM_VARS.minimap = 1;
            SM_VARS.replaceIcon = 1;
            SM_VARS.checkCooldown = 1;
            SM_VARS.showMenu = 1;
            SM_VARS.smbarDebug = 0;
        end
        SM_VARS.macroTip2 = 0;
        SM_VARS.printColor = SuperMacroCopyColor(SM_VARS.printColor);
        if ( SM_VARS.hideAction == nil ) then SM_VARS.hideAction = 1; end
        if ( SM_VARS.macroTip1 == nil ) then SM_VARS.macroTip1 = 1; end
        if ( SM_VARS.minimap == nil ) then SM_VARS.minimap = 1; end
        if ( SM_VARS.showMenu == nil ) then SM_VARS.showMenu = 1; end
        if ( not SM_VARS.wordWrap ) then SM_VARS.wordWrap = 0; end
        if ( SM_VARS.replaceIcon == nil ) then SM_VARS.replaceIcon = 1; end
        if ( SM_VARS.checkCooldown == nil ) then SM_VARS.checkCooldown = 1; end
        if ( not SM_VARS.tabShown ) then SM_VARS.tabShown = "regular"; end
        if ( not SM_VARS.monoFont ) then SM_VARS.monoFont = 0; end
        if ( not SM_VARS.windowWidth ) then SM_VARS.windowWidth = 800; end
        if ( not SM_VARS.windowHeight ) then
            SM_VARS.windowHeight = 600;
        elseif ( SM_VARS.windowHeight < 600 ) then
            SM_VARS.windowHeight = 600;
        end
        if ( not SM_VARS.editBoxFontSize ) then SM_VARS.editBoxFontSize = 12; end
        if ( SM_VARS.smbarDebug == nil ) then SM_VARS.smbarDebug = 0; end

        if ( SM_VARS.tabShown=="regular" ) then
            SuperMacroFrame.selectedTab = 1;
            PanelTemplates_UpdateTabs(SuperMacroFrame);
        elseif ( SM_VARS.tabShown=="super" ) then
            SuperMacroFrame.selectedTab = 2;
            PanelTemplates_UpdateTabs(SuperMacroFrame);
        end

        HideActionText();
        ToggleSMMinimap();
        createMenuButton();

        ToggleSMMenu();
        ToggleSMWordWrap();
        if ( SuperMacroInitExtend ) then
            SuperMacroInitExtend()
        end

        SuperMacroEnsureOrdered();
        local player = SuperMacroGetPlayerKey();
        if ( type(SM_ACTION_SUPER[player]) ~= "table" ) then
            SM_ACTION_SUPER[player] = {};
        end
        SM_ACTION = SM_ACTION_SUPER[player];
        SM_UpdateActionSpell();

        if (ReplaceAlias and ASFOptions and ASFOptions.aliasOn) then
            SM_InsertAliasFunction(ReplaceAlias);
        end

        if (CA_ParseMessage and ReplaceAlias) then
            SM_InsertAliasFunction(ReplaceAlias, -1);
        end

        SuperMacroInitFrames()
        if ( SuperMacroApplyExtendVisibility ) then
            SuperMacroApplyExtendVisibility()
        end
    end

    if ( event=="PLAYER_ENTERING_WORLD" ) then
        SM_UpdateActionSpell();
        createMenuButton();
        if ( SM_MigrateSuperActions ) then pcall(SM_MigrateSuperActions); end
        if ( SM_SweepSuperCarriers ) then pcall(SM_SweepSuperCarriers); end
    end
end

function SuperMacro_RunMacro(index)
    if ( SuperMacroFrame_SaveMacro ) then SuperMacroFrame_SaveMacro(); end
    if ( MacroFrame_SaveMacro ) then MacroFrame_SaveMacro(); end
    local body;
    if ( type(index) == "number" ) then
        body = GetMacroInfo(index, "body");
    elseif ( type(index) == "string" ) then
        body = GetMacroInfo(GetMacroIndexByName(index),"body");
    end
    if ( not body ) then return; end

    local __chatbox = SM_GetChatEditBox(); if ( __chatbox and __chatbox:IsVisible() ) then ChatEdit_OnEscapePressed(__chatbox); end

    body = SM_ReplaceAlias(body);

    while ( strlen(body)>0 ) do
        local block, line;
        body, block, line = FindBlock(body);
        if ( block ) then
            RunScript(block);
        else
            RunLine(line);
        end
    end
end

function RunMacro(index) return SuperMacro_RunMacro(index) end
Macro = SuperMacro_RunMacro;

function RunSuperMacro(index)
    if ( SuperMacroFrame_SaveSuperMacro ) then SuperMacroFrame_SaveSuperMacro(); end
    local _,body=nil;
    if ( type(index)=="number") then
        _,_,body = GetOrderedSuperMacroInfo(index);
    elseif ( type(index) == "string" ) then
        body = GetSuperMacroInfo(index,"body");
    end
    if ( not body ) then return; end

    local __chatbox = SM_GetChatEditBox(); if ( __chatbox and __chatbox:IsVisible() ) then ChatEdit_OnEscapePressed(__chatbox); end

    body = SM_ReplaceAlias(body);

    while ( strlen(body)>0 ) do
        local block, line;
        body, block, line = FindBlock(body);
        if ( block ) then
            RunScript(block);
        else
            RunLine(line);
        end
    end
end

function FindBlock(body)
    local a,b,block = strfind(body,"^/script (%-%-%-%-%[%[.-%-%-%-%-%]%])[\n]*");
    if ( block ) then
        body = strsub(body,b+1);
        return body, block;
    end
    local a,b,line = strfind(body,"^([^\n]*)[\n]*");
    if ( line ) then
        body = strsub(body,b+1);
        return body, nil, line;
    end
end

function RunBody(text)
    local body = text;
    for w in string.gfind(body, "[^\n]+") do
        RunLine(w);
    end
end
local dispatch = AceLibrary("KuBa-SlashDispatch-1.0")

function SM_GetChatEditBox()
    local candidates = {}
    if ( DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox ) then
        candidates[1] = DEFAULT_CHAT_FRAME.editBox
    end
    candidates[2] = ChatFrame1EditBox
    candidates[3] = ChatFrameEditBox
    for i = 1, 3 do
        local box = candidates[i]
        if ( box and type(box.SetText) == "function" ) then return box end
    end
    return nil
end

function SM_TrySP_Cast(text)
    local sp = rawget(_G, "SP")
    if ( not sp or type(sp.CastSpellByName) ~= "function" ) then return false end
    local cmd, rest = string.match(text, "^/(%w+)%s+(.+)$")
    if ( not cmd ) then return false end
    cmd = string.lower(cmd)
    if ( cmd ~= "cast" and cmd ~= "spell" ) then return false end
    rest = strtrim(rest or "")

    if ( rest == "" or string.find(rest, "%[") or string.find(rest, ";") ) then return false end
    local target = string.match(rest, "^([^;]+)")
    target = strtrim(target or "")
    if ( target == "" ) then return false end
    local ok = pcall(sp.CastSpellByName, target)
    return ok and true or false
end

function RunLine(text)
    if ( not text ) then return; end

    text = SM_ReplaceAlias(text, -1)
    text = strtrim(text or "")
    if text == "" then

    elseif string.find(text, "^/script ") then
        RunScript(gsub(text, "^/script ", ""))
    elseif string.sub(text, 1, 1) == "#" then

    elseif string.sub(text, 1, 1) == "/" then

        if ( SM_TrySP_Cast(text) ) then return; end

        if dispatch then
            dispatch:Execute(text)
        elseif type(RunMacroText) == "function" then

            pcall(RunMacroText, text)
        else

            local box = SM_GetChatEditBox()
            if ( box ) then box:SetText(text); ChatEdit_SendText(box) end
        end
    else

        text = gsub(text, "\n", "")
        local box = SM_GetChatEditBox()
        if ( box ) then box:SetText(text); ChatEdit_SendText(box) end
    end
end

function SM_ReplaceAlias(body, after)
    local size, step;
    if ( after==-1 ) then size, step = SM_AliasFunctions.low, -1;
    else size, step = SM_AliasFunctions.high, 1; end
    for i=step, size, step do
        body = SM_AliasFunctions[i](body);
    end
    return body;
end

function SM_InsertAliasFunction(func, pos)
    if ( pos==-1 ) then
        SM_AliasFunctions.low = SM_AliasFunctions.low - 1;
        SM_AliasFunctions[SM_AliasFunctions.low]=func;
        return SM_AliasFunctions.low;
    else
        SM_AliasFunctions.high = SM_AliasFunctions.high + 1;
        SM_AliasFunctions[SM_AliasFunctions.high]=func;
        return SM_AliasFunctions.high;
    end
end

function SM_FindSpell(spell)
    local s = gsub(spell, "%s*(.*)%s*%(.*","%1");
    local r = "";
    local num = tonumber(gsub( spell, "%D*(%d+)%D*", "%1"),10);

    if ( string.find(spell, "%(%s*[Rr]acial")) then r = "racial"
    elseif ( string.find(spell, "%(%s*[Ss]ummon")) then r = "summon"
    elseif ( string.find(spell, "%(%s*[Aa]pprentice")) then r = "apprentice"
    elseif ( string.find(spell, "%(%s*[Jj]ourneyman")) then r = "journeyman"
    elseif ( string.find(spell, "%(%s*[Ee]xpert")) then r = "expert"
    elseif ( string.find(spell, "%(%s*[Aa]rtisan")) then r = "artisan"
    elseif ( string.find(spell, "%(%s*[Mm]aster")) then r = "master"
    elseif ( string.find(spell, "%(%s*[Mm]inor")) then s=s.."(Minor)"
    elseif ( string.find(spell, "%(%s*[Ll]esser")) then s=s.."(Lesser)"
    elseif ( string.find(spell, "%(%s*[Gg]reater")) then s=s.."(Greater)"
    elseif ( string.find(spell, "%(%s*[Ff]eral")) then s=s.."(Feral)"
    end
    if ( string.find(spell, "[Rr]ank%s*%d+") and num and num > 0) then
        r = gsub(spell, ".*%(.*[Rr]ank%s*(%d+).*", "Rank "..num);
    end
    return FindSpell(s,r);
end

function FindSpell(spell, rank)
    local i = 1;
    local booktype = { "spell", "pet" };
    local s,r;
    local ys, yr;
    for k, book in ipairs(booktype) do
        while spell do
            s, r = GetSpellName(i,book);
            if ( not s ) then i = 1; break; end
            if ( string.lower(s) == string.lower(spell)) then ys=true; end
            if ( (r == rank) or (r and rank and string.lower(r) == string.lower(rank))) then yr=true; end
            if ( rank=='' and ys and (not GetSpellName(i+1, book) or string.lower(GetSpellName(i+1, book)) ~= string.lower(spell) )) then
                yr = true;
            end
            if ( ys and yr ) then return i,book; end
            i=i+1; ys = nil; yr = nil;
        end
    end
    return;
end

function SuperMacroDeleteButton_OnClick()
    local macro = GetMacroInfo(SuperMacroFrame.selectedMacro, "name");
    if not SameMacroName() then
        SuperMacroDeleteExtend(macro);
    end
    SM_UpdateActionSpell(macro, "regular", nil);
    local deletedIndex = SuperMacroFrame.selectedMacro;
    DeleteMacro(SuperMacroFrame.selectedMacro);
    SM_InvalidateRegularMacroIndexCache();
    SuperMacroSelectNearestRegularMacro(deletedIndex);
    SuperMacroFrame_Update();
    SuperMacroFrameText:ClearFocus();
    SuperMacroSelectExtend(GetMacroInfo(SuperMacroFrame.selectedMacro, "name"))
end

function SuperMacroDeleteSuperButton_OnClick()
    DeleteSuperMacro(SuperMacroFrame.selectedSuper)
    SuperMacroFrame_Update()
    SuperMacroFrameSuperText:ClearFocus()
    if ( SuperMacroUpdateExtendSelection ) then SuperMacroUpdateExtendSelection() end
end

function SameMacroName(macroindex)
    if ( not macroindex and SuperMacroFrame.selectedMacro ) then
        macroindex = SuperMacroFrame.selectedMacro;
    else
        return;
    end
    local macro = GetMacroInfo(macroindex, "name");
    local account, character = SM_GetRegularMacroIndexLists();
    local all = {};
    for _, idx in ipairs(account) do all[#all+1] = idx; end
    for _, idx in ipairs(character) do all[#all+1] = idx; end
    for _, idx in ipairs(all) do
        if ( idx ~= macroindex and GetMacroInfo(idx, "name") == macro ) then
            return idx;
        end
    end
    return false;
end

function SelectedMacroName()
    return SuperMacroFrameSelectedMacroName:GetText();
end

local oldGetMacroInfo=GetMacroInfo;
function GetMacroInfo(index, code)
    if ( not index ) then return; end
    local a={};
    a.name,a.texture,a.body,a.islocal=oldGetMacroInfo(index);
    if (not code) then return a.name,a.texture,a.body,a.islocal;
    else return a[code]; end
end

function SetActionMacro( actionid , macro )
    local macroid = GetMacroIndexByName( macro )
    if ( macroid and macroid > 0 and actionid > 0 and actionid <= 120 ) then
        PickupAction( actionid );
        PickupMacro( macroid );
        PlaceAction ( actionid );
    end
end

function ToggleSMMinimap()
    if ( SM_VARS.minimap == 1 ) then SuperMacroMinimapButton:Show();
    else SuperMacroMinimapButton:Hide(); end
end

function SM_UpdateAction()
    local refreshedMacros = {}
    local function doUpdate(button)
        if ( button ) then
            local macroName = getglobal(button:GetName().."Name") and getglobal(button:GetName().."Name"):GetText()
            if ( macroName ) then
                local macroID = GetMacroIndexByName(macroName)
                if ( macroID and macroID > 0 and not refreshedMacros[macroID] ) then
                    local name, texture, body, isLocal = GetMacroInfo(macroID)
                    EditMacro(macroID, nil, nil, body, isLocal)
                    refreshedMacros[macroID] = 1
                end
            end
        end
    end
    for i=1,12 do
        doUpdate(getglobal("ActionButton"..i))
        doUpdate(getglobal("BonusActionButton"..i))
        doUpdate(getglobal("MultiBarBottomLeftButton"..i))
        doUpdate(getglobal("MultiBarBottomRightButton"..i))
        doUpdate(getglobal("MultiBarRightButton"..i))
        doUpdate(getglobal("MultiBarLeftButton"..i))
    end

    if ( FUActionButton1 ) then for i=1,72 do doUpdate(getglobal("FUActionButton"..i)) end end
    if ( DAB_ActionButton_1 ) then for i=1, 120 do doUpdate(getglobal("DAB_ActionButton_"..i)) end end
end

function GetNumSuperMacros()
    SuperMacroEnsureOrdered();
    return getn(SM_ORDERED);
end

function GetSuperMacroInfo( superName, code)
    if ( not superName or not SM_SUPER[superName] ) then return; end
    local a={}; a.name,a.texture,a.body=unpack(SM_SUPER[superName]);
    if (not code) then return a.name,a.texture,a.body;
    else return a[code]; end
end

function SortSuperMacroList()
    SuperMacroEnsureSavedTables();
    local a={};
    for n in pairs(SM_SUPER) do table.insert(a, n); end
    table.sort(a, SuperMacroSortNames);
    return a;
end

function GetOrderedSuperMacroInfo( id )
    SuperMacroEnsureOrdered();
    if ( not SM_SUPER[SM_ORDERED[id] ] ) then return; end
    return unpack(SM_SUPER[SM_ORDERED[id] ]);
end

function GetOrderedSuperMacro( name )
    SuperMacroEnsureOrdered();
    for i,v in pairs(SM_ORDERED) do if ( v==name ) then return i; end end
end

function CreateSuperMacro( name, texture, body )
    SuperMacroEnsureSavedTables();
    if ( not SM_SUPER[name] ) then SM_SUPER[name]={name, texture, body or ''}; end
    SM_UpdateActionSpell( name, "super", body);
    SuperMacroMarkOrderedDirty();
    SuperMacroEnsureOrdered();
    return GetOrderedSuperMacro(name);
end

function EditSuperMacro( id, name, texture)
    SuperMacroEnsureSavedTables();
    local oldMacro, oldTexture, oldBody=GetOrderedSuperMacroInfo(id);
    if ( oldMacro~=name ) then
        SM_SUPER[oldMacro]=nil;
        SM_UpdateActionSpell( oldMacro, "super", nil);
    end
    SM_SUPER[name]={ name, texture, oldBody};
    SM_UpdateActionSpell( name, "super", oldBody);
    SuperMacroMarkOrderedDirty();
    SuperMacroEnsureOrdered();
    return GetOrderedSuperMacro(name);
end

function DeleteSuperMacro( macro )
    SuperMacroEnsureSavedTables();
    local id=macro;
    if ( type(macro)=="number" ) then macro=GetOrderedSuperMacroInfo(macro);
    else id=GetOrderedSuperMacro(macro); end
    if ( not macro ) then return; end

    SM_UpdateActionSpell(macro, "super", nil);
    SuperMacro_UpdateAction(macro, nil);
    SM_SUPER[macro]=nil;
    -- 清掉动作条绑定/槽位映射/force 标记里对已删宏的引用
    if ( type(SM_ACTION_SUPER) == "table" ) then
        for pk, map in pairs(SM_ACTION_SUPER) do
            if ( type(map) == "table" ) then
                for pid, n in pairs(map) do
                    if ( n == macro ) then map[pid] = nil; end
                end
                if ( type(SM_VARS) == "table" and type(SM_VARS.smbarForce) == "table" and type(SM_VARS.smbarForce[pk]) == "table" ) then
                    local fm = SM_VARS.smbarForce[pk];
                    for pid in pairs(fm) do
                        if ( not map[pid] ) then fm[pid] = nil; end
                    end
                end
                if ( type(SM_VARS) == "table" and type(SM_VARS.smbarSlotBtn) == "table" and type(SM_VARS.smbarSlotBtn[pk]) == "table" ) then
                    local bm = SM_VARS.smbarSlotBtn[pk];
                    for pid in pairs(bm) do
                        if ( not map[pid] ) then bm[pid] = nil; end
                    end
                end
            end
        end
    end
    SuperMacroMarkOrderedDirty();
    SuperMacroEnsureOrdered();
    if ( SuperMacroBar and SuperMacroBar.Refresh ) then pcall(SuperMacroBar.Refresh); end
    if ( GetNumSuperMacros()==0 ) then id=nil;
    else id=id>1 and id-1 or 1; end
    SuperMacroFrame_SelectSuperMacro(id);
end

function SM_LoadMacroIcons()
    local icon={};
    local list = SM_GetMacroIconList();
    for i,texture in ipairs(list) do
        if ( texture ) then
            icon[texture]=i;
            if ( GetStringAfterLastSlash ) then
                local short = GetStringAfterLastSlash(texture);
                if ( short ) then icon[short] = i; end
            end
        end
    end
    return icon;
end

function SM_UpdateActionSpell( macroname, macrotype, body)
    if ( not macroname ) then

        SM_ACTION_SPELL.regular = {};
        SM_ACTION_SPELL.super = {};

        local account, character = SM_GetRegularMacroIndexLists();
        local all = {};
        for _, idx in ipairs(account) do all[#all+1] = idx; end
        for _, idx in ipairs(character) do all[#all+1] = idx; end
        for _, idx in ipairs(all) do
            local name, _, body = GetMacroInfo(idx);
            if ( name ) then
                SM_UpdateActionSpell(name, "regular", body);
            end
        end

        for i = 1, GetNumSuperMacros() do
            local name, _, body = GetOrderedSuperMacroInfo(i);
            if ( name ) then
                SM_UpdateActionSpell(name, "super", body);
            end
        end
        return;
    end
    if ( macrotype~="regular" and macrotype~="super" ) then
        macrotype = "regular";
    end
    SM_ACTION_SPELL[macrotype][macroname] = {};
    local id, book, texture, count, spell = FindFirstSpell(body);
    if ( id ) then
        SM_ACTION_SPELL[macrotype][macroname].type = "spell";
        spell = count;
    else
        id, book, texture, count, spell = FindFirstItem(body);
        if ( id ) then
            SM_ACTION_SPELL[macrotype][macroname].type = "item";
        end
    end
    if ( not id ) then
        SM_ACTION_SPELL[macrotype][macroname] = nil;
        return;
    end
    SM_ACTION_SPELL[macrotype][macroname].spell = spell;
    SM_ACTION_SPELL[macrotype][macroname].texture = texture;
end

function SM_GetActionSpell(macroname, macrotype)
    if ( macrotype and macrotype~="regular" ) then macrotype="super"; else macrotype="regular"; end
    if ( not SM_ACTION_SPELL[macrotype][macroname] ) then return nil; end
    local actiontype=SM_ACTION_SPELL[macrotype][macroname].type;
    local spell=SM_ACTION_SPELL[macrotype][macroname].spell;
    local texture=SM_ACTION_SPELL[macrotype][macroname].texture;
    return actiontype, spell, texture;
end
