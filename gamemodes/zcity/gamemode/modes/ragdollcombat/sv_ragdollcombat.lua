if CLIENT then return end

local MODE = MODE

function MODE:Intermission()
	game.CleanUpMap()
end

function MODE:GiveEquipment()
	for _, ply in ipairs(zb:CheckPlaying()) do ply:Give("weapon_hands_sh") end
end

util.AddNetworkString("ragdollcombat_start")
util.AddNetworkString("ragdollcombat_roundend")

function MODE:RoundStart()
	local combat = GetConVar("hg_ragdollcombat")
	self.PreviousCombat = combat:GetString()
	combat:SetBool(true)
	for _, ply in player.Iterator() do
		if not ply:Alive() then continue end
		ply:Give("weapon_hands_sh")
		if not IsValid(ply.FakeRagdoll) then hg.Fake(ply) end
	end
	net.Start("ragdollcombat_start")
	net.Broadcast()
end

function MODE:ShouldRoundEnd()
	local alive = zb:CheckAlive()
	return #alive <= 1 or CurTime() >= zb.ROUND_START + self.ROUND_TIME
end

function MODE:EndRound()
	if self.PreviousCombat then
		GetConVar("hg_ragdollcombat"):SetString(self.PreviousCombat)
		self.PreviousCombat = nil
	end
	local alive = zb:CheckAlive()
	net.Start("ragdollcombat_roundend")
	net.WriteEntity(#alive == 1 and alive[1] or NULL)
	net.Broadcast()
end
