-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike_hostage\\sh_cstrike_hostage.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

MODE.base = "cstrike"
MODE.name = "cstrike_hostage"
MODE.PrintName = "Counter-Strike: Hostage"

MODE.ForceHostage = true

MODE.Chance = 0.03 -- fallback only: real chance is derived from cstrike in ChanceFunction (cstrike chance - 1%)
MODE.CooldownRounds = 5
