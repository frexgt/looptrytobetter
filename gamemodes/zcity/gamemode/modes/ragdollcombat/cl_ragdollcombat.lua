-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\ragdollcombat\\cl_ragdollcombat.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
MODE.name = "ragdollcombat"

local MODE = MODE

local sw, sh = ScrW(), ScrH()

net.Receive("ragdollcombat_start", function()
	surface.PlaySound("snd_jack_hmcd_deathmatch.mp3")
	zb.RemoveFade()
end)

local ROLE = {
	objective = "Kill the others! Become the king of this place.",
	name = "Ragdoll",
	color = Color(237, 13, 13),
}

function MODE:RenderScreenspaceEffects()
	if zb.ROUND_START + 7.5 < CurTime() then return end

	local fade = math.Clamp(zb.ROUND_START + 7.5 - CurTime(), 0, 1)
	surface.SetDrawColor(0, 0, 0, 255 * fade)
	surface.DrawRect(-2, -2, ScrW() + 4, ScrH() + 4)
end

local function CreateFonts()
	surface.CreateFont("ZB_RCIntroRole", {font = "ITC Garamond Book", size = ScreenScaleH(38), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RCIntroName", {font = "ITC Garamond Book", size = ScreenScaleH(20), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RCIntroLine", {font = "ITC Garamond Book", size = ScreenScaleH(13), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RCIntroHead", {font = "Manrope", size = ScreenScaleH(8), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_RCIntroTag", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
	surface.CreateFont("ZB_RCTime", {font = "Manrope", size = ScreenScaleH(12), weight = 800, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "ZB_RCFonts", function()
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

	DrawTracked("RAGDOLL COMBAT", "ZB_RCIntroHead", sw * 0.5, sh * 0.16, ScreenScaleH(6), ink(1), Stage(t, 0.1, 0.9))
	draw.SimpleText(game.GetMap() .. "   ·   " .. os.date("%H:%M"), "ZB_RCIntroTag", sw * 0.5, sh * 0.16 + ScreenScaleH(11), ink(0.6 * Stage(t, 0.5, 0.6)), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	local nameAlpha = Stage(t, NAME_AT, 0.7)
	local charName = lply:GetPlayerName()
	if charName == "" then charName = lply:Nick() end

	local nameY = sh * 0.33
	DrawWobble(charName, "ZB_RCIntroName", sw * 0.5, nameY, ink(nameAlpha), 1.3)

	surface.SetFont("ZB_RCIntroName")
	local nameW = surface.GetTextSize(charName)
	local swatch = lply:GetPlayerColor():ToColor()
	surface.SetDrawColor(swatch.r, swatch.g, swatch.b, 255 * nameAlpha * out)
	surface.DrawRect(sw * 0.5 - nameW / 2, nameY + ScreenScaleH(12), nameW, ScreenScaleH(1))

	local roleY = sh * 0.45
	local roleAlpha = Stage(t, ROLE_AT, 0.7)
	local roleCol = ROLE.color
	DrawWobble(ROLE.name, "ZB_RCIntroRole", sw * 0.5, roleY, Color(roleCol.r, roleCol.g, roleCol.b, 255 * roleAlpha * out), 2.1)

	local detailAlpha = Stage(t, DETAILS_AT, 0.8)
	if detailAlpha <= 0 then return end

	local y = sh * 0.56
	for _, line in ipairs(Wrap(ROLE.objective, "ZB_RCIntroLine", sw * 0.52)) do
		draw.SimpleText(line, "ZB_RCIntroLine", sw * 0.5 + 1, y + 1, Color(0, 0, 0, 200 * detailAlpha * out), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(line, "ZB_RCIntroLine", sw * 0.5, y, ink(detailAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		y = y + ScreenScaleH(14)
	end
end

local clr_time = Color(255, 255, 255, 220)
local clr_hint = Color(255, 255, 255, 140)
function MODE:HUDPaint()
	local StartTime = zb.ROUND_START or CurTime()
	self:AddHudPaint()
	local lply = LocalPlayer()

	local aliveLeft = 0
	for _, ply in ipairs(player.GetAll()) do
		if ply:Alive() then aliveLeft = aliveLeft + 1 end
	end

	draw.SimpleText("HUMANS LEFT", "ZB_RCIntroTag", sw * 0.5, sh * 0.93, clr_hint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(tostring(aliveLeft), "ZB_RCTime", sw * 0.5, sh * 0.95, clr_time, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	if StartTime + INTRO_END < CurTime() then return end
	if not lply:Alive() then return end

	zb.RemoveFade()

	DrawIntro(CurTime() - StartTime)
end

function MODE:AddHudPaint()
end

net.Receive("ragdollcombat_roundend", function()
	local winner = net.ReadEntity()

	local name = IsValid(winner) and (winner:GetPlayerName() ~= "" and winner:GetPlayerName() or winner:Nick()) or "Nobody"

	surface.PlaySound("ambient/alarms/warningbell1.wav")

	local rows = zb.EndScreenRows()
	for _, info in ipairs(rows) do
		info.tag = "RAGDOLL"
		info.status = (not info.ply:Alive() and "DIED") or nil
	end

	table.sort(rows, function(a, b)
		return a.frags > b.frags
	end)

	zb.OpenEndScreen({
		title = name .. " became the king of this place",
		subtitle = game.GetMap(),
		rows = rows,
	})
end)

function MODE:RoundStart()
	zb.CloseEndScreen()
end
