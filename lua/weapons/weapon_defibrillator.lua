-- "addons\\loop\\lua\\weapons\\weapon_defibrillator.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_bandage_sh"
SWEP.PrintName = "AED"
SWEP.Instructions = "Automated external defibrillator. Analyzes the heart rhythm and shocks only ventricular fibrillation or ventricular tachycardia, it can't restart a flatlined heart. RMB to use on someone else."
SWEP.Category = "ZCity Medicine"
SWEP.Spawnable = true
SWEP.Primary.Wait = 1
SWEP.Primary.Next = 0
SWEP.HoldType = "slam"
SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/defib/w_eq_defibrillator.mdl"
SWEP.Model = "models/weapons/defib/w_eq_defibrillator.mdl"
if CLIENT then
	SWEP.WepSelectIcon = Material("entities/weapon_defibrilator.png")
	SWEP.IconOverride = "entities/weapon_defibrilator.png"
	SWEP.BounceWeaponIcon = false
end

SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 5
SWEP.SlotPos = 2
SWEP.WorkWithFake = true
SWEP.offsetVec = Vector(4, -2, -1)
SWEP.offsetAng = Angle(0, 0, 180)
SWEP.modeNames = {
	[1] = "aed"
}

function SWEP:InitializeAdd()
	self:SetHold(self.HoldType)

	self.modeValues = {
		[1] = 1
	}
end

SWEP.modeValuesdef = {
	[1] = 1
}

SWEP.showstats = false

if SERVER then
	local reach = 96
	local voiceLevel = 70
	local analyzeTime = 2.5
	local chargeDelay, chargeTime = 1.5, 3
	local clearTime = 1.5
	local afterShock = 2.5
	local jolt = 9000

	local function say(body, name)
		if not IsValid(body) then return end
		body:EmitSound("defibrillator/rem_aed_" .. name, voiceLevel)
	end

	function SWEP:Step(delay, fn)
		timer.Simple(delay, function()
			if IsValid(self) then fn() end
		end)
	end

	function SWEP:PadsOn(body, org)
		local owner = self:GetOwner()
		if not IsValid(owner) or not owner:Alive() or owner:GetActiveWeapon() != self then return false end
		if not IsValid(body) or body.organism != org then return false end

		return hg.GetCurrentCharacter(owner):GetPos():DistToSqr(body:GetPos()) < reach * reach
	end

	function SWEP:Finish(body, org)
		self.aedBusy = nil
		if not IsValid(body) then return end

		say(body, org.heartstop and "startcpr.mp3" or "checkforpulse.mp3")
	end

	function SWEP:Shock(body, org)
		if not self:PadsOn(body, org) or not hg.organism.Defibrillate(org) then
			say(body, "shocknotdelivered.mp3")
			self.aedBusy = nil
			return
		end

		say(body, "shocksound.mp3")

		local bone = body:LookupBone("ValveBiped.Bip01_Spine2")
		local phys = bone and body:GetPhysicsObjectNum(body:TranslateBoneToPhysBone(bone))
		if body:IsRagdoll() and IsValid(phys) then
			phys:ApplyForceCenter(vector_up * jolt)
		elseif body:IsPlayer() then
			body:ViewPunch(Angle(-8, 0, 0))
		end

		self:Step(0.6, function() say(body, "shockdelivered.mp3") end)
		self:Step(afterShock, function() self:Finish(body, org) end)
	end

	function SWEP:Heal(ent)
		if self.aedBusy then return end

		local owner = self:GetOwner()
		if hg.GetCurrentCharacter(ent) == hg.GetCurrentCharacter(owner) then return end

		local org = ent.organism
		if not org then return end

		local body = IsValid(org.owner.FakeRagdoll) and org.owner.FakeRagdoll or org.owner
		if not self:PadsOn(body, org) then return end

		self.aedBusy = true
		say(body, "evaluating.mp3")

		self:Step(analyzeTime, function()
			if not self:PadsOn(body, org) then
				say(body, "checkpadsforcontact.mp3")
				self.aedBusy = nil
				return
			end

			if not hg.organism.Shockable(org) then
				say(body, "noshockadvised.mp3")
				self:Step(2, function() self:Finish(body, org) end)
				return
			end

			say(body, "shockadvised.mp3")
			self:Step(chargeDelay, function() say(body, "charging.mp3") end)
			self:Step(chargeDelay + chargeTime, function() say(body, "standclear.mp3") end)
			self:Step(chargeDelay + chargeTime + clearTime, function() self:Shock(body, org) end)
		end)
	end
end
