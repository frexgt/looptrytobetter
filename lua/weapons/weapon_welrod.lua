-- "addons\\loop\\lua\\weapons\\weapon_welrod.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "Welrod Mk II"
SWEP.Author = "Birmingham Small Arms"
SWEP.Instructions = "Integrally suppressed bolt-action pistol chambered in 9x19 mm Parabellum\n\nCycle the bolt (R) after every shot"
SWEP.Category = "Weapons - Pistols"
SWEP.ARC9LHIKTimings = {
	["inspect"] = { 2, 2 },
}

SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/sandswep/w_sand_welrod.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_welrod.mdl"
SWEP.WepSelectIcon2 = Material("vgui/urod.png")
SWEP.IconOverride = "vgui/urod.png"

SWEP.FakePos = Vector(-20, 1, 4)
SWEP.FakeAng = Angle(0, 0, 0)
SWEP.AttachmentPos = Vector(0.4, 0, -0.1)
SWEP.AttachmentAng = Angle(0, 0, 90)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeEjectBrassATT = "2"
SWEP.MagIndex = nil
SWEP.FakeScale = 1
SWEP.SetSupressor = true
SWEP.SupressorOnly = true
SWEP.FakeMagDropBone = "b_wpn_mag"
SWEP.Slot = 2
SWEP.SlotPos = 10

SWEP.FakeVPShouldUseHand = false
SWEP.FakeViewBobBone = "ValveBiped.Bip01_R_Hand"
SWEP.FakeViewBobBaseBone = "ValveBiped.Bip01_R_Forearm"
SWEP.ViewPunchDiv = 1

SWEP.AnimList = {
	["fire"] = "base_fire_1",
	["idle"] = "base_idle",
	["reload"] = "base_reload",
	["reload_empty"] = "base_reloadempty",
	["inspect"] = "base_fidget",
}

SWEP.AnimsEvents = {
	["base_fidget"] = {
		[0.01] = function(self) self:EmitSound("arc9_eft_shared/weap_handon.ogg") end,
		[0.4] = function(self) self:PlayInspectSpin() end,
		[0.8] = function(self) self:PlayInspectSpin() end,
	},
	["base_cycle"] = {
		[0.25] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_bolt_back.ogg") end,
		[0.6] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_bolt_release.ogg") end,
	},
	["base_reload"] = {
		[0.15] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_mag_out.ogg") end,
		[0.2] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_in1.ogg") end,
		[0.4] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out1.ogg") end,
		[0.5] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_mag_in.ogg") end,
	},
	["base_reloadempty"] = {
		[0.15] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_mag_out.ogg") end,
		[0.20] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out1.ogg") end,
		[0.4] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_mag_in.ogg") end,
		[0.65] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_bolt_back.ogg") end,
		[0.7] = function(self) self:EmitSound("sandstorm/welrod/foley/welrod_foley_bolt_release.ogg") end,
	},
}

function SWEP:AllowedInspect()
	if not self:CanUse() then return end
	if self.isReloading then return end
	if self:Clip1() < self.Primary.ClipSize then return end
	if self.drawBullet == false then return end
	return true
end

function SWEP:ModelCreated(model)
	if not CLIENT then return end
	if not IsValid(model) then return end
	if not self.FakeBodyGroups then return end

	model:SetBodyGroups(self.FakeBodyGroups)

	for i = 0, #model:GetMaterials() - 1 do
		model:SetSubMaterial(i, "")
	end
end

SWEP.BoltCycleAnim = "base_cycle"
SWEP.BoltCycleTime = 1

function SWEP:CanPrimaryAttack()
	if not self:GetNW2Bool("WelrodBolt", false) then
		return self.BaseClass.CanPrimaryAttack(self)
	end
	return false
end

function SWEP:Reload(time)
	if not self:GetNW2Bool("WelrodBolt", false) then
		return self.BaseClass.Reload(self, time)
	end

	if self.reload or (self.deploy or 0) > CurTime() then return end

	if self:GetNW2Float("WelrodBoltEnd", 0) <= CurTime() then
		local duration = self.BoltCycleTime
		self:SetNW2Float("WelrodBoltEnd", CurTime() + duration)
		self:PlayAnim(self.BoltCycleAnim, duration, false, function(wep)
			if not IsValid(wep) then return end
			wep:SetNW2Bool("WelrodBolt", false)
			wep:SetNW2Float("WelrodBoltEnd", 0)
			wep:PlayAnim("idle", 1, not wep.NoIdleLoop, nil, false, true)
		end)
	end
end

SWEP.CustomShell = "9x19"
SWEP.EjectPos = Vector(4.5, 3, -21)
SWEP.EjectAng = Angle(0, 0, 0)

SWEP.weight = 0.9
SWEP.ScrappersSlot = "Secondary"
SWEP.weaponInvCategory = 2
SWEP.ShellEject = "EjectBrass_9mm"
SWEP.Primary.ClipSize = 8
SWEP.Primary.DefaultClip = 8
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "9x19 mm Parabellum"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 52
SWEP.Primary.Sound = {"sandstorm/welrod/shot_01.ogg", 75, 90, 100}
SWEP.SupressedSound = {"sandstorm/welrod/shot_supp_01.ogg", 65, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_hammer.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.Primary.Force = 38
SWEP.Primary.Wait = PISTOLS_WAIT
SWEP.ReloadTime = 3.5

SWEP.DeploySnd = {"homigrad/weapons/draw_pistol.mp3", 55, 100, 110}
SWEP.HolsterSnd = {"homigrad/weapons/holster_pistol.mp3", 55, 100, 110}
SWEP.HoldType = "revolver"
SWEP.ZoomPos = Vector(0, -0.984, 2.6808)
SWEP.RHandPos = Vector(-5, -1.5, 2)
SWEP.LHandPos = false
SWEP.SprayRand = {Angle(-0.01, -0.01, 0), Angle(-0.02, 0.01, 0)}
SWEP.Ergonomics = 1
SWEP.Penetration = 12
SWEP.ShockMultiplier = 1
SWEP.punchmul = 1.5
SWEP.punchspeed = 3

SWEP.LocalMuzzlePos = Vector(1.8, -1.1, 1.9)
SWEP.LocalMuzzleAng = Angle(0, 0, 0)
SWEP.WeaponEyeAngles = Angle(0, 0, 0)

SWEP.WorldPos = Vector(5.5, -2, -1.5)
SWEP.WorldAng = Angle(0, 0, 0)
SWEP.UseCustomWorldModel = true
SWEP.attPos = Vector(0, 0, 0)
SWEP.attAng = Angle(0.4, 0, 90)
SWEP.lengthSub = 25
SWEP.holsteredBone = "ValveBiped.Bip01_R_Thigh"
SWEP.holsteredPos = Vector(0, -3, 2)
SWEP.holsteredAng = Angle(0, 20, 30)
SWEP.shouldntDrawHolstered = true
SWEP.ImmobilizationMul = 1

SWEP.RHPos = Vector(12, -4.5, 3.5)
SWEP.RHAng = Angle(5, -5, 90)
SWEP.LHPos = Vector(-1.2, -1.4, -2.8)
SWEP.LHAng = Angle(5, 9, -100)
SWEP.ShootAnimMul = 3
SWEP.SightSlideOffset = 1.2

SWEP.podkid = 1

SWEP.PPSMuzzleEffect = "pcf_jack_mf_suppressed"

SWEP.availableAttachments = {}
SWEP.StartAtt = {}

function SWEP:PrimaryShootPost()
	if CLIENT then
		if self.reload or not self:ShouldUseFakeModel() then return end

		local wm = self:GetWM()
		if not IsValid(wm) then return end

		local sequenceID = wm:LookupSequence("base_fire_1")
		if sequenceID == nil or sequenceID < 0 then return end

		local duration = wm:SequenceDuration(sequenceID)
		self:PlayAnim("fire", duration > 0 and duration or 0.4, false, function()
			if not IsValid(self) then return end
			if self:Clip1() <= 0 then
				local emptySeq = wm:LookupSequence("idle_empty")
				if emptySeq ~= nil and emptySeq >= 0 then
					self:PlayAnim("idle_empty", 1, not self.NoIdleLoop)
					return
				end
			end
			self:PlayAnim("idle", 1, not self.NoIdleLoop)
		end)
		return
	end

	if self:Clip1() > 0 then
		self:SetNW2Bool("WelrodBolt", true)
	end
end
