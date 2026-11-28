-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\mtdm\\sh_mtdm.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

zb = zb or {}
zb.Points = zb.Points or {}

local function RegisterPointGroup(id, color)
	zb.Points[id] = zb.Points[id] or {}
	zb.Points[id].Color = color
	zb.Points[id].Name = id
end

RegisterPointGroup("MTDM_AudSpawn1", Color(125, 95, 225))
RegisterPointGroup("MTDM_AudSpawn2", Color(95, 145, 235))
RegisterPointGroup("MTDM_AudSpawn3", Color(165, 110, 240))
RegisterPointGroup("MTDM_AudSpawn4", Color(80, 90, 200))
RegisterPointGroup("MTDM_VagSpawn", Color(214, 138, 62))

MODE.name = "mtdm"
MODE.PrintName = "MTDM"
MODE.Description = "Nanotrasen auditors hunt the vagrants. Ten minutes, two sides, one winner."

MODE.start_time = 5
MODE.ROUND_TIME = 600
MODE.end_time = 9

MODE.Chance = 0.05
MODE.ForBigMaps = false

MODE.randomSpawns = true
MODE.OverrideSpawn = true
MODE.LootSpawn = false
MODE.GuiltDisabled = true

MODE.PrepTime = 60

MODE.TEAM_AUD = 0
MODE.TEAM_VAG = 1

MODE.TeamInfo = {
	[MODE.TEAM_AUD] = {name = "Auditors", color = Color(140, 105, 235)},
	[MODE.TEAM_VAG] = {name = "Vagrants", color = Color(205, 130, 60)},
}

MODE.DefaultTeamNames = {
	[MODE.TEAM_AUD] = "Players",
	[MODE.TEAM_VAG] = "Players2",
}

MODE.DefaultTeamColors = {
	[MODE.TEAM_AUD] = Color(255, 0, 0),
	[MODE.TEAM_VAG] = Color(0, 0, 255),
}

function MODE:CanLaunch()
	return true
end
