-- Show spell/item/unit IDs in tooltips. This will bug the hell out in various
-- secret-ladent scenarios and is generally only useful for temporary debugging.

local _, addon = ...

local cvars = {
    "addonChallengeModeRestrictionsForced",
    "addonChatRestrictionsForced",
    "addonCombatRestrictionsForced",
    "addonEncounterRestrictionsForced",
}

local function Restrict(args)
    if args == "0" or args == "1" then
        local n = tonumber(args)
        for _, v in ipairs(cvars) do
            SetCVar(v, n)
        end
    else
        for _, v in ipairs(cvars) do
            addon.printf("%s: %s", v, GetCVar(v))
        end
    end
end

local moduleInfo = {
    SlashCommands = {
        ['restrict'] = Restrict,
    }
}
addon.RegisterModule('RestrictionsForced', moduleInfo)
