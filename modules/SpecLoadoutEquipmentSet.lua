-- Automatically equip an equipment set that's named for the loadout
-- you switched to (well, Specname ' ' Loadoutname).

local _, addon = ...

local equipmentSetLoadoutDirty = nil

local function UpdateEquipmentSetForLoadout()
    if InCombatLockdown() then return end

    if not equipmentSetLoadoutDirty then return end

    equipmentSetLoadoutDirty = nil

    local specID, specName = PlayerUtil.GetCurrentSpecID()
    if not specID then return end

    local configID = C_ClassTalents.GetLastSelectedSavedConfigID(specID)
    if not configID then return end

    local info = C_Traits.GetConfigInfo(configID)
    if not info or info.type ~= Enum.TraitConfigType.Combat then return end

    local loadoutSetName = specName .. ' ' .. info.name
    local loadoutSetID = C_EquipmentSet.GetEquipmentSetID(loadoutSetName)

    if loadoutSetID then
        addon.printf('Change equipment set ' .. loadoutSetName)
        C_EquipmentSet.UseEquipmentSet(loadoutSetID)
        return
    end

    local specIndex = C_SpecializationInfo.GetSpecialization()
    if not specIndex then return end

    local specSetID = C_EquipmentSet.GetEquipmentSetForSpec(specIndex)
    if specSetID then
        local specSetName = C_EquipmentSet.GetEquipmentSetInfo(specSetID)
        addon.printf('Change equipment set ' .. specSetName)
        C_EquipmentSet.UseEquipmentSet(specSetID)
        return
    end
end

local function UpdateEquipmentSet()
    equipmentSetLoadoutDirty = true
    C_Timer.After(0, UpdateEquipmentSetForLoadout)
end

local function OnEvent(_self, event, ...)
    if event == 'TRAIT_CONFIG_UPDATED' then
        local id = ...
        if id == C_ClassTalents.GetActiveConfigID() then
            :UpdateEquipmentSet()
        end
    elseif event == 'ACTIVE_TALENT_GROUP_CHANGED' then
        UpdateEquipmentSet()
    elseif event == 'PLAYER_REGEN_ENABLED' then
        UpdateEquipmentSetForLoadout()
    end
end

local function Initialize()
    local eventFrame = CreateFrame('Frame')
    eventFrame:RegisterEvent('TRAIT_CONFIG_UPDATED')
    eventFrame:RegisterEvent('ACTIVE_TALENT_GROUP_CHANGED')
    eventFrame:RegisterEvent('PLAYER_REGEN_ENABLED')
    eventFrame:SetScript('OnEvent', OnEvent)
end

addon.RegisterModule('SpecLoadoutEquipmentSet', { Initialize=Initialize })
