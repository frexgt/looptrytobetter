-- "addons\\loop\\lua\\weapons\\weapon_m45.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "Colt M45A1"
SWEP.Author = "Colt's Manufacturing Company"
SWEP.Instructions = "Pistol chambered in .45 ACP"
SWEP.Category = "Weapons - Pistols"
SWEP.ARC9LHIKTimings = {
	["inspect"] = { 2, 2 },
}

SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/w_pist_deagle.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_m45a1.mdl"

SWEP.WepSelectIcon2 = Material("entities/arc9_eft_m45.png")
SWEP.IconOverride = "entities/arc9_eft_m45.png"
SWEP.WepSelectIcon2box = true

SWEP.cameraShakeMul = 1

SWEP.FakePos = Vector(-22, 2.2, 9)
SWEP.FakeAng = Angle(0, 0, 0)
SWEP.AttachmentPos = Vector(-0.5, 1.3, 0.5)
SWEP.AttachmentAng = Angle(0, 0, 0)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeBodyGroups = "00000000"
SWEP.FakeEjectBrassATT = "2"
SWEP.MagIndex = nil
SWEP.FakeScale = 1

SWEP.FakeMagDropBone = "b_wpn_mag"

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
	["base_reload"] = {
		[0.15] = function(self) self:EmitSound("sandstorm/m45a1/foley/m45a1_foley_mag_out.ogg") end,
		[0.2] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_in1.ogg") end,
		[0.4] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out1.ogg") end,
		[0.55] = function(self) self:EmitSound("sandstorm/m45a1/foley/m45a1_foley_mag_in.ogg") end,
	},
	["base_reloadempty"] = {
		[0.025] = function(self) self:EmitSound("sandstorm/m45a1/foley/m45a1_foley_slide_back.ogg") end,
		[0.2] = function(self) self:EmitSound("sandstorm/m45a1/foley/m45a1_foley_mag_out.ogg") end,
		[0.23] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out1.ogg") end,
		[0.5] = function(self) self:EmitSound("sandstorm/m45a1/foley/m45a1_foley_mag_in.ogg") end,
		[0.7] = function(self) self:EmitSound("sandstorm/m45a1/foley/m45a1_foley_slide_release.ogg") end,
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

SWEP.CustomShell = "45acp"
SWEP.EjectPos = Vector(4.5, 3, -21)
SWEP.EjectAng = Angle(0, 0, 0)

SWEP.weight = 1
SWEP.ScrappersSlot = "Secondary"
SWEP.weaponInvCategory = 2
SWEP.ShellEject = "EjectBrass_9mm"
SWEP.Primary.ClipSize = 7
SWEP.Primary.DefaultClip = 7
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = ".45 ACP"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 21
SWEP.Primary.Sound = {"sandstorm/m45a1/shot_01.ogg", 75, 90, 100}
SWEP.SupressedSound = {"sandstorm/m45a1/shot_supp_01.ogg", 65, 90, 100}
SWEP.Primary.SoundEmpty = {"zcitysnd/sound/weapons/m1911/handling/m1911_empty.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.Primary.Force = 25
SWEP.Primary.Wait = PISTOLS_WAIT
SWEP.ReloadTime = 3.5

SWEP.DeploySnd = {"homigrad/weapons/draw_pistol.mp3", 55, 100, 110}
SWEP.HolsterSnd = {"homigrad/weapons/holster_pistol.mp3", 55, 100, 110}
SWEP.HoldType = "revolver"
SWEP.ZoomPos = Vector(0, -0.234, 8.0616)
SWEP.RHandPos = Vector(-13.5, 0, 3)
SWEP.LHandPos = false
SWEP.SprayRand = {Angle(-0.03, -0.03, 0), Angle(-0.05, 0.03, 0)}
SWEP.Ergonomics = 1.2
SWEP.Penetration = 11.5
SWEP.ShockMultiplier = 1
SWEP.punchmul = 1.5
SWEP.punchspeed = 3

SWEP.LocalMuzzlePos = Vector(-4.3, -0.2, 7)
SWEP.LocalMuzzleAng = Angle(0, 0, 0)
SWEP.WeaponEyeAngles = Angle(0, 0, 0)

SWEP.WorldPos = Vector(11, -0.8, 2.6)
SWEP.WorldAng = Angle(0, 0, 0)
SWEP.UseCustomWorldModel = true
SWEP.attPos = Vector(0, -2, -0.5)
SWEP.attAng = Angle(0, 0, 0)
SWEP.lengthSub = 25
SWEP.holsteredBone = "ValveBiped.Bip01_R_Thigh"
SWEP.holsteredPos = Vector(0, 1, -7)
SWEP.holsteredAng = Angle(0, 20, 30)
SWEP.shouldntDrawHolstered = true
SWEP.ImmobilizationMul = 1

SWEP.RHPos = Vector(12, -4.5, 3)
SWEP.RHAng = Angle(0, -5, 90)
SWEP.LHPos = Vector(-1.2, -1.4, -2.8)
SWEP.LHAng = Angle(5, 9, -100)
SWEP.ShootAnimMul = 3
SWEP.SightSlideOffset = 0.8
SWEP.Slot = 2
SWEP.SlotPos = 10

SWEP.podkid = 1

SWEP.availableAttachments = {
	barrel = {
		[1] = {"supressor1", Vector(0, 0, 0), {}},
		[2] = {"supressor2", Vector(0, 0, 0), {}},
		["mount"] = Vector(0.5, 0.73, 0),
	},
}
SWEP.StartAtt = {}

SWEP.DistSound = "m9/m9_dist.wav"

function SWEP:PrimaryShootPost()
	if not CLIENT or self.reload or not self:ShouldUseFakeModel() then return end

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
end
