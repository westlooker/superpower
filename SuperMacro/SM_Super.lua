function GetStringAfterLastSlash(input)
    if type(input) ~= "string" then
        return nil;
    end
    for i = string.len(input), 1, -1 do
        if string.sub(input, i, i) == "\\" then
            return string.sub(input, i + 1);
        end
    end
    return input;
end

local oldPickupMacro=PickupMacro;
local oldPickupContainerItem=PickupContainerItem;
local oldPickupInventoryItem=PickupInventoryItem;
local oldPickupSpell=PickupSpell;
local oldPickupAction=PickupAction;
local oldPlaceAction=PlaceAction;
local oldUseAction=UseAction;
local oldGetActionText=GetActionText;
local oldGetActionTexture=GetActionTexture;

SM_NativePickupMacro = oldPickupMacro;
SM_NativePickupAction = oldPickupAction;
SM_NativePlaceAction = oldPlaceAction;
SM_NativeGetActionText = oldGetActionText;
SM_NativeGetActionTexture = oldGetActionTexture;

local function SM_CarrierIconArg(texture)
    if ( not texture ) then return nil; end
    if ( type(texture) == "number" ) then return texture; end
    if ( type(texture) == "string" ) then
        if ( string.find(texture, "\\", 1, true) and GetFileIDFromPath ) then
            local ok, id = pcall(GetFileIDFromPath, texture);
            if ( ok and id ) then return id; end
        end
        if ( GetStringAfterLastSlash ) then return GetStringAfterLastSlash(texture); end
    end
    return texture;
end

local function SM_CarrierBody(supername)
    return '/run RunSuperMacro(' .. string.format('%q', supername) .. ')';
end

function SM_EnsureSuperCarrier(supername)
    if ( not supername or not SM_SUPER or not SM_SUPER[supername] ) then return nil; end
    if ( type(SM_VARS) ~= "table" ) then SM_VARS = {}; end
    if ( type(SM_VARS.superCarriers) ~= "table" ) then SM_VARS.superCarriers = {}; end
    local carriers = SM_VARS.superCarriers;
    local cname = carriers[supername];
    local idx = 0;
    if ( cname ) then
        idx = GetMacroIndexByName(cname) or 0;
    end
    if ( idx == 0 ) then
        local n = 1;
        cname = nil;
        while ( n < 1000 ) do
            local cand = "SMSP" .. n;
            if ( (GetMacroIndexByName(cand) or 0) == 0 ) then
                cname = cand;
                break;
            end
            n = n + 1;
        end
        if ( not cname ) then return nil; end
        local icon = SM_CarrierIconArg(GetSuperMacroInfo(supername, "texture"));
        local body = SM_CarrierBody(supername);
        local ok, newidx = pcall(CreateMacro, cname, icon, body, false);
        if ( not ok or not newidx or newidx == 0 ) then
            ok, newidx = pcall(CreateMacro, cname, icon, body, true);
        end
        if ( not ok or not newidx or newidx == 0 ) then return nil; end
        idx = newidx;
    end
    carriers[supername] = cname;
    local icon = SM_CarrierIconArg(GetSuperMacroInfo(supername, "texture"));
    pcall(EditMacro, idx, nil, icon, SM_CarrierBody(supername));
    return idx;
end

function SM_IsCarrierMacro(name)
    local carriers = type(SM_VARS) == "table" and SM_VARS.superCarriers;
    if ( type(carriers) ~= "table" or not name ) then return false; end
    for _, cname in pairs(carriers) do
        if ( cname == name ) then return true; end
    end
    return false;
end

function SM_SweepSuperCarriers()
    if ( SuperMacroBar ) then return 0; end
    local carriers = type(SM_VARS) == "table" and SM_VARS.superCarriers;
    if ( type(carriers) ~= "table" ) then return 0; end
    local used = {};
    if ( type(SM_ACTION) == "table" ) then
        for _, sname in pairs(SM_ACTION) do used[sname] = true; end
    end
    if ( type(SM_ACTION_SUPER) == "table" ) then
        for _, map in pairs(SM_ACTION_SUPER) do
            if ( type(map) == "table" ) then
                for _, sname in pairs(map) do used[sname] = true; end
            end
        end
    end
    local removed = 0;
    for sname, cname in pairs(carriers) do
        if ( not (SM_SUPER and SM_SUPER[sname]) or not used[sname] ) then
            local idx = GetMacroIndexByName and GetMacroIndexByName(cname);
            if ( idx and idx > 0 and DeleteMacro ) then
                local ok = pcall(DeleteMacro, idx);
                if ( ok ) then removed = removed + 1; end
            end
            carriers[sname] = nil;
        end
    end
    return removed;
end

function PickupMacro(macroid, supername)
    if ( supername ) then
        if ( SuperMacroBar and SuperMacroBar.Pickup ) then
            if ( SuperMacroBar.Pickup(supername) ) then return; end
        end
        if ( SuperMacroBar ) then return; end
        local idx = SM_EnsureSuperCarrier(supername);
        if ( not idx or idx == 0 ) then
            SM_CURSOR = nil;
            if ( DEFAULT_CHAT_FRAME ) then
                DEFAULT_CHAT_FRAME:AddMessage("|cffff0000SuperMacro|r: 无法创建超级宏动作载体（宏槽位已满）", 1, 0.3, 0.3);
            end
            return;
        end
        SM_CURSOR = supername
        oldPickupMacro(idx)
    else
        SM_CURSOR = nil
        local macroname, macroicon = GetMacroInfo(macroid)
        macroicon = tonumber(GetStringAfterLastSlash(macroicon))
        if type(macroicon) == "number" then
            EditMacro(macroid, macroname, GetStringAfterLastSlash(SM_GetMacroIconInfo(macroicon)))
        end
        oldPickupMacro(macroid)
    end
end

local function SM_ClearCursorOnPickup()
    SM_CURSOR = nil;
end
if ( hooksecurefunc ) then
    if ( type(getglobal("PickupContainerItem")) == "function" ) then
        hooksecurefunc("PickupContainerItem", SM_ClearCursorOnPickup);
    end
    if ( type(getglobal("PickupInventoryItem")) == "function" ) then
        hooksecurefunc("PickupInventoryItem", SM_ClearCursorOnPickup);
    end
    if ( type(getglobal("PickupSpell")) == "function" ) then
        hooksecurefunc("PickupSpell", SM_ClearCursorOnPickup);
    end
end

function PickupAction(id)
    if ( SuperMacroBar ) then
        return oldPickupAction(id);
    end
    if ( SM_ACTION and SM_ACTION[id] ) then
        SM_CURSOR = SM_ACTION[id]
        SM_EnsureSuperCarrier(SM_CURSOR)
        SM_ACTION[id] = nil
        oldPickupAction(id)
    else
        SM_CURSOR = nil
        if ( SM_ACTION ) then SM_ACTION[id] = nil; end
        oldPickupAction(id)
    end
end

function PlaceAction(id)
    if ( SuperMacroBar ) then
        return oldPlaceAction(id);
    end
    local cursor;
    if ( SM_ACTION[id] ) then
        cursor=SM_ACTION[id];
    end
    SM_ACTION[id]=SM_CURSOR;
    SM_CURSOR=cursor;
    oldPlaceAction(id);
end

function SM_SuperUseAction( id, click, selfcast)
    lastActionUsed = id;

    if ( SuperMacroFrame_SaveMacro and SuperMacroFrame and SuperMacroFrame:IsVisible() ) then
        pcall(SuperMacroFrame_SaveMacro);
    end

    local action = nil;
    if ( SuperMacroBar and SuperMacroBar.BoundNameOf ) then
        action = SuperMacroBar.BoundNameOf(id);
    elseif ( not SuperMacroBar and SM_ACTION ) then
        action = SM_ACTION[id];
    end
    if ( action and SM_SUPER and SM_SUPER[action] ) then
        if ( SuperMacroBar and SuperMacroBar.out ) then
            SuperMacroBar.out("[UseAction] pid=" .. tostring(id) .. " [" .. tostring(action) .. "]");
        end
        RunSuperMacro(action);
        if ( SuperMacroBar and SuperMacroBar.KickCooldownDriver ) then
            SuperMacroBar.KickCooldownDriver(3.0);
        end
    else
        oldUseAction( id, click, selfcast );
    end
end

UseAction = SM_SuperUseAction;

function GetActionText(id)
    if ( SuperMacroBar ) then
        return oldGetActionText(id);
    end
    if ( SM_ACTION[id] ) then
        return SM_ACTION[id];
    else
        return oldGetActionText(id);
    end
end

function GetActionTexture(id)
    if ( SuperMacroBar ) then
        return oldGetActionTexture(id);
    end
    if ( SM_ACTION[id] ) then
        local texture=GetSuperMacroInfo(SM_ACTION[id], "texture");
        return texture;
    else
        return oldGetActionTexture(id);
    end
end

function SuperMacro_UpdateAction(oldsuper, newsuper)
    local carriers = type(SM_VARS) == "table" and SM_VARS.superCarriers;
    if ( type(carriers) == "table" and oldsuper ) then
        if ( newsuper and oldsuper ~= newsuper ) then
            if ( carriers[oldsuper] and not carriers[newsuper] ) then
                carriers[newsuper] = carriers[oldsuper];
                carriers[oldsuper] = nil;
            end
        elseif ( not newsuper ) then
            local cname = carriers[oldsuper];
            if ( cname ) then
                local idx = GetMacroIndexByName and GetMacroIndexByName(cname);
                if ( idx and idx > 0 and DeleteMacro ) then
                    pcall(DeleteMacro, idx);
                end
                carriers[oldsuper] = nil;
            end
        end
    end
    if ( SM_ACTION ) then
        for k,v in pairs(SM_ACTION) do
            if v==oldsuper then
                SM_ACTION[k]=newsuper;
            end
        end
    end
    if ( newsuper and SM_SUPER and SM_SUPER[newsuper] and not SuperMacroBar ) then
        SM_EnsureSuperCarrier(newsuper);
    end
    if ( SuperMacroBar and SuperMacroBar.Refresh ) then
        pcall(SuperMacroBar.Refresh);
    end
end

function SM_MigrateSuperActions()
    if ( SuperMacroBar and SuperMacroBar.MigrateLegacy ) then return SuperMacroBar.MigrateLegacy(); end
    if ( not SM_ACTION or not SM_SUPER ) then return; end
    if ( InCombatLockdown and InCombatLockdown() ) then return; end
    local carriers = type(SM_VARS) == "table" and SM_VARS.superCarriers;
    if ( type(carriers) ~= "table" ) then
        if ( type(SM_VARS) ~= "table" ) then SM_VARS = {}; end
        carriers = {};
        SM_VARS.superCarriers = carriers;
    end
    for id, supername in pairs(SM_ACTION) do
        if ( SM_SUPER[supername] ) then
            local cname = carriers[supername];
            local current = oldGetActionText(id);
            if ( current == nil ) then

                SM_ACTION[id] = nil;
            elseif ( (not cname) or current ~= cname ) then
                pcall(SetActionSuperMacro, id, supername);
            end
        end
    end
end

function SetActionSuperMacro(actionid, supername)
    if ( supername and actionid > 0 and actionid <= 120 ) then
        PickupAction( actionid );
        PickupMacro(1, supername );
        PlaceAction ( actionid );
    end
end

function SM_ActionButton_OnClick(self)
    if ( SM_CURSOR ) then
        PlaceAction(ActionButton_GetPagedID(self or this));
        ActionButton_UpdateState();
        return 1;
    end
end
