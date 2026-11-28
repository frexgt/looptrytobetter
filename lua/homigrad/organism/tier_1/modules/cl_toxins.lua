-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_toxins.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local copyMat = CreateMaterial("hg_toxins_copy", "UnlitGeneric", {
	["$basetexture"] = "_rt_FullFrameFB",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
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

local state = {
	euphoria = 0,
	sedation = 0,
	miosis = 0,
	stim = 0,
	paralysis = 0,
	nerve = 0,
	cyanide = 0,
	overdose = 0,
}

local overdoseVolume = 0.7
local overdoseStation
local overdoseLoading = false

local vignetteSteps = 48
local lidSteps = 24

local function ramp(value, from, to)
	return math.Clamp((value - from) / (to - from), 0, 1)
end

local function getTargets(org)
	local analgesia = org.analgesia or 0

	return {
		euphoria = ramp(analgesia, 1, 2.2),
		sedation = ramp(analgesia, 2.2, 3.6),
		miosis = org.miosis or 0,
		stim = ramp(org.stimLoad or 0, 0.8, 2.5),
		paralysis = org.toxParalysis or 0,
		nerve = org.toxNerve or 0,
		cyanide = org.toxCyanide or 0,
		overdose = math.max(ramp(analgesia, 2, 3.6), ramp(org.stimLoad or 0, 1.2, 2.5)),
	}
end

local function stopOverdoseSound()
	if IsValid(overdoseStation) then overdoseStation:Stop() end
	overdoseStation = nil
	overdoseLoading = false
end

local function updateOverdoseSound(amount)
	if amount > 0 then
		if not overdoseLoading and (not IsValid(overdoseStation) or overdoseStation:GetState() != GMOD_CHANNEL_PLAYING) then
			overdoseLoading = true
			sound.PlayFile("sound/organism/overdose.MP3", "noblock noplay", function(station)
				overdoseLoading = false
				if not IsValid(station) then return end
				if state.overdose <= 0 then station:Stop() return end

				station:SetVolume(0)
				station:Play()
				station:SetTime(math.Rand(0, station:GetLength()))
				station:EnableLooping(true)
				overdoseStation = station
			end)
		end

		if IsValid(overdoseStation) then
			overdoseStation:SetVolume(amount * overdoseVolume * (hg.laststandDuck or 1) * (hg.incapDuck or 1))
		end
	elseif IsValid(overdoseStation) then
		stopOverdoseSound()
	end
end

local function drawCopy(alpha, x, y, w, h)
	render.UpdateScreenEffectTexture()
	copyMat:SetTexture("$basetexture", render.GetScreenEffectTexture())

	cam.Start2D()
		surface.SetMaterial(copyMat)
		surface.SetDrawColor(255, 255, 255, alpha)
		surface.DrawTexturedRect(x, y, w, h)
	cam.End2D()
end

local function drawVignette(strength, r, g, b)
	if strength <= 0.01 then return end

	local w, h = ScrW(), ScrH()
	local depthX, depthY = w * 0.3 / vignetteSteps, h * 0.3 / vignetteSteps

	cam.Start2D()
		for i = 0, vignetteSteps - 1 do
			local alpha = math.Clamp(strength * 255 * (1 - i / vignetteSteps) ^ 2 / 4, 0, 255)
			local y0, y1 = math.floor(i * depthY), math.floor((i + 1) * depthY)
			local x0, x1 = math.floor(i * depthX), math.floor((i + 1) * depthX)

			surface.SetDrawColor(r, g, b, alpha)
			surface.DrawRect(0, y0, w, y1 - y0)
			surface.DrawRect(0, h - y1, w, y1 - y0)
			surface.DrawRect(x0, 0, x1 - x0, h)
			surface.DrawRect(w - x1, 0, x1 - x0, h)
		end
	cam.End2D()
end

local function drawEyelids(amount)
	if amount <= 0.01 then return end

	local w, h = ScrW(), ScrH()
	local edge = math.floor(h * 0.5 * amount)
	local fade = h * 0.1 / lidSteps
	local soft = math.min(amount * 4, 1)

	cam.Start2D()
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(0, 0, w, edge)
		surface.DrawRect(0, h - edge, w, edge)

		for i = 0, lidSteps - 1 do
			local y0, y1 = edge + math.floor(i * fade), edge + math.floor((i + 1) * fade)

			surface.SetDrawColor(0, 0, 0, 255 * (1 - i / lidSteps) * soft)
			surface.DrawRect(0, y0, w, y1 - y0)
			surface.DrawRect(0, h - y1, w, y1 - y0)
		end
	cam.End2D()
end

local function resetTab()
	tab["$pp_colour_addr"] = 0
	tab["$pp_colour_addg"] = 0
	tab["$pp_colour_addb"] = 0
	tab["$pp_colour_brightness"] = 0
	tab["$pp_colour_contrast"] = 1
	tab["$pp_colour_colour"] = 1
end

hook.Add("Post Post Processing", "organism-toxins", function()
	local org = lply:Alive() and (lply.new_organism or lply.organism)
	local targets = org and getTargets(org)
	local otrub = org and org.otrub

	local active = false
	for name, value in pairs(state) do
		local target = targets and targets[name] or 0
		if otrub and name != "overdose" then target = 0 end

		value = LerpFT(0.03, value, target)
		if value < 0.005 then value = 0 else active = true end
		state[name] = value
	end

	updateOverdoseSound(state.overdose)

	if not active then return end

	local t = CurTime()
	local w, h = ScrW(), ScrH()
	local euphoria, sedation, miosis = state.euphoria, state.sedation, state.miosis
	local stim, paralysis, nerve, cyanide = state.stim, state.paralysis, state.nerve, state.cyanide

	local throb = math.max(math.sin(t * 7.5), 0) ^ 3
	local heartbeat = org and org.heartbeat or 70
	local beat = math.max(math.sin(t * heartbeat / 60 * math.pi * 2), 0) ^ 6

	resetTab()
	tab["$pp_colour_addr"] = 0.03 * euphoria + 0.04 * cyanide
	tab["$pp_colour_addg"] = 0.015 * euphoria
	tab["$pp_colour_brightness"] = -0.1 * sedation - 0.06 * paralysis - 0.04 * cyanide * throb
	tab["$pp_colour_contrast"] = 1 + 0.15 * stim + 0.1 * miosis
	tab["$pp_colour_colour"] = math.Clamp(1 + 0.15 * euphoria + 0.2 * cyanide - 0.4 * sedation - 0.5 * paralysis, 0.2, 1.5)
	DrawColorModify(tab)

	if euphoria > 0 then
		DrawBloom(0.65, 0.6 * euphoria, 8, 8, 1, 1, 1, 1, 1)
		DrawMotionBlur(0.15, 0.5 * euphoria, 0.02)
	end

	if stim > 0 then
		DrawSharpen(1 + stim * 2, 1.2)
	end

	if paralysis > 0 then
		DrawMotionBlur(0.05, 0.9 * paralysis, 0)
	end

	local blur = miosis * 0.4 + paralysis * 0.6 + nerve * 0.3
	if blur > 0 then
		DrawToyTown(2, math.min(blur, 1) * h * 0.5)
	end

	if nerve > 0 then
		local jitter = 4 * nerve
		drawCopy(110 * nerve, math.Rand(-jitter, jitter), math.Rand(-jitter, jitter), w, h)
	end

	if cyanide > 0 then
		local zoom = (4 + 10 * throb) * cyanide
		drawCopy(90 * cyanide * throb, -zoom, -zoom, w + zoom * 2, h + zoom * 2)
	end

	drawVignette(miosis * 0.9 + paralysis * 0.6 + cyanide * (0.25 + 0.15 * throb), 0, 0, 0)
	drawVignette(stim * (0.25 + 0.25 * beat), 120, 0, 0)

	local nod = math.max(math.sin(t * 0.6), 0) ^ 4
	drawEyelids(sedation * (0.15 + 0.3 * nod))
end)

hook.Add("Player Spawn", "organism-toxins", function(ply)
	if ply != lply then return end

	for name in pairs(state) do state[name] = 0 end
	stopOverdoseSound()
end)

hook.Add("Player_Death", "organism-toxins", function(ply)
	if ply != lply then return end

	stopOverdoseSound()
end)
