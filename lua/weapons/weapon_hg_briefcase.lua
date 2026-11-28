-- "addons\\loop\\lua\\weapons\\weapon_hg_briefcase.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_base"
SWEP.PrintName = "Briefcase"
SWEP.Instructions = "who is this agent 47??"
SWEP.Category = "Weapons - Melee"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Slot = 1
SWEP.SlotPos = 5
SWEP.Weight = 0
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.HoldType = "normal"
SWEP.WorldModel = "models/props_c17/SuitCase_Passenger_Physics.mdl"
SWEP.UseHands = false
SWEP.supportTPIK = true
SWEP.WorkWithFake = true

SWEP.WindupTime = 0.45
SWEP.ChargeTime = 1
SWEP.MaxHold = 2.5
SWEP.SwingTime = 0.4
SWEP.ReleaseFrac = 0.45
SWEP.ThrowSpeedMin = 600
SWEP.ThrowSpeedMax = 900
SWEP.ThrowDamage = 22
SWEP.ThrowStamina = 15

SWEP.PoseRest = Vector(3, -8.96, -21)
SWEP.PoseRestL = Vector(3.29, 9, -21)
SWEP.AngRest = Angle(-8.81, -0.2, 90)

SWEP.ShoulderR = Vector(0.4, -7.83, -4.55)
SWEP.ShoulderL = Vector(0, 0.35, 1.04)
SWEP.HandRollR = 180
SWEP.HandRollL = -18.41

SWEP.PoseHolster = Vector(-6, -10, -16)
SWEP.PoseFront =Vector(20, -6, -2)
SWEP.PoseOverhead = Vector(1.58, -0.48, 14.66)
SWEP.PoseRelease = Vector(20, -2.17, 6)
SWEP.GripL = Vector(-1.4, 1.77, 4.63)
SWEP.FollowR = Vector(12.08, -1.32, -4.92)
SWEP.FollowL = Vector(10.98, 2.78, -5.05)

SWEP.CaseScale = 0.68
SWEP.CaseHang = Vector(1.85, 1.34, -3.85)
SWEP.CaseHangAng = Angle(0.74, 0, 0)

if CLIENT then
	SWEP.WepSelectIcon = Material("vgui/caseofbriefboii.png")
	SWEP.IconOverride = "vgui/caseofbriefboii.png"
	SWEP.BounceWeaponIcon = false
end


function SWEP:SetupDataTables()
	self:NetworkVar("Float", 0, "WindupStart")
	self:NetworkVar("Float", 1, "SwingStart")
	self:NetworkVar("Float", 2, "Charge")
end

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:ResetThrow()
	self:SetWindupStart(0)
	self:SetSwingStart(0)
	self:SetCharge(0)
	self.thrown = nil
end

function SWEP:Deploy()
	self:SetHoldType(self.HoldType)
	self:ResetThrow()
	if SERVER then
		self:GetOwner():EmitSound("Metal_Box.ImpactSoft", 55)
	end
	return true
end

function SWEP:Holster()
	if self:GetSwingStart() > 0 then return false end
	self:ResetThrow()
	return true
end

function SWEP:CanThrow()
	local owner = self:GetOwner()
	if not IsValid(owner) or IsValid(owner.FakeRagdoll) or owner:InVehicle() then return false end
	if owner:GetNetVar("handcuffed", false) then return false end
	if owner.organism and owner.organism.rarmamputated then return false end
	return true
end

function SWEP:PrimaryAttack()
	if self:GetWindupStart() > 0 or self:GetSwingStart() > 0 then return end
	if not self:CanThrow() then return end

	local owner = self:GetOwner()
	local stamina = owner.organism and owner.organism.stamina
	if stamina and (stamina.arms or 300) < self.ThrowStamina then return end

	self:SetWindupStart(CurTime())
	self:SetNextPrimaryFire(CurTime() + 0.2)
end

function SWEP:SecondaryAttack()
end

function SWEP:Think()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	local windup = self:GetWindupStart()
	local swing = self:GetSwingStart()

	if windup > 0 and swing <= 0 then
		if not self:CanThrow() or owner:KeyDown(IN_ATTACK2) then
			self:ResetThrow()
			return
		end

		local held = CurTime() - windup
		if held >= self.WindupTime and (not owner:KeyDown(IN_ATTACK) or held >= self.MaxHold) then
			self:SetCharge(math.Clamp((held - self.WindupTime) / self.ChargeTime, 0, 1))
			self:SetSwingStart(CurTime())
			if SERVER then
				owner:EmitSound("weapons/slam/throw.wav", 60, math.random(80, 90))
			end
		end
		return
	end

	if SERVER and swing > 0 and not self.thrown and CurTime() - swing >= self.SwingTime * self.ReleaseFrac then
		self.thrown = true
		self:ThrowCase(owner)
	end
end

local function HandMatrix(localPos, shoulder, pitchAdd, roll, origin, frame)
	local arm = localPos - shoulder
	local ang = Angle(math.deg(math.atan2(-arm.z, arm.x)) + pitchAdd, 0, roll)
	local pos, wang = LocalToWorld(localPos, ang, origin, frame)
	local mat = Matrix()
	mat:SetTranslation(pos)
	mat:SetAngles(wang)
	return mat
end

function SWEP:GetCaseRelative()
	local hand = HandMatrix(self.PoseRest, self.ShoulderR, self.AngRest.p, self.HandRollR, vector_origin, angle_zero)
	local case = Matrix()
	case:SetTranslation(self.PoseRest + self.CaseHang)
	case:SetAngles(self.CaseHangAng)
	local rel = hand:GetInverse() * case
	return rel:GetTranslation(), rel:GetAngles()
end

function SWEP:GetThrowFrame(owner)
	local eye = owner:EyeAngles()
	local frame = Angle(math.Clamp(eye.p, -45, 45) * 0.5, eye.y, 0)
	local spine = owner:LookupBone("ValveBiped.Bip01_Spine4")
	local spinemat = spine and owner:GetBoneMatrix(spine)
	local origin = spinemat and spinemat:GetTranslation() or owner:EyePos() - vector_up * 12
	return origin, frame
end

function SWEP:GetReleaseCaseTransform(owner)
	local origin, frame = self:GetThrowFrame(owner)
	local hand = HandMatrix(self.PoseRelease, self.ShoulderR, self.AngRest.p, self.HandRollR, origin, frame)
	local relPos, relAng = self:GetCaseRelative()
	return LocalToWorld(relPos, relAng, hand:GetTranslation(), hand:GetAngles())
end

function SWEP:ThrowCase(owner)
	local stamina = owner.organism and owner.organism.stamina
	if stamina and hg.organism.UseArmStamina then
		hg.organism.UseArmStamina(owner.organism, self.ThrowStamina)
	end

	local ang = owner:EyeAngles()
	local charge = self:GetCharge()
	local speed = Lerp(charge, self.ThrowSpeedMin, self.ThrowSpeedMax)

	local casePos, caseAng = self:GetReleaseCaseTransform(owner)

	local ent = ents.Create("ent_throwable")
	ent.WorldModel = self.WorldModel
	ent.modelscale = self.CaseScale
	ent:SetPos(casePos)
	ent:SetAngles(caseAng)
	ent:SetOwner(owner)
	ent:Spawn()

	ent.localshit = Vector(0, 0, 0)
	ent.wep = self:GetClass()
	ent.owner = owner
	ent.damage = self.ThrowDamage * (1 + charge * 0.5)
	ent.MaxSpeed = speed
	ent.DamageType = DMG_CLUB
	ent.AttackHit = "Metal_Box.ImpactHard"
	ent.AttackHitFlesh = "Flesh.ImpactHard"
	ent.noStuck = true

	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetVelocity(owner:GetAimVector() * speed + owner:GetVelocity())
		local spinAxis = WorldToLocal(-ang:Right(), angle_zero, vector_origin, caseAng)
		phys:AddAngleVelocity(spinAxis * (300 + 300 * charge) + VectorRand() * 40)
	end

	owner:ViewPunch(Angle(4 + 4 * charge, 0, 0))

	timer.Simple(self.SwingTime * (1 - self.ReleaseFrac), function()
		if not IsValid(self) then return end
		self:ResetThrow()
		self.thrown = true
		if IsValid(owner) and owner:GetActiveWeapon() == self then
			owner:SelectWeapon("weapon_hands_sh")
		end
		self:Remove()
	end)
end


local function RaiseArc(self, t)
	local a = (1 - t) * (1 - t)
	local b = 2 * (1 - t) * t
	local c = t * t
	return self.PoseRest * a + self.PoseFront * b + self.PoseOverhead * c
end

function SWEP:GetHandPose()
	local now = CurTime()
	local swing = self:GetSwingStart()
	if swing > 0 then
		local t = math.Clamp((now - swing) / self.SwingTime, 0, 1)
		if t < self.ReleaseFrac then
			return LerpVector(math.ease.InCubic(t / self.ReleaseFrac), self.PoseOverhead, self.PoseRelease), 1, false, 0
		end
		return self.PoseRelease, 1, true, math.ease.InOutSine((t - self.ReleaseFrac) / (1 - self.ReleaseFrac))
	end

	local windup = self:GetWindupStart()
	if windup > 0 then
		local t = math.ease.InOutSine(math.Clamp((now - windup) / self.WindupTime, 0, 1))
		local pos = RaiseArc(self, t)
		local held = now - windup - self.WindupTime
		if held > 0 then
			local shake = math.Clamp(held / self.ChargeTime, 0, 1) * 0.8
			pos = pos + Vector(math.sin(now * 23) * shake * 0.5, math.sin(now * 37) * shake, math.sin(now * 29) * shake * 0.5)
		end
		return pos, t, false, 0
	end

	return self.PoseRest, 0, false, 0
end

if CLIENT then

	function SWEP:PreDrawViewModel()
		return true
	end

	local fingerSegments = {"", "1", "2"}
	local fistFingers = {1, 3, 4}

	local function MakeFist(ent, side)
		local prefix = "ValveBiped.Bip01_" .. side .. "_Finger"
		local hand = ent:LookupBone("ValveBiped.Bip01_" .. side .. "_Hand")
		local handmat = hand and ent:GetBoneMatrix(hand)
		if not handmat then return end
		local inv = handmat:GetInverse()
		if not inv then return end

		local middle = ent:LookupBone(prefix .. "2")
		local middlemat = middle and ent:GetBoneMatrix(middle)
		if not middlemat then return end
		local middlebase = (inv * middlemat):GetTranslation()

		local source = {}
		for i, seg in ipairs(fingerSegments) do
			local bone = ent:LookupBone(prefix .. "2" .. seg)
			if not bone or not ent:GetBoneMatrix(bone) then return end
			source[i] = bone
		end

		for _, finger in ipairs(fistFingers) do
			local base = ent:LookupBone(prefix .. finger)
			local basemat = base and ent:GetBoneMatrix(base)
			if not basemat then continue end
			local offset = (inv * basemat):GetTranslation() - middlebase

			for i, seg in ipairs(fingerSegments) do
				local to = ent:LookupBone(prefix .. finger .. seg)
				if not to then continue end
				local rel = inv * ent:GetBoneMatrix(source[i])
				rel:SetTranslation(rel:GetTranslation() + offset)
				ent:SetBoneMatrix(to, handmat * rel)
			end
		end
	end

	function SWEP:SetHandPos()
		self.rhandik = false
		self.lhandik = false

		local ply = self:GetOwner()
		if not IsValid(ply) or IsValid(ply.FakeRagdoll) then return end
		if not ply.shouldTransmit or ply.NotSeen then return end

		local spine = ply:LookupBone("ValveBiped.Bip01_Spine4")
		local rh = ply:LookupBone("ValveBiped.Bip01_R_Hand")
		local lh = ply:LookupBone("ValveBiped.Bip01_L_Hand")
		local spinemat = spine and ply:GetBoneMatrix(spine)
		if not spinemat or not rh or not lh then return end

		local rLocal, k, released, follow = self:GetHandPose()
		local holsterFrac = hg.GetHolsterFrac and hg.GetHolsterFrac(ply, self)
		if holsterFrac and k == 0 then
			rLocal = LerpVector(hg.HolsterCurve(holsterFrac), rLocal, self.PoseHolster)
		end
		local eye = ply:EyeAngles()
		local frame = Angle(0, eye.y, 0)
		if k > 0 then
			frame.p = math.Clamp(eye.p, -45, 45) * 0.5
		end
		local origin = spinemat:GetTranslation()

		local relPos, relAng = self:GetCaseRelative()
		local lLocal
		if k > 0 then
			local handLocal = HandMatrix(rLocal, self.ShoulderR, self.AngRest.p, self.HandRollR, vector_origin, angle_zero)
			local casePos, caseAng = LocalToWorld(relPos, relAng, handLocal:GetTranslation(), handLocal:GetAngles())
			local gripL = LocalToWorld(self.GripL, angle_zero, casePos, caseAng)
			if released then
				rLocal = LerpVector(follow, rLocal, self.FollowR)
				lLocal = LerpVector(follow, gripL, self.FollowL)
			else
				lLocal = LerpVector(k, self.PoseRestL, gripL)
			end
		end

		local rmat = HandMatrix(rLocal, self.ShoulderR, self.AngRest.p, self.HandRollR, origin, frame)
		ply.rhold = rmat
		hg.bone_apply_matrix(ply, rh, rmat)
		if hg.set_holdrh then hg.set_holdrh(ply, "pistol_hold") end
		MakeFist(ply, "R")
		self.rhandik = true

		if lLocal and hg.CanUseLeftHand(ply) then
			local lmat = HandMatrix(lLocal, self.ShoulderL, self.AngRest.p, self.HandRollL, origin, frame)
			ply.lhold = lmat
			hg.bone_apply_matrix(ply, lh, lmat)
			if hg.set_hold then hg.set_hold(ply, "pistol_hold") end
			MakeFist(ply, "L")
			self.lhandik = true
		else
			ply.lhold = ply:GetBoneMatrix(lh)
		end

		self.caseHidden = released
	end

	function SWEP:GetCaseModel()
		if not IsValid(self.caseModel) then
			self.caseModel = ClientsideModel(self.WorldModel)
			self.caseModel:SetNoDraw(true)
			self.caseModel:SetModelScale(self.CaseScale)
			local model = self.caseModel
			self:CallOnRemove("remove_casemodel", function()
				if IsValid(model) then model:Remove() end
			end)
		end
		return self.caseModel
	end

	function SWEP:DrawWorldModel2()
		local owner = self:GetOwner()
		if not IsValid(owner) or self.caseHidden then return end
		if not owner.shouldTransmit or owner.NotSeen then return end

		local char = hg.GetCurrentCharacter(owner)
		local rh = IsValid(char) and char:LookupBone("ValveBiped.Bip01_R_Hand")
		local mat = rh and char:GetBoneMatrix(rh)
		if not mat then return end

		local relPos, relAng = self:GetCaseRelative()
		local pos, ang = LocalToWorld(relPos, relAng, mat:GetTranslation(), mat:GetAngles())

		local model = self:GetCaseModel()
		model:SetRenderOrigin(pos)
		model:SetRenderAngles(ang)
		model:SetupBones()
		model:DrawModel()
	end

	function SWEP:DrawWorldModel()
		if IsValid(self:GetOwner()) then return end
		self:DrawModel()
	end

	function SWEP:OnRemove()
		if IsValid(self.caseModel) then self.caseModel:Remove() end
	end
end
