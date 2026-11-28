-- "addons\\loop\\lua\\homigrad\\fake\\cl_fake.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
 
local att, ent, oldEntView
follow = follow or nil
local vecZero, vecFull, angZero = Vector(0, 0, 0), Vector(1, 1, 1), Angle(0, 0, 0)
local vecPochtiZero = Vector(0.1, 0.1, 0.1)
local view = {}
local math_Clamp = math.Clamp
local ang
local att_Ang, ot
local angEye = Angle(0, 0, 0)
local firstPerson

local deathLocalAng = Angle(0, 0, 0)

local angle

local hg_coolcamera = ConVarExists("hg_coolcamera") and GetConVar("hg_coolcamera") or CreateConVar("hg_coolcamera", 0, FCVAR_ARCHIVE + FCVAR_REPLICATED, "Cool camera movement", 0, 1)
local hg_coolcameralerpmult = ConVarExists("hg_coolcameralerpmult") and GetConVar("hg_coolcameralerpmult") or CreateConVar("hg_coolcameralerpmult", 1, FCVAR_ARCHIVE + FCVAR_REPLICATED, "Cool camera movement lerp multiplier", 0, 5)
function GetCoolCameraBool()
	return hg_coolcamera:GetBool() and !lply:InVehicle() and lply:Alive()
end
local vpangs

print("pisun")
print("raidel pidoas")

hook.Add("CreateMove", "asdasdas22", function(cmd)
	if hg.InGame() or !GetCoolCameraBool() then return end

	hook.Run("InputMouseApply", cmd, 0, 0, (realanglelerp or Angle()) + (vpangs or Angle()))
end)

local diff = Angle()
hook.Add("InputMouseApply", "fakeCameraAngles", function(cmd, x, y, angle)
	local tbl = {}
	local cc = GetCoolCameraBool()
	if cc then
		realanglelerp = realanglelerp or angle
		vpangs = GetViewPunchAngles2() * 1 + GetViewPunchAngles() * 1 + GetViewPunchAngles3() * 1 + GetViewPunchAngles4() * 1
		diff = diff + realanglelerp + vpangs - angle
		diff.r = 0
		realangle = realangle and (realangle - diff) or angle
		realangle:Normalize()
		angle = realangle
	end
	
	tbl.cmd = cmd
	tbl.x = x
	tbl.y = y
	tbl.angle = angle
	
	if cc then
		tbl.angle = realangle
	end

	hook.Run("HG.InputMouseApply", tbl)

	if !lply:Alive() then
		tbl.angle.r = 0
	end

	cmd = tbl.cmd
	x = tbl.x
	y = tbl.y
	angle = tbl.angle
	
	if cc then
		realangle = tbl.angle
	end

	if not tbl.override_angle then
		angle.pitch = math.Clamp(angle.pitch + y / 50, -89, 89)
		angle.yaw = angle.yaw - x / 50
	end

	if cc then
		realanglelerp = LerpAngleFT(0.09 * (hg_coolcameralerpmult:GetFloat() or 1), realanglelerp, realangle)
		angle = realanglelerp + vpangs
		if !IsValid(lply.FakeRagdoll) then angle[1] = math.Clamp(angle[1], -89, 89) end
		realangle = realangle + diff
		diff = LerpAngleFT(0.02 / game.GetTimeScale(), diff, angle_zero)
		cmd:SetViewAngles(angle)
	else
		cmd:SetViewAngles(angle)
	end
	
	lply.fakeangles = angle

	return true
end)

local turned = false
local anglesadd = Angle()
local oldangs = Angle()
local lerpedq = Quaternion()
local hg_newfakecam = ConVarExists("hg_newfakecam") and GetConVar("hg_newfakecam") or CreateConVar("hg_newfakecam", 0, FCVAR_ARCHIVE, "New camera rotate", 0, 1)
local rollang = 0
local ctime
local vecUpX, vecUpY, vecUpZ = Vector(1, 0, 0), Vector(0, 1, 0), Vector(0, 0, 1)
hook.Add("HG.InputMouseApply", "fakeCameraAngles2", function(tbl)
	if IsValid(follow) and ctime != CurTime() then
		ctime = CurTime()

		hook.Run("ViewpunchThink", tbl)
	end

	local cmd = tbl.cmd
	local x = tbl.x
	local y = tbl.y
	local angle = tbl.angle

	local wep = lply:GetActiveWeapon()

	local consmul = 1 - hg.CalculateConsciousnessMul()

	if (wep.weight or wep.visualweight) and ((wep.weight and wep.weight > 0 or wep.visualweight and wep.visualweight > 0) or lply.organism.larmamputated or consmul > 0.3) then
		ViewPunch3(Angle(-y / 50 / 16, x / 50 / 16, 0) * math.min(((wep.visualweight ~= nil and wep.visualweight > 0) and wep.visualweight) or wep.weight, 10) / 3 / (1 - consmul * 0.5) * (lply.organism.larmamputated and 4 or 1) * (lply.organism.rarmamputated and 2 or 1))
	end

	ViewPunch4(Angle(y / 50 / 16, -x / 50 / 16, -x / 50 / 1) * 0.1)

	if !IsValid(lply) or !lply:Alive() then return end

	if lply.lean and math.abs(lply.lean) < 0.01 then
		oldlean = 0
		lean_lerp = 0
	end

	--[[local follow
	if not lply:OnGround() and lply:GetMoveType() ~= MOVETYPE_NOCLIP then
		follow = follow or lply
	end]]

	if lply:InVehicle() and not IsValid(follow) and !(hg.NoCameraInCar(lply:GetVehicle()) or hg.NoFakeInCar(lply:GetVehicle())) then
		tbl.override_angle = true
		tbl.angle = angle_zero
		return true
	end

	if !IsValid(follow) then
		tbl.angle.roll = lean_lerp * 10
		
		return
	end

	local att = follow:GetAttachment(follow:LookupAttachment("eyes"))
	if not att or not istable(att) then return end
	local att_Ang = att.Ang
	local vel = follow:GetVelocity()
	local huy = vel:Dot(angle:Right()) / 1500

	angle.roll = angle.roll
	angle.roll = math.NormalizeAngle(angle.roll)
	local adda = 1--math.Clamp((0.7 - math.abs(angle.roll / 90)), 0, 1) * math.Clamp((0.7 - math.abs(angle.pitch / 90)), 0, 1)
	
	local angle2 = -(-angle)
	rollang = follow == lply.OldRagdoll and 0 or rollang
	angle2.roll = rollang
	
	if GetGlobalBool("hg_shitty_fake", true) and math.abs(math.AngleDifference(rollang, angle.roll)) < 60 then
		angle = LerpAngleFT(follow == lply.OldRagdoll and 0.1 or 0.01, angle, angle2)--math.Approach(angle.roll, rollang, adda * ftlerped * 80)
	end

	local fucke = false--!hg_newfakecam:GetBool()
	local oldroll = angle.roll
	angle.roll = fucke and 0 or angle.roll - (tbl.vpangle and tbl.vpangle.roll or 0)

	rollang = rollang + lean_lerp * 0.5

	local q = Quaternion():SetAngle(angle)
    local q_pitch = Quaternion():SetAngleAxis(y / 50, vecUpY)
    local q_yaw = Quaternion():SetAngleAxis(-x / 50, vecUpZ)
    local q_roll = Quaternion():SetAngleAxis(lean_lerp * 0.5 + huy + x / 50 * math.abs(angle.pitch / 90), vecUpX)
	
	q = q * q_pitch * q_yaw * q_roll

	--oldangs = oldangs or q
	--local diffq = -(-q):Invert() * oldangs * 1
	--oldangs = -(-q)
	--if diffq then lerpedq:SLerp(diffq, 0.1) end
	
	--q = q * lerpedq

    local newAng = q:Angle() --thank you, Bara :3

	angle.pitch = newAng.p
    angle.yaw = newAng.y
    angle.roll = fucke and oldroll + lean_lerp * 0.5 or newAng.r

	if wep.IsResting and wep:IsResting() then
		angle.roll = math.Clamp(angle.roll, -15, 15)
	end

	if lply:InVehicle() then
		angle.roll = 0
	end
	
	tbl.override_angle = true
	tbl.angle = angle
end)

fakeTimer = fakeTimer or nil
local hg_cshs_fake = CreateConVar("hg_cshs_fake", "0", FCVAR_ARCHIVE, "Toggle C'SHS-like ragdoll camera view", 0, 1)
local hg_firstperson_death = CreateClientConVar("hg_firstperson_death", "0", true, false, "Toggle first-person death camera view", 0, 1)
local hg_firstperson_ragdoll = CreateConVar("hg_firstperson_ragdoll", "0", FCVAR_ARCHIVE, "Toggle first-person ragdoll camera view", 0, 1)
local hg_fov = CreateClientConVar("hg_fov", "70", true, false, "Change first-person field of view", 75, 100)
local hg_gopro = CreateClientConVar("hg_gopro", "0", true, false, "Toggle GoPro-like camera view", 0, 1)
local hg_thirdperson = CreateConVar("hg_thirdperson", "0", FCVAR_REPLICATED, "Toggle third-person camera view", 0, 1)

local k = 0
local wepPosLerp = Vector(0,0,0)
local CalcView
local angleZero = Angle(0,0,0)

local deathlerp = 0
local tblfollow = {}
local lerpasad = 0
local hg_allow_gopro = GetConVar("hg_allow_gopro_pos")

local function headCamPos(ent)
	local bone = ent:LookupBone("ValveBiped.Bip01_Head1")
	local m = bone and ent:GetBoneMatrix(bone)
	if not m then return end
	local ang = m:GetAngles()
	return m:GetTranslation() + ang:Forward() * 4 + ang:Right() * 1
end

CalcView = function(ply, origin, angles, fov, znear, zfar)
	if GetViewEntity() ~= (ply or LocalPlayer()) then return end
	local oldorigin = -(-origin)
	local oldangles = -(-angles)
	fov = hg_fov:GetInt()
	lerpfovadd2 = LerpFT(0.1, lerpfovadd2, zooming and -25 or 0)
	
	if not lply:Alive() then
		fakeTimer = fakeTimer or CurTime() + 30
	end
	
	if not lply:Alive() and follow and ((fakeTimer < CurTime()) or lply:KeyPressed(IN_RELOAD) or lply:KeyPressed(IN_ATTACK) or lply:KeyPressed(IN_ATTACK2)) then
		follow = nil

		return
	end
	
	if not lply:Alive() and not follow then
		return hook.Run("HG_CalcView", ply, origin, angles, fov, znear, zfar)
	end

	if LocalPlayer().lean and math.abs(LocalPlayer().lean) < 0.01 then
		oldlean = 0
		lean_lerp = 0
	end

	angles.roll = (turned and 180 or 0) + lean_lerp * 10

	if ply:InVehicle() then
		local ex = ply:GetAimVector():AngleEx(ply:GetVehicle():GetUp())
		ex[3] = 0
		angles = ex

		if ply:GetVehicle():GetParent().MovePlayerView then
			ply.lockcamera = false
			ply:GetVehicle():GetParent().MovePlayerView = function() end
		end
	end


	if not lply:Alive() and hg.DeathCam and hg.DeathCamAvailable(ply) then return hg.DeathCam(ply,origin,angles,fov,znear,zfar) end

	if not IsValid(ply) then return end
	if not IsValid(follow) then return end
	if not follow:LookupBone("ValveBiped.Bip01_Head1") then return end
	
	local vpang = GetViewPunchAngles2() + GetViewPunchAngles3()
	vpang[3] = 0

	view.fov = GetConVar("hg_fov"):GetInt()
	firstPerson = GetViewEntity() == lply
	
	if not firstPerson then return end

	att = follow:GetAttachment(follow:LookupAttachment("eyes"))
	if not att or not istable(att) then return end
	ang = angles
	ang:Normalize()
	
	att_Ang = att.Ang
	att_Ang:Normalize()
	
	local _, ot = WorldToLocal(vector_origin, ang, vector_origin, att_Ang)
	ot:Normalize()

	ot[2] = math.Clamp(ot[2], -90, 90)
	ot[1] = math.Clamp(ot[1], -90, 90)

	local _, angEye = LocalToWorld(vector_origin, ot, vector_origin, att_Ang)
	angEye:Normalize()
	
	angEye[3] = false--[[!hg_newfakecam:GetBool()]] and (math.Round(ply.fakeangles[3] / 180) * 180) or (ply.fakeangles and ply.fakeangles[3] or 0)
	--angEye = ang
	--angEye = att_Ang

	if ply:InVehicle() then
		angEye = angles
	end

	if ply.organism and ply.organism.otrub then
		angEye = att_Ang
	end

	local cshs_fake = hg_cshs_fake:GetBool() or (ply.organism and ply.organism.otrub) or (!hg.KeyDown(ply, IN_USE) and !ply:InVehicle()) or (follow:GetVelocity():Length() > 350 and !ply:InVehicle())
	
	if IsValid(ply.OldRagdoll) then DrawPlayerRagdoll(follow, ply) end

	local pos = headCamPos(follow) or hg.eye(ply, 10, follow, att_Ang)

	--local dot = ang:Forward():Dot((pos - att.Pos):GetNormalized())
	

	if cshs_fake then
		deathlerp = LerpFT(0.1,deathlerp,not ply.bGetUp and 1 or 0)
		att_Ang:Normalize()
	else
		deathlerp = LerpFT( 0.1, deathlerp, 0 )
	end

	local angdeath = LerpAngle(deathlerp, angEye, att_Ang)
	angEye = angdeath

	view.angles = angEye

	if ply:Alive() then
		deathLocalAng:Set(view.angles)
	end

	hg.cam_things(ply, view, angleZero)
	
	if hg_thirdperson:GetBool() or hg.RagdollCombatInUse(ply) or (fakeTimer and fakeTimer > CurTime()) then
		if hg_firstperson_death:GetBool() then
			deathlerp = LerpFT(0.05,deathlerp,1)
			local angdeath = LerpAngle(deathlerp,deathLocalAng,att_Ang)

			if not follow:GetManipulateBoneScale(follow:LookupBone("ValveBiped.Bip01_Head1")):IsEqualTol(vecZero,0.001) then
				follow:ManipulateBoneScale(follow:LookupBone("ValveBiped.Bip01_Head1"), firstPerson and vecPochtiZero or vecFull )
			end

			view.origin = pos
			view.angles = att_Ang
		else
			if not follow:GetManipulateBoneScale(follow:LookupBone("ValveBiped.Bip01_Head1")):IsEqualTol(vecZero,0.001) then
				follow:ManipulateBoneScale(follow:LookupBone("ValveBiped.Bip01_Head1"),lerpasad > 0.9 and vecFull or vecPochtiZero)
			end

			lerpasad = Lerp(0.1, lerpasad, (IsAimingNoScope(ply) and 0 or 1))

			local ang = ply:EyeAngles()
			
			if !hg_firstperson_ragdoll:GetBool() then
				local tr = {}
				tr.start = pos
				tr.endpos = pos - ang:Forward() * 60 * lerpasad + ang:Right() * 15 * lerpasad
				tr.filter = {ply, follow}
				tr.mask = MASK_SOLID

				view.origin = util.TraceLine(tr).HitPos + ((tr.endpos - tr.start):GetNormalized() * -5) * lerpasad
			else
				view.origin = pos
			end

			view.angles = ang
		end
	else
		view.origin = pos
	end
	
	view.angles:Add(ply:GetViewPunchAngles())
	//view.origin, view.angles = HGAddView(lply, view.origin, view.angles, 0)

	view.angles:Add(-vpang)
	view.angles[3] = view.angles[3] + GetViewPunchAngles4()[3]
	view.angles:RotateAroundAxis(view.angles:Up(),-LookX)
	view.angles:RotateAroundAxis(view.angles:Right(),-LookY)
	view.fov = math.Clamp(hg_fov:GetFloat(),75,100) + lerpfovadd + lerpfovadd2 + (hg.painFov or 0)
	view.znear = 1

	if ply.gettingup and (ply.gettingup + 1 - CurTime()) > 0 then
		local k = 1 - (ply.gettingup + 1 - CurTime())
		local k2 = math.max(k - 0.5, 0) * 2
		//view.origin = LerpVector(k2, view.origin, oldorigin)
		view.angles = LerpAngle(k2, view.angles, oldangles)
	end
	//view.angles = angles

	view = hook.Run("Camera", ply, view.origin, view.angles, view, vector_origin) or view
	
	if GetCoolCameraBool() and !hg_cshs_fake:GetBool() and ply:Alive() then
		local angcool = realangle + GetViewPunchAngles() * 0.2 - vpang
		view.angles = LerpAngle(deathlerp,angcool,deathLocalAng)
		view.angles:RotateAroundAxis(view.angles:Up(),-LookX)
		view.angles:RotateAroundAxis(view.angles:Right(),-LookY)
		view.angles[3] = view.angles[3]
	else
		view.angles = view.angles + GetViewPunchAngles() * 0.2
	end

	local wep = ply:GetActiveWeapon()
	
	k = Lerp(0.1, k, ply:KeyDown(IN_JUMP) and 1 or 0)
	--[[if wep.GetMuzzleAtt then
		wep:WorldModel_Transform()
		wep:DrawAttachments()
	end--]]
	
	if ply.organism and ply.organism.otrub then view.angles = att_Ang end

	if hg_gopro:GetBool() and hg_allow_gopro:GetBool() then
		return GoProCam(follow, origin, angles, fov, znear, zfar)
	end

	hook.Run("PostHGCalcView", ply, view)

	result = hook.Run("PostPostHGCalcView", ply, view)
	if result then
		return result
	end

	return view
end

hg.CalcViewFake = CalcView

local MAX_EDICT_BITS = 13

function net.ReadEntity2()

	local i = net.ReadUInt( MAX_EDICT_BITS )
	if ( !i ) then return end

	return Entity( i ), i

end

--hook.Add("EntityNetworkedVarChanged","huhuhuasd",function()
	
--end)

local hook_Run = hook.Run
local indexes = {}
net.Receive("Player Ragdoll", function()
	--local ply, ragdoll_index = net.ReadEntity(), net.ReadInt(32) --,net_ReadTable()
	local ply, ragdoll, ragdoll_index = net.ReadEntity(), net.ReadEntity2() --,net_ReadTable()
	if not ragdoll_index then return end
	local ragdoll = IsValid(ragdoll) and ragdoll
	--print(ragdoll)

	ply.ragdoll_index = ragdoll_index
end)

hook.Add("NetworkEntityCreated", "HG_GiveRenderOverride", function(ragdoll)
	if ragdoll:GetClass() == "prop_ragdoll" then
		if !IsValid(ragdoll:GetNWEntity("ply")) then
			ragdoll.RenderOverride = function(self, flags)
				if not IsValid(self) or self:IsDormant() then return end
				if not self:GetBonePosition(1) or self:GetBonePosition(1):IsEqualTol(self:GetPos(), 0.01) then return end
				if not self:GetNWString("PlayerName") then return end
				local ply = self:GetNWEntity("ply")
				local ply = (IsValid(ply) and ply:IsPlayer() and ply:Alive() and ply.FakeRagdoll == self) and ply or self
				
				hg.renderOverride(ply, self, flags)
			end
		end

		for _, v in ipairs(ents.FindInSphere(ragdoll:GetPos(),16)) do
			if IsValid(v) and v:IsPlayer() and v:GetModel() == ragdoll:GetModel() then
				--ragdoll:SetNWString("PlayerName", v:Name())
				ragdoll:SetNWVector("PlayerColor", v:GetPlayerColor())
				if hg.CopyAccessoryColor then hg.CopyAccessoryColor(v, ragdoll) end
				ragdoll.PredictedAccessories = v:GetNetVar("Accessories","none")
				ragdoll.PredictedArmor = v:GetNetVar("Armor",{})
				ragdoll.PredictedHideArmorRender = v:GetNetVar("HideArmorRender", false)

				hook.Run("RagdollPerdiction",ragdoll,v)
				break
			end
		end
	end
end)
--h
hook.Add("RagdollEntityCreated", "RagdollFinder", function(ply, ent, key)
	if not IsValid(ply) then return end
	--print(ply)
	local oldrag = ply.FakeRagdoll
	ply.bGetUp = false
	
	if IsValid(ent) then
		ent.RenderOverride = function(self, flags)
			if not IsValid(self) or self:IsDormant() then return end
			if not self:GetBonePosition(1) or self:GetBonePosition(1):IsEqualTol(self:GetPos(), 0.01) then return end
			local ply = (IsValid(ply) and ply:IsPlayer() and ply:Alive() and ply.FakeRagdoll == self) and ply or self
			
			hg.renderOverride(ply, self, flags)
		end
	end
	
	ply.FakeRagdoll = (key == "FakeRagdoll" and ent or ply.FakeRagdoll)-- or (key == "RagdollDeath" and IsValid(ply.FakeRagdoll) and ply.FakeRagdoll or ent)
	
	if key == "RagdollDeath" and ply == LocalPlayer() then
		ply.FakeRagdoll = IsValid(ply.FakeRagdoll) and ply.FakeRagdoll or ent
	end

	--if key == "RagdollDeath" then ply.FakeRagdoll = nil return end

	--ply:SetNWEntity("FakeRagdoll", ent)
	--if not IsValid(oldrag) then oldrag = ent end
	hook.Run("ServerRagdollTransferDecals", ply, ent)

	 

	local ragdoll = ply.FakeRagdoll
	
	ragdoll = IsValid(ragdoll) and ragdoll
	
	if ply == lply then
		follow = ragdoll

		if follow and hg.IsChanged(follow,1,tblfollow) then
			if IsValid(tblfollow[1]) then
				//tblfollow[1]:ManipulateBoneScale(tblfollow[1]:LookupBone("ValveBiped.Bip01_Head1"),vecFull)
			elseif IsValid(follow) and not follow:GetManipulateBoneScale(follow:LookupBone("ValveBiped.Bip01_Head1")):IsEqualTol(vecZero,0.001) then
				//follow:ManipulateBoneScale(follow:LookupBone("ValveBiped.Bip01_Head1"),vecPochtiZero)
			end

			tblfollow[1] = follow
		end
	end

	if ragdoll then
		--ragdoll:SetPredictable(true)--causes ragdoll to shake bruh lol
		ragdoll.ply = ply
		ragdoll.organism = ply.organism

		hg.ragdolls[#hg.ragdolls + 1] = ragdoll
		
		ragdoll:CallOnRemove("RagdollRemove",function()
			hook.Run("RagdollRemove",ply,ragdoll)
		end)

		//ply.FakeRagdollOld = nil

		ply.FakeRagdoll = ragdoll
		hook_Run("Fake", ply, ragdoll)
	else
		if IsValid(ply.FakeRagdoll) then
			ply.fakecd = CurTime() + 2
		end

		if IsValid(ply) then ply:SetNoDraw(false) end
		ply:SetRenderMode(RENDERMODE_NORMAL)
		
		oldrag.ply = nil
		//ply.FakeRagdollOld = oldrag

		ply.FakeRagdoll = nil

		hook_Run("FakeUp", ply, ragdoll)
	end
	
	--if IsValid(ply) and ply.BoneScaleChange then ply:BoneScaleChange() end

	ply.ragdollindex = nil
end)

local vec123 = Vector(0,0,0)
local entityMeta = FindMetaTable("Entity")

function entityMeta:GetPlayerColor()
	return self:GetNWVector("PlayerColor",vec123)
end

function entityMeta:GetPlayerName()
	return self:GetNWString("PlayerName","")
end

local playerMeta = FindMetaTable("Player")

function playerMeta:GetPlayerViewEntity()
	return (IsValid(self:GetNWEntity("spect")) and self:GetNWEntity("spect")) or (IsValid(self.FakeRagdoll) and self.FakeRagdoll) or self
end

function playerMeta:GetPlayerName()
	return self:GetNWString("PlayerName","")
end

function playerMeta:IsFirstPerson()
	if IsValid(self:GetNWEntity("spect",NULL)) then
		return self:GetNWInt("viewmode",viewmode or 1) == 1
	else
		return (GetViewEntity() == self)
	end
end

local ents_FindByClass = ents.FindByClass
local player_GetAll = player.GetAll
function playerMeta:BoneScaleChange()
	do return end
	local firstPerson = LocalPlayer():IsFirstPerson()
	local viewEnt = LocalPlayer():GetPlayerViewEntity()
	
	for i,ent in ipairs(ents_FindByClass("prop_ragdoll")) do
		if not ent:LookupBone("ValveBiped.Bip01_Head1") then continue end
		if ent:GetManipulateBoneScale(ent:LookupBone("ValveBiped.Bip01_Head1")) == vector_origin then continue end
		--if not hg.RagdollOwner(ent) then continue end
		if ent == viewEnt then
			ent:ManipulateBoneScale(ent:LookupBone("ValveBiped.Bip01_Head1"),firstPerson and vecPochtiZero or vecFull)
		else
			ent:ManipulateBoneScale(ent:LookupBone("ValveBiped.Bip01_Head1"),vecFull)
		end
	end

	for i,ent in ipairs(player_GetAll()) do
		if not ent:LookupBone("ValveBiped.Bip01_Head1") then continue end
		if ent:GetManipulateBoneScale(ent:LookupBone("ValveBiped.Bip01_Head1")) == vector_origin then continue end
		if ent == viewEnt then
			ent:ManipulateBoneScale(ent:LookupBone("ValveBiped.Bip01_Head1"),firstPerson and vecPochtiZero or vecFull)
		else
			ent:ManipulateBoneScale(ent:LookupBone("ValveBiped.Bip01_Head1"),vecFull)
		end
	end
end

hook.Add("PostCleanupMap","wtfdude",function()
	LocalPlayer():BoneScaleChange()
end)

local function funcrag(ply, name, oldval, ragdoll)
	--ragdoll = IsValid(ragdoll) and ragdoll or IsValid(ply:GetNWEntity("FakeRagdoll")) and ply:GetNWEntity("FakeRagdoll") or ply:GetNWEntity("RagdollDeath")
	--if ply.onetime then return end
	--ply.onetime = true
	pcall(hook.Run, "RagdollEntityCreated", ply, ragdoll, name)
	--ply.onetime = false
end

hook.Add("PlayerInitialSpawn","asdfgacke",function(ply)
	ply:SetNWVarProxy("RagdollDeath",funcrag)
	ply:SetNWVarProxy("FakeRagdoll", funcrag)
end)

hook.Add("NetworkEntityCreated","HG_FakeRagdollProxies",function(ent)
	if not ent:IsPlayer() then return end
	ent:SetNWVarProxy("RagdollDeath",funcrag)
	ent:SetNWVarProxy("FakeRagdoll", funcrag)
end)

hook.Add("InitPostEntity","fuckyou",function()
	for i,ply in ipairs(player.GetAll()) do
		ply:SetNWVarProxy("RagdollDeath",funcrag)
		ply:SetNWVarProxy("FakeRagdoll", funcrag)
	end
end)

hook.Add("Player Getup", "Fake", function(ply)
	if ply == lply then
		ply.bGetUp = true
		fakeTimer = nil
	end

	ply:SetNWVarProxy("RagdollDeath", funcrag)
	ply:SetNWVarProxy("FakeRagdoll", funcrag)
end)

function hg.RagdollOwner(ragdoll)
	if not IsValid(ragdoll) then return end
	local ply = ragdoll:GetNWEntity("ply")
	return IsValid(ply) and ply:GetNWEntity("FakeRagdoll") == ragdoll and ply
end

hook.Add("Player_Death", "Fake", function(ply)		
	if ply != lply then return end
	
	fakeTimer = CurTime() + 5

	hg.override[ply] = nil

	-- timer.Simple(0.5 * math.max(ply:Ping() / 30,1),function()
	-- 	//ply:BoneScaleChange()
	-- end)
end)

function hg.GetCurrentCharacter(ply)
	if not IsValid(ply) then return end

	local rag = IsValid(ply.FakeRagdoll) and ply.FakeRagdoll or IsValid(ply:GetNWEntity("FakeRagdoll", NULL)) and ply:GetNWEntity("FakeRagdoll", NULL)
	return (IsValid(rag) and rag) or ply
end

hook.Add("Player Spawn", "fuckingremoveragdoll", function(ply)
	local ragdoll = ply:GetNWEntity("FakeRagdoll")
	
	if IsValid(ragdoll) then
		ragdoll:SetNWEntity("ply", NULL)
		ragdoll:ManipulateBoneScale(ragdoll:LookupBone("ValveBiped.Bip01_Head1"), Vector(1, 1, 1))
	end
	--FUCKING SHIT
	if IsValid(ply.FakeRagdoll) then
		ply.FakeRagdoll.ply = nil
		ply.FakeRagdoll = nil
	end
	
	if ply == lply then
		fakeTimer = nil
		follow = nil
	end

	ply:SetNWEntity("FakeRagdoll", NULL)
	ply:SetNWEntity("RagdollDeath", NULL)
end)

local override = {}
hg.override = override
net.Receive("Override Spawn", function() override[net.ReadEntity()] = true end)
hook.Add("Player Spawn", "!Override", function(ply)
	if override[ply] then
		override[ply] = nil
		return false
	end
end)

hook.Add("Player Spawn", "zOverride", function(ply)
	if override[ply] then
		override[ply] = nil
		return false
	end
end)

hook.Add("PlayerFootstep", "CustomFootstep", function(ply) if IsValid(ply.FakeRagdoll) then return true end end)

hook.Add("EntityRemoved", "ragdollmodelsnatchinstance", function(ent)
	if IsValid(ent.ply) then
		ent.ply:SnatchModelInstance(ent)
	end
end)

hook.Add("ServerRagdollTransferDecals","raghuy", function(ent, rag)
    if IsValid(ent) && IsValid(rag) && !rag.DecalTransferDone then
        rag:SnatchModelInstance( ent )
        rag.DecalTransferDone = true
    end
end)


hook.Add("OnEntityCreated", "TryCopyAppearanceNow", function( ent )
	--if not ent:IsRagdoll() then return end
	--for k,ply in ipairs(ents.FindInSphere(ent:GetPos(),15)) do
	--	if ply:IsPlayer() then
	--		ent:SetPlayerColor(ply:GetPlayerColor())
	--		local copy = duplicator.CopyEntTable(ply)
	--		duplicator.DoGeneric(ent,copy)
--
	--		ent:SetNWString("PlayerName",ply:Name())
	--		--ent:SetNWVector("PlayerColor",ply:GetPlayerColor())
	--		ent:SetNetVar("Armor", ply:GetNetVar("Armor",{}))
	--		ent:SetNetVar("Accessories", ply:GetNetVar("Accessories","none"))
	--	end
	--end
end)
local sphereRadius = 12
hook.Add("Move","PushAwayRagdolls",function(ply)
	do return end
	if not ply:Alive() and not hg.GetCurrentCharacter(ply):IsPlayer() then return end
	local playerPos = ply:GetPos()
    local sphereCenter = playerPos
    local entities = ents.FindInSphere(sphereCenter, sphereRadius)
    for _, ent in ipairs(entities) do
		if not ent:IsRagdoll() then continue end
		ent.pushCooldown = ent.pushCooldown or 0
		if ent.pushCooldown < CurTime() then
			if ply:GetVelocity():Length() > 200 then
				ViewPunch(Angle(15,math.random(-1,1),0))
			end
		end
		ent.pushCooldown = CurTime() + 0.1
    end
end)

local qteCol = {
	bg = Color(10, 10, 10, 165),
	border = Color(255, 255, 255, 90),
	tile = Color(255, 255, 255, 14),
	tileBorder = Color(255, 255, 255, 30),
	text = Color(255, 255, 255, 245),
	muted = Color(255, 255, 255, 170),
	accent = Color(255, 255, 255, 235),
	onAccent = Color(12, 12, 12, 255),
	hatch = Color(255, 255, 255, 7),
	zone = Color(255, 255, 255, 45),
}

local function qteFonts()
	surface.CreateFont("HGQTE_Title", {font = "Manrope", size = ScreenScaleH(9), weight = 800, extended = true})
	surface.CreateFont("HGQTE_Sub", {font = "Manrope", size = ScreenScaleH(5.5), weight = 600, extended = true})
	surface.CreateFont("HGQTE_Key", {font = "Manrope", size = ScreenScaleH(6.5), weight = 800, extended = true})
end
qteFonts()
hook.Add("OnScreenSizeChanged", "HGQTE_Fonts", qteFonts)

local qteBlur = Material("pp/blurscreen")

local function qtePotato()
	local cvar = hg.ConVars and hg.ConVars.potatopc
	return cvar and cvar:GetBool()
end

local function qteScissor(x, y, w, h)
	render.SetScissorRect(math.floor(x), math.floor(y), math.ceil(x + w), math.ceil(y + h), true)
end

local function qteBrackets(x, y, w, h, col)
	local len = ScreenScaleH(4)
	local thick = math.max(ScreenScaleH(0.8), 2)
	local off = ScreenScaleH(1.5)
	local l, t, r, b = x - off, y - off, x + w + off, y + h + off
	surface.SetDrawColor(col)
	surface.DrawRect(l, t, len, thick)
	surface.DrawRect(l, t, thick, len)
	surface.DrawRect(r - len, t, len, thick)
	surface.DrawRect(r - thick, t, thick, len)
	surface.DrawRect(l, b - thick, len, thick)
	surface.DrawRect(l, b - len, thick, len)
	surface.DrawRect(r - len, b - thick, len, thick)
	surface.DrawRect(r - thick, b - len, thick, len)
end

local function qteBox(x, y, w, h)
	if not qtePotato() then
		qteScissor(x, y, w, h)
		surface.SetMaterial(qteBlur)
		surface.SetDrawColor(255, 255, 255, 255)
		for i = 1, 3 do
			qteBlur:SetFloat("$blur", i * 2)
			qteBlur:Recompute()
			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
		end
		render.SetScissorRect(0, 0, 0, 0, false)
	end

	surface.SetDrawColor(qteCol.bg)
	surface.DrawRect(x, y, w, h)

	qteScissor(x, y, w, h)
	surface.SetDrawColor(qteCol.hatch)
	local step = math.max(ScreenScaleH(6), 4)
	for o = -h, w, step do
		surface.DrawLine(x + o, y + h, x + o + h, y)
	end
	render.SetScissorRect(0, 0, 0, 0, false)

	surface.SetDrawColor(qteCol.border)
	surface.DrawOutlinedRect(x, y, w, h, 1)
	qteBrackets(x, y, w, h, qteCol.accent)
end

local function qteHeader(x, y, title, sub)
	local barH = ScreenScaleH(13)
	surface.SetDrawColor(qteCol.accent)
	surface.DrawRect(x, y, ScreenScaleH(2), barH)
	local tx = x + ScreenScaleH(6)
	draw.SimpleText(title, "HGQTE_Title", tx, y - ScreenScaleH(1.5), qteCol.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	if sub then draw.SimpleText(sub, "HGQTE_Sub", tx, y + barH, qteCol.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM) end
	return barH
end

local function qteCross(x, y, s, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawTexturedRectRotated(x, y, s, math.max(2, s / 7), 45)
	surface.DrawTexturedRectRotated(x, y, s, math.max(2, s / 7), -45)
end

local function qteKeySize(text)
	surface.SetFont("HGQTE_Key")
	local tw, th = surface.GetTextSize(text)
	local pad = ScreenScaleH(3)
	return math.max(tw + pad * 2, th + pad), th + pad
end

local function qteKey(text, cx, cy, active, hit, miss)
	local w, h = qteKeySize(text)
	local s = 1 + (hit or 0) * 0.18
	w, h = w * s, h * s
	local x, y = cx - w / 2, cy - h / 2

	if active or (hit or 0) > 0 then
		surface.SetDrawColor(qteCol.accent)
		surface.DrawRect(x, y, w, h)
		draw.SimpleText(text, "HGQTE_Key", cx, cy, qteCol.onAccent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		surface.SetDrawColor(qteCol.tile)
		surface.DrawRect(x, y, w, h)
		surface.SetDrawColor(qteCol.tileBorder)
		surface.DrawOutlinedRect(x, y, w, h, 1)
		draw.SimpleText(text, "HGQTE_Key", cx, cy, qteCol.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	if miss then qteCross(cx, cy, h * 1.1, qteCol.accent) end
end

local function qteTrack(x, y, w, h, frac)
	surface.SetDrawColor(qteCol.tile)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(qteCol.tileBorder)
	surface.DrawOutlinedRect(x, y, w, h, 1)
	if frac > 0.005 then
		surface.SetDrawColor(qteCol.accent)
		surface.DrawRect(x, y, w * frac, h)
	end
end

local function qteOpen(t0)
	return math.ease.OutCubic(math.Clamp((CurTime() - t0) / 0.25, 0, 1))
end

local qteToast = { text = "", sub = nil, start = -10, dur = 0.9 }

local function qteShowResult(text, sub)
	qteToast.text, qteToast.sub, qteToast.start = text, sub, CurTime()
end

local function qteDrawToast()
	local el = CurTime() - qteToast.start
	if el > qteToast.dur then return end

	local a = math.min(el / 0.12, 1) * math.Clamp((qteToast.dur - el) / 0.3, 0, 1)
	local cx = ScrW() / 2
	local y = ScrH() * 0.62 - (1 - math.ease.OutCubic(math.min(el / 0.2, 1))) * ScreenScaleH(4)

	surface.SetAlphaMultiplier(a)
	draw.SimpleText(qteToast.text, "HGQTE_Title", cx, y, qteCol.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	if qteToast.sub then
		draw.SimpleText(qteToast.sub, "HGQTE_Sub", cx, y + ScreenScaleH(8), qteCol.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	surface.SetAlphaMultiplier(1)
end

local chokeShown, chokeOpenT = 0, 0
local chokeHit = { [IN_MOVELEFT] = 0, [IN_MOVERIGHT] = 0 }
local chokeMiss = { [IN_MOVELEFT] = 0, [IN_MOVERIGHT] = 0 }

net.Receive("hg_choke_struggle", function()
	local kind = net.ReadUInt(2)
	local key = net.ReadBool() and IN_MOVERIGHT or IN_MOVELEFT
	local progress = net.ReadFloat()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	if kind == 0 then
		qteShowResult("BROKE FREE", "YOU CAN BREATHE")
		ViewPunch(Angle(-6, math.Rand(-3, 3), 0))
		ply:EmitSound("gui/sndtypewriterding.wav", 75, 100, 0.6, CHAN_STATIC)
	elseif kind == 1 then
		chokeHit[key] = CurTime() + 0.12
		ply:EmitSound("gui/snduiclick.wav", 75, 100, 0.6, CHAN_STATIC)
	else
		chokeMiss[key] = CurTime() + 0.2
		ply:EmitSound("gui/snduishopselectnegative.wav", 75, 100, 0.6, CHAN_STATIC)
	end
end)

local function chokeDraw(ply)
	if not (IsValid(ply) and ply:Alive() and ply:GetNW2Bool("ChokeStruggle", false)) then
		chokeShown, chokeOpenT = 0, 0
		return
	end

	local ct = CurTime()
	if chokeOpenT == 0 then chokeOpenT = ct end
	local open = qteOpen(chokeOpenT)

	chokeShown = Lerp(math.Clamp(FrameTime() * 15, 0, 1), chokeShown, ply:GetNW2Float("ChokeStruggleProgress", 0))
	local last = ply:GetNW2Int("ChokeStruggleKey", 0)

	local p = ScreenScaleH(7)
	local w = ScreenScaleH(180)
	local keyW, keyH = qteKeySize("A")
	local h = p + ScreenScaleH(13) + ScreenScaleH(7) + keyH + p
	local shake = (1 - chokeShown) * ScreenScaleH(0.6)
	local x = ScrW() / 2 - w / 2 + math.Rand(-shake, shake)
	local y = ScrH() * 0.74 - h / 2 + (1 - open) * ScreenScaleH(6) + math.Rand(-shake, shake)

	surface.SetAlphaMultiplier(open)
	qteBox(x, y, w, h)
	qteHeader(x + p, y + p, "BREAK FREE", "ALTERNATE A AND D")
	draw.SimpleText(math.floor(chokeShown * 100) .. "%", "HGQTE_Key", x + w - p, y + p + ScreenScaleH(6.5), qteCol.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local rowY = y + h - p - keyH / 2
	local gap = ScreenScaleH(4)
	local trackX = x + p + keyW + gap
	local trackW = w - p * 2 - (keyW + gap) * 2
	local trackH = ScreenScaleH(3)

	qteKey("A", x + p + keyW / 2, rowY, last ~= 1, math.max(chokeHit[IN_MOVELEFT] - ct, 0) / 0.12, chokeMiss[IN_MOVELEFT] > ct)
	qteTrack(trackX, rowY - trackH / 2, trackW, trackH, chokeShown)
	qteKey("D", x + w - p - keyW / 2, rowY, last ~= 2, math.max(chokeHit[IN_MOVERIGHT] - ct, 0) / 0.12, chokeMiss[IN_MOVERIGHT] > ct)
	surface.SetAlphaMultiplier(1)
end

local wrestleShown, wrestleOpenT = 0, 0
local wrestleHit = { [IN_MOVELEFT] = 0, [IN_MOVERIGHT] = 0 }
local wrestleMiss = { [IN_MOVELEFT] = 0, [IN_MOVERIGHT] = 0 }

local wrestleResults = {
	{
		disarm = {"DISARMED", "THE GUN IS YOURS"},
		throw = {"KNOCKED AWAY", "THE GUN FLEW OFF"},
		free = {"LOST GRIP", "THEY PULLED AWAY"},
	},
	{
		disarm = {"DISARMED", "THEY TOOK YOUR GUN"},
		throw = {"KNOCKED AWAY", "YOUR GUN FLEW OFF"},
		free = {"BROKE FREE", "THE GUN IS STILL YOURS"},
	},
}

net.Receive("hg_gunwrestle", function()
	local kind = net.ReadUInt(2)
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	if kind == 0 then
		local result = net.ReadString()
		local texts = wrestleResults[ply:GetNW2Int("GunWrestleRole", 1)] or wrestleResults[1]
		local text = texts[result]
		if text then
			qteShowResult(text[1], text[2])
			ply:EmitSound("gui/sndtypewriterding.wav", 75, 100, 0.6, CHAN_STATIC)
		end
		return
	end

	local key = net.ReadBool() and IN_MOVERIGHT or IN_MOVELEFT
	if kind == 1 then
		wrestleHit[key] = CurTime() + 0.12
		ply:EmitSound("gui/snduiclick.wav", 75, 100, 0.6, CHAN_STATIC)
	else
		wrestleMiss[key] = CurTime() + 0.2
		ply:EmitSound("gui/snduishopselectnegative.wav", 75, 100, 0.6, CHAN_STATIC)
	end
end)

local function gunWrestleDraw(ply)
	if not (IsValid(ply) and ply:Alive() and ply:GetNW2Bool("GunWrestle", false)) then
		wrestleShown, wrestleOpenT = 0, 0
		return
	end

	local ct = CurTime()
	if wrestleOpenT == 0 then wrestleOpenT = ct end
	local open = qteOpen(wrestleOpenT)

	local grabber = ply:GetNW2Int("GunWrestleRole", 1) == 1
	local progress = ply:GetNW2Float("GunWrestleProgress", 0.5)
	if not grabber then progress = 1 - progress end
	wrestleShown = Lerp(math.Clamp(FrameTime() * 15, 0, 1), wrestleShown, progress)
	local last = ply:GetNW2Int("GunWrestleKey", 0)
	local hint = grabber and "LMB  TRY TO KNOCK AWAY     RELEASE RMB  LET GO" or "LMB  SHOOT     KEEP THE MUZZLE OFF THEM"

	local p = ScreenScaleH(7)
	local w = ScreenScaleH(200)
	local keyW, keyH = qteKeySize("A")
	local hintH = ScreenScaleH(9)
	local h = p + ScreenScaleH(13) + ScreenScaleH(7) + keyH + hintH + p
	local shake = (1 - wrestleShown) * ScreenScaleH(0.6)
	local x = ScrW() / 2 - w / 2 + math.Rand(-shake, shake)
	local y = ScrH() * 0.74 - h / 2 + (1 - open) * ScreenScaleH(6) + math.Rand(-shake, shake)

	surface.SetAlphaMultiplier(open)
	qteBox(x, y, w, h)
	qteHeader(x + p, y + p, grabber and "WRESTLE THE GUN" or "HOLD YOUR GUN", "ALTERNATE A AND D")
	draw.SimpleText(math.floor(wrestleShown * 100) .. "%", "HGQTE_Key", x + w - p, y + p + ScreenScaleH(6.5), qteCol.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local rowY = y + h - p - hintH - keyH / 2
	local gap = ScreenScaleH(4)
	local trackX = x + p + keyW + gap
	local trackW = w - p * 2 - (keyW + gap) * 2
	local trackH = ScreenScaleH(3)

	qteKey("A", x + p + keyW / 2, rowY, last ~= 1, math.max(wrestleHit[IN_MOVELEFT] - ct, 0) / 0.12, wrestleMiss[IN_MOVELEFT] > ct)
	qteTrack(trackX, rowY - trackH / 2, trackW, trackH, wrestleShown)
	qteKey("D", x + w - p - keyW / 2, rowY, last ~= 2, math.max(wrestleHit[IN_MOVERIGHT] - ct, 0) / 0.12, wrestleMiss[IN_MOVERIGHT] > ct)

	draw.SimpleText(hint, "HGQTE_Sub", x + w / 2, y + h - p - hintH / 2 + ScreenScaleH(1), qteCol.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	surface.SetAlphaMultiplier(1)
end

local qteFix

local function qteMarker(t, speed)
	return 1 - math.abs((t * speed) % 2 - 1)
end

net.Receive("hg_qte", function()
	local kind = net.ReadString()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	if kind == "fix" then
		qteFix = { start = net.ReadFloat(), speed = net.ReadFloat(), center = net.ReadFloat(), zone = net.ReadFloat(), dur = net.ReadFloat(), openT = CurTime() }
	elseif kind == "fixres" then
		qteFix = nil
		if net.ReadBool() then
			qteShowResult("SNAPPED BACK IN", "THE JOINT IS IN PLACE")
			ply:EmitSound("gui/sndtypewriterding.wav", 75, 100, 0.6, CHAN_STATIC)
		else
			qteShowResult("FAILED", "IT DID NOT GO IN")
			ply:EmitSound("gui/snduishopselectnegative.wav", 75, 100, 0.6, CHAN_STATIC)
		end
	end
end)

hook.Add("PlayerBindPress", "HG_QTE", function(ply, bind, pressed)
	if not pressed or not qteFix or qteFix.sent then return end
	if not bind:find("+jump", 1, true) then return end
	qteFix.sent = true
	qteFix.frozen = qteMarker(CurTime() - qteFix.start, qteFix.speed)
	ply:EmitSound("gui/snduiclick.wav", 75, 100, 0.6, CHAN_STATIC)
	net.Start("hg_qte_press")
	net.SendToServer()
	return true
end)

local function fixDraw()
	if not qteFix then return end
	local ct = CurTime()
	local el = ct - qteFix.start
	if el > qteFix.dur + 0.5 then
		qteFix = nil
		return
	end

	local open = qteOpen(qteFix.openT)
	local pos = qteFix.frozen or qteMarker(el, qteFix.speed)
	local inZone = math.abs(pos - qteFix.center) <= qteFix.zone / 2

	local p = ScreenScaleH(7)
	local w = ScreenScaleH(190)
	local keyW, keyH = qteKeySize("SPACE")
	local h = p + ScreenScaleH(13) + ScreenScaleH(7) + keyH + p
	local x = ScrW() / 2 - w / 2
	local y = ScrH() * 0.74 - h / 2 + (1 - open) * ScreenScaleH(6)

	surface.SetAlphaMultiplier(open)
	qteBox(x, y, w, h)
	qteHeader(x + p, y + p, "SET THE JOINT", "PRESS SPACE INSIDE THE ZONE")
	draw.SimpleText(string.format("%.1f", math.max(qteFix.dur - el, 0)), "HGQTE_Key", x + w - p, y + p + ScreenScaleH(6.5), qteCol.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local rowY = y + h - p - keyH / 2
	local gap = ScreenScaleH(4)
	local trackX = x + p
	local trackW = w - p * 2 - keyW - gap
	local trackH = ScreenScaleH(5)
	local ty = rowY - trackH / 2

	surface.SetDrawColor(qteCol.tile)
	surface.DrawRect(trackX, ty, trackW, trackH)
	surface.SetDrawColor(qteCol.zone)
	local zx = trackX + trackW * (qteFix.center - qteFix.zone / 2)
	local zw = trackW * qteFix.zone
	surface.DrawRect(zx, ty, zw, trackH)
	surface.SetDrawColor(qteCol.accent)
	surface.DrawRect(zx, ty, 1, trackH)
	surface.DrawRect(zx + zw - 1, ty, 1, trackH)
	surface.SetDrawColor(qteCol.tileBorder)
	surface.DrawOutlinedRect(trackX, ty, trackW, trackH, 1)

	local mx = trackX + trackW * pos
	local mw = math.max(ScreenScaleH(1), 2)
	surface.SetDrawColor(qteCol.accent)
	surface.DrawRect(mx - mw / 2, ty - ScreenScaleH(2), mw, trackH + ScreenScaleH(4))
	if inZone then qteBrackets(mx - mw / 2, ty - ScreenScaleH(2), mw, trackH + ScreenScaleH(4), qteCol.muted) end

	qteKey("SPACE", x + w - p - keyW / 2, rowY, not qteFix.sent, qteFix.sent and 1 or 0, false)
	surface.SetAlphaMultiplier(1)
end

local crabShown, crabOpenT = 0, 0
local crabHit = { [IN_MOVELEFT] = 0, [IN_MOVERIGHT] = 0 }
local crabMiss = { [IN_MOVELEFT] = 0, [IN_MOVERIGHT] = 0 }

net.Receive("hg_headcrab_struggle", function()
	local kind = net.ReadUInt(2)
	local key = net.ReadBool() and IN_MOVERIGHT or IN_MOVELEFT
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	if kind == 0 then
		qteShowResult("TORN OFF", "THE HEADCRAB IS OFF YOUR HEAD")
		ViewPunch(Angle(-8, math.Rand(-4, 4), 0))
		ply:EmitSound("gui/sndtypewriterding.wav", 75, 100, 0.6, CHAN_STATIC)
	elseif kind == 1 then
		crabHit[key] = CurTime() + 0.12
		ViewPunch(Angle(math.Rand(-1.5, 1.5), key == IN_MOVELEFT and -2 or 2, 0))
		ply:EmitSound("gui/snduiclick.wav", 75, 100, 0.6, CHAN_STATIC)
	else
		crabMiss[key] = CurTime() + 0.2
		ply:EmitSound("gui/snduishopselectnegative.wav", 75, 100, 0.6, CHAN_STATIC)
	end
end)

local function crabDraw(ply)
	if not (IsValid(ply) and ply:Alive() and ply:GetNW2Bool("CrabStruggle", false)) then
		crabShown, crabOpenT = 0, 0
		return
	end

	local ct = CurTime()
	if crabOpenT == 0 then crabOpenT = ct end
	local open = qteOpen(crabOpenT)

	crabShown = Lerp(math.Clamp(FrameTime() * 15, 0, 1), crabShown, ply:GetNW2Float("CrabStruggleProgress", 0))
	local last = ply:GetNW2Int("CrabStruggleKey", 0)

	local p = ScreenScaleH(7)
	local w = ScreenScaleH(180)
	local keyW, keyH = qteKeySize("A")
	local h = p + ScreenScaleH(13) + ScreenScaleH(7) + keyH + p
	local shake = (1 - crabShown) * ScreenScaleH(0.9)
	local x = ScrW() / 2 - w / 2 + math.Rand(-shake, shake)
	local y = ScrH() * 0.74 - h / 2 + (1 - open) * ScreenScaleH(6) + math.Rand(-shake, shake)

	surface.SetAlphaMultiplier(open)
	qteBox(x, y, w, h)
	qteHeader(x + p, y + p, "TEAR IT OFF", "ALTERNATE A AND D")
	draw.SimpleText(math.floor(crabShown * 100) .. "%", "HGQTE_Key", x + w - p, y + p + ScreenScaleH(6.5), qteCol.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local rowY = y + h - p - keyH / 2
	local gap = ScreenScaleH(4)
	local trackX = x + p + keyW + gap
	local trackW = w - p * 2 - (keyW + gap) * 2
	local trackH = ScreenScaleH(3)

	qteKey("A", x + p + keyW / 2, rowY, last ~= 1, math.max(crabHit[IN_MOVELEFT] - ct, 0) / 0.12, crabMiss[IN_MOVELEFT] > ct)
	qteTrack(trackX, rowY - trackH / 2, trackW, trackH, crabShown)
	qteKey("D", x + w - p - keyW / 2, rowY, last ~= 2, math.max(crabHit[IN_MOVERIGHT] - ct, 0) / 0.12, crabMiss[IN_MOVERIGHT] > ct)
	surface.SetAlphaMultiplier(1)
end

hook.Add("HUDPaint", "HG_QTE", function()
	chokeDraw(LocalPlayer())
	crabDraw(LocalPlayer())
	gunWrestleDraw(LocalPlayer())
	fixDraw()
	qteDrawToast()
end)
