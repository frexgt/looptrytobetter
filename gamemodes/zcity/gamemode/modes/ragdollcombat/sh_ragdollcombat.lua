-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\ragdollcombat\\sh_ragdollcombat.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

MODE.name = "ragdollcombat"
MODE.PrintName = "Ragdoll Combat"

MODE.start_time = 10
MODE.ROUND_TIME = 600

MODE.Chance = 0.03

MODE.randomSpawns = true
MODE.GuiltDisabled = true
MODE.LootSpawn = false

MODE.ForBigMaps = true

function MODE:CanLaunch()
	return true
end
