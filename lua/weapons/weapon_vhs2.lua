-- "addons\\loop\\lua\\weapons\\weapon_vhs2.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "HS Produkt VHS-2"
SWEP.Author = "HS Produkt"
SWEP.Instructions = "Bullpup assault rifle chambered in 5.56x45 mm\n\nRate of fire 730 rounds per minute"
SWEP.Category = "Weapons - Assault Rifles"
SWEP.WeaponRecoilMul = 0.65
SWEP.holsteredBone = "ValveBiped.Bip01_Spine2"
SWEP.holsteredPos = Vector(4, 6, -6)
SWEP.holsteredAng = Angle(220, 0, 180)
SWEP.Slot = 2
SWEP.SlotPos = 10

SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/sandswep/w_sand_vhs2.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_vhs2.mdl"
SWEP.WepSelectIcon2 = Material("vgui/vhs2.png")
SWEP.IconOverride = "vgui/vhs2.png"

SWEP.ARC9ActionLHIKFadeOutTime = 0.5
SWEP.ARC9ActionLHIKFadeInTime = 1
SWEP.ARC9LHIKTimings = {
	["reload_empty"] = { 0.25, 0.85 },
	["reload"]       = { 0.15, 0.35 },
	["inspect"] = { 0.45, 0.9 },
}

SWEP.FakePos = Vector(-7, 2.1, 8)
SWEP.FakeAng = Angle(0, 0, 0)
SWEP.AttachmentPos = Vector(-0.3, -0.22, -0.8)
SWEP.AttachmentAng = Angle(0, 0, 90)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeBodyGroups = "000100"
SWEP.FakeEjectBrassATT = "2"
SWEP.SightBodygroup = 0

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

		wm:SetBodygroup(self.SightBodygroup, want)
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
SWEP.Primary.Wait = 0.0822
SWEP.Primary.Sound = {"weapons/darsu_eft/aug/fire_new/aug_outdoor_close_loop3.wav", 85, 90, 100}
SWEP.SupressedSound = {"weapons/darsu_eft/aug/fire_new/aug_outdoor_close_silenced_loop1.wav", 65, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_empty.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.ReloadTime = 3.7

SWEP.PPSMuzzleEffect = "pcf_jack_mf_mrifle1"
SWEP.CustomShell = "556"
SWEP.ShellEject = "EjectBrass_556"

SWEP.LocalMuzzlePos = Vector(18, -0.85, 4.25)
SWEP.LocalMuzzleAng = Angle(0, 0, 0)
SWEP.WeaponEyeAngles = Angle(0, 0, 0)

SWEP.HoldType = "rpg"
SWEP.weight = 3.4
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

SWEP.Ergonomics = 0.9
SWEP.RecoilMul = 1
SWEP.animposmul = 2
SWEP.ZoomPos = Vector(0, -0.8832, 7.5396)

SWEP.GunCamPos = Vector(4, -15, -6)
SWEP.GunCamAng = Angle(190, -5, -100)

SWEP.DistSound = "weapons/darsu_eft/aug/fire_new/aug_outdoor_close_loop3.wav"

SWEP.availableAttachments = {
	sight = {
		["mountType"] = {"picatinny"},
		["mount"] = {[ "picatinny"] = Vector(-15, 0.8, -2.5)},
		["mountAngle"] = Angle(0,0,-90)
	},
	barrel = {
		[1] = {"supressor6", Vector(0, 0, 0), {}},
		[2] = {"supressor5", Vector(0, 0, 0), {}},
		["mount"] = Vector(-1.5, 0.82, -0.2),
	},
}
SWEP.StartAtt = {}

SWEP.HideMagBone = true

function SWEP:ModelCreated(model)
	if not CLIENT then return end
	if not IsValid(model) then return end

	if self.HideMagBone then
		local magbone = model:LookupBone("b_wpn_mag_2")
		if magbone then
			model:ManipulateBoneScale(magbone, Vector(0.001, 0.001, 0.001))
		end
	end

	if not self.FakeBodyGroups then return end

	model:SetBodyGroups(self.FakeBodyGroups)

	for i = 0, #model:GetMaterials() - 1 do
		model:SetSubMaterial(i, "")
	end
end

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
