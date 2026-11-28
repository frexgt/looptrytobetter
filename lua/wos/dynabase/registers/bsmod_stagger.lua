-- "addons\\loop\\lua\\wos\\dynabase\\registers\\bsmod_stagger.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
wOS.DynaBase:RegisterSource({
    Name = "ZCity | BSMod stagger animations",
    Type = WOS_DYNABASE.EXTENSION,
    Shared = "models/bms/cit_zom.mdl",
    Female = "models/bms/cit_zom.mdl",
    Male   = "models/bms/cit_zom.mdl"
})

hook.Add("PreLoadAnimations", "wOS.DynaBase.MountBSModStagger", function(gender)
    if gender == WOS_DYNABASE.SHARED or gender == WOS_DYNABASE.FEMALE or gender == WOS_DYNABASE.MALE then
        IncludeModel("models/bms/cit_zom.mdl")
    end
end)
