-- "addons\\loop\\lua\\weapons\\weapon_f2000.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "FN F2000"
SWEP.Author = "FN Herstal"
SWEP.Instructions = "Assault rifle chambered in 5.56x45 mm\n\nRate of fire 850 rounds per minute"
SWEP.Category = "Weapons - Assault Rifles"
SWEP.WeaponRecoilMul = 0.7
SWEP.holsteredBone = "ValveBiped.Bip01_Spine2"
SWEP.holsteredPos = Vector(4, 6, -6)
SWEP.holsteredAng = Angle(220, 0, 180)
SWEP.Slot = 2
SWEP.SlotPos = 10

SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/sandswep/w_sand_f2000.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_f2000.mdl"
SWEP.WepSelectIcon2 = Material("vgui/fn2000.png")
SWEP.IconOverride = "vgui/fn2000.png"

SWEP.ARC9ActionLHIKFadeOutTime = 0.5
SWEP.ARC9ActionLHIKFadeInTime = 1
SWEP.ARC9LHIKTimings = {
	["reload_empty"] = { 0.25, 0.85 },
	["reload"]       = { 0.15, 0.35 },
	["inspect"] = { 0.45, 0.9 },
}

SWEP.FakePos = Vector(-7, 2, 8.6)
SWEP.FakeAng = Angle(0, 0, -0)
SWEP.AttachmentPos = Vector(-0, -0.5, 0.1)
SWEP.AttachmentAng = Angle(0, 0, 0)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeBodyGroups = "00100111"
SWEP.FakeEjectBrassATT = "2"
SWEP.SightBodygroupStates = {[3] = true, [4] = true}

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
	["base_reload"] = {
		[0.1] = function(self) self:EmitSound("weapons/darsu_eft/aug/g36_mag_out.ogg") end,
		[0.2] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_in3.ogg") end,
		[0.4] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/aug/g36_mag_in.ogg") end,
	},
	["base_reloadempty"] = {
		[0.1] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_mag_releasebutton.ogg") end,
		[0.15] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_mag_out.ogg") end,
		[0.23] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_mag_in.ogg") end,
		[0.65] = function(self) self:EmitSound("weapons/darsu_eft/g36/g36_bolt_catchrelease.ogg") end,
	},
}

SWEP.AnimList = {
	["fire"] = "base_fire_1",
	["idle"] = "base_idle",
	["reload"] = "base_reload",
	["reload_empty"] = "base_reloadempty",
	["inspect"] = "base_inspect",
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

if CLIENT then
	function SWEP:UpdateSightBodygroup()
		local wm = self:GetWM()
		if not IsValid(wm) then return end

		local atts = self:GetNetVar("attachments") or self.attachments
		local slot = istable(atts) and atts.sight
		local has = istable(slot) and not table.IsEmpty(slot) and slot[1] ~= "empty"
		local want = has and 1 or 0
		if self.sightBGState == want then return end

		for grp in pairs(self.SightBodygroupStates) do
			wm:SetBodygroup(grp, want)
		end
		self.sightBGState = want
	end

	function SWEP:Think()
		self:UpdateSightBodygroup()
	end
end

SWEP.weaponInvCategory = 1
SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = 30
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "5.56x45 mm"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 34
SWEP.Primary.Spread = 0
SWEP.Primary.Force = 30
SWEP.Primary.Wait = 0.0706
SWEP.Primary.Sound = {"weapons/darsu_eft/m4a1/fire_new/m4a1_outdoor_close_onseshot_01.wav", 85, 90, 100}
SWEP.SupressedSound = {"weapons/darsu_eft/m4a1/fire_new/m4a1_fire_silenced_close_loop2.wav", 65, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_empty.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.ReloadTime = 3.5

SWEP.PPSMuzzleEffect = "pcf_jack_mf_mrifle1"
SWEP.CustomShell = "556"
SWEP.ShellEject = "EjectBrass_556"

SWEP.LocalMuzzlePos = Vector(16.8, -0.65, 5.1)
SWEP.LocalMuzzleAng = Angle(0, 0, 0)
SWEP.WeaponEyeAngles = Angle(0, 0, 0)

SWEP.HoldType = "rpg"
SWEP.weight = 3.6
SWEP.ScrappersSlot = "Primary"

SWEP.WorldPos = Vector(4, -0.8, -0.5)
SWEP.WorldAng = Angle(0, 0, 0)
SWEP.UseCustomWorldModel = true
SWEP.attPos = Vector(1, 0, 0)
SWEP.attAng = Angle(-0.02, 0, 0)
SWEP.lengthSub = 30

SWEP.RHandPos = Vector(0, -1, 0)
SWEP.LHandPos = Vector(7, -2, -2)
SWEP.RHPos = Vector(3, -7, 3.5)
SWEP.RHAng = Angle(0, -8, 90)
SWEP.LHPos = Vector(11, 1.6, -3)
SWEP.LHAng = Angle(-110, -180, 5)
SWEP.ShootAnimMul = 2

SWEP.Penetration = 19
SWEP.Spray = {}
for i = 1, 30 do
	SWEP.Spray[i] = Angle(-0.0, 0, 0) * 1
end

SWEP.Ergonomics = 0.85
SWEP.RecoilMul = 1
SWEP.animposmul = 2
SWEP.ZoomPos = Vector(0, -0.6688, 7.364)

SWEP.GunCamPos = Vector(4, -15, -6)
SWEP.GunCamAng = Angle(190, -5, -100)

SWEP.DistSound = "weapons/darsu_eft/m4a1/fire_new/tx15_fire_outdoor_close.wav"

SWEP.availableAttachments = {
	sight = {
		["mountType"] = {"picatinny"},
		["mount"] = {["picatinny"] = Vector(-14, 1.45, 0.05)},
	},
	barrel = {
		[1] = {"supressor6", Vector(0, 0, 0), {}},
		[2] = {"supressor5", Vector(0, 0, 0), {}},
		["mount"] = Vector(-1.8,0, 0.1),
	},
}
SWEP.StartAtt = {}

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
