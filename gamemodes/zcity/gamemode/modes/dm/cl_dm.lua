-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\dm\\cl_dm.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal

MODE.name = "dm"

local MODE = MODE

local radius = nil
local mapsize = 7500

local roundend = false

local snds = {
	"https://kappa.vgmsite.com/soundtracks/superfighters-deluxe-original-soundtrack-2018/ujuwzquyre/01.%20A%20Grim%20Feeling.mp3",
	"https://kappa.vgmsite.com/soundtracks/superfighters-deluxe-original-soundtrack-2018/zgagxqybov/02.%20Alley%20.mp3",
	"https://kappa.vgmsite.com/soundtracks/superfighters-deluxe-original-soundtrack-2018/qsoislqepd/17.%20Hazardous.mp3",
	"https://kappa.vgmsite.com/soundtracks/superfighters-deluxe-original-soundtrack-2018/zqxkrixwbn/26.%20Rooftops.mp3",
	"https://kappa.vgmsite.com/soundtracks/superfighters-deluxe-original-soundtrack-2018/kvlgywwwnt/13.%20Escape.mp3"
}

local deathmatch_nozone = ConVarExists("deathmatch_nozone") and GetConVar("deathmatch_nozone") or CreateConVar("deathmatch_nozone", 0, FCVAR_REPLICATED, "Allows to disable deathmatch mode zone.", 0, 1)

local function restartMusic()
	local snd = snds[math.random(#snds)]

	if IsValid(dmmusic) then
		dmmusic:Stop()
		dmmusic = nil
	end
	
	sound.PlayURL(snd, "mono noblock noplay", function(station, errID, err)
		if IsValid(station) then
			station:EnableLooping(true)
			station:SetVolume(0.1)
			
			dmmusic = station
		else
			print(errID, err)
		end
	end)
end


local finalMusic
local dmRadar = {}
local wasDraw = false

local function StopFinalMusic()
	if IsValid(finalMusic) then finalMusic:Stop() end
	finalMusic = nil
end

net.Receive("dm_start",function()
	roundend = false
	wasDraw = false
	dmRadar = {}
	StopFinalMusic()

	if hg.DynaMusic and hg.DynaMusic.Stop then hg.DynaMusic:Stop() end

	zb.RemoveFade()
	
	ZonePos = net.ReadVector()
	zonedistance = net.ReadFloat()

    surface.PlaySound("other/dmstart.MP3")
	sound.PlayFile( "sound/ambient/energy/force_field_loop1.wav", "noblock", function( station, errCode, errStr )
		if ( IsValid( station ) ) then
			zb.SoundStation = station
			
			station:Play()
			station:EnableLooping( true )
			station:SetVolume(0)
		end
	end )
end)

hook.Add("Think", "ZoneSoundThink", function()
	if CurrentRound() and CurrentRound().name ~= "dm" then return end
	local station = zb.SoundStation
	if not IsValid(station) then return end
	if deathmatch_nozone:GetBool() then return end
	local radius = MODE.GetZoneRadius()
	local volume = math.Clamp((LocalPlayer():GetPos():Distance(ZonePos) - radius) + 200,0,200) / 200
	station:SetVolume(volume)
end)

local fighter = {
    objective = "Kill everyone.",
    name = "Fighter",
    color1 = Color(0,120,190)
}

--local zonemodel = ClientsideModel("models/hunter/misc/sphere375x375.mdl",RENDERGROUP_TRANSLUCENT)
--zonemodel:SetNoDraw(true)
--zonemodel:SetMaterial("hmcd_dmzone")

local mat = Material("hmcd_dmzone")

local mapsize = 7500

function MODE:PostDrawTranslucentRenderables(bDepth, bSkybox, isDraw3DSkybox)
	if(!bSkybox and !isDraw3DSkybox) and !deathmatch_nozone:GetBool() then
		local radius = MODE.GetZoneRadius()
		render.SetMaterial(mat)
		render.DrawSphere( ZonePos, -radius, 60, 60, color_white )
	end
	--zonemodel:DrawModel()
end

local INTRO_FADE = 7.5
local INTRO_END = 8.5
local FIGHT_TIME = 1.6

surface.CreateFont("DM_IntroTitle", {font = "Manrope", size = ScreenScaleH(30), weight = 800, extended = true, antialias = true})
surface.CreateFont("DM_IntroLabel", {font = "Manrope", size = ScreenScaleH(6.5), weight = 700, extended = true, antialias = true})
surface.CreateFont("DM_IntroCine", {font = "ITC Garamond Book", size = ScreenScaleH(20), weight = 500, extended = true, antialias = true})
surface.CreateFont("DM_IntroCount", {font = "Manrope", size = ScreenScaleH(40), weight = 200, extended = true, antialias = true})

local introAmber = Color(255, 205, 70)
local introShadow = Color(0, 0, 0)
local introText = Color(255, 255, 255)

local function Ease(t)
	return math.ease.OutCubic(math.Clamp(t, 0, 1))
end

local function Spaced(text, font, x, y, spacing, col)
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

	introShadow.a = col.a * 0.6
	Pass(2, 2, introShadow)
	Pass(0, 0, col)
	return total
end

local function Shadowed(text, font, x, y, col, ax, ay)
	introShadow.a = col.a * 0.6
	draw.SimpleText(text, font, x + 1, y + 1, introShadow, ax, ay)
	draw.SimpleText(text, font, x, y, col, ax, ay)
end

function MODE:RenderScreenspaceEffects()
	local t = CurTime() - zb.ROUND_START
	if t > INTRO_END then return end

	local w, h = ScrW(), ScrH()
	local fade = math.Clamp(INTRO_FADE - t, 0, 1)
	surface.SetDrawColor(0, 0, 0, 255 * fade)
	surface.DrawRect(-1, -1, w + 2, h + 2)

	local bars = 1 - math.ease.InOutCubic(math.Clamp((t - 5.5) / 2.5, 0, 1))
	local bh = math.ceil(h * 0.11 * bars)
	if bh <= 0 then return end
	surface.SetDrawColor(0, 0, 0, 255)
	surface.DrawRect(-1, -1, w + 2, bh + 1)
	surface.DrawRect(-1, h - bh, w + 2, bh + 2)
end

local function DrawIntro(t)
	local appear = Ease((t - 0.8) / 0.9)
	local out = 1 - math.Clamp((t - 7) / 1.5, 0, 1)
	local a = appear * out
	if a <= 0 then return end

	local cx = sw * 0.5
	local titleY = sh * 0.34

	introText.a = 150 * a
	Spaced("HOMICIDE", "DM_IntroLabel", cx, titleY - ScreenScaleH(12), ScreenScaleH(3), introText)

	introText.a = 255 * a
	local spacing = ScreenScaleH(3) + (1 - appear) * ScreenScaleH(14)
	local titleW = Spaced("DEATHMATCH", "DM_IntroTitle", cx, titleY, spacing, introText)

	surface.SetFont("DM_IntroTitle")
	local _, th = surface.GetTextSize("D")
	local line = titleW * Ease((t - 1.3) / 0.8)
	surface.SetDrawColor(255, 255, 255, 230 * a)
	surface.DrawRect(cx - line / 2, titleY + th + ScreenScaleH(4), line, math.max(ScreenScaleH(0.8), 2))

	local cine = Ease((t - 2.2) / 1.2) * out
	if cine > 0 then
		introText.a = 255 * cine
		Shadowed("Kill, or lose your head.", "DM_IntroCine", cx, sh * 0.53 + (1 - cine) * ScreenScaleH(4), introText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local rules = Ease((t - 3.2) / 0.8) * out
	if rules > 0 then
		introText.a = 170 * rules
		local text = (MODE.KillTime or 90) .. " SECONDS PER KILL   ·   LAST TWO GET " .. (MODE.FinalTime or 60) .. " SECONDS"
		Spaced(text, "DM_IntroLabel", cx, sh * 0.6, ScreenScaleH(1), introText)
	end

	if hg.PluvTown.Active then
		surface.SetMaterial(hg.PluvTown.PluvMadness)
		surface.SetDrawColor(255, 255, 255, math.random(175, 255) * a / 2)
		surface.DrawTexturedRect(sw * 0.25, sh * 0.44 - ScreenScale(15), sw / 2, ScreenScale(30))
		draw.SimpleText("SOMEWHERE IN PLUVTOWN", "ZB_ScrappersLarge", sw / 2, sh * 0.44 - ScreenScale(2), Color(0, 0, 0, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

local function DrawCountdown(t, grace)
	local left = grace - t
	local a = Ease((t - 1) / 0.6) * math.Clamp(left / 0.3, 0, 1)
	if a <= 0 then return end

	local cx, y = sw * 0.5, sh * 0.72
	local last = left <= 3
	local pulse = last and (0.5 + 0.5 * math.sin(CurTime() * 10)) or 0
	local col = last and introAmber or introText

	introText.a = 160 * a
	Spaced(last and "BRACE" or "GET READY", "DM_IntroLabel", cx, y, ScreenScaleH(2.5), introText)

	col.a = (255 - pulse * 80) * a
	Shadowed(tostring(math.ceil(left)), "DM_IntroCount", cx, y + ScreenScaleH(8), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	local barW = ScreenScaleH(110)
	local barH = math.max(ScreenScaleH(0.8), 2)
	local barY = y + ScreenScaleH(52)
	surface.SetDrawColor(255, 255, 255, 40 * a)
	surface.DrawRect(cx - barW / 2, barY, barW, barH)
	surface.SetDrawColor(col.r, col.g, col.b, 230 * a)
	local fill = barW * math.Clamp(left / grace, 0, 1)
	surface.DrawRect(cx - fill / 2, barY, fill, barH)
end

local function DrawFight(t, grace)
	local k = (t - grace) / FIGHT_TIME
	if k < 0 or k > 1 then return end

	local a = math.min(k / 0.12, 1) * (1 - math.Clamp((k - 0.55) / 0.45, 0, 1))
	introText.a = 255 * a
	local spacing = ScreenScaleH(4) + Ease(k) * ScreenScaleH(10)
	local w = Spaced("FIGHT", "DM_IntroTitle", sw * 0.5, sh * 0.4, spacing, introText)

	surface.SetFont("DM_IntroTitle")
	local _, th = surface.GetTextSize("F")
	local line = w * Ease(k / 0.5)
	surface.SetDrawColor(255, 255, 255, 230 * a)
	surface.DrawRect(sw * 0.5 - line / 2, sh * 0.4 + th + ScreenScaleH(4), line, math.max(ScreenScaleH(0.8), 2))
end

function MODE:HUDPaint()
	if not lply:Alive() then return end

	local grace = MODE.GraceTime or 20
	local t = CurTime() - zb.ROUND_START
	if t > grace + FIGHT_TIME then return end

	if t < INTRO_END then
		zb.RemoveFade()
		DrawIntro(t)
	end

	if t < grace then
		DrawCountdown(t, grace)
	else
		DrawFight(t, grace)
	end
end

local CreateEndMenu = nil
local wonply = nil

net.Receive("dm_end",function()
	local ent = net.ReadEntity()
	local most_violent_player = net.ReadEntity()
	local final = net.ReadBool()
	StopFinalMusic()
	dmRadar = {}

	if IsValid(most_violent_player) then
		most_violent_player.most_violent_player = true
	end

	wonply = nil
	if IsValid(ent) then
		ent.won = true
		wonply = ent
	end
	wasDraw = final and not IsValid(wonply)

	zb.SoundStation = nil
	roundend = CurTime()
	
	if(MODE.SoundStation and MODE.SoundStation:IsValid())then
		MODE.SoundStation:Stop()
		
		MODE.SoundStation = nil
	end
	
    CreateEndMenu()
end)






BlurBackground = BlurBackground or hg.DrawBlur

if IsValid(hmcdEndMenu) then
    hmcdEndMenu:Remove()
    hmcdEndMenu = nil
end

CreateEndMenu = function()
	if wasDraw then
		zb.OpenEndScreen({title = "Draw"})
		return
	end
	zb.OpenEndScreen({title = (IsValid(wonply) and wonply:GetPlayerName() or "Nobody") .. " won!"})
end

function MODE:RoundStart()
    for i,ply in player.Iterator() do
		ply.won = nil
		ply.most_violent_player = nil
    end

    if IsValid(hmcdEndMenu) then
        hmcdEndMenu:Remove()
        hmcdEndMenu = nil
    end
end
local DANGER_TIME = 15
local BEEP_TIME = 10
local UNITS_TO_METERS = 0.01905
local WATCH_RADAR_RANGE = 2000
local WATCH_RADAR_FRAC = 0.72
local WATCH_COMPASS_TICKS = 36
local WATCH_SWEEP_SPEED = 120
local WATCH_SWEEP_TRAIL = 16

surface.CreateFont("DM_HeadTimer", {font = "Manrope", size = ScreenScaleH(15), weight = 800, extended = true, antialias = true})
surface.CreateFont("DM_HeadLabel", {font = "Manrope", size = ScreenScaleH(5.5), weight = 800, extended = true, antialias = true})

local colAmber = Color(255, 205, 70)
local lastBeep = 0

local function DMActive()
	local rnd = CurrentRound and CurrentRound()
	return rnd and rnd.name == "dm" and zb.ROUND_STATE == 1
end

local function HeadLeft(ply)
	local at = ply:GetNWFloat("dmHeadAt", 0)
	if at <= 0 then return end
	return math.max(at - CurTime(), 0)
end

net.Receive("dm_radar", function()
	local list = {}
	for i = 1, net.ReadUInt(7) do
		local index = net.ReadUInt(8)
		local pos = net.ReadVector()
		local ent = Entity(index)
		if IsValid(ent) and not ent:IsDormant() then
			local body = hg.GetCurrentCharacter and hg.GetCurrentCharacter(ent) or ent
			if IsValid(body) then pos = body:GetPos() end
		end
		list[#list + 1] = {index = index, pos = pos}
	end
	dmRadar = list
end)

net.Receive("dm_final", function()
	StopFinalMusic()
	if hg.DynaMusic and hg.DynaMusic.Stop then hg.DynaMusic:Stop() end
	sound.PlayFile("sound/other/dmlast.mp3", "noblock", function(station)
		if not IsValid(station) then return end
		station:SetVolume(0.8)
		station:Play()
		finalMusic = station
	end)
end)

local function Others()
	local me = LocalPlayer()
	local body = hg.GetCurrentCharacter and hg.GetCurrentCharacter(me) or me
	local myPos = (IsValid(body) and body or me):GetPos()
	local list, nearest, nearestDist = {}, nil, math.huge

	for _, info in ipairs(dmRadar) do
		if info.index ~= me:EntIndex() then
			local dist = myPos:Distance(info.pos)
			list[#list + 1] = info
			if dist < nearestDist then nearest, nearestDist = info, dist end
		end
	end

	return list, nearest, nearestDist, myPos
end

local function RelYaw(myPos, pos)
	local dir = pos - myPos
	return math.AngleDifference(dir:Angle().y, EyeAngles().y)
end

hg.WatchScreenOverride = function(ply)
	if not DMActive() or ply ~= LocalPlayer() then return end
	local left = HeadLeft(ply)

	local ui = hg.WatchUI
	if not ui then return end

	return function(radius, colLCD, colLow, colDim)
		local t = CurTime()
		local danger = left and left < DANGER_TIME
		local blink = danger and math.abs(math.sin(t * 6)) * 155 + 100 or 255
		local final = GetGlobalBool("dm_final", false)
		local eyeYaw = EyeAngles().y
		local radarR = radius * WATCH_RADAR_FRAC

		for i = 1, 3 do
			ui.DrawRing(radarR * i / 3, 48, colLCD.r, colLCD.g, colLCD.b, 22)
		end
		surface.SetDrawColor(colLCD.r, colLCD.g, colLCD.b, 14)
		surface.DrawRect(-radarR, 0, radarR * 2, 1)
		surface.DrawRect(0, -radarR, 1, radarR * 2)

		draw.NoTexture()
		for i = 0, WATCH_COMPASS_TICKS - 1 do
			local deg = -math.AngleDifference(i / WATCH_COMPASS_TICKS * 360, eyeYaw)
			local rad = math.rad(deg)
			local major = i % (WATCH_COMPASS_TICKS / 4) == 0
			local tickCol = danger and colLow or colLCD
			surface.SetDrawColor(tickCol.r, tickCol.g, tickCol.b, (major and 255 or 90) * blink / 255)
			surface.DrawTexturedRectRotated(math.sin(rad) * (radius - 11), -math.cos(rad) * (radius - 11), major and 5 or 3, major and 13 or 8, -deg)
		end

		local northRad = math.rad(-math.AngleDifference(90, eyeYaw))
		ui.GlowText("N", "hg_watch_mid", math.sin(northRad) * (radius - 28), -math.cos(northRad) * (radius - 28), colLCD, 200)

		local sweep = (t * WATCH_SWEEP_SPEED) % 360
		for i = 0, WATCH_SWEEP_TRAIL - 1 do
			local rad = math.rad(sweep - i * 2.5)
			surface.SetDrawColor(colLCD.r, colLCD.g, colLCD.b, 110 * (1 - i / WATCH_SWEEP_TRAIL))
			surface.DrawLine(0, 0, math.sin(rad) * radarR, -math.cos(rad) * radarR)
		end

		local list, nearest, dist, myPos = Others()
		for _, info in ipairs(list) do
			local rel = RelYaw(myPos, info.pos)
			local a = math.rad(-rel)
			local d = math.min(myPos:Distance(info.pos) / WATCH_RADAR_RANGE, 1) * radarR
			local x, y = math.sin(a) * d, -math.cos(a) * d
			local since = (sweep - math.deg(a)) % 360
			local alpha = 70 + 185 * (1 - since / 360)
			local size = info == nearest and 10 or 7
			if info == nearest then
				local ping = (t * 1.5) % 1
				ui.DrawRing(size + ping * 10, 16, colLow.r, colLow.g, colLow.b, 200 * (1 - ping))
			end
			draw.RoundedBox(size / 2, x - size / 2, y - size / 2, size, size, Color(colLow.r, colLow.g, colLow.b, alpha))
		end

		draw.NoTexture()
		surface.SetDrawColor(colLCD)
		surface.DrawPoly({{x = 0, y = -7}, {x = 5, y = 5}, {x = -5, y = 5}})

		draw.SimpleText(not left and "GET READY" or (final and "LAST STAND" or "KILL IN"), "hg_watch_label", 0, -66, colDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		ui.GlowText(left and string.FormattedTime(left, "%02i:%02i") or "--:--", "hg_watch_mid", 0, -44, danger and colLow or colLCD, blink)

		if nearest then
			ui.GlowText(math.Round(dist * UNITS_TO_METERS) .. "M", "hg_watch_mid", 0, 46, colLow, 255)
			draw.SimpleText("NEAREST", "hg_watch_label", 0, 66, colDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText("NO SIGNAL", "hg_watch_label", 0, 50, colDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end

hook.Add("HUDPaint", "DM_HeadTimer", function()
	if not DMActive() then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	local left = HeadLeft(ply)
	if not left then return end

	local danger = math.Clamp((DANGER_TIME - left) / DANGER_TIME, 0, 1)
	local pulse = left < DANGER_TIME and (0.5 + 0.5 * math.sin(CurTime() * 8)) or 0
	local col = Color(Lerp(danger, 255, colAmber.r), Lerp(danger, 255, colAmber.g), Lerp(danger, 255, colAmber.b), 255 - pulse * 90)
	local x, y = ScrW() / 2, ScreenScaleH(14)
	local label = GetGlobalBool("dm_final", false) and "LAST STAND" or "KILL OR DIE"

	draw.SimpleText(label, "DM_HeadLabel", x + 1, y + 1, Color(0, 0, 0, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(label, "DM_HeadLabel", x, y, Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	local ty = y + ScreenScaleH(7)
	draw.SimpleText(string.FormattedTime(left, "%02i:%02i"), "DM_HeadTimer", x + 1, ty + 1, Color(0, 0, 0, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(string.FormattedTime(left, "%02i:%02i"), "DM_HeadTimer", x, ty, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	local sec = math.ceil(left)
	if left > 0 and left <= BEEP_TIME and sec ~= lastBeep then
		lastBeep = sec
	end
end)
