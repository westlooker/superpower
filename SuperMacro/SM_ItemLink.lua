function SuperMacroFrame_InsertText(text)
    if ( SM_VARS.tabShown=="regular" ) then
        SuperMacroFrameText:Insert(text);
    elseif ( SM_VARS.tabShown=="super") then
        SuperMacroFrameSuperText:Insert(text);
    end
end

function SuperMacroFrame_InsertItemText(link)
    if ( not link ) then return end;

    if ( IsAltKeyDown() ) then
        SuperMacroFrame_InsertText(link);
        return 1;
    end

    if ( IsShiftKeyDown() ) then
        local item=ItemLinkToName(link);

        if ( IsControlKeyDown() ) then
            SuperMacroFrame_InsertText('"'..item..'"');
        else
            SuperMacroFrame_InsertText(item);
        end
        return 1;
    end
end

local function SM_InsertModifiedClickLink(link, button)
    if ( button and button ~= "LeftButton" ) then return; end
    if ( not SuperMacroFrame or not SuperMacroFrame:IsVisible() ) then return; end
    if ( not IsShiftKeyDown() and not IsAltKeyDown() ) then return; end

    local cb = SM_GetChatEditBox and SM_GetChatEditBox();
    if ( cb and cb:IsVisible() ) then return; end
    if ( link ) then SuperMacroFrame_InsertItemText(link); end
end

local function SM_HookModifiedClick(funcName, linkGetter)
    if ( not hooksecurefunc or type(getglobal(funcName)) ~= "function" ) then return; end
    hooksecurefunc(funcName, function(self, button)
        if ( not self ) then return; end
        SM_InsertModifiedClickLink(linkGetter(self), button);
    end);
end

SM_HookModifiedClick("ContainerFrameItemButton_OnModifiedClick", function(self)
    return GetContainerItemLink(self:GetParent():GetID(), self:GetID());
end);
SM_HookModifiedClick("PaperDollItemSlotButton_OnModifiedClick", function(self)
    return GetInventoryItemLink("player", self:GetID());
end);
SM_HookModifiedClick("BagSlotButton_OnModifiedClick", function(self)
    return GetInventoryItemLink("player", self:GetID());
end);

function SM_TradeSkillSkillButton_OnClick(self, button)

    old_SM_TradeSkillSkillButton_OnClick(self, button);
    local index = TradeSkillFrame.selectedSkill;
    local link = GetTradeSkillItemLink(index);
    if ( link ) then

        if ( SuperMacroFrame:IsVisible() and IsAltKeyDown() ) then
            if ( IsControlKeyDown() ) then

                for i=1, GetTradeSkillNumReagents(index) do
                    local link = GetTradeSkillReagentItemLink(index, i);
                    local reagentName, reagentTexture, reagentCount = GetTradeSkillReagentInfo( index, i);
                    if ( reagentCount and link ) then
                        SuperMacroFrame_InsertText(" "..reagentCount.."x"..link);
                    end
                end
            else

                SuperMacroFrame_InsertText(link);
            end
            return;
        end
        if ( SuperMacroFrame:IsVisible() and IsShiftKeyDown() ) then

            SuperMacroFrame_InsertItemText(link);
        end

        local __cb = SM_GetChatEditBox(); if ( __cb and __cb:IsVisible() and IsShiftKeyDown() ) then
            if ( IsControlKeyDown() ) then
                for i=1, GetTradeSkillNumReagents(index) do
                    local link = GetTradeSkillReagentItemLink(index, i);
                    local reagentName, reagentTexture, reagentCount = GetTradeSkillReagentInfo( index, i);
                    if ( reagentCount and link ) then
                        __cb:Insert(" "..reagentCount.."x"..link);
                    end
                end
            else
                __cb:Insert(link);
            end
            return;
        end
    end
end

function SM_CraftButton_OnClick(self, button)
    old_SM_CraftButton_OnClick(self, button);
    local index = GetCraftSelectionIndex();
    local link = GetCraftItemLink(index);
    if ( link ) then
        if ( SuperMacroFrame:IsVisible() and IsAltKeyDown() ) then
            if ( IsControlKeyDown() ) then
                for i=1, GetCraftNumReagents(index) do
                    local link = GetCraftReagentItemLink(index, i);
                    local reagentName, reagentTexture, reagentCount = GetCraftReagentInfo( index, i);
                    if ( reagentCount and link ) then
                        SuperMacroFrame_InsertText(" "..reagentCount.."x"..link);
                    end
                end
            else
                SuperMacroFrame_InsertText(link);
            end
            return;
        end
        if ( SuperMacroFrame:IsVisible() and IsShiftKeyDown() ) then
            SuperMacroFrame_InsertItemText(link);
        end
        local __cb = SM_GetChatEditBox(); if ( __cb and __cb:IsVisible() and IsShiftKeyDown() ) then
            if ( IsControlKeyDown() ) then
                for i=1, GetCraftNumReagents(index) do
                    local link = GetCraftReagentItemLink(index, i);
                    local reagentName, reagentTexture, reagentCount = GetCraftReagentInfo( index, i);
                    if ( reagentCount and link ) then
                        __cb:Insert(" "..reagentCount.."x"..link);
                    end
                end
            else
                __cb:Insert(link);
            end
            return;
        end
    end
end

function SM_TradeSkillItem_OnClick()
    local old_SM_TradeSkillReagent_OnClick = TradeSkillReagent1:GetScript("OnClick");
    for i=1, 8 do
        local item = getglobal("TradeSkillReagent"..i);
        item:SetScript("OnClick", function(self, button)
            if ( SuperMacroFrame:IsVisible()) then
                local link = GetTradeSkillReagentItemLink( TradeSkillFrame.selectedSkill, (self or this):GetID());
                if ( link ) then
                    SuperMacroFrame_InsertItemText(link);
                    return;
                end
            end
            if ( old_SM_TradeSkillReagent_OnClick ) then
                old_SM_TradeSkillReagent_OnClick(self, button);
            end
        end);
    end

    local old_SM_TradeSkillSkillIcon_OnClick = TradeSkillSkillIcon:GetScript("OnClick");
    TradeSkillSkillIcon:SetScript("OnClick", function(self, button)
        local index = TradeSkillFrame.selectedSkill;
        local link = GetTradeSkillItemLink(index);
        if ( link ) then
            if ( SuperMacroFrame:IsVisible() and IsAltKeyDown() ) then
                if ( IsControlKeyDown() ) then
                    for i=1, GetTradeSkillNumReagents(index) do
                        local link = GetTradeSkillReagentItemLink(index, i);
                        local reagentName, reagentTexture, reagentCount = GetTradeSkillReagentInfo( index, i);
                        if ( reagentCount and link ) then
                            SuperMacroFrame_InsertText(" "..reagentCount.."x"..link);
                        end
                    end
                else
                    SuperMacroFrame_InsertText(link);
                end
                return;
            end
            local inserted;
            if ( SuperMacroFrame:IsVisible() and IsShiftKeyDown() ) then
                inserted=SuperMacroFrame_InsertItemText(link);
            end
            local __cb = SM_GetChatEditBox(); if ( __cb and __cb:IsVisible() and IsShiftKeyDown() ) then
                if ( IsControlKeyDown() ) then
                    for i=1, GetTradeSkillNumReagents(index) do
                        local link = GetTradeSkillReagentItemLink(index, i);
                        local reagentName, reagentTexture, reagentCount = GetTradeSkillReagentInfo( index, i);
                        if ( reagentCount and link ) then
                            __cb:Insert(" "..reagentCount.."x"..link);
                        end
                    end
                else
                    __cb:Insert(link);
                end
                return;
            end
            if ( inserted ) then return end;
        end
        if ( old_SM_TradeSkillSkillIcon_OnClick )then
            old_SM_TradeSkillSkillIcon_OnClick(self, button);
        end
    end);
end

function SM_CraftItem_OnClick()
    local old_SM_CraftReagent_OnClick = CraftReagent1:GetScript("OnClick");
    for i=1, 8 do
        local item = getglobal("CraftReagent"..i);
        item:SetScript("OnClick", function(self, button)
            if ( SuperMacroFrame:IsVisible() ) then
                    local link = GetCraftReagentItemLink(GetCraftSelectionIndex(), (self or this):GetID());
                    if ( link ) then
                        SuperMacroFrame_InsertItemText(link);
                        return;
                    end
            end
            if ( old_SM_CraftReagent_OnClick ) then
                old_SM_CraftReagent_OnClick(self, button);
             end
        end);
    end
    local old_SM_CraftIcon_OnClick = CraftIcon:GetScript("OnClick");
    CraftIcon:SetScript("OnClick", function(self, button)
        local index = GetCraftSelectionIndex();
        local link = GetCraftItemLink(index);
        if ( link ) then
            if ( SuperMacroFrame:IsVisible() and IsAltKeyDown() ) then
                if ( IsControlKeyDown() ) then
                    for i=1, GetCraftNumReagents(index) do
                        local link = GetCraftReagentItemLink(index, i);
                        local reagentName, reagentTexture, reagentCount = GetCraftReagentInfo( index, i);
                        if ( reagentCount and link ) then
                            SuperMacroFrame_InsertText(" "..reagentCount.."x"..link);
                        end
                    end
                else
                    SuperMacroFrame_InsertText(link);
                end
                return;
            end
            local inserted;
            if ( SuperMacroFrame:IsVisible() and IsShiftKeyDown() ) then
                inserted=SuperMacroFrame_InsertItemText(link);
            end
            local __cb = SM_GetChatEditBox(); if ( __cb and __cb:IsVisible() and IsShiftKeyDown() ) then
                if ( IsControlKeyDown() ) then
                    for i=1, GetCraftNumReagents(index) do
                        local link = GetCraftReagentItemLink(index, i);
                        local reagentName, reagentTexture, reagentCount = GetCraftReagentInfo( index, i);
                        if ( reagentCount and link ) then
                            __cb:Insert(" "..reagentCount.."x"..link);
                        end
                    end
                else
                    __cb:Insert(link);
                end
                return;
            end
            if ( inserted ) then return end;
        end
        if ( old_SM_CraftIcon_OnClick ) then
            old_SM_CraftIcon_OnClick(self, button);
        end
    end);
end

if ( hooksecurefunc and type(getglobal("SpellButton_OnModifiedClick")) == "function" ) then
    hooksecurefunc("SpellButton_OnModifiedClick", function(self, button)
        if ( button ~= "LeftButton" ) then return; end
        if ( not SuperMacroFrame or not SuperMacroFrame:IsVisible() ) then return; end
        if ( not IsShiftKeyDown() ) then return; end
        local cb = SM_GetChatEditBox and SM_GetChatEditBox();
        if ( cb and cb:IsVisible() ) then return; end
        local slot = SpellBook_GetSpellBookSlot(self);
        if ( slot and slot <= MAX_SPELLS ) then
            local spellName, subSpellName = GetSpellBookItemName(slot, SpellBookFrame.bookType);
            if ( spellName and not IsPassiveSpell(slot, SpellBookFrame.bookType) ) then
                if ( subSpellName and (strlen(subSpellName) > 0) ) then
                    spellName=spellName.."("..subSpellName..")";
                end
                if ( IsControlKeyDown() ) then
                    SuperMacroFrame_InsertText('"'..spellName..'"');
                elseif ( IsAltKeyDown() ) then
                    SuperMacroFrame_InsertText(spellName);
                else
                    SuperMacroFrame_InsertText("\n"..TEXT(SLASH_CAST1).." "..spellName);
                end
            end
        end
    end);
end
