local SM_SCRM_TEXT_COLOR = { 0.35, 0.95, 0.55 }

function SuperMacro_GetSCRMVersion()
    local ver = rawget(_G, "SCRM_VERSION")
    if ( type(ver) ~= "string" or ver == "" ) then
        local crm = rawget(_G, "CleveRoids")
        if ( type(crm) == "table" and type(crm.version) == "string" and crm.version ~= "" ) then
            ver = crm.version
        end
    end
    if ( (type(ver) ~= "string" or ver == "") and type(GetAddOnMetadata) == "function" ) then
        local ok, v = pcall(GetAddOnMetadata, "SuperCleveRoidMacros", "Version")
        if ( ok and type(v) == "string" and v ~= "" ) then ver = v end
    end
    return ver
end

function SuperMacro_IsSCRMEnabled()
    if ( rawget(_G, "SRCM_LOADED") == true ) then return true end
    if ( type(rawget(_G, "CleveRoids")) == "table" ) then return true end
    if ( type(IsAddOnLoaded) == "function" ) then
        local ok, loaded = pcall(IsAddOnLoaded, "SuperCleveRoidMacros")
        if ( ok and loaded ) then return true end
    end
    return false
end

function SuperMacro_RefreshSCRMBadge()
    local title = getglobal("SuperMacroFrameTitle")
    if ( not title or not title.GetParent ) then return end
    local badge = getglobal("SuperMacroSCRMBadge")
    if ( not SuperMacro_IsSCRMEnabled() ) then
        if ( badge ) then badge:Hide() end
        return
    end
    if ( not badge ) then
        local parent = title:GetParent() or SuperMacroFrame
        if ( not parent or not parent.CreateFontString ) then return end
        badge = parent:CreateFontString("SuperMacroSCRMBadge", "OVERLAY", "GameFontNormal")
        if ( not badge ) then return end
    end
    local label = getglobal("SM_SCRM_BADGE")
    if ( label and TEXT ) then label = TEXT(label) end
    if ( type(label) ~= "string" or label == "" ) then label = "SCRM enabled" end
    local ver = SuperMacro_GetSCRMVersion()
    if ( type(ver) == "string" and ver ~= "" ) then
        badge:SetText(label.." v"..ver)
    else
        badge:SetText(label)
    end
    if ( badge.SetTextColor ) then
        badge:SetTextColor(SM_SCRM_TEXT_COLOR[1], SM_SCRM_TEXT_COLOR[2], SM_SCRM_TEXT_COLOR[3])
    end
    if ( badge.ClearAllPoints ) then badge:ClearAllPoints() end
    badge:SetPoint("LEFT", title, "RIGHT", 8, 0)
    badge:Show()
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(self, event, arg1)
    if ( event == "ADDON_LOADED" and arg1 ~= "SuperCleveRoidMacros" and arg1 ~= "CleveRoidMacros" ) then return end
    SuperMacro_RefreshSCRMBadge()
end)
