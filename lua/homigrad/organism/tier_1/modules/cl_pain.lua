-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_pain.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local painFrom, painFull = 15, 120
local shockFrom, shockFull = 5, 40
local fadeFrom = 0.3
local spikeMin, spikeFull = 10, 40
local spikeDecay = 1.8
local agonyFrom, agonyFull = 80, 130
local winceMin, winceMax = 1.2, 3
local tremorRate = 0.08
local painMat = Material("effects/shaders/loop_pain")
local bloodMat = Material("effects/shaders/loop_bloodscreen")
local bloodPerSpike = 0.5
local bloodFade = 0.04
local bleedFrom, bleedFull = 3, 12
local bleedCover = 0.3
local radialMat = Material("effects/shaders/loop_radialblur")
local radialSpike = 0.5
local shaderFrom = 0.08

local painK = 0
local shockK = 0
local fadeK = 0
local agonyK = 0
local spike = 0
local bloodK = 0
local dripK = 0
local lastPain
local nextWince = 0
local nextTremor = 0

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

local edgeMat = CreateMaterial("hg_pain_edge", "UnlitGeneric", {
	["$basetexture"] = "vgui/white",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$vertexcolor"] = 1,
	["$ignorez"] = 1
})
local edgeSegs = 24

local function edgeVert(x, y, a)
	mesh.Position(Vector(x, y, 0))
	mesh.Color(0, 0, 0, math.Clamp(a, 0, 255))
	mesh.AdvanceVertex()
end

local function drawEdges(depth, alpha, w, h)
	local dx, dy = w * depth, h * depth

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
end

local function smooth(x)
	x = math.Clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function reset()
	painK, shockK, fadeK, agonyK, spike = 0, 0, 0, 0, 0
	bloodK, dripK = 0, 0
	lastPain = nil
end

local function drawShader(mat)
	render.UpdateScreenEffectTexture()
	render.SetMaterial(mat)
	render.DrawScreenQuad()
end

local function agonyMotion()
	local time = CurTime()

	if time >= nextTremor then
		nextTremor = time + tremorRate
		ViewPunch(Angle(math.Rand(-0.25, 0.25), math.Rand(-0.25, 0.25), math.Rand(-0.3, 0.3)) * agonyK)
	end

	if agonyK > 0.3 and time >= nextWince then
		nextWince = time + math.Rand(winceMin, winceMax) / agonyK
		spike = math.max(spike, 0.35 + 0.45 * agonyK)
		ViewPunch(Angle(math.Rand(2, 4), math.Rand(-1.5, 1.5), math.Rand(-3, 3)) * agonyK)
	end
end

local hitTime, hitDepth, hitAlpha = 0.45, 0.35, 230
local breathCooldown = 2
local limbFrom = 0.6
local hits = {}
local nextBreath = 0

local function playBreath()
	if CurTime() < nextBreath then return end
	nextBreath = CurTime() + breathCooldown

	local female = ThatPlyIsFemale(lply)
	surface.PlaySound(female and "breathing/inhale/female/inhale_0" .. math.random(5) .. ".wav" or "breathing/inhale/male/inhale_0" .. math.random(4) .. ".wav")
end

local function addHit(amount, weights)
	hits[#hits + 1] = {start = CurTime(), amount = amount, weights = weights}
	ViewPunch(Angle(amount * 3, 0, ((weights.right or 0) - (weights.left or 0)) * amount * 4))
	if amount >= 0.4 then playBreath() end
end

local function sideVert(x, y, a)
	mesh.Position(Vector(x, y, 0))
	mesh.Color(0, 0, 0, math.Clamp(a, 0, 255))
	mesh.AdvanceVertex()
end

local function drawSide(side, alpha, w, h)
	if alpha < 1 then return end

	local horizontal = side == "left" or side == "right"
	local depth = (horizontal and w or h) * hitDepth

	render.SetMaterial(edgeMat)
	mesh.Begin(MATERIAL_QUADS, edgeSegs)
	for i = 0, edgeSegs - 1 do
		local t0, t1 = i / edgeSegs, (i + 1) / edgeSegs
		local a0, a1 = alpha * (1 - t0) ^ 2, alpha * (1 - t1) ^ 2
		local d0, d1 = t0 * depth, t1 * depth

		if side == "left" then
			sideVert(d0, 0, a0) sideVert(d1, 0, a1) sideVert(d1, h, a1) sideVert(d0, h, a0)
		elseif side == "right" then
			sideVert(w - d1, 0, a1) sideVert(w - d0, 0, a0) sideVert(w - d0, h, a0) sideVert(w - d1, h, a1)
		elseif side == "top" then
			sideVert(0, d0, a0) sideVert(w, d0, a0) sideVert(w, d1, a1) sideVert(0, d1, a1)
		else
			sideVert(0, h - d1, a1) sideVert(w, h - d1, a1) sideVert(w, h - d0, a0) sideVert(0, h - d0, a0)
		end
	end
	mesh.End()
end

local function drawHits(w, h)
	local time = CurTime()

	for i = #hits, 1, -1 do
		local hit = hits[i]
		local u = (time - hit.start) / hitTime

		if u >= 1 then
			table.remove(hits, i)
		else
			local a = (1 - u) ^ 2 * hit.amount * hitAlpha
			for side, weight in pairs(hit.weights) do drawSide(side, a * weight, w, h) end
		end
	end
end

local function limbState(org, key)
	return math.max(org[key] or 0, org[key .. "dislocation"] and 0.8 or 0)
end

hook.Add("PlayerFootstep", "organism-pain-step", function(ply, pos, foot)
	if ply != lply or not IsFirstTimePredicted() then return end

	local org = lply:Alive() and (lply.new_organism or lply.organism)
	if not org or org.otrub then return end

	local side = foot == 0 and "l" or "r"
	local leg = limbState(org, side .. "leg")
	if leg < limbFrom then return end

	addHit(0.3 + 0.3 * smooth((leg - limbFrom) / (1 - limbFrom)), {bottom = 1, left = side == "l" and 0.5 or nil, right = side == "r" and 0.5 or nil})
end)

hook.Add("KeyPress", "organism-pain-arm", function(ply, key)
	if ply != lply or not IsFirstTimePredicted() or (key != IN_ATTACK and key != IN_ATTACK2) then return end

	local org = lply:Alive() and (lply.new_organism or lply.organism)
	if not org or org.otrub then return end

	local arm, side = limbState(org, "rarm"), "right"
	if key == IN_ATTACK2 or arm < limbFrom then
		local left = limbState(org, "larm")
		if left > arm then arm, side = left, "left" end
	end
	if arm < limbFrom then return end

	addHit(0.25 + 0.25 * smooth((arm - limbFrom) / (1 - limbFrom)), {[side] = 1})
end)

local function heartPulse(org)
	local bpm = math.Clamp(org.heartbeat or 90, 40, 200)
	return (1 - (CurTime() * bpm / 60) % 1) ^ 3
end

hook.Add("Post Post Processing", "organism-pain", function()
	if not IsValid(lply) or not lply:Alive() then reset() return end

	local org = lply.organism
	if not org or not org.brain or (org.otrub and not hg.otrubEntering) or hg.laststandIntroActive then reset() return end

	local pain = (org.laststand and org.laststandPain or org.pain) or 0
	local shock = (org.shock or 0) + (1 - (org.consciousness or 1)) * 40

	if lastPain and pain - lastPain > spikeMin then
		spike = math.max(spike, math.Clamp((pain - lastPain) / spikeFull, 0.3, 1))
		bloodK = math.min(bloodK + spike * bloodPerSpike, 1)
		dripK = 0
		ViewPunch(Angle(math.Rand(1, 2.5) * spike, math.Rand(-1, 1) * spike, 0))
	end
	lastPain = pain
	spike = math.max(spike - FrameTime() * spikeDecay, 0)

	painK = LerpFT(0.03, painK, smooth((pain - painFrom) / (painFull - painFrom)))
	shockK = LerpFT(0.03, shockK, smooth((shock - shockFrom) / (shockFull - shockFrom)))
	fadeK = LerpFT(0.02, fadeK, smooth(((org.painShock or 0) - fadeFrom) / (1 - fadeFrom)))
	agonyK = LerpFT(0.02, agonyK, smooth((pain - agonyFrom) / (agonyFull - agonyFrom)))

	bloodK = math.max(bloodK - FrameTime() * bloodFade, smooth(((org.bleed or 0) - bleedFrom) / (bleedFull - bleedFrom)) * bleedCover)
	dripK = math.min(dripK + FrameTime() * 0.08, 1)
	if bloodK > shaderFrom then
		bloodMat:SetFloat("$c0_x", bloodK)
		bloodMat:SetFloat("$c0_y", CurTime() % 1000)
		bloodMat:SetFloat("$c0_z", dripK * bloodK)
		drawShader(bloodMat)
	end

	local k = math.max(painK, shockK)
	if k < 0.01 and fadeK < 0.01 and spike < 0.01 and #hits == 0 then return end

	local pulse = agonyK > 0.01 and heartPulse(org) * agonyK or 0
	if agonyK > 0.01 then agonyMotion() end

	tab["$pp_colour_colour"] = 1 - 0.4 * k - 0.35 * agonyK - 0.3 * fadeK
	tab["$pp_colour_brightness"] = -0.04 * k - 0.06 * spike - 0.05 * pulse
	tab["$pp_colour_contrast"] = 1 + 0.05 * k + 0.1 * agonyK
	DrawColorModify(tab)

	local blur = math.min(k * 0.6 + agonyK * 0.4 + fadeK * 0.3, 1)
	local aberration = math.min(spike + agonyK * 0.4, 1)
	if blur > shaderFrom or aberration > shaderFrom or pulse > shaderFrom then
		painMat:SetFloat("$c0_x", blur)
		painMat:SetFloat("$c0_y", aberration)
		painMat:SetFloat("$c0_z", CurTime() % 1000)
		painMat:SetFloat("$c0_w", pulse)
		drawShader(painMat)
	end

	if spike > shaderFrom then
		radialMat:SetFloat("$c0_x", spike * radialSpike)
		radialMat:SetFloat("$c0_y", 0.5)
		radialMat:SetFloat("$c0_z", 0.5)
		radialMat:SetFloat("$c0_w", 1)
		drawShader(radialMat)
	end

	if agonyK > 0.05 then
		DrawToyTown(2, ScrH() * (0.2 + 0.1 * pulse) * agonyK)
	end

	local w, h = ScrW(), ScrH()
	local depth = 0.12 + 0.18 * k + 0.12 * agonyK + 0.1 * pulse + 0.35 * fadeK
	local alpha = 150 * k + 80 * pulse + 105 * fadeK + 60 * spike

	cam.Start2D()
		drawEdges(depth, alpha, w, h)
		drawHits(w, h)

		local cover = fadeK ^ 1.5 * 255 + spike * 70
		if cover > 1 then
			surface.SetDrawColor(0, 0, 0, math.min(cover, 255))
			surface.DrawRect(0, 0, w, h)
		end
	cam.End2D()
end)

hook.Add("Player Spawn", "organism-pain", function(ply)
	if ply == lply then reset() end
end)
