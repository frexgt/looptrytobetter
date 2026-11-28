-- "addons\\loop\\lua\\weapons\\weapon_stim_dorph.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_bandage_sh"
SWEP.PrintName = "Dorph"
SWEP.Instructions = "Dorph is a Nanotrasen combat stimulant. For 25 seconds it floods the body with synthetic reserves, giving endless stamina and boosting movement speed by half again. Does not heal anything, the damage stays."
SWEP.Category = "ZCity Medicine"
SWEP.Spawnable = true
SWEP.Primary.Wait = 1
SWEP.Primary.Next = 0
SWEP.HoldType = "normal"
SWEP.ViewModel = ""
SWEP.WorldModel = "models/bloocobalt/l4d/items/w_eq_adrenaline.mdl"
if CLIENT then
	SWEP.WepSelectIcon = Material("entities/zcity/fury16.png")
	SWEP.IconOverride = "entities/zcity/fury16.png"
	SWEP.BounceWeaponIcon = false
end
SWEP.AdminOnly = true
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 5
SWEP.SlotPos = 2
SWEP.WorkWithFake = true
SWEP.offsetVec = Vector(3, -2.5, -1)
SWEP.offsetAng = Angle(-30, 20, -90)
SWEP.ModelScale = 0.65
SWEP.Color = Color(245, 245, 245)
SWEP.modeNames = {
	[1] = "dorph"
}

SWEP.Duration = 25

function SWEP:InitializeAdd()
	self:SetHold(self.HoldType)

	self.modeValues = {
		[1] = 1
	}
end

SWEP.modeValuesdef = {
	[1] = 1
}

SWEP.DeploySnd = ""
SWEP.HolsterSnd = ""

SWEP.showstats = false

local hg_healanims = ConVarExists("hg_healanims") and GetConVar("hg_healanims") or CreateConVar("hg_healanims", 0, FCVAR_REPLICATED + FCVAR_ARCHIVE, "Toggle heal/food animations", 0, 1)

function SWEP:Think()
	self:SetBodyGroups("11")
	if not self:GetOwner():KeyDown(IN_ATTACK) and hg_healanims:GetBool() then
		self:SetHolding(math.max(self:GetHolding() - 4, 0))
	end
end

function SWEP:Animation()
	local hold = self:GetHolding()
	self:BoneSet("r_upperarm", vector_origin, Angle(0, -hold + (100 * (hold / 100)), 0))
	self:BoneSet("r_forearm", vector_origin, Angle(-hold / 6, -hold * 2, -15))
end

if SERVER then
	hook.Add("Org Think", "mtdm_dorph", function(owner, org)
		if (org.dorphUntil or 0) < CurTime() then return end

		local stamina = org.stamina
		if not stamina then return end

		stamina[1] = math.max(stamina[1] or 0, stamina.max or 180)
	end)

	hook.Add("Player Think", "mtdm_stim_speed", function(ply)
		if not IsValid(ply) then return end

		local now = CurTime()
		local dorph = (ply.stimDorphUntil or 0) > now
		local tyrosine = (ply.stimTyrosineUntil or 0) > now

		if not dorph and not tyrosine then
			if ply.stimSpeedActive then
				ply:SetRunSpeed(math.Round(ply.stimBaseSpeed or 230))
				ply.stimSpeedActive = nil
				ply.stimBaseSpeed = nil
			end

			return
		end

		if not ply.stimSpeedActive then
			ply.stimBaseSpeed = ply:GetRunSpeed()
			ply.stimSpeedActive = true
		end

		local mul = 1
		if dorph then mul = mul * 1.5 end
		if tyrosine then mul = mul * 0.5 end

		ply:SetRunSpeed(math.max(1, math.Round((ply.stimBaseSpeed or 230) * mul)))
	end)

	function SWEP:Heal(ent, mode)
		local org = ent.organism
		if not org then return end

		local owner = self:GetOwner()
		if ent == hg.GetCurrentCharacter(owner) and hg_healanims:GetBool() then
			self:SetHolding(math.min(self:GetHolding() + 4, 100))

			if self:GetHolding() < 100 then return end
		end

		local entOwner = IsValid(owner.FakeRagdoll) and owner.FakeRagdoll or owner
		entOwner:EmitSound("snd_jack_hmcd_needleprick.wav", 80, math.random(105, 120))

		org.dorphUntil = CurTime() + self.Duration

		local stamina = org.stamina
		if stamina then
			stamina[1] = stamina.max or 180
		end

		if IsValid(owner) and owner:IsPlayer() then
			owner.stimDorphUntil = CurTime() + self.Duration
		end

		self.modeValues[1] = 0

		if self.poisoned2 then
			hg.organism.AddToxin(org, "curare", 2)

			self.poisoned2 = nil
		end

		if self.modeValues[1] == 0 then
			owner:SelectWeapon("weapon_hands_sh")
			self:SpawnGarbage(nil, nil, nil, self.Color, "2211")
			self:Remove()
		end
	end
end
