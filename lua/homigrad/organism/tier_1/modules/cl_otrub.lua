-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_otrub.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local copyMat = CreateMaterial("hg_otrub_copy", "UnlitGeneric", {
	["$basetexture"] = "_rt_FullFrameFB",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$vertexcolor"] = 1,
	["$ignorez"] = 1
})

local glowMat = Material("sprites/light_glow02_add")
local otrubMat = Material("effects/shaders/loop_otrub")
local otrubBase = 0.35
local otrubGlow = 1.6

local vigInner = 0.2
local vigMax = 1.5
local vigSlices = 64
local vigRings = 24
local vigMat = CreateMaterial("hg_otrub_vig_mesh", "UnlitGeneric", {
	["$basetexture"] = "vgui/white",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$vertexcolor"] = 1,
	["$ignorez"] = 1
})

local tab = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_brightness"] = 0,
	["$pp_colour_contrast"] = 1,
	["$pp_colour_colour"] = 1,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0
}

local enterTime = 1.4
local wakeTime = 4.5
local dazeTime = 7
local blockTime = 1.5
local wakeMuffle = 80
local dazeSens = 0.35

local causes = {
	plain = {glow = {150, 55, 35}, tint = {0.02, 0, 0}},
	pain = {glow = {170, 15, 5}, tint = {0.08, 0, 0}},
	hypoxia = {glow = {25, 45, 130}, tint = {0, 0.01, 0.06}},
	head = {glow = {140, 125, 110}, tint = {0.03, 0.03, 0.03}},
	bleed = {glow = {85, 88, 95}, tint = {0, 0, 0.01}},
	overdose = {glow = {110, 40, 140}, tint = {0.04, 0, 0.05}},
}

local lids = {
	{0, 0},
	{0.35, 0.45},
	{0.6, 0.05},
	{1.1, 0.7},
	{1.35, 0.25},
	{2.2, 1},
}

local incapPath = "sound/organism/incap.MP3"
local incapVolume = 0.9
local incapFadeIn, incapFadeOut = 2, 1.5
local incapClose = 45
local incapEmbers = 14
local incapMat = Material("effects/shaders/loop_incap")
local fibPath = "sound/organism/fibrillation.MP3"
local fibVolume = 0.6
local fibFadeIn, fibFadeOut = 0.5, 1
local vtSway = 0.08
local tunnelMat = Material("effects/shaders/loop_tunnel")
local tunnelVt = 0.55
local hypoxiaMat = Material("effects/shaders/loop_hypoxia")
local hypoxiaFrom, hypoxiaFull = 22, 8
local lossFrom, lossFull = 4200, 2600

local wasOtrub = false
local enterStart = -100
local wakeStart = -100
local cause = "plain"
local nextClassify = 0
local depth = 0
local beatPhase = 0
local incapStart = 0
local incapFrac = 0
local incapStation
local incapLoading = false
local fib = {frac = 0}
local tunnelK = 0
local hypoxiaK, lossK = 0, 0

hg.otrubEntering = false
hg.otrubEnterFrac = 1
hg.otrubWakeBlock = 0
hg.incapActive = false
hg.incapDuck = 1

local function ramp(value, from, to)
	return math.Clamp((value - from) / (to - from), 0, 1)
end

local function hash(i, salt)
	return (math.sin(i * 12.9898 + salt * 78.233) * 43758.5453) % 1
end

local function classify(org)
	if (org.analgesia or 0) > 2 or (org.stimLoad or 0) > 2 or (org.toxNerve or 0) > 0.3 or (org.toxCyanide or 0) > 0.3 then return "overdose" end
	if (org.o2 and org.o2[1] or 30) < 12 then return "hypoxia" end
	if (org.concussion or 0) > 1 or (org.brain or 0) > 0.1 or (org.skull or 0) > 0.5 or (lply.tinnitus or 0) > CurTime() then return "head" end
	if (org.blood or 5000) < 3300 then return "bleed" end
	if (org.pain or 0) > 60 or (org.shock or 0) > 20 then return "pain" end
	return "plain"
end

local function lidOpen(t)
	for i = 2, #lids do
		local a, b = lids[i - 1], lids[i]
		if t <= b[1] then
			return Lerp(math.ease.InOutSine((t - a[1]) / (b[1] - a[1])), a[2], b[2])
		end
	end
	return 1
end

local function keepLoop(slot, path, volume)
	if volume > 0 and not slot.loading and not IsValid(slot.station) then
		slot.loading = true
		sound.PlayFile(path, "noblock noplay", function(station)
			slot.loading = false
			if not IsValid(station) then return end
			station:EnableLooping(true)
			station:SetVolume(0)
			station:Play()
			slot.station = station
		end)
	end

	if not IsValid(slot.station) then return end

	if volume <= 0 then
		slot.station:Stop()
		slot.station = nil
	else
		slot.station:SetVolume(volume)
	end
end

local function updateFib(active)
	fib.frac = math.Approach(fib.frac, active and 1 or 0, FrameTime() / (active and fibFadeIn or fibFadeOut))
	keepLoop(fib, fibPath, fib.frac * fibVolume)
end

local function stopIncap()
	if IsValid(fib.station) then fib.station:Stop() end
	fib.station = nil
	fib.frac = 0
	if IsValid(incapStation) then incapStation:Stop() end
	incapStation = nil
	incapLoading = false
	incapFrac = 0
	hg.incapActive = false
	hg.incapDuck = 1
end

local function updateIncap(active)
	if active and not hg.incapActive then incapStart = CurTime() end
	hg.incapActive = active

	incapFrac = math.Approach(incapFrac, active and 1 or 0, FrameTime() / (active and incapFadeIn or incapFadeOut))
	hg.incapDuck = 1 - incapFrac

	if active and not incapLoading and not IsValid(incapStation) then
		incapLoading = true
		sound.PlayFile(incapPath, "noblock noplay", function(station)
			incapLoading = false
			if not IsValid(station) then return end
			if not hg.incapActive then station:Stop() return end
			station:EnableLooping(true)
			station:SetVolume(0)
			station:Play()
			incapStation = station
		end)
	end

	if IsValid(incapStation) then
		if incapFrac <= 0 then
			incapStation:Stop()
			incapStation = nil
		else
			incapStation:SetVolume(incapVolume * incapFrac)
		end
	end
end

local function reset()
	wasOtrub = false
	enterStart = -100
	wakeStart = -100
	depth = 0
	hg.otrubEntering = false
	hg.otrubEnterFrac = 1
	hg.otrubWakeBlock = 0
	stopIncap()
end

local function drawCopy(alpha, x, y, w, h)
	if alpha <= 1 then return end

	render.UpdateScreenEffectTexture()
	copyMat:SetTexture("$basetexture", render.GetScreenEffectTexture())

	cam.Start2D()
		surface.SetMaterial(copyMat)
		surface.SetDrawColor(255, 255, 255, alpha)
		surface.DrawTexturedRect(x, y, w, h)
	cam.End2D()
end

local function vigValue(d, grow)
	local v = math.Clamp((d / grow - vigInner) / (1.35 - vigInner), 0, 1)
	return v * v * (3 - 2 * v)
end

local function vigVertex(cx, cy, rx, ry, ang, d, r, g, b, a)
	mesh.Position(Vector(cx + math.cos(ang) * rx * d, cy + math.sin(ang) * ry * d, 0))
	mesh.Color(r, g, b, a)
	mesh.AdvanceVertex()
end

local function drawEdges(strength, r, g, b, size)
	if strength <= 0.01 then return end

	local w, h = ScrW(), ScrH()
	local cx, cy, rx, ry = w * 0.5, h * 0.5, w * 0.5, h * 0.5
	local grow = math.max(1.6 - size * 2, 0.9)
	local step = math.pi * 2 / vigSlices

	render.SetMaterial(vigMat)
	mesh.Begin(MATERIAL_QUADS, vigSlices * vigRings)
	for j = 0, vigRings - 1 do
		local d0 = vigMax * j / vigRings
		local d1 = vigMax * (j + 1) / vigRings
		local a0 = math.Clamp(255 * strength * vigValue(d0, grow), 0, 255)
		local a1 = math.Clamp(255 * strength * vigValue(d1, grow), 0, 255)

		for i = 0, vigSlices - 1 do
			local ang0, ang1 = i * step, (i + 1) * step
			vigVertex(cx, cy, rx, ry, ang0, d0, r, g, b, a0)
			vigVertex(cx, cy, rx, ry, ang1, d0, r, g, b, a0)
			vigVertex(cx, cy, rx, ry, ang1, d1, r, g, b, a1)
			vigVertex(cx, cy, rx, ry, ang0, d1, r, g, b, a1)
		end
	end
	mesh.End()
end

local function drawLids(open)
	if open >= 0.999 then return end

	local w, h = ScrW(), ScrH()
	local cover = math.floor((1 - open) * h * 0.5)
	local soft = math.ceil(h * 0.08)

	surface.SetDrawColor(0, 0, 0, 255)
	surface.DrawRect(0, 0, w, cover)
	surface.DrawRect(0, h - cover, w, cover)

	for i = 0, soft - 1 do
		surface.SetDrawColor(0, 0, 0, 255 * (1 - i / soft) ^ 1.5)
		surface.DrawRect(0, cover + i, w, 1)
		surface.DrawRect(0, h - cover - i - 1, w, 1)
	end

	surface.SetDrawColor(0, 0, 0, 120 * (1 - open))
	surface.DrawRect(0, 0, w, h)
end

local function applyTint(info, amount)
	tab["$pp_colour_addr"] = info.tint[1] * amount
	tab["$pp_colour_addg"] = info.tint[2] * amount
	tab["$pp_colour_addb"] = info.tint[3] * amount
end

hook.Add("Think", "hg-otrub-state", function()
	if not IsValid(lply) then return end

	local org = lply.organism
	if not lply:Alive() or not org or not org.brain then
		if wasOtrub or wakeStart > 0 then reset() end
		return
	end

	local time = CurTime()
	local otrub = org.otrub and true or false

	if otrub and not wasOtrub then
		enterStart = time
		cause = classify(org)
		nextClassify = time + 1
	elseif not otrub and wasOtrub then
		wakeStart = time
		hg.otrubWakeBlock = time + blockTime
		if cause == "head" and lply.AddTinnitus then lply:AddTinnitus(2) end
	end

	if otrub and time > nextClassify then
		nextClassify = time + 1
		cause = classify(org)
	end

	wasOtrub = otrub

	local frac = otrub and math.Clamp((time - enterStart) / enterTime, 0, 1) or 1
	hg.otrubEnterFrac = frac
	hg.otrubEntering = otrub and frac < 1

	local target = 0
	if otrub and not org.critical and not org.heartstop and frac >= 1 then
		target = ramp(org.consciousness or 0, 0.08, 0.35)
	end
	depth = LerpFT(0.02, depth, target)
	updateIncap(otrub and frac >= 1 and org.incapacitated and not org.critical and not org.laststand or false)
	updateFib(org.rhythm == "vf")

	if not otrub and org.rhythm == "vt" then
		local t = time * 9
		ViewPunch(Angle(math.sin(t) * 0.6, math.cos(t * 1.3) * 0.4, 0) * vtSway)
	end

	beatPhase = (beatPhase + FrameTime() * math.max(org.heartbeat or 70, 1) / 60) % 1

	local daze = 1 - math.Clamp((time - wakeStart) / dazeTime, 0, 1)
	if daze > 0 and not otrub then
		local t = time * 1.3
		ViewPunch(Angle(math.sin(t) + math.sin(t * 0.6 + 2) * 0.5, math.cos(t * 0.8) + math.sin(t * 1.7) * 0.4, 0) * 0.05 * daze)
	end
end)

hook.Add("Post Post Pre Post Processing", "hg-otrub", function()
	if not IsValid(lply) or not lply:Alive() then return end

	local org = lply.organism
	if not org then return end

	local time = CurTime()
	local w, h = ScrW(), ScrH()
	local info = causes[cause] or causes.plain

	if org.otrub then
		if hg.otrubEntering then
			local f = math.ease.InQuad(hg.otrubEnterFrac)

			tab["$pp_colour_brightness"] = -0.25 * f
			tab["$pp_colour_contrast"] = 1 + 0.2 * f
			tab["$pp_colour_colour"] = 1 - 0.85 * f
			applyTint(info, f)
			DrawColorModify(tab)

			DrawMotionBlur(0.15, 0.7 * f, 0.01)
			DrawToyTown(3, h * 0.5 * f)

			local zoom = 0.04 * f
			drawCopy(100 * f, -w * zoom, -h * zoom + 20 * f, w * (1 + zoom * 2), h * (1 + zoom * 2))

			cam.Start2D()
				local g = info.glow
				drawEdges(f, g[1], g[2], g[3], 0.3)
				drawEdges(1.5 + 4 * f, 0, 0, 0, 0.2 + 0.32 * f)
				surface.SetDrawColor(0, 0, 0, 255 * f ^ 2.5)
				surface.DrawRect(0, 0, w, h)
			cam.End2D()
		end
		return
	end

	local t = time - wakeStart
	if t >= wakeTime then return end

	local k = 1 - math.ease.OutQuad(t / wakeTime)

	tab["$pp_colour_brightness"] = -0.12 * k
	tab["$pp_colour_contrast"] = 1 - 0.1 * k
	tab["$pp_colour_colour"] = 1 - 0.75 * k
	applyTint(info, k)
	DrawColorModify(tab)

	DrawToyTown(4, h * 0.5 * k)

	local split = (14 + 4 * math.sin(t * 1.3)) * k
	drawCopy(110 * k, split, split * 0.3, w, h)

	cam.Start2D()
		drawLids(lidOpen(t))
	cam.End2D()
end)

local function drawCause(c, time, w, h, beat)
	if cause == "pain" then
		drawEdges(c * beat * 0.9, 150, 0, 0, 0.3)
	elseif cause == "hypoxia" then
		drawEdges(c * 0.6 * (math.sin(time * 0.5) + 1) * 0.5, 10, 25, 90, 0.3)
	elseif cause == "bleed" then
		drawEdges(c * (0.4 + 0.3 * beat), 40, 50, 70, 0.3)
	elseif cause == "head" then
		surface.SetMaterial(glowMat)
		for i = 1, 24 do
			local ang = i * 2.4 + time * (0.1 + hash(i, 1) * 0.15)
			local radius = (0.12 + hash(i, 2) * 0.3) * h
			local twinkle = math.max(math.sin(time * (1 + i % 5) + i), 0) ^ 6
			local size = 6 + hash(i, 3) * 14
			surface.SetDrawColor(255, 240, 200, 220 * twinkle * c)
			surface.DrawTexturedRect(w * 0.5 + math.cos(ang) * radius * 1.4 - size * 0.5, h * 0.5 + math.sin(ang) * radius - size * 0.5, size, size)
		end
	elseif cause == "overdose" then
		surface.SetMaterial(glowMat)
		for i = 1, 5 do
			local col = HSVToColor((time * 20 + i * 72) % 360, 0.6, 1)
			local size = h * (0.45 + 0.2 * math.sin(time * 0.3 + i))
			local x = w * (0.5 + 0.35 * math.sin(time * 0.13 + i * 1.7))
			local y = h * (0.5 + 0.3 * math.cos(time * 0.11 + i * 2.3))
			surface.SetDrawColor(col.r, col.g, col.b, 30 * c)
			surface.DrawTexturedRect(x - size * 0.5, y - size * 0.5, size, size)
		end
	end
end

local function drawShader(mat)
	render.UpdateScreenEffectTexture()
	render.SetMaterial(mat)
	render.DrawScreenQuad()
end

local function drawIncap(time, w, h, beat, org)
	if org.rhythm == "vf" then
		beat = math.abs(math.sin(time * 23) * math.sin(time * 37 + 1)) ^ 2
	elseif org.rhythm == "asystole" then
		beat = 0
	end

	local k = incapFrac
	local progress = math.Clamp((time - incapStart) / incapClose, 0, 1)
	local heart = math.Clamp((org.heartbeat or 60) / 80, 0.15, 1)

	incapMat:SetFloat("$c0_x", k)
	incapMat:SetFloat("$c0_y", math.min(beat * heart, 1))
	incapMat:SetFloat("$c0_z", time % 1000)
	incapMat:SetFloat("$c0_w", progress)
	incapMat:SetFloat("$c1_x", org.rhythm == "vf" and 1 or 0)
	drawShader(incapMat)

	surface.SetMaterial(glowMat)
	for i = 1, incapEmbers do
		local speed = 0.02 + hash(i, 4) * 0.03
		local rise = (hash(i, 5) + time * speed) % 1
		local x = w * (0.15 + hash(i, 6) * 0.7) + math.sin(time * 0.4 + i) * w * 0.02
		local y = h * (1.05 - rise * 1.1)
		local size = (8 + hash(i, 7) * 18) * (1 - rise * 0.6)
		local fade = math.sin(rise * math.pi)
		surface.SetDrawColor(200, 30, 10, 90 * fade * k * (1 - progress * 0.6))
		surface.DrawTexturedRect(x - size * 0.5, y - size * 0.5, size, size)
	end

end

hook.Add("HUDPaintBackground", "hg-otrub", function()
	if not IsValid(lply) or not lply:Alive() then return end

	local org = lply.organism
	if org and not org.otrub then
		local vt = org.rhythm == "vt"
		tunnelK = LerpFT(0.03, tunnelK, vt and tunnelVt or 0)
		hypoxiaK = LerpFT(0.03, hypoxiaK, ramp(org.o2 and org.o2[1] or 30, hypoxiaFrom, hypoxiaFull))
		lossK = LerpFT(0.03, lossK, ramp(org.blood or 5000, lossFrom, lossFull))

		if hypoxiaK > 0.03 or lossK > 0.03 then
			hypoxiaMat:SetFloat("$c0_x", hypoxiaK)
			hypoxiaMat:SetFloat("$c0_y", lossK)
			hypoxiaMat:SetFloat("$c0_z", CurTime() % 1000)
			hypoxiaMat:SetFloat("$c0_w", (1 - beatPhase) ^ 3)
			drawShader(hypoxiaMat)
		end

		if tunnelK > 0.04 then
			tunnelMat:SetFloat("$c0_x", tunnelK)
			tunnelMat:SetFloat("$c0_y", 0.6 + 0.3 * tunnelK)
			tunnelMat:SetFloat("$c0_z", CurTime() % 1000)
			tunnelMat:SetFloat("$c0_w", (1 - beatPhase) ^ 4)
			drawShader(tunnelMat)
		end
	else
		tunnelK, hypoxiaK, lossK = 0, 0, 0
	end

	if not org or not org.otrub or hg.otrubEntering or org.critical then return end

	local time = CurTime()
	local w, h = ScrW(), ScrH()
	local info = causes[cause] or causes.plain
	local g = info.glow
	local beat = (1 - beatPhase) ^ 4
	local flicker = 0.85 + 0.15 * math.sin(time * 7.3) * math.sin(time * 3.1)

	if incapFrac > 0.01 then
		drawIncap(time, w, h, beat, org)
		return
	end

	otrubMat:SetFloat("$c0_x", otrubBase + (1 - otrubBase) * depth)
	otrubMat:SetFloat("$c0_y", beat)
	otrubMat:SetFloat("$c0_z", time % 1000)
	otrubMat:SetFloat("$c0_w", flicker)
	otrubMat:SetFloat("$c1_x", g[1] / 255 * otrubGlow)
	otrubMat:SetFloat("$c1_y", g[2] / 255 * otrubGlow)
	otrubMat:SetFloat("$c1_z", g[3] / 255 * otrubGlow)
	otrubMat:SetFloat("$c1_w", cause == "overdose" and 1 or 0)
	drawShader(otrubMat)

	drawCause(0.3 + 0.7 * depth, time, w, h, beat)
end)

hook.Add("ModifyTinnitusFactor", "hg-otrub-wake", function()
	if incapFrac > 0 then return 100 * incapFrac end

	local t = CurTime() - wakeStart
	if t >= wakeTime then return end

	return wakeMuffle * (1 - math.ease.OutQuad(t / wakeTime))
end)

hook.Add("hg_AdjustMouseSensitivity", "hg-otrub-daze", function()
	local daze = 1 - math.Clamp((CurTime() - wakeStart) / dazeTime, 0, 1)
	if daze <= 0 then return end

	return Lerp(daze, 1, dazeSens)
end)

hook.Add("CreateMove", "hg-otrub-daze", function(cmd)
	local t = CurTime() - wakeStart
	if t >= dazeTime then return end

	if t < blockTime then
		cmd:RemoveKey(IN_ATTACK)
		cmd:RemoveKey(IN_ATTACK2)
	end

	if t < dazeTime * 0.5 then
		cmd:RemoveKey(IN_SPEED)
	end
end)

hook.Add("Player Spawn", "hg-otrub", function(ply)
	if ply != lply then return end
	reset()
end)
