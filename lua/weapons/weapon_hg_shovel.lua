-- "addons\\loop\\lua\\weapons\\weapon_hg_shovel.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
﻿if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_melee"
SWEP.PrintName = "Shovel"
SWEP.Instructions = "A shovel may be big and slow but it can pack a punch.\n\nLMB to attack.\nRMB to block."
SWEP.Category = "Weapons - Melee"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.WorldModel = "models/weapons/shovel/w.mdl"
SWEP.WorldModelReal = "models/weapons/shovel/v.mdl"
SWEP.WorldModelExchange = "models/weapons/shovel/w.mdl"
SWEP.NoHolster = true


SWEP.HoldType = "revolver"
SWEP.weight = 3

SWEP.HoldPos = Vector(-11,0,0)
SWEP.HoldAng = Angle(0,0,0)

SWEP.AttackTime = 0.4
SWEP.AnimTime1 = 1.5
SWEP.WaitTime1 = 1.2
SWEP.ViewPunch1 = Angle(1,2,0)

SWEP.Attack2Time = 0.3
SWEP.AnimTime2 = 1
SWEP.WaitTime2 = 0.8
SWEP.ViewPunch2 = Angle(0,0,-2)

SWEP.attack_ang = Angle(0,0,0)
SWEP.sprint_ang = Angle(15,0,0)

SWEP.basebone = 94

SWEP.weaponPos = Vector(0,0,1)
SWEP.weaponAng = Angle(180,0,-2)

SWEP.DamageType = DMG_CLUB
SWEP.DamagePrimary = 45
SWEP.DamageSecondary = 27

SWEP.PenetrationPrimary = 5
SWEP.PenetrationSecondary = 7

SWEP.MaxPenLen = 6

SWEP.PenetrationSizePrimary = 2
SWEP.PenetrationSizeSecondary = 1.25

SWEP.StaminaPrimary = 46
SWEP.StaminaSecondary = 28

SWEP.AttackLen1 = 75
SWEP.AttackLen2 = 45

SWEP.AnimList = {
    ["idle"] = "Idle",
    ["deploy"] = "Draw",
    ["attack"] = "Attack_Quick",
    ["attack2"] = "Shove",
}

if CLIENT then
	SWEP.WepSelectIcon = Material("vgui/hud/wm_shovel_i.png")
	SWEP.IconOverride = "vgui/hud/wm_shovel_i.png"
	SWEP.BounceWeaponIcon = false
end

SWEP.setlh = true
SWEP.setrh = true
SWEP.TwoHanded = true

SWEP.AnimAlwaysBack = true

SWEP.AttackHit = "SolidMetal.ImpactHard"
SWEP.Attack2Hit = "SolidMetal.ImpactHard"
SWEP.AttackHitFlesh = "melees/metal/shovelhit1.ogg"
SWEP.Attack2HitFlesh = "melees/metal/shovelhit2.ogg"
SWEP.DeploySnd = "SolidMetal.ImpactSoft"
SWEP.AttackSwing = "melees/batttttt/swing.ogg"
SWEP.AttackPos = Vector(0,0,0)

function SWEP:CanSecondaryAttack()
    self.DamageType = DMG_CLUB
    return true
end

function SWEP:CanPrimaryAttack()
    self.DamageType = DMG_CLUB
    return true
end

SWEP.AttackTimeLength = 0.155
SWEP.Attack2TimeLength = 0.01

SWEP.AttackRads = 120
SWEP.AttackRads2 = 0

SWEP.SwingAng = -5
SWEP.SwingAng2 = 0

function SWEP:CustomBlockAnim(addPosLerp, addAngLerp)
    addPosLerp.z = addPosLerp.z + (self:GetBlocking() and 1 or 0)
    addPosLerp.x = addPosLerp.x + (self:GetBlocking() and 2 or 0)
    addPosLerp.y = addPosLerp.y + (self:GetBlocking() and -9 or 0)
    addAngLerp.p = addAngLerp.p + (self:GetBlocking() and 15 or 0)
    addAngLerp.r = addAngLerp.r + (self:GetBlocking() and 65 or 0)
	addAngLerp.x = addAngLerp.x + (self:GetBlocking() and -5 or 0)

    return true
end
