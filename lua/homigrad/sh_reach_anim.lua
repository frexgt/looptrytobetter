-- "addons\\loop\\lua\\homigrad\\sh_reach_anim.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg = hg or {}

hg.ReachAnimTime = 0.75
hg.ReachAnimDistance = 80
hg.ReachAnimPalmBack = 6
hg.ReachAnimDrop = 2
hg.ReachAnimExtend = 0.85
hg.ReachAnimIn = 0.4
hg.ReachAnimHold = 0.55
hg.ReachShoulder = Vector(0, 7, 3)
hg.ReachHandPitch = 0
hg.ReachHandRoll = 90

local function CanReach(ply)
	if not IsValid(ply) or not ply:Alive() or IsValid(ply.FakeRagdoll) or ply:InVehicle() then return false end
	if hg.IsHolstering and hg.IsHolstering(ply) then return false end
	if IsValid(ply:GetNetVar("carryent")) or IsValid(ply:GetNetVar("carryent2")) then return false end
	if ply:GetNetVar("handcuffed", false) then return false end
	return true
end

local function StartReach(ply)
	if not CanReach(ply) then return end

	local start = ply:EyePos()
	local tr = util.TraceLine({
		start = start,
		endpos = start + ply:GetAimVector() * hg.ReachAnimDistance,
		filter = {ply},
		mask = MASK_SHOT,
	})
	if not tr.Hit or tr.HitWorld or not IsValid(tr.Entity) then return end

	ply:SetNW2Vector("hg_reach_pos", tr.HitPos)
	ply:SetNW2Float("hg_reach_start", CurTime())
end

hook.Add("KeyPress", "hg_reach_anim", function(ply, key)
	if key ~= IN_USE then return end
	if CLIENT and (ply ~= LocalPlayer() or not IsFirstTimePredicted()) then return end
	StartReach(ply)
end)

if CLIENT then
	function hg.GetReachFrac(ply)
		local start = ply:GetNW2Float("hg_reach_start", 0)
		if start <= 0 then return end
		local t = (CurTime() - start) / hg.ReachAnimTime
		if t < 0 or t >= 1 then return end
		return t
	end

	function hg.ApplyReachAnim(ply, ent)
		if ent ~= ply then return end
		local t = hg.GetReachFrac(ply)
		if not t then return end

		local lh = ply:LookupBone("ValveBiped.Bip01_L_Hand")
		local current = lh and ply:GetBoneMatrix(lh)
		if not current then return end

		local spine = ply:LookupBone("ValveBiped.Bip01_Spine4")
		local spinemat = spine and ply:GetBoneMatrix(spine)
		if not spinemat then return end

		local eyeAng = ply:EyeAngles()
		local frame = Angle(0, eyeAng.y, 0)
		local shoulder = LocalToWorld(hg.ReachShoulder, angle_zero, spinemat:GetTranslation(), frame)

		local reach = ply:GetNW2Vector("hg_reach_pos")
		local dir = reach - shoulder
		local dist = dir:Length()
		dir:Normalize()
		local target = shoulder + dir * math.max(dist - hg.ReachAnimPalmBack, 0) * hg.ReachAnimExtend - vector_up * hg.ReachAnimDrop

		local k
		if t < hg.ReachAnimIn then
			k = math.ease.InOutSine(t / hg.ReachAnimIn)
		elseif t < hg.ReachAnimHold then
			k = 1
		else
			k = 1 - math.ease.InOutSine((t - hg.ReachAnimHold) / (1 - hg.ReachAnimHold))
		end

		local arm = target - shoulder
		local ang = arm:Angle()
		ang.p = ang.p + hg.ReachHandPitch
		ang.r = hg.ReachHandRoll

		local mat = Matrix()
		mat:SetTranslation(LerpVector(k, current:GetTranslation(), target))
		mat:SetAngles(LerpAngle(k, current:GetAngles(), ang))

		local wep = ply:GetActiveWeapon()
		if IsValid(wep) then wep.lhandik = true end
		ply.lhold = mat
		ply.lerp_lh = math.max(ply.lerp_lh or 0, k)
		hg.bone_apply_matrix(ply, lh, mat)
	end
end
