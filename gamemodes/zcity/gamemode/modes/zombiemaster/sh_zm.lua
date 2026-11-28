-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\zombiemaster\\sh_zm.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

MODE.name = "zm"
MODE.PrintName = "Zombie Master"

MODE.GuardTime = 480
MODE.EvacTime = 60
MODE.EvacRadius = 320
MODE.EvacDistance = 2200

MODE.StartPoints = 120
MODE.BaseCap = 300
MODE.Regen = 3
MODE.KillPoints = 50
MODE.KillCap = 25
MODE.GuardPoints = 200
MODE.GuardCap = 100

MODE.MinSpawnDist = 420
MODE.SightDist = 2600

MODE.ZombieTypes = {
	{name = "Shambler", class = "terminator_nextbot_zambie", cost = 20},
	{name = "Runner", class = "terminator_nextbot_zambiefast", cost = 30},
	{name = "Boomer", class = "terminator_nextbot_zambieboomer", cost = 60},
	{name = "Reanimator", class = "terminator_nextbot_zambiereanimator", cost = 60},
}

MODE.Abilities = {
	{id = "kill", name = "Remove", cost = 0, target = "zombie"},
	{id = "possess", name = "Possess", cost = 25, target = "zombie"},
	{id = "sleep", name = "Sleep / Wake", cost = 5, target = "sleep"},
	{id = "grenade", name = "Grenade", cost = 80, target = "zombie"},
	{id = "trap", name = "Door trap", cost = 30, target = "door"},
	{id = "box", name = "Fake crate", cost = 40, target = "ground"},
}

MODE.PossessTime = 4
MODE.PossessHealthMul = 3
MODE.PossessDamageMul = 1.8
MODE.PossessSpeed = 1.3
MODE.CommandRadius = 1000
MODE.CommandTime = 20

MODE.FearRadius = 700
MODE.FearFull = 6
MODE.FearPanic = 0.8

MODE.TrapLockTime = 10
MODE.TrapRadius = 90
MODE.GrenadeRadius = 110
MODE.CrateModel = "models/props_junk/wood_crate001a.mdl"

function MODE.Tools()
	local list = {}
	for i, def in ipairs(MODE.ZombieTypes) do
		list[i] = {kind = "spawn", index = i, name = def.name, cost = def.cost, target = "ground"}
	end
	for _, def in ipairs(MODE.Abilities) do
		list[#list + 1] = {kind = "ability", id = def.id, name = def.name, cost = def.cost, target = def.target}
	end
	return list
end

function zb.IsZMMaster(ply)
	return IsValid(ply) and ply:GetNWBool("zmMaster", false)
end

function zb.IsZMPossessed(ply)
	return zb.IsZMMaster(ply) and ply:Alive() and ply:GetNWBool("zmPossessed", false)
end

hook.Add("HG_MovementCalc_2", "ZM_PossessedSpeed", function(mul, ply)
	if not zb.IsZMPossessed(ply) then return end
	mul[1] = math.max(mul[1], zb.modes and zb.modes.zm and zb.modes.zm.PossessSpeed or 1.3)
end)
