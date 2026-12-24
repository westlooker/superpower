SM_ITEM_PATTERN = "[%w '%-:]+";

SM_SPELL_PATTERN="[%w'%(%) %-:]+";

function SM_SetTooltipSpell(id, book, fallback)
    if ( type(GameTooltip.SetSpellByID) == "function" ) then
        local name = GetSpellInfo(id, book);
        if ( name ) then
            local _, _, _, _, _, _, spellId = GetSpellInfo(name);
            if ( spellId ) then
                GameTooltip:SetSpellByID(spellId);
                return true;
            end
        end
    elseif ( type(GameTooltip.SetSpell) == "function" ) then
        GameTooltip:SetSpell(id, book);
        return true;
    end
    GameTooltipTextLeft1:SetText(fallback or GetSpellInfo(id, book) or "");
    return false;
end

local oldActionButton_SetTooltip=ActionButton_SetTooltip;
function ActionButton_SetTooltip(self)

    oldActionButton_SetTooltip(self);
    local actionid=ActionButton_GetPagedID(self or this);

    SM_ActionButton_SetTooltip(actionid);
end

if ( BActionButton_SetTooltip ) then
    local oldBActionButton_SetTooltip = BActionButton_SetTooltip;
    function BActionButton_SetTooltip()
        oldBActionButton_SetTooltip();
        if ( BActionButton and BActionButton.GetPagedID ) then
            local actionid=BActionButton.GetPagedID((self or this):GetID());
            SM_ActionButton_SetTooltip(actionid);
        end
    end
end

if ( BActionButton and BActionButton.UpdateTooltip ) then

    local oldUpdateTooltip = BActionButton.UpdateTooltip;
    BActionButton.UpdateTooltip = function(button)
        oldUpdateTooltip(button);
        if ( BActionButton.GetPagedID ) then
            local actionid=BActionButton.GetPagedID(button:GetID());
            SM_ActionButton_SetTooltip(actionid);
        end
    end
end

if (DAB_ActionButton_OnEnter ~= nil) then
    local oldDAB_ActionButton_OnEnter=DAB_ActionButton_OnEnter;
    DAB_ActionButton_OnEnter = function(self)
        oldDAB_ActionButton_OnEnter(self);
        local actionid = (self or this):GetActionID();
        SM_ActionButton_SetTooltip(actionid);
    end
end

function SM_ActionButton_SetTooltip(actionid)
    if ( not actionid ) then
        return;
    end

    local macroname=GetActionText(actionid);
    if ( macroname ) then

        local superfound = SM_ACTION and SM_ACTION[actionid];
        local macro, body;
        if ( superfound ) then

            macro, _, body = GetSuperMacroInfo(superfound);
            if ( macro ) then
                GameTooltipTextLeft1:SetText(macro);
                GameTooltip:Show();
            end
        else

            macro, _, body = GetMacroInfo(GetMacroIndexByName(macroname));
        end

        if ( macro and SM_VARS and SM_VARS.macroTip1 == 1 ) then
            local actiontype, spell = SM_GetActionSpell(macro, superfound);
            if ( actiontype == "spell" ) then
                local id, book = SM_FindSpell(spell);
                if ( id and book ) then
                    SM_SetTooltipSpell(id, book, spell);

                    if TheoryCraft_AddTooltipInfo then
                        TheoryCraft_AddTooltipInfo(GameTooltip)
                    else

                        local _, r = GetSpellInfo(id, book);
                        if ( r ) then
                            GameTooltipTextRight1:SetText("|cff00ffff"..r.."|r");
                            GameTooltipTextRight1:Show();
                            GameTooltip:Show();
                        end
                    end
                    GameTooltip:Show();
                    return;
                end
            elseif ( actiontype == "item" ) then
                local id, book = FindItem(spell);
                if ( book ) then
                    GameTooltip:SetBagItem(id, book);
                elseif ( id ) then
                    GameTooltip:SetInventoryItem('player', id);
                end
                return;
            end
        end

    end

    if ( GameTooltipTextRight1:GetText() ) then
        local t = GameTooltipTextRight1:GetText();
        GameTooltipTextRight1:SetText("|cff00ffff"..t.."|r");
    end

    if ( GameTooltipTextLeft1:GetText()==ATTACK ) then
        local id, book = FindSpell(ATTACK, "");
        if ( id and book ) then
            SM_SetTooltipSpell(id, book, ATTACK);
            GameTooltip:Show();
        end
    end
end

function SM_ActionButton_OnLeave(self)
    (self or this).updateTooltip=nil;
    GameTooltipTextLeft2:SetWidth(100);
    GameTooltipTextLeft2:SetText("");
    GameTooltip:Hide();
end

local function SM_DirectiveIconTarget(body)
    if ( not body ) then return nil, false end
    local showArg, tipArg, any = nil, nil, false
    for raw in string.gmatch(body .. "\n", "([^\n]*)\n") do
        local line = string.gsub(raw, "^%s*(.-)%s*$", "%1")
        local low = string.lower(line)
        if ( string.find(low, "^#showtooltip") ) then
            any = true
            local arg = string.gsub(string.sub(line, 13), "^%s*(.-)%s*$", "%1")
            if ( arg ~= "" and not tipArg ) then tipArg = arg end
        elseif ( low == "#show" or string.find(low, "^#show%s") ) then
            any = true
            local arg = string.gsub(string.sub(line, 6), "^%s*(.-)%s*$", "%1")
            if ( arg ~= "" and not showArg ) then showArg = arg end
        end
    end
    return showArg or tipArg, any
end

function SM_ResolveIconName(arg)
    if ( not arg or arg == "" ) then return nil end
    local low = string.lower(arg)
    local itemArg = string.match(low, "^item:%s*(.+)$")
    local spellArg = string.match(low, "^spell:%s*(.+)$")
    local function iconOfSpell(s)
        if ( not s or not GetSpellInfo ) then return nil end
        local r = { GetSpellInfo(s) }
        if ( not r[1] ) then return nil end
        local icon
        for i = 2, #r do
            local v = r[i]
            if ( type(v) == "number" and v >= 1000 ) then icon = v; break end
            if ( type(v) == "string" and (string.find(v, "\\", 1, true) or string.find(v, "/", 1, true)) ) then icon = v; break end
        end
        if ( icon ) then return SM_ResolveMacroIcon(icon) end
        return nil
    end
    local function iconOfItem(s)
        if ( not s ) then return nil end
        local tex
        if ( GetItemInfoInstant ) then
            local r = { GetItemInfoInstant(s) }
            tex = r[5]
        end
        if ( not tex and GetItemInfo ) then
            local r = { GetItemInfo(s) }
            tex = r[10]
        end
        if ( type(tex) == "number" or type(tex) == "string" ) then return SM_ResolveMacroIcon(tex) end
        return nil
    end
    if ( itemArg ) then return iconOfItem(itemArg) or iconOfSpell(itemArg) end
    if ( spellArg ) then return iconOfSpell(spellArg) or iconOfItem(spellArg) end
    return iconOfSpell(arg) or iconOfItem(arg)
end

local oldGetActionCooldown = GetActionCooldown;

local SM_ACTION_BUTTON_PREFIXES = {
    "ActionButton", "BonusActionButton",
    "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton",
    "MultiBar5Button", "MultiBar6Button", "MultiBar7Button",
}
local function SM_FindActionButton(actionid)
    if ( GetActionButtonForID ) then
        local b = GetActionButtonForID(actionid);
        if ( b ) then return b end
    end
    for p = 1, #SM_ACTION_BUTTON_PREFIXES do
        local prefix = SM_ACTION_BUTTON_PREFIXES[p];
        for i = 1, 12 do
            local btn = getglobal(prefix .. i);
            if ( btn and btn.IsShown and btn:IsShown() ) then
                local id;
                if ( ActionButton_GetPagedID ) then
                    id = ActionButton_GetPagedID(btn);
                end
                if ( id == nil ) then id = btn.action; end
                if ( id == actionid ) then return btn; end
            end
        end
    end
end

function GetActionCooldown( actionid )
    local macro = GetActionText(actionid);

    if ( macro and SM_VARS and SM_VARS.checkCooldown == 1 ) then
        local superfound = SM_ACTION and SM_ACTION[actionid];
        local name, icon, body;

        if ( superfound ) then
            name, icon, body = GetSuperMacroInfo(superfound);
        else
            name, icon, body = GetMacroInfo(GetMacroIndexByName(macro));
        end
        if ( not name ) then
            return oldGetActionCooldown( actionid );
        end

        local btn = SM_FindActionButton(actionid);
        local buttonName = btn and btn.GetName and btn:GetName();
        local macroname, pic;

        local actiontype, spell, texture = SM_GetActionSpell(name, superfound);
        local dirTarget, hasDir = SM_DirectiveIconTarget(body);
        local dirIcon = SM_ResolveIconName(dirTarget);
        if ( not dirIcon and hasDir and not dirTarget and texture ) then
            dirIcon = SM_ResolveMacroIcon(texture);
        end
        if ( buttonName ) then
            macroname = getglobal(buttonName.."Name");
            if ( macroname and macroname.SetText ) then
                macroname:SetText(name);
            end
            pic = getglobal(buttonName.."Icon");
            if ( pic and pic.SetTexture ) then
                if ( SM_VARS and SM_VARS.smTipTrace == 1 ) then
                    SM_TIP_TRACE = SM_TIP_TRACE or {};
                    table.insert(SM_TIP_TRACE, { t = GetTime(), tag = "hook", m = tostring(name), hd = hasDir, dt = tostring(dirTarget), di = tostring(dirIcon), ic = tostring(icon), btn = tostring(buttonName) });
                    if ( table.getn(SM_TIP_TRACE) > 12 ) then table.remove(SM_TIP_TRACE, 1); end
                end
                if ( dirIcon ) then
                    pic:SetTexture(dirIcon);
                else
                    pic:SetTexture(SM_ResolveMacroIcon(icon));
                end
            end
        end

        if ( actiontype == "spell" ) then
            if ( not dirIcon and SM_VARS and SM_VARS.replaceIcon == 1 and texture and pic ) then
                pic:SetTexture(SM_ResolveMacroIcon(texture));
            end
            local id, book = SM_FindSpell(spell);
            if not id or not book then
                return 0, 0, 1;
            end
            return GetSpellCooldown( id, book );
        elseif ( actiontype == "item" ) then
            if ( not dirIcon and SM_VARS and SM_VARS.replaceIcon == 1 and texture and pic ) then
                pic:SetTexture(SM_ResolveMacroIcon(texture));
            end
            local id, book, itemTex, count = FindItem(spell);
            if ( buttonName ) then
                if ( count and count > 1 and macroname ) then
                    macroname:Hide();
                    local countFrame = getglobal(buttonName.."Count");
                    if ( countFrame ) then
                        countFrame:SetText(count);
                    end
                elseif ( macroname ) then
                    macroname:Show();
                    local countFrame = getglobal(buttonName.."Count");
                    if ( countFrame ) then
                        countFrame:SetText("");
                    end
                end
            end
            if ( book ) then
                return GetContainerItemCooldown(id, book);
            elseif ( id ) then
                return GetInventoryItemCooldown('player', id);
            end
        end
    end

    return oldGetActionCooldown( actionid );
end

local function SM_ApplyDirectiveIconToButton(btn)
    if ( not btn or not btn.GetName ) then return end
    local actionid = btn.action;
    if ( ActionButton_GetPagedID ) then
        local okp, id = pcall(ActionButton_GetPagedID, btn);
        if ( okp and id and id > 0 ) then actionid = id end
    end
    if ( not actionid or actionid == 0 ) then return end
    local macro = GetActionText(actionid);
    if ( not macro ) then return end
    local superfound = SM_ACTION and SM_ACTION[actionid];
    local name, icon, body;
    if ( superfound ) then
        name, icon, body = GetSuperMacroInfo(superfound);
    else
        name, icon, body = GetMacroInfo(GetMacroIndexByName(macro));
    end
    if ( not body or not string.find(string.lower(body), "#show", 1, true) ) then return end
    if ( not SM_VARS or SM_VARS.checkCooldown ~= 1 ) then return end
    local dirTarget, hasDir = SM_DirectiveIconTarget(body);
    if ( not hasDir ) then return end
    local dirIcon = SM_ResolveIconName(dirTarget);
    if ( not dirIcon and not dirTarget ) then
        local actiontype, spell, texture = SM_GetActionSpell(name, superfound);
        if ( texture ) then dirIcon = SM_ResolveMacroIcon(texture) end
    end
    if ( not dirIcon ) then return end
    local bn = btn:GetName();
    if ( not bn ) then return end
    local pic = getglobal(bn .. "Icon");
    if ( pic and pic.SetTexture ) then pic:SetTexture(dirIcon) end
end

if ( ActionButton_Update and hooksecurefunc ) then
    hooksecurefunc("ActionButton_Update", SM_ApplyDirectiveIconToButton);
end

function FindFirstSpell( text )
    if not text then return nil end;
    local body = text;

    if (ReplaceAlias and ASFOptions and ASFOptions.aliasOn) then
        body = ReplaceAlias(body);
    end
    local id, book, texture, spell;

    while ( string.find(body, "CastSpellByName") ) do
        spell = gsub(body,'^.-CastSpellByName.-%(.-(["\'])(.-)%1.*$','%2');
        id, book = SM_FindSpell(spell);
        if ( id ) then
            texture = GetSpellTexture(id, book);
            break;
        end
        body = gsub(body, "CastSpellByName","",1);
    end

    if ( not id and string.find(body,"/cast") ) then
            spell = gsub(body,'^.-/cast *('..SM_SPELL_PATTERN..')[\n]?.*$','%1');
            id, book = SM_FindSpell(spell);
            if ( id and book ) then
                texture = GetSpellTexture(id, book);
            end
    end

    if ( not id ) then
        while ( string.find(body, "[%p%s]cast%(") ) do
            spell = gsub(body,'^.-[%p%s]-cast%(.-(["\'])(.-)%1.*$','%2');
            id, book = SM_FindSpell(spell);
            if ( id ) then
                texture = GetSpellTexture(id, book);
                break;
            end
            body = gsub(body, "[%p%s]cast%(","", 1);
        end
    end

    if ( not id ) then
        while ( string.find(body, "CastSpell")) do

            spell = gsub(body,'^.-CastSpell.-%(%s*(.-)%s*%).*$','%1');
            local _,_,spellid = strfind(spell,"^(%d+).*");
            if ( spellid ) then
                local num = tonumber(spellid);
                local _,_,spellbook = strfind(spell, "^.-" .. spellid .. ",%s*['\"]([%a]+)['\"]");
                if ( spellbook and spellbook ~= 'spell' and spellbook ~= 'pet' ) then spellbook = nil; end
                book = spellbook or 'spell';

                local ok, tex = pcall(GetSpellTexture, num, book);
                if ( ok and tex ) then
                    id = num;
                    local sname = GetSpellName(id, book);
                    if ( sname ) then spell = sname; end
                    texture = tex;
                    break;
                end
                local sname, _, sicon = GetSpellInfo(num);
                if ( sname ) then
                    spell = sname;
                    local slot, slotbook = SM_FindSpell(sname);
                    if ( slot ) then
                        id, book = slot, slotbook;
                        local ok2, tex2 = pcall(GetSpellTexture, id, book);
                        texture = (ok2 and tex2) or sicon;
                    else
                        id, book = num, nil;
                        texture = sicon;
                    end
                    break;
                end
            end
            body = gsub(body, "CastSpell","", 1);
        end
    end
    return id, book, texture, spell;
end

function FindFirstItem( text )
    if not text then return nil end;
    local body = text;
    if (ReplaceAlias and ASFOptions and ASFOptions.aliasOn) then
        body = ReplaceAlias(body);
    end
    local bag, slot, texture, count, item;

    if ( strfind(body,"UseItemByName") ) then
        while ( string.find(body, "UseItemByName") ) do
            item = gsub(body,'^.-UseItemByName.-%(.-(["\'])(.-)%1.*$','%2');
            bag, slot, texture, count = FindItem(item);
            if ( bag ) then
                return bag, slot, texture, count, item;
            end
            body = gsub(body, "UseItemByName","", 1);
        end
    end

    if ( strfind(body,"/use") ) then
        while ( string.find(body, "/use") ) do
            if ( strfind(body, '^.-/use *%d') ) then

                bag, slot = nil, nil;
                gsub(body,'^.-/use -(%d+)[,%s]*(%d*)', function(b,s)
                    bag=tonumber(b);
                    slot=tonumber(s);
                end );
                if ( bag and slot ) then
                    texture, count = GetContainerItemInfo(bag, slot);
                    item = ItemLinkToName(GetContainerItemLink(bag, slot));
                elseif ( bag and bag>0 and bag<=23) then
                    texture, count = GetInventoryItemTexture('player', bag), GetInventoryItemCount('player', bag);
                    item = ItemLinkToName(GetInventoryItemLink('player', bag));
                end
            else

                item = gsub(body,'^.-/use *('..SM_ITEM_PATTERN..')\n?.*$', '%1');
                bag, slot, texture, count = FindItem(item);
            end
            if ( bag ) then
                return bag, slot, texture, count, item;
            end
            body = gsub(body, "/use","", 1);
        end
    end

    if ( strfind(body,"use") ) then
        while ( string.find(body, "use") ) do
            if ( strfind(body, '^.-use.-%(%s*%d') ) then
                bag, slot = nil, nil;
                gsub(body,'^.-use.-%(.-(%d+)[,%s]*(%d*)', function(b,s)
                    bag=tonumber(b);
                    slot=tonumber(s);
                end );
                if ( bag and slot ) then
                    texture, count = GetContainerItemInfo(bag, slot);
                    item = ItemLinkToName(GetContainerItemLink(bag, slot));
                elseif ( bag and bag>0 and bag<=23) then
                    texture, count = GetInventoryItemTexture('player', bag), GetInventoryItemCount('player', bag);
                    item = ItemLinkToName(GetInventoryItemLink('player', bag));
                end
            else
                item = gsub(body,'^.-use.-%(.-(["\'])('..SM_ITEM_PATTERN..')%1.*$','%2');
                bag, slot, texture, count = FindItem(item);
            end
            if ( bag ) then
                return bag, slot, texture, count, item;
            end
            body = gsub(body, "use","", 1);
        end
    end

    while ( strfind(body, "UseInventoryItem") ) do
        bag = gsub(body,'^.-UseInventoryItem.-(%d+)%s-%).*$','%1');
        if ( bag~=body) then
            texture = GetInventoryItemTexture('player', bag);
            count = GetInventoryItemCount('player', bag);
        end
        if ( texture ) then
            item=ItemLinkToName( GetInventoryItemLink('player', bag) );
            return bag, slot, texture, count, item;
        end
        body = gsub(body, "UseInventoryItem","", 1);
    end

    while ( strfind(body, "UseContainerItem") ) do
        bag = gsub(body,'^.-UseContainerItem.-(%d+)%s-,%s-(%d+)%s-%).*$','%1');
        slot = gsub(body,'^.-UseContainerItem.-(%d+)%s-,%s-(%d+)%s-%).*$','%2');
        if ( bag~=body and slot~=body) then
            texture, count = GetContainerItemInfo(bag, slot);
        end
        if ( bag~=body and slot~=body and texture ) then
            item=ItemLinkToName( GetContainerItemLink(bag, slot) );
            return bag, slot, texture, count, item;
        end
        body = gsub(body, "UseContainerItem","", 1);
    end
end
