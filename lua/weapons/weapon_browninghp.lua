-- "addons\\loop\\lua\\weapons\\weapon_browninghp.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "homigrad_base"
SWEP.Spawnable = true
SWEP.ARC9LHIKTimings = {
	["inspect"] = { 2, 2 },
}
SWEP.AdminOnly = false
SWEP.PrintName = "Browning Hi-power"
SWEP.Author = "John Moses Browning"
SWEP.Instructions = "The Browning Hi-Power is a legendary single-action, semi-automatic handgun that stands as one of the most widely used military service pistols in history."
SWEP.Category = "Weapons - Pistols"
SWEP.Slot = 2
SWEP.SlotPos = 10
SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/sandswep/w_sand_browning.mdl"
SWEP.WorldModelFake = "models/weapons/sandswep/v_sand_browning.mdl"
SWEP.FakePos = Vector(-19, 2.5, 5)
SWEP.FakeAng = Angle(-1, 0, 0)
SWEP.AttachmentPos = Vector(0.4, 0, -0.)
SWEP.AttachmentAng = Angle(0, 0, 90)
SWEP.FakeAttachment = "muzzle"
SWEP.FakeEjectBrassATT = "2"
SWEP.MagIndex = nil
SWEP.FakeScale = 1
SWEP.FakeBodyGroups = "000000"
SWEP.FakeBodyGroupsPresets = {
	"000000",
}


SWEP.FakeVPShouldUseHand = false
SWEP.FakeViewBobBone = "ValveBiped.Bip01_R_Hand"
SWEP.FakeViewBobBaseBone = "ValveBiped.Bip01_R_Forearm"
SWEP.ViewPunchDiv = 1

SWEP.AnimList = {
	["idle"] = "base_idle",
	["reload"] = "base_reload",
	["reload_empty"] = "base_reloadempty",
	["inspect"] = "base_fidget",
}

SWEP.AnimsEvents = {
	["inspect"] = {
		[0.01] = function(self) self:EmitSound("arc9_eft_shared/weap_handon.ogg") end,
		[0.4] = function(self) self:PlayInspectSpin() end,
		[0.8] = function(self) self:PlayInspectSpin() end,
	},	
    ["reload"] = {
        [0.15] = function(self) self:EmitSound("weapons/darsu_eft/aps/aps_mag_out.ogg") end,
        [0.2] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_in1.ogg") end,
        [0.4] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out1.ogg") end,
        [0.7] = function(self) self:EmitSound("weapons/darsu_eft/aps/aps_mag_in.ogg") end,
    },
    ["reload_empty"] = {
        [0.025] = function(self) self:EmitSound("weapons/darsu_eft/sr1mp/gyrza_slide_out.ogg") end,
		[0.2] = function(self) self:EmitSound("weapons/darsu_eft/aps/aps_mag_out.ogg") end,
		[0.23] = function(self) self:EmitSound("arc9_eft_shared/generic_mag_pouch_out1.ogg") end,
		[0.56] = function(self) self:EmitSound("weapons/darsu_eft/aps/aps_mag_in.ogg") end,
		[0.7] = function(self) self:EmitSound("weapons/darsu_eft/sr1mp/gyrza_slide_in.ogg") end,
    },
}

function SWEP:AllowedInspect()
	if not self:CanUse() then return end
	if self.isReloading then return end
	if self:Clip1() < self.Primary.ClipSize then return end
	if self.drawBullet == false then return end
	return true
end

SWEP.FakeMagDropBone = 50
SWEP.MagModel = "models/weapons/mods/mag_sr1mp.mdl"

SWEP.WepSelectIcon2 = Material("vgui/browning.png")
SWEP.IconOverride = "vgui/browning.png"
SWEP.WepSelectIcon2box = true

SWEP.CustomShell = "9x21"
SWEP.EjectPos = Vector(4.5, 3, -21)
SWEP.EjectAng = Angle(0,0,0)

SWEP.weight = 1
SWEP.ScrappersSlot = "Secondary"
SWEP.weaponInvCategory = 2
SWEP.ShellEject = "EjectBrass_9mm"
SWEP.Primary.ClipSize = 18
SWEP.Primary.DefaultClip = 18
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "9x21 mm"
SWEP.Primary.Cone = 0
SWEP.Primary.Damage = 31
SWEP.Primary.Sound = {"weapons/darsu_eft/sr1mp/gyrza_indoor_close1.wav", 75, 90, 100}
SWEP.SupressedSound = {"weapons/darsu_eft/sr1mp/gyrza_silenced_indoor_close1.wav", 65, 90, 100}
SWEP.Primary.SoundEmpty = {"arc9_eft_shared/weap_trigger_hammer.wav", 75, 100, 105, CHAN_WEAPON, 2}
SWEP.Primary.Force = 31
SWEP.Primary.Wait = PISTOLS_WAIT
SWEP.ReloadTime = 3.5

SWEP.DeploySnd = {"homigrad/weapons/draw_pistol.mp3", 55, 100, 110}
SWEP.HolsterSnd = {"homigrad/weapons/holster_pistol.mp3", 55, 100, 110}
SWEP.HoldType = "revolver"
SWEP.ZoomPos = Vector(0, 0.066, 3.7092)
SWEP.RHandPos = Vector(-5, -1.5, 2)
SWEP.LHandPos = false
SWEP.SprayRand = {Angle(-0.02, -0.02, 0), Angle(-0.03, 0.02, 0)}
SWEP.Ergonomics = 1.2
SWEP.Penetration = 11.5
SWEP.ShockMultiplier = 1
SWEP.punchmul = 1.5
SWEP.punchspeed = 3

SWEP.LocalMuzzlePos = Vector(-1.3,0.045,3.35)
SWEP.LocalMuzzleAng = Angle(0,0,0)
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

--local to head
SWEP.RHPos = Vector(12, -4.5, 3.5)
SWEP.RHAng = Angle(5, -5, 90)
--local to rh
SWEP.LHPos = Vector(-1.2, -1.4, -2.8)
SWEP.LHAng = Angle(5, 9, -100)
SWEP.ShootAnimMul = 3
SWEP.SightSlideOffset = 1.2

SWEP.podkid = 1

SWEP.availableAttachments = {
	barrel = {
		[1] = {"supressor2", Vector(0, 0.0, 0), {}},
		[2] = {"supressor1", Vector(0, 0.0, 0), {}},
		["mount"] = Vector(-0.5, 0, 0.1),
		["mountAngle"] = Angle(0, 0, 0),
	},
}

function SWEP:DrawPost()
	local wep = self:GetWM()
	if CLIENT and IsValid(wep) then
		self.shooanim = LerpFT(0.4, self.shooanim or 0, (self:Clip1() > 0 or self.reload) and 0 or 1)
		wep:ManipulateBonePosition(54, Vector(0, 1.5 * self.shooanim, 0), false)
	end
end

if CLIENT then
	local vector_origin = Vector(0, 0, 0)
	local vector_full = Vector(1, 1, 1)
	SWEP.FakeReloadEvents = {
		[0.10] = function(self, timeMul)
			self:GetWM():ManipulateBoneScale(27, vector_origin)
			self:GetWM():ManipulateBoneScale(38, vector_full)
			self:GetWM():ManipulateBoneScale(39, vector_origin)
			self:GetWM():ManipulateBoneScale(40, vector_origin)
			self:GetWM():ManipulateBoneScale(41, vector_origin)
		end,
		[0.35] = function(self, timeMul)
			self:GetOwner():PullLHTowards("ValveBiped.Bip01_Spine2", 0.5 * timeMul, nil, nil, function()
				local wm = self:GetWM()
				if IsValid(wm) then
				wm:ManipulateBoneScale(38, vector_full)
				wm:ManipulateBoneScale(39, vector_full)
				end
			end)
		end,
		[0.40] = function(self, timeMul)
			hg.CreateMag( self, Vector(50,10,10), nil, true )
		end,
		[0.70] = function(self, timeMul)
			self:GetWM():ManipulateBoneScale(38, vector_origin)
			self:GetWM():ManipulateBoneScale(39, vector_origin)
			self:GetWM():ManipulateBoneScale(40, vector_origin)
			self:GetOwner():PullLHTowards("ValveBiped.Bip01_Spine2", 1 * timeMul, nil, nil, function()
				local wm = self:GetWM()
				if IsValid(wm) then
				wm:ManipulateBoneScale(38, vector_origin)
				wm:ManipulateBoneScale(39, vector_origin)
				wm:ManipulateBoneScale(40, vector_origin)
				end
			end)
		end,
	}
end


function SWEP:PrimaryShootPost()
	if not CLIENT then return end
	if self.reload then return end
	if not self:ShouldUseFakeModel() then return end

	local worldModel = self:GetWM()
	if not IsValid(worldModel) then return end

	local sequenceID = worldModel:LookupSequence("fire")
	if sequenceID == nil or sequenceID < 0 then return end

	self.AnimList.fire = "fire"
	self:PlayAnim("fire", worldModel:SequenceDuration(sequenceID) > 0 and worldModel:SequenceDuration(sequenceID) or 0.4, false, function()
		if not IsValid(self) then return end
		local wm = self:GetWM()
		if self:Clip1() <= 0 and IsValid(wm) then
			local emptySeq = wm:LookupSequence("idle_empty")
			if emptySeq ~= nil and emptySeq >= 0 then
				self:PlayAnim("idle_empty", 1, not self.NoIdleLoop)
				return
			end
		end
		self:PlayAnim("idle", 1, not self.NoIdleLoop)
	end)
end
