if CLIENT then return end

local MODE = MODE
MODE.ROUND_TIME = MODE.BuyTime + MODE.OutbreakDelay + MODE.Hours * MODE.HourTime
MODE.GuiltDisabled = true
MODE.StartMoney = 6500

for _, name in ipairs({"inf_start", "inf_song", "inf_outbreak", "inf_hour", "inf_dawn", "inf_reward", "inf_end"}) do
	util.AddNetworkString(name)
end
util.AddNetworkString("tdm_buyitem")

net.Receive("tdm_buyitem", function(_, ply)
	if CurrentRound() ~= MODE or zb.ROUND_STATE ~= 1 or CurTime() >= MODE.SongAt() then return end
	if not ply:Alive() or zb.IsInfected(ply) or (ply.InfNextBuy or 0) > CurTime() then return end
	ply.InfNextBuy = CurTime() + 0.15

	local request = net.ReadTable()
	local category, name, attachment = request[1], request[2], request[3]
	if not isstring(category) or not isstring(name) then return end
	local items = MODE.BuyItems[category]
	local item = items and items[name]
	if not istable(item) or (item.TeamBased ~= nil and item.TeamBased ~= ply:Team()) then return end

	local price = tonumber(item.Price)
	local money = ply:GetNWInt("TDM_Money", 0)
	if attachment then
		if not isstring(attachment) or item.Type ~= "Weapon" then return end
		local wep = ply:GetWeapon(item.ItemClass)
		if not IsValid(wep) or not hg.CanBuyAttachment(item.ItemClass, attachment) then return end
		local attachmentPrice = 50
		if not wep.attachments or money < attachmentPrice then return end
		hg.AddAttachmentForce(ply, wep, attachment)
		price = attachmentPrice
	else
		if not price or money < price then return end
		if item.Type == "Weapon" then
			if ply:HasWeapon(item.ItemClass) or not IsValid(ply:Give(item.ItemClass)) then return end
		elseif item.Type == "Armor" then
			if not hg.AddArmor(ply, item.ItemClass) then return end
		elseif item.Type == "Ammo" then
			local ammo = ents.Create(item.ItemClass)
			if not IsValid(ammo) then return end
			ammo:SetPos(ply:GetPos() + Vector(0, 0, 16))
			ammo:Spawn()
		else
			return
		end
	end
	ply:SetNWInt("TDM_Money", money - price)
end)

local function Broadcast(name)
	net.Start(name)
	net.Broadcast()
end

local function SetInfected(ply)
	ply:SetNWBool("infZombie", true)
	ply:SetNWBool("Infection_IsZombie", true)
	ply:SetTeam(1)
	if ply:Alive() then
		ply:StripWeapons()
		ply:SetPlayerClass("headcrabzombie")
		ply:Give("weapon_hands_sh")
	end
end

function MODE:Intermission()
	game.CleanUpMap()
	self.Outbreak, self.SongPlayed, self.Dawn, self.Winner = false, false, false, nil
	self.Hour = 0
	SetGlobalBool("inf_outbreak", false)
	SetGlobalBool("inf_dawn", false)
	SetGlobalInt("inf_hour", 0)
	SetGlobalFloat("inf_outbreak_at", 0)
	for _, ply in ipairs(zb:CheckPlaying()) do
		ply:SetTeam(0)
		ply:SetNWBool("infZombie", false)
		ply:SetNWBool("Infection_IsZombie", false)
		ply:SetNWFloat("infRespawnAt", 0)
		ply:SetNWInt("TDM_Money", self.StartMoney)
	end
end

function MODE:GiveEquipment()
	for _, ply in ipairs(zb:CheckPlaying()) do
		ply:Give("weapon_hands_sh")
		local pistol = ply:Give("weapon_usp")
		if IsValid(pistol) then ply:GiveAmmo(pistol:GetMaxClip1() * 3, pistol:GetPrimaryAmmoType(), true) end
	end
end

function MODE:RoundStart()
	for _, ply in ipairs(zb:CheckPlaying()) do ply:Freeze(false) end
	Broadcast("inf_start")
end

-- The infection clock replaces the arena voting and deployment stages.
function MODE:RoundStartPost()
end

function MODE:Think()
	if zb.ROUND_STATE ~= 1 then return end
	local now = CurTime()
	if not self.SongPlayed and now >= self.SongAt() then
		self.SongPlayed = true
		Broadcast("inf_song")
	end
	if not self.Outbreak and now >= self.OutbreakAt() then
		self.Outbreak = true
		SetGlobalBool("inf_outbreak", true)
		SetGlobalFloat("inf_outbreak_at", self.OutbreakAt())
		local players = zb:CheckPlaying()
		local count = math.min(math.max(1, math.floor(#players / self.ZombieRatio)), #players - 1)
		for _ = 1, count do SetInfected(table.remove(players, math.random(#players))) end
		Broadcast("inf_outbreak")
	end
	if not self.Outbreak then return end
	local hour = math.Clamp(math.floor((now - self.OutbreakAt()) / self.HourTime), 0, self.Hours)
	if hour ~= self.Hour then
		self.Hour = hour
		SetGlobalInt("inf_hour", hour)
		net.Start("inf_hour")
		net.WriteUInt(hour, 4)
		net.Broadcast()
	end
	if not self.Dawn and now >= self.DawnAt() then
		self.Dawn = true
		SetGlobalBool("inf_dawn", true)
		Broadcast("inf_dawn")
	end
end

function MODE:PlayerDeath(ply, _, attacker)
	if zb.ROUND_STATE ~= 1 or not self.Outbreak then return end
	local wasInfected = zb.IsInfected(ply)
	if not wasInfected and not zb.IsInfected(attacker) then return end
	SetInfected(ply)
	if not wasInfected and IsValid(attacker) and attacker:IsPlayer() then
		local reward, experience = 300, 10
		attacker:SetNWInt("TDM_Money", attacker:GetNWInt("TDM_Money", 0) + reward)
		attacker:GiveExp(experience)
		net.Start("inf_reward")
		net.WriteEntity(ply)
		net.WriteBool(true)
		net.WriteUInt(reward, 16)
		net.WriteUInt(experience, 16)
		net.Send(attacker)
	end
	local respawnAt = CurTime() + self.ZombieRespawn
	ply:SetNWFloat("infRespawnAt", respawnAt)
	timer.Simple(self.ZombieRespawn, function()
		if CurrentRound() ~= MODE or zb.ROUND_STATE ~= 1 or not IsValid(ply) then return end
		if ply:GetNWFloat("infRespawnAt", 0) ~= respawnAt or ply:Alive() or ply:Team() == TEAM_SPECTATOR then return end
		ply:Spawn()
		SetInfected(ply)
		ply:SetNWFloat("infRespawnAt", 0)
	end)
end

function MODE:ShouldRoundEnd()
	if not self.Outbreak then return false end
	for _, ply in ipairs(zb:CheckPlaying()) do
		if not zb.IsInfected(ply) then
			if self.Dawn then self.Winner = true return true end
			return false
		end
	end
	self.Winner = false
	return true
end

function MODE:EndRound()
	net.Start("inf_end")
	net.WriteBool(self.Winner == true)
	net.Broadcast()
	for _, ply in player.Iterator() do
		ply:SetNWBool("infZombie", false)
		ply:SetNWBool("Infection_IsZombie", false)
		ply:SetNWFloat("infRespawnAt", 0)
	end
end
