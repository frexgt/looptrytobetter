-- "addons\\loop\\lua\\weapons\\weapon_rpk.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--made by lazzy https://steamcommunity.com/id/TimeToFuckinDie
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "RPK-Alpha"
SWEP.Author = "Molot-Oruzhie"
SWEP.Instructions = "Civilian carbine chambered in 5.45x39 mm\n\nRate of fire 400 rounds per minute, semi-automatic only"
SWEP.Category = "Weapons - Machineguns"
SWEP.Slot = 2
SWEP.SlotPos = 10

SWEP.ARC9ActionLHIKFadeOutTime = 0.5
SWEP.ARC9ActionLHIKFadeInTime = 1
SWEP.ARC9LHIKTimings = {
	["reload_empty"] = { 0.3, 2.5 },
	["reload"]       = { 0.1, 0.3 },
	["inspect"] = { 0.5, 1 },
}

SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/w_rif_m4a1.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_akalpha.mdl"

SWEP.FakePos = Vector(-7, 2, 8.3)
SWEP.FakeAng = Angle(0, 0, 0)
SWEP.AttachmentPos = Vector(7, 0, 0)
SWEP.AttachmentAng = Angle(0, 0, 0)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeBodyGroups = "0001"
SWEP.ZoomPos = Vector(0, -0.4142, 7.4794)


SWEP.GunCamPos = Vector(4, -15, -6)
SWEP.GunCamAng = Angle(190, -5, -100)

SWEP.FakeEjectBrassATT = "2"
SWEP.FakeViewBobBone = "ValveBiped.Bip01_R_Hand"
SWEP.FakeViewBobBaseBone = "ValveBiped.Bip01_L_UpperArm"
SWEP.ViewPunchDiv = 1


SWEP.FakeMagDropBone = 50
SWEP.MagModel = "models/weapons/mods/mag_ak_magpul_pmag_30_ak_akm_gen_m3_762x39_30.mdl"

SWEP.AnimsEvents = {
	["base_inspect"] = {
		[0.01] = function(self) self:EmitSound("arc9_eft_shared/weap_handon.ogg") end,
		[0.4] = function(self) self:PlayInspectSpin() end,
		[0.8] = function(self) self:PlayInspectSpin() end,		},
	["base_reload"] = {
		[0.10] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magout_metal.ogg") end,
		[0.2] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_in3.ogg") end,
		[0.4] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magin_metal.ogg") end,
	},
	["base_reloadempty"] = {
		[0.10] = function(self) self:EmitSound("weapons/darsu_eft/ak/ak74_magrelease_button.ogg") end,
		[0.15] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magout_metal.ogg") end,
		[0.23] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out3.ogg") end,
		[0.45] = function(self) self:EmitSound("weapons/darsu_eft/ak/akm_magin_metal.ogg") end,
		[0.75] = function(self) self:EmitSound("weapons/darsu_eft/ak/akms_slider_up.ogg") end,
		[0.82] = function(self) self:EmitSound("weapons/darsu_eft/ak/akms_slider_down.ogg") end,
	},
}

SWEP.AnimList = {
	["fire"] = "fire",
	["idle"] = "idle",
	["reload"] = "base_reload",
	["reload_empty"] = "base_reloadempty",
	["inspect"] = "base_inspect",
}

SWEP.Primary.ClipSize = 45
SWEP.Primary.DefaultClip = 45
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "7.62x39 mm"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 37
SWEP.Primary.Spread = 0
SWEP.Primary.Force = 31
SWEP.Primary.Sound = {"weapons/darsu_eft/ak/fire_new/shot_single_01.ogg", 85, 90, 100}
SWEP.SupressedSound = {"weapons/darsu_eft/ak/fire_new/akm_close_loop_silenced_2.wav", 65, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_empty.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.Primary.Wait = 0.09091
SWEP.ReloadTime = 4
SWEP.ReloadHold = nil
SWEP.FakeVPShouldUseHand = false
SWEP.animposmul = 2

SWEP.PPSMuzzleEffect = "pcf_jack_mf_mrifle1"
SWEP.CustomShell = "762x39"
SWEP.ShellEject = "EjectBrass_762"

SWEP.LocalMuzzlePos = Vector(16, -0.5, 4.8)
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
SWEP.lengthSub = 25
SWEP.handsAng = Angle(7, 2, 0)
SWEP.DistSound = "weapons/darsu_eft/ak/fire_new/rpk16_outdoor_close_loop_2.wav"

SWEP.holsteredBone = "ValveBiped.Bip01_Spine2"
SWEP.holsteredPos = Vector(4, 6, -6)
SWEP.holsteredAng = Angle(220, 0, 180)

SWEP.RHandPos = Vector(0, -1, 0)
SWEP.LHandPos = Vector(7, -2, -2)
SWEP.RHPos = Vector(3, -7, 3.5)
SWEP.RHAng = Angle(0, -8, 90)
SWEP.LHPos = Vector(11, 1.6, -3)
SWEP.LHAng = Angle(-110, -180, 5)
SWEP.ShootAnimMul = 2

SWEP.Penetration = 18

SWEP.Spray = {}
for i = 1, 30 do
	SWEP.Spray[i] = Angle(-0.0, 0, 0) * 1
end

SWEP.Ergonomics = 0.5
SWEP.RecoilMul = 1

SWEP.WepSelectIcon2 = Material("vgui/akalpha.png")
SWEP.IconOverride = "vgui/akalpha.png"

SWEP.weaponInvCategory = 1
SWEP.CustomEjectAngle = Angle(0, 0, 90)

SWEP.StartAtt = {}
SWEP.availableAttachments = {
	barrel = {
		[1] = {"supressor3", Vector(0, 0, 0), {}},
		[2] = {"supressor4", Vector(0, 0, 0), {}},
		[3] = {"supressor15", Vector(1.3, 0, 0), {}},
		["mount"] = Vector(-9, -0.1, 0),
	},
	sight = {
		["mountType"] = {"picatinny"},
		["mount"] = {["picatinny"] = Vector(-24, 0, 1.4)},
		["mountAngle"] = Angle(0,0,90)
	},
	grip = {
		["mount"] = {["picatinny"] = Vector(2.2, 1.3, -1)},
		["mountType"] = {"picatinny"},
		["mountAngle"] = Angle(0,0,90)
	},
}

local path = "weapons/darsu_eft/ak/"

function SWEP:AllowedInspect()
	if not self:CanUse() then return end
	if self.isReloading then return end
	if self:Clip1() < self.Primary.ClipSize then return end
	if self.drawBullet == false then return end
	return true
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

		local grp = wm:GetNumBodyGroups() - 2
		wm:SetBodygroup(grp, want)
		self.sightBGState = want
	end

	function SWEP:Think()
		self:UpdateSightBodygroup()
	end
end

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

function SWEP:AnimHoldPost(model)
end


SWEP.FireAnimTime = 0.15
SWEP.FireAnimCandidates = {"base_fire_1", "base_fire_2"}

function SWEP:PrimaryShootPost()
	if not CLIENT then return end
	if self.reload then return end
	if not self:ShouldUseFakeModel() then return end

	local worldModel = self:GetWM()
	if not IsValid(worldModel) then return end

	local selectedSequence
	for _, sequenceName in ipairs(self.FireAnimCandidates) do
		local sequenceID = worldModel:LookupSequence(sequenceName)
		if sequenceID ~= nil and sequenceID >= 0 then
			selectedSequence = sequenceName
			break
		end
	end

	if not selectedSequence then return end

	self.AnimList.fire = selectedSequence
	self:PlayAnim("base_fire_1", self.FireAnimTime, false, function()
		if not IsValid(self) then return end
		self:PlayAnim("idle", 1, not self.NoIdleLoop)
	end)
end
