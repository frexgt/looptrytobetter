if CLIENT then return end

local MODE = MODE

function MODE:Intermission()
	game.CleanUpMap()
end

function MODE:GiveEquipment()
	for _, ply in ipairs(zb:CheckPlaying()) do ply:Give("weapon_hands_sh") end
end

MODE.PrintName = "Rampage"
MODE.ROUND_TIME = 420
MODE.randomSpawns = true
MODE.GuiltDisabled = true

for _, name in ipairs({"rampage_start", "rampage_hunt", "rampage_end"}) do util.AddNetworkString(name) end

function MODE:CanLaunch()
	return #player.GetAll() >= 3
end

function MODE:RoundStart()
	local alive = zb:CheckAlive()
	self.Shooter = table.Random(alive)
	self.HuntAt = CurTime() + 15
	self.HuntStarted = false
	local shooter = self.Shooter
	for _, ply in ipairs(alive) do ply:Give("weapon_hands_sh") end
	if IsValid(shooter) then
		local gun = shooter:Give("weapon_akm")
		if IsValid(gun) then shooter:GiveAmmo(gun:GetMaxClip1() * 4, gun:GetPrimaryAmmoType(), true) end
	end
	net.Start("rampage_start")
	net.WriteUInt(IsValid(shooter) and 1 or 0, 4)
	if IsValid(shooter) then
		net.WriteEntity(shooter)
		net.WriteString("AKM")
	end
	net.Broadcast()
end

function MODE:Think()
	if zb.ROUND_STATE ~= 1 or self.HuntStarted or not self.HuntAt or CurTime() < self.HuntAt then return end
	self.HuntStarted = true
	net.Start("rampage_hunt")
	net.Broadcast()
end

function MODE:ShouldRoundEnd()
	return not IsValid(self.Shooter) or not self.Shooter:Alive() or #zb:CheckAlive() <= 1
		or CurTime() >= zb.ROUND_START + self.ROUND_TIME
end

function MODE:EndRound()
	local shooter = self.Shooter
	local valid = IsValid(shooter)
	local won = valid and shooter:Alive() and #zb:CheckAlive() == 1
	net.Start("rampage_end")
	net.WriteString(won and "shooter" or "survivors")
	net.WriteUInt(valid and 1 or 0, 4)
	if valid then net.WriteEntity(shooter) end
	net.Broadcast()
	self.Shooter, self.HuntAt = nil, nil
end
