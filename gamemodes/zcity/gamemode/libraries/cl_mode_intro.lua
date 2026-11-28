-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\cl_mode_intro.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
zb.Intro = zb.Intro or {}
local I = zb.Intro

local function CreateFonts()
	surface.CreateFont("ZIntro_Title", {font = "Manrope", size = ScreenScaleH(30), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZIntro_TitleSmall", {font = "Manrope", size = ScreenScaleH(17), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZIntro_Label", {font = "Manrope", size = ScreenScaleH(6.5), weight = 700, extended = true, antialias = true})
	surface.CreateFont("ZIntro_Cine", {font = "ITC Garamond Book", size = ScreenScaleH(20), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZIntro_Role", {font = "ITC Garamond Book", size = ScreenScaleH(26), weight = 500, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "ZIntro_Fonts", CreateFonts)

local shadow = Color(0, 0, 0)
local ink = Color(255, 255, 255)

function I.Ease(t)
	return math.ease.OutCubic(math.Clamp(t, 0, 1))
end

function I.Spaced(text, font, x, y, spacing, col)
	surface.SetFont(font)
	local chars, widths, total = {}, {}, 0
	for _, code in utf8.codes(text) do
		chars[#chars + 1] = utf8.char(code)
	end
	for i, ch in ipairs(chars) do
		widths[i] = surface.GetTextSize(ch)
		total = total + widths[i] + (i < #chars and spacing or 0)
	end

	local function Pass(ox, oy, c)
		local cx = x - total / 2 + ox
		surface.SetTextColor(c)
		for i, ch in ipairs(chars) do
			surface.SetTextPos(cx, y + oy)
			surface.DrawText(ch)
			cx = cx + widths[i] + spacing
		end
	end

	shadow.a = col.a * 0.6
	Pass(2, 2, shadow)
	Pass(0, 0, col)
	return total
end

function I.Shadowed(text, font, x, y, col, ax, ay)
	shadow.a = col.a * 0.6
	draw.SimpleText(text, font, x + 1, y + 1, shadow, ax, ay)
	draw.SimpleText(text, font, x, y, col, ax, ay)
end

function I.Screen(t, fadeEnd, barsAt, barsLen)
	local w, h = ScrW(), ScrH()
	local fade = math.Clamp((fadeEnd or 7.5) - t, 0, 1)
	if fade > 0 then
		surface.SetDrawColor(0, 0, 0, 255 * fade)
		surface.DrawRect(-1, -1, w + 2, h + 2)
	end

	local bars = 1 - math.ease.InOutCubic(math.Clamp((t - (barsAt or 5.5)) / (barsLen or 2.5), 0, 1))
	local bh = math.ceil(h * 0.11 * bars)
	if bh <= 0 then return end
	surface.SetDrawColor(0, 0, 0, 255)
	surface.DrawRect(-1, -1, w + 2, bh + 1)
	surface.DrawRect(-1, h - bh, w + 2, bh + 2)
end

function I.Header(t, label, title, cx, y, at, alpha, compact)
	local appear = I.Ease((t - at) / 0.9)
	local a = appear * alpha
	if a <= 0 then return y end

	local font = compact and "ZIntro_TitleSmall" or "ZIntro_Title"
	surface.SetFont(font)
	local _, th = surface.GetTextSize("D")

	if label and label ~= "" then
		ink.a = 150 * a
		I.Spaced(string.upper(label), "ZIntro_Label", cx, y - ScreenScaleH(12), ScreenScaleH(3), ink)
	end

	ink.a = 255 * a
	local spacing = ScreenScaleH(compact and 2 or 3) + (1 - appear) * ScreenScaleH(compact and 9 or 14)
	local titleW = I.Spaced(string.upper(title), font, cx, y, spacing, ink)

	local line = titleW * I.Ease((t - at - 0.5) / 0.8)
	surface.SetDrawColor(255, 255, 255, 230 * a)
	surface.DrawRect(cx - line / 2, y + th + ScreenScaleH(4), line, math.max(ScreenScaleH(0.8), 2))

	return y + th + ScreenScaleH(10)
end

function I.Draw(t, spec)
	local start = spec.start or 0.8
	local outAt = spec.outAt or 7
	local out = 1 - math.Clamp((t - outAt) / (spec.outLen or 1.5), 0, 1)
	if out <= 0 then return end

	local cx = ScrW() * 0.5
	local sh = ScrH()

	if spec.dim then
		surface.SetDrawColor(0, 0, 0, 150 * out * I.Ease(t / 0.5))
		surface.DrawRect(-1, -1, ScrW() + 2, sh + 2)
	end

	I.Header(t, spec.label, spec.title, cx, sh * (spec.y or 0.34), start, out)

	local y = sh * 0.5

	if spec.role then
		local k = I.Ease((t - start - 1) / 1) * out
		if k > 0 then
			ink.a = 255 * k
			local ry = y + (1 - k) * ScreenScaleH(4)
			I.Shadowed(spec.role.text, "ZIntro_Role", cx, ry, ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			surface.SetFont("ZIntro_Role")
			local rw, rh = surface.GetTextSize(spec.role.text)
			local col = spec.role.color or color_white
			local line = rw * I.Ease((t - start - 1.4) / 0.7)
			surface.SetDrawColor(col.r, col.g, col.b, 255 * k)
			surface.DrawRect(cx - line / 2, ry + rh / 2 + ScreenScaleH(2), line, math.max(ScreenScaleH(0.8), 2))
		end
		y = y + ScreenScaleH(26)
	end

	if spec.line then
		local k = I.Ease((t - start - (spec.role and 2 or 1.4)) / 1.2) * out
		if k > 0 then
			ink.a = 255 * k
			I.Shadowed(spec.line, "ZIntro_Cine", cx, y + (1 - k) * ScreenScaleH(4), ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		y = y + ScreenScaleH(22)
	end

	if spec.rules then
		local k = I.Ease((t - start - (spec.role and 2.8 or 2.4)) / 0.8) * out
		if k > 0 then
			ink.a = 170 * k
			I.Spaced(string.upper(spec.rules), "ZIntro_Label", cx, y, ScreenScaleH(1), ink)
		end
	end

	if spec.pluv ~= false and hg.PluvTown and hg.PluvTown.Active then
		local a = I.Ease((t - start) / 0.9) * out
		surface.SetMaterial(hg.PluvTown.PluvMadness)
		surface.SetDrawColor(255, 255, 255, math.random(175, 255) * a / 2)
		surface.DrawTexturedRect(ScrW() * 0.25, sh * 0.2 - ScreenScale(15), ScrW() / 2, ScreenScale(30))
		draw.SimpleText("SOMEWHERE IN PLUVTOWN", "ZB_ScrappersLarge", ScrW() / 2, sh * 0.2 - ScreenScale(2), Color(0, 0, 0, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end
--да да это мега ленивая хуйня и что с того