-- "addons\\loop\\lua\\weapons\\weapon_stilett.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_melee"
SWEP.PrintName = "Stiletto"
SWEP.Instructions = "A slim stiletto dagger built for thrusting.\n\nLMB to attack.\nR + LMB to change attack mode.\nRMB to block."
SWEP.Category = "Weapons - Melee"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.WorldModel = "models/weapons/horizon/w_csgo_stiletto.mdl"
SWEP.WorldModelReal = "models/weapons/horizon/v_csgo_stiletto.mdl"
SWEP.WorldModelExchange = false

SWEP.HoldPos = Vector(-10,0,-1)
SWEP.HoldAng = Angle(0,0,0)

SWEP.SuicidePos = Vector(-12, 1, 1)
SWEP.SuicideAng = Angle(0, 0, 0)
SWEP.SuicideCutVec = Vector(-1, -5, 1)
SWEP.SuicideCutAng = Angle(10, 0, 0)
SWEP.SuicideTime = 0.5
SWEP.CanSuicide = true
SWEP.SuicideNoLH = true
SWEP.SuicidePunchAng = Angle(5, -15, 0)

SWEP.BreakBoneMul = 0.4

SWEP.AnimList = {
    ["idle"] = "idle1",
    ["deploy"] = "draw",
    ["attack"] = "light_backstab",
    ["attack2"] = "heavy_hit1",
}

if CLIENT then
	SWEP.WepSelectIcon = Material("vgui/ebalmamygarrika")
	SWEP.IconOverride = "vgui/ebalmamygarrika"
	SWEP.BounceWeaponIcon = false
end

SWEP.setlh = false
SWEP.setrh = true
SWEP.TwoHanded = false

SWEP.AttackHit = "weapons/knife/knife_hitwall1.wav"
SWEP.Attack2Hit = "weapons/knife/knife_hitwall1.wav"
SWEP.DeploySnd = "weapons/knife/knife_deploy1.wav"

SWEP.AttackPos = Vector(0,0,0)
SWEP.DamageType = DMG_SLASH
SWEP.DamagePrimary = 14
SWEP.DamageSecondary = 11

SWEP.PenetrationPrimary = 7
SWEP.PenetrationSecondary = 5
SWEP.BleedMultiplier = 2

SWEP.MaxPenLen = 3

SWEP.PainMultiplier = 0.75

SWEP.PenetrationSizePrimary = 1.5
SWEP.PenetrationSizeSecondary = 1

SWEP.StaminaPrimary = 12
SWEP.StaminaSecondary = 14

SWEP.AttackLen1 = 45
SWEP.AttackLen2 = 40

function SWEP:Reload()
    if SERVER then
        if self:GetOwner():KeyPressed(IN_ATTACK) then
            self:SetNetVar("mode", not self:GetNetVar("mode"))
            self:GetOwner():ChatPrint("Changed mode to "..(self:GetNetVar("mode") and "slash." or "stab."))
        end
    end
end

function SWEP:CanPrimaryAttack()
    if self:GetOwner():KeyDown(IN_RELOAD) then return end
    if not self:GetNetVar("mode") then
        return true
    else
        self.allowsec = true
        self:SecondaryAttack(true)
        self.allowsec = nil
        return false
    end
end

function SWEP:CustomBlockAnim(addPosLerp, addAngLerp)
    local check = self:GetBlocking() and self:GetWM():GetSequenceName(self:GetWM():GetSequence()) != "cut"
    addPosLerp.z = addPosLerp.z + (check and 2 or 0)
    addPosLerp.x = addPosLerp.x + (check and 0 or 0)
    addPosLerp.y = addPosLerp.y + (check and 3 or 0)
    addAngLerp.r = addAngLerp.r + (check and -6 or 0)
    addAngLerp.y = addAngLerp.y + (check and -7 or 0)
    
    return true
end

function SWEP:CanSecondaryAttack()
    if not self.allowsec then return false end
    self.Attack2HitFlesh = "knife/newrapierslash"..math.random(2, 6)..".wav"
    return true
end

SWEP.AttackPos = Vector(0,0,0)
SWEP.AttackingPos = Vector(0,0,0)

SWEP.AttackTime = 0.2
SWEP.AnimTime1 = 0.8
SWEP.WaitTime1 = 0.5

SWEP.Attack2Time = 0.1
SWEP.AnimTime2 = 0.5
SWEP.WaitTime2 = 0.4

SWEP.AttackTimeLength = 0.25
SWEP.Attack2TimeLength = 0.2

SWEP.AttackRads = 2
SWEP.AttackRads2 = 55

SWEP.SwingAng = 90
SWEP.SwingAng2 = 0

SWEP.MultiDmg1 = false
SWEP.MultiDmg2 = true