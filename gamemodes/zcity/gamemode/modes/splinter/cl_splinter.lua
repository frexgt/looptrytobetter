-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\splinter\\cl_splinter.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
MODE.name = "sc"

local MODE = MODE

local sw, sh = ScrW(), ScrH()

net.Receive("sc_start", function()
	surface.PlaySound("infiltration_round.wav")
	zb.rtype = net.ReadString()
	hg.DynaMusic:Start( "splinter_cell" )
	zb.RemoveFade()
end)

local teams = {
	[0] = {
		objective = "Steal the suitcase and escape with it or kill all guards.",
		name = "an Infiltrator",
		color = Color(39, 233, 0)
	},
	[1] = {
		objective = "Protect the suitcases or kill the infiltrator.",
		name = "a Guard",
		color = Color(35, 150, 196)
	},
}

hook.Add( "StartCommand", "SC_DisallowMoveOrShoting", function(ply, mv)
	if zb.CROUND == "sc" and (zb.ROUND_START or 0) + MODE.GraceTime > CurTime() then
		mv:RemoveKey(IN_ATTACK)
		mv:RemoveKey(IN_ATTACK2)
		mv:RemoveKey(IN_FORWARD)
		mv:RemoveKey(IN_BACK)
		mv:RemoveKey(IN_MOVELEFT)
		mv:RemoveKey(IN_MOVERIGHT)
	end
end)

local function RequestClassMenu()
	if zb.CROUND ~= "sc" then return end
	if IsValid(SC_OpenedClassMenu) then return end

	net.Start("sc_openmenu_request")
	net.SendToServer()
end

hook.Add("PlayerButtonDown", "SC_OpenClassMenu", function(ply, btn)
	if ply ~= LocalPlayer() or btn ~= KEY_F3 then return end

	RequestClassMenu()
end)

hook.Add("PlayerBindPress", "SC_OpenClassMenuBind", function(ply, bind, pressed)
	if not pressed then return end
	if bind ~= "gmod_undo" then return end
	if input.IsKeyDown(KEY_F3) then return end -- защита от двойного вызова

	RequestClassMenu()
end)

function MODE:RenderScreenspaceEffects()
	if zb.ROUND_START + 7.5 < CurTime() then return end

	local fade = math.Clamp(zb.ROUND_START + 7.5 - CurTime(), 0, 1)
	surface.SetDrawColor(0, 0, 0, 255 * fade)
	surface.DrawRect(-2, -2, ScrW() + 4, ScrH() + 4)
end

local function CreateFonts()
	surface.CreateFont("ZB_SCIntroRole", {font = "ITC Garamond Book", size = ScreenScaleH(38), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_SCIntroName", {font = "ITC Garamond Book", size = ScreenScaleH(20), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_SCIntroLine", {font = "ITC Garamond Book", size = ScreenScaleH(13), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_SCIntroHead", {font = "Manrope", size = ScreenScaleH(8), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_SCIntroTag", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
	surface.CreateFont("ZB_SCTime", {font = "Manrope", size = ScreenScaleH(12), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_SCWorld", {font = "Manrope", size = 96, weight = 800, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "ZB_SCFonts", function()
	sw, sh = ScrW(), ScrH()
	CreateFonts()
end)

local function Stage(t, start, length)
	return math.ease.OutCubic(math.Clamp((t - start) / length, 0, 1))
end

local function Wrap(text, font, maxW)
	surface.SetFont(font)
	local lines, line = {}, ""
	for word in string.gmatch(text, "%S+") do
		local test = line == "" and word or line .. " " .. word
		if line ~= "" and surface.GetTextSize(test) > maxW then
			lines[#lines + 1] = line
			line = word
		else
			line = test
		end
	end
	if line ~= "" then lines[#lines + 1] = line end
	return lines
end

local function DrawTracked(text, font, cx, y, spacing, col, progress)
	surface.SetFont(font)
	local total = 0
	local widths = {}
	for i = 1, #text do
		widths[i] = surface.GetTextSize(text:sub(i, i))
		total = total + widths[i] + spacing
	end

	local x = cx - (total - spacing) / 2
	local shown = math.ceil(#text * progress)
	for i = 1, shown do
		draw.SimpleText(text:sub(i, i), font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		x = x + widths[i] + spacing
	end
end

local function DrawWobble(text, font, x, y, col, seed)
	local t = CurTime()
	local s = 1 + math.sin(t * 1.1 + seed) * 0.01

	local m = Matrix()
	m:Translate(Vector(x + math.sin(t * 0.9 + seed), y + math.cos(t * 0.7 + seed), 0))
	m:Rotate(Angle(0, math.sin(t * 0.6 + seed) * 0.4, 0))
	m:Scale(Vector(s, s, 1))
	m:Translate(Vector(-x, -y, 0))

	cam.PushModelMatrix(m, true)
		draw.SimpleText(text, font, x + 2, y + 2, Color(0, 0, 0, col.a * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(text, font, x, y, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.PopModelMatrix()
end

local INTRO_END = 8
local NAME_AT = 0.7
local ROLE_AT = 1.5
local DETAILS_AT = 2.2
local BARS_AT = 5.5

local function DrawIntro(t)
	local lply = LocalPlayer()
	local teaminfo = teams[lply:Team()] or teams[1]
	local out = 1 - Stage(t, INTRO_END - 1.5, 1.5)
	local bars = 1 - Stage(t, BARS_AT, 2.5)

	surface.SetDrawColor(0, 0, 0, 150 * out)
	surface.DrawRect(0, 0, sw, sh)

	local barH = math.ceil(sh * 0.11 * bars)
	if barH > 0 then
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(-2, -2, sw + 4, barH + 2)
		surface.DrawRect(-2, sh - barH, sw + 4, barH + 4)
	end

	local function ink(alpha)
		return Color(255, 255, 255, 255 * alpha * out)
	end

	DrawTracked("SNEAKY SPLINTER", "ZB_SCIntroHead", sw * 0.5, sh * 0.16, ScreenScaleH(6), ink(1), Stage(t, 0.1, 0.9))
	draw.SimpleText(game.GetMap() .. "   ·   " .. os.date("%H:%M"), "ZB_SCIntroTag", sw * 0.5, sh * 0.16 + ScreenScaleH(11), ink(0.6 * Stage(t, 0.5, 0.6)), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	local nameAlpha = Stage(t, NAME_AT, 0.7)
	local charName = lply:GetPlayerName()
	if charName == "" then charName = lply:Nick() end

	local nameY = sh * 0.33
	DrawWobble(charName, "ZB_SCIntroName", sw * 0.5, nameY, ink(nameAlpha), 1.3)

	surface.SetFont("ZB_SCIntroName")
	local nameW = surface.GetTextSize(charName)
	local swatch = lply:GetPlayerColor():ToColor()
	surface.SetDrawColor(swatch.r, swatch.g, swatch.b, 255 * nameAlpha * out)
	surface.DrawRect(sw * 0.5 - nameW / 2, nameY + ScreenScaleH(12), nameW, ScreenScaleH(1))

	local roleY = sh * 0.45
	local roleAlpha = Stage(t, ROLE_AT, 0.7)
	local roleCol = teaminfo.color
	DrawWobble(teaminfo.name, "ZB_SCIntroRole", sw * 0.5, roleY, Color(roleCol.r, roleCol.g, roleCol.b, 255 * roleAlpha * out), 2.1)

	local detailAlpha = Stage(t, DETAILS_AT, 0.8)
	if detailAlpha <= 0 then return end

	local y = sh * 0.56
	for _, line in ipairs(Wrap(teaminfo.objective, "ZB_SCIntroLine", sw * 0.52)) do
		draw.SimpleText(line, "ZB_SCIntroLine", sw * 0.5 + 1, y + 1, Color(0, 0, 0, 200 * detailAlpha * out), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(line, "ZB_SCIntroLine", sw * 0.5, y, ink(detailAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		y = y + ScreenScaleH(14)
	end

	if lply:Team() == 1 and lply:GetNWBool("sc-canselect", true) then
		y = y + ScreenScaleH(8)
		local tagX = sw * 0.5 - ScreenScaleH(6)
		local textX = sw * 0.5 + ScreenScaleH(6)
		draw.SimpleText("CLASS", "ZB_SCIntroTag", tagX, y, Color(255, 255, 255, 150 * detailAlpha * out), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText("F3 — select equipment", "ZB_SCIntroTag", textX, y, Color(255, 255, 255, 255 * detailAlpha * out), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

local clr_time = Color(255, 255, 255, 220)
local clr_hint = Color(255, 255, 255, 140)
function MODE:HUDPaint()
	local StartTime = zb.ROUND_START or CurTime()
	self:AddHudPaint()
	local lply = LocalPlayer()

	if StartTime + MODE.GraceTime > CurTime() then
		if lply:Alive() then
			draw.SimpleText("PREPARATION", "ZB_SCIntroTag", sw * 0.5, sh * 0.93, clr_hint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(string.FormattedTime(StartTime + MODE.GraceTime - CurTime(), "%02i:%02i"), "ZB_SCTime", sw * 0.5, sh * 0.95, clr_time, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		if lply:Team() == 1 and lply:Alive() and lply:GetNWBool("sc-canselect", true) and StartTime + INTRO_END < CurTime() then
			draw.SimpleText("F3 — SELECT CLASS", "ZB_SCIntroTag", sw * 0.5, sh * 0.9, clr_hint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	else
		local time = string.FormattedTime(math.max(StartTime + (zb.ROUND_TIME or 480) - CurTime(), 0), "%02i:%02i")
		draw.SimpleText("TIME LEFT", "ZB_SCIntroTag", sw * 0.5, sh * 0.93, clr_hint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(time, "ZB_SCTime", sw * 0.5, sh * 0.95, clr_time, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	if StartTime + INTRO_END < CurTime() then return end
	if not lply:Alive() then return end

	zb.RemoveFade()

	DrawIntro(CurTime() - StartTime)
end

function MODE:AddHudPaint()
end

local wave = Material( "gui/gradient_up", "noclamp smooth" )
local UpVector = Vector(0, 0, 82)
local clr_green = Color(39, 233, 0, 200)
local clr_green_darker = Color(31, 184, 0, 200)
function MODE:PostDrawTranslucentRenderables(bDepth, bSkybox, isDraw3DSkybox)
	local lply, points = LocalPlayer(), zb.ClPoints["SC_ESCAPE"]

	for k, v in ipairs(points or {}) do
		local angle = (v.pos - lply:GetPos()):Angle()

		angle = Angle(0, angle.y, 0)

		angle:RotateAroundAxis(angle:Up(), -90)
		angle:RotateAroundAxis(angle:Forward(), 90)

		cam.Start3D2D(v.pos + UpVector, angle, 0.05)
			draw.SimpleText("[CASE ESCAPE POINT]", "ZB_SCWorld", 10, 10, color_black, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText("[CASE ESCAPE POINT]", "ZB_SCWorld", 0, 0, clr_green, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			surface.SetMaterial(wave)
			surface.SetDrawColor(clr_green_darker)
			surface.DrawTexturedRect(-1500, 600, 3024, 1024)
		cam.End3D2D()
	end
end

net.Receive("sc_roundend", function()
	local result = net.ReadString()

	surface.PlaySound("sc_roundend.mp3")

	local rows = zb.EndScreenRows()

	for _, info in ipairs(rows) do
		local ply = info.ply
		info.tag = (ply:Team() == 0 and "INFILTRATOR") or (ply:Team() == 1 and "GUARD") or info.tag
		info.status = (not ply:Alive() and "DIED") or (ply.organism and ply.organism.otrub and "INCAPACITATED") or nil
	end

	table.sort(rows, function(a, b)
		local at, bt = a.ply:Team(), b.ply:Team()
		if at ~= bt then return at < bt end
		return a.frags > b.frags
	end)

	zb.OpenEndScreen({
		title = result ~= "" and result or "Round over",
		subtitle = game.GetMap(),
		rows = rows,
	})
end)

function MODE:RoundStart()
	zb.CloseEndScreen()
end
