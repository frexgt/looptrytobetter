-- "addons\\loop\\lua\\homigrad\\sh_holster_anim.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg = hg or {}

local HOLSTER_ANIM_ENABLED = true

hg.HolsterAnimTimes = {
	firearm = 0.8,
	melee = 0.55,
	item = 0.5,
	fists = 0.3,
	other = 0.45,
}

hg.HolsterHangPoint = 0.5
hg.HolsterHangStart = 0.3
hg.HolsterHangEnd = 0.65

hg.HolsterHangDrift = 0.06

function hg.HolsterCurve(frac)
	local point, a, b, drift = hg.HolsterHangPoint, hg.HolsterHangStart, hg.HolsterHangEnd, hg.HolsterHangDrift
	if frac < a then
		return point * math.ease.InOutSine(frac / a)
	elseif frac < b then
		return point + drift * math.ease.InOutSine((frac - a) / (b - a))
	end
	return point + drift + (1 - point - drift) * math.ease.InOutSine((frac - b) / (1 - b))
end

hg.HolsterOffsetPos = Vector(-4, -3, -9)
hg.HolsterOffsetAng = Angle(20, 8, 15)

hg.HolsterLagFollow = 4
hg.HolsterLagMaxPitch = 20
hg.HolsterLagMaxYaw = 30
hg.HolsterPosLagFollow = 4.5
hg.HolsterPosLagMax = 8
hg.HolsterFloatBob = 0.8
hg.HolsterFloatRoll = 4

function hg.GetHolsterTime(wep)
	if not IsValid(wep) then return 0 end
	if wep.HolsterAnimTime then return wep.HolsterAnimTime end

	local times = hg.HolsterAnimTimes
	if wep:GetClass() == "weapon_hands_sh" then
		return wep.GetFists and wep:GetFists() and times.fists or 0
	end
	if wep.ishgweapon then
		return times.firearm / math.max(wep.Ergonomics or 1, 0.25)
	end
	if wep.ismelee or wep.ismelee2 then return times.melee end
	if wep.isTPIKBase then return times.item end
	return times.other
end

function hg.GetHolsterFrac(ply, wep)
	if not IsValid(ply) then return end
	local start = ply:GetNW2Float("hg_holster_start", 0)
	if start <= 0 then return end

	local holstering = ply:GetNW2Entity("hg_holster_wep")
	if not IsValid(holstering) or holstering ~= ply:GetActiveWeapon() then return end
	if wep and holstering ~= wep then return end

	local dur = math.max(ply:GetNW2Float("hg_holster_dur", 0.3), 0.01)
	return math.Clamp((CurTime() - start) / dur, 0, 1)
end

function hg.IsHolstering(ply)
	return hg.GetHolsterFrac(ply) ~= nil
end

function hg.GetHolsterOffset(ply, wep, pos, ang)
	local frac = hg.GetHolsterFrac(ply, wep)
	if not frac then
		if IsValid(wep) then
			wep.hgHolsterLag = nil
			wep.hgHolsterPosLag = nil
			wep.hgHolsterLastBody = nil
		end
		return pos, ang
	end

	local body = ply:GetPos()
	local posLag = wep.hgHolsterPosLag or Vector()
	if wep.hgHolsterLastBody then
		posLag = posLag - (body - wep.hgHolsterLastBody)
	end
	posLag = posLag * math.exp(-FrameTime() * hg.HolsterPosLagFollow)
	if posLag:Length() > hg.HolsterPosLagMax then
		posLag = posLag:GetNormalized() * hg.HolsterPosLagMax
	end
	wep.hgHolsterPosLag = posLag
	wep.hgHolsterLastBody = body

	local eye = ply:EyeAngles()
	local lag = wep.hgHolsterLag or Angle(eye.p, eye.y, 0)
	lag = LerpAngle(1 - math.exp(-FrameTime() * hg.HolsterLagFollow), lag, Angle(eye.p, eye.y, 0))
	lag.p = eye.p + math.Clamp(math.AngleDifference(lag.p, eye.p), -hg.HolsterLagMaxPitch, hg.HolsterLagMaxPitch)
	lag.y = eye.y + math.Clamp(math.AngleDifference(lag.y, eye.y), -hg.HolsterLagMaxYaw, hg.HolsterLagMaxYaw)
	wep.hgHolsterLag = lag

	local float = math.ease.OutSine(math.min(frac * 3, 1))
	local view = Angle(eye.p, eye.y, 0)
	local lagged = LerpAngle(float, view, lag)
	local pivot = ply:EyePos()
	local relPos, relAng = WorldToLocal(pos, ang, pivot, view)
	pos, ang = LocalToWorld(relPos, relAng, pivot, lagged)

	pos = pos + posLag * float

	local t = CurTime()
	pos = pos + Vector(0, 0, math.sin(t * 3.1) * hg.HolsterFloatBob * float)
	ang:RotateAroundAxis(ang:Forward(), math.sin(t * 2.3) * hg.HolsterFloatRoll * float)

	local k = hg.HolsterCurve(frac)
	local frame = Angle(0, ang.y, 0)
	local offPos = LocalToWorld(hg.HolsterOffsetPos * k, angle_zero, vector_origin, frame)
	local newAng = Angle(ang.p, ang.y, ang.r)
	newAng:RotateAroundAxis(frame:Right(), -hg.HolsterOffsetAng.p * k)
	newAng:RotateAroundAxis(frame:Up(), hg.HolsterOffsetAng.y * k)
	newAng:RotateAroundAxis(frame:Forward(), hg.HolsterOffsetAng.r * k)
	return pos + offPos, newAng
end

function hg.HasOwnHolsterAnim(wep)
	if not IsValid(wep) then return true end
	if wep.HolsterAnimCustom ~= nil then return wep.HolsterAnimCustom end
	return wep.ishgweapon or wep.ismelee or wep.ismelee2 or wep.isTPIKBase or wep:GetClass() == "weapon_hands_sh" or wep:GetClass() == "weapon_hg_briefcase"
end

if CLIENT then
	function hg.ApplyHolsterHand(ply, ent, wep)
		if ent ~= ply or hg.HasOwnHolsterAnim(wep) then return end
		if not hg.GetHolsterFrac(ply, wep) then return end

		local rh = ply:LookupBone("ValveBiped.Bip01_R_Hand")
		local current = rh and ply:GetBoneMatrix(rh)
		if not current then return end

		local pos, ang = hg.GetHolsterOffset(ply, wep, current:GetTranslation(), current:GetAngles())
		local mat = Matrix()
		mat:SetTranslation(pos)
		mat:SetAngles(ang)

		wep.rhandik = true
		ply.rhold = mat
		ply.lerp_rh = 1
		hg.bone_apply_matrix(ply, rh, mat)
	end
end

hook.Add("StartCommand", "hg_holster_anim", function(ply, cmd)
	if not hg.IsHolstering(ply) then return end
	cmd:RemoveKey(IN_ATTACK)
	cmd:RemoveKey(IN_ATTACK2)
	cmd:RemoveKey(IN_RELOAD)
end)

local function ClearHolster(ply)
	ply:SetNW2Float("hg_holster_start", 0)
	ply:SetNW2Entity("hg_holster_wep", NULL)
	ply.hgHolsterTarget = nil
	ply.hgHolsterEnd = nil
end

if SERVER then
	util.AddNetworkString("hg_holster_start")

	net.Receive("hg_holster_start", function(len, ply)
		local target = net.ReadEntity()
		if not IsValid(ply) or not ply:Alive() then return end
		if not IsValid(target) or target:GetOwner() ~= ply then return end

		local active = ply:GetActiveWeapon()
		if not IsValid(active) or active == target or IsValid(ply.FakeRagdoll) or ply:InVehicle() then
			ply:SelectWeapon(target:GetClass())
			return
		end

		ply.hgHolsterTarget = target
		if hg.IsHolstering(ply) then return end

		local dur = hg.GetHolsterTime(active)
		if dur <= 0 then
			ply:SelectWeapon(target:GetClass())
			return
		end

		ply:SetNW2Float("hg_holster_start", CurTime())
		ply:SetNW2Float("hg_holster_dur", dur)
		ply:SetNW2Entity("hg_holster_wep", active)
		ply.hgHolsterEnd = CurTime() + dur
	end)

	hook.Add("Think", "hg_holster_anim", function()
		for _, ply in player.Iterator() do
			if not ply.hgHolsterEnd then continue end

			local target = ply.hgHolsterTarget
			if not ply:Alive() or IsValid(ply.FakeRagdoll) or not IsValid(target) or target:GetOwner() ~= ply or ply:GetActiveWeapon() ~= ply:GetNW2Entity("hg_holster_wep") then
				ClearHolster(ply)
				continue
			end

			if CurTime() >= ply.hgHolsterEnd then
				ClearHolster(ply)
				ply:SelectWeapon(target:GetClass())
			end
		end
	end)

	hook.Add("PlayerDeath", "hg_holster_anim", ClearHolster)
	hook.Add("PlayerSpawn", "hg_holster_anim", ClearHolster)
else
	function hg.RequestWeaponSwitch(wep)
		local ply = LocalPlayer()
		if not IsValid(wep) then return end

		local active = ply:GetActiveWeapon()
		local instant = not HOLSTER_ANIM_ENABLED or not IsValid(active) or active == wep or IsValid(ply.FakeRagdoll) or ply:InVehicle() or hg.GetHolsterTime(active) <= 0
		if instant then
			input.SelectWeapon(wep)
			return
		end

		if not hg.IsHolstering(ply) then
			ply:SetNW2Float("hg_holster_start", CurTime())
			ply:SetNW2Float("hg_holster_dur", hg.GetHolsterTime(active))
			ply:SetNW2Entity("hg_holster_wep", active)
		end

		net.Start("hg_holster_start")
		net.WriteEntity(wep)
		net.SendToServer()
	end
end
