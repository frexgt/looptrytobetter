-- "addons\\loop\\lua\\weapons\\weapon_famas.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "FAMAS"
SWEP.Author = ""
SWEP.Instructions = ""
SWEP.Category = "Weapons - Assault Rifles"
SWEP.WeaponRecoilMul = 0.7
SWEP.holsteredBone = "ValveBiped.Bip01_Spine2"
SWEP.holsteredPos = Vector(4, 6, -6)
SWEP.holsteredAng = Angle(220, 0, 180)
SWEP.Slot = 2
SWEP.SlotPos = 10
SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/w_rif_m4a1.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_famas.mdl"
SWEP.WepSelectIcon2 = Material("vgui/fn2000.png")
SWEP.IconOverride = "vgui/fn2000.png"


SWEP.FakePos = Vector(-14, 4, 8.2)
SWEP.FakeAng = Angle(0, 0, -0)
SWEP.AttachmentPos = Vector(-0.3, -0.22, -0.8)
SWEP.AttachmentAng = Angle(0, 0, 90)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeBodyGroups = "010111"
SWEP.FakeEjectBrassATT = "2"
SWEP.FakeViewBobBone = "ValveBiped.Bip01_R_Hand"
SWEP.FakeViewBobBaseBone = "ValveBiped.Bip01_L_UpperArm"
SWEP.ViewPunchDiv = 1

SWEP.AnimsEvents = {
	["base_inspect"] = {
		[0.01] = function(self) self:EmitSound("arc9_eft_shared/weap_handon.ogg") end,
		[0.4] = function(self) self:PlayInspectSpin() end,
		[0.8] = function(self) self:PlayInspectSpin() end,		},
	["base_reload"] = {
		[0.10] = function(self) self:EmitSound("weapons/darsu_eft/aug/g36_mag_out.ogg") end,
		[0.2] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_in3.ogg") end,
		[0.4] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/aug/g36_mag_in.ogg") end,
	},
	["base_reloadempty"] = {
		[0.10] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_mag_releasebutton.ogg") end,
		[0.15] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_mag_out.ogg") end,
		[0.23] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_mag_in.ogg") end,
		[0.65] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_bolt_catchrelease.ogg") end,
	},
}

SWEP.AnimList = {
	["idle"] = "base_idle",
	["draw"] = "draw",
	["fire"] = "base_fire_1",
	["reload"] = "base_reload",
	["reload_empty"] = "base_reloadempty",
	["inspect"] = "base_inspect",
}

SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = 30
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "5.56x45 mm"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 34
SWEP.Primary.Spread = 0
SWEP.Primary.Force = 30
SWEP.Primary.Wait = 0.06
SWEP.Primary.Sound = {"weapons/darsu_eft/m4a1/fire_new/m4a1_outdoor_close_onseshot_01.wav", 85, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_empty.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.SupressedSound = {"weapons/darsu_eft/m4a1/fire_new/m4a1_fire_silenced_close_loop2.wav", 65, 90, 100}
SWEP.DistSound = "weapons/darsu_eft/m4a1/fire_new/tx15_fire_outdoor_close.wav"

SWEP.CustomShell = "556"
SWEP.ShellEject = "EjectBrass_556"
SWEP.LocalMuzzlePos = Vector(11, 1.1, 4.5)
SWEP.LocalMuzzleAng = Angle(0, 0, 0)
SWEP.WeaponEyeAngles = Angle(0, 0, 0)
SWEP.HoldType = "rpg"
SWEP.weight = 3.2
SWEP.ScrappersSlot = "Primary"
SWEP.weaponInvCategory = 1
SWEP.Ergonomics = 0.9
SWEP.Penetration = 19
SWEP.ReloadTime = 3.5
SWEP.ShootAnimMul = 2
SWEP.RHandPos = Vector(0, -1, 0)
SWEP.LHandPos = Vector(7, -2, -2)
SWEP.handsAng = Angle(-15, 9, 0)
SWEP.ZoomPos = Vector(0, 1.0714, 7.718)
SWEP.ShockMultiplier = 2
SWEP.WorldPos = Vector(4, -0.8, -0.5)
SWEP.WorldAng = Angle(0, 0, 0)
SWEP.UseCustomWorldModel = true
SWEP.lengthSub = 30

SWEP.availableAttachments = {
		sight = {
		["mountType"] = {"picatinny"},
		["mount"] = {["picatinny"] = Vector(-12, 4.7, -0.18)},
	},
	barrel = {
		[1] = {"supressor2", Vector(0, 0, 0), {}},
		[2] = {"supressor5", Vector(0, 0, 0), {}},
		[3] = {"supressor6", Vector(0, 0, 0), {}},
		["mount"] = Vector(-1.2, 0.82, -0.2),
	},
		grip = {
		["mount"] = {["picatinny"] = Vector(9, 0.8, -0.2)},
		["mountType"] = {"picatinny"},
		["mountAngle"] = Angle(0,0,0)
	},
}

function SWEP:Deploy()
	self:StartDeploy()
	self:PlayAnim("draw", 0.5, false, function()
		if IsValid(self) then self:PlayAnim("idle", 1, not self.NoIdleLoop) end
	end)
	return true
end

function SWEP:PrimaryShootPost()
	if not CLIENT or self.reload or not self:ShouldUseFakeModel() then return end

	local wm = self:GetWM()
	if not IsValid(wm) then return end

	local sequenceID = wm:LookupSequence("fire")
	if sequenceID == nil or sequenceID < 0 then return end

	local duration = wm:SequenceDuration(sequenceID)
	self:PlayAnim("fire", duration > 0 and duration or 0.15, false, function()
		if IsValid(self) then self:PlayAnim("idle", 1, not self.NoIdleLoop) end
	end)
end
