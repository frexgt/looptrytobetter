if CLIENT then return end

local MODE = MODE

function MODE:Intermission()
	game.CleanUpMap()
end

function MODE:GiveEquipment()
	for _, ply in ipairs(zb:CheckPlaying()) do ply:Give("weapon_hands_sh") end
end

MODE.ROUND_TIME = MODE.GuardTime + MODE.EvacTime
MODE.GuiltDisabled = true
MODE.randomSpawns = true

for _, name in ipairs({"zm_start", "zm_guard", "zm_end", "zm_notify", "zm_spawn", "zm_ability", "zm_command"}) do
	util.AddNetworkString(name)
end

function MODE:CanLaunch()
	return #player.GetAll() >= 2 and scripted_ents.GetStored(self.ZombieTypes[1].class) ~= nil
end

function MODE:RoundStart()
	local players = zb:CheckPlaying()
	self.Master = table.remove(players)
	self.Zombies, self.Rescued, self.Boxes, self.Traps = {}, {}, {}, {}
	self.Ghost = nil
	self.GuardAt = CurTime() + self.GuardTime
	self.EvacAt = nil
	self.NextUpdate = 0
	self.SurvivorsWon = false
	SetGlobalBool("zm_evac_on", false)
	SetGlobalFloat("zm_guard_at", self.GuardAt)
	for _, ply in ipairs(players) do
		ply:SetNWBool("zmMaster", false)
		ply:Give("weapon_hands_sh")
		local rifle = ply:Give("weapon_akm")
		if IsValid(rifle) then ply:GiveAmmo(rifle:GetMaxClip1() * 5, rifle:GetPrimaryAmmoType(), true) end
	end
	local master = self.Master
	if IsValid(master) then
		local origin = master:GetPos()
		master:KillSilent()
		master:Spectate(OBS_MODE_ROAMING)
		master:SetPos(origin)
		master:SetNWBool("zmMaster", true)
		master:SetNWInt("zmCap", self.BaseCap)
		master:SetNWInt("zmPoints", self.StartPoints)
		master:SetNWInt("zmCount", 0)
	end
	net.Start("zm_start")
	net.Broadcast()
end

local function IsMaster(ply)
	return CurrentRound() == MODE and zb.ROUND_STATE == 1 and ply == MODE.Master
end

local function Notice(ply, text)
	net.Start("zm_notify")
	net.WriteString(text)
	net.Send(ply)
end

local function CanAct(ply)
	if not IsMaster(ply) or (ply.ZMNextAction or 0) > CurTime() then return false end
	ply.ZMNextAction = CurTime() + 0.25
	return true
end

local function ReturnToMaster(ply)
	local ghost = MODE.Ghost
	if not ghost then return end
	MODE.Ghost = nil
	ply:SetNWBool("zmPossessed", false)
	if ply:Alive() then ply:KillSilent() end
	ply:SetPlayerClass()
	ply:SetMaxHealth(ghost.maxHealth)
	ply:Spectate(OBS_MODE_ROAMING)
	ply:SetPos(ghost.pos)
end

net.Receive("zm_command", function(_, ply)
	if not CanAct(ply) or not MODE.Ghost then return end
	local command = net.ReadUInt(2)
	if command == 1 or command == 3 then
		ReturnToMaster(ply)
	elseif command == 2 then
		local hands = ply:GetWeapon("weapon_hands_sh")
		if IsValid(hands) then hands:SecondaryAttack() end
	end
end)

net.Receive("zm_spawn", function(_, ply)
	if not CanAct(ply) or MODE.Ghost then return end
	local zombie = MODE.ZombieTypes[net.ReadUInt(4)]
	local pos = net.ReadVector()
	if not zombie or not util.IsInWorld(pos) or ply:GetPos():DistToSqr(pos) > MODE.SightDist ^ 2 then return end
	local points = ply:GetNWInt("zmPoints", 0)
	if points < zombie.cost or #MODE.Zombies >= 50 then return end
	for _, survivor in ipairs(zb:CheckPlaying()) do
		if survivor ~= ply and survivor:GetPos():DistToSqr(pos) < MODE.MinSpawnDist ^ 2 then
			Notice(ply, "Too close to survivors.")
			return
		end
	end
	pos = pos + Vector(0, 0, 4)
	local trace = util.TraceHull({start = pos, endpos = pos, mins = Vector(-16, -16, 0), maxs = Vector(16, 16, 72), mask = MASK_NPCSOLID})
	if trace.Hit then return end
	local ent = ents.Create(zombie.class)
	if not IsValid(ent) then return end
	ent:SetPos(pos)
	ent:Spawn()
	table.insert(MODE.Zombies, ent)
	ply:SetNWInt("zmPoints", points - zombie.cost)
	ply:SetNWInt("zmCount", #MODE.Zombies)
end)

net.Receive("zm_ability", function(_, ply)
	if not CanAct(ply) or MODE.Ghost then return end
	local ability = net.ReadString()
	local pos = net.ReadVector()
	local ent = net.ReadEntity()
	local def
	for _, candidate in ipairs(MODE.Abilities) do
		if candidate.id == ability then def = candidate break end
	end
	local points = ply:GetNWInt("zmPoints", 0)
	if not def or points < def.cost then return end
	local zombie = IsValid(ent) and table.HasValue(MODE.Zombies, ent)
	if def.target == "zombie" or def.target == "sleep" then
		if not zombie or ply:GetPos():DistToSqr(ent:GetPos()) > MODE.SightDist ^ 2 then return end
	end
	if ability == "kill" then
		ent:Remove()
	elseif ability == "sleep" then
		local sleeping = not ent:GetNWBool("zmSleeper", false)
		ent:SetNWBool("zmSleeper", sleeping)
		ent:SetMoveType(sleeping and MOVETYPE_NONE or MOVETYPE_STEP)
	elseif ability == "possess" then
		MODE.Ghost = {pos = ply:GetPos(), maxHealth = ply:GetMaxHealth(), untilTime = CurTime() + MODE.CommandTime}
		local zombiePos = ent:GetPos()
		local health = math.max(ent:Health(), 1) * MODE.PossessHealthMul
		ent:Remove()
		ply:UnSpectate()
		ply:Spawn()
		ply:SetMoveType(MOVETYPE_WALK)
		ply:SetPlayerClass("headcrabzombie")
		ply:SetMaxHealth(health)
		ply:SetHealth(health)
		ply:SetPos(zombiePos)
		ply:Give("weapon_hands_sh")
		ply:SetNWBool("zmPossessed", true)
	elseif ability == "grenade" then
		util.BlastDamage(ent, ply, ent:GetPos(), MODE.GrenadeRadius, 50)
		if IsValid(ent) then ent:Remove() end
	elseif ability == "trap" then
		if not IsValid(ent) or not hgIsDoor(ent) or ply:GetPos():DistToSqr(ent:GetPos()) > MODE.SightDist ^ 2 then return end
		if ent:GetNWBool("zmTrap", false) then return end
		ent:SetNWBool("zmTrap", true)
		MODE.Traps[ent] = false
	elseif ability == "box" then
		if #MODE.Boxes >= 20 or not util.IsInWorld(pos) or ply:GetPos():DistToSqr(pos) > MODE.SightDist ^ 2 then return end
		local box = ents.Create("prop_physics")
		if not IsValid(box) then return end
		box:SetModel(MODE.CrateModel)
		box:SetPos(pos + Vector(0, 0, 24))
		box:Spawn()
		box:SetNWBool("zmBox", true)
		table.insert(MODE.Boxes, box)
	else
		return
	end
	ply:SetNWInt("zmPoints", points - def.cost)
end)

function MODE:PlayerUse(ply, ent)
	if zb.ROUND_STATE ~= 1 or not self.GuardAt or not IsValid(ent) then return end
	if ply == self.Master and not self.Ghost then return false end
	if ent:GetNWBool("zmTrap", false) then
		ent:SetNWBool("zmTrap", false)
		ent:Fire("Lock")
		local traps = self.Traps
		traps[ent] = true
		timer.Simple(self.TrapLockTime, function()
			if traps[ent] and IsValid(ent) then ent:Fire("Unlock") end
			traps[ent] = nil
		end)
		return false
	end
	if ent:GetNWBool("zmBox", false) then
		ent:SetNWBool("zmBox", false)
		local zombie = ents.Create(self.ZombieTypes[1].class)
		if IsValid(zombie) then
			zombie:SetPos(ent:GetPos())
			zombie:Spawn()
			table.insert(self.Zombies, zombie)
		end
		ent:Remove()
		return false
	end
end

function MODE:Think()
	if zb.ROUND_STATE ~= 1 or not self.GuardAt or CurTime() < self.NextUpdate then return end
	self.NextUpdate = CurTime() + 1
	local master = self.Master
	local survivors = zb:CheckPlaying()
	table.RemoveByValue(survivors, master)
	if IsValid(master) then
		if self.Ghost and (not master:Alive() or CurTime() >= self.Ghost.untilTime) then ReturnToMaster(master) end
		for i = #self.Zombies, 1, -1 do
			if not IsValid(self.Zombies[i]) then table.remove(self.Zombies, i) end
		end
		master:SetNWInt("zmCount", #self.Zombies)
		master:SetNWInt("zmPoints", math.min(master:GetNWInt("zmPoints", 0) + self.Regen, master:GetNWInt("zmCap", self.BaseCap)))
	end
	if not self.EvacAt and CurTime() >= self.GuardAt and #survivors > 0 then
		local farthest = survivors[1]:GetPos()
		local distance = 0
		for _, point in ipairs(zb.GetMapPoints("RandomSpawns")) do
			local score = survivors[1]:GetPos():DistToSqr(point.pos)
			if score > distance then farthest, distance = point.pos, score end
		end
		self.EvacPos = farthest
		self.EvacAt = CurTime() + self.EvacTime
		SetGlobalVector("zm_evac", farthest)
		SetGlobalBool("zm_evac_on", true)
		SetGlobalFloat("zm_evac_end", self.EvacAt)
		net.Start("zm_guard")
		net.Broadcast()
	end
	if not self.EvacAt then return end
	for _, ply in ipairs(survivors) do
		if ply:GetPos():DistToSqr(self.EvacPos) <= self.EvacRadius ^ 2 and not table.HasValue(self.Rescued, ply) then
			table.insert(self.Rescued, ply)
		end
	end
end

function MODE:ShouldRoundEnd()
	if not IsValid(self.Master) then
		self.SurvivorsWon = true
		return true
	end
	for _, ply in ipairs(zb:CheckPlaying()) do
		if ply ~= self.Master and not table.HasValue(self.Rescued, ply) and (not self.EvacAt or CurTime() < self.EvacAt) then return false end
	end
	self.SurvivorsWon = #self.Rescued > 0
	return true
end

function MODE:EndRound()
	local master = self.Master
	if IsValid(master) then
		if self.Ghost then ReturnToMaster(master) end
		master:SetNWBool("zmMaster", false)
		master:SetNWBool("zmPossessed", false)
	end
	for _, zombie in ipairs(self.Zombies or {}) do if IsValid(zombie) then zombie:Remove() end end
	for _, box in ipairs(self.Boxes or {}) do if IsValid(box) then box:Remove() end end
	for door, locked in pairs(self.Traps or {}) do
		if IsValid(door) then
			door:SetNWBool("zmTrap", false)
			if locked then door:Fire("Unlock") end
		end
		self.Traps[door] = nil
	end
	local rescued = self.Rescued or {}
	local count = math.min(#rescued, 127)
	net.Start("zm_end")
	net.WriteBool(self.SurvivorsWon == true)
	net.WriteEntity(IsValid(master) and master or NULL)
	net.WriteUInt(count, 7)
	for i = 1, count do net.WriteEntity(IsValid(rescued[i]) and rescued[i] or NULL) end
	net.Broadcast()
	SetGlobalBool("zm_evac_on", false)
	self.GuardAt, self.Ghost = nil, nil
end
