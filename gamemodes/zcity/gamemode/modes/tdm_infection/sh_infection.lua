-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_infection\\sh_infection.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

MODE.base = "tdm"
MODE.name = "infection"
MODE.PrintName = "Infection"

MODE.CSBuyMenu = true
MODE.start_time = 2
MODE.BuyTime = 30
MODE.OutbreakDelay = 14
MODE.HourTime = 45
MODE.Hours = 7
MODE.ZombieRatio = 4
MODE.ConvulseTime = 16
MODE.InfectConvulseTime = 8
MODE.ZombieSpeed = 1.7
MODE.ZombieRespawn = 10
MODE.WallhackHour = 1
MODE.ZombieDamage = 2.5

function MODE.SongAt()
	return (zb.ROUND_START or 0) + MODE.BuyTime
end

function MODE.OutbreakAt()
	return MODE.SongAt() + MODE.OutbreakDelay
end

function MODE.DawnAt()
	return MODE.OutbreakAt() + MODE.Hours * MODE.HourTime
end

function MODE.InSong()
	local now = CurTime()
	return now >= MODE.SongAt() and now < MODE.OutbreakAt()
end

function zb.IsInfected(ply)
	return IsValid(ply) and ply:GetNWBool("infZombie", false)
end

function MODE:HG_MovementCalc_2(mul, ply, cmd, mv)
	if (zb.ROUND_STATE == 1) and MODE.InSong() then
		local attacks = bit.bor(IN_ATTACK, IN_ATTACK2)
		if cmd then cmd:RemoveKey(attacks) end
		if mv then mv:RemoveKey(attacks) end
	end
end

function MODE:PlayerCanLegAttack(ply)
	if MODE.InSong() then return false end
end

function MODE:PlayerSwitchWeapon(ply, oldWep, newWep)
	if MODE.InSong() and IsValid(newWep) and newWep:GetClass() ~= "weapon_hands_sh" then return true end
end
