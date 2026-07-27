local addonName, addon = ...

local OWNER = "Beckylava"
local UPDATE_URL = "http://curseforge.com/wow/addons/justlootit"

addon.updateOwner = OWNER

local localVerNum = 0
local updateShown = false
local partyVersions = {}
local manualPings = {}

local function parseVersion(verStr)
    if not verStr then return 0 end
    local major, minor, fix = verStr:match("^(%d+)%.(%d+)%.?(%d*)")
    if not major then return 0 end
    fix = (fix and fix ~= "") and tonumber(fix) or 0
    return (tonumber(major) or 0) * 10000 + (tonumber(minor) or 0) * 100 + fix
end

local function formatVersion(num)
    local major = math.floor(num / 10000)
    local minor = math.floor((num % 10000) / 100)
    local fix = num % 100
    return major .. "." .. minor .. "." .. fix
end

local function stripRealm(name)
    if name and name:find("-") then
        return name:match("^([^-]+)")
    end
    return name
end

local function checkForUpdate(remoteVer)
    if remoteVer > localVerNum and not updateShown then
        print("|cffffff00[JustLootIt]|r New version available!")
        print("Current: |cff66ccff" .. formatVersion(localVerNum) .. "|r -> Available: |cff66ccff" .. formatVersion(remoteVer) .. "|r")
        print("|cff66ccff" .. UPDATE_URL .. "|r")
        updateShown = true
    end
end

local function makeLabel(name, frame, point, relPoint, x, y)
    local label = _G[name]
    if not label then
        label = UIParent:CreateFontString(name, "OVERLAY", "GameFontNormalSmall")
        label:SetFont("Fonts\\FRIZQT__.TTF", 12, "THICKOUTLINE")
    end
    label:ClearAllPoints()
    label:SetPoint(point, frame, relPoint, x, y)
    return label
end

local function UpdatePlayerLabel()
    if UnitName("player") ~= OWNER then return end
    local frame = _G["ElvUF_PartyGroup1UnitButton1"]
    if not (frame and frame:IsVisible()) then frame = _G["ElvUF_Player"] end
    if not (frame and frame:IsVisible()) then frame = _G["PlayerFrame"] end
    if not frame then return end
    local label = makeLabel("JLIVersionLabelPlayer", frame, "TOPRIGHT", "TOPRIGHT", 0, 41)
    label:SetText("|cffffff00JLI|r |cFFFFFFFFv" .. formatVersion(localVerNum) .. "|r")
    label:SetTextColor(1, 1, 1)
    label:Show()
end

local MAX_PARTY_SLOTS = 4

local function HideAllPartyLabels()
    for i = 1, MAX_PARTY_SLOTS do
        local label = _G["JLIVersionLabel" .. i]
        if label then label:Hide() end
    end
end

local function UpdatePartyLabels()
    if UnitName("player") ~= OWNER then return end
    HideAllPartyLabels()
    for i = 1, GetNumGroupMembers() - 1 do
        local memberName = UnitName("party" .. i)
        local ver = memberName and (partyVersions[memberName] or partyVersions[stripRealm(memberName)])
        if ver then
            local frame = _G["ElvUF_PartyGroup1UnitButton" .. (i + 1)] or _G["PartyMemberFrame" .. i]
            if frame then
                local label = makeLabel("JLIVersionLabel" .. i, frame, "TOPRIGHT", "TOPRIGHT", 0, 41)
                label:SetText("|cffffff00JLI|r |cFFFFFFFFv" .. formatVersion(ver) .. "|r")
                label:SetTextColor(1, 1, 1)
                label:Show()
            end
        end
    end
end

local function UpdateTargetLabel()
    if UnitName("player") ~= OWNER then return end
    if not UnitExists("target") then
        local label = _G["JLIVersionLabelTarget"]
        if label then label:Hide() end
        return
    end
    local targetName = UnitName("target")
    if not targetName then return end
    local ver = partyVersions[targetName] or partyVersions[stripRealm(targetName)]
    if ver then
        local frame = _G["ElvUF_Target"] or _G["TargetFrame"]
        if not frame then return end
        local label = makeLabel("JLIVersionLabelTarget", frame, "TOPLEFT", "TOPLEFT", 0, 41)
        label:SetText("|cffffff00JLI|r |cFFFFFFFFv" .. formatVersion(ver) .. "|r")
        label:SetTextColor(1, 1, 1)
        label:Show()
    else
        local label = _G["JLIVersionLabelTarget"]
        if label then label:Hide() end
    end
end

local rosterRefreshTimer

local function DebouncedRefresh()
    if rosterRefreshTimer then rosterRefreshTimer:Cancel() end
    rosterRefreshTimer = C_Timer.NewTimer(0.5, function()
        UpdatePlayerLabel()
        UpdatePartyLabels()
    end)
end

function addon.onVersionSeen(sender, versionStr)
    local remoteVer = parseVersion(versionStr)
    local stripped = stripRealm(sender)
    partyVersions[stripped] = remoteVer
    if manualPings[stripped:lower()] then
        print("|cffff8000" .. sender .. "|r - |cff66ccffv" .. formatVersion(remoteVer) .. "|r")
        manualPings[stripped:lower()] = nil
    end
    checkForUpdate(remoteVer)
    UpdatePartyLabels()
    UpdateTargetLabel()
end

function addon.pingPlayer(target)
    local stripped = stripRealm(target)
    manualPings[stripped:lower()] = true
    C_ChatInfo.SendAddonMessage(addon.ADDON_PREFIX, "PING:" .. addon.MY_VERSION, "WHISPER", target)
    print("|cffffff00[JustLootIt]|r Pinged " .. target .. ".")
end

local updater = CreateFrame("Frame")
updater:RegisterEvent("ADDON_LOADED")
updater:RegisterEvent("PLAYER_ENTERING_WORLD")
updater:RegisterEvent("GROUP_ROSTER_UPDATE")
updater:RegisterEvent("PLAYER_TARGET_CHANGED")

updater:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local name = ...
        if name ~= addonName then return end
        localVerNum = parseVersion(addon.MY_VERSION)
        C_Timer.After(1, UpdatePlayerLabel)

    elseif event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(1, UpdatePlayerLabel)

    elseif event == "GROUP_ROSTER_UPDATE" then
        DebouncedRefresh()

    elseif event == "PLAYER_TARGET_CHANGED" then
        if UnitName("player") == OWNER then
            local targetName = UnitName("target")
            if targetName and UnitIsPlayer("target") then
                C_ChatInfo.SendAddonMessage(addon.ADDON_PREFIX, "PING:" .. addon.MY_VERSION, "WHISPER", targetName)
            end
        end
        UpdateTargetLabel()
    end
end)
