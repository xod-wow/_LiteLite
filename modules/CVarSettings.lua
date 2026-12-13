-- Just some random CVars, miscelleanous crap

local _, addon = ...

local function ApplySettings()
    SetCVar("autoLootDefault", true)

    if WOW_PROJECT_ID == 1 then
        SetCVar("AutoPushSpellToActionBar", 0)

        -- Setting this to zero causes ToT frame to show all debuffs not
        -- just the ones you can dispel
        SetCVar("showDispelDebuffs", 0)
    end

    SetCVar("raidFramesDisplayClassColor", true)
    SetCVar("raidFramesDisplayPowerBars", true)
    SetCVar("raidFramesDisplayOnlyHealerPowerBars", true)
    SetCVar("raidOptionDisplayMainTankAndAssist", false)
end

EventRegistry:RegisterFrameEventAndCallback('SETTINGS_LOADED', ApplySettings)
