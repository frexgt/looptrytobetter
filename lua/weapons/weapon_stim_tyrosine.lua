-- "addons\\loop\\lua\\weapons\\weapon_stim_tyrosine.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_bandage_sh"
SWEP.PrintName = "Tyrosine"
SWEP.Instructions = "Tyrosine is a combat analgesic developed for Nanotrasen auditors. Blocks pain reception for 25 seconds, letting you keep fighting through wounds that would otherwise put you down. Slows you down to half speed while it works. Does not heal anything, the damage stays."
SWEP.Category = "ZCity Medicine"
SWEP.Spawnable = true
SWEP.Primary.Wait = 1
SWEP.Primary.Next = 0
SWEP.HoldType = "normal"
SWEP.ViewModel = ""
SWEP.WorldModel = "models/bloocobalt/l4d/items/w_eq_adrenaline.mdl"
if CLIENT then
	SWEP.WepSelectIcon = Material("entities/zcity/fury13.png")
	SWEP.IconOverride = "entities/zcity/fury13.png"
	SWEP.BounceWeaponIcon = false
end
SWEP.AdminOnly = true
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 5
SWEP.SlotPos = 1
SWEP.WorkWithFake = true
SWEP.offsetVec = Vector(3, -2.5, -1)
SWEP.offsetAng = Angle(-30, 20, -90)
SWEP.ModelScale = 0.65
SWEP.Color = Color(235, 45, 45)
SWEP.modeNames = {
	[1] = "tyrosine"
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
	hook.Add("Org Think", "mtdm_tyrosine", function(owner, org)
		if (org.tyrosineUntil or 0) < CurTime() then return end

		org.pain = 0
		org.painadd = 0
		org.painInjury = 0
		org.analgesia = math.max(org.analgesia or 0, 1.2)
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
		entOwner:EmitSound("snd_jack_hmcd_needleprick.wav", 80, math.random(80, 95))

		org.tyrosineUntil = CurTime() + self.Duration
		org.analgesia = math.max(org.analgesia or 0, 1.2)
		org.pain = 0
		org.painadd = 0
		org.painInjury = 0

		if IsValid(owner) and owner:IsPlayer() then
			owner.stimTyrosineUntil = CurTime() + self.Duration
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
