local addonName, addon = ...

local function clr(hex) return "|cFF" .. hex end
local C_TITLE  = clr("80FFFF")
local C_HEADER = clr("FF8000")
local C_GREY   = clr("A0A0A0")
local C_RESET  = "|r"

local PAD = 16

local panel = CreateFrame("Frame", "JustLootItOptionsPanel", UIParent)
panel.name = "JustLootIt"

local scrollFrame = CreateFrame("ScrollFrame", "JustLootItOptionsScroll", panel, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -4)
scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -27, 4)

local content = CreateFrame("Frame", nil, scrollFrame)
content:SetPoint("TOPLEFT")
content:SetSize(600, 10)
scrollFrame:SetScrollChild(content)

scrollFrame:SetScript("OnSizeChanged", function(self, w)
    content:SetWidth(w)
end)

local function rule(y)
    local line = content:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT",  content, "TOPLEFT",  PAD - 4, y)
    line:SetPoint("TOPRIGHT", content, "TOPRIGHT", -PAD,    y)
    line:SetColorTexture(0.4, 0.4, 0.45, 0.6)
    return line
end

local curY = -PAD

local resetBtn = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
resetBtn:SetSize(140, 22)
resetBtn:SetPoint("TOPRIGHT", content, "TOPRIGHT", -PAD, curY)
resetBtn:SetText("Reset to Defaults")

local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, curY)
title:SetPoint("RIGHT", resetBtn, "LEFT", -8, 0)
title:SetJustifyH("LEFT")
title:SetText(C_TITLE .. "JustLootIt" .. C_RESET)

local byline = content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
byline:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
byline:SetText("Version " .. tostring(addon.MY_VERSION))

curY = curY - 32 - 12
rule(curY)
curY = curY - 1 - 14

local generalHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
generalHeader:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, curY)
generalHeader:SetText(C_HEADER .. "General" .. C_RESET)

curY = curY - 14 - 8
local debugCb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
debugCb:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, curY)
local debugText = debugCb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
debugText:SetPoint("LEFT", debugCb, "RIGHT", 4, 1)
debugText:SetText("Enable Debug Output")
debugCb:SetScript("OnClick", function(self)
    addon.setDebug(self:GetChecked())
end)
debugCb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Enable Debug Output", 1, 1, 1)
    GameTooltip:AddLine("Prints extra detection/broadcast info to chat. Same as /jli debug.", 1, 0.82, 0, true)
    GameTooltip:Show()
end)
debugCb:SetScript("OnLeave", function() GameTooltip:Hide() end)

curY = curY - 24 - 4
local announceDungeonCb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
announceDungeonCb:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, curY)
local announceDungeonText = announceDungeonCb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
announceDungeonText:SetPoint("LEFT", announceDungeonCb, "RIGHT", 4, 1)
announceDungeonText:SetText("Announce in Dungeons")
announceDungeonCb:SetScript("OnClick", function(self)
    addon.setAnnounceDungeon(self:GetChecked())
end)
announceDungeonCb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Announce in Dungeons", 1, 1, 1)
    GameTooltip:AddLine("Posts a \"NAME can loot the X\" party message while inside a dungeon instance. Only the party leader's client ever sends it (one message per corpse), so this only does anything if you're the leader - or the leader isn't running JustLootIt, in which case nobody announces.", 1, 0.82, 0, true)
    GameTooltip:Show()
end)
announceDungeonCb:SetScript("OnLeave", function() GameTooltip:Hide() end)

curY = curY - 24 - 4
local announceRaidCb = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
announceRaidCb:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, curY)
local announceRaidText = announceRaidCb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
announceRaidText:SetPoint("LEFT", announceRaidCb, "RIGHT", 4, 1)
announceRaidText:SetText("Announce in Raids")
announceRaidCb:SetScript("OnClick", function(self)
    addon.setAnnounceRaid(self:GetChecked())
end)
announceRaidCb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Announce in Raids", 1, 1, 1)
    GameTooltip:AddLine("Posts a \"NAME can loot the X\" raid warning while inside a raid instance. Only the raid leader's (or assist's) client ever sends it (one message per corpse), so this only does anything if you're the leader - or the leader isn't running JustLootIt, in which case nobody announces.", 1, 0.82, 0, true)
    GameTooltip:Show()
end)
announceRaidCb:SetScript("OnLeave", function() GameTooltip:Hide() end)

curY = curY - 24 - 14
rule(curY)
curY = curY - 1 - 14

local actionsHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
actionsHeader:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, curY)
actionsHeader:SetText(C_HEADER .. "Actions" .. C_RESET)
curY = curY - 14 - 10

local ACTIONS = {
    { label = "Run Test",    desc = "Simulate loot tracking on your current target. Same as /jli test.",
      run = function() addon.doTest() end },
    { label = "Show Status", desc = "Print tracked corpses and known addon users to chat. Same as /jli status.",
      run = function() addon.doStatus() end },
    { label = "Who Check",   desc = "Print who in your group has the addon (and version). Same as /jli who.",
      run = function() addon.doWho() end },
}

local ACTION_BTN_W, ACTION_ROW_H = 130, 24
for _, act in ipairs(ACTIONS) do
    local btn = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    btn:SetSize(ACTION_BTN_W, 22)
    btn:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, curY)
    btn:SetText(act.label)
    btn:SetScript("OnClick", act.run)

    local desc = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("LEFT", btn, "RIGHT", 10, 0)
    desc:SetPoint("RIGHT", content, "RIGHT", -PAD, 0)
    desc:SetJustifyH("LEFT")
    desc:SetText(C_GREY .. act.desc .. C_RESET)

    curY = curY - ACTION_ROW_H
end

curY = curY - PAD
content:SetHeight(math.abs(curY))

resetBtn:SetScript("OnClick", function()
    addon.resetAllSettings()
    debugCb:SetChecked(false)
    announceDungeonCb:SetChecked(true)
    announceRaidCb:SetChecked(true)
end)

panel:SetScript("OnShow", function()
    debugCb:SetChecked(addon.getDebug())
    announceDungeonCb:SetChecked(addon.getAnnounceDungeon())
    announceRaidCb:SetChecked(addon.getAnnounceRaid())
end)

local settingsCategory
if Settings and Settings.RegisterCanvasLayoutCategory then
    settingsCategory = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(settingsCategory)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function addon.openSettingsPanel()
    if Settings and Settings.OpenToCategory and settingsCategory then
        Settings.OpenToCategory(settingsCategory:GetID())
        Settings.OpenToCategory(settingsCategory:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end
