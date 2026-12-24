local MAJOR_VERSION = "KuBa-SlashDispatch-1.0"

local MINOR_VERSION = "$Revision: 10001 $"

local instances = {}
local AceLib = setmetatable({}, {
    __call = function(_, major) return instances[major] end
})
function AceLib:HasInstance(major) return instances[major] ~= nil end
function AceLib:IsNewVersion(major, minor) return instances[major] == nil end
function AceLib:Register(lib, major, minor, activate)
    instances[major] = lib
    if activate then activate(lib) end
end
if not AceLibrary then AceLibrary = AceLib end

if AceLibrary:HasInstance(MAJOR_VERSION) and not AceLibrary:IsNewVersion(MAJOR_VERSION, MINOR_VERSION) then
    return
end

local Library = {}

local reverseCache  = {}
local manualAliases = {}
local dispatchDepth = 0
local MAX_DEPTH     = 3

local function ChatFallback(fullCmd, params)
    local text = fullCmd .. (params ~= "" and (" " .. params) or "")

    if type(RunMacroText) == "function" then
        local ok, err = pcall(RunMacroText, text)
        if ok then return true end

    end
    local box = (DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox) or ChatFrame1EditBox or ChatFrameEditBox
    if box and type(box.SetText) == "function" then
        return pcall(function()
            box:SetText(text)
            ChatEdit_SendText(box)
        end)
    end
    return false
end

local function BuildCache()

    local preserved = {}
    for name, fn in pairs(manualAliases) do
        preserved["/" .. name] = fn
    end

    for k in pairs(reverseCache) do
        if not manualAliases[k] then
            reverseCache[k] = nil
        end
    end

    for k, v in pairs(preserved) do
        reverseCache[k] = v
    end

    local env = getfenv(0)
    for name, value in pairs(env) do
        local key = string.match(name, "^SLASH_(%w+)%d+$")
        if key and type(value) == "string" and string.sub(value, 1, 1) == "/" then
            local lowerCmd = string.lower(value)

            if reverseCache[lowerCmd] == nil then
                local handler = SlashCmdList[key]
                if handler then
                    reverseCache[lowerCmd] = handler
                end
            end
        end
    end
end

function Library:PLAYER_LOGIN()
    BuildCache()
end

function Library:ADDON_LOADED()
    BuildCache()
end

function Library:Execute(input)
    if type(input) ~= "string" or input == "" then return false end

    dispatchDepth = dispatchDepth + 1
    if dispatchDepth > MAX_DEPTH then
        dispatchDepth = dispatchDepth - 1
        return false
    end

    local raw = string.gsub(input, "^/+", "")
    local spaceIdx = string.find(raw, " ")
    local cmdName, params = raw, ""
    if spaceIdx then
        cmdName = string.sub(raw, 1, spaceIdx - 1)
        params  = string.sub(raw, spaceIdx + 1)
    end

    local fullCmd = "/" .. cmdName
    local handler  = reverseCache[fullCmd]

    if handler then
        local ok, err = pcall(handler, params)
        dispatchDepth = dispatchDepth - 1
        if ok then
            return true
        end

        DEFAULT_CHAT_FRAME:AddMessage("USE ERROR: " .. tostring(err))
        return ChatFallback(fullCmd, params)
    end

    dispatchDepth = dispatchDepth - 1
    return ChatFallback(fullCmd, params)
end

function Library:RegisterSlashHandler(cmdName, handler)
    if type(cmdName) ~= "string" or type(handler) ~= "function" then return end
    local lower = string.lower(cmdName)
    manualAliases[lower] = handler
    reverseCache["/" .. lower] = handler
end

function Library:UnregisterSlashHandler(cmdName)
    if type(cmdName) ~= "string" then return end
    local lower = string.lower(cmdName)
    manualAliases[lower] = nil
    reverseCache["/" .. lower] = nil
end

function Library:RebuildCache()
    reverseCache  = {}
    BuildCache()
end

function Library:GetHandler(cmdName)
    if type(cmdName) ~= "string" then return nil end
    local cmd = string.lower(cmdName)
    if string.sub(cmd, 1, 1) ~= "/" then
        cmd = "/" .. cmd
    end
    return reverseCache[cmd]
end

local function activate(self)
    Library = self
    BuildCache()

    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function() BuildCache() end)
end

AceLibrary:Register(Library, MAJOR_VERSION, MINOR_VERSION, activate)
