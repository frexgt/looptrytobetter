-- "addons\\loop\\lua\\homigrad\\hud\\cl_stamina.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local LOW = 0.3
local SHOW_BELOW = 0.98
local HOLD_TIME = 1.2
local STRIPE_SPEED = 0.6
local DEG_STEP = 2.5

local barsMode = ConVarExists("hg_stamina_bars") and GetConVar("hg_stamina_bars") or CreateClientConVar("hg_stamina_bars", "1", true, false, "Stamina bars style: 0 = off, 1 = around crosshair, 2 = bottom of screen", 0, 2)

local colOk = {base = Color(25, 125, 215), stripe = Color(60, 175, 245)}
local colLow = {base = Color(200, 130, 20), stripe = Color(245, 190, 60)}
--boii this is so dzielnica
local glowMat = CreateMaterial("hg_staminaarc_mesh", "UnlitGeneric", {
	["$basetexture"] = "vgui/white",
	["$translucent"] = 1,
	["$vertexalpha"] = 1,
	["$vertexcolor"] = 1,
	["$ignorez"] = 1
})
local whiteMat = Material("vgui/white")

surface.CreateFont("HG_StaminaLabel", {font = "Manrope", size = ScreenScaleH(4.2), weight = 800, extended = true, antialias = true})

local bars = {
	{name = "STAMINA", center = 0, span = 80, fromStart = false, get = function(st) return st[1], st.max or 180 end},
	{name = "ARMS", center = 180, span = 80, fromStart = true, get = function(st) return st.arms or 300, 300 end},
	{name = "LEGS", center = 90, span = 60, fromStart = true, get = function(st) return st.legs or 170, 170 end},
}

for _, bar in ipairs(bars) do
	bar.shown = 1
	bar.alpha = 0
	bar.low = 0
	bar.lastSpend = 0
end

local poly = {{}, {}, {}, {}}
local cx, cy, inner, outer = 0, 0, 0, 0

local function px(r, deg)
	local a = math.rad(deg)
	return cx + math.cos(a) * r, cy + math.sin(a) * r
end

local function quad(o0, o1, i1, i0)
	poly[1].x, poly[1].y = px(outer, o0)
	poly[2].x, poly[2].y = px(outer, o1)
	poly[3].x, poly[3].y = px(inner, i1)
	poly[4].x, poly[4].y = px(inner, i0)
	surface.DrawPoly(poly)
end

local function band(from, to)
	if to <= from then return end
	local steps = math.max(math.ceil((to - from) / DEG_STEP), 1)
	for i = 0, steps - 1 do
		local a0 = from + (to - from) * i / steps
		local a1 = from + (to - from) * (i + 1) / steps
		quad(a0, a1, a1, a0)
	end
end

local function vertex(r, deg, a)
	local x, y = px(r, deg)
	mesh.Position(Vector(x, y, 0))
	mesh.Color(255, 255, 255, a)
	mesh.AdvanceVertex()
end

local function drawArcBar(bar, thick, a)
	local half = bar.span / 2
	local from, to = bar.center - half, bar.center + half
	local value = bar.shown
	local fillFrom, fillTo = from, to
	if bar.fromStart then fillTo = from + bar.span * value else fillFrom = to - bar.span * value end

	draw.NoTexture()
	inner, outer = bar.r - thick / 2 - 1, bar.r + thick / 2 + 1
	surface.SetDrawColor(0, 0, 0, 120 * a)
	band(from, to)
	inner, outer = bar.r - thick / 2, bar.r + thick / 2
	surface.SetDrawColor(255, 255, 255, 14 * a)
	band(from, to)

	if fillTo - fillFrom <= 0.05 then return end

	local low = bar.low
	local pulse = low * (0.5 + 0.5 * math.sin(RealTime() * 6))
	local fa = 235 * a * (1 - pulse * 0.3)

	surface.SetDrawColor(Lerp(low, colOk.base.r, colLow.base.r), Lerp(low, colOk.base.g, colLow.base.g), Lerp(low, colOk.base.b, colLow.base.b), fa)
	band(fillFrom, fillTo)

	local degPerPx = 180 / (math.pi * bar.r)
	local sw = thick * 0.9 * degPerPx
	local skew = thick * degPerPx
	local period = sw * 2
	local offset = (RealTime() * STRIPE_SPEED * period) % period

	surface.SetDrawColor(Lerp(low, colOk.stripe.r, colLow.stripe.r), Lerp(low, colOk.stripe.g, colLow.stripe.g), Lerp(low, colOk.stripe.b, colLow.stripe.b), fa)
	for s = fillFrom - period - skew + offset, fillTo, period do
		local o0, o1 = math.Clamp(s, fillFrom, fillTo), math.Clamp(s + sw, fillFrom, fillTo)
		local i0, i1 = math.Clamp(s + skew, fillFrom, fillTo), math.Clamp(s + sw + skew, fillFrom, fillTo)
		if o1 > o0 or i1 > i0 then quad(o0, o1, i1, i0) end
	end

	local gw = math.min(thick * 4 * degPerPx, fillTo - fillFrom)
	local edge = bar.fromStart and fillTo or fillFrom
	local dir = bar.fromStart and -1 or 1
	local steps = 6
	local ga = 170 * a

	render.SetMaterial(glowMat)
	mesh.Begin(MATERIAL_QUADS, steps)
	for i = 0, steps - 1 do
		local d0, d1 = edge + dir * gw * i / steps, edge + dir * gw * (i + 1) / steps
		local a0, a1 = ga * (1 - i / steps), ga * (1 - (i + 1) / steps)
		local lo, hi, alo, ahi = d0, d1, a0, a1
		if hi < lo then lo, hi, alo, ahi = d1, d0, a1, a0 end
		vertex(outer, lo, alo)
		vertex(outer, hi, ahi)
		vertex(inner, hi, ahi)
		vertex(inner, lo, alo)
	end
	mesh.End()
end

local function drawFlatBar(bar, w, h, a)
	local x, y = ScrW() / 2 - w / 2, bar.y
	local fill = w * bar.shown

	draw.NoTexture()
	surface.SetDrawColor(0, 0, 0, 120 * a)
	surface.DrawRect(x - 1, y - 1, w + 2, h + 2)
	surface.SetDrawColor(255, 255, 255, 14 * a)
	surface.DrawRect(x, y, w, h)

	if fill <= 0.5 then return end

	local low = bar.low
	local pulse = low * (0.5 + 0.5 * math.sin(RealTime() * 6))
	local fa = 235 * a * (1 - pulse * 0.3)

	surface.SetDrawColor(Lerp(low, colOk.base.r, colLow.base.r), Lerp(low, colOk.base.g, colLow.base.g), Lerp(low, colOk.base.b, colLow.base.b), fa)
	surface.DrawRect(x, y, fill, h)

	local sw = h * 1.2
	local period = sw * 2.2
	local offset = (RealTime() * STRIPE_SPEED * period) % period

	surface.SetMaterial(whiteMat)
	surface.SetDrawColor(Lerp(low, colOk.stripe.r, colLow.stripe.r), Lerp(low, colOk.stripe.g, colLow.stripe.g), Lerp(low, colOk.stripe.b, colLow.stripe.b), fa)
	render.SetScissorRect(x, y, x + fill, y + h, true)
	for s = -period - h + offset, fill + period, period do
		surface.DrawTexturedRectRotated(x + s, y + h / 2, sw, h * 3, -30)
	end
	render.SetScissorRect(0, 0, 0, 0, false)

	local gw = math.min(h * 5, fill)
	local ga = 210 * a
	local steps = 8

	render.SetMaterial(glowMat)
	mesh.Begin(MATERIAL_QUADS, steps)
	for i = 0, steps - 1 do
		local gx0 = x + fill - gw * i / steps
		local gx1 = x + fill - gw * (i + 1) / steps
		local a0 = ga * (1 - i / steps)
		local a1 = ga * (1 - (i + 1) / steps)

		mesh.Position(Vector(gx0, y - 1, 0))
		mesh.Color(255, 255, 255, a0)
		mesh.AdvanceVertex()
		mesh.Position(Vector(gx1, y - 1, 0))
		mesh.Color(255, 255, 255, a1)
		mesh.AdvanceVertex()
		mesh.Position(Vector(gx1, y + h + 1, 0))
		mesh.Color(255, 255, 255, a1)
		mesh.AdvanceVertex()
		mesh.Position(Vector(gx0, y + h + 1, 0))
		mesh.Color(255, 255, 255, a0)
		mesh.AdvanceVertex()
	end
	mesh.End()

	draw.SimpleText(bar.name, "HG_StaminaLabel", x + h * 0.6 + 1, y + h / 2 + 1, Color(0, 0, 0, 180 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(bar.name, "HG_StaminaLabel", x + h * 0.6, y + h / 2, Color(255, 255, 255, 235 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

hook.Add("HUDPaint", "HG_StaminaArc", function()
	local mode = barsMode:GetInt()
	local ply = LocalPlayer()
	if mode == 0 or not IsValid(ply) or not ply:Alive() then
		for _, bar in ipairs(bars) do
			bar.alpha = 0
			bar.lastValue = nil
		end
		return
	end

	local org = ply.new_organism or ply.organism
	local st = org and org.stamina
	if not st or not isnumber(st[1]) then return end

	local now = RealTime()
	local r = ScreenScaleH(30)
	local thick = math.max(ScreenScaleH(2.4), 5)
	cx, cy = ScrW() / 2, ScrH() / 2

	local flat = mode == 2
	local fw, fh = ScreenScaleH(90), math.max(ScreenScaleH(5), 10)
	local fy = ScrH() * 0.9

	for i, bar in ipairs(bars) do
		local cur, max = bar.get(st)
		local value = math.Clamp((cur or 0) / math.max(max or 1, 1), 0, 1)

		if bar.lastValue and value < bar.lastValue - 0.0005 then bar.lastSpend = now end
		bar.lastValue = value

		local visible = (value < SHOW_BELOW or now - bar.lastSpend < HOLD_TIME) and not org.otrub
		bar.alpha = LerpFT(visible and 0.15 or 0.05, bar.alpha, visible and 1 or 0)
		bar.shown = LerpFT(0.2, bar.shown, value)
		bar.low = LerpFT(0.1, bar.low, value < LOW and 1 or 0)
		bar.r = r

		if bar.alpha >= 0.01 then
			if flat then
				bar.y = fy + (i - 1) * (fh + ScreenScaleH(2))
				drawFlatBar(bar, fw, fh, bar.alpha)
			else
				drawArcBar(bar, thick, bar.alpha)
			end
		end
	end
end)
