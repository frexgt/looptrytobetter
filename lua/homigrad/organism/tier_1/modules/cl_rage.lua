-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_rage.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local station
local loading = false
local rageTarget = 0
local rageK = 0
local rageLerp = 0
local bpm = 117
local lastBeat = 0

local rageDur = 44
local softTime = 14
local fadeTime = 9
local softK = 0.35

local edgeMat = CreateMaterial("hg_rage_edge", "UnlitGeneric", {
	["$basetexture"] = "vgui/white",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$vertexcolor"] = 1,
	["$ignorez"] = 1
})
local edgeSegs = 24

local function edgeVert(x, y, a)
	mesh.Position(Vector(x, y, 0))
	mesh.Color(255, 255, 255, math.Clamp(a, 0, 255))
	mesh.AdvanceVertex()
end

local function drawEdges(k, beat, w, h)
	if k <= 0.01 then return end

	local depth = 0.18 + 0.12 * k
	local dx, dy = w * depth, h * depth
	local alpha = 210 * k * (0.65 + 0.35 * beat)

	cam.Start2D()
		render.SetMaterial(edgeMat)
		mesh.Begin(MATERIAL_QUADS, edgeSegs * 4)
		for i = 0, edgeSegs - 1 do
			local t0, t1 = i / edgeSegs, (i + 1) / edgeSegs
			local a0 = alpha * (1 - t0) ^ 2
			local a1 = alpha * (1 - t1) ^ 2

			edgeVert(0, t0 * dy, a0)
			edgeVert(w, t0 * dy, a0)
			edgeVert(w, t1 * dy, a1)
			edgeVert(0, t1 * dy, a1)

			edgeVert(0, h - t1 * dy, a1)
			edgeVert(w, h - t1 * dy, a1)
			edgeVert(w, h - t0 * dy, a0)
			edgeVert(0, h - t0 * dy, a0)

			edgeVert(t0 * dx, 0, a0)
			edgeVert(t1 * dx, 0, a1)
			edgeVert(t1 * dx, h, a1)
			edgeVert(t0 * dx, h, a0)

			edgeVert(w - t1 * dx, 0, a1)
			edgeVert(w - t0 * dx, 0, a0)
			edgeVert(w - t0 * dx, h, a0)
			edgeVert(w - t1 * dx, h, a1)
		end
		mesh.End()
	cam.End2D()
end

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

local function getRage()
	local org = IsValid(lply) and lply:Alive() and (lply.new_organism or lply.organism)
	if not org or (org.otrub and not hg.otrubEntering) then return 0, 0 end

	local rage = org.rage or 0
	local tEnd = org.rageLock
	local env

	if not tEnd then
		env = softK
	else
		local remaining = tEnd - CurTime()
		local elapsed = rageDur - remaining

		if remaining < fadeTime then
			env = math.max(remaining / fadeTime, 0)
		elseif elapsed < softTime then
			env = softK
		else
			env = 1
		end
	end

	return rage, rage * env
end

local function stopStation()
	if IsValid(station) then station:Stop() end
	station = nil
	loading = false
end

local function startStation()
	if IsValid(station) or loading then return end

	loading = true
	sound.PlayFile("sound/organism/rage.mp3", "noblock noplay", function(channel)
		loading = false

		if not IsValid(channel) then return end
		if rageTarget <= 0 then
			channel:Stop()
			return
		end

		station = channel
		channel:EnableLooping(true)
		channel:SetVolume(0)
		channel:Play()
	end)
end

hook.Add("Think", "hg.RageAmbient", function()
	rageTarget, rageK = getRage()

	local beat = math.floor(CurTime() * bpm / 60)
	if rageK > 0.05 and beat ~= lastBeat then
		lastBeat = beat
		local k = rageLerp
		local accent = beat % 4 == 0 and 1.75 or 1
		ViewPunch(Angle(math.Rand(-0.65, 0.65) * k * accent, math.Rand(-0.45, 0.45) * k * accent, math.Rand(-0.4, 0.4) * k))
	elseif rageK <= 0.05 then
		lastBeat = beat
	end

	if rageTarget > 0 then startStation() end
	if not IsValid(station) then return end

	local vol = Lerp(math.Clamp(FrameTime() * 3, 0, 1), station:GetVolume(), rageTarget * 0.6 * (hg.laststandDuck or 1) * (hg.incapDuck or 1))
	station:SetVolume(vol)

	if rageTarget <= 0 and vol <= 0.01 then stopStation() end
end)

hook.Add("Post Post Processing", "organism-rage", function()
	rageLerp = LerpFT(0.08, rageLerp, rageK)
	if rageLerp < 0.01 then return end

	local k = rageLerp
	local phase = (CurTime() * bpm / 60) % 1
	local beatEnv = (1 - phase) ^ 2
	local pulse = 0.85 + 0.15 * beatEnv

	tab["$pp_colour_addr"] = 0.16 * k * pulse
	tab["$pp_colour_addg"] = 0
	tab["$pp_colour_addb"] = 0
	tab["$pp_colour_brightness"] = -0.05 * k
	tab["$pp_colour_contrast"] = 1 + 0.12 * k
	tab["$pp_colour_colour"] = 1 - 0.3 * k
	DrawColorModify(tab)

	local w, h = ScrW(), ScrH()

	cam.Start2D()
		surface.SetDrawColor(160, 0, 0, 35 * k * pulse)
		surface.DrawRect(0, 0, w, h)
	cam.End2D()

	drawEdges(k, beatEnv, w, h)

	if k > 0.6 and beatEnv > 0.4 then
		DrawToyTown(1, h * 0.12 * k * beatEnv)
	end
end)

hook.Add("Player Spawn", "organism-rage", function(ply)
	if ply != lply then return end
	rageLerp = 0
end)
