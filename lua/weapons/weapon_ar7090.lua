-- "addons\\loop\\lua\\weapons\\weapon_ar7090.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "P.I.P AR-7090"
SWEP.Author = "P.I.P"
SWEP.Instructions = "Light machine gun chambered in 7.62x51 mm\n\nRate of fire 650 rounds per minute"
SWEP.Category = "Weapons - Machineguns"
SWEP.WeaponRecoilMul = 0.5
SWEP.holsteredBone = "ValveBiped.Bip01_Spine2"
SWEP.holsteredPos = Vector(4, 6, -6)
SWEP.holsteredAng = Angle(220, 0, 180)
SWEP.Slot = 2
SWEP.SlotPos = 10

SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/sandswep/w_sand_ar7090.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_ar7090.mdl"

SWEP.ARC9ActionLHIKFadeOutTime = 0.5
SWEP.ARC9ActionLHIKFadeInTime = 1
SWEP.ARC9LHIKTimings = {
	["reload_empty"] = { 0.25, 2.1 },
	["reload"]       = { 0.15, 0.35 },
	["inspect"] = { 0.5, 0.85 },
}

SWEP.FakePos = Vector(-7, 1.8, 9)
SWEP.FakeAng = Angle(0, 0, 0)
SWEP.AttachmentPos = Vector(0, -0.5, 0)
SWEP.AttachmentAng = Angle(0, 0, 0)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeBodyGroups = "02001"
SWEP.FakeEjectBrassATT = "2"
SWEP.WepSelectIcon2 = Material("vgui/kylemet.png")
SWEP.IconOverride = "vgui/kylemet.png"
SWEP.FakeViewBobBone = "ValveBiped.Bip01_R_Hand"
SWEP.FakeViewBobBaseBone = "ValveBiped.Bip01_L_UpperArm"
SWEP.ViewPunchDiv = 1

SWEP.FakeMagDropBone = "b_wpn_mag"

SWEP.AnimsEvents = {
	["base_inspect"] = {
		[0.01] = function(self) self:EmitSound("arc9_eft_shared/weap_handon.ogg") end,
		[0.4] = function(self) self:PlayInspectSpin() end,
		[0.8] = function(self) self:PlayInspectSpin() end,
	},
	["drum_reload"] = {
		[0.1] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magout_metal.ogg") end,
		[0.2] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_in3.ogg") end,
		[0.4] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magin_metal.ogg") end,
	},
	["drum_reloadempty"] = {
		[0.1] = function(self) self:EmitSound("weapons/darsu_eft/ak/ak74_magrelease_button.ogg") end,
		[0.15] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magout_metal.ogg") end,
		[0.23] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magin_metal.ogg") end,
		[0.65] = function(self) self:EmitSound("weapons/darsu_eft/ak/akms_slider_up.ogg") end,
		[0.75] = function(self) self:EmitSound("weapons/darsu_eft/ak/akms_slider_down.ogg") end,
	},
}

SWEP.AnimList = {
	["fire"] = "base_fire_1",
	["idle"] = "base_idle",
	["reload"] = "drum_reload",
	["reload_empty"] = "drum_reloadempty",
	["inspect"] = "base_inspect",
}

SWEP.StartAtt = {}
SWEP.availableAttachments = {
	barrel = {
		[1] = {"supressor9", Vector(0, 0, 0), {}},
		[2] = {"supressor16", Vector(0, 0, 0), {}},
		[3] = {"supressor15", Vector(0, 0, 0), {}},
		["mount"] = Vector(-0, 0, 0),
	},
	grip = {
		["mount"] = {["picatinny"] = Vector(5, 0.2, -0)},
		["mountType"] = {"picatinny"},
		["mountAngle"] = Angle(0,0,0)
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

SWEP.weaponInvCategory = 1
SWEP.Primary.ClipSize = 80
SWEP.Primary.DefaultClip = 80
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "7.62x51 mm"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 40
SWEP.Primary.Spread = 0
SWEP.Primary.Force = 35
SWEP.Primary.Wait = 0.093
SWEP.Primary.Sound = {"sandstorm/ar7090/shot_single_01.ogg", 85, 90, 100}
SWEP.SupressedSound = {"sandstorm/ar7090/shot_single_supp_01.ogg", 65, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_empty.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.ReloadTime = 6

SWEP.PPSMuzzleEffect = "pcf_jack_mf_mrifle1"
SWEP.CustomShell = "762x51"
SWEP.ShellEject = "EjectBrass_762"

SWEP.LocalMuzzlePos = Vector(19, -0.65, 5.15)
SWEP.LocalMuzzleAng = Angle(0, 0, 0)
SWEP.WeaponEyeAngles = Angle(0, 0, 0)

SWEP.HoldType = "rpg"
SWEP.weight = 6.8
SWEP.ScrappersSlot = "Primary"

SWEP.WorldPos = Vector(4, -0.8, -0.5)
SWEP.WorldAng = Angle(0, 0, 0)
SWEP.UseCustomWorldModel = true
SWEP.attPos = Vector(1, 0, 0)
SWEP.attAng = Angle(-0.02, 0, 0)
SWEP.lengthSub = 35

SWEP.RHandPos = Vector(0, -1, 0)
SWEP.LHandPos = Vector(7, -2, -2)
SWEP.RHPos = Vector(3, -7, 3.5)
SWEP.RHAng = Angle(0, -8, 90)
SWEP.LHPos = Vector(13, 1.6, -3)
SWEP.LHAng = Angle(-110, -180, 5)
SWEP.ShootAnimMul = 2

SWEP.Penetration = 24
SWEP.Spray = {}
for i = 1, 40 do
	SWEP.Spray[i] = Angle(-0.0, 0, 0) * 1
end

SWEP.Ergonomics = 0.4
SWEP.RecoilMul = 1
SWEP.animposmul = 2
SWEP.ZoomPos = Vector(0, -0.6264, 7.1112)


SWEP.GunCamPos = Vector(4, -15, -6)
SWEP.GunCamAng = Angle(190, -5, -100)

SWEP.DistSound = "sandstorm/ar7090/shot_single_01.ogg"


function SWEP:PrimaryShootPost()
	if not CLIENT or self.reload or not self:ShouldUseFakeModel() then return end

	local wm = self:GetWM()
	if not IsValid(wm) then return end

	local sequenceID = wm:LookupSequence("base_fire_1")
	if sequenceID == nil or sequenceID < 0 then return end

	local duration = wm:SequenceDuration(sequenceID)
	self:PlayAnim("fire", duration > 0 and duration or 0.15, false, function()
		if IsValid(self) then self:PlayAnim("idle", 1, not self.NoIdleLoop) end
	end)
end
