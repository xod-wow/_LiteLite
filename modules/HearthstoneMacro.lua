-- Create hidden button to cycle through all the hearthstone toys owned, and
-- maintain a macro to click it that will update to show the icon of the one
-- it will cast.

local _, addon = ...

local MAX_ACCOUNT_MACROS = MAX_ACCOUNT_MACROS or Constants.MacroConsts.MAX_ACCOUNT_MACROS
local MAX_CHARACTER_MACROS = MAX_CHARACTER_MACROS or Constants.MacroConsts.MAX_CHARACTER_MACROS
local MAX_TOTAL_MACROS = MAX_ACCOUNT_MACROS + MAX_CHARACTER_MACROS

local HearthstoneToyButton = CreateFrame('Button', '_LLHS', nil, 'SecureActionButtonTemplate')
HearthstoneToyButton:RegisterForClicks('AnyDown', 'AnyUp')

local function IsMyMacro(index)
    local _, _, body = GetMacroInfo(index)
    return body and body:find("/click _LLHS", nil, true)
end

function HearthstoneToyButton:FindMacroIndex()
    for i = 1, MAX_TOTAL_MACROS do
        if IsMyMacro(i) then
            return i
        end
    end
end

function HearthstoneToyButton:UpdateMacro(itemID)
    local index = self:FindMacroIndex()
    local icon = select(5, C_Item.GetItemInfoInstant(itemID))
    if index and icon then
        local _, _, body = GetMacroInfo(index)
        if body and body:find("/click _LLHS", nil, true) then
            body = body:gsub("#showtooltip[^\n]*", "#showtooltip item:" .. itemID)
            EditMacro(index, nil, icon, body)
        end
    end
end

function HearthstoneToyButton:Shuffle()
    for i = #self.toys, 2, -1 do
        local r = math.random(i)
        self.toys[i], self.toys[r] = self.toys[r], self.toys[i]
    end
end

function HearthstoneToyButton:Advance()
    -- If we're in combat, just leave it on the same one.
    if InCombatLockdown() or #self.toys == 0 then
        return
    end

    for i = 1, #self.toys do
        local offset = ( (self.n or 0) + i - 1) % #self.toys + 1
        if self:IsUsable(self.toys[offset]) then
            self.n = offset
            break
        end
    end

    if self.n == nil then
        return
    end

    local itemID = self.toys[self.n]
    self:SetAttribute('toy', itemID)
    -- Editing a macro while it's running is bad juju. There is a theoretical
    -- race condition here if combat begins before the next frame.
    C_Timer.After(0, function () self:UpdateMacro(itemID) end)

    -- Not bothering to wait for it to load. Assume the actionbutton is
    -- keeping it cached, or just don't print anything.
    self:SetScript('PreClick',
        function ()
            local name = C_Item.GetItemInfo(itemID)
            if name then addon.printf(name) end
        end)
end

-- It would be possible to compare the text from the Hearthstone item (6948)
-- tooltip "Returns you to <location>" and see if it's also on the toy. But
-- then you have to wait for the tooltip info for both to load and THAT is a
-- huge pain.

-- https://www.wowhead.com/items?filter=216:107;1:0;0:Hearthstone+Location#0-1+20

local HearthstoneItemOverride = {
    [118427] = false,       -- Autographed Hearthstone Card
    [140192] = false,       -- Dalaran Hearthstone
    [110560] = false,       -- Garrison Hearthstone
    [119210] = false,       -- Hearthstone Board
    [119211] = false,       -- Hearthstone Card: Lord Jaraxxus
    [211946] = false,       -- Hearthstone Game Table

    [190237] = true,        -- Broker Translocation Matrix
    [ 93672] = true,        -- Dark Portal (hidden unless known)
    [210455] = true,        -- Draenic Hologem
    [ 54452] = true,        -- Ethereal Portal
    [264367] = true,        -- Mycomancer's Hearthspore
    [263489] = true,        -- Naaru's Enfold (hidden unless known)
    [206195] = true,        -- Path of the Naaru
    [235016] = true,        -- Redeployment Module
    [212337] = true,        -- Stone of the Hearth
    [ 64488] = true,        -- The Innkeeper's Daughter
    [142542] = true,        -- Tome of Town Portal
    [183716] = true,        -- Venthyr Sinstone
}

function HearthstoneToyButton:IsHearthstone(item)
    local itemID = item:GetItemID()
    if HearthstoneItemOverride[itemID] ~= nil then
        return HearthstoneItemOverride[itemID]
    end
    if item:GetItemName():find('Hearthstone') then
        return true
    end
    return false
end

function HearthstoneToyButton:IsUsable(id)
    if not PlayerHasToy(id) then
        return false
    elseif id == 210455 then
        -- Draenic Hologem requires Draenei or Lightforged Draenei
        local _, _, race = UnitRace('player')
        return (race == 11 or race == 30)
    else
        return true
    end
end

function HearthstoneToyButton:CheckToy(itemID)
    local item = Item:CreateFromItemID(itemID)
    if item:IsItemEmpty() then
        return
    end
    item:ContinueOnItemLoad(
        function ()
            if self:IsHearthstone(item) then
                table.insert(self.toys, item:GetItemID())
                self:Shuffle()
                if self.n == nil then
                    self:Advance()
                end
            end
        end)
end

function HearthstoneToyButton:OnEvent(event, ...)
    if event == 'TOYS_UPDATED' then
        -- Note that TOYS_UPDATED only means the server returned the toyIndex
        -- to itemID mapping. Item details must be requested separately.
        local itemID = ...
        if itemID then
            self:CheckToy(itemID)
        end
    end
end

function HearthstoneToyButton:Initialize()
    self.toys = {}
    self.n = nil

    self:SetAttribute('type', 'toy')
    self:SetAttribute('typerelease', 'toy')
    self:SetAttribute('pressAndHoldAction', true)
    self:SetScript('PostClick', function () self:Advance() end)

    -- In an ideal world you could query toys bypassing the filter.
    C_ToyBox.SetFilterString('')
    C_ToyBoxInfo.SetDefaultFilters()

    -- Will trigger TOYS_UPDATED for any unknown index -> itemID mappings
    for i = 1, C_ToyBox.GetNumFilteredToys() do
        local itemID = C_ToyBox.GetToyFromIndex(i)
        if itemID > 0 then
            self:CheckToy(itemID)
        end
    end

    self:RegisterEvent('TOYS_UPDATED')
    self:SetScript('OnEvent', self.OnEvent)
end

local function SlashCommand()
    _LiteLiteTable:Reset()
    _LiteLiteTable:SetAutoWidth(true)
    _LiteLiteTable:Setup("Hearthstone Toys", { "Name" })
    _LiteLiteTable:SetEnableSort(true)
    _LiteLiteTable:SetSortColumn(-4)
    for _, itemID in ipairs(HearthstoneToyButton.toys) do
        local item = Item:CreateFromItemID(itemID)
        if not item:IsItemEmpty() then
            item:ContinueOnItemLoad(function () _LiteLiteTable:AddRow({ item:GetItemLink() }) end)
        end
    end
    _LiteLiteTable:Show()
end

local info = {
    Initialize = function () HearthstoneToyButton:Initialize() end,
    SlashCommands = { ["hs"] = SlashCommand },
}
addon.RegisterModule('HearthstoneMacro', info)
