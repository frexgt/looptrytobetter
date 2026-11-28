-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike\\derma\\cl_0_cs_common.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
zb.CS = zb.CS or {ct = 0, t = 0, maxRounds = 5, round = 0}
local CS = zb.CS

CS.Colors = {
	[1] = Color(110, 155, 220),
	[0] = Color(225, 185, 95),
	[3] = Color(170, 170, 170),
}

CS.TeamNames = {
	[1] = "COUNTER-TERRORISTS",
	[0] = "TERRORISTS",
}

CS.TeamIcons = {
	[1] = Material("killfeed/cs/team_ct"),
	[0] = Material("killfeed/cs/team_t"),
}
CS.C4Icon = Material("killfeed/cs/c4_icon.png", "smooth mips")
CS.C4Rays = Material("killfeed/cs/c4_rays.png", "smooth mips")

function CS.DrawTeamIcon(teamID, x, y, size, alpha)
	local mat = CS.TeamIcons[teamID]
	if not mat or mat:IsError() then return false end
	surface.SetMaterial(mat)
	surface.SetDrawColor(255, 255, 255, alpha or 255)
	surface.DrawTexturedRect(x, y, size, size)
	return true
end

function CS.TeamColor(teamID, alpha)
	local col = CS.Colors[teamID] or CS.Colors[3]
	return Color(col.r, col.g, col.b, alpha or 255)
end

local function CreateFonts()
	surface.CreateFont("CS_Big", {font = "Manrope", size = ScreenScaleH(17), weight = 800, extended = true, antialias = true})
	surface.CreateFont("CS_Mid", {font = "Manrope", size = ScreenScaleH(11), weight = 800, extended = true, antialias = true})
	surface.CreateFont("CS_Text", {font = "Manrope", size = ScreenScaleH(8), weight = 700, extended = true, antialias = true})
	surface.CreateFont("CS_Small", {font = "Manrope", size = ScreenScaleH(6.5), weight = 700, extended = true, antialias = true})
	surface.CreateFont("CS_Money", {font = "Manrope", size = ScreenScaleH(14), weight = 800, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "CS_Fonts", CreateFonts)

function CS.GetBomb()
	for _, ent in ipairs(ents.FindByClass("bomb")) do
		if IsValid(ent) then return ent end
	end
end

local mvpGold = Color(230, 190, 90)

function zb.DrawMVPBanner(mvp, t, alpha)
	if not zb.IsCSMode() then return false end

	local banner = CS.banner
	local targetY = ScrH() * 0.2
	if banner and CurTime() - banner.start < banner.dur then
		targetY = targetY + ScreenScaleH(banner.sub and 30 or 22) + ScreenScaleH(4)
	end
	CS.mvpY = CS.mvpY and Lerp(FrameTime() * 10, CS.mvpY, targetY) or targetY

	local open = math.ease.OutCubic(math.Clamp(t / 0.25, 0, 1)) * alpha
	local w = ScreenScaleH(240) * (0.6 + 0.4 * open)
	local h = ScreenScaleH(22)
	local x, y = ScrW() / 2 - w / 2, CS.mvpY

	local ent = mvp.ent
	local col = IsValid(ent) and ent.Team and CS.TeamColor(ent:Team()) or mvpGold
	local line = math.max(ScreenScaleH(1), 1)

	surface.SetDrawColor(10, 10, 10, 210 * open)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(col.r, col.g, col.b, 255 * open)
	surface.DrawRect(x, y, w, line)
	surface.DrawRect(x, y + h - line, w, line)

	local name = hg.InvUI.FitText(mvp.name or mvp.nick or "", "CS_Text", w * 0.5)
	local label = string.upper(mvp.label or "")
	surface.SetFont("CS_Small")
	local tagW = surface.GetTextSize("MVP   ")
	surface.SetFont("CS_Text")
	local nameW = surface.GetTextSize(name)
	surface.SetFont("CS_Small")
	local labelW = label ~= "" and surface.GetTextSize("   ·   " .. label) or 0

	local cx = ScrW() / 2 - (tagW + nameW + labelW) / 2
	local cy = y + h / 2
	draw.SimpleText("MVP", "CS_Small", cx, cy, Color(mvpGold.r, mvpGold.g, mvpGold.b, 255 * open), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(name, "CS_Text", cx + tagW, cy, Color(col.r, col.g, col.b, 255 * open), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	if label ~= "" then
		draw.SimpleText("   ·   " .. label, "CS_Small", cx + tagW + nameW, cy, Color(255, 255, 255, 200 * open), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	return true
end

function CS.ShowBanner(title, sub, color, duration, teamIcon)
	CS.banner = {title = title, sub = sub, color = color or color_white, start = CurTime(), dur = duration or 4, teamIcon = teamIcon}
end

hook.Add("HUDPaint", "CS_Banner", function()
	local banner = CS.banner
	if not banner or not zb.IsCSMode() then return end

	local t = CurTime() - banner.start
	if t > banner.dur then
		CS.banner = nil
		return
	end

	local open = math.ease.OutCubic(math.Clamp(t / 0.25, 0, 1)) * math.Clamp((banner.dur - t) / 0.4, 0, 1)
	local w = ScreenScaleH(240) * (0.6 + 0.4 * open)
	local h = ScreenScaleH(banner.sub and 30 or 22)
	local x, y = ScrW() / 2 - w / 2, ScrH() * 0.2

	surface.SetDrawColor(10, 10, 10, 210 * open)
	surface.DrawRect(x, y, w, h)

	local col = banner.color
	surface.SetDrawColor(col.r, col.g, col.b, 255 * open)
	surface.DrawRect(x, y, w, math.max(ScreenScaleH(1.5), 2))
	surface.DrawRect(x, y + h - math.max(ScreenScaleH(1.5), 2), w, math.max(ScreenScaleH(1.5), 2))

	local titleY = banner.sub and y + h * 0.4 or y + h / 2
	draw.SimpleText(banner.title, "CS_Mid", ScrW() / 2, titleY, Color(col.r, col.g, col.b, 255 * open), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	if banner.teamIcon then
		local size = h * 0.8
		CS.DrawTeamIcon(banner.teamIcon, x + ScreenScaleH(6), y + (h - size) / 2, size, 255 * open)
		CS.DrawTeamIcon(banner.teamIcon, x + w - ScreenScaleH(6) - size, y + (h - size) / 2, size, 255 * open)
	end
	if banner.sub then
		draw.SimpleText(banner.sub, "CS_Small", ScrW() / 2, y + h * 0.76, Color(255, 255, 255, 200 * open), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end)
