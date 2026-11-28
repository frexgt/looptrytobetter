-- "addons\\loop\\lua\\weapons\\weapon_hands_sh.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_base"
local function RagdollOwner(ent)
	return hg.RagdollOwner(ent)
end

SWEP.Category = "ZCity Other"
SWEP.Instructions = "LMB - raise fists\nRELOAD - lower fists\n\nIn the raised state:\nLMB - strike\nRMB - block\nE + LMB - push\nE + RMB on a player - grab (aim high - shoulders, low - waist), keep RMB to hold, LMB - throw where you look\n\nSHIFT + E + LMB - push without raising fists\n\nIn the lowered state: RMB - raise the object, RMB+R - check the pulse (when used on someone's head or hand), RMB on a lying body's head or neck + LMB - choke\n\nWhen holding the object: RELOAD - fix the object in air, E - spin the object in the air."
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.HoldType = "normal"
SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/c_arms.mdl"
SWEP.UseHands = true
SWEP.AttackSlowDown = .5
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.ReachDistance = 40
SWEP.HomicideSWEP = true
SWEP.NoDrop = true
SWEP.ShockMultiplier = 1
SWEP.PainMultiplier = 1
SWEP.BreakBoneMul = 0.33
SWEP.Penetration = 1
SWEP.DamageMul = 1.35
SWEP.ArmStaminaMax = 300
SWEP.animtime = 0

SWEP.lefthandmodel = "models/weapons/gleb/w_firematch.mdl"
SWEP.offsetVec2 = Vector(4,-1.2,1)
SWEP.offsetAng2 = Angle(10,0,90)
SWEP.ModelScale2 = 1.5

SWEP.blockinganim = 0
SWEP.BlockModelPos = Vector(0, 1, 0)
SWEP.BlockModelAng = Angle(0, 0, 0)
SWEP.BlockElbowPosR = Vector(0, 4, 0)
SWEP.BlockElbowPosL = Vector(0, 5, 0)
SWEP.BlockElbowAngR = Angle(0, 0, 0)
SWEP.BlockElbowAngL = Angle(0, 0, 0)
SWEP.BlockHighPitch = -20
SWEP.BlockLowPitch = 20
function SWEP:GetBlockMode(ent)
	local pitch = math.NormalizeAngle(ent:EyeAngles().p)
	if pitch <= self.BlockHighPitch then return "high" end
	if pitch >= self.BlockLowPitch then return "low" end
	return "horizontal"
end

function SWEP:GetBlockPose(ent)
	return self.BlockModes[self:GetBlockMode(ent)]
end

if CLIENT then
	function SWEP:PreDrawViewModel()
		return true
	end

	function SWEP:ViewModelDrawn()
		return false
	end
end

local clawClasses = {
	["furry"] = 0.5,
	["headcrabzombie"] = 1.5
}

local function qerp(delta, a, b)
	local qdelta = -(delta ^ 2) + (delta * 2)
	qdelta = math.Clamp(qdelta, 0, 1)

	return Lerp(qdelta, a, b)
end

local function makeSideKeys(sign)
	return {
		{0, Vector(0, 0, 0), Angle(0, 0, 0)},
		{0.3, Vector(-3, -7 * sign, -1), Angle(2, 18 * sign, -12 * sign)},
		{0.52, Vector(6, 8 * sign, 0.5), Angle(-1, -24 * sign, 14 * sign), 0.55},
		{0.64, Vector(7, 10 * sign, 0.5), Angle(-1, -28 * sign, 16 * sign)},
		{0.88, Vector(2, 3 * sign, 0), Angle(0, -8 * sign, 4 * sign)},
		{1, Vector(0, 0, 0), Angle(0, 0, 0)}
	}
end

local punchProfiles = {
	side_r = {dur = 0.6, keys = makeSideKeys(1)},
	side_l = {dur = 0.6, keys = makeSideKeys(-1)}
}

local function samplePunch(keys, t)
	if t <= 0 or t >= 1 then return vector_origin, angle_zero end

	for i = 2, #keys do
		local b = keys[i]
		if t <= b[1] then
			local a = keys[i - 1]
			local f = (t - a[1]) / (b[1] - a[1])
			if b[4] then
				f = f ^ b[4]
			else
				f = f * f * (3 - 2 * f)
			end

			return LerpVector(f, a[2], b[2]), LerpAngle(f, a[3], b[3])
		end
	end

	return vector_origin, angle_zero
end

function SWEP:GetPunchState()
	local keys = self.punchKeys
	if not keys then return end

	local t = (CurTime() - self.punchStart) / self.punchDur
	if t >= 1 then
		self.punchKeys = nil
		self.punchSide = nil
		return
	end

	return keys, t
end

function SWEP:Initialize()
	self:SetNextIdle(CurTime() + 5)
	self:SetNextDown(CurTime() + 5)
	self:SetHoldType(self.HoldType)
	self:SetFists(false)
	self:SetBlocking(false)
	if CLIENT then
		self.worldModel = ClientsideModel(self.WorldModel)
		self.worldModel:SetNoDraw(true)
	end
end

function SWEP:OnRemove()
	--[[if IsValid(self.worldModel) then
		self.worldModel:Remove()
	end--]]
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) then
		owner:SetNetVar("choking", nil)
	end
	if SERVER and self.grabTarget then
		self:StopGrab()
	end
	if SERVER and self.gunWrestle then
		self:StopGunWrestle()
	end
end

if CLIENT then
	local blocking_ang = Angle(-18,0,0)

	--[[if IsValid(modelHands) then
		modelHands:Remove()
	end--]]

	function SWEP:GetWM()
		return self.worldModel
	end

	-- Settings...

	function SWEP:DrawWorldModel()
		local owner = self:GetOwner()

		if not IsValid(self.worldModel) then
			self.worldModel = ClientsideModel(self.WorldModel)
		end

		if clawClasses[owner.PlayerClassName] and self.worldModel != "models/weapons/salat/anims/furry_fists.mdl" then
			self.worldModel:SetModel("models/weapons/salat/anims/furry_fists.mdl")
		end

		if not self:GetFists() then return end

		local WorldModel = self.worldModel

		local cycle = 1 - math.Clamp((self.animtime - CurTime()) * (self.animRate or 1),0,1)
		if self:GetChargeStart() > 0 then
			cycle = math.min(cycle, self.ChargeFreeze)
		end
		WorldModel:SetCycle(cycle)

		self.blockinganim = qerp(0.05 * FrameTime() / engine.TickInterval(),self.blockinganim,self:GetBlocking() and not self.GuardBlockTPIK and 1 or 0)

		if (IsValid(owner)) then
			local ang = owner:EyeAngles()
			local posa, aimvec = hg.eye(owner)--hg.eyeTrace(owner)

			local pos = posa + ang:Forward() * (-14) + ang:Up() * -5 * self.blockinganim

			local ang = owner:EyeAngles()

			local _,ang = LocalToWorld(vector_origin,blocking_ang * self.blockinganim,vector_origin,ang)
			local pos, ang = self:ModelAnim(WorldModel, pos, ang)
			local blockPos = self.BlockModelPos * self.blockinganim
			local blockAng = self.BlockModelAng * self.blockinganim
			pos, ang = LocalToWorld(blockPos, blockAng, pos, ang)

			if clawClasses[owner.PlayerClassName] then
				pos = pos + ang:Forward() * 10
			end

			WorldModel:SetRenderOrigin(pos)
			WorldModel:SetRenderAngles(ang)
		else
			WorldModel:SetPos(self:GetPos())
			WorldModel:SetAngles(self:GetAngles())
		end

		WorldModel:SetupBones()
		--WorldModel:DrawModel()
	end
end

local host_timescale = game.GetTimeScale

local addAng = Angle()
local addPos = Vector()
//local velpunch = Vector()

local vechuy = Vector(-12, 0, 0)
local zombHandOffset = Vector(5, -2, -7)

function SWEP:ModelAnim(model, pos, ang)
	local owner = self:GetOwner()

	if !IsValid(owner) or !owner:IsPlayer() then return end

	local ent = hg.GetCurrentCharacter(owner)
	local pos, aimvec = hg.eye(owner, 60, ent)--hg.eyeTrace(owner, 60, ent)
	local eyeAng = owner:EyeAngles()

	local vel = ent:GetVelocity()
	local vellen = vel:Length()

	local vellenlerp = self.velocityAdd and self.velocityAdd:Length() or vellen
	local blocking = self:GetBlocking()
	if blocking then
		vellenlerp = 0
		self.velocityAdd = vector_origin
		self.velocityAddVel = vector_origin
	end

	if !pos then return end

	self.walkLerped = LerpFT(0.1, self.walkLerped or 0, (owner:InVehicle()) and 0 or vellenlerp * 200)
	self.walkTime = self.walkTime or 0

	local walk = blocking and 0 or math.Clamp(self.walkLerped / 200, 0, 1)

	self.walkTime = self.walkTime + walk * FrameTime() * 1 * game.GetTimeScale() * (owner:OnGround() and 1 or 0)

	self.velocityAdd = self.velocityAdd or Vector()
	self.velocityAddVel = self.velocityAddVel or Vector()

	self.velocityAddVel = LerpFT(0.9, self.velocityAddVel * 0.99, -vel * 0.01)
	self.velocityAddVel[3] = self.velocityAddVel[3]

	self.velocityAdd = LerpFT(0.03, self.velocityAdd, self.velocityAddVel)

	local huy = self.walkTime

	local x, y = math.cos(huy) * math.sin(huy) * walk + math.cos(CurTime() * 5) * walk * math.sin(CurTime() * 2) * 0.5, math.sin(huy) * walk * 1 + math.sin(CurTime() * 5) * walk * math.cos(CurTime() * 4) * 0.5

	x = x * 0.5
	y = y * 0.5

	if self:IsLocal() then
		addPos:Zero()
		addAng:Zero()

		addPos.z = x * 2 * vellenlerp * 0.3 - vellenlerp * 1
		addPos.y = y * 2 * vellenlerp * 0.3

		addAng.z = -x * 2// * vellenlerp * 0.3
		addAng.y = -y * 2// * vellenlerp * 0.3

		addPos.y = addPos.y - angle_difference.y * 2
		addAng.y = addAng.y + angle_difference.y * 4

		addPos.z = addPos.z + angle_difference.p * 2
		addAng.p = addAng.p + angle_difference.p * 4

		addAng.p = addAng.p + math.cos(CurTime() * 2) * 1

		//addPos.z = addPos.z + eyeAng[1] * 0.05
		addPos.x = addPos.x + eyeAng[1] * 0.05

		local veldot = self.velocityAdd:Dot(aimvec:Angle():Right())

		addAng.r = addAng.r - veldot * 5 + math.cos(CurTime() * 5) * walk * 2

		//addAng.p = addAng.p + math.cos(CurTime() * 2) * 1

		self.lastAddPos = addPos
	end


	//local inattack1 = self:GetAttackType() == 1 and math.max(self:GetLastAttack() - CurTime(),0) / self.AttackTime > 0 or false
	//local inattack2 = self:GetAttackType() == 2 and math.max(self:GetLastAttack() - CurTime(),0) / self.AttackTime > 0 or false

	//self.attackanim = LerpFT(0.1, self.attackanim, (inattack1 and 0.8 or 0) - (inattack2 and 0.3 or 0))
	//self.sprintanim = LerpFT(0.05, self.sprintanim, self:IsSprinting() and 1 or 0)

	local hpos = (self.HoldPos or vector_origin) + vechuy
	local hang = (self.HoldAng or angle_zero)

	local pos, ang = LocalToWorld(hpos + addPos, hang + addAng, pos + self.velocityAdd, eyeAng)
	if owner.PlayerClassName == "headcrabzombie" then
		self.HoldPos = zombHandOffset
		ang.x = math.Clamp(ang.x, -60, 60)
	end

	if not blocking then
		local keys, t = self:GetPunchState()
		if keys then
			local po, ao = samplePunch(keys, t)
			pos = pos + eyeAng:Forward() * po.x + eyeAng:Right() * po.y + eyeAng:Up() * po.z
			local _, rotated = LocalToWorld(vector_origin, ao, vector_origin, ang)
			ang = rotated
		end
	end

	local charge = self:GetChargeLevel()
	if charge > 0 then
		local t = CurTime()
		local shake = charge * self.ChargeShake
		pos = pos + eyeAng:Right() * math.sin(t * 37) * shake + eyeAng:Up() * math.sin(t * 29 + 1.3) * shake * 0.5 - eyeAng:Forward() * charge * self.ChargePullback
		ang:RotateAroundAxis(ang:Forward(), math.sin(t * 41) * shake * 3)
	end

	if hg.GetHolsterOffset then pos, ang = hg.GetHolsterOffset(owner, self, pos, ang) end

	return pos, ang
end

SWEP.supportTPIK = true
SWEP.ismelee = true
SWEP.WorkWithFake = true
SWEP.FakeNoGrip = true
function SWEP:Camera(eyePos, eyeAng, view, vellen)
	//self:SetHandPos()
	self:DrawWorldModel()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	self.walkinglerp = Lerp(hg.lerpFrameTime2(0.1),self.walkinglerp or 0, owner.InVehicle and owner:InVehicle() and 0 or hg.GetCurrentCharacter(owner):GetVelocity():LengthSqr())
	self.huytime = self.huytime or 0
	local walk = math.Clamp(self.walkinglerp / 10000,0,1)

	self.huytime = self.huytime + walk * FrameTime() * 4 * host_timescale()
	if owner:IsSprinting() then
		walk = walk * 2
	end

	local huy = self.huytime

	local x,y = math.cos(huy) * math.sin(huy) * walk * 1,math.sin(huy) * walk * 1
	eyePos = eyePos - eyeAng:Up() * walk
	eyePos = eyePos - eyeAng:Up() * x * 0.5
	eyePos = eyePos - eyeAng:Right() * y * 0.5

	view.origin = (eyePos - (angle_difference_localvec * 150) - (position_difference * 0.5))

	local keys, t = self:GetPunchState()
	if keys then
		local po = samplePunch(keys, t)
		view.origin = view.origin + eyeAng:Forward() * po.x * 0.1 + eyeAng:Right() * po.y * 0.12 + eyeAng:Up() * po.z * 0.15
	end

	local charge = self:GetChargeLevel()
	if charge > 0 then
		view.origin = view.origin + eyeAng:Right() * math.sin(CurTime() * 37) * charge * 0.12
	end

	return view
end

SWEP.rhandik = false
SWEP.lhandik = false

if CLIENT then
	if IsValid(handcuffmodel) then
		handcuffmodel:Remove()
	end

	local lpos,lang = Vector(-3.5,0,0),Angle(0,0,-90)

	--hook.Add("PostDrawPlayerRagdoll","Drawhandcuffs", function(ply,ent)
	function hg.CuffedAnim(ent, ply)
		if ply:IsRagdoll() or ent:IsRagdoll() then return end
		if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() or not ply:GetNetVar("handcuffed",false) then return end

		local rh,lh = ply:LookupBone("ValveBiped.Bip01_R_Hand"),ply:LookupBone("ValveBiped.Bip01_L_Hand")
		local rhmat,lhmat = ply:GetBoneMatrix(rh),ply:GetBoneMatrix(lh)

		if not rhmat then return end

		handcuffmodel = IsValid(handcuffmodel) and handcuffmodel or ClientsideModel( "models/weapons/spy/w_handcuffs.mdl" )
		handcuffmodel:SetNoDraw( true )

		local model = handcuffmodel

		model:SetModelScale(1, 0)

		local angle = (rhmat:GetTranslation() - lhmat:GetTranslation()):Angle()
		angle[3] = -rhmat:GetAngles()[1]
		local pos,ang = LocalToWorld(lpos,lang,rhmat:GetTranslation(),angle)

		model:SetPos(pos)
		model:SetAngles(ang)

		model:SetRenderOrigin(pos)
		model:SetRenderAngles(ang)
		model:SetupBones()
		model:DrawModel()
		--model:SetRenderOrigin()
		--model:SetRenderAngles()
		return
	end
	--end)
end

local ang1 = Angle(90,-15,180)
local ang2 = Angle(90,15,0)

local ang4 = Angle(0,0,180)
local ang5 = Angle(0,0,0)

local ang3 = Angle(0,0,180)
local clamp = math.Clamp

function hg.handcuffedhands(ply)
	local posi, ang = ply:GetBonePosition(0)
	local dtime = SysTime() - (ply.dtimehandcuffs or SysTime())
	ply.crouchinglerp = Lerp(hg.lerpFrameTime2(0.1,dtime),ply.crouchinglerp or 0, (ply:IsFlagSet(FL_ANIMDUCKING)) and 1 or 0)
	ply.dtimehandcuffs = SysTime()
	ang1[1] = 90 - 50 * ply.crouchinglerp
	ang2[1] = 90 - 50 * ply.crouchinglerp

	local pos = posi + ang:Up() * (6 + 12 * ply.crouchinglerp) + ang:Right() * (2 + -14 * ply.crouchinglerp) + ang:Forward() * 4 * ply.crouchinglerp
	local pointpos = hg.torsoTrace(ply,20)
	--[[if hg.KeyDown(ply,IN_ATTACK2) then
		pos = pointpos.HitPos
		ply.lerphandpos = Lerp(hg.lerpFrameTime2(0.1,dtime), ply.lerphandpos or Vector(0,0,0), pos)
		hg.DragHandsToPos(ply,ply:GetActiveWeapon(),ply.lerphandpos,true,4.5,pointpos.Normal,ang3,angle_zero)
	else
		ply.lerphandpos = Lerp(hg.lerpFrameTime2(0.1,dtime), ply.lerphandpos or Vector(0,0,0), pos)
		hg.DragHandsToPos(ply,ply:GetActiveWeapon(),ply.lerphandpos,true,4.5,ang:Up(),ang1,ang2)
	end--]]
	hg.DragHandsToPos(ply, ply:GetActiveWeapon(), pos, true, 3.5, ang:Up(), ang1, ang2)
end

SWEP.KnuckleModel = "models/mosi/fallout4/props/weapons/melee/knuckles.mdl"
SWEP.offsetVec = Vector(2.2, -0.5, 0)
SWEP.offsetAng = Angle(0, 90, 90)
SWEP.idleVec = Vector(4.5, -2, -0.2)
SWEP.idleAng = Angle(0, 0, -80)

local blockingR = Vector()
local blockingL = Vector()

SWEP.vecBlockingR = Vector(-4, 3, 0.5)
SWEP.AngBlockingR = Angle(-40, 0, 100)

SWEP.vecBlockingL = Vector(-8, -2, 4)
SWEP.AngBlockingL = Angle(-30, 0, -100)

SWEP.BlockModes = {
	high = {
		posR = Vector(8, -2.5, 5),
		posL = Vector(8, 2, 5),
		elbowR = Vector(1, 0.2, -13),
		elbowL = Vector(1, 1, -13),
		wristR = Angle(0, 20, 80),
		wristL = Angle(0, 10, -90)
	},
	horizontal = {
		posR = Vector(8, -2, -1),
		posL = Vector(8, 2.5, 0),
		elbowR = Vector(1, 0.2, -13),
		elbowL = Vector(1, 1.7, -13),
		wristR = Angle(0, 20, 80),
		wristL = Angle(0, 10, -90)
	},
	low = {
		posR = Vector(16, 2.5, -16),
		posL = Vector(16, -1, -14),
		elbowR = Vector(1, 10, -1),
		elbowL = Vector(-1, 10, -1),
		wristR = Angle(0, -35, 0),
		wristL = Angle(0, -35, 0)
	}
}

SWEP.SideAttackAnimL = "fists_right"
SWEP.SideAttackAnimR = "fists_left"

SWEP.PushAngR = Angle(-50, 0, 90)
SWEP.PushAngL = Angle(-50, 0, 90)
SWEP.PushHandSpread = 3
SWEP.PushHandHeight = 0
SWEP.PushHandDrop = 3
SWEP.PushHandStart = 10
SWEP.PushHandReach = 14

local function OpenHand(ent, side, weight)
	local hand = ent:LookupBone("ValveBiped.Bip01_" .. side .. "_Hand")
	local handmat = hand and ent:GetBoneMatrix(hand)
	if not handmat then return end
	local handang = handmat:GetAngles()

	for i = 0, 4 do
		local prefix = "ValveBiped.Bip01_" .. side .. "_Finger" .. i
		local b0, b1, b2 = ent:LookupBone(prefix), ent:LookupBone(prefix .. "1"), ent:LookupBone(prefix .. "2")
		if not b0 or not b1 or not b2 then continue end
		local m0, m1, m2 = ent:GetBoneMatrix(b0), ent:GetBoneMatrix(b1), ent:GetBoneMatrix(b2)
		if not m0 or not m1 or not m2 then continue end

		local p0, p1, p2 = m0:GetTranslation(), m1:GetTranslation(), m2:GetTranslation()
		local len0, len1 = p0:Distance(p1), p1:Distance(p2)

		local ang0 = LerpAngle(weight, m0:GetAngles(), i == 0 and m0:GetAngles() or handang)
		local dir = ang0:Forward()
		local np1 = p0 + dir * len0
		local np2 = np1 + dir * len1

		m0:SetAngles(ang0)
		m1:SetTranslation(LerpVector(weight, p1, np1))
		m1:SetAngles(LerpAngle(weight, m1:GetAngles(), ang0))
		m2:SetTranslation(LerpVector(weight, p2, np2))
		m2:SetAngles(LerpAngle(weight, m2:GetAngles(), ang0))

		ent:SetBoneMatrix(b0, m0)
		ent:SetBoneMatrix(b1, m1)
		ent:SetBoneMatrix(b2, m2)
	end
end

local vecIdleR = Vector(0, -1, 2)
local vecIdleL = Vector(0, 1, 0.5)

local ang180, ang1, ang2 = Angle(0,180,0), Angle(-110,-90,0), Angle(-70,-90,0)

local function CopyHandBones(rag, wm, bones, center, offset)
	for _, bone in ipairs(bones) do
		local wmBone = wm:LookupBone(bone)
		local wmMat = wmBone and wm:GetBoneMatrix(wmBone)
		if not wmMat then continue end

		local ragBone = rag:LookupBone(bone)
		local ragMat = ragBone and rag:GetBoneMatrix(ragBone)
		if not ragMat then continue end

		local pos = wmMat:GetTranslation() + offset
		pos.x = math.Clamp(pos.x, center.x - 38, center.x + 38)
		pos.y = math.Clamp(pos.y, center.y - 38, center.y + 38)
		pos.z = math.Clamp(pos.z, center.z - 38, center.z + 38)

		ragMat:SetTranslation(pos)
		ragMat:SetAngles(wmMat:GetAngles())
		rag:SetBoneMatrix(ragBone, ragMat)
	end
end

SWEP.GuardBlockTPIK = true
SWEP.RagBlockPose = {
	posR = Vector(9, -2.5, 1),
	posL = Vector(9, 2.5, 1),
	elbowR = Vector(-2, 3, -14),
	elbowL = Vector(-2, 3, -14),
	wristR = Angle(0, 0, 0),
	wristL = Angle(0, 0, 0)
}
SWEP.GuardBlendSpeed = 0.2
SWEP.GuardPoseSpeed = 0.15

local function BodyAngle(ent, headpos, spinepos)
	local rb, lb = ent:LookupBone("ValveBiped.Bip01_R_UpperArm"), ent:LookupBone("ValveBiped.Bip01_L_UpperArm")
	local rm, lm = rb and ent:GetBoneMatrix(rb), lb and ent:GetBoneMatrix(lb)
	if not rm or not lm then return end
	local up = (headpos - spinepos):GetNormalized()
	local right = (rm:GetTranslation() - lm:GetTranslation()):GetNormalized()
	local fwd = up:Cross(right)
	if fwd:LengthSqr() < 0.0001 then return end
	fwd:Normalize()
	return fwd:AngleEx(up)
end

local function GuardHand(ent, side, origin, bodyAng, localPos, wrist, weight)
	local bone = ent:LookupBone("ValveBiped.Bip01_" .. side .. "_Hand")
	local mat = bone and ent:GetBoneMatrix(bone)
	if not mat then return end
	local pos = LocalToWorld(localPos, angle_zero, origin, bodyAng)
	local _, ang = LocalToWorld(vector_origin, wrist, vector_origin, mat:GetAngles())
	local new = Matrix()
	new:SetTranslation(LerpVector(weight, mat:GetTranslation(), pos))
	new:SetAngles(LerpAngle(weight, mat:GetAngles(), ang))
	hg.bone_apply_matrix(ent, bone, new)
end

local guardKeys = {"posR", "posL", "elbowR", "elbowL"}
local guardAngKeys = {"wristR", "wristL"}

function SWEP:UpdateGuard(ply, ent, active)
	local ragdoll = ent ~= ply
	local target = ragdoll and self.RagBlockPose or self:GetBlockPose(ply)

	self.guardWeight = LerpFT(self.GuardBlendSpeed, self.guardWeight or 0, active and self:GetBlocking() and 1 or 0)
	self.guardEnt = ent

	local pose = self.guardPose
	if not pose or self.guardRagdoll ~= ragdoll then
		pose = {}
		for _, k in ipairs(guardKeys) do pose[k] = Vector(target[k]) end
		for _, k in ipairs(guardAngKeys) do pose[k] = Angle(target[k]) end
		self.guardPose = pose
		self.guardRagdoll = ragdoll
	end
	for _, k in ipairs(guardKeys) do pose[k] = LerpFT(self.GuardPoseSpeed, pose[k], target[k]) end
	for _, k in ipairs(guardAngKeys) do pose[k] = LerpAngleFT(self.GuardPoseSpeed, pose[k], target[k]) end

	local weight = self.guardWeight
	if weight <= 0.01 then return end

	local spine = ent:LookupBone("ValveBiped.Bip01_Spine4")
	local spinemat = spine and ent:GetBoneMatrix(spine)
	local head = ent:LookupBone("ValveBiped.Bip01_Head1")
	local headmat = head and ent:GetBoneMatrix(head)
	if not spinemat or not headmat then return end

	local headpos = headmat:GetTranslation()
	local bodyAng = BodyAngle(ent, headpos, spinemat:GetTranslation()) or ply:EyeAngles()
	self.guardBodyAng = bodyAng

	if self.rhandik then GuardHand(ent, "R", headpos, bodyAng, pose.posR, pose.wristR, weight) end
	if self.lhandik then GuardHand(ent, "L", headpos, bodyAng, pose.posL, pose.wristL, weight) end
end

function SWEP:RagdollHands(ply, rag)
	local wm = self:GetWM()
	if not IsValid(wm) then return end

	local spine = rag:LookupBone("ValveBiped.Bip01_Spine4")
	local spinemat = spine and rag:GetBoneMatrix(spine)
	if not spinemat then return end

	if self.ragWMFrame ~= FrameNumber() then
		self.ragWMFrame = FrameNumber()
		self:DrawWorldModel()
	end

	self.rhandik = hg.CanUseRightHand(ply)
	self.lhandik = hg.CanUseLeftHand(ply)

	local ang = ply:EyeAngles()
	local center = spinemat:GetTranslation()
	if self.rhandik then CopyHandBones(rag, wm, hg.TPIKBonesRH, center, -ang:Right() * 2) end
	if self.lhandik then CopyHandBones(rag, wm, hg.TPIKBonesLH, center, ang:Right() * 2) end

	self:UpdateGuard(ply, rag, true)

	local rh, lh = rag:LookupBone("ValveBiped.Bip01_R_Hand"), rag:LookupBone("ValveBiped.Bip01_L_Hand")
	ply.rhold = rh and rag:GetBoneMatrix(rh)
	ply.lhold = lh and rag:GetBoneMatrix(lh)
end

if CLIENT then
	local function GuardPole(ply, ent, side, pos)
		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or wep:GetClass() ~= "weapon_hands_sh" or not wep:GetFists() then return end
		if wep.guardEnt ~= ent or not wep.guardPose or not wep.guardBodyAng then return end
		local weight = wep.guardWeight or 0
		if weight <= 0.01 then return end

		local hand = ent:LookupBone("ValveBiped.Bip01_" .. side .. "_Hand")
		local mat = hand and ent:GetBoneMatrix(hand)
		if not mat then return end

		local elbow = side == "R" and wep.guardPose.elbowR or wep.guardPose.elbowL
		local out = side == "R" and -elbow.y or elbow.y
		local pole = LocalToWorld(Vector(elbow.x, out, elbow.z), angle_zero, mat:GetTranslation(), wep.guardBodyAng)
		return LerpVector(weight, pos, pole)
	end

	hook.Add("IKPoleRightArm", "hands_ragguard", function(ply, ent, pos)
		return GuardPole(ply, ent, "R", pos)
	end)

	hook.Add("IKPoleLeftArm", "hands_ragguard", function(ply, ent, pos)
		return GuardPole(ply, ent, "L", pos)
	end)
end
function SWEP:SetHandPos(noset)
	local ply = self:GetOwner()
	if CLIENT and self.IsLocal and not self:IsLocal() and IsValid(ply) and ply.PlayerClassName == "headcrabzombie" and not IsValid(ply:GetNetVar("carryent")) then return end

	if not IsValid(ply) or not IsValid(self.worldModel) then return end
	if IsValid(ply) and (not ply.shouldTransmit or ply.NotSeen) then return end

	local rag = ply.FakeRagdoll
	if IsValid(rag) then
		if self:GetFists() and not ply:GetNetVar("handcuffed", false) then
			self.ragFistsShown = true
			self:RagdollHands(ply, rag)
			return
		end
		if self.ragFistsShown then
			self.ragFistsShown = nil
			ply.lerp_rh = 0
			ply.lerp_lh = 0
		end
	end
	-- ply:SetupBones()

	local ent = ply:GetNetVar("carryent")
	local twohands = ply:GetNetVar("carrymass", 0) > 15
	self.rhandik = (self:GetFists()) or (IsValid(ent) and twohands)
	self.lhandik = (self:GetFists() and hg.CanUseLeftHand(ply)) or IsValid(ent)

	local bones2 = hg.TPIKBonesOther

	local ply_spine_index = ply:LookupBone("ValveBiped.Bip01_Spine4")
	if !ply_spine_index then return end
	local ply_spine_matrix = ply:GetBoneMatrix(ply_spine_index)
	if !ply_spine_matrix then return end
	local wmpos = ply_spine_matrix:GetTranslation()

	local wm = self:GetWM()
	if !IsValid(wm) then return end

	local inv = ply:GetNetVar("Inventory",{})
	local havekastet = inv["Weapons"] and inv["Weapons"]["hg_brassknuckles"]

	if havekastet then
		self.model = IsValid(self.model) and self.model or ClientsideModel(self.KnuckleModel)
		self.model:SetNoDraw(true)
	end

	if ply:GetNetVar("handcuffed",false) then
		hg.handcuffedhands(ply)

		return
	end

	local break_data = ply.Ability_NeckBreak

	if(break_data and IsValid(break_data.Victim))then
		local victim = break_data.Victim
		local head, anga = victim:GetBonePosition(victim:LookupBone("ValveBiped.Bip01_Head1"))
		head = head + anga:Right() * -3 + anga:Forward() * 2 - anga:Up() * break_data.Progress / 40
		local ang = victim:EyeAngles()

		ang[2] = ang[2] - break_data.Progress / 5

		hg.DragHandsToPos(ply, ply:GetActiveWeapon(), head, true, 2, ang:Forward(), ang4, ang5)
	end

	local pushT = (CurTime() - self:GetLastPush()) / self.PushAnimTime
	local pushing = pushT >= 0 and pushT < 1
	if pushing then
		local peak = self.PushAnimPeak
		local k
		if pushT < peak then
			k = math.ease.OutCubic(pushT / peak)
		else
			k = 1 - math.ease.InOutSine((pushT - peak) / (1 - peak))
		end
		local eyeAng = ply:EyeAngles()
		local fwd = eyeAng:Forward()
		local target = ply_spine_matrix:GetTranslation() + eyeAng:Up() * (self.PushHandHeight - self.PushHandDrop * k) + fwd * (self.PushHandStart + self.PushHandReach * k)
		hg.DragHandsToPos(ply, self, target, true, self.PushHandSpread, fwd, self.PushAngR, self.PushAngL)

		local open = math.min(pushT / (peak * 0.5), 1) * math.min((1 - pushT) / 0.25, 1)
		OpenHand(ply, "R", open)
		OpenHand(ply, "L", open)
	end

	local grabVictim = ply:GetNetVar("grabVictim")
	local grabbing = IsValid(grabVictim)
	if grabbing then
		local shoulders = ply:GetNetVar("grabType", 2) == 1
		local bone = grabVictim:LookupBone(shoulders and "ValveBiped.Bip01_Spine4" or "ValveBiped.Bip01_Spine1")
		local mat = bone and grabVictim:GetBoneMatrix(bone)
		if mat then
			local dir = grabVictim:GetPos() - ply:GetPos()
			dir.z = 0
			dir:Normalize()
			local pos = mat:GetTranslation() - dir * self.GrabHandBack
			hg.DragHandsToPos(ply, self, pos, true, shoulders and self.GrabShoulderSpread or self.GrabWaistSpread, dir, ang4, ang5)
		end
	end

	local wrestleHolder = ply:GetNW2Bool("GunWrestle", false) and ply:GetNW2Int("GunWrestleRole", 0) == 1 and ply:GetNW2Entity("GunWrestleOther")
	if IsValid(wrestleHolder) then
		local wep = wrestleHolder:GetActiveWeapon()
		local rb = wrestleHolder:LookupBone("ValveBiped.Bip01_R_Hand")
		local rm = rb and wrestleHolder:GetBoneMatrix(rb)
		local att = IsValid(wep) and wep.GetMuzzleAtt and wep:GetMuzzleAtt(nil, true)
		if rm and att and att.Pos then
			local pos = LerpVector(self.GunGrabHandPoint, rm:GetTranslation(), att.Pos)
			local dir = pos - ply:EyePos()
			dir:Normalize()
			hg.DragHandsToPos(ply, self, pos, true, self.GunGrabHandSpread, dir, ang4, ang5)
			grabbing = true
		end
	end

	local ang = ply:EyeAngles()
	local blockPose = self:GetBlocking() and self:GetBlockPose(ply)
	local stamina = ply.organism and ply.organism.stamina
	local armFatigue = stamina and 1 - math.Clamp((stamina.arms or self.ArmStaminaMax) / self.ArmStaminaMax, 0, 1) or 0
	local rhmat, lhmat = ply:GetBoneMatrix(ply:LookupBone("ValveBiped.Bip01_R_Hand")), ply:GetBoneMatrix(ply:LookupBone("ValveBiped.Bip01_L_Hand"))

	ply.rhold = rhmat
	ply.lhold = lhmat

	if self:GetFists() and not pushing and not grabbing then
		local bones = hg.TPIKBonesRH

	local lastaddpos = self:GetBlocking() and vector_origin or self:IsLocal() and self.lastAddPos or vector_origin
		local posadd, _ = LocalToWorld(lastaddpos, angle_zero, vector_origin, ply:EyeAngles())
		//local posadd = self:IsLocal() and self.lastAddPos and -(-self.lastAddPos) or -(-vector_origin)

		local vecR = vector_origin
		if ply.PlayerClassName == "headcrabzombie" then
			vecR = vecIdleR
		end

		self.blockingR = LerpFT(0.1, self.blockingR or vecR, (blockPose and blockPose.vecR or vecR))
		local blocking = -(-self.blockingR)
		blocking:Rotate(ang)

		if self.rhandik then
			for _, bone in ipairs(bones) do
				local wm_boneindex = wm:LookupBone(bone)
				if !wm_boneindex then continue end
				local wm_bonematrix = wm:GetBoneMatrix(wm_boneindex)
				if !wm_bonematrix then continue end

				local ply_boneindex = ply:LookupBone(bone)
				if !ply_boneindex then continue end
				local ply_bonematrix = ply:GetBoneMatrix(ply_boneindex)
				if !ply_bonematrix then continue end

				local bonepos = wm_bonematrix:GetTranslation()
				local boneang = wm_bonematrix:GetAngles()
				if armFatigue > 0.55 and (bone == "ValveBiped.Bip01_R_Hand" or string.find(bone, "ValveBiped.Bip01_R_Finger", 1, true)) then
					local shake = (armFatigue - 0.55) * 2.2
					boneang:RotateAroundAxis(boneang:Right(), math.sin(CurTime() * 17) * shake)
					boneang:RotateAroundAxis(boneang:Up(), math.sin(CurTime() * 12) * shake * 0.65)
				end

				bonepos.x = clamp(bonepos.x, wmpos.x - 38, wmpos.x + 38) -- clamping if something gone wrong so no stretching (or animator is fleshy)
				bonepos.y = clamp(bonepos.y, wmpos.y - 38, wmpos.y + 38)
				bonepos.z = clamp(bonepos.z, wmpos.z - 38, wmpos.z + 38)

				ply_bonematrix:SetTranslation(bonepos + posadd * (self:GetBlocking() and 0 or -0.2) - ang:Right() * 2 + blocking)
				ply_bonematrix:SetAngles(boneang)

				ply:SetBoneMatrix(ply_boneindex, ply_bonematrix)
				--ply:SetBonePosition(ply_boneindex, bonepos, boneang)
			end
		end

		local bones = hg.TPIKBonesLH

		posadd:Rotate(Angle(0,0,0))

		local vecL = vector_origin
		if ply.PlayerClassName == "headcrabzombie" then
			vecL = vecIdleL
		end

		self.blockingL = LerpFT(0.1, self.blockingL or vecL, (blockPose and blockPose.vecL or vecL))
		local blocking = -(-self.blockingL)

		blocking:Rotate(ang)

		if self.lhandik then
			for _, bone in ipairs(bones) do
				local wm_boneindex = wm:LookupBone(bone)
				if !wm_boneindex then continue end
				local wm_bonematrix = wm:GetBoneMatrix(wm_boneindex)
				if !wm_bonematrix then continue end

				local ply_boneindex = ply:LookupBone(bone)
				if !ply_boneindex then continue end
				local ply_bonematrix = ply:GetBoneMatrix(ply_boneindex)
				if !ply_bonematrix then continue end

				local bonepos = wm_bonematrix:GetTranslation()
				local boneang = wm_bonematrix:GetAngles()
				if armFatigue > 0.55 and (bone == "ValveBiped.Bip01_L_Hand" or string.find(bone, "ValveBiped.Bip01_L_Finger", 1, true)) then
					local shake = (armFatigue - 0.55) * 2.2
					boneang:RotateAroundAxis(boneang:Right(), math.sin(CurTime() * 17 + 1.2) * shake)
					boneang:RotateAroundAxis(boneang:Up(), math.sin(CurTime() * 12 + 0.8) * shake * 0.65)
				end

				bonepos.x = clamp(bonepos.x, wmpos.x - 38, wmpos.x + 38) -- clamping if something gone wrong so no stretching (or animator is fleshy)
				bonepos.y = clamp(bonepos.y, wmpos.y - 38, wmpos.y + 38)
				bonepos.z = clamp(bonepos.z, wmpos.z - 38, wmpos.z + 38)

				ply_bonematrix:SetTranslation(bonepos + posadd * (self:GetBlocking() and 0 or -0.7) + ang:Right() * 2 + blocking)
				ply_bonematrix:SetAngles(boneang)

				ply:SetBoneMatrix(ply_boneindex, ply_bonematrix)
				--ply:SetBonePosition(ply_boneindex, bonepos, boneang)
			end
		end
	end

	self:UpdateGuard(ply, ply, self:GetFists() and not pushing and not grabbing)

	if IsValid(ply) and havekastet and not IsValid(ply:GetNetVar("carryent")) then
		local offsetVec = self:GetFists() and self.offsetVec or self.idleVec
		local offsetAng = self:GetFists() and self.offsetAng or self.idleAng
		local boneid = ply:LookupBone("ValveBiped.Bip01_R_Hand")
		if not boneid then return end
		local matrix = ply:GetBoneMatrix(boneid)
		if not matrix then return end
		local newPos, newAng = LocalToWorld(offsetVec, offsetAng, matrix:GetTranslation(), matrix:GetAngles())
		local kastet = self.model
		kastet:SetRenderOrigin(newPos)
		kastet:SetRenderAngles(newAng)
		kastet:SetPos(newPos)
		kastet:SetAngles(newAng)
		kastet:SetupBones()
		kastet:DrawModel()
		kastet:SetModelScale(0.9) -- с новыми руками можно будет 1 оставить
	end

	hg.DragHands(self:GetOwner(), self)

	if true then return end
	if self:GetFists() or self:GetBlocking() or IsValid(ply:GetNetVar("carryent")) then return end

	local wmpos2 = ply_spine_matrix:GetTranslation() - ply:EyeAngles():Right() * -5
	local tr2 = {}
	tr2.start = wmpos2
	tr2.endpos = wmpos2 + ply:GetAimVector() * 30
	tr2.filter = ply
	local trace2 = util.TraceLine(tr2)
	if IsValid(ply:GetNetVar("carryent2")) and trace2.Entity == ply:GetNetVar("carryent2") then return end

	if trace2.Hit and not (trace2.Entity:IsPlayer() or trace2.Entity:IsNPC()) then -- freaky
		-- hg.DragRightHand(ply, self, trace2.HitPos - ply:GetAimVector() * 5, ply:GetAimVector(), (trace2.Entity:IsWorld() and Lerp(1, trace2.HitNormal:Angle(), ply:EyeAngles() + ang180) or ply:EyeAngles() + ang180) + ang2 - ply:EyeAngles())
	end

	local wmpos1 = ply_spine_matrix:GetTranslation() - ply:EyeAngles():Right() * 5
	local tr1 = {}
	tr1.start = wmpos1
	tr1.endpos = wmpos1 + ply:GetAimVector() * 30
	tr1.filter = ply
	local trace = util.TraceLine(tr1)
	if trace.Entity:IsPlayer() or trace.Entity:IsNPC() then return end -- freaky

	if trace.Hit and not trace2.Hit and not IsValid(ply:GetNetVar("carryent2")) then
		-- hg.DragLeftHand(ply, self, trace.HitPos - ply:GetAimVector() * 5, ply:GetAimVector(), (trace.Entity:IsWorld() and Lerp(1, trace.HitNormal:Angle(), ply:EyeAngles() + ang180) or ply:EyeAngles() + ang180) + ang1 - ply:EyeAngles())
	end
end

function SWEP:IsLocal()
	if SERVER then return end
	return not game.SinglePlayer() and CLIENT and self:GetOwner() == LocalPlayer() and LocalPlayer() == GetViewEntity()
end

if SERVER then
	SWEP.Weight = 0
	SWEP.AutoSwitchTo = false
	SWEP.AutoSwitchFrom = false
else
	SWEP.PrintName = "Hands"
	SWEP.Slot = 0
	SWEP.SlotPos = 1
	SWEP.DrawAmmo = false
	SWEP.DrawCrosshair = false
	SWEP.ViewModelFOV = 45
	SWEP.BounceWeaponIcon = false
	SWEP.WepSelectIcon = Material("vgui/wep_jack_hmcd_hands")
	SWEP.IconOverride = "vgui/wep_jack_hmcd_hands.png"
	local colWhite = Color(255, 255, 255, 255)
	local colGray = Color(200, 200, 200, 200)
	local lerpthing = 1
	local lerpalpha = 0
	local lerpalpha2 = 0
	local colwhite = Color(0, 0, 0, 0)
	local colred = Color(122, 0, 0, 0)

	function SWEP:DrawHUD()
		local owner = LocalPlayer()

		if GetViewEntity() ~= owner then return end
		if owner:InVehicle() then return end
		local Tr = hg.eyeTrace(owner, self.ReachDistance)
		if not Tr then return end
		local Size = math.max(math.min(1 - (Tr and Tr.Fraction or 0), 1), 0.1)
		local x, y = Tr.HitPos:ToScreen().x, Tr.HitPos:ToScreen().y

		lerpthing = Lerp(0.1, lerpthing, Tr.Hit and not self:GetFists() and self:CanPickup(Tr.Entity) and 1 or 0)
		colWhite.a = 255 * Size * lerpthing
		surface.SetDrawColor(colWhite)
		surface.DrawRect(x - 25 * lerpthing * 0.1, y - 2.5, 50 * lerpthing * 0.1, 5)
		surface.DrawRect(x - 2.5, y - 25 * lerpthing * 0.1, 5, 50 * lerpthing * 0.1)

		do return end // mannytko stupid UwU

		local ent = IsValid(Tr.Entity) and Tr.Entity.organism and Tr.Entity or owner
		if ent.organism then
			if Tr.Entity == ent then ent.is_lookedat = hg.KeyDown(owner, IN_RELOAD) end
			lerpalpha = LerpFT(0.1, lerpalpha, hg.KeyDown(owner, IN_RELOAD) and 255 + 2000 or 0)
			local lerpalpha = lerpalpha - 2000
			local org = ent.organism
			local add_x = 0
			local scrw, scrh = ScrW(), ScrH()
			local w, h = ScreenScale(30), ScreenScale(30)
			local add = ScreenScale(2)
			local posx, posy = scrw * 0.05, scrh * 0.95
			colwhite.a = lerpalpha / 1.1
			colred.a = lerpalpha / 1.1

			draw.RoundedBox(0, posx - 4, posy - h * 1.5 - 4, w * 10 + add * 10 + 8, 1.5 * h + 8, colred)
			draw.RoundedBox(0, posx, posy - h * 1.5, w * 10 + add * 10, 1.5 * h, colwhite)

			surface.SetFont("HomigradFontLarge")
			surface.SetTextColor(255, 255, 255, lerpalpha)
			local txt = "Afflictions shown for "..ent:GetPlayerName()..":"
			local w1, h1 = surface.GetTextSize(txt)
			surface.SetTextPos(scrw * 0.05, scrh * 0.95 - h - h1)
			surface.DrawText(txt)

			if org.blood and org.blood < 4000 then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, (4000 - org.blood) / 4000, hg.afflictions.pale, lerpalpha, "Pale skin")

				add_x = add_x + w + add
			end

			if org.bleed and org.bleed > 0.1 then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, math.min(org.bleed / 10, 1), hg.afflictions.bleeding, lerpalpha, "Bleeding")

				add_x = add_x + w + add
			end

			if org.disorientation and org.disorientation > 0.1 and ent == owner then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, math.min(org.disorientation / 2, 1), hg.afflictions.concussion, lerpalpha, "Concussion")

				add_x = add_x + w + add
			end

			if org.rleg and org.rleg > 0 then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, org.rleg, org.rleg > 0.999 and hg.afflictions.lfracture or hg.afflictions.lblunt, lerpalpha, org.rleg > 0.999 and "Right leg fracture" or "Right leg blunt trauma")

				add_x = add_x + w + add
			end

			if org.lleg and org.lleg > 0 then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, org.lleg, org.lleg > 0.999 and hg.afflictions.lfracture or hg.afflictions.lblunt, lerpalpha, org.lleg > 0.999 and "Left leg fracture" or "Left leg blunt trauma")

				add_x = add_x + w + add
			end

			if org.rarm and org.rarm > 0 then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, org.rarm, org.rarm > 0.999 and hg.afflictions.afracture or hg.afflictions.ablunt, lerpalpha, org.rarm > 0.999 and "Right arm fracture" or "Right arm blunt trauma")

				add_x = add_x + w + add
			end

			if org.larm and org.larm > 0 then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, org.larm, org.larm > 0.999 and hg.afflictions.afracture or hg.afflictions.ablunt, lerpalpha, org.larm > 0.999 and "Left arm fracture" or "Left arm blunt trauma")

				add_x = add_x + w + add
			end

			if org.pain and org.pain > 20 and not org.otrub then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, (org.pain - 20) / 30, hg.afflictions.pain, lerpalpha, "Pain")

				add_x = add_x + w + add
			end

			if org.o2 and org.o2[1] < 5 then
				hg.DrawAffliction(posx + add_x, posy - h, w, h, (5 - org.o2[1]) / 5, hg.afflictions.lung_failure, lerpalpha, "Lung failure")

				add_x = add_x + w + add
			end

			--hg.DrawAffliction(scrw * 0.05 + add_x, scrh * 0.95 - h, w, h, 1, 3, 255)

			if add_x == 0 then
				surface.SetFont("HomigradFontLarge")
				surface.SetTextColor(255, 255, 255, lerpalpha)
				surface.SetTextPos(scrw * 0.05, scrh * 0.95 - h)
				surface.DrawText("No afflictions.")
			end
		end
	end
end

local function WhomILookinAt(ply, cone, dist)
	local CreatureTr, ObjTr, OtherTr
	for i = 1, 150 * cone do
		local Tr = hg.eyeTrace(ply, dist)
		if Tr.Hit and not Tr.HitSky and Tr.Entity then
			local Ent, Class = Tr.Entity, Tr.Entity:GetClass()
			if Ent:IsPlayer() or Ent:IsNPC() then
				CreatureTr = Tr
			elseif (Class == "prop_physics") or (Class == "prop_physics_multiplayer") or (Class == "prop_ragdoll") then
				ObjTr = Tr
			else
				OtherTr = Tr
			end
		end
	end

	if CreatureTr then return CreatureTr.Entity, CreatureTr.HitPos, CreatureTr.HitNormal, CreatureTr.PhysicsBone, CreatureTr end
	if ObjTr then return ObjTr.Entity, ObjTr.HitPos, ObjTr.HitNormal, ObjTr.PhysicsBone, ObjTr end
	if OtherTr then return OtherTr.Entity, OtherTr.HitPos, OtherTr.HitNormal, OtherTr.PhysicsBone, OtherTr end

	return
end


function SWEP:SetupDataTables()
	self:NetworkVar("Float", 0, "NextIdle")
	self:NetworkVar("Bool", 2, "Fists")
	self:NetworkVar("Float", 1, "NextDown")
	self:NetworkVar("Bool", 3, "Blocking")
	self:NetworkVar("Bool", 4, "IsCarrying")
	self:NetworkVar("Float", 6, "LastBlocked")
	self:NetworkVar("Float", 7, "StartedBlocking")
	self:NetworkVar("Float", 8, "CounterUntil")
	self:NetworkVar("Float", 9, "LastPush")
	self:NetworkVar("Float", 10, "ChargeStart")
end

function SWEP:Deploy()
	if not IsFirstTimePredicted() then
		self:DoBFSAnimation("fists_draw",1)
		local owner = self:GetOwner()
		if not IsValid(owner:GetViewModel()) then
			owner:GetViewModel():SetPlaybackRate(.1)
		end
		return true
	end

	self:SetNextPrimaryFire(CurTime() + .5)
	self:SetFists(false)
	self:SetNextDown(CurTime())
	self.pendingAttack = nil
	self:CancelCharge()
	self:DoBFSAnimation("fists_draw",1)
	return true
end

function SWEP:CanPrimaryAttack()
	return true
end

function SWEP:CanSecondaryAttack()
	return true
end

local pickupWhiteList = {
	["prop_ragdoll"] = true,
	["prop_physics"] = true,
	["prop_physics_multiplayer"] = true
}

function SWEP:CanPickup(ent)
	if ent:IsNPC() or ent:IsNextBot() then return false end
	if ent:IsPlayer() then return false end
	if ent:IsWorld() then return false end
	local class = ent:GetClass()
	if (class == "bomb" or class == "weapon_csbomb") and engine.ActiveGamemode() ~= "sandbox" then
		local owner = self:GetOwner()
		if IsValid(owner) and owner:Team() ~= 0 then return false end
	end
	if pickupWhiteList[class] then return true end
	if CLIENT then return true end
	if IsValid(ent:GetPhysicsObject()) then return true end
	return false
end

local trMins, trMaxs = Vector(-5, -5, -5), Vector(5, 5, 5)
local trMinsClaws, trMaxsClaws = Vector(-8, -8, -8), Vector(8, 8, 8)

local developer = GetConVar("developer")
local uppercutPitches = {14, 7, 0, -7, -14}
local straightPitches = {0}

local function debugTrace(trace, chosen)
	if not developer or developer:GetInt() < 1 then return end

	local col = chosen and Color(0, 255, 0) or trace.Hit and Color(255, 200, 0) or Color(255, 0, 0)
	debugoverlay.Line(trace.StartPos, trace.HitPos, 2, col, true)
	if trace.Hit then debugoverlay.Cross(trace.HitPos, 2, 2, col, true) end
end
local fistHits = {
	"fists/fist_00.wav",
	"fists/fist_01.wav",
	"fists/fist_02.wav"
}

local fistWhooshes = {
	"fists/boxing_whoosh_00.wav",
	"fists/boxing_whoosh_01.wav",
	"fists/boxing_whoosh_02.wav"
}

function SWEP:SecondaryAttack()
	local owner = self:GetOwner()
	if owner:InVehicle() then return end
	if IsValid(owner.FakeRagdoll) then return end
	if not IsFirstTimePredicted() then return end
	if self:GetFists() and owner.PlayerClassName == "sc_infiltrator" then
		self:PrimaryAttack(true)
	end

	if self:GetFists() --[[and owner.PlayerClassName ~= "headcrabzombie"]] then return end
	--[[if self:GetFists() and owner.PlayerClassName == "headcrabzombie" then
		self:SetFists(false)
	end--]]
	if owner:GetNetVar("handcuffed",false) then return end

	if SERVER then
		self:SetCarrying()
		local ply = owner
		local pos = hg.eye(ply)
		local tr = util.QuickTrace(pos, owner:GetAimVector() * self.ReachDistance, {owner})

		if clawClasses[ply.PlayerClassName] then
			tr = util.TraceHull({
				start = pos,
				endpos = pos + owner:GetAimVector() * self.ReachDistance,
				filter = {ply, hg.GetCurrentCharacter(ply)},
				mins = trMinsClaws,
				maxs = trMaxsClaws,
			})
		else
			tr = util.TraceLine({
				start = pos,
				endpos = pos + owner:GetAimVector() * self.ReachDistance,
				filter = {ply, hg.GetCurrentCharacter(ply)},
				mins = trMins,
				maxs = trMaxs,
			})

			if !tr.Hit or tr.Entity:IsWorld() then
				tr = util.TraceHull({
					start = pos,
					endpos = pos + owner:GetAimVector() * self.ReachDistance,
					filter = {ply, hg.GetCurrentCharacter(ply)},
					mins = trMins,
					maxs = trMaxs,
				})
			end
		end

		--if (IsValid(tr.Entity) or game.GetWorld() == tr.Entity) and self:CanPickup(tr.Entity) and not tr.Entity:IsPlayer() then
		if (IsValid(tr.Entity)) and self:CanPickup(tr.Entity) and not tr.Entity:IsPlayer() then
			local Dist = (select(1, hg.eye(owner)) - tr.HitPos):Length()
			--if Dist < self.ReachDistance then
				sound.Play("Flesh.ImpactSoft", owner:GetShootPos(), 65, math.random(90, 110))
				self:SetCarrying(tr.Entity, tr.PhysicsBone, tr.HitPos, Dist)
				tr.Entity.Touched = true
				self:ApplyForce()
			--end
		elseif IsValid(tr.Entity) and tr.Entity:IsPlayer() then
			local Dist = (select(1, hg.eye(owner)) - tr.HitPos):Length()
			if Dist < self.ReachDistance then
				sound.Play("Flesh.ImpactSoft", owner:GetShootPos(), 65, math.random(90, 110))
				owner:SetVelocity(owner:GetAimVector() * 20)
				tr.Entity:SetVelocity((owner:KeyDown(IN_SPEED) and 1 or -1) * owner:GetAimVector() * 50)
				self:SetNextSecondaryFire(CurTime() + .25)
				if owner.organism.superfighter or owner.PlayerClassName == "sc_infiltrator" or (clawClasses[owner.PlayerClassName] and !(tr.Entity.PlayerClassName == "furry" or (tr.Entity.IsBerserk and tr.Entity:IsBerserk()))) or owner:IsBerserk() then
					hg.LightStunPlayer(tr.Entity, 3)
					timer.Simple(0,function()
						local rag = hg.GetCurrentCharacter(tr.Entity)
						if IsValid(rag) and rag ~= tr.Entity then
							self:SetCarrying(rag, tr.PhysicsBone, tr.HitPos, Dist)
						end
					end)
				end
			end
		end
	end
end

SWEP.Checking = 0

-- function SWEP:AdjustMouseSensitivity()
-- 	local owner = self:GetOwner()
-- 	local ent = owner:GetNetVar("carryent", nil)
-- 	if IsValid(ent) and ent:IsRagdoll() and owner.PlayerClassName ~= "sc_infiltrator" and owner.PlayerClassName ~= "superfighter" then
-- 		local entPos = ent:GetPos()
-- 		local vecPos = owner:GetAimVector()

-- 		local diff = entPos - owner:GetShootPos()

-- 		local dot = vecPos:Dot( diff )/ diff:Length()
-- 		return math.max(dot-0.5,0.01)
-- 	end
-- end -- nope

SWEP.ChokeO2Drain = 3
SWEP.ChokeArmDrain = 6

local chokeBones = {
	["ValveBiped.Bip01_Head1"] = true,
	["ValveBiped.Bip01_Neck1"] = true
}

function SWEP:ChokeTick(ply, rag, org)
	local dt = FrameTime()
	local victim = org.owner

	if hg.ChokeImmune and hg.ChokeImmune(rag, org) then
		self:SetCarrying()
		return
	end

	local stamina = ply.organism and ply.organism.stamina
	if stamina then
		stamina.arms = math.max((stamina.arms or self.ArmStaminaMax) - self.ChokeArmDrain * dt, 0)
		if stamina.arms <= 0 then
			self:SetCarrying()
			return
		end
	end

	org.choking = true
	if hg.ChokeStruggleMark then
		hg.ChokeStruggleMark(rag, org, ply, function()
			if not IsValid(self) then return end
			self:SetCarrying()
			self:SetNextSecondaryFire(CurTime() + 1.5)
		end)
	end
	if org.o2 and org.o2[1] then
		org.o2[1] = math.max(org.o2[1] - self.ChokeO2Drain * dt, 0)
	end

	if zb and IsValid(victim) then
		local dmgInfo = DamageInfo()
		dmgInfo:SetAttacker(ply)
		hook.Run("HomigradDamage", victim, dmgInfo, HITGROUP_RIGHTARM, rag, dt * ((zb.MaximumHarm or 10) / 50))
	end

	self.chokeActiveUntil = CurTime() + 0.2
	if not ply:GetNetVar("choking") then
		ply:SetNetVar("choking", true)
		rag:EmitSound("physics/flesh/flesh_impact_hard" .. math.random(3, 6) .. ".wav", 65, math.random(95, 105), 0.7)
	end

	if org.otrub and IsValid(victim) then
		ply:Notify("They seem unresponsive.", 60, "choked" .. victim:EntIndex())
	end
end

function SWEP:ApplyForce()
	local ply = self:GetOwner()
	local target = self:GetOwner():GetAimVector() * self.CarryDist + select(1, hg.eye(ply))
	if not IsValid(self.CarryEnt) then return end
	local phys = self.CarryEnt:GetPhysicsObjectNum(self.CarryBone)

	if ply.organism and ply.organism.rarmamputated and ply:IsTyping() then
		self:SetCarrying()

		return
	end
	
	if IsValid(phys) then
		local TargetPos = phys:GetPos()

		if self.CarryEnt.poisoned then
			if ply.organism then
				hg.organism.AddToxin(ply.organism, "vx", 1.6)
				self.CarryEnt.poisoned = nil
			end
		end

		if self.CarryEnt.organism and ((ply.sendTimeOrg or 0) < CurTime()) then
			ply.sendTimeOrg = CurTime() + 0.5

			//hg.send_organism(self.CarryEnt.organism, ply)
		end

		if self.CarryPos then
			if self.CarryEnt:IsRagdoll() then
				TargetPos = LocalToWorld(self.CarryPos, angle_zero, phys:GetPos(), phys:GetAngles())
			else
				TargetPos = self.CarryEnt:LocalToWorld(self.CarryPos)
			end
		end

		local vec = target - TargetPos
		local len, mul = vec:Length(), phys:GetMass()

		vec:Normalize()

		if (ply.organism and ply.organism.superfighter) then
			mul = mul * 5
		end

		if (ply.organism and ply:IsBerserk()) then
			mul = mul * (1 + ply.organism.berserk / 5)
		end

		if (ply.organism and ply.organism.noradrenaline >= 0.5) then
			mul = mul * (1 + ply.organism.noradrenaline / 5)
		end

		local avec = vec * len * 8 - phys:GetVelocity()

		local Force = avec * mul
		local ForceMagnitude = math.min(Force:Length(), 3000) * (1 / math.max(phys:GetVelocity():Dot(vec) / 25, 1))

		Force = Force:GetNormalized() * ForceMagnitude

		local maxlen = self.ReachDistance * 2.5 * (ply.organism.superfighter and 2 or 1) * (1 + ply.organism.berserk) * (1 + ply.organism.noradrenaline)
		if len > maxlen then
			self:SetCarrying()
			return
		end

		phys:Wake()
		self.CarryEnt:SetPhysicsAttacker(ply, 15)

		if SERVER then
			if self.CarryEnt.welds then
				for i, weld in pairs(self.CarryEnt.welds) do
					if IsValid(weld) then weld:Remove() end
				end
				self.CarryEnt.welds = nil
			end
			if (ply:GetGroundEntity() == self.CarryEnt) or (ply:GetEntityInUse() == self.CarryEnt) or IsValid(ply.FakeRagdoll) or self.CarryEnt:IsPlayerHolding() then
				self:SetCarrying()
				return
			end
		end

		if self.CarryEnt:GetClass() == "ent_hg_cyanide_canister" then
			ply.Guilt = math.max(ply.Guilt, 5)
		end

		if self.CarryEnt:GetClass() == "prop_ragdoll" then
			local ply2 = RagdollOwner(self.CarryEnt) or self.CarryEnt
			local bone = self.CarryEnt:GetBoneName(self.CarryEnt:TranslatePhysBoneToBone(self.CarryBone))

			if ply:KeyPressed(IN_RELOAD) then
				if not ply2.noHead and ply2.organism then

					if ply2.organism.CantCheckPulse then
						--ply:ChatPrint("The armor is too thick to feel the pulse.")
					elseif ((bone == "ValveBiped.Bip01_L_Hand") or (bone == "ValveBiped.Bip01_R_Hand") or (bone == "ValveBiped.Bip01_Head1")) then
						local org = ply2.organism

						if org.heartstop then
							ply:ChatPrint("No pulse.")
						else
							ply:ChatPrint(org.pulse < 20 and "Barely can feel the pulse." or (org.pulse <= 50 and "Low pulse.") or (org.pulse <= 90 and "Normal pulse.") or "High pulse.")
						end

						if (org.last_heartbeat + 60) > CurTime() then
							ply:ChatPrint("The body is still warm.")
						else
							ply:ChatPrint((org.last_heartbeat + 180) < CurTime() and "The body has been here for awhile." or "The body is slightly warm")
						end

						if org.blood < 3500 then
							//if org.blood < 1000 then
								//ply:ChatPrint("The skin looks almost white.")
							//else
								ply:ChatPrint("The skin is pale.")
							//end
						end

						if org.bleed > 0 then
							ply:ChatPrint("The body is bleeding "..((org.bleed > 10 and "profusely.") or (org.bleed > 5 and "moderately.") or "slightly."))
						end

						//org.bulletwounds = 0
						//org.stabwounds = 0
						//org.slashwounds = 0
						//org.bruises = 0
						//org.burns = 0
						//org.explosionwounds = 0

						if org.bulletwounds > 0 then
							ply:ChatPrint("You notice "..org.bulletwounds.." bullet wounds on this body.")
						end

						if org.stabwounds > 0 then
							ply:ChatPrint("You notice "..org.stabwounds.." stab wounds on this body.")//28 STAB WOUNDS. YOU WOULDNT LEAVE HIM A CHANCE, HUH?
						end

						if org.slashwounds > 0 then
							ply:ChatPrint("You notice "..org.slashwounds.." slashes on this body.")
						end

						if org.bruises > 0 then
							ply:ChatPrint("You notice "..org.bruises.." bruises on this body.")
						end

						if org.burns > 0 then
							ply:ChatPrint("The body was burned.")
						end

						if org.explosionwounds > 0 then
							ply:ChatPrint("The body appears to have blast trauma.")
						end

						local injuries = {
							{ "larm", "left arm", "Left arm" }, { "rarm", "right arm", "Right arm" },
							{ "lleg", "left leg", "Left leg" }, { "rleg", "right leg", "Right leg" },
						}
						for _, injury in ipairs(injuries) do
							if org[injury[1]] == 1 then
								ply:ChatPrint(injury[3].." is fractured"..(org[injury[1].."open"] and " and the wound is open." or "."))
							elseif org[injury[1].."dislocation"] then
								ply:ChatPrint(injury[3].." is dislocated.")
							end
						end

						if (bone == "ValveBiped.Bip01_Head1") then
							if (org.o2.curregen == 0 or not org.alive or org.holdingbreath) then
								--ply:ChatPrint("Not breathing.")
							else
								--ply:ChatPrint("Breathing.")
							end

							--ply:ChatPrint(org.otrub and "No reaction." or "Reaction present.")

							if org.isPly and not org.otrub then
								--org.owner:ChatPrint("You were checked for reaction.")
							end
						end
					end

					self.Checking = math.min(self.Checking + FrameTime() * 2, 10)
				else
					ply:Notify("I dont think I need to check their vitals.", 10)
				end
			end
		end

		if SERVER then
			local ply2 = self.CarryEnt
			local org = ply2.organism
			if ply:KeyDown(IN_ATTACK) and !ply.organism.superfighter and !(org and ply.PlayerClassName == "furry" and org.owner.PlayerClassName != "furry") and !ply:IsBerserk() then
				local bone = self.CarryEnt:GetBoneName(self.CarryEnt:TranslatePhysBoneToBone(self.CarryBone))

				local tr = {}
				tr.start = TargetPos
				tr.endpos = TargetPos - vector_up * 32
				tr.mask = MASK_SOLID
				tr.filter = {self.CarryEnt, self, ply}
				local trace = util.TraceLine(tr)

				if chokeBones[bone] and org and org.alive and self.CarryEnt:IsRagdoll() and not ply2.noHead then
					self:ChokeTick(ply, ply2, org)
				elseif bone != "ValveBiped.Bip01_Spine2" or !trace.Hit then
					phys:ApplyForceCenter(ply:GetAimVector() * math.min(5000, phys:GetMass() * 800))
					self:SetCarrying()
				end

				if org and bone == "ValveBiped.Bip01_Spine2" and trace.Hit then
					if self.firstTimePrint then
						if not ply2.noHead then
							ply:ChatPrint("You are beginning to perform CPR.")
						else
							ply:Notify("I dont think CPR would help here...", 10)
						end
					end

					self.firstTimePrint = false
					if (self.CPRThink or 0) < CurTime() then
						self.CPRThink = CurTime() + (1 / 120) * 60
						if org.alive then
							//org.o2[1] = math.min(org.o2[1] + hg.organism.OxygenateBlood(org) * 2 * (ply.Profession == "doctor" and 2 or 1), org.o2.range)
							org.pulse = math.min(org.pulse + 5 * (ply.Profession == "doctor" and 2 or 1),70)
							org.CO = math.Approach(org.CO, 0, (ply.Profession == "doctor" and 2 or 1))
							org.COregen = math.Approach(org.COregen, 0, (ply.Profession == "doctor" and 2 or 1))

							if math.random(3) == 1 then
								org.lungsfunction = true
							end

							if math.random(50) == 1 and (ply.Profession != "doctor") then
								local dmginfo = DamageInfo()
								dmginfo:SetDamageType(DMG_CRUSH)
								dmginfo:SetInflictor(self)
								hg.organism.input_list.chest(org, 1, 5, dmginfo)
							end

							if org.pulse > 15 then org.heartstop = false end
						end

						phys:ApplyForceCenter(-vector_up * 6000)

						--self.CarryEnt:EmitSound("physics/body/body_medium_impact_soft" .. tostring(math.random(7)) .. ".wav")
					end
				end
			else
				self.firstTimePrint = true
				self.firstTimePrint2 = true
			end

			if ply:KeyDown(IN_ATTACK) and ply.PlayerClassName == "furry" and org ~= nil and org.alive and org.owner.PlayerClassName != "furry" and !(org.owner.IsBerserk and org.owner:IsBerserk()) then
				org.assimilated = math.Approach(org.assimilated, 1, FrameTime() / 6)
				ply:SetLocalVar("assimilation", org.assimilated)

				hg.LightStunPlayer(org.owner, 1)

				//phys:ApplyForceCenter(ply:GetAimVector() * 40000 * self.Penetration)
				//self:SetCarrying()
			end

			if ply:KeyDown(IN_ATTACK) and (ply.organism.superfighter or ply:IsBerserk()) then
				phys:ApplyForceCenter(ply:GetAimVector() * 40000 * self.Penetration * (1 + ply.organism.berserk / 10))
				self:SetCarrying()
			end
		end

		if self.CarryPos then
			phys:ApplyForceOffset(Force, TargetPos)
		else
			phys:ApplyForceCenter(Force)
		end

		--[[if IsValid(self.CarryEnt) and self.CarryBone then
			hg.ShadowControl(self.CarryEnt, self.CarryBone, 0.1, angle_zero, 0, 0, target, 60, 40)
		end]]

		if ply:KeyDown(IN_USE) then
			SetAng = SetAng or ply:EyeAngles()
			local commands = ply:GetCurrentCommand()
			local x, y = commands:GetMouseX(), commands:GetMouseY()
			if IsValid(self.CarryEnt) and self.CarryEnt:IsRagdoll() then
				rotate = Vector(0, -x, -y) / 6
			else
				rotate = Vector(0, -x, -y) / 4
			end

			//phys:AddAngleVelocity(rotate * phys:GetMass() / 10)
		end

		phys:ApplyForceCenter(Vector(0, 0, mul))
		phys:AddAngleVelocity(-phys:GetAngleVelocity() / 10)
	end
end

function SWEP:GetCarrying()
	return self.CarryEnt
end

function SWEP:SetCarrying(ent, bone, pos, dist)
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	if IsValid(ent) or game.GetWorld() == ent then
		self.CarryEnt = ent
		self.CarryBone = bone
		self.CarryDist = dist

		local phys = self.CarryEnt:GetPhysicsObjectNum(self.CarryBone)

		if ent:GetClass() ~= "prop_ragdoll" then
			self.CarryPos = ent:WorldToLocal(pos)
		else
			self.CarryPos = WorldToLocal(pos, angle_zero, phys:GetPos(), phys:GetAngles())
		end

		if not IsValid(owner:GetNetVar("carryent")) then
			owner:SetNetVar("carryent", self.CarryEnt)
			owner:SetNetVar("carrybone", self.CarryBone)
			owner:SetNetVar("carrymass", phys:GetMass())
			owner:SetNetVar("carrypos", self.CarryPos)
		end

		if not self.CarryEnt:GetCustomCollisionCheck() then
			self.CarryEnt:SetCustomCollisionCheck(true)
			self.CarryEnt:CollisionRulesChanged()
			owner:CollisionRulesChanged()

			self.CarryEnt:CallOnRemove("removenarsla",function()
				if not IsValid(owner) then return end
				owner:CollisionRulesChanged()
				owner:SetNetVar("carryent",nil)
				owner:SetNetVar("carrybone",nil)
				owner:SetNetVar("carrymass",nil)
				owner:SetNetVar("carrypos",nil)
			end)

			owner:SetNetVar("carrymass",self.CarryEnt:GetPhysicsObjectNum(self.CarryBone):GetMass())
		end
	else
		if IsValid(self.CarryEnt) and self.CarryEnt:GetCustomCollisionCheck() then
			self.CarryEnt:CollisionRulesChanged()
			owner:CollisionRulesChanged()
			//self.CarryEnt:SetCustomCollisionCheck(false)
		end

		if IsValid(owner:GetNetVar("carryent")) then
			owner:SetNetVar("carryent",nil)
			owner:SetNetVar("carrybone",nil)
			owner:SetNetVar("carrypos",nil)
			owner:SetNetVar("carrymass",0)
		end

		self.CarryEnt = nil
		self.CarryBone = nil
		self.CarryPos = nil
		self.CarryDist = nil
	end
end

SWEP.DamagePrimary = 10
SWEP.BlockArmDrain = 13
SWEP.BlockDamageMul = 0.45
SWEP.BlockFrontDot = 0.15
SWEP.RagBlockDist = 30
SWEP.BlockLowStamina = 0.65
SWEP.AttackRecovery = 0.35

SWEP.ParryWindow = 0.3
SWEP.ParryCooldown = 0.7
SWEP.ParryStagger = 0.9
SWEP.ParryArmDrain = 25
SWEP.CounterWindow = 0.8
SWEP.CounterDamageMul = 1.6

SWEP.WindupTime = 0.18
SWEP.WindupSide = 0.25
SWEP.WindupSpecial = 0.28
SWEP.WindupRun = 0.2
SWEP.WindupCounter = 0.08

local parrySounds = {
	"physics/body/body_medium_impact_hard1.wav",
	"physics/body/body_medium_impact_hard2.wav",
	"physics/body/body_medium_impact_hard3.wav",
	"physics/body/body_medium_impact_hard4.wav"
}

function SWEP:Parried(ent, wep, trace)
	local owner = self:GetOwner()

	self:SetNextPrimaryFire(CurTime() + self.ParryStagger)
	self:SetNextSecondaryFire(CurTime() + self.ParryStagger)
	self.ComboHits = nil
	self.ComboSide = nil
	self:SetNWString("ComboSide", "")

	if owner.organism and owner.organism.stamina then
		local arms = owner.organism.stamina.arms or self.ArmStaminaMax
		owner.organism.stamina.arms = math.max(arms - self.ParryArmDrain, 0)
	end

	owner:ViewPunch(Angle(-8, math.Rand(-4, 4), math.Rand(-6, 6)))
	owner:SetVelocity(-owner:GetAimVector() * 120)

	if wep.SetCounterUntil then
		wep:SetCounterUntil(CurTime() + self.CounterWindow)
		wep:SetNextPrimaryFire(CurTime())
	end
	ent:ViewPunch(Angle(1, 0, 0))
	if hg.StyleEvent then hg.StyleEvent(ent, "parry", "PARRY", 70) end

	sound.Play(parrySounds[math.random(#parrySounds)], trace.HitPos, 75, math.random(90, 105))
end

local function RagdollHitGroup(rag, trace)
	if not IsValid(rag) or not rag:IsRagdoll() or not trace.PhysicsBone or not hg.bonetohitgroup then return end
	local bone = rag:TranslatePhysBoneToBone(trace.PhysicsBone)
	local name = bone and bone >= 0 and rag:GetBoneName(bone)
	return name and hg.bonetohitgroup[name]
end

function SWEP:BlockingLogic(ent, mul, attacktype, trace, side_attack, counter)
	local ragHitGroup = RagdollHitGroup(ent, trace)
	local ent = hg.RagdollOwner(ent) or ent

	if ent:IsPlayer() and not counter then
		local wep = ent:GetActiveWeapon()

		local owner = self:GetOwner()

		local pos, aimvec = hg.eye(ent)
		local pos2, aimvec2 = hg.eye(owner)

		local dist, posHit, distLine = util.DistanceToLine(pos + aimvec * 100, pos, trace.HitPos)

		//print(dist, distLine)

		local dmg = IsValid(wep) and tonumber(wep.DamagePrimary) or self.DamagePrimary
		local selfdmg = self.DamagePrimary * 0.2

		local toAttacker = (owner:GetPos() - ent:GetPos()):GetNormalized()
		local facing = ent:EyeAngles():Forward():Dot(toAttacker)
		local hitgroup = ragHitGroup or trace.HitGroup or HITGROUP_GENERIC
		local mode = wep.GetBlockMode and wep:GetBlockMode(ent) or "high"
		local blockableHit = (mode == "high" and (hitgroup == HITGROUP_HEAD or hitgroup == HITGROUP_CHEST))
			or (mode == "horizontal" and hitgroup == HITGROUP_CHEST)
			or (mode == "low" and hitgroup == HITGROUP_STOMACH)
			or hitgroup == HITGROUP_GENERIC

		if IsValid(wep) and wep.GetBlocking and wep:GetBlocking() and wep.SetStartedBlocking and dist < (IsValid(ent.FakeRagdoll) and self.RagBlockDist or 10) and facing >= self.BlockFrontDot and blockableHit then
			local stamina = ent.organism and ent.organism.stamina
			if not stamina then return 1 end

			local blockTime = wep.GetStartedBlocking and CurTime() - wep:GetStartedBlocking() or math.huge
			if blockTime <= self.ParryWindow and hitgroup ~= HITGROUP_GENERIC then
				if wep.SetLastBlocked then wep:SetLastBlocked(CurTime()) end
				self:Parried(ent, wep, trace)
				return 0
			end

			if wep.SetLastBlocked then wep:SetLastBlocked(CurTime()) end
			self:SetNextPrimaryFire(math.max(self:GetNextPrimaryFire(), CurTime() + 0.45))

			//viewpunch the attacker maybe?
			//self:PunchPlayer(owner, attacktype, -owner:GetAimVector(), selfdmg / 2)
			//self:PunchPlayer(ent, attacktype, owner:GetAimVector(), selfdmg / 2)

			//ent:EmitSound("physics/metal/metal_computer_impact_bullet3.wav") -- parry sound

			if wep.SetLastBlocked then
				wep:SetLastBlocked(CurTime())
			end

			local armStamina = stamina.arms or self.ArmStaminaMax
			local blockmul = self.BlockDamageMul + (1 - math.Clamp(armStamina / self.ArmStaminaMax, 0, 1)) * self.BlockLowStamina
			if mode == "horizontal" then blockmul = math.min(blockmul, 0.2) end
			if hitgroup == HITGROUP_GENERIC then blockmul = 1 end
			return math.Clamp(blockmul, 0.1, 1)
		end
	end

	return 1
end

--[[hook.Add("UpdateAnimation", "blockingfists", function(ply , vel, seq)//salat balbes
	if IsValid(ply:GetActiveWeapon()) and ply:GetActiveWeapon().GetBlocking and ply:GetActiveWeapon():GetBlocking() then
		//ply:DoAnimationEvent(ACT_HL2MP_FIST_BLOCK)
	end
end)]]

SWEP.blockSound = nil
function SWEP:IsClient()
	return CLIENT and self:GetOwner() == LocalPlayer()
end

local defaultClassInfo = {
	PrintName = SWEP.PrintName,
	WepSelectIcon = SWEP.WepSelectIcon,
	Instructions = SWEP.Instructions,
	handsDesc = "default",
}

local customClassInfo = {
	["sc_infiltrator"] = {
		PrintName = "CQC",
		WepSelectIcon = Material("vgui/inventory/perk_quick_reload"),
		handsDesc = "infiltrator",
		Instructions = "secret loop development"
	},
	["furry"] = {
		PrintName = "Paws",
		WepSelectIcon = Material("zbattle/paw_hmcd.png"),
		handsDesc = "furry",
		Instructions = "LMB - raise paws\nRELOAD - lower paws\n\nIn the raised state:\nLMB - strike\nRMB - block\n\n<color=91,121,229>As a bearer of a pathowogen infection, you have new abilities.\n\nIn lowered state, hold RMB to grab uninfected prey, then hold LMB to assimilate them.\n\nYou can press LMB to lick your fellow mates, doing so helps them alleviate their pain.\n\n:3<color=180,180,180>"
	},
	["headcrabzombie"] = {
		PrintName = "Claws",
		WepSelectIcon = Material("vgui/wep_jack_hmcd_zombhands"),
		handsDesc = "zombie",
		Instructions = "LMB - strike\nRMB - block/grab player\n\n<color=150,0,0>These are your zombified hands. They're no energy sword, but they still pack a wallop."
	}
}


function SWEP:ProcessPendingAttack(owner)
	local pa = self.pendingAttack

	if not IsValid(owner) or not owner:Alive() or owner:GetActiveWeapon() ~= self or not self:GetFists() or owner:GetNetVar("handcuffed", false) then
		self.pendingAttack = nil
		return
	end

	if CurTime() < pa.time then return end

	self.pendingAttack = nil
	self:AttackFront(pa.special, pa.rand, pa.side, pa.counter, pa.charge, pa.aim)
end

local blockvp = Angle(-1,-1,0.5)
function SWEP:Think()
	local owner = self:GetOwner()
	if IsValid(owner) and owner:KeyDown(IN_SPEED) and owner:OnGround() and owner:GetVelocity():Length2D() > 150 then
		self.sprintStartTime = self.sprintStartTime or CurTime()
	else
		self.sprintStartTime = nil
	end

	local classInfo = IsValid(owner) and customClassInfo[owner.PlayerClassName] or defaultClassInfo
	if self.handsDesc ~= classInfo.handsDesc then
		self.PrintName = classInfo.PrintName
		self.WepSelectIcon = classInfo.WepSelectIcon
		self.Instructions = classInfo.Instructions
		self.handsDesc = classInfo.handsDesc
		self.InfoMarkup = nil
	end

	self.Checking = math.max(self.Checking - FrameTime(), 0)

	if CLIENT and self:IsClient() then
		local counterReady = self:GetCounterUntil() > CurTime()
		if counterReady and not self.counterCue then
			ViewPunch2(Angle(-1.5, 0, 0))
		end
		self.counterCue = counterReady
	end

	if IsValid(owner) and IsValid(owner.FakeRagdoll) and owner:KeyPressed(IN_RELOAD) and (SERVER or IsFirstTimePredicted()) then
		self:ToggleRagdollFists(owner)
	end

	if SERVER and self.pendingAttack then
		self:ProcessPendingAttack(owner)
	end

	if self:GetChargeStart() > 0 then
		self:ThinkCharge(owner)
	end

	if SERVER and owner:GetNetVar("choking") and (self.chokeActiveUntil or 0) < CurTime() then
		owner:SetNetVar("choking", nil)
	end

	if SERVER then
		if self.gunWrestle then
			self:ThinkGunWrestle(owner)
		elseif self.grabTarget then
			self:ThinkGrab(owner)
		elseif self:GetFists() and owner:KeyDown(IN_USE) and owner:KeyDown(IN_ATTACK2) and not self.grabTried and self:GetNextSecondaryFire() < CurTime() then
			self.grabTried = true
			self:TryGrab(owner)
		end

		if not owner:KeyDown(IN_ATTACK2) then
			self.grabTried = nil
		end
	end

	if self:GetOwner():GetNWBool("TauntHolsterWeapons", false) then
		self:SetFists(false)
		self:SetBlocking(false)
		self:SetCarrying()
		self:Reload()
		return
	end

	if owner.PlayerClassName == "headcrabzombie" and not self:GetCarrying() then
		self:SetFists(true)
	end

	if IsValid(owner) and owner:KeyDown(IN_ATTACK2) and (not self:GetFists() or owner.PlayerClassName == "headcrabzombie") then
		if IsValid(self.CarryEnt) or game.GetWorld() == self.CarryEnt then self:ApplyForce() end
	elseif self.CarryEnt then
		if IsValid(self.CarryEnt) and self.CarryEnt.organism and self.CarryEnt.organism.alive then
			if zb and zb.hostage and self.CarryEnt == zb.hostage then
				zb.hostageLastTouched = owner
			end
		end
		self:SetCarrying()
	end

	if self:GetFists() and owner:KeyDown(IN_ATTACK2) and (not owner:KeyDown(IN_USE) or IsValid(owner.FakeRagdoll)) and not IsValid(owner:GetNetVar("grabVictim")) and self:GetChargeStart() <= 0 and (self:GetNextSecondaryFire() < CurTime()) and owner.PlayerClassName ~= "sc_infiltrator" and owner.PlayerClassName ~= "headcrabzombie" and (self.counterAttacking or 0) < CurTime() then
		if self:GetCounterUntil() < CurTime() then
			self:SetNextPrimaryFire(CurTime() + .5)
		end
		if not self:GetBlocking() then
			local spam = CurTime() - (self.lastBlockPress or 0) < self.ParryCooldown
			self:SetStartedBlocking(spam and 0 or CurTime())
			self.lastBlockPress = CurTime()
		end
		self:SetBlocking(true)
	else
		self:SetBlocking(false)
	end
	if SERVER and self:GetBlocking() and owner.organism and owner.organism.stamina and (owner.organism.stamina.arms or 0) <= 0 then
		self:SetBlocking(false)
	end

	local HoldType = "normal"
	if self:GetFists() then
		if CLIENT and self:GetHoldType() != "revolver" then
			self:DoBFSAnimation("fists_draw",1)
		end
		HoldType = "revolver"
		local Time = CurTime()
		if self:GetNextIdle() < Time then
			//self:DoBFSAnimation("fists_idle_0" .. math.random(1, 2),2)
			self:UpdateNextIdle()
		end

		if self:GetBlocking() then
			self:SetNextDown(Time + 1)

			if CLIENT then
				if not self.blockSound then
					sound.Play("pwb2/weapons/matebahomeprotection/mateba_cloth.wav", self:GetPos(), 65)
					self.blockSound = true
					if self:IsClient() then
						ViewPunch2(blockvp)
					end
				end
			end
			//owner:DoAnimationEvent(ACT_HL2MP_FIST_BLOCK)
			--HoldType = "camera"
		else
			if self.blockSound then
				sound.Play("pwb2/weapons/mac11/draw.wav", self:GetPos(), 55)
				if self:IsClient() then
					ViewPunch2(-blockvp)
				end
			end
			self.blockSound = nil
		end

		//if (self:GetNextDown() < Time) or owner:KeyDown(IN_SPEED) then
		if not IsValid(owner.FakeRagdoll) and owner:KeyDown(IN_SPEED) and not owner:KeyDown(IN_ATTACK) and (self.runAttackUntil or 0) <= CurTime() and (owner.PlayerClassName != "furry" or owner:KeyDown(IN_WALK)) and owner.PlayerClassName ~= "headcrabzombie" then
			self:SetNextDown(Time + 1)
			self:SetFists(false)
			self:SetBlocking(false)
		end
	else
		HoldType = --[[owner:EyeAngles().p > 70 and "slam" or]] "normal"
	end

	if IsValid(self.CarryEnt) or self.CarryEnt then
		HoldType = "normal"
	end
	if owner:KeyDown(IN_SPEED) and not owner:KeyDown(IN_ATTACK) and (self.runAttackUntil or 0) <= CurTime() and ((owner.PlayerClassName != "furry" or !owner:IsBerserk()) or owner:KeyDown(IN_WALK)) then
		HoldType = "normal"
	end
	if SERVER then self:SetHoldType(HoldType) end
end

SWEP.PushDistance = 50
SWEP.PushForce = 280
SWEP.PushPhysForce = 300
SWEP.PushPhysMassCap = 80
SWEP.PushCooldown = 0.8
SWEP.PushStamina = 12
SWEP.PushBlockMul = 0.4
SWEP.PushKnockdownBase = 0.1
SWEP.PushKnockdownBehind = 0.5
SWEP.PushKnockdownAir = 0.45
SWEP.PushKnockdownBlockMul = 0.25
SWEP.PushKnockdownMax = 0.95
SWEP.PushKnockdownTime = 0.6
SWEP.PushRagdollForce = 220
SWEP.PushRagdollTopple = 120
SWEP.PushAnimTime = 0.22
SWEP.PushAnimPeak = 0.35

local pushSounds = {
	"other/ram1.wav",
	"other/ram2.wav",
	"other/ram3.wav"
}

function SWEP:CanPush()
	local owner = self:GetOwner()
	if not owner:KeyDown(IN_USE) or owner:KeyDown(IN_ATTACK2) then return false end
	if IsValid(owner.FakeRagdoll) then return false end
	if not (self:GetFists() or owner:KeyDown(IN_SPEED)) then return false end
	if self:GetBlocking() or owner:GetNetVar("handcuffed", false) then return false end
	if owner.organism and owner.organism.rarmamputated and owner.organism.larmamputated then return false end
	if owner.PlayerClassName == "headcrabzombie" then return false end
	return true
end

local toppleBones = {
	["ValveBiped.Bip01_Spine2"] = true,
	["ValveBiped.Bip01_Spine4"] = true,
	["ValveBiped.Bip01_Head1"] = true,
	["ValveBiped.Bip01_L_UpperArm"] = true,
	["ValveBiped.Bip01_R_UpperArm"] = true
}

function SWEP:PushRagdoll(rag, dir, mul)
	if not IsValid(rag) then return end

	local base = dir * self.PushRagdollForce * mul + vector_up * 60
	local topple = dir * self.PushRagdollTopple * mul

	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local phys = rag:GetPhysicsObjectNum(i)
		if not IsValid(phys) then continue end

		local vel = base
		local bone = rag:TranslatePhysBoneToBone(i)
		if bone and toppleBones[rag:GetBoneName(bone)] then
			vel = vel + topple
		end

		phys:Wake()
		phys:AddVelocity(vel)
	end

	rag:SetPhysicsAttacker(self:GetOwner(), 5)
end

function SWEP:Push()
	local owner = self:GetOwner()

	local armStamina = owner.organism and owner.organism.stamina and owner.organism.stamina.arms
	if armStamina and armStamina < self.PushStamina then return end

	self:SetNextPrimaryFire(CurTime() + self.PushCooldown)
	self:SetNextSecondaryFire(CurTime() + 0.4)
	self:SetLastPush(CurTime())

	if not IsFirstTimePredicted() then return end

	if CLIENT then
		if self:IsLocal() then ViewPunch(Angle(1.5, math.Rand(-0.5, 0.5), math.Rand(-1, 1))) end
		return
	end

	if owner.organism and owner.organism.stamina and hg.organism.UseArmStamina then
		if not hg.organism.UseArmStamina(owner.organism, self.PushStamina) then return end
	end

	owner:LagCompensation(true)
	local pos = hg.eye(owner)
	local tr = util.TraceHull({
		start = pos,
		endpos = pos + owner:GetAimVector() * self.PushDistance,
		filter = {owner, hg.GetCurrentCharacter(owner)},
		mins = trMins,
		maxs = trMaxs,
	})
	owner:LagCompensation(false)

	local ent = tr.Entity
	if not IsValid(ent) then
		sound.Play(fistWhooshes[math.random(#fistWhooshes)], self:GetPos(), 60, math.random(80, 90))
		return
	end

	local dir = owner:GetAimVector()
	dir.z = 0
	dir:Normalize()

	local mul = 1
	if owner.organism and owner.organism.superfighter then mul = mul * 2 end
	if owner.IsBerserk and owner:IsBerserk() and owner.organism then mul = mul * (1 + owner.organism.berserk) end

	sound.Play(pushSounds[math.random(#pushSounds)], tr.HitPos, 70, math.random(90, 110))

	if ent:IsPlayer() then
		local wep = ent:GetActiveWeapon()
		local blocking = IsValid(wep) and wep.GetBlocking and wep:GetBlocking() and ent:EyeAngles():Forward():Dot(-dir) > 0.3
		local fromBehind = ent:EyeAngles():Forward():Dot(dir) > 0.5

		local airborne = not ent:OnGround()

		local force = self.PushForce * mul * (blocking and self.PushBlockMul or 1)
		ent:SetVelocity(dir * force + vector_up * 40)
		ent:ViewPunch(Angle(-12 * (blocking and 0.5 or 1), math.Rand(-6, 6), math.Rand(-10, 10)))

		local chance = self.PushKnockdownBase
		if fromBehind then chance = chance + self.PushKnockdownBehind end
		if airborne then chance = chance + self.PushKnockdownAir end
		if blocking then chance = chance * self.PushKnockdownBlockMul end
		chance = math.min(chance * mul, self.PushKnockdownMax)

		if math.Rand(0, 1) < chance then
			ent.LegGrabTripped = true
			hg.LightStunPlayer(ent, self.PushKnockdownTime)
			ent.LegGrabTripped = nil
			self:PushRagdoll(ent.FakeRagdoll, dir, mul)
		elseif hg.StaggerPlayer and math.Rand(0, 1) < (blocking and 0.25 or 0.6) then
			hg.StaggerPlayer(ent, owner:GetPos())
		end
	elseif ent:IsNPC() or ent:IsNextBot() then
		ent:SetVelocity(dir * self.PushForce * mul + vector_up * 40)
	else
		local phys = ent:GetPhysicsObjectNum(tr.PhysicsBone or 0)
		if not IsValid(phys) then phys = ent:GetPhysicsObject() end
		if IsValid(phys) and phys:IsMotionEnabled() then
			phys:Wake()
			phys:ApplyForceOffset(dir * math.min(phys:GetMass(), self.PushPhysMassCap) * self.PushPhysForce * mul, tr.HitPos)
			ent:SetPhysicsAttacker(owner, 5)
		end
	end

	owner:SetVelocity(-dir * 40)
end

SWEP.GrabReach = 45
SWEP.GrabHoldShoulders = 20
SWEP.GrabHoldWaist = 16
SWEP.GrabBreakDistance = 60
SWEP.GrabArmDrain = 5
SWEP.GrabStrugglePerPress = 6
SWEP.GrabStruggleArmDrain = 4
SWEP.GrabStruggleDecay = 8
SWEP.GrabBreakDamage = 8
SWEP.GrabStuffStagger = 0.8
SWEP.GrabThrowMinHold = 0.6
SWEP.GrabThrowArmCost = 25
SWEP.GrabSpeed = 0.5
SWEP.GrabVictimSpeed = 0.2
SWEP.GrabHandBack = 3
SWEP.GrabShoulderSpread = 7
SWEP.GrabWaistSpread = 6
SWEP.GrabThrowForce = 280
SWEP.GrabThrowChance = 0.5
SWEP.GrabThrowStruggleMul = 0.5
SWEP.GrabShoveForce = 250
SWEP.GrabThrowStun = 2
SWEP.GrabThrowDamage = 12

local GRAB_SHOULDERS, GRAB_WAIST = 1, 2

local grabShoulderGroups = {
	[HITGROUP_HEAD] = true,
	[HITGROUP_CHEST] = true,
	[HITGROUP_LEFTARM] = true,
	[HITGROUP_RIGHTARM] = true
}

local function grabSound(pos, hard)
	if hard then
		sound.Play("physics/body/body_medium_impact_hard" .. math.random(1, 6) .. ".wav", pos, 75, math.random(90, 105))
	else
		sound.Play("physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav", pos, 65, math.random(95, 105))
	end
end

local function launchRagdoll(rag, vel)
	if not IsValid(rag) then return end
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local phys = rag:GetPhysicsObjectNum(i)
		if not IsValid(phys) then continue end
		phys:Wake()
		phys:SetVelocity(vel)
	end
end

function SWEP:TryGrab(owner)
	if IsValid(owner.FakeRagdoll) or IsValid(owner:GetNetVar("grabbedBy")) or owner:GetNetVar("handcuffed", false) then return end
	if owner.organism and (owner.organism.larmamputated or owner.organism.rarmamputated) then return end
	if clawClasses[owner.PlayerClassName] then return end
	if self:TryGunGrab(owner) then return end

	local pos = hg.eye(owner)
	owner:LagCompensation(true)
	local tr = util.TraceHull({
		start = pos,
		endpos = pos + owner:GetAimVector() * self.GrabReach,
		filter = {owner, hg.GetCurrentCharacter(owner)},
		mins = trMins,
		maxs = trMaxs,
	})
	owner:LagCompensation(false)

	local target = tr.Entity
	if not IsValid(target) or not target:IsPlayer() or not target:Alive() or IsValid(target.FakeRagdoll) or IsValid(target:GetNetVar("grabbedBy")) or IsValid(target:GetNetVar("grabVictim")) or target.gunWrestleState then
		sound.Play(fistWhooshes[math.random(#fistWhooshes)], owner:GetPos(), 55, math.random(80, 90))
		self:SetNextSecondaryFire(CurTime() + 0.4)
		return
	end

	local toOwner = owner:GetPos() - target:GetPos()
	toOwner.z = 0
	toOwner:Normalize()

	local kind
	if grabShoulderGroups[tr.HitGroup] then
		kind = GRAB_SHOULDERS
	elseif tr.HitGroup == HITGROUP_STOMACH or tr.HitGroup == HITGROUP_LEFTLEG or tr.HitGroup == HITGROUP_RIGHTLEG then
		kind = GRAB_WAIST
	else
		kind = tr.HitPos.z > target:GetPos().z + 44 and GRAB_SHOULDERS or GRAB_WAIST
	end

	local wep = target:GetActiveWeapon()
	local blocking = IsValid(wep) and wep.GetBlocking and wep:GetBlocking()
	local lowBlock = blocking and wep.GetBlockMode and wep:GetBlockMode(target) == "low"
	local facing = target:EyeAngles():Forward():Dot(toOwner) > 0.3
	local stuffed = (kind == GRAB_WAIST and lowBlock and facing) or (kind == GRAB_SHOULDERS and blocking and not lowBlock)
	if stuffed then
		self:SetNextPrimaryFire(CurTime() + self.GrabStuffStagger)
		self:SetNextSecondaryFire(CurTime() + self.GrabStuffStagger)
		owner:SetVelocity(toOwner * 150)
		owner:ViewPunch(Angle(-6, 0, math.Rand(-5, 5)))
		grabSound(tr.HitPos)
		return
	end

	self.grabTarget = target
	self.grabOwner = owner
	self.grabStart = CurTime()
	target.grabStruggle = 0
	target.grabLastButtons = bit.bor(IN_ATTACK, IN_ATTACK2, IN_JUMP, IN_USE)

	owner:SetNetVar("grabVictim", target)
	owner:SetNetVar("grabType", kind)
	target:SetNetVar("grabbedBy", owner)

	target:ViewPunch(Angle(-6, 0, math.Rand(-5, 5)))
	grabSound(tr.HitPos)
end

function SWEP:StopGrab(escaped)
	local owner = self.grabOwner
	local target = self.grabTarget
	self.grabOwner = nil
	self.grabTarget = nil

	if IsValid(owner) then
		owner:SetNetVar("grabVictim", nil)
		owner:SetNetVar("grabType", nil)
	end
	if not IsValid(target) then return end

	target:SetNetVar("grabbedBy", nil)
	target.grabStruggle = nil

	if escaped and IsValid(owner) then
		local dir = target:GetPos() - owner:GetPos()
		dir.z = 0
		dir:Normalize()
		target:SetVelocity(dir * 150)
		owner:SetVelocity(-dir * 150)
		owner:ViewPunch(Angle(-6, 0, math.Rand(-5, 5)))
		self:SetNextPrimaryFire(CurTime() + 0.6)
		self:SetNextSecondaryFire(CurTime() + 0.6)
		grabSound(target:GetPos() + vector_up * 40)
	end
end

function SWEP:GrabThrow(owner, target)
	local stamina = owner.organism and owner.organism.stamina
	if stamina then
		local arms = stamina.arms or self.ArmStaminaMax
		if arms < self.GrabThrowArmCost then
			self:StopGrab(true)
			return
		end
		stamina.arms = arms - self.GrabThrowArmCost
	end

	local struggle = math.Clamp((target.grabStruggle or 0) / 100, 0, 1)
	local chance = self.GrabThrowChance * (1 - struggle * self.GrabThrowStruggleMul)

	self:StopGrab()
	self:SetNextPrimaryFire(CurTime() + 0.8)
	self:SetNextSecondaryFire(CurTime() + 0.8)

	local dir = owner:GetAimVector()

	if math.Rand(0, 1) >= chance then
		local flat = Vector(dir.x, dir.y, 0)
		flat:Normalize()
		target:SetVelocity(flat * self.GrabShoveForce + vector_up * 40)
		target:ViewPunch(Angle(-8, math.Rand(-4, 4), math.Rand(-8, 8)))
		owner:ViewPunch(Angle(-3, 0, math.Rand(-2, 2)))
		grabSound(target:GetPos() + vector_up * 40)
		return
	end

	target.LegGrabTripped = true
	hg.LightStunPlayer(target, self.GrabThrowStun)
	target.LegGrabTripped = nil
	local rag = target.FakeRagdoll

	launchRagdoll(rag, dir * self.GrabThrowForce)
	if hg.StyleEvent then hg.StyleEvent(owner, "grabthrow", "TAKEDOWN", 90) end
	if IsValid(rag) then rag:SetPhysicsAttacker(owner, 5) end

	owner:ViewPunch(Angle(-5, 0, math.Rand(-3, 3)))
	grabSound(target:GetPos() + vector_up * 40)

	local damage = self.GrabThrowDamage
	local wep = self
	timer.Simple(0.25, function()
		if not IsValid(target) or not target:Alive() then return end
		local dmg = DamageInfo()
		dmg:SetAttacker(IsValid(owner) and owner or target)
		dmg:SetInflictor(IsValid(wep) and wep or target)
		dmg:SetDamage(damage)
		dmg:SetDamageType(DMG_CRUSH)
		dmg:SetDamagePosition(target:GetPos() + vector_up * 40)
		dmg:SetDamageForce(dir * 100)
		target:TakeDamageInfo(dmg)

		local char = hg.GetCurrentCharacter(target)
		grabSound(IsValid(char) and char:GetPos() or target:GetPos(), true)
		util.ScreenShake(target:GetPos(), 4, 10, 0.4, 250)
	end)
end

function SWEP:ThinkGrab(owner)
	local target = self.grabTarget

	if not IsValid(target) or not target:Alive() or IsValid(target.FakeRagdoll) or not owner:Alive() or IsValid(owner.FakeRagdoll) or not self:GetFists() or owner:GetActiveWeapon() ~= self or not owner:KeyDown(IN_ATTACK2) then
		self:StopGrab()
		return
	end

	if (target:GetPos() - owner:GetPos()):Length2D() > self.GrabBreakDistance then
		self:StopGrab()
		return
	end

	if owner:KeyDown(IN_ATTACK) and CurTime() - self.grabStart >= self.GrabThrowMinHold then
		self:GrabThrow(owner, target)
		return
	end

	local dir = owner:GetAimVector()
	dir.z = 0
	dir:Normalize()
	local hold = owner:GetNetVar("grabType", GRAB_WAIST) == GRAB_SHOULDERS and self.GrabHoldShoulders or self.GrabHoldWaist
	local offset = owner:GetPos() + dir * hold - target:GetPos()
	offset.z = 0
	local wish = offset * 8
	if wish:Length() > 250 then wish = wish:GetNormalized() * 250 end
	local vel = target:GetVelocity()
	vel.z = 0
	target:SetVelocity(wish - vel)

	local dt = FrameTime()
	target.grabStruggle = math.max((target.grabStruggle or 0) - self.GrabStruggleDecay * dt, 0)
	if target.grabStruggle >= 100 then
		self:StopGrab(true)
		return
	end

	local stamina = owner.organism and owner.organism.stamina
	if stamina then
		stamina.arms = math.max((stamina.arms or self.ArmStaminaMax) - self.GrabArmDrain * dt, 0)
		if stamina.arms <= 0 then
			self:StopGrab(true)
		end
	end
end

local grabStruggleKeys = bit.bor(IN_ATTACK, IN_ATTACK2, IN_JUMP, IN_USE)

hook.Add("StartCommand", "hands_grab", function(ply, cmd)
	local grabber = ply:GetNetVar("grabbedBy")
	if not IsValid(grabber) then
		ply.grabLastButtons = nil
		return
	end

	local buttons = cmd:GetButtons()
	if SERVER and not (ply.organism and ply.organism.otrub) then
		local pressed = bit.band(buttons, bit.bnot(ply.grabLastButtons or 0), grabStruggleKeys)
		local wep = grabber:GetActiveWeapon()
		if pressed ~= 0 and IsValid(wep) and wep.GrabStrugglePerPress then
			local stamina = ply.organism and ply.organism.stamina
			local strength = stamina and math.Clamp((stamina.arms or 300) / 300, 0.4, 1) or 1
			ply.grabStruggle = (ply.grabStruggle or 0) + wep.GrabStrugglePerPress * strength

			local grabberStamina = grabber.organism and grabber.organism.stamina
			if grabberStamina then
				grabberStamina.arms = math.max((grabberStamina.arms or wep.ArmStaminaMax) - wep.GrabStruggleArmDrain, 0)
			end
		end
	end
	ply.grabLastButtons = buttons

	cmd:RemoveKey(IN_ATTACK)
	cmd:RemoveKey(IN_ATTACK2)
	cmd:RemoveKey(IN_JUMP)
end)

hook.Add("HG_MovementCalc_2", "hands_grab", function(mul, ply)
	local grabber = ply:GetNetVar("grabbedBy")
	if IsValid(grabber) then
		local wep = grabber:GetActiveWeapon()
		mul[1] = mul[1] * (IsValid(wep) and wep.GrabVictimSpeed or 1)
		return
	end

	if IsValid(ply:GetNetVar("grabVictim")) then
		local wep = ply:GetActiveWeapon()
		mul[1] = mul[1] * (IsValid(wep) and wep.GrabSpeed or 1)
	end
end)

if SERVER then
	hook.Add("EntityTakeDamage", "hands_grab", function(ent, dmg)
		if not ent:IsPlayer() or not IsValid(ent:GetNetVar("grabVictim")) then return end
		local wep = ent:GetActiveWeapon()
		if IsValid(wep) and wep.StopGrab and dmg:GetDamage() >= wep.GrabBreakDamage then
			wep:StopGrab(true)
		end
	end)
end

SWEP.GunGrabReach = 55
SWEP.GunGrabStart = 0.3
SWEP.GunGrabGain = 0.045
SWEP.GunGrabHolderGain = 0.06
SWEP.GunGrabDecay = 0.05
SWEP.GunGrabMissCost = 0.03
SWEP.GunGrabTwoHandMul = 1.3
SWEP.GunGrabPressArm = 4
SWEP.GunGrabArmDrain = 8
SWEP.GunGrabMaxTime = 10
SWEP.GunGrabHold = 36
SWEP.GunGrabPull = 4
SWEP.GunGrabPullMax = 150
SWEP.GunGrabSpeed = 0.35
SWEP.GunGrabHandPoint = 0.6
SWEP.GunGrabHandSpread = 4
SWEP.GunGrabAimCone = 0.85
SWEP.GunGrabAimPush = 140
SWEP.GunGrabThrowChance = 0.04
SWEP.GunGrabThrowProgressBonus = 0.12
SWEP.GunGrabThrowFailCost = 0.2
SWEP.GunGrabThrowSpeed = 300

if SERVER then
	util.AddNetworkString("hg_gunwrestle")
end

local function gunWrestleResult(ply, result)
	if not IsValid(ply) or not result then return end
	net.Start("hg_gunwrestle")
	net.WriteUInt(0, 2)
	net.WriteString(result)
	net.Send(ply)
end

local function gunWrestleKey(ply, kind, key)
	net.Start("hg_gunwrestle")
	net.WriteUInt(kind, 2)
	net.WriteBool(key == IN_MOVERIGHT)
	net.Send(ply)
end

local function gunWrestleSync(st)
	for _, ply in ipairs({st.grabber, st.holder}) do
		if not IsValid(ply) then continue end
		ply:SetNW2Float("GunWrestleProgress", st.progress)
	end
end

local function gunSound(pos, hard)
	sound.Play("physics/metal/weapon_impact_" .. (hard and "hard" or "soft") .. math.random(1, 3) .. ".wav", pos, 70, math.random(95, 105))
end

function SWEP:TryGunGrab(owner)
	if not hg.WeaponHitbox or self.gunWrestle or owner.gunWrestleState then return end

	local from = hg.eye(owner)
	if not isvector(from) then return end
	local delta = owner:GetAimVector() * self.GunGrabReach

	owner:LagCompensation(true)
	local best, bestFrac, bestWep, bestPos
	for _, ply in player.Iterator() do
		if ply == owner or not ply:Alive() or IsValid(ply.FakeRagdoll) or ply.gunWrestleState or IsValid(ply:GetNetVar("grabbedBy")) then continue end
		if ply:GetPos():DistToSqr(owner:GetPos()) > 10000 then continue end
		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or not wep.ishgweapon or wep.NoDrop then continue end
		local pos, ang, mins, maxs = hg.WeaponHitbox(ply, wep)
		if not pos then continue end
		local hit, _, frac = util.IntersectRayWithOBB(from, delta, pos, ang, mins, maxs)
		if hit and (not bestFrac or frac < bestFrac) then
			best, bestFrac, bestWep, bestPos = ply, frac, wep, hit
		end
	end
	owner:LagCompensation(false)

	if not best then return end
	local tr = util.TraceLine({start = from, endpos = bestPos, filter = {owner, hg.GetCurrentCharacter(owner), best}, mask = MASK_SOLID})
	if tr.Hit then return end

	local st = {grabber = owner, holder = best, wep = bestWep, hands = self, progress = self.GunGrabStart, start = CurTime()}
	self.gunWrestle = st
	owner.gunWrestleState = st
	best.gunWrestleState = st

	owner:SetNW2Bool("GunWrestle", true)
	owner:SetNW2Int("GunWrestleRole", 1)
	owner:SetNW2Int("GunWrestleKey", 0)
	owner:SetNW2Entity("GunWrestleOther", best)
	best:SetNW2Bool("GunWrestle", true)
	best:SetNW2Entity("GunWrestleOther", owner)
	best:SetNW2Int("GunWrestleRole", 2)
	best:SetNW2Int("GunWrestleKey", 0)
	gunWrestleSync(st)

	best:ViewPunch(Angle(-4, math.Rand(-6, 6), math.Rand(-6, 6)))
	gunSound(bestPos)
	grabSound(bestPos)
	return true
end

function SWEP:StopGunWrestle(result)
	local st = self.gunWrestle
	if not st then return end
	self.gunWrestle = nil

	local owner, holder = st.grabber, st.holder
	for _, ply in ipairs({owner, holder}) do
		if not IsValid(ply) then continue end
		if ply.gunWrestleState == st then ply.gunWrestleState = nil end
		ply:SetNW2Bool("GunWrestle", false)
		ply:SetNW2Entity("GunWrestleOther", NULL)
		gunWrestleResult(ply, result)
	end

	if result == "free" and IsValid(owner) and IsValid(holder) then
		local dir = holder:GetPos() - owner:GetPos()
		dir.z = 0
		dir:Normalize()
		holder:SetVelocity(dir * 120)
		owner:SetVelocity(-dir * 150)
		owner:ViewPunch(Angle(-6, 0, math.Rand(-5, 5)))
		self:SetNextPrimaryFire(CurTime() + 0.8)
		self:SetNextSecondaryFire(CurTime() + 0.8)
		grabSound(holder:GetPos() + vector_up * 40)
	end
end

function SWEP:GunWrestleThrow(owner, holder, wep)
	local st = self.gunWrestle
	local chance = self.GunGrabThrowChance + st.progress * self.GunGrabThrowProgressBonus
	if math.Rand(0, 1) >= chance then
		st.progress = math.max(st.progress - self.GunGrabThrowFailCost, 0)
		owner:ViewPunch(Angle(-4, math.Rand(-3, 3), math.Rand(-4, 4)))
		grabSound(holder:GetPos() + vector_up * 50)
		return
	end

	local side = owner:GetRight() * (math.random(2) == 1 and 1 or -1)
	self:StopGunWrestle("throw")
	if hg.StyleEvent then hg.StyleEvent(owner, "gunthrow", "GUN SNATCH", 80) end
	hg.drop(holder, wep, nil, 0)
	gunSound(wep:GetPos(), true)
	holder:ViewPunch(Angle(-6, math.Rand(-8, 8), math.Rand(-8, 8)))

	local speed = self.GunGrabThrowSpeed
	timer.Simple(0.05, function()
		if not IsValid(wep) or IsValid(wep:GetOwner()) then return end
		local phys = wep:GetPhysicsObject()
		if not IsValid(phys) then return end
		phys:SetVelocity(side * speed + vector_up * 80)
		phys:AddAngleVelocity(VectorRand() * 500)
	end)
end

function SWEP:GunWrestleDisarm(owner, holder, wep)
	self:StopGunWrestle("disarm")
	if hg.StyleEvent then hg.StyleEvent(owner, "disarm", "DISARMED", 120) end
	hg.drop(holder, wep, nil, 0)
	gunSound(holder:EyePos(), true)
	holder:ViewPunch(Angle(-6, math.Rand(-6, 6), math.Rand(-6, 6)))

	timer.Simple(0.1, function()
		if not IsValid(wep) or IsValid(wep:GetOwner()) or not IsValid(owner) or not owner:Alive() then return end
		wep:SetPos(owner:EyePos())
		owner.force_pickup = true
		if hook.Run("PlayerCanPickupWeapon", owner, wep) ~= false then owner:PickupWeapon(wep) end
		owner.force_pickup = nil
		if wep:GetOwner() == owner then owner:SelectWeapon(wep:GetClass()) end
	end)
end

function SWEP:ThinkGunWrestle(owner)
	local st = self.gunWrestle
	local holder, wep = st.holder, st.wep

	if not IsValid(holder) or not holder:Alive() or IsValid(holder.FakeRagdoll) or not owner:Alive() or IsValid(owner.FakeRagdoll) or owner:GetActiveWeapon() ~= self or not self:GetFists() or not owner:KeyDown(IN_ATTACK2) or not IsValid(wep) or holder:GetActiveWeapon() ~= wep then
		self:StopGunWrestle()
		return
	end

	if (holder:GetPos() - owner:GetPos()):Length2D() > self.GrabBreakDistance or CurTime() - st.start > self.GunGrabMaxTime or st.progress <= 0 then
		self:StopGunWrestle("free")
		return
	end

	if st.progress >= 1 then
		self:GunWrestleDisarm(owner, holder, wep)
		return
	end

	local dt = FrameTime()
	local stamina = owner.organism and owner.organism.stamina
	if stamina then
		stamina.arms = math.max((stamina.arms or self.ArmStaminaMax) - self.GunGrabArmDrain * dt, 0)
		if stamina.arms <= 0 then
			self:StopGunWrestle("free")
			return
		end
	end

	if owner:KeyPressed(IN_ATTACK) then
		self:GunWrestleThrow(owner, holder, wep)
		if self.gunWrestle ~= st then return end
	end

	st.progress = math.max(st.progress - self.GunGrabDecay * dt, 0)

	local dir = owner:GetAimVector()
	dir.z = 0
	dir:Normalize()
	local offset = owner:GetPos() + dir * self.GunGrabHold - holder:GetPos()
	offset.z = 0
	local wish = offset * self.GunGrabPull
	if wish:Length() > self.GunGrabPullMax then wish = wish:GetNormalized() * self.GunGrabPullMax end
	local vel = holder:GetVelocity()
	vel.z = 0
	holder:SetVelocity(wish - vel)

	local eye = holder:EyeAngles()
	local to = owner:EyePos() - holder:EyePos()
	to:Normalize()
	if eye:Forward():Dot(to) > self.GunGrabAimCone then
		st.pushSign = st.pushSign or (math.AngleDifference(eye.y, to:Angle().y) >= 0 and 1 or -1)
		eye.y = eye.y + st.pushSign * self.GunGrabAimPush * dt
		eye.r = 0
		holder:SetEyeAngles(eye)
	end

	gunWrestleSync(st)
end

if SERVER then
	hook.Add("KeyPress", "hands_gunwrestle", function(ply, key)
		local st = ply.gunWrestleState
		if not st or (key ~= IN_MOVELEFT and key ~= IN_MOVERIGHT) then return end
		local hands = st.hands
		if not IsValid(hands) or hands.gunWrestle ~= st then return end
		if ply.organism and ply.organism.otrub then return end

		local isGrabber = ply == st.grabber
		local lastField = isGrabber and "lastKeyGrabber" or "lastKeyHolder"
		if st[lastField] == key then
			if isGrabber then
				st.progress = math.max(st.progress - hands.GunGrabMissCost, 0)
				gunWrestleSync(st)
			end
			gunWrestleKey(ply, 2, key)
			return
		end
		st[lastField] = key

		local stamina = ply.organism and ply.organism.stamina
		local strength = stamina and math.Clamp((stamina.arms or hands.ArmStaminaMax) / hands.ArmStaminaMax, 0.4, 1) or 1
		if isGrabber then
			st.progress = math.min(st.progress + hands.GunGrabGain * strength, 1)
		else
			local twoHand = IsValid(st.wep) and not (st.wep.IsPistolHoldType and st.wep:IsPistolHoldType())
			st.progress = math.max(st.progress - hands.GunGrabHolderGain * strength * (twoHand and hands.GunGrabTwoHandMul or 1), 0)
		end
		if stamina then stamina.arms = math.max((stamina.arms or hands.ArmStaminaMax) - hands.GunGrabPressArm, 0) end

		ply:SetNW2Int("GunWrestleKey", key == IN_MOVELEFT and 1 or 2)
		gunWrestleKey(ply, 1, key)
		gunWrestleSync(st)

		local other = isGrabber and st.holder or st.grabber
		if IsValid(other) then other:ViewPunch(Angle(math.Rand(-1.5, 1.5), math.Rand(-2, 2), 0)) end
	end)

	hook.Add("EntityTakeDamage", "hands_gunwrestle", function(ent, dmg)
		local st = ent.gunWrestleState
		if not st or ent ~= st.grabber or not IsValid(st.hands) then return end
		if dmg:GetDamage() >= st.hands.GrabBreakDamage then st.hands:StopGunWrestle("free") end
	end)

	hook.Add("PlayerSpawn", "hands_gunwrestle", function(ply)
		local st = ply.gunWrestleState
		if st and IsValid(st.hands) then st.hands:StopGunWrestle() end
		ply.gunWrestleState = nil
		ply:SetNW2Bool("GunWrestle", false)
	end)
end

hook.Add("StartCommand", "hands_gunwrestle", function(ply, cmd)
	if not ply:GetNW2Bool("GunWrestle", false) then return end
	cmd:SetSideMove(0)
end)

local gunWrestleSpeed = SWEP.GunGrabSpeed
hook.Add("HG_MovementCalc_2", "hands_gunwrestle", function(mul, ply)
	if ply:GetNW2Bool("GunWrestle", false) then
		mul[1] = mul[1] * gunWrestleSpeed
	end
end)

SWEP.ChargeDelay = 0.12
SWEP.ChargeTime = 2
SWEP.ChargeMaxHold = 3
SWEP.ChargeFreeze = 0.1
SWEP.ChargeDrain = 6
SWEP.ChargeMinArms = 15
SWEP.ChargeDamageBonus = 1
SWEP.ChargeForceBonus = 1
SWEP.ChargeStartRate = 1
SWEP.ChargeReleaseRate = 1.6
SWEP.ChargeImpactCycle = 0.4
SWEP.ChargeShake = 0.6
SWEP.ChargePullback = 2

function SWEP:GetChargeStart()
	return self.chargeStartFallback or 0
end

function SWEP:SetChargeStart(value)
	self.chargeStartFallback = value
end

function SWEP:GetChargeLevel()
	local start = self:GetChargeStart()
	if start <= 0 then return 0 end
	return math.Clamp((CurTime() - start - self.ChargeDelay) / self.ChargeTime, 0, 1)
end

function SWEP:DoAttackAnimation(anim, time, kind, charge)
	if charge and anim == self.chargeAnim then
		local rate = self.ChargeReleaseRate
		self:DoBFSAnimation(anim, (1 - self.ChargeFreeze) / rate, kind, rate)
		return
	end
	self:DoBFSAnimation(anim, time, kind)
end

function SWEP:CancelCharge()
	self:SetChargeStart(0)
	self.chargeAnim = nil
	self.chargeLock = nil
end

function SWEP:ThinkCharge(owner)
	if not IsValid(owner) or not owner:Alive() or not self:GetFists() or owner:GetNetVar("handcuffed", false) then
		self:CancelCharge()
		return
	end

	local held = CurTime() - self:GetChargeStart()
	local stamina = SERVER and owner.organism and owner.organism.stamina
	if stamina and held > self.ChargeDelay then
		stamina.arms = math.max((stamina.arms or self.ArmStaminaMax) - self.ChargeDrain * FrameTime(), 0)
	end

	local exhausted = stamina and (stamina.arms or self.ArmStaminaMax) <= self.ChargeMinArms
	if owner:KeyDown(IN_ATTACK) and held < self.ChargeMaxHold and not exhausted then return end

	local charge = self:GetChargeLevel()
	self:SetChargeStart(0)
	self:PrimaryAttack(nil, charge)
	self.chargeAnim = nil
	self.chargeLock = nil
end

SWEP.RagPunchDamageMul = 0.7

function SWEP:RagdollFistsActive()
	return self:GetFists()
end

function SWEP:ToggleRagdollFists(owner)
	if owner.PlayerClassName == "headcrabzombie" or owner:GetNetVar("handcuffed", false) then return end
	local raise = not self:GetFists()
	self:SetFists(raise)
	self:SetBlocking(false)
	self.pendingAttack = nil
	self:CancelCharge()
	if raise then
		self:SetNextDown(CurTime() + 7)
		self:SetNextPrimaryFire(CurTime() + .35)
		self:DoBFSAnimation("fists_draw", 1)
	end
end

function SWEP:PrimaryAttack(forcespecial, charge)
	local owner = self:GetOwner()
	if not IsValid(owner) or owner:InVehicle() then return end
	if IsValid(owner.FakeRagdoll) and not self:GetFists() then return end
	if IsValid(owner:GetNetVar("grabVictim")) then return end
	if self:GetChargeStart() > 0 and not charge then return end
	if (self.attacked or 0) > CurTime() then return end
	if SERVER and self.pendingAttack then return end
	if not charge and self:CanPush() then
		self:Push()
		return
	end
	local lean = owner.lean or owner:GetNWFloat("PlayerLean", 0)
	local side_attack = forcespecial == "side" or (not forcespecial and not (forcespecial == true) and math.abs(lean) > 0.2)
	local lean_side = lean < 0 and "r" or "l"
	local force_special = forcespecial == true
	local side = "fists_left"
	local rand = math.Round(util.SharedRandom("fist_Punching", 1, 2), 0) == 1
	local twohands = (owner:GetNetVar("carrymass",0) ~= 0 and owner:GetNetVar("carrymass",0) or owner:GetNetVar("carrymass2",0)) > 15

	local inv = owner:GetNetVar("Inventory",{})
	if not inv then return end
	local havekastet = inv["Weapons"] and inv["Weapons"]["hg_brassknuckles"]

	local comboSide = SERVER and self.ComboSide or self:GetNWString("ComboSide", "")
	if comboSide == "" then comboSide = nil end
	if comboSide then
		rand = comboSide == "right"
	elseif rand or (CLIENT and (((owner:GetTable().ChatGestureWeight or 0) >= 0.1) or twohands)) or havekastet then
		side = "fists_right"
	end
	if comboSide then side = comboSide == "right" and "fists_right" or "fists_left" end
	local comboAttack = comboSide ~= nil

	if owner.organism and owner.organism.rarmamputated and owner.organism.larmamputated then return end

	if owner.organism and owner.organism.larmamputated then
		rand = 1
		side = "fists_right"
	end

	if owner.organism and owner.organism.rarmamputated then
		rand = 2
		side = "fists_left"
	end

	local counter = self:GetFists() and self:GetCounterUntil() > CurTime()
	if counter then
		side_attack = false
		force_special = false
	end

	if owner:KeyDown(IN_ATTACK2) and not counter and not charge and owner.PlayerClassName ~= "sc_infiltrator" and owner.PlayerClassName ~= "headcrabzombie" then return end
	if owner:GetNetVar("handcuffed",false) then return end
	local runAttack = not counter and not IsValid(owner.FakeRagdoll) and owner:KeyDown(IN_SPEED) and owner:OnGround() and owner:GetVelocity():Length2D() > 150 and self.sprintStartTime and CurTime() - self.sprintStartTime >= 0.5
	if runAttack then self.runAttackUntil = CurTime() + 0.8 end
	if runAttack then
		self:SetFists(true)
		self:SetHoldType("revolver")
	end
	if runAttack and SERVER then
		local vel = owner:GetVelocity()
		owner:SetVelocity(Vector(-vel.x, -vel.y, 0))
	end
	local olddown = self:GetNextDown()
	self:SetNextDown(CurTime() + 7)
	if not self:GetFists() then
		self:SetFists(true)
		if CLIENT then self:SetHoldType("revolver") end
		if not runAttack then self:DoBFSAnimation("fists_draw",1) end
		if not runAttack then
			self:SetNextPrimaryFire(CurTime() + .35)
			return
		end
	end

	if self:GetBlocking() and not counter and not charge then return end
	--if owner:KeyDown(IN_SPEED) then return end
	local special_attack = not counter and (runAttack or not side_attack and (olddown - 5) < CurTime())
	if force_special then special_attack = true end
	if owner.organism and owner.organism.rarmamputated and not side_attack then special_attack = false end
	local lock = charge and self.chargeLock
	if lock then
		side, rand, side_attack, lean_side, special_attack = lock.side, lock.rand, lock.side_attack, lock.lean_side, lock.special
	end
	local staminaCost = side_attack and 6 or special_attack and 9 or comboAttack and 4 or 5
	local armStamina = owner.organism and owner.organism.stamina and owner.organism.stamina.arms
	if armStamina and armStamina < staminaCost then return end

	local chargeable = not counter and not runAttack and not force_special and owner.PlayerClassName ~= "headcrabzombie"
	if chargeable and not charge then
		if self:GetChargeStart() <= 0 then
			self:SetChargeStart(CurTime())
			local anim = side_attack and (lean_side == "r" and self.SideAttackAnimR or self.SideAttackAnimL) or special_attack and "fists_uppercut" or side
			self.chargeAnim = anim
			self.chargeLock = {side = side, rand = rand, side_attack = side_attack, lean_side = lean_side, special = special_attack}
			self:DoBFSAnimation(anim, 1 / self.ChargeStartRate, nil, self.ChargeStartRate)
		end
		return
	end

	if not IsFirstTimePredicted() then
		if runAttack then
			self:DoBFSAnimation("fists_uppercut", 1)
		elseif side_attack then
			self:DoAttackAnimation(lean_side == "r" and self.SideAttackAnimR or self.SideAttackAnimL, 1, "side_" .. lean_side, charge)
		elseif special_attack then
			self:DoAttackAnimation("fists_uppercut", 1, nil, charge)
		else
			self:DoAttackAnimation(side, 1, nil, charge)
		end
		return
	end
	if SERVER and owner.organism and owner.organism.stamina then
		if hg.organism.UseArmStamina and not hg.organism.UseArmStamina(owner.organism, staminaCost) then return end
	end
	armStamina = armStamina or self.ArmStaminaMax
	charge = charge or 0
	self.attackPowerMul = (0.8 + math.Clamp(armStamina / self.ArmStaminaMax, 0, 1) * 0.2) * (1 + charge * self.ChargeDamageBonus)
	self.attacked = CurTime() + 0.2

	if counter then
		self:SetCounterUntil(0)
		self:SetBlocking(false)
		self.counterAttacking = CurTime() + 0.35
	end

	if special_attack and SERVER then
		self.ComboSide = rand and "left" or "right"
		self.ComboHits = 2
		self:SetNWString("ComboSide", self.ComboSide)
	elseif SERVER and self.ComboHits and self.ComboHits > 0 and not side_attack and not counter then
		self.ComboHits = self.ComboHits - 1
		self.ComboSide = self.ComboSide == "right" and "left" or "right"
		if self.ComboHits <= 0 then
			self.ComboSide = nil
			self:SetNWString("ComboSide", "")
		else
			self:SetNWString("ComboSide", self.ComboSide)
		end
	end

	if self.IsLocal and self:IsLocal() then
		local sideSign = lean_side == "r" and 1 or -1
		if counter then
			ViewPunch(Angle(-3, -(rand and 3 or -3), (rand and 12 or -12)))
		elseif side_attack and not runAttack then
			ViewPunch(Angle(-0.5, -sideSign * 3, -sideSign * 9))
			timer.Simple(0.12, function()
				ViewPunch(Angle(0.5, sideSign * 5, sideSign * 12))
			end)
		elseif special_attack then
			ViewPunch(Angle(5, 0, 0))
			timer.Simple(0.14, function()
				ViewPunch(Angle(-18, 2, 2))
			end)
		else
			ViewPunch(Angle((-1), -(rand and 2 or -2), (rand and 8 or -8)))
		end
		if charge > 0.2 then
			ViewPunch(Angle(-3 * charge, -(rand and 2 or -2) * charge, (rand and 6 or -6) * charge))
		end
	end

	if CLIENT and self.IsLocal and not self:IsLocal() or owner.PlayerClassName == "headcrabzombie" then
		if CLIENT and self.IsLocal and not self:IsLocal() and owner.PlayerClassName == "headcrabzombie" then
			owner:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_GMOD_GESTURE_RANGE_ZOMBIE, true)
		else
			owner:AddVCDSequenceToGestureSlot(GESTURE_SLOT_ATTACK_AND_RELOAD,owner:LookupSequence((special_attack or rand) and "range_fists_r" or "range_fists_l"),0,true)
		end
	end

	self:UpdateNextIdle()

	local attackDelay = counter and 0.25 or special_attack and 0.2 or side_attack and 0.48 or comboAttack and 0.32 or self.AttackRecovery
	local fatigueDelay = 1 + (1 - math.Clamp(armStamina / self.ArmStaminaMax, 0, 1)) * 0.8
	self:SetNextPrimaryFire(CurTime() + attackDelay * fatigueDelay + (math.max(special_attack and 0.1 or 0, clawClasses[owner.PlayerClassName] or 0)))
	self:SetNextSecondaryFire(CurTime() + .35 + (math.max(special_attack and 0.5 or 0, clawClasses[owner.PlayerClassName] or 0)))
	self:SetLastShootTime(CurTime())

	local snd, pitch = fistWhooshes[math.random(#fistWhooshes)], math.random(95, 105) - charge * 20
	if owner.PlayerClassName == "headcrabzombie" then
		snd, pitch = "npc/zombie/claw_miss"..math.random(2)..".wav", math.random(95, 110)
	end
	if owner.PlayerClassName == "furry" then
		local Ent = WhomILookinAt(owner, .3, 45)
		if IsValid(Ent) then
			local ent_org = Ent.organism -- ServerLog: Mr. Point: я люблю плывиски mrrrph~~
			if ent_org and ent_org.owner.PlayerClassName == "furry" then
				if (owner.cooldownlick or 0) < CurTime() and SERVER then
					owner.cooldownlick = CurTime() + 1

					ent_org.avgpain = math.Approach(ent_org.avgpain, 0, 15)
					ent_org.painadd = math.Approach(ent_org.painadd, 0, 15)

					owner:EmitSound("zbattle/furry/lick"..math.random(3)..".wav")
					self:SetNextPrimaryFire(CurTime() + .5)
				end

				//self:SetFists(false)
				return
			else
				if SERVER then sound.Play(snd, self:GetPos(), 65, pitch) end
			end
		else
			if SERVER then sound.Play(snd, self:GetPos(), 65, pitch) end
		end
	else
		if SERVER then sound.Play(snd, self:GetPos(), 65, pitch) end
	end

	if SERVER then
		local windup = counter and self.WindupCounter or runAttack and self.WindupRun or special_attack and self.WindupSpecial or side_attack and self.WindupSide or self.WindupTime
		self.pendingAttack = {
			time = CurTime() + (lock and math.max((self.ChargeImpactCycle - self.ChargeFreeze) / self.ChargeReleaseRate, 0) or windup),
			special = special_attack,
			rand = rand,
			side = side_attack,
			counter = counter,
			charge = charge,
			aim = owner:GetAimVector()
		}
	end

	if runAttack then
		self:DoBFSAnimation("fists_uppercut", 1)
		if CLIENT and self.IsLocal and self:IsLocal() then
			owner:AddVCDSequenceToGestureSlot(GESTURE_SLOT_ATTACK_AND_RELOAD, owner:LookupSequence("range_fists_r"), 0, true)
		end
		if CLIENT then
			local wep = self
			timer.Simple(0, function()
				if IsValid(wep) and wep:GetFists() then
					wep:DoBFSAnimation("fists_uppercut", 1)
				end
			end)
		end
	elseif side_attack then
		local anim = lean_side == "r" and self.SideAttackAnimR or self.SideAttackAnimL
		self:DoAttackAnimation(anim, 1, "side_" .. lean_side, charge)
	elseif special_attack then
		self:DoAttackAnimation("fists_uppercut", 1, nil, charge)
	else
		self:DoAttackAnimation(side, clawClasses[owner.PlayerClassName] and 1 or 0.5, nil, charge)
	end
end

local concrete = {
	"physics/concrete/boulder_impact_hard1.wav",
	"physics/concrete/boulder_impact_hard2.wav",
	"physics/concrete/boulder_impact_hard3.wav",
	"physics/concrete/boulder_impact_hard4.wav"
}

local vent = {
	"doors/vent_open1.wav",
	"doors/vent_open2.wav",
	"doors/vent_open3.wav"
}

function SWEP:AttackFront(special_attack, rand, side_attack, counter, charge, aim)
	local chargeForce = 1 + (charge or 0) * self.ChargeForceBonus
	if CLIENT then return end
	local owner = self:GetOwner()
	--self.PenetrationCopy = -(-self.Penetration) -- это как
	owner:LagCompensation(true)
	local Ent, HitPos, _, physbone, trace = WhomILookinAt(owner, .3, special_attack and 35 or 45)
	aim = aim or owner:GetAimVector()
	if clawClasses[owner.PlayerClassName] then
		local pos = hg.eye(owner)
		trace = util.TraceHull({
			start = pos,
			endpos = pos + aim * self.ReachDistance,
			filter = {owner, hg.GetCurrentCharacter(owner)},
			mins = trMinsClaws,
			maxs = trMaxsClaws,
		})
		debugTrace(trace, true)
		Ent = trace.Entity
		HitPos = trace.HitPos
	else
		local pos = hg.eye(owner)
		local filter = {owner, hg.GetCurrentCharacter(owner)}
		local best

		for _, pitch in ipairs(special_attack and uppercutPitches or straightPitches) do
			local ang = aim:Angle()
			ang.p = ang.p + pitch

			local ray = util.TraceLine({
				start = pos,
				endpos = pos + ang:Forward() * self.ReachDistance,
				filter = filter,
				mask = MASK_SHOT,
			})
			debugTrace(ray)

			if IsValid(ray.Entity) and not ray.Entity:IsWorld() then
				best = ray
				break
			end

			best = best or (ray.Hit and ray) or nil
			trace = ray
		end

		trace = best or trace
		debugTrace(trace, true)
		Ent = trace.Entity
		HitPos = trace.HitPos
		physbone = trace.PhysicsBone
	end

	local isZomb = owner.PlayerClassName == "headcrabzombie"
	local AimVec = owner:GetAimVector()
	if IsValid(Ent) or (Ent and Ent.IsWorld and Ent:IsWorld()) then
		local inv = owner:GetNetVar("Inventory",{})
		local havekastet = inv["Weapons"] and inv["Weapons"]["hg_brassknuckles"]
		local SelfForce, Mul = 150, 1 * (havekastet and 1.7 or 1)

		if clawClasses[owner.PlayerClassName] and hgIsDoor(Ent) then
			if (Ent.Clawed or 0) > (isZomb and math.random(6, 12) or math.random(15, 30)) then
				hgBlastThatDoor(Ent,self:GetOwner():GetAimVector() * 50 + self:GetOwner():GetVelocity())
			else
				sound.Play(vent[math.random(#vent)], HitPos, 90, math.random(90, 110), 1)
				sound.Play("physics/wood/wood_crate_impact_hard" .. math.random(4) .. ".wav", HitPos, 90, math.random(90, 110), 1)
			end
			Ent.Clawed = (Ent.Clawed or 0) + 1
		elseif self:IsEntSoft(Ent) then
			SelfForce = 25
			if Ent:IsPlayer() and IsValid(Ent:GetActiveWeapon()) and Ent:GetActiveWeapon().GetBlocking and Ent:GetActiveWeapon():GetBlocking() and not RagdollOwner(Ent) then
				local snd = fistHits[math.random(#fistHits)]
				if isZomb then
					snd = "npc/zombie/claw_strike"..math.random(3)..".wav"
				elseif owner.PlayerClassName == "furry" then
					snd = "pwb/weapons/knife/hit"..math.random(4)..".wav"
				end
				sound.Play(snd, HitPos, 65, math.random(90, 110))
				if owner:IsBerserk() then
					sound.Play("zbattle/berserk/unarmed" .. math.random(1, 9) .. ".wav", HitPos, 90, math.random(90, 110), 0.1 + owner.organism.berserk / 2)
				end
			else
				local snd = fistHits[math.random(#fistHits)]
				if isZomb then
					snd = "npc/zombie/claw_strike"..math.random(3)..".wav"
				elseif owner.PlayerClassName == "furry" then
					snd = "pwb/weapons/knife/hit"..math.random(4)..".wav"
				end
				sound.Play(snd, HitPos, 65, math.random(90, 110))
				if owner:IsBerserk() then
					sound.Play("zbattle/berserk/unarmed" .. math.random(1, 9) .. ".wav", HitPos, 90, math.random(90, 110), 0.1 + owner.organism.berserk / 2)
				end
			end
			if clawClasses[owner.PlayerClassName] then
				util.Decal("Blood",HitPos + owner:EyeAngles():Forward() * -1,HitPos - owner:EyeAngles():Forward() * -1)
				timer.Simple(0,function()
					local effectdata2 = EffectData()
					effectdata2:SetNormal(owner:EyeAngles():Forward() * -1)
					effectdata2:SetStart(HitPos + owner:EyeAngles():Forward() * -1)
					effectdata2:SetMagnitude(1)
					util.Effect("zippy_impact_flesh",effectdata2)
					Mul = Mul + 7.5
				end)
			end
		else
			local snd = "Flesh.ImpactHard"
			if isZomb then
				snd = "npc/zombie/claw_strike"..math.random(3)..".wav"
			elseif owner.PlayerClassName == "furry" then
				snd = "pwb/weapons/knife/hitwall.wav"
			end
			sound.Play(snd, HitPos, 65, math.random(90, 110))
			if owner:IsBerserk() then
				sound.Play(concrete[math.random(#concrete)], HitPos, 90, math.random(90, 110), 0.1 + owner.organism.berserk / 2)
				util.Decal("Rollermine.Crater",HitPos + owner:EyeAngles():Forward() * -1,HitPos - owner:EyeAngles():Forward() * -1, Ent)
			end
		end

		local classDamageMul = isZomb and (special_attack and 1.6 or 3) or 1

		local hitgroup = trace.HitGroup or HITGROUP_GENERIC
		local headHit = hitgroup == HITGROUP_HEAD
		local bodyHit = hitgroup == HITGROUP_CHEST or hitgroup == HITGROUP_STOMACH
		local hitMul = 1
		if special_attack then
			hitMul = headHit and 2.25 or 0.85
		elseif side_attack then
			hitMul = bodyHit and 1.55 or 0.8
		end
		if counter then
			hitMul = hitMul * self.CounterDamageMul
		end
		local hitDistance = owner:EyePos():Distance(HitPos)
		local distanceMul = math.Clamp((hitDistance - 12) / 28, 0.55, 1)
		local moveSpeed = owner:GetVelocity():Length2D()
		local movementMul = math.Clamp(1 - math.max(moveSpeed - 90, 0) / 700, 0.72, 1)
		local DamageAmt = math.random(7, 10) * hitMul * distanceMul * movementMul * (self.attackPowerMul or 1) * classDamageMul * (IsValid(owner.FakeRagdoll) and self.RagPunchDamageMul or 1)
		self.attackPowerMul = nil
		local ent = Ent
		local vec = AimVec

		Ent:PrecacheGibs()

		if string.find(ent:GetClass(),"prop_") and not ent:IsRagdoll() then
			ent:CallOnRemove("gibbreak",function()
				ent:GibBreakClient( vec * 100 )
			end)

			timer.Simple(1,function()
				if IsValid(ent) then ent:RemoveCallOnRemove("gibbreak") end
			end)
		end

		Mul = Mul * (owner.MeleeDamageMul or 1)

		if Ent:IsPlayer() and IsValid(Ent:GetActiveWeapon()) and Ent:GetActiveWeapon().GetBlocking then
			Mul = Mul * (self:GetBlocking() and 0.5 or 1)
		end

		if owner.organism and owner.organism.superfighter then
			Mul = Mul * 5 * self.Penetration
			if Ent.organism then
				Ent.organism.immobilization = 10
			end
		end

		if owner:IsBerserk() and owner.organism then
			Mul = Mul * (1 + owner.organism.berserk * 5) * self.Penetration
			if Ent.organism then
				Ent.organism.immobilization = 1
			end
		end

		Mul = Mul * self:BlockingLogic(Ent, Mul, 0, trace, side_attack, counter)
		if Mul <= 0 then
			owner:LagCompensation(false)
			return
		end

		local glass = false
		if string.find(Ent:GetClass(), "break") and Ent:GetBrushSurfaces()[1] and string.find(Ent:GetBrushSurfaces()[1]:GetMaterial():GetName(), "glass") then
			glass = true
		end

		local Dam = DamageInfo()
		Dam:SetAttacker(owner)
		Dam:SetInflictor(self)
		Dam:SetDamage(DamageAmt * Mul * 0.75 * (clawClasses[owner.PlayerClassName] and 5 or 1))
		Dam:SetDamageForce(AimVec * Mul ^ 2)
		Dam:SetDamageType((clawClasses[owner.PlayerClassName] or (Ent:GetClass() == "func_breakable_surf")) and DMG_SLASH or DMG_CLUB)
		Dam:SetDamagePosition(HitPos)
		Ent:TakeDamageInfo(Dam)

		if Ent:IsPlayer() and Ent.organism then
			local org = Ent.organism
			local hitStun = false
			if headHit then
				org.painadd = org.painadd + Dam:GetDamage() * 1.5
				org.immobilization = math.min((org.immobilization or 0) + Dam:GetDamage() * 0.35, 20)
				hitStun = Dam:GetDamage() >= (counter and 8 or 12)
			elseif bodyHit then
				org.painadd = org.painadd + Dam:GetDamage() * 1.1
				org.immobilization = math.min((org.immobilization or 0) + Dam:GetDamage() * 0.2, 15)
				if side_attack then org.o2.curregen = math.max((org.o2.curregen or 0) - 1, 0) end
			elseif hitgroup == HITGROUP_LEFTARM or hitgroup == HITGROUP_RIGHTARM then
				org.painadd = org.painadd + Dam:GetDamage()
				org.immobilization = math.min((org.immobilization or 0) + Dam:GetDamage() * 0.15, 12)
			end
			if hitStun then hg.LightStunPlayer(Ent, 0.35) end
			if hg.StyleEvent then
				if hitStun then hg.StyleEvent(owner, "knockout", "KNOCKOUT", 90) end
				if counter then hg.StyleEvent(owner, "counter", "COUNTER", 60) end
			end
		end

		if side_attack and Ent:IsPlayer() and Ent.organism and Ent.organism.input_list and (trace.HitGroup == HITGROUP_CHEST or trace.HitGroup == HITGROUP_STOMACH) then
			local localHit = Ent:WorldToLocal(HitPos)
			local organDmg = math.Clamp(DamageAmt * Mul / 75, 0.03, 0.16)
			if math.abs(localHit.y) > 3 then
				Ent.organism.input_list.liver(Ent.organism, nil, organDmg, Dam)
			else
				Ent.organism.input_list.stomach(Ent.organism, nil, organDmg * 0.75, Dam)
			end
		end

		if glass and Ent:Health() <= 0 then
			hg.organism.AddWoundManual(owner, math.Rand(50,75) * 0.5, vector_origin, AngleRand(), owner:LookupBone("ValveBiped.Bip01_"..(rand and "R" or "L").."_Hand"), CurTime())
		end

		local Phys = Ent:IsPlayer() and Ent:GetPhysicsObject() or Ent:GetPhysicsObjectNum(physbone or 0)

		if Ent:IsPlayer() then
			Ent:ViewPunch(Angle(math.max((special_attack and -45 or -5) * chargeForce, -60), 0, 0))
		end

		if IsValid(Phys) then
			if Ent:IsPlayer() then
				Ent:SetVelocity(AimVec * SelfForce * 1.5 * (owner.organism.superfighter and 2 or 1) * (isZomb and 4 or 1) * (1 + owner.organism.berserk * 5) * chargeForce)
			end
			Phys:ApplyForceOffset(AimVec * 5000 * Mul * (isZomb and 3 or 1) * chargeForce, HitPos)
			if not IsValid(owner.FakeRagdoll) then owner:SetVelocity(AimVec * SelfForce * .8 * (owner.organism.superfighter and 2 or 1) * (isZomb and 2 or 1) * (1 + owner.organism.berserk / 10)) end
		end
	end

	if SERVER then
		if not trace.Hit then
			self:SetNextPrimaryFire(math.max(self:GetNextPrimaryFire(), CurTime() + 0.25))
		end
		if owner.organism and owner.organism.stamina then
			owner.organism.stamina.subadd = (owner.organism.stamina.subadd or 0) + 1.5
		end
	end

	owner:LagCompensation(false)
end

heldents = heldents or {}

function hg.RemoveCarryEnt2(ent)
	heldents[ent] = nil

	ent.rememberedang = nil
	ent.oldaddang = nil
	ent.addang = nil

	if IsValid(ent) then
		if ent:GetCustomCollisionCheck() then
			--ent:SetCustomCollisionCheck(false)
			--ent:CollisionRulesChanged()
		end
	end

	ent:RemoveCallOnRemove("removenasral")
end

function hg.SetCarryEnt2(ply, ent, bone, mass, carrypos, targetpos, targetang, dist)
	if not IsValid(ent) then
		local ent2 = ply:GetNetVar("carryent2")

		if IsValid(ent2) then
			hg.RemoveCarryEnt2(ent2)
		end

		ply:SetNetVar("carryent2",nil)
		ply:SetNetVar("carrybone2",nil)
		ply:SetNetVar("carrymass2",nil)
		ply:SetNetVar("carrypos2",nil)
	else
		if not heldents[ent:EntIndex()] then
			local physnum = ent:TranslateBoneToPhysBone(bone)
			local phys = bone ~= -1 and ent:GetPhysicsObjectNum(physnum) or ent:GetPhysicsObject()

			ent:CallOnRemove("removenasral",function()
				ply:SetNetVar("carryent2",nil)
				ply:SetNetVar("carrybone2",nil)
				ply:SetNetVar("carrymass2",nil)
				ply:SetNetVar("carrypos2",nil)
			end)

			ent.rememberedang = nil
			ent.oldaddang = nil
			ent.addang = nil

			ply:SetNetVar("carryent2", ent)
			ply:SetNetVar("carrybone2", physnum)
			ply:SetNetVar("carrymass2", mass)
			ply:SetNetVar("carrypos2", carrypos)

			if not ent:GetCustomCollisionCheck() then
				ent:SetCustomCollisionCheck(true)
				ent:CollisionRulesChanged()
			end

			local dist = dist or phys:GetPos():Distance(ply:EyePos())

			local targetpos, _ = WorldToLocal(targetpos or (ply:GetAimVector() * dist + ply:EyeAngles():Up() * 10 + ply:GetShootPos()), angle_zero, ply:EyePos(), ply:EyeAngles())

			local ang = ply:EyeAngles()
			ang[3] = 0
			local _, targetang = WorldToLocal(vector_origin, targetang or phys:GetAngles(), vector_origin, ang)

			heldents[ent:EntIndex()] = {ent, ply, dist, targetpos, bone ~= -1 and physnum or 0, carrypos, targetang}
		end
	end
end

function SWEP:Reload()
	if not IsFirstTimePredicted() then return end

	if IsValid(self:GetOwner().FakeRagdoll) then return end

	if self:GetOwner().PlayerClassName ~= "headcrabzombie" then
		self:SetFists(false)
		self:SetBlocking(false)
	end

	local ent = self:GetCarrying()

	if SERVER then
		local target,_ = WorldToLocal(self:GetOwner():GetAimVector() * (self.CarryDist or 50) + self:GetOwner():GetShootPos(),angle_zero,self:GetOwner():EyePos(),self:GetOwner():EyeAngles())

		if IsValid(ent) then
			local owner = self:GetOwner()
			local bon = self.CarryEnt:TranslatePhysBoneToBone(self.CarryBone)
			local bone = self.CarryEnt:GetBoneName(bon)
			local phys = self.CarryEnt:GetPhysicsObjectNum(self.CarryBone)

			if ((bone ~= "ValveBiped.Bip01_L_Hand") and (bone  ~= "ValveBiped.Bip01_R_Hand") and (bone ~= "ValveBiped.Bip01_Head1")) then
				if not heldents[ent:EntIndex()] then
					hg.SetCarryEnt2(owner, ent, bon, phys:GetMass(), self.CarryPos, owner:GetAimVector() * (self.CarryDist or 50) + owner:GetShootPos())
				else
					--hg.SetCarryEnt2(owner)
				end
			end

			--self:SetCarrying()
		end
	end
end

if SERVER then
	local angZero = Angle(0, 0, 0)
	hook.Add("Think", "held-entities", function()
		heldents = heldents or {}
		for i, tbl in pairs(heldents) do
			if not tbl or not IsValid(tbl[1]) then
				if IsValid(tbl[2]) then
					hg.SetCarryEnt2(tbl[2])
				end
				heldents[i] = nil

				continue
			end

			local ent, ply, dist, target, bone, pos, lang = tbl[1], tbl[2], tbl[3], tbl[4], tbl[5], tbl[6], tbl[7]
			local phys = ent:GetPhysicsObjectNum(bone)

			if not IsValid(phys) or not IsValid(ply) or not IsValid(ent) or not ply:Alive() or (ply:GetGroundEntity() == ent) or (ply:GetEntityInUse() == ent) or IsValid(ply.FakeRagdoll) or ply:KeyPressed(IN_RELOAD) then
				hg.SetCarryEnt2(ply)
				heldents[i] = nil

				continue
			end

			local wep = ply:GetActiveWeapon()
			if wep.GetCarrying and wep:GetCarrying() == ent then continue end

			if ply:KeyDown(IN_USE) then
				if not ent.rememberedang or not ent.oldaddang then
					ent.oldaddang = ent.addang or Angle(0,0,0)
					ent.rememberedang = ply:EyeAngles()
				end

				local _,ang = WorldToLocal(vector_origin, ply:EyeAngles(), vector_origin, ent.rememberedang)
				ent.addang = ang + ent.oldaddang
				ent.addang[1] = math.Clamp(ent.addang[1],-80,80)
				ent.addang[2] = math.Clamp(ent.addang[2],-80,80)
				ent.addang[3] = math.Clamp(ent.addang[3],-80,80)
				ent.rememberedang[1] = math.Clamp(ent.rememberedang[1],ply:EyeAngles()[1] - 40,ply:EyeAngles()[1] + 40)
				ent.rememberedang[2] = math.Clamp(ent.rememberedang[2],ply:EyeAngles()[2] - 40,ply:EyeAngles()[2] + 40)
				ent.rememberedang[3] = math.Clamp(ent.rememberedang[3],ply:EyeAngles()[3] - 40,ply:EyeAngles()[3] + 40)
			else
				ent.oldaddang = ent.addang or Angle(0,0,0)
				ent.rememberedang = ply:EyeAngles()
			end

			local TargetPos = phys:GetPos()
			if ent:IsRagdoll() then
				TargetPos = LocalToWorld(pos, angle_zero, phys:GetPos(), phys:GetAngles())
			else
				TargetPos = ent:LocalToWorld(pos)
			end

			local target,_ = LocalToWorld(target,angle_zero,ply:EyePos(),(ent.rememberedang or ply:EyeAngles()) - (not ply:KeyDown(IN_USE) and ent.addang or ent.oldaddang or angle_zero))
			local vec = target - TargetPos
			local len, mul = vec:Length(), phys:GetMass()

			vec:Normalize()

			if (ply.organism and ply.organism.superfighter) then
				mul = mul * 5
			end

			if (ply.organism and ply:IsBerserk()) then
				mul = mul * (1 + ply.organism.berserk / 5)
			end

			local avec = vec * len * 8 - phys:GetVelocity()

			local Force = avec * mul
			local ForceMagnitude = math.min(Force:Length(), 3000) * (1 / math.max(phys:GetVelocity():Dot(vec) / 25, 1))

			Force = Force:GetNormalized() * ForceMagnitude
			phys:Wake()

			local maxlen = 100 * (ply.organism.superfighter and 2 or 1) * (1 + ply.organism.berserk) * (1 + ply.organism.noradrenaline)
			if len > maxlen then
				hg.SetCarryEnt2(ply)
				heldents[i] = nil

				continue
			end
	
			ent:SetPhysicsAttacker(ply, 15)

			Force = Force:GetNormalized() * ForceMagnitude

			--ply:SetLocalVelocity(ply:GetVelocity() - (avec - velo / 2))

			local ang = (ent.rememberedang or ply:EyeAngles()) - (ent.oldaddang or angle_zero)
			ang[3] = 0
			local _,huy = WorldToLocal(vector_origin,phys:GetAngles(),vector_origin,ang)
			local _,needed_ang = WorldToLocal(vector_origin,lang,vector_origin,huy)

			local vec = Vector(0,0,0)
			vec[3] = needed_ang[2]
			vec[1] = needed_ang[3]
			vec[2] = needed_ang[1]

			if tbl[6] then
				phys:ApplyForceOffset(Force, TargetPos)
			else
				phys:ApplyForceCenter(Force)
			end

			phys:ApplyForceCenter(Vector(0, 0, mul))
			local m2 = 1 / phys:GetMass() * math.min(phys:GetMass(), 5)
			phys:AddAngleVelocity(-phys:GetAngleVelocity() * m2 + vec / 1 * (ent:IsRagdoll() and 1 or 1) * m2)

			if wep.GetCarrying and ply:KeyDown(IN_ATTACK) then
				phys:ApplyForceCenter(ply:GetAimVector() * math.min(5000, phys:GetMass() * 800))
				
				hg.SetCarryEnt2(ply)
				heldents[i] = nil
			end
		end
	end)
end

if SERVER then
	hook.Add( "StartCommand", "tuda-suda-hahaha", function( ply, cmd )
		local whl = cmd:GetMouseWheel()
		if ( whl != 0 ) then
			if IsValid(ply:GetNetVar("carryent2")) then
				local ent = ply:GetNetVar("carryent2")
				local target = heldents[ent:EntIndex()][4]
				local targetLen = target:LengthSqr()

				if (targetLen > 40*40 and whl > 0) or (targetLen < 10 * 10 and whl < 0) then return end
				heldents[ent:EntIndex()][4] = target + target:Angle():Forward() * whl * 2
			end
		end
	end )
end

function SWEP:DoBFSAnimation(anim, time, kind, rate)
	if CLIENT then
		local wm = self:GetWM()
		if not IsValid(wm) then
			self.worldModel = ClientsideModel(self.WorldModel)
			wm = self.worldModel
		end
		if not IsValid(wm) then return end
		wm:SetNoDraw(true)

		local profile = kind and punchProfiles[kind]
		if profile then
			local running = self.punchKeys == profile.keys and CurTime() - self.punchStart < 0.3
			if not running then
				self.punchKeys = profile.keys
				self.punchDur = profile.dur
				self.punchStart = CurTime()
			end
		else
			self.punchKeys = nil
		end

		local seq = wm:LookupSequence(anim)
		if seq < 0 then return end
		wm:SetSequence(seq)
		wm:ResetSequence(seq)
		wm:SetPlaybackRate(1)
		wm:SetCycle(0)
		self.animtime = CurTime() + time
		self.animRate = rate or 1
		self.animName = anim
		self.animStarted = CurTime()
	end
	if SERVER and IsValid(self:GetOwner()) then
		net.Start("play_anim")
		net.WriteEntity(self)
		net.WriteString(anim)
		net.WriteFloat(time)
		net.WriteString(kind or "")
		net.WriteFloat(rate or 1)
		net.SendPVS(self:GetOwner():GetPos())
	end
end

if CLIENT then
	net.Receive("play_anim",function()
		local self = net.ReadEntity()
		local anim = net.ReadString()
		if not IsValid(self) then return end
		local animTime = net.ReadFloat()
		local kind = net.ReadString()
		if kind == "" then kind = nil end
		local rate = net.ReadFloat()
		if self.IsLocal and not self:IsLocal() then
			if not self.DoBFSAnimation then return end
			self:DoBFSAnimation(anim, animTime, kind, rate)
			if anim == "fists_left" or anim == "fists_right" or anim == "fists_uppercut" then
				local owner = self:GetOwner()
				if CLIENT and self.IsLocal and not self:IsLocal() and owner.PlayerClassName == "headcrabzombie" then
					owner:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_GMOD_GESTURE_RANGE_ZOMBIE, true)
				else
					owner:AddVCDSequenceToGestureSlot(GESTURE_SLOT_ATTACK_AND_RELOAD,owner:LookupSequence(anim == "fists_right" and "range_fists_r" or "range_fists_l"),0,true)
				end
			end
		else
			if self.animName == anim and math.abs((self.animRate or 1) - rate) < 0.01 and CurTime() - (self.animStarted or 0) < 0.3 then return end
			self:DoBFSAnimation(anim, animTime, kind, rate)
		end
	end)
else
	util.AddNetworkString("play_anim")
end

function SWEP:UpdateNextIdle()
	self:SetNextIdle(CurTime() + 0.5)
end

function SWEP:IsEntSoft(ent)
	return ent:IsNPC() or ent:IsPlayer() or hg.RagdollOwner(ent) or ent:IsRagdoll()
end

hook.Add("ShouldCollide","CustomCollisions",function(ent1,ent2)
	if !IsValid(ent1) or !IsValid(ent2) then return end

	if ent2:IsPlayer() and ent1:IsRagdoll() then
		if (IsValid(ent2:GetNetVar("carryent")) and ent2:GetNetVar("carryent") == ent1) or (IsValid(ent2:GetNetVar("carryent2")) and ent2:GetNetVar("carryent2") == ent1) then
			return false
		end
	end
end)

function SWEP:Animation()
	local owner = self:GetOwner()

	if IsValid(owner.FakeRagdoll) then return end

	if owner:GetNetVar("handcuffed",false) then
	end

	if SERVER then
		if not self:GetBlocking() and self:GetFists() then
		end
	end

	if CLIENT and LocalPlayer() != self:GetOwner() then return end
	if SERVER then return end
	if CLIENT and GetViewEntity() != LocalPlayer() then return end
end

function SWEP:Holster( wep )
	if not IsFirstTimePredicted() then return true end
	local owner = self:GetOwner()

	if owner:GetNetVar("handcuffed",false) then return false end

	if owner.PlayerClassName == "headcrabzombie" then
		return false
	end

	if SERVER then
		owner:SetNetVar("choking", nil)
		if self.grabTarget then self:StopGrab() end
	end

	return true
end

-- hook.Add("IKPoleRightArm", "HandsPoles", function(ply, ent)
-- 	local wep = ply.GetActiveWeapon and ply:GetActiveWeapon() or false
-- 	if wep and IsValid(wep) then
-- 		local mdl = wep.GetWM and IsValid(wep:GetWM()) and wep:GetWM() or false
-- 		if mdl then
-- 			local rh = mdl:LookupBone("ValveBiped.Bip01_R_Forearm")
-- 			if not rh then return end
-- 			local rhmat = mdl:GetBoneMatrix(rh)
-- 			if rhmat then
-- 				return rhmat:GetTranslation()
-- 			end
-- 		end
-- 	end
-- end)

-- hook.Add("IKPoleLeftArm", "HandsPoles", function(ply, ent)
-- 	local wep = ply.GetActiveWeapon and ply:GetActiveWeapon() or false
-- 	if wep and IsValid(wep) then
-- 		local mdl = wep.GetWM and IsValid(wep:GetWM()) and wep:GetWM() or false
-- 		if mdl then
-- 			local lh = mdl:LookupBone("ValveBiped.Bip01_L_Forearm")
-- 			if not lh then return end
-- 			local lhmat = mdl:GetBoneMatrix(lh)
-- 			if lhmat then
-- 				return lhmat:GetTranslation()
-- 			end
-- 		end
-- 	end
-- end)
