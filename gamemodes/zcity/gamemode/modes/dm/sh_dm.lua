-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\dm\\sh_dm.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal

local MODE = MODE

MODE.MapSize = 7500
MODE.GraceTime = 20
MODE.KillTime = 90
MODE.FinalTime = 60
MODE.ZoneTimeToShrink = 300
MODE.ZonePadding = 4096
MODE.ZoneMinFraction = 0.06

function MODE.GetZoneRadius()
	if !zonedistance or !isnumber(zonedistance) then return 0xFFFFFFFF /*UUUUUUUUUUUUUUUUUCK*/ end
	local dist = zonedistance + MODE.ZonePadding

	return (dist * math.max(((zb.ROUND_START + MODE.ZoneTimeToShrink) - CurTime()) / MODE.ZoneTimeToShrink, MODE.ZoneMinFraction))
end

function MODE:HG_MovementCalc_2( mul, ply, cmd, mv )
    if (zb.ROUND_START or 0) + 20 > CurTime() and cmd then 
        cmd:RemoveKey(IN_ATTACK)
        cmd:RemoveKey(IN_ATTACK2)
        if mv then
            mv:RemoveKey(IN_ATTACK)
            mv:RemoveKey(IN_ATTACK2)
        end

        if IsValid(ply) and IsValid(ply:GetWeapon("weapon_hands_sh")) then
            cmd:SelectWeapon(ply:GetWeapon("weapon_hands_sh"))
            if SERVER then ply:SelectWeapon("weapon_hands_sh") end
        end
    end
end

function MODE:PlayerCanLegAttack( ply )
	if (zb.ROUND_START or 0) + 20 > CurTime() then
		return false
	end
end