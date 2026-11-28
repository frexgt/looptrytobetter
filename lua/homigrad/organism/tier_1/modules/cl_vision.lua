-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_vision.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local blurMat = Material("pp/blurscreen")
local blurPasses, blurMax = 3, 6
local sideDepth, sideAlpha = 0.45, 235
local blindFrom = 0.02
local occipitalBlind, occipitalLoss = 0.85, 0.9
local hitTime, hitAlpha = 2, 90
local edgeSegs = 24

local visL, visR = 1, 1
local lastL, lastR = 0, 0
local hitStart, hitSide

local edgeMat = CreateMaterial("hg_vision_edge", "UnlitGeneric", {
	["$basetexture"] = "vgui/white",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$vertexcolor"] = 1,
	["$ignorez"] = 1
})

local function vision(dmg, swell)
	if dmg >= 1 then return 0 end
	return (1 - dmg) * (1 - swell * 0.9)
end

local function vert(x, y, a)
	mesh.Position(Vector(x, y, 0))
	mesh.Color(0, 0, 0, math.Clamp(a, 0, 255))
	mesh.AdvanceVertex()
end

local function drawSide(left, strength, w, h)
	if strength < 0.01 then return end

	local depth = w * sideDepth * (0.5 + 0.5 * strength)
	local alpha = sideAlpha * strength

	render.SetMaterial(edgeMat)
	mesh.Begin(MATERIAL_QUADS, edgeSegs)
	for i = 0, edgeSegs - 1 do
		local t0, t1 = i / edgeSegs, (i + 1) / edgeSegs
		local a0, a1 = alpha * (1 - t0) ^ 2, alpha * (1 - t1) ^ 2
		local x0, x1 = t0 * depth, t1 * depth

		if left then
			vert(x0, 0, a0)
			vert(x1, 0, a1)
			vert(x1, h, a1)
			vert(x0, h, a0)
		else
			vert(w - x1, 0, a1)
			vert(w - x0, 0, a0)
			vert(w - x0, h, a0)
			vert(w - x1, h, a1)
		end
	end
	mesh.End()
end

local function drawBlur(amount, w, h)
	if amount < 0.01 then return end

	surface.SetMaterial(blurMat)
	surface.SetDrawColor(255, 255, 255, 255)

	for i = 1, blurPasses do
		blurMat:SetFloat("$blur", amount * blurMax * i / blurPasses)
		blurMat:Recompute()
		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect(0, 0, w, h)
	end
end

local function reset()
	visL, visR = 1, 1
	lastL, lastR = 0, 0
	hitStart = nil
end

hook.Add("Post Post Processing", "organism-vision", function()
	if not IsValid(lply) or not lply:Alive() then reset() return end

	local org = lply.new_organism
	if not org or (org.otrub and not hg.otrubEntering) then return end

	local dmgL, dmgR = org.eyeL or 0, org.eyeR or 0

	if dmgL > lastL + 0.01 then hitStart, hitSide = RealTime(), true end
	if dmgR > lastR + 0.01 then hitStart, hitSide = RealTime(), false end
	lastL, lastR = dmgL, dmgR

	visL = LerpFT(0.05, visL, vision(dmgL, org.eyeSwellL or 0))
	visR = LerpFT(0.05, visR, vision(dmgR, org.eyeSwellR or 0))

	local best = math.max(visL, visR)
	local occipital = org.brainOccipital or 0
	if occipital >= occipitalBlind then best = 0 else best = best * (1 - occipital * occipitalLoss) end
	local w, h = ScrW(), ScrH()

	cam.Start2D()
		if best <= blindFrom then
			surface.SetDrawColor(0, 0, 0, 255)
			surface.DrawRect(0, 0, w, h)
		else
			drawBlur(1 - best, w, h)
			drawSide(true, 1 - visL, w, h)
			drawSide(false, 1 - visR, w, h)
		end

		if hitStart then
			local u = (RealTime() - hitStart) / hitTime
			if u >= 1 then
				hitStart = nil
			else
				local a = (1 - u) ^ 2 * hitAlpha
				surface.SetDrawColor(120, 0, 0, a)
				if hitSide then
					surface.DrawRect(0, 0, w / 2, h)
				else
					surface.DrawRect(w / 2, 0, w / 2, h)
				end
			end
		end
	cam.End2D()
end)

hook.Add("Player Spawn", "organism-vision", function(ply)
	if ply == lply then reset() end
end)
