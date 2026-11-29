-- "addons\\loop\\lua\\homigrad\\sh_wristwatch.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg = hg or {}

local WATCH_MODEL = "models/weapons/fas2_watch_realtime.mdl"
local CHECK_MODEL = "models/weapons/bracelet/c_bracelet.mdl"
local CHECK_ANIM = "checkwatch"
local CHECK_TIME = 1.4
local CHECK_HOLD_FRAC = 0.5
local RADIAL_CHECK_TIME = 3
--w dzielnica
function hg.IsCheckingWatch(ply)
	return ply:GetNW2Bool("hg_watch_hold", false) or ply:GetNW2Float("hg_watch_until", 0) > CurTime()
end

local function CanCheckWatch(ply)
	if not IsValid(ply) or not ply:Alive() then return false end
	if ply.organism and (ply.organism.larmamputated or ply.organism.otrub) then return false end
	if ply:GetNetVar("handcuffed", false) then return false end
	return true
end

if SERVER then
	util.AddNetworkString("hg_watch")

	local RAG_HAND_FORWARD = 13
	local RAG_HAND_DOWN = 5
	local RAG_HAND_RIGHT = -1
	local RAG_HAND_ROLL = 0
	local RAG_HAND_SPEED = 400
	local RAG_HAND_SPEED_DAMP = 60
	local RAG_HAND_ANG = 1200
	local RAG_HAND_ANG_DAMP = 300
	local RAG_FOREARM_ANG = 600
	local RAG_FOREARM_ANG_DAMP = 450

	local function RagdollWatchPose(ply, rag)
		local org = ply.organism
		if org and (org.otrub or org.canmove == false) then return end

		local headBone = rag:LookupBone("ValveBiped.Bip01_Head1")
		local headPos = headBone and rag:GetBonePosition(headBone)
		if not headPos then return end

		local eye = ply:EyeAngles()
		local fwd, right, up = eye:Forward(), eye:Right(), eye:Up()
		local target = headPos + fwd * RAG_HAND_FORWARD - up * RAG_HAND_DOWN + right * RAG_HAND_RIGHT

		local handAng = right:AngleEx(-fwd)
		handAng:RotateAroundAxis(handAng:Forward(), RAG_HAND_ROLL)

		hg.ShadowControl(rag, 4, 0.002, handAng, RAG_FOREARM_ANG, RAG_FOREARM_ANG_DAMP)
		hg.ShadowControl(rag, 5, 0.001, handAng, RAG_HAND_ANG, RAG_HAND_ANG_DAMP, target, RAG_HAND_SPEED, RAG_HAND_SPEED_DAMP)
	end

	local function StartCheck(ply)
		if not CanCheckWatch(ply) then return false end
		if (ply.hgWatchCD or 0) > CurTime() then return false end
		ply.hgWatchCD = CurTime() + 0.5
		if not IsValid(ply.FakeRagdoll) then hg.RunZManipAnim(ply, CHECK_ANIM) end
		ply:EmitSound("wristwatch/check_" .. math.random(1, 8) .. ".wav", 50)
		return true
	end

	local function StopCheck(ply)
		if not ply:GetNW2Bool("hg_watch_hold", false) then return end
		ply:SetNW2Bool("hg_watch_hold", false)
		ply:EmitSound("wristwatch/down_" .. math.random(1, 6) .. ".wav", 50)
	end

	net.Receive("hg_watch", function(len, ply)
		if net.ReadBool() then
			if StartCheck(ply) then ply:SetNW2Bool("hg_watch_hold", true) end
		else
			StopCheck(ply)
		end
	end)

	concommand.Add("hg_watch_check", function(ply)
		if StartCheck(ply) then ply:SetNW2Float("hg_watch_until", CurTime() + RADIAL_CHECK_TIME) end
	end)

	hook.Add("Think", "hg_wristwatch", function()
		for _, ply in player.Iterator() do
			if not hg.IsCheckingWatch(ply) then continue end
			if not CanCheckWatch(ply) then
				ply:SetNW2Bool("hg_watch_hold", false)
				ply:SetNW2Float("hg_watch_until", 0)
				continue
			end

			local rag = ply.FakeRagdoll
			if IsValid(rag) and hg.ShadowControl then
				RagdollWatchPose(ply, rag)
			end
		end
	end)

	return
end

local WATCH_POSES = {
	male = {wrist = Vector(-1.5, 0, 1.5), forearm = Vector(10, -1.6, -1.1), roll = -360, yaw = 180, scale = 2.3},
	female = {wrist = Vector(-1.5, 0, 1.5), forearm = Vector(-3, 0.5, 1.4), roll = -360, yaw = 180, scale = 2},
	police = {wrist = Vector(-1.5, 0, 1.5), forearm = Vector(10, -1.6, -1.1), roll = -360, yaw = 180, scale = 2.3},
}

local policeClasses = {
	metrocop = true,
	combine = true,
	swat = true,
	police = true,
	nationalguard = true,
	commanderforces = true,
}

local function GetWatchPose(ply)
	local cls = string.lower(ply.PlayerClassName or "")
	if policeClasses[cls] then return WATCH_POSES.police end

	local mdl = string.lower(ply:GetModel() or "")
	if mdl:find("police") or mdl:find("swat") or mdl:find("metrocop") or mdl:find("combine") then return WATCH_POSES.police end
	if mdl:find("female") or mdl:find("alyx") or mdl:find("mossman") then return WATCH_POSES.female end
	return WATCH_POSES.male
end

concommand.Add("hg_watch_pose", function(ply, cmd, args)
	local function fmt(p)
		return string.format("{wrist = Vector(%g, %g, %g), forearm = Vector(%g, %g, %g), roll = %g, yaw = %g, scale = %g}", p.wrist.x, p.wrist.y, p.wrist.z, p.forearm.x, p.forearm.y, p.forearm.z, p.roll, p.yaw, p.scale)
	end

	local group = args[1]
	if not group then
		for name, p in pairs(WATCH_POSES) do
			if GetWatchPose(LocalPlayer()) == p then print("your group: " .. name .. " (model: " .. LocalPlayer():GetModel() .. ", class: " .. tostring(LocalPlayer().PlayerClassName) .. ")") end
			print(name .. " = " .. fmt(p) .. ",")
		end
		return
	end

	local pose = WATCH_POSES[group]
	if not pose then print("groups: male, female, police") return end

	local field = args[2]
	if not field then print(group .. " = " .. fmt(pose)) return end

	if field == "wrist" or field == "forearm" then
		local x, y, z = tonumber(args[3]), tonumber(args[4]), tonumber(args[5])
		if not x or not y or not z then print("usage: hg_watch_pose " .. group .. " " .. field .. " x y z") return end
		pose[field] = Vector(x, y, z)
	elseif field == "roll" or field == "yaw" or field == "scale" then
		local v = tonumber(args[3])
		if not v then print("usage: hg_watch_pose " .. group .. " " .. field .. " value") return end
		pose[field] = v
	else
		print("fields: wrist, forearm, roll, yaw, scale")
		return
	end

	print(group .. " = " .. fmt(pose))
end)

local SCREEN_POS = Vector(0, 0, 0.3)
local SCREEN_ANG = Angle(0, 180, 0)
local SCREEN_SCALE = 0.006
local SCREEN_RADIUS = 100
local SCREEN_ECG_WIDTH = 124
local SCREEN_ECG_HEIGHT = 15
local SCREEN_ECG_POINTS = 56
local SCREEN_ECG_SPAN = 1.6
local SCREEN_TICKS = 40
local SCREEN_TICK_RADIUS = 89
local SCREEN_TICK_W, SCREEN_TICK_H = 5, 11
local SCREEN_BLOOD_MAX = 5
local SCREEN_SCANLINE_STEP = 4
local SCREEN_GLOW_ALPHA = 90

local colLCD = Color(245, 245, 245)
local colLow = Color(255, 255, 255)
local colBack = Color(0, 0, 0, 255)
local colDim = Color(165, 165, 165)
local colBezel = Color(62, 62, 62)
local colScan = Color(0, 0, 0, 90)

surface.CreateFont("hg_watch_big", {font = "Courier New", size = 46, weight = 900, antialias = true})
surface.CreateFont("hg_watch_big_glow", {font = "Courier New", size = 46, weight = 900, antialias = true, blursize = 6})
surface.CreateFont("hg_watch_mid", {font = "Courier New", size = 32, weight = 800, antialias = true})
surface.CreateFont("hg_watch_mid_glow", {font = "Courier New", size = 32, weight = 800, antialias = true, blursize = 5})
surface.CreateFont("hg_watch_label", {font = "Courier New", size = 16, weight = 700, antialias = true})

local function WithAlpha(col, a)
	return col.r, col.g, col.b, a
end

local readoutSize = 256
local readoutCenter = readoutSize / 2
local readoutTexture = GetRenderTargetEx("hg_watch_readout_gradient", readoutSize, readoutSize,
	RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, 0, 0, IMAGE_FORMAT_RGBA8888)
local readoutMaterial = CreateMaterial("hg_watch_readout_gradient", "UnlitGeneric", {
	["$basetexture"] = readoutTexture:GetName(),
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$vertexcolor"] = 1,
})
local readoutGradient = Material("vgui/gradient-d")

local function PaintReadoutText(text, font, x, y, alpha)
	surface.SetFont(font)
	local w, h = surface.GetTextSize(text)
	x, y = x + readoutCenter, y + readoutCenter
	draw.SimpleText(text, font, x, y, Color(255, 255, 255, alpha or 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- Darken existing glyph pixels and preserve their alpha mask.
	render.OverrideBlend(true, BLEND_ZERO, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD,
		BLEND_ZERO, BLEND_ONE, BLENDFUNC_ADD)
	surface.SetMaterial(readoutGradient)
	surface.SetDrawColor(0, 0, 0, 130)
	surface.DrawTexturedRect(x - w / 2, y - h / 2, w, h)
	render.OverrideBlend(false)
end

local function PaintReadout(blood, pulse, bloodAlpha, pulseAlpha)
	render.PushRenderTarget(readoutTexture)
	render.OverrideAlphaWriteEnable(true, true)
	render.Clear(0, 0, 0, 0, false, false)
	cam.Start2D()
	PaintReadoutText("BLOOD", "hg_watch_label", 0, -58)
	PaintReadoutText(string.format("%.1f L", blood), "hg_watch_big", 0, -31, bloodAlpha)
	PaintReadoutText(pulse > 0 and tostring(pulse) or "--", "hg_watch_mid", 12, 40, pulseAlpha)
	PaintReadoutText("BPM", "hg_watch_label", 0, 64)
	cam.End2D()
	render.OverrideAlphaWriteEnable(false)
	render.PopRenderTarget()
end

local function GlowText(text, font, x, y, col, alpha)
	alpha = alpha or 255
	local glow = Color(col.r, col.g, col.b, SCREEN_GLOW_ALPHA * alpha / 255)
	draw.SimpleText(text, font .. "_glow", x, y, glow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(text, font, x, y, Color(col.r, col.g, col.b, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function DrawHeart(x, y, size, col)
	local r = size * 0.3
	draw.RoundedBox(r, x - size * 0.5, y - size * 0.4, r * 2, r * 2, col)
	draw.RoundedBox(r, x + size * 0.5 - r * 2, y - size * 0.4, r * 2, r * 2, col)
	surface.SetDrawColor(col)
	surface.DrawTexturedRectRotated(x, y + size * 0.05, size * 0.62, size * 0.62, 45)
end

local function DrawRing(radius, segments, r, g, b, a)
	surface.SetDrawColor(r, g, b, a)
	local px, py = 0, -radius
	for i = 1, segments do
		local rad = i / segments * math.pi * 2
		local x, y = math.sin(rad) * radius, -math.cos(rad) * radius
		surface.DrawLine(px, py, x, y)
		px, py = x, y
	end
end

local function DrawScanlines(R)
	surface.SetDrawColor(colScan)
	for y = -R + 3, R - 3, SCREEN_SCANLINE_STEP do
		local w = math.sqrt(math.max((R - 3) ^ 2 - y * y, 0))
		surface.DrawRect(-w, y, w * 2, 1)
	end
end

hg.WatchUI = {
	GlowText = GlowText,
	WithAlpha = WithAlpha,
	DrawRing = DrawRing,
	DrawHeart = DrawHeart,
}

local function EcgShape(p)
	if p < 0.03 then return -p / 0.03 end
	if p < 0.06 then return -1 + (p - 0.03) / 0.03 * 1.4 end
	if p < 0.09 then return 0.4 - (p - 0.06) / 0.03 * 0.4 end
	if p > 0.3 and p < 0.45 then return -math.sin((p - 0.3) / 0.15 * math.pi) * 0.25 end
	return 0
end

local function RegisterCheckAnim()
	if not hg.ZManipAnims or hg.ZManipAnims[CHECK_ANIM] then return end
	hg.ZManipAnims[CHECK_ANIM] = {
		mdl = CHECK_MODEL,
		seq = "checkbracelet",
		playTime = CHECK_TIME,
		timeAdjust = 1,
		otherData = {
			holdFrac = CHECK_HOLD_FRAC,
			angClamps = {{-55}, {55}},
		},
	}
end

hook.Add("InitPostEntity", "hg_wristwatch", RegisterCheckAnim)
RegisterCheckAnim()

concommand.Add("+hg_watch", function()
	RegisterCheckAnim()
	net.Start("hg_watch")
	net.WriteBool(true)
	net.SendToServer()
end)

concommand.Add("-hg_watch", function()
	net.Start("hg_watch")
	net.WriteBool(false)
	net.SendToServer()
end)

hook.Add("radialOptions", "hg_wristwatch", function()
	local ply = LocalPlayer()
	if not CanCheckWatch(ply) then return end
	hg.radialOptions[#hg.radialOptions + 1] = {function()
		RegisterCheckAnim()
		RunConsoleCommand("hg_watch_check")
	end, "Check Watch"}
end)

local digitMats = {
	Material("weapons/fas2_watch_realtime/digit_hr_1"),
	Material("weapons/fas2_watch_realtime/digit_hr_2"),
	Material("weapons/fas2_watch_realtime/digit_min_1"),
	Material("weapons/fas2_watch_realtime/digit_min_2"),
	Material("weapons/fas2_watch_realtime/digit_sec_1"),
	(Material("weapons/fas2_watch_realtime/digit_sec_2")),
}

local watchTime = {hours = 0, minutes = 0, seconds = 0}
local nextDigits = 0

hook.Add("Think", "hg_wristwatch_digits", function()
	if nextDigits > CurTime() then return end
	nextDigits = CurTime() + 0.25

	local digits = os.date("%H%M%S"):ToTable()
	for i, mat in ipairs(digitMats) do
		mat:SetInt("$frame", tonumber(digits[i]) or 0)
	end

	watchTime.hours = tonumber(digits[1] .. digits[2]) or 0
	watchTime.minutes = tonumber(digits[3] .. digits[4]) or 0
	watchTime.seconds = tonumber(digits[5] .. digits[6]) or 0
end)

matproxy.Add({
	name = "FAS2_WATCH_REALTIME_Hours",
	init = function(self, mat, values) self.degrees = values.resultvar end,
	bind = function(self, mat)
		mat:SetFloat(self.degrees, -360 / 43200 * (watchTime.hours * 3600 + watchTime.minutes * 60 + watchTime.seconds))
	end
})

matproxy.Add({
	name = "FAS2_WATCH_REALTIME_Minutes",
	init = function(self, mat, values) self.degrees = values.resultvar end,
	bind = function(self, mat)
		mat:SetFloat(self.degrees, -360 / 3600 * (watchTime.minutes * 60 + watchTime.seconds))
	end
})

matproxy.Add({
	name = "FAS2_WATCH_REALTIME_Seconds",
	init = function(self, mat, values) self.degrees = values.resultvar end,
	bind = function(self, mat)
		mat:SetFloat(self.degrees, -360 / 60 * watchTime.seconds)
	end
})

matproxy.Add({
	name = "FAS2_WATCH_REALTIME_DigitColor",
	init = function(self, mat, values) self.color = values.resultvar end,
	bind = function(self, mat)
		mat:SetVector(self.color, Vector(colLCD.r, colLCD.g, colLCD.b) / 255)
	end
})

local function GetWatchTransform(ent, pose)
	local wrist = ent:LookupBone("ValveBiped.Bip01_L_Wrist")
	local mat = wrist and ent:GetBoneMatrix(wrist)
	local offset = pose.wrist
	if not mat then
		local forearm = ent:LookupBone("ValveBiped.Bip01_L_Forearm")
		mat = forearm and ent:GetBoneMatrix(forearm)
		offset = pose.forearm
	end
	if not mat then return end

	local pos = LocalToWorld(offset, angle_zero, mat:GetTranslation(), mat:GetAngles())
	local ang = mat:GetAngles()
	ang:RotateAroundAxis(ang:Forward(), pose.roll)
	ang:RotateAroundAxis(ang:Up(), pose.yaw)
	return pos, ang
end

local function DrawScreen(ply, pos, ang, scale)
	local org = ply.organism
	if not org then return end

	local blood = (org.blood or 5000) / 1000
	local pulse = math.Round(org.heartbeat or org.pulse or 0)
	local t = CurTime()
	local blink = math.abs(math.sin(t * 5)) * 155 + 100
	local bloodLow = blood < 3.5
	local pulseBad = pulse < 40 or pulse > 140
	local bloodCol = bloodLow and colLow or colLCD
	local pulseCol = pulseBad and colLow or colLCD
	local phase = t * pulse / 60
	local beatFrac = pulse > 0 and phase % 1 or 1
	local R = SCREEN_RADIUS
	local override = hg.WatchScreenOverride and hg.WatchScreenOverride(ply)
	if not override then
		PaintReadout(blood, pulse, bloodLow and blink or 255, pulseBad and blink or 255)
	end

	local spos, sang = LocalToWorld(SCREEN_POS * scale, SCREEN_ANG, pos, ang)
	cam.Start3D2D(spos, sang, SCREEN_SCALE * scale)
		draw.NoTexture()
		draw.RoundedBox(R, -R, -R, R * 2, R * 2, colBezel)
		draw.RoundedBox(R - 3, -R + 3, -R + 3, (R - 3) * 2, (R - 3) * 2, colBack)

		if override then
			override(R, colLCD, colLow, colDim)
			DrawScanlines(R)
			cam.End3D2D()
			return
		end

		local fill = math.Clamp(blood / SCREEN_BLOOD_MAX, 0, 1) * SCREEN_TICKS
		for i = 0, SCREEN_TICKS - 1 do
			local deg = (i + 0.5) / SCREEN_TICKS * 360
			local rad = math.rad(deg)
			local x, y = math.sin(rad) * SCREEN_TICK_RADIUS, -math.cos(rad) * SCREEN_TICK_RADIUS
			if i < fill then
				surface.SetDrawColor(WithAlpha(bloodCol, bloodLow and blink or 255))
			else
				surface.SetDrawColor(WithAlpha(colLCD, 22))
			end
			surface.DrawTexturedRectRotated(x, y, SCREEN_TICK_W, SCREEN_TICK_H, -deg)
		end


		surface.SetDrawColor(WithAlpha(colLCD, 18))
		surface.DrawRect(-SCREEN_ECG_WIDTH / 2, 4, SCREEN_ECG_WIDTH, 1)

		local half = SCREEN_ECG_WIDTH / 2
		local px, py
		for i = 0, SCREEN_ECG_POINTS do
			local frac = i / SCREEN_ECG_POINTS
			local x = -half + frac * SCREEN_ECG_WIDTH
			local y = 4 + (pulse > 0 and EcgShape((phase - (1 - frac) * SCREEN_ECG_SPAN) % 1) * SCREEN_ECG_HEIGHT or 0)
			if px then
				surface.SetDrawColor(WithAlpha(pulseCol, 30 + 225 * frac))
				surface.DrawLine(px, py, x, y)
				surface.DrawLine(px, py + 1, x, y + 1)
			end
			px, py = x, y
		end
		if px then
			surface.SetDrawColor(WithAlpha(pulseCol, 255))
			surface.DrawTexturedRectRotated(px, py, 5, 5, 45)
		end

		local heartSize = 18 * (1 + 0.35 * math.max(0, 1 - beatFrac / 0.2))
		DrawHeart(-34, 40, heartSize, pulse > 0 and colLow or Color(colLow.r, colLow.g, colLow.b, 60))
		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(readoutMaterial)
		surface.DrawTexturedRect(-readoutCenter, -readoutCenter, readoutSize, readoutSize)

	cam.End3D2D()
end

function hg.DrawWristWatch(ent, ply)
	if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return end
	if ply.organism and ply.organism.larmamputated then return end

	local pose = GetWatchPose(ply)
	local pos, ang = GetWatchTransform(ent, pose)
	if not pos then return end

	if not IsValid(ply.hgWatchModel) then
		ply.hgWatchModel = ClientsideModel(WATCH_MODEL, RENDERGROUP_BOTH)
		if not IsValid(ply.hgWatchModel) then return end
		ply.hgWatchModel:SetNoDraw(true)
	end

	local watch = ply.hgWatchModel
	watch:SetModelScale(pose.scale)
	watch:SetRenderOrigin(pos)
	watch:SetRenderAngles(ang)
	watch:SetupBones()
	watch:DrawModel()

	if ply == LocalPlayer() then
		DrawScreen(ply, pos, ang, pose.scale)
	end
end

hook.Add("EntityRemoved", "hg_wristwatch", function(ent)
	if ent:IsPlayer() and IsValid(ent.hgWatchModel) then
		ent.hgWatchModel:Remove()
	end
end)
