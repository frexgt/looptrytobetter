-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\rampage\\sh_rampage.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal

local MODE = MODE

MODE.name = "rampage"

hook.Add("StartCommand", "RampageDisallowShooting", function(ply, mv)
	if zb.CROUND == "rampage" and (zb.ROUND_START or 0) + 5 > CurTime() then
		mv:RemoveKey(IN_ATTACK)
		mv:RemoveKey(IN_ATTACK2)
	end
end)

function MODE:PlayerCanLegAttack(ply)
	if zb.CROUND == "rampage" and (zb.ROUND_START or 0) + 5 > CurTime() then
		return false
	end
end
