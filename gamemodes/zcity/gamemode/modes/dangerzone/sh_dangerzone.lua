-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\dangerzone\\sh_dangerzone.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

MODE.name = "dangerzone"
MODE.PrintName = "Danger Zone"

MODE.GraceTime = 15
MODE.ZoneDelay = 30
MODE.ZoneTime = 300
MODE.ChipTime = 2

function MODE.GetZoneRadius()
	if not MODE.ZoneRadius then return 0xFFFFFFFF end

	local start = (zb.ROUND_START or CurTime()) + MODE.ZoneDelay
	local left = math.Clamp((start + MODE.ZoneTime - CurTime()) / MODE.ZoneTime, 0.03, 1)
	return MODE.ZoneRadius * left
end

function MODE:HG_MovementCalc_2(mul, ply, cmd, mv)
	if (zb.ROUND_START or 0) + MODE.GraceTime > CurTime() and cmd then
		cmd:RemoveKey(IN_ATTACK)
		cmd:RemoveKey(IN_ATTACK2)
		if mv then
			mv:RemoveKey(IN_ATTACK)
			mv:RemoveKey(IN_ATTACK2)
		end
	end
end

function MODE:PlayerCanLegAttack(ply)
	if (zb.ROUND_START or 0) + MODE.GraceTime > CurTime() then
		return false
	end
end
