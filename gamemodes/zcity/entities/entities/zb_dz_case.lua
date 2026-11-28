-- "addons\\loop\\gamemodes\\zcity\\entities\\entities\\zb_dz_case.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Danger Zone Case"
ENT.Spawnable = false
ENT.AutomaticFrameAdvance = true

if CLIENT then return end

local MODEL_PATH = "models/props_survival/cases/"

local tiers = {
	pistol = {
		model = "case_pistol",
		health = 40,
		loot = {"weapon_glock17", "weapon_cz75", "weapon_usp", "weapon_px4beretta", "weapon_makarov", "weapon_p226", "weapon_glock26", "weapon_m9a3", "weapon_pm"},
	},
	pistol_heavy = {
		model = "case_pistol_heavy",
		health = 60,
		loot = {"weapon_deagle", "weapon_revolver357", "weapon_revolverm500", "weapon_glock18c", "weapon_chiappa_rhino", "weapon_rsh12", "weapon_tec9"},
	},
	light_weapon = {
		model = "case_light_weapon",
		health = 70,
		loot = {"weapon_mp5", "weapon_mp7", "weapon_uzi", "weapon_mac11", "weapon_ump45", "weapon_vector", "weapon_p90", "weapon_mp5k", "weapon_mp9", "weapon_mpx", "weapon_sr2", "weapon_pp1901", "weapon_vector45"},
	},
	heavy_weapon = {
		model = "case_heavy_weapon",
		health = 110,
		loot = {"weapon_akm", "weapon_m4a1", "weapon_ar15", "weapon_svd", "weapon_xm1014", "weapon_hk416", "weapon_remington870", "weapon_ak12", "weapon_ak74", "weapon_mcx", "weapon_mdr", "weapon_vhs2", "weapon_sr3m", "weapon_scarh", "weapon_spas12", "weapon_saiga12"},
	},
	explosive = {
		model = "case_explosive",
		health = 50,
		loot = {"weapon_hg_rgd_tpik", "weapon_hg_f1_tpik", "weapon_hg_molotov_tpik", "weapon_hg_pipebomb_tpik", "weapon_hg_flashbang_tpik", "weapon_hg_smokenade_tpik"},
	},
	tools = {
		model = "case_tools",
		health = 40,
		loot = {"weapon_bandage_sh", "weapon_bigbandage_sh", "weapon_tourniquet", "weapon_adrenaline", "weapon_painkillers"},
	},
	tools_heavy = {
		model = "case_tools_heavy",
		health = 70,
		loot = {"weapon_medkit_sh", "ent_armor_vest3", "ent_armor_helmet1"},
	},
	paradrop = {
		model = "case_paradrop",
		health = 120,
		loot = {"weapon_akm", "weapon_m4a1", "weapon_svd", "weapon_hk416", "weapon_mcx", "weapon_scarh", "weapon_mk18", "weapon_axmc"},
		extra = {"ent_armor_vest3", "ent_armor_helmet1", "weapon_medkit_sh", "weapon_hg_f1_tpik"},
	},
}

function ENT:SetTier(tier)
	self.Tier = tiers[tier] and tier or "pistol"
end

function ENT:Initialize()
	local info = tiers[self.Tier or "pistol"]

	self:SetModel(MODEL_PATH .. info.model .. ".mdl")
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetMaxHealth(info.health)
	self:SetHealth(info.health)
	self:PrecacheGibs()

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetMass(75)
		phys:Wake()
	end
end

local function SpawnItem(class, pos)
	local ent = ents.Create(class)
	if not IsValid(ent) then return end

	ent:SetPos(pos)
	ent:SetAngles(Angle(0, math.random(360), 0))
	ent:Spawn()

	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then phys:SetVelocity(Vector(0, 0, 96) + VectorRand() * 48) end
end

local function SpawnAmmoFor(class, pos, count)
	local stored = weapons.Get(class)
	local ammo = stored and stored.Primary and stored.Primary.Ammo
	if not isstring(ammo) or ammo == "none" then return end

	local ammoClass = "ent_ammo_" .. string.lower(string.Replace(ammo, " ", ""))
	if not scripted_ents.GetStored(ammoClass) then return end

	for i = 1, count do
		SpawnItem(ammoClass, pos + Vector(0, 0, 6 * i))
	end
end

function ENT:DropLoot()
	local info = tiers[self.Tier or "pistol"]
	local pos = self:WorldSpaceCenter()
	local class = info.loot[math.random(#info.loot)]

	SpawnItem(class, pos)
	SpawnAmmoFor(class, pos, self.Tier == "paradrop" and 3 or 2)

	for i, extra in ipairs(info.extra or {}) do
		SpawnItem(extra, pos + Vector(0, 0, 8 * i))
	end
end

function ENT:BreakCase()
	if self.Dying then return end
	self.Dying = true

	self:DropLoot()
	self:EmitSound("dz_ents/container_death_0" .. math.random(1, 3) .. ".wav", 80, math.Rand(97, 103), 1)
	if self.Static then self:SetModel(MODEL_PATH .. "case_paradrop.mdl") end
	self:GibBreakClient(self:GetVelocity())

	SafeRemoveEntity(self)
end

function ENT:OnTakeDamage(dmginfo)
	if self.Dying then return end

	self:SetHealth(self:Health() - dmginfo:GetDamage())

	if self:Health() <= 0 then
		self:BreakCase()
		return
	end

	if self:GetSkin() == 0 and self:Health() <= self:GetMaxHealth() * 0.9 then self:SetSkin(1) end
	self:EmitSound("dz_ents/container_damage_0" .. math.random(1, 5) .. ".wav", 70, math.Rand(97, 103), 0.7)
end

local FALL_SOUND = "dz_ents/dropzone_parachute_deploy.wav"

function ENT:StartParadrop()
	self.Falling = true
	self.FallStart = CurTime()
	self.FallEnd = CurTime() + 60

	local idle = self:LookupSequence("idle")
	if idle and idle >= 0 then self:ResetSequence(idle) end

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then phys:EnableGravity(false) end

	self:EmitSound(FALL_SOUND, 85)
end

function ENT:Land()
	if not self.Falling then return end
	self.Falling = false
	self:StopSound(FALL_SOUND)

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:EnableGravity(true)
		phys:Wake()
	end

	local fade = self:LookupSequence("chute_fade")
	local duration = 0
	if fade and fade >= 0 then
		self:ResetSequence(fade)
		self:SetCycle(0)
		self:SetPlaybackRate(1)
		duration = self:SequenceDuration(fade)
	end
	self.SwapAt = CurTime() + math.Clamp(duration, 0.2, 3)

	self:EmitSound("dz_ents/dropzone_parachute_success.wav", 85)
end

function ENT:SwapToStatic()
	self.SwapAt = nil
	self.Static = true

	local pos, ang = self:GetPos(), self:GetAngles()
	self:SetModel(MODEL_PATH .. "case_paradrop_static.mdl")
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetPos(pos)
	self:SetAngles(ang)

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetMass(75)
		phys:Wake()
	end
end

function ENT:PhysicsCollide(data)
	if self.Falling and CurTime() - (self.FallStart or 0) > 0.5 then self.LandNow = true end
end

function ENT:OnRemove()
	self:StopSound(FALL_SOUND)
end

function ENT:Think()
	if self.Falling then
		local phys = self:GetPhysicsObject()
		local stalled = false

		if IsValid(phys) then
			stalled = CurTime() - self.FallStart > 1 and phys:GetVelocity().z > -60
			phys:SetVelocity(Vector(0, 0, -170))
			phys:SetAngles(Angle(0, self:GetAngles().y, 0))
		end

		local center = self:WorldSpaceCenter()
		local half = (self:OBBMaxs().z - self:OBBMins().z) / 2
		local tr = util.TraceLine({
			start = center,
			endpos = center - Vector(0, 0, half + 24),
			filter = self,
			mask = MASK_SOLID,
		})

		if self.LandNow or stalled or tr.Hit or self.FallEnd < CurTime() then self:Land() end
	end

	if self.SwapAt and self.SwapAt <= CurTime() then self:SwapToStatic() end

	self:NextThink(CurTime())
	return true
end
