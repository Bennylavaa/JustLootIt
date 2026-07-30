local addonName, addon = ...

local GATHERABLE_IDS = {
    --MC
    [11673]  = { name = "Ancient Core Hound", prof = "skin" },

    --Hellfire Ramparts
    [17280] = { name = "Shattered Hand Warhound", prof = "skin" },

    --The Blood Furnace
    [17401] = { name = "Felhound Manastalker", prof = "skin" },

    --The Underbog
    [17723] = { name = "Bog Giant", prof = "herb" },
    [17731] = { name = "Fen Ray", prof = "skin" },
    [17724] = { name = "Underbat", prof = "skin" },
    [17734] = { name = "Underbog Lord", prof = "herb" },
    [17725] = { name = "Underbog Lurker", prof = "herb" },
    [17871] = { name = "Underbog Shambler", prof = "herb" },

    --Sethekk Halls
    [19428] = { name = "Cobalt Serpent", prof = "skin" },

    --The Steamvault
    [21694] = { name = "Bog Overlord", prof = "herb" },

    --Shadow Labyrinth
    [18642] = { name = "Fel Guardhound", prof = "skin" },

    --The Shattered Halls
    [17669] = { name = "Rabid Warhound", prof = "skin" },

    --The Black Morass
    [17952] = { name = "Darkwater Crocolisk", prof = "skin" },
    [21697] = { name = "Infinite Chrono-Lord", prof = "skin" },
    [21104] = { name = "Rift Keeper", prof = "skin" },
    [21148] = { name = "Rift Keeper", prof = "skin" },
    [17839] = { name = "Rift Lord", prof = "skin" },
    [21140] = { name = "Rift Lord", prof = "skin" },
    [18982] = { name = "Sable Jaguar", prof = "skin" },

    --The Arcatraz
    [20866] = { name = "Soul Devourer", prof = "skin" },
    [20906] = { name = "Phase-Hunter", prof = "skin" },

    --Kara
    [21251] = { name = "Dreadbeast", prof = "skin" },
    [16174] = { name = "Greater Shadowbat", prof = "skin" },
    [16178] = { name = "Phase Hound", prof = "skin" },
    [16173] = { name = "Shadowbat", prof = "skin" },
    [16176] = { name = "Shadowbeast", prof = "skin" },
    [16175] = { name = "Vampiric Shadowbat", prof = "skin" },

    --SSC
    [21251] = { name = "Underbog Colossus", prof = "herb" },

    --TK
    [20039] = { name = "Phoenix-Hawk", prof = "skin" },
    [20038] = { name = "Phoenix-Hawk Hatchling", prof = "skin" },
}

local PROF_VERB = {
    skin = "skinned",
    herb = "herbed",
    mine = "mined",
}

local ADDON_PREFIX = "JustLootIt"

local GetAddOnMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local MY_VERSION = GetAddOnMetadata(ADDON_PREFIX, "Version") or "?"
addon.ADDON_PREFIX = ADDON_PREFIX
addon.MY_VERSION = MY_VERSION

local DEBUG = false

local function dprint(msg)
    if DEBUG then
        print("|cff888888[JLI debug]|r " .. tostring(msg))
    end
end

function addon.getDebug() return DEBUG end
function addon.setDebug(enabled)
    DEBUG = enabled and true or false
    print("|cffffff00[JustLootIt]|r debug " .. (DEBUG and "ON" or "OFF"))
end

local function ensureDB()
    JustLootItDB = JustLootItDB or {}
    if JustLootItDB.announceInDungeon == nil then
        if JustLootItDB.announceInChat ~= nil then
            JustLootItDB.announceInDungeon = JustLootItDB.announceInChat
        else
            JustLootItDB.announceInDungeon = true
        end
    end
    if JustLootItDB.announceInRaid == nil then
        if JustLootItDB.announceInChat ~= nil then
            JustLootItDB.announceInRaid = JustLootItDB.announceInChat
        else
            JustLootItDB.announceInRaid = true
        end
    end
    JustLootItDB.announceInChat = nil
    return JustLootItDB
end

function addon.getAnnounceDungeon() return ensureDB().announceInDungeon end
function addon.setAnnounceDungeon(enabled)
    ensureDB().announceInDungeon = enabled and true or false
    print("|cffffff00[JustLootIt]|r dungeon chat announcement " .. (addon.getAnnounceDungeon() and "ON" or "OFF"))
end

function addon.getAnnounceRaid() return ensureDB().announceInRaid end
function addon.setAnnounceRaid(enabled)
    ensureDB().announceInRaid = enabled and true or false
    print("|cffffff00[JustLootIt]|r raid chat announcement " .. (addon.getAnnounceRaid() and "ON" or "OFF"))
end

local function class_colored_name(name)
    if not name then return name end
    local _, classToken = UnitClass(name)
    if not classToken then return name end
    local color = C_ClassColor.GetClassColor(classToken)
    if not color then return name end
    return color:WrapTextInColorCode(name)
end

local lootStatus = {}

local confirmedGUIDs = {}

local clearedGUIDs = {}

local addonUsers = {}

local announcedGUIDs = {}

function addon.resetAllSettings()
    addon.setDebug(false)
    addon.setAnnounceDungeon(true)
    addon.setAnnounceRaid(true)
end

local function group_channel()
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
    return nil
end

local function in_group()
    return IsInRaid() or IsInGroup()
end

local function broadcast(msg)
    local channel = group_channel()
    if channel then
        C_ChatInfo.SendAddonMessage(ADDON_PREFIX, msg, channel)
    else
        dprint("broadcast skipped, not in a group: " .. msg)
    end
end

local function broadcast_ping()
    if GetGuildInfo("player") then
        C_ChatInfo.SendAddonMessage(ADDON_PREFIX, "PING:" .. MY_VERSION, "GUILD")
    end
    broadcast("PING:" .. MY_VERSION)
end

local function roster_names()
    local names = {}
    local seen = {}
    local function add(name)
        if name and not seen[name] then
            seen[name] = true
            table.insert(names, name)
        end
    end

    add(UnitName("player"))
    if IsInRaid() then
        for i = 1, 40 do add(UnitName("raid" .. i)) end
    elseif IsInGroup() then
        for i = 1, 4 do add(UnitName("party" .. i)) end
    end

    return names
end

local function warning_channel()
    if IsInRaid() then return "RAID_WARNING" end
    if IsInGroup() then return "PARTY" end
    return nil
end

local function announce_lootable(guid, mobName, looterName, verb)
    local _, instanceType = IsInInstance()
    if instanceType == "raid" then
        if not addon.getAnnounceRaid() then return end
    elseif instanceType == "party" then
        if not addon.getAnnounceDungeon() then return end
    end
    if not UnitIsGroupLeader("player") then return end
    if announcedGUIDs[guid] then return end
    announcedGUIDs[guid] = true

    local channel = warning_channel()
    if not channel then
        dprint("group chat skipped, not in a group: announce for " .. mobName)
        return
    end

    local raidMsg = "{circle} " .. looterName .. " can loot the " .. mobName .. " so it can be " .. verb .. " {circle}"
    SendChatMessage(raidMsg, channel, nil, nil)
end

local LOOT_RIGHTS_TIMEOUT = 120

local function clear_lootable(guid)
    clearedGUIDs[guid] = true
    if not lootStatus[guid] then return end
    dprint("clearing loot status for " .. guid)
    lootStatus[guid] = nil
    broadcast("CLEAR:" .. guid)
end

local function schedule_expiry(guid)
    C_Timer.After(LOOT_RIGHTS_TIMEOUT, function()
        if lootStatus[guid] then
            dprint("loot status expired (no clear detected) for " .. guid)
            clear_lootable(guid)
        end
    end)
end

local function report_lootable(guid, mob)
    local myName = UnitName("player")
    confirmedGUIDs[guid] = true
    lootStatus[guid] = { looter = myName, mobName = mob.name }

    if mob.prof then
        local verb = PROF_VERB[mob.prof]
        print("|cffffff00[JustLootIt]|r You can loot the " .. mob.name .. " - loot it so it can be " .. verb .. "!")
        announce_lootable(guid, mob.name, myName, verb)
    else
        print("|cffffff00[JustLootIt]|r You can loot the " .. mob.name .. "!")
    end

    broadcast("LOOT:" .. guid .. ":" .. myName .. ":" .. mob.name .. ":" .. (mob.prof or ""))
    schedule_expiry(guid)
end

local function report_possible_looters(guid, mob)
    if confirmedGUIDs[guid] or lootStatus[guid] then
        dprint("skipping possible-looter fallback, already confirmed: " .. guid)
        return
    end

    local possible = {}
    for _, name in ipairs(roster_names()) do
        if not addonUsers[name] then
            table.insert(possible, name)
        end
    end

    dprint("possible-looter fallback for " .. mob.name .. ": " .. (#possible > 0 and table.concat(possible, ", ") or "(everyone confirmed on addon, no fallback needed)"))

    if #possible == 0 then return end

    lootStatus[guid] = { possible = possible, mobName = mob.name }
end

local function check_loot_rights(guid, mob)
    if clearedGUIDs[guid] then
        dprint("check_loot_rights(" .. guid .. ") skipped, already cleared")
        return
    end
    local canLoot = CanLootUnit(guid)
    dprint("check_loot_rights(" .. guid .. ") CanLootUnit=" .. tostring(canLoot))
    if canLoot then
        report_lootable(guid, mob)
    end
end

local openLootGUID = nil

local lootSlotsRemaining = 0

local rosterPingTimer = nil

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("GROUP_ROSTER_UPDATE")
f:RegisterEvent("CHAT_MSG_ADDON")
f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
f:RegisterEvent("LOOT_READY")
f:RegisterEvent("LOOT_SLOT_CLEARED")
f:RegisterEvent("LOOT_CLOSED")
f:RegisterEvent("UNIT_LOOT")

f:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        C_ChatInfo.RegisterAddonMessagePrefix(ADDON_PREFIX)
        broadcast_ping()

        GameTooltip:HookScript("OnTooltipSetUnit", function(tooltip)
            local _, unit = tooltip:GetUnit()
            if not unit or not UnitExists(unit) or not UnitIsDead(unit) then
                dprint("tooltip hook: skipped (unit=" .. tostring(unit) ..
                    ", exists=" .. tostring(unit and UnitExists(unit)) ..
                    ", dead=" .. tostring(unit and UnitIsDead(unit)) .. ")")
                return
            end

            local guid = UnitGUID(unit)
            local status = lootStatus[guid]
            dprint("tooltip hook: unit=" .. unit .. " guid=" .. tostring(guid) .. " status=" .. tostring(status ~= nil))
            if not status then return end

            C_Timer.After(0, function()
                if not tooltip:IsShown() then return end
                local _, curUnit = tooltip:GetUnit()
                if curUnit ~= unit or UnitGUID(curUnit) ~= guid then return end

                tooltip:AddLine(" ")
                if status.looter then
                    tooltip:AddLine("Lootable by: " .. class_colored_name(status.looter))
                elseif status.possible then
                    local shown = {}
                    for i = 1, math.min(10, #status.possible) do
                        shown[i] = class_colored_name(status.possible[i])
                    end
                    if #status.possible <= 10 then
                        tooltip:AddLine("Possible Looters: " .. table.concat(shown, ", "), 1, 1, 1, true)
                    else
                        tooltip:AddLine("Possible Looters: " .. table.concat(shown, ", ") .. " and " .. (#status.possible - 10) .. " more", 1, 1, 1, true)
                    end
                end
                tooltip:Show()
            end)
        end)
        return
    end

    if event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE" then
        if rosterPingTimer then rosterPingTimer:Cancel() end
        rosterPingTimer = C_Timer.NewTimer(2, broadcast_ping)
        return
    end

    if event == "CHAT_MSG_ADDON" then
        local prefix, text, _, sender = ...
        if prefix ~= ADDON_PREFIX then return end

        sender = Ambiguate and Ambiguate(sender, "short") or sender

        local msgType, rest = strsplit(":", text, 2)

        if msgType == "PING" then
            local theirVersion = (rest and rest ~= "") and rest or "?"
            addonUsers[sender] = theirVersion
            dprint("received PING from " .. sender .. " (v" .. theirVersion .. "), replying PONG")
            C_ChatInfo.SendAddonMessage(ADDON_PREFIX, "PONG:" .. MY_VERSION, "WHISPER", sender)
            if addon.onVersionSeen then addon.onVersionSeen(sender, theirVersion) end
            return
        end

        if msgType == "PONG" then
            local theirVersion = (rest and rest ~= "") and rest or "?"
            addonUsers[sender] = theirVersion
            dprint("received PONG from " .. sender .. " (v" .. theirVersion .. ")")
            if addon.onVersionSeen then addon.onVersionSeen(sender, theirVersion) end
            return
        end

        if not addonUsers[sender] then addonUsers[sender] = "?" end

        if msgType == "LOOT" then
            local guid, looter, mobName, prof = strsplit(":", rest)
            if guid and looter and mobName and not clearedGUIDs[guid] then
                dprint("received LOOT from " .. sender .. ": " .. mobName .. " -> " .. looter)
                confirmedGUIDs[guid] = true
                lootStatus[guid] = { looter = looter, mobName = mobName }
                if prof and prof ~= "" then
                    announce_lootable(guid, mobName, looter, PROF_VERB[prof] or "looted")
                end
                schedule_expiry(guid)
            end
        elseif msgType == "CLEAR" then
            dprint("received CLEAR from " .. sender .. " for " .. tostring(rest))
            clearedGUIDs[rest] = true
            lootStatus[rest] = nil
        end
        return
    end

    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if not in_group() then return end

        local _, subevent, _, _, _, _, _, destGUID, destName = CombatLogGetCurrentEventInfo()
        if subevent ~= "UNIT_DIED" then return end
        if not (destGUID:match("^Creature%-") or destGUID:match("^Vehicle%-")) then return end

        local _, _, _, _, _, npcID = strsplit("-", destGUID)
        local mob = GATHERABLE_IDS[tonumber(npcID)] or (destName and { name = destName })
        if not mob then return end

        dprint("mob died: " .. mob.name .. " (" .. destGUID .. ")")

        C_Timer.After(1, function()
            check_loot_rights(destGUID, mob)
        end)

        C_Timer.After(3, function()
            report_possible_looters(destGUID, mob)
        end)
        return
    end

    if event == "LOOT_OPENED" then
        local guid = UnitGUID("target")
        openLootGUID = guid
        lootSlotsRemaining = GetNumLootItems()
        dprint("loot opened on " .. tostring(guid) .. " (" .. lootSlotsRemaining .. " slot(s))")

        if guid and in_group() then
            local _, _, _, _, _, npcID = strsplit("-", guid)
            local mob = GATHERABLE_IDS[tonumber(npcID)] or (UnitName("target") and { name = UnitName("target") })
            if mob then
                check_loot_rights(guid, mob)
            end
        end
        return
    end

    if event == "LOOT_SLOT_CLEARED" then
        lootSlotsRemaining = math.max(0, lootSlotsRemaining - 1)
        return
    end

    if event == "LOOT_CLOSED" then
        local guid = openLootGUID
        local slotsLeft = lootSlotsRemaining
        openLootGUID = nil
        if not guid or not lootStatus[guid] then return end

        if slotsLeft > 0 and CanLootUnit(guid) then
            dprint("loot window closed with " .. slotsLeft .. " slot(s) still unlooted on " .. guid .. ", still mine - not clearing")
            print("|cffffff00[JustLootIt]|r You closed the loot window without taking everything - loot it fully so it can be gathered!")
            return
        end

        clear_lootable(guid)
        return
    end

    if event == "UNIT_LOOT" then
        local unitGUID, hasLoot = ...
        dprint("UNIT_LOOT: guid=" .. tostring(unitGUID) .. " hasLoot=" .. tostring(hasLoot))
        if not hasLoot and lootStatus[unitGUID] then
            clear_lootable(unitGUID)
        end
        return
    end
end)

function addon.doTest()
    if not UnitExists("target") then
        print("|cffffff00[JustLootIt]|r target a dead, lootable corpse first.")
        return
    end
    if not UnitIsDead("target") then
        print("|cffffff00[JustLootIt]|r target isn't dead.")
        return
    end

    local guid = UnitGUID("target")
    local fakeMob = { name = UnitName("target") or "Test Mob", prof = "skin" }
    local canLoot = CanLootUnit(guid)

    print("|cffffff00[JustLootIt]|r test: " .. fakeMob.name .. " CanLootUnit=" .. tostring(canLoot))

    if canLoot then
        report_lootable(guid, fakeMob)
    else
        report_possible_looters(guid, fakeMob)
    end
end

function addon.doStatus()
    print("|cffffff00[JustLootIt]|r tracked corpses:")
    local count = 0
    for guid, status in pairs(lootStatus) do
        count = count + 1
        if status.looter then
            print("  " .. (status.mobName or guid) .. " -> lootable by " .. status.looter)
        elseif status.possible then
            print("  " .. (status.mobName or guid) .. " -> possible: " .. table.concat(status.possible, ", "))
        end
    end
    if count == 0 then print("  (none)") end

    local users = {}
    for name, version in pairs(addonUsers) do table.insert(users, name .. " (v" .. version .. ")") end
    print("known addon users: " .. (#users > 0 and table.concat(users, ", ") or "(none yet)"))
end

function addon.doWho()
    print("|cffffff00[JustLootIt]|r JustLootIt check for your group:")

    local roster = roster_names()
    local myName = UnitName("player")

    for _, name in ipairs(roster) do
        if name == myName then
            print("  " .. class_colored_name(name) .. " - v" .. MY_VERSION .. " (you)")
        elseif addonUsers[name] then
            print("  " .. class_colored_name(name) .. " - v" .. addonUsers[name])
        else
            print("  " .. class_colored_name(name) .. " - |cffff0000no addon detected|r")
        end
    end

    if #roster <= 1 then
        print("  (not in a group - only showing yourself)")
    end
end

SLASH_JUSTLOOTIT1 = "/jli"
SLASH_JUSTLOOTIT2 = "/justlootit"
SlashCmdList["JUSTLOOTIT"] = function(rawMsg)
    local original = strtrim(rawMsg or "")
    local msg = original:lower()

    if msg == "debug" then
        addon.setDebug(not DEBUG)
    elseif msg == "test" then
        addon.doTest()
    elseif msg == "status" then
        addon.doStatus()
    elseif msg == "who" then
        addon.doWho()
    elseif msg:match("^ping%s+%S+") then
        local target = original:match("^%a+%s+(%S+)")
        if addon.pingPlayer then addon.pingPlayer(target) end
    elseif msg == "options" or msg == "config" or msg == "settings" then
        if addon.openSettingsPanel then addon.openSettingsPanel() end
    else
        print("|cffffff00[JustLootIt]|r Commands:")
        print("  /jli test        - simulate loot tracking on your current target")
        print("  /jli status      - show tracked corpses and known addon users")
        print("  /jli who         - check who in your group has the addon")
        print("  /jli ping NAME   - whisper-check one player's addon version")
        print("  /jli debug       - toggle verbose debug logging")
        print("  /jli options     - open the JustLootIt settings window")
    end
end
