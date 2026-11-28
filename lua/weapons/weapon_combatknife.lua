-- "addons\\loop\\lua\\weapons\\weapon_combatknife.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_melee"
SWEP.PrintName = "M9 Bayonet"
SWEP.Instructions = "This is your trusty carbon-steel fixed-blade knife.\n\nLMB to attack.\nR + LMB to change attack mode.\nRMB to block."
SWEP.Category = "Weapons - Melee"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Slot = 1

SWEP.Weight = 0
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"
SWEP.WorldModel = "models/weapons/w_csgo_m9.mdl"
SWEP.WorldModelReal = "models/weapons/v_csgo_m9.mdl"
SWEP.WorldModelExchange = false
SWEP.ViewModel = ""
SWEP.HoldType = "knife"
SWEP.weight = 0.4

SWEP.ImmobilizationMul = 2
SWEP.StaminaMul = 0.5
SWEP.BreakBoneMul = 0.5
SWEP.ShockMultiplier = 0.5
SWEP.PainMultiplier = 2

SWEP.CanSuicide = true

SWEP.AttackTime = 0.2
SWEP.AnimTime1 = 0.7
SWEP.WaitTime1 = 0.5
SWEP.AttackLen1 = 55

SWEP.Attack2Time = 0.1
SWEP.AnimTime2 = 0.6
SWEP.WaitTime2 = 0.4
SWEP.AttackLen2 = 45

SWEP.DamageType = DMG_SLASH
SWEP.DamagePrimary = 15
SWEP.DamageSecondary = 8

SWEP.PenetrationPrimary = 8
SWEP.PenetrationSecondary = 4

SWEP.MaxPenLen = 6

SWEP.PenetrationSizePrimary = 0.75
SWEP.PenetrationSizeSecondary = 2.5

SWEP.StaminaPrimary = 10
SWEP.StaminaSecondary = 8.5

SWEP.ViewPunch1 = Angle(2,0,0)
SWEP.ViewPunch2 = Angle(0,1,0)

SWEP.AttackSize = 5

SWEP.weaponPos = Vector(20,0,0)
SWEP.weaponAng = Angle(90,0,0)

SWEP.AnimList = {
    ["idle"] = "idle1",
    ["deploy"] = "draw",
    ["attack"] = "light_backstab",
    ["attack2"] = "light_hit1",
}

if CLIENT then
	SWEP.WepSelectIcon = Material("vgui/bayonet")
	SWEP.IconOverride = "vgui/bayonet"
	SWEP.BounceWeaponIcon = false

	function SWEP:PreDrawViewModel()
		return true
	end

	function SWEP:ViewModelDrawn()
		return false
	end
end

SWEP.AttackSwing = "weapons/slam/throw.wav"
SWEP.AttackHit = "snd_jack_hmcd_knifehit.wav"
SWEP.Attack2Hit = "snd_jack_hmcd_knifehit.wav"
SWEP.AttackHitFlesh = "snd_jack_hmcd_knifestab.wav"
SWEP.Attack2HitFlesh = "snd_jack_hmcd_slash.wav"
SWEP.AttackHitMetal = "physics/metal/metal_box_impact_hard2.wav"
SWEP.AttackHitWood = "physics/wood/wood_box_impact_hard3.wav"
SWEP.AttackHitGlass = "physics/glass/glass_pottery_break2.wav"
SWEP.DeploySnd = "snd_jack_hmcd_knifedraw.wav"

SWEP.setlh = false
SWEP.setrh = true
SWEP.TwoHanded = false

SWEP.attack_ang = Angle(-55,-3,0)
SWEP.sprint_ang = Angle(30,0,0)

SWEP.HoldPos = Vector(-7,-2,1)
SWEP.HoldAng = Angle(3,0,0)

SWEP.basebone = 1

SWEP.AttackPos = Vector(0,0,0)
SWEP.AttackingPos = Vector(0,0,0)

SWEP.WorkWithFake = true

SWEP.modelscale = 1
SWEP.modelscale2 = 1

function SWEP:CanPrimaryAttack()
	if hg.KeyDown(self:GetOwner(), IN_RELOAD) then return end
	if not self:GetNetVar("mode") then
		return true
	else
		self.allowsec = true
		self:SecondaryAttack(true)
		self.allowsec = nil
		return false
	end
end

function SWEP:CanSecondaryAttack()
	return self.allowsec and true or false
end

function SWEP:Reload()
	if SERVER then
		if self:GetOwner():KeyPressed(IN_ATTACK) then
			self:SetNetVar("mode", not self:GetNetVar("mode"))
			self:GetOwner():ChatPrint("Changed mode to "..(self:GetNetVar("mode") and "slash." or "stab."))
		end
	end
end

function SWEP:CustomBlockAnim(addPosLerp, addAngLerp)
	addPosLerp.z = addPosLerp.z + (self:GetBlocking() and 5 or 0)
	addPosLerp.x = addPosLerp.x + (self:GetBlocking() and 2 or 0)
	addPosLerp.y = addPosLerp.y + (self:GetBlocking() and -18 or 0)
	addAngLerp.r = addAngLerp.r + (self:GetBlocking() and 20 or 0)
	addAngLerp.y = addAngLerp.y + (self:GetBlocking() and 60 or 0)

	return true
end
