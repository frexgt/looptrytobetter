-- "addons\\loop\\lua\\wos\\dynabase\\registers\\loop_parkour_anims.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MALE_ANIMS = "models/tp_climbanim.mdl"
local FEMALE_ANIMS = "models/tp_climbanim_f.mdl"

if wOS and wOS.DynaBase then
    wOS.DynaBase:RegisterSource({
        Name = "Loop Parkour Body anims (Male)",
        Type = WOS_DYNABASE.EXTENSION,
        Shared = MALE_ANIMS,
    })

    wOS.DynaBase:RegisterSource({
        Name = "Loop Parkour Body anims (Female)",
        Type = WOS_DYNABASE.EXTENSION,
        Female = FEMALE_ANIMS,
    })

    hook.Add("PreLoadAnimations", "wOS.DynaBase.MountLoopParkourAnimations", function(gender)
        if gender == WOS_DYNABASE.SHARED then
            IncludeModel(MALE_ANIMS)
        elseif gender == WOS_DYNABASE.FEMALE then
            IncludeModel(FEMALE_ANIMS)
        end
    end)
end
