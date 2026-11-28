-- "addons\\loop\\lua\\homigrad\\cl_assault_banner.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg = hg or {}

local banner = {text = "", start = 0, till = 0, closing = false, closeStart = 0}

local OPEN_TIME = 0.45
local CLOSE_TIME = 0.35
local FLASH_TIME = 1.1

function hg.ShowAssaultBanner(text, dur)
	banner.text = string.upper(text or "POLICE ASSAULT IN PROGRESS")
	banner.start = CurTime()
	banner.till = dur and CurTime() + dur or math.huge
	banner.closing = false
end

function hg.HideAssaultBanner()
	if banner.till <= CurTime() or banner.closing then return end
	banner.closing = true
	banner.closeStart = CurTime()
	banner.till = CurTime() + CLOSE_TIME
end

function hg.IsAssaultBannerShown()
	return CurTime() < banner.till
end

concommand.Add("hg_assault_test", function()
	hg.ShowAssaultBanner("POLICE ASSAULT IN PROGRESS", 12)
end)

local function CreateFonts()
	surface.CreateFont("HG_Assault", {font = "Manrope", size = ScreenScaleH(10), weight = 700, extended = true, antialias = true})
	surface.CreateFont("HG_AssaultIcon", {font = "Manrope", size = ScreenScaleH(9), weight = 800, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "hg_assault_banner_fonts", CreateFonts)

local yellow = Color(255, 214, 54)
local bg = Color(34, 28, 4)
local black = Color(10, 10, 8)
local gradientL = Material("vgui/gradient-l")
local gradientR = Material("vgui/gradient-r")

local tri = {{}, {}, {}}

local function DrawTriangle(cx, cy, r, col)
	tri[1].x, tri[1].y = cx, cy - r
	tri[2].x, tri[2].y = cx + r * 1.08, cy + r * 0.8
	tri[3].x, tri[3].y = cx - r * 1.08, cy + r * 0.8
	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawPoly(tri)
end

local function DrawBrackets(x, y, w, h, len, thick, off, col)
	surface.SetDrawColor(col)
	local l, t, r, b = x - off, y - off, x + w + off, y + h + off
	surface.DrawRect(l, t, len, thick)
	surface.DrawRect(l, t, thick, len)
	surface.DrawRect(r - len, t, len, thick)
	surface.DrawRect(r - thick, t, thick, len)
	surface.DrawRect(l, b - thick, len, thick)
	surface.DrawRect(l, b - len, thick, len)
	surface.DrawRect(r - len, b - thick, len, thick)
	surface.DrawRect(r - thick, b - len, thick, len)
end

hook.Add("HUDPaint", "hg_assault_banner", function()
	local now = CurTime()
	if now > banner.till then return end

	local t = now - banner.start
	local open = math.ease.OutCubic(math.Clamp(t / OPEN_TIME, 0, 1))
	if banner.closing then
		open = open * (1 - math.ease.InCubic(math.Clamp((now - banner.closeStart) / CLOSE_TIME, 0, 1)))
	elseif banner.till ~= math.huge then
		open = open * math.Clamp((banner.till - now) / CLOSE_TIME, 0, 1)
	end

	local flash = 1
	if t < FLASH_TIME then
		flash = (math.floor(t * 9) % 2 == 0) and 1 or 0.35
	end

	local w = ScrW()
	local m = ScreenScaleH(10)
	local bh = ScreenScaleH(17)
	local gap = ScreenScaleH(3)
	local fullW = ScreenScaleH(210)

	local ix = w - m - bh
	local iy = m
	local bw = fullW * open
	local x = ix - gap - bw
	local alpha = 255 * math.min(open * 3, 1)

	surface.SetDrawColor(yellow.r, yellow.g, yellow.b, alpha)
	surface.DrawRect(ix, iy, bh, bh)
	DrawTriangle(ix + bh / 2, iy + bh * 0.5, bh * 0.34, Color(black.r, black.g, black.b, alpha))
	local markW, markX = math.max(ScreenScaleH(1.4), 2), ix + bh / 2
	surface.SetDrawColor(yellow.r, yellow.g, yellow.b, alpha)
	surface.DrawRect(markX - markW / 2, iy + bh * 0.36, markW, bh * 0.2)
	surface.DrawRect(markX - markW / 2, iy + bh * 0.62, markW, markW)

	if bw < 2 then return end

	surface.SetDrawColor(bg.r, bg.g, bg.b, 235 * open)
	surface.DrawRect(x, iy, bw, bh)

	if flash < 1 then
		surface.SetDrawColor(yellow.r, yellow.g, yellow.b, 60 * open)
		surface.DrawRect(x, iy, bw, bh)
	end

	local lineA = 255 * open * flash

	local chunk = banner.text .. "     ///     "
	surface.SetFont("HG_Assault")
	local cw = math.max(surface.GetTextSize(chunk), 1)
	local scroll = (now * ScreenScaleH(48)) % cw
	local textY = iy + bh / 2
	local textCol = Color(yellow.r, yellow.g, yellow.b, lineA)

	local px, py = x + ScreenScaleH(3), iy
	render.SetScissorRect(px, py, x + bw - ScreenScaleH(3), py + bh, true)
		local start = x + bw - scroll
		for i = 0, math.ceil(bw / cw) + 1 do
			draw.SimpleText(chunk, "HG_Assault", start - i * cw, textY, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	render.SetScissorRect(0, 0, 0, 0, false)

	local fadeW = math.min(ScreenScaleH(18), bw * 0.25)
	surface.SetDrawColor(bg.r, bg.g, bg.b, 255 * open)
	surface.SetMaterial(gradientL)
	surface.DrawTexturedRect(x, iy, fadeW, bh)
	surface.SetMaterial(gradientR)
	surface.DrawTexturedRect(x + bw - fadeW, iy, fadeW, bh)

	surface.SetDrawColor(yellow.r, yellow.g, yellow.b, lineA)
	surface.DrawOutlinedRect(x, iy, bw, bh, 1)
	DrawBrackets(x, iy, bw, bh, ScreenScaleH(3), math.max(ScreenScaleH(0.8), 2), ScreenScaleH(1.6), Color(yellow.r, yellow.g, yellow.b, lineA))
end)
