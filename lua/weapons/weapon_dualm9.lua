-- "addons\\loop\\lua\\weapons\\weapon_dualm9.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "Dual M9"
SWEP.Author = ""
SWEP.Instructions = "This akimbo pistols chambered on 9x19 mm Parabellum"
SWEP.Category = "Weapons - Pistols"
SWEP.Slot = 2
SWEP.SlotPos = 11
SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/w_pist_elite_single.mdl"
SWEP.WorldModelFake = "models/weapons/arc9_cs2/c_elite.mdl"
SWEP.WepSelectIcon2 = Material("vgui/dualm9.png")
SWEP.IconOverride = "vgui/dualm9.png"

SWEP.FakePos = Vector(-13, 2, 5)
SWEP.FakeAng = Angle(0, 0, 0)
SWEP.ZoomPos = Vector(-3, 2.3, 4)
SWEP.AttachmentPos = Vector(0, 0, -0.2)
SWEP.AttachmentAng = Angle(0, 0, 90)
SWEP.FakeAttachment = "muzzle"
SWEP.MuzzleBones = {left = 60, right = 62}
SWEP.MuzzleBoneList = {60, 62}
SWEP.FakeEjectBrassATT = "2"
SWEP.FakeViewBobBone = "ValveBiped.Bip01_R_Hand"
SWEP.FakeViewBobBaseBone = "ValveBiped.Bip01_R_Forearm"
SWEP.ViewPunchDiv = 1

SWEP.AnimList = {
	["idle"] = "idle",
	["idle_empty"] = "idle_leftrightempty",
	["draw"] = "draw",
	["reload"] = "reload",
	["reload_empty"] = "reload",
	["inspect"] = "inspect",
}

SWEP.AnimsEvents = {
	["inspect"] = {
		[0.01] = function(self) self:EmitSound("arc9_eft_shared/weap_handon.ogg") end,
		[0.4] = function(self) self:PlayInspectSpin() end,
		[0.8] = function(self) self:PlayInspectSpin() end,
	},
    ["reload"] = {
        [0.025] = function(self) self:EmitSound("zcitysnd/sound/weapons/m9/handling/m9_boltrelease.wav") end,
		[0.05] = function(self) self:EmitSound("zcitysnd/sound/weapons/m9/handling/m9_magout.wav") end,
		[0.35] = function(self) self:EmitSound("weapons/darsu_eft/57/fiveseven_mag_in.ogg") end,
		[0.65] = function(self) self:EmitSound("weapons/darsu_eft/57/fiveseven_mag_in.ogg") end,
		[0.85] = function(self) self:EmitSound("weapons/darsu_eft/57/fiveseven_slider_in_fast.ogg") end,
    },
    ["reload_empty"] = {
        [0.025] = function(self) self:EmitSound("zcitysnd/sound/weapons/m9/handling/m9_boltrelease.wav") end,
		[0.05] = function(self) self:EmitSound("zcitysnd/sound/weapons/m9/handling/m9_magout.wav") end,
		[0.35] = function(self) self:EmitSound("weapons/darsu_eft/57/fiveseven_mag_in.ogg") end,
		[0.65] = function(self) self:EmitSound("weapons/darsu_eft/57/fiveseven_mag_in.ogg") end,
		[0.85] = function(self) self:EmitSound("weapons/darsu_eft/57/fiveseven_slider_in_fast.ogg") end,
    },
}


SWEP.Primary.ClipSize = 30
SWEP.Primary.DefaultClip = 30
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "9x19 mm Parabellum"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 21
SWEP.Primary.Force = 22
SWEP.Primary.Wait = PISTOLS_WAIT
SWEP.Primary.Sound = {"sound/weapons/darsu_eft/m9a3/m9a3_fire_indoor_close.wav", 75, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_hammer.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.SupressedSound = {"sound/weapons/darsu_eft/m9a3/m9a3_fire_close_indoor_silenced.wav", 65, 90, 100}
SWEP.DistSound = "m9/m9_dist.wav"

SWEP.CustomShell = "9x19"
SWEP.ShellEject = "EjectBrass_9mm"
SWEP.LocalMuzzlePos = Vector(10.5, 2, 3)
SWEP.LocalMuzzleAng = Angle(0, 0, 0)
SWEP.WeaponEyeAngles = Angle(0, 0, 0)
SWEP.HoldType = "revolver"
SWEP.IsPistol = false
SWEP.PistolKinda = true
SWEP.KeepLeftHandOnSprint = true
SWEP.KeepLeftHandInParkour = true
SWEP.CanEpicRun = false
SWEP.weight = 1.8
SWEP.ScrappersSlot = "Secondary"
SWEP.weaponInvCategory = 2
SWEP.Ergonomics = 1.1
SWEP.Penetration = 11.5
SWEP.ReloadTime = 3.2
SWEP.ShootAnimMul = 3
SWEP.punchmul = 1.5
SWEP.punchspeed = 3
SWEP.RHandPos = Vector(-4, -1, 0)
SWEP.WorldPos = Vector(3.5, -1.5, -1)
SWEP.WorldAng = Angle(0, 0, 0)
SWEP.UseCustomWorldModel = true
SWEP.lengthSub = 22
SWEP.holsteredBone = "ValveBiped.Bip01_R_Thigh"
SWEP.shouldntDrawHolstered = true
SWEP.FakeMagDropBone = 50
SWEP.MagModel = "models/weapons/mods/mag_glock_bigstick_24.mdl"



SWEP.DeploySnd = {"homigrad/weapons/draw_pistol.mp3", 55, 100, 110}
SWEP.HolsterSnd = {"homigrad/weapons/holster_pistol.mp3", 55, 100, 110}

function SWEP:IsZoom()
	return false
end

function SWEP:Deploy()
	self:StartDeploy()
	self:PlayAnim("draw", 0.5, false, function()
		if IsValid(self) then self:PlayAnim("idle", 1, not self.NoIdleLoop) end
	end)
	return true
end

function SWEP:GetMuzzleAtt(ent, trueAtt, supressorAdd)
	local gun = ent or self:GetWeaponEntity()
	local side = self.shotSide or "left"
	if CLIENT and self:GetOwner() ~= LocalPlayer() then
		side = self:GetNWBool("MuzzleRight", false) and "right" or "left"
	end
	local bone = self.MuzzleBones[side]
	local matrix = CLIENT and self:ShouldUseFakeModel() and IsValid(gun) and gun:GetBoneMatrix(bone)
	if not matrix then return self.BaseClass.GetMuzzleAtt(self, ent, trueAtt, supressorAdd) end

	local pos, ang = matrix:GetTranslation(), matrix:GetAngles()
	pos, ang = LocalToWorld(self.attPos, self.attAng, pos, ang)
	pos, ang = LocalToWorld(self.AttachmentPos, self.AttachmentAng, pos, ang)
	if supressorAdd and self:HasAttachment("barrel", "supressor") then pos:Add(ang:Forward() * 10) end
	return {Pos = pos, Ang = ang}
end

function SWEP:Attachment_Transform(model, pos, ang, plc, att, attdata, available)
	local slot = available[plc]
	if plc ~= "barrel" or not slot then
		return self.BaseClass.Attachment_Transform(self, model, pos, ang, plc, att, attdata, available)
	end

	local wm = self:GetWM()
	if not IsValid(wm) then return end

	local owner = self:GetOwner()
	local preview = hg.attachmentsMenuPanel
	local hidden = IsValid(preview) and preview.previewPlacement == plc
	if (not IsValid(owner) or not attdata.norenderWhenDrop) and not hidden then
		for _, bone in ipairs(self.MuzzleBoneList) do
			local matrix = wm:GetBoneMatrix(bone)
			if not matrix then continue end

			local bonePos, boneAng = matrix:GetTranslation(), matrix:GetAngles()
			if isvector(att[2]) then bonePos, boneAng = LocalToWorld(att[2], angle_zero, bonePos, boneAng) end
			if isvector(slot.mount) then bonePos, boneAng = LocalToWorld(slot.mount, slot.mountAngle or angle_zero, bonePos, boneAng) end
			bonePos, boneAng = LocalToWorld(attdata.offset or vector_origin, attdata[3], bonePos, boneAng)
			model:SetRenderOrigin(bonePos)
			model:SetRenderAngles(boneAng)
			model:SetPos(bonePos)
			model:SetAngles(boneAng)
			model:SetupBones()
			model:DrawModel()
		end
	end
end

function SWEP:PrimaryShoot()
	local side = self.nextSide or "left"
	self.shotSide = side
	if SERVER then self:SetNWBool("MuzzleRight", side == "right") end
	self.BaseClass.PrimaryShoot(self)
	self.nextSide = side == "left" and "right" or "left"
end

function SWEP:PrimaryShootPost()
	if not CLIENT or self.reload or not self:ShouldUseFakeModel() then return end

	local wm = self:GetWM()
	if not IsValid(wm) then return end

	local last = self:Clip1() <= 0
	local side = self.shotSide or self.nextSide or "left"
	local sequence = "shoot_" .. side .. (last and "last" or "1")
	local sequenceID = wm:LookupSequence(sequence)
	if sequenceID == nil or sequenceID < 0 then return end

	local duration = wm:SequenceDuration(sequenceID)
	self:PlayAnim(sequence, duration > 0 and duration or 0.4, false, function()
		if not IsValid(self) then return end
		self:PlayAnim("idle", 1, not self.NoIdleLoop)
	end)
end

function SWEP:AllowedInspect()
	if not self:CanUse() or self.isReloading then return end
	if self:Clip1() < self.Primary.ClipSize or self.drawBullet == false then return end
	return true
end
