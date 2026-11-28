-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_seizure.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local seizureStation
local seizureLoading = false
local seizureLerp = 0
local beat = 0
local beatSide = 1
local lastPhase

local flashTime, flashSize = 6, 9000
local flashPhases = {
	tonic = true,
	clonic = true,
}

local bandCount = 9
local bandOffsets = {}
for i = 1, bandCount do bandOffsets[i] = 0 end

local vignetteSteps = 48

local copyMat = CreateMaterial("hg_seizure_copy", "UnlitGeneric", {
	["$basetexture"] = "_rt_FullFrameFB",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$ignorez"] = 1
})

local freezeRT = GetRenderTarget("hg_seizure_freeze", ScrW(), ScrH())
local freezeMat = CreateMaterial("hg_seizure_freeze_mat", "UnlitGeneric", {
	["$basetexture"] = "hg_seizure_freeze",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$ignorez"] = 1
})
freezeMat:SetTexture("$basetexture", freezeRT)

local orbMat = Material("overlays/peripheralorboverlay.png")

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

local phaseIntensity = {
	aura = 0.6,
	tonic = 1,
	clonic = 1,
	postictal = 0.8,
}

local phaseVolume = {
	aura = 0.4,
	tonic = 1,
	clonic = 0.9,
}

local postictalTime = 25

local function getPhase(org)
	local time = CurTime()

	if org.seizureActive then
		if time < (org.seizureTonic or 0) then return "aura" end
		if time < (org.seizureClonic or 0) then return "tonic" end
		return "clonic"
	end

	if time < (org.seizurePostictal or 0) then return "postictal" end
end

local function stopSeizureSound()
	if IsValid(seizureStation) then seizureStation:Stop() end
	seizureStation = nil
	seizureLoading = false
end

local function updateSound(phase)
	local volume = phaseVolume[phase]

	if volume then
		if not seizureLoading and (not IsValid(seizureStation) or seizureStation:GetState() != GMOD_CHANNEL_PLAYING) then
			seizureLoading = true
			sound.PlayFile("sound/organism/seizure.MP3", "noblock noplay", function(station)
				seizureLoading = false
				if IsValid(station) then
					station:SetVolume(0)
					station:Play()
					station:SetTime(math.Rand(0, station:GetLength()))
					station:EnableLooping(true)
					seizureStation = station
				end
			end)
		end

		if IsValid(seizureStation) then
			seizureStation:SetVolume(math.Approach(seizureStation:GetVolume(), volume * (hg.laststandDuck or 1) * (hg.incapDuck or 1), FrameTime() * 0.8))
		end
	elseif IsValid(seizureStation) then
		seizureStation:SetVolume(math.Approach(seizureStation:GetVolume(), 0, FrameTime() * 0.3))
		if seizureStation:GetVolume() <= 0.01 then stopSeizureSound() end
	end
end

local function captureFrame()
	render.UpdateScreenEffectTexture()
	render.CopyTexture(render.GetScreenEffectTexture(), freezeRT)
end

local function getClonicBeat(org)
	local clonic = org.seizureClonic or 0
	local progress = math.Clamp((CurTime() - clonic) / math.max((org.seizureEnd or 0) - clonic, 0.1), 0, 1)
	local power = 1 - progress * 0.6

	beat = beat + FrameTime() / Lerp(progress, 0.16, 0.6)

	if beat >= 1 then
		beat = beat % 1
		beatSide = -beatSide

		for i = 1, bandCount do bandOffsets[i] = math.Rand(-1, 1) end
		captureFrame()

		ViewPunch(Angle(math.Rand(-1.5, 1.5) * power, math.Rand(-1.5, 1.5) * power, 0))
	end

	return (1 - beat) ^ 3, power
end

local function addFlash()
	local view = render.GetViewSetup(true)

	hg.AddFlash(view.origin, 1, view.origin + view.angles:Forward() * 64, flashTime, flashSize)
end

local function drawVignette(strength)
	if strength <= 0.01 then return end

	local w, h = ScrW(), ScrH()
	local depthX, depthY = w * 0.35 / vignetteSteps, h * 0.35 / vignetteSteps

	cam.Start2D()
		for i = 0, vignetteSteps - 1 do
			local y0, y1 = math.floor(i * depthY), math.floor((i + 1) * depthY)
			local x0, x1 = math.floor(i * depthX), math.floor((i + 1) * depthX)

			surface.SetDrawColor(0, 0, 0, math.Clamp(strength * 255 * (1 - i / vignetteSteps) ^ 2 / 3, 0, 255))
			surface.DrawRect(0, y0, w, y1 - y0)
			surface.DrawRect(0, h - y1, w, y1 - y0)
			surface.DrawRect(x0, 0, x1 - x0, h)
			surface.DrawRect(w - x1, 0, x1 - x0, h)
		end
	cam.End2D()
end

local function drawLive(alpha, x, y, w, h)
	render.UpdateScreenEffectTexture()
	copyMat:SetTexture("$basetexture", render.GetScreenEffectTexture())

	cam.Start2D()
		surface.SetMaterial(copyMat)
		surface.SetDrawColor(255, 255, 255, alpha)
		surface.DrawTexturedRect(x, y, w, h)
	cam.End2D()
end

local function drawFrozen(alpha, zoom, jitter)
	local w, h = ScrW(), ScrH()
	local dx, dy = w * zoom, h * zoom

	cam.Start2D()
		surface.SetMaterial(freezeMat)
		surface.SetDrawColor(255, 255, 255, alpha)
		surface.DrawTexturedRect(-dx + math.Rand(-jitter, jitter), -dy + math.Rand(-jitter, jitter), w + dx * 2, h + dy * 2)
	cam.End2D()
end

local function drawTearing(amount)
	local w, h = ScrW(), ScrH()

	render.UpdateScreenEffectTexture()
	copyMat:SetTexture("$basetexture", render.GetScreenEffectTexture())

	cam.Start2D()
		surface.SetMaterial(copyMat)
		surface.SetDrawColor(255, 255, 255, 255)

		for i = 1, bandCount do
			local y0, y1 = math.floor((i - 1) * h / bandCount), math.floor(i * h / bandCount)
			local shift = bandOffsets[i] * amount * w * 0.05

			surface.DrawTexturedRectUV(shift, y0, w, y1 - y0, 0, y0 / h, 1, y1 / h)
		end
	cam.End2D()
end

local function drawAura(k, t, phaseTime)
	local creep = math.Clamp(phaseTime / 3, 0, 1)

	DrawMotionBlur(0.04, 0.85 * k, 0.03)

	tab["$pp_colour_addr"] = 0.05 * k * creep
	tab["$pp_colour_addb"] = 0.07 * k * creep
	tab["$pp_colour_colour"] = 1 + 0.4 * k * creep
	tab["$pp_colour_contrast"] = 1 - 0.1 * k * creep
	DrawColorModify(tab)

	DrawMaterialOverlay("particle/warp4_warp_noz", 0.015 * k * creep)

	if not orbMat:IsError() then
		cam.Start2D()
			surface.SetMaterial(orbMat)
			surface.SetDrawColor(255, 255, 255, (math.sin(t * 1.5) + 1) * 0.5 * 150 * k)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
		cam.End2D()
	end

	drawVignette(0.4 * k * creep)
end

local function drawTonic(k, phaseTime, phaseLength)
	local hold = math.Clamp(phaseTime / 0.25, 0, 1)
	local progress = math.Clamp(phaseTime / math.max(phaseLength, 0.1), 0, 1)

	tab["$pp_colour_colour"] = 1 - 0.85 * k
	tab["$pp_colour_contrast"] = 1 + 0.3 * k
	DrawColorModify(tab)

	drawFrozen(235 * k * hold, 0.01 + 0.07 * progress, 2 * k)

	DrawToyTown(2, k * ScrH() * 0.4)
	drawVignette(k * (0.6 + 0.4 * progress))
end

local function drawClonic(k, org)
	local envelope, power = getClonicBeat(org)
	local amount = envelope * power * k

	tab["$pp_colour_colour"] = 1 - 0.6 * k
	tab["$pp_colour_contrast"] = 1 + 0.2 * k
	DrawColorModify(tab)

	drawTearing(amount)
	drawFrozen(180 * amount, 0.02 * envelope, 0)
	drawLive(90 * amount, beatSide * ScrW() * 0.015 * amount, 0, ScrW(), ScrH())

	DrawMotionBlur(0.25, 0.6 * k, 0.01)
	drawVignette(0.7 * k)
end

local function drawPostictal(k, t, left)
	local recovery = 1 - math.Clamp(left / postictalTime, 0, 1)
	local drift = math.sin(t * 0.4) * 0.5 + 0.5

	tab["$pp_colour_colour"] = 0.2 + 0.8 * recovery
	tab["$pp_colour_brightness"] = -0.08 * k
	DrawColorModify(tab)

	drawLive(110 * k, ScrW() * 0.02 * drift * k, ScrH() * 0.005 * drift * k, ScrW(), ScrH())

	DrawToyTown(2, k * ScrH() * (0.25 + 0.2 * math.sin(t * 0.7)))
	drawVignette(0.5 * k)
end

local function resetTab()
	tab["$pp_colour_addr"] = 0
	tab["$pp_colour_addg"] = 0
	tab["$pp_colour_addb"] = 0
	tab["$pp_colour_brightness"] = 0
	tab["$pp_colour_contrast"] = 1
	tab["$pp_colour_colour"] = 1
end

hook.Add("Post Post Processing", "organism-seizure", function()
	if not lply:Alive() then
		stopSeizureSound()
		seizureLerp = 0
		return
	end

	local org = lply.new_organism or lply.organism
	if not org then return end

	local t = CurTime()
	local phase = getPhase(org)
	local target = phaseIntensity[phase] or 0

	if phase == "postictal" then
		target = target * math.Clamp(((org.seizurePostictal or 0) - t) / 10, 0, 1)
	end

	updateSound(phase)

	if phase != lastPhase then
		lastPhase = phase
		if phase == "tonic" or phase == "clonic" then captureFrame() end
		if flashPhases[phase] and not org.otrub then addFlash() end
	end

	seizureLerp = LerpFT(0.08, seizureLerp, target)
	if seizureLerp < 0.01 or not phase then return end

	local k = seizureLerp
	resetTab()

	if phase == "aura" then
		drawAura(k, t, t - (org.seizureStart or t))
	elseif phase == "tonic" then
		drawTonic(k, t - (org.seizureTonic or t), (org.seizureClonic or t) - (org.seizureTonic or t))
	elseif phase == "clonic" then
		drawClonic(k, org)
	else
		drawPostictal(k, t, (org.seizurePostictal or t) - t)
	end
end)

hook.Add("Player_Death", "organism-seizure", function(ply)
	if ply != lply then return end

	stopSeizureSound()
	seizureLerp = 0
end)

hook.Add("Player Spawn", "organism-seizure", function(ply)
	if ply != lply then return end

	stopSeizureSound()
	seizureLerp = 0
end)
