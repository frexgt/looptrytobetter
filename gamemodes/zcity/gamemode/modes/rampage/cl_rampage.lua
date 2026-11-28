-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\rampage\\cl_rampage.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal

MODE.name = "rampage"

local MODE = MODE

local HIDE_TIME = 60
local HUNT_TIME = 180
local OVERTIME = 60

local shooters = {}
local shooterList = {}
local introStart = 0
local phase = "hide"
local huntStart = 0
local assaultShown = false

local roles = {
	shooter = {
		name = "The Shooter",
		color = Color(190, 15, 15),
		objective = "You get one minute of silence while they scatter and hide. Then you walk in armed to the teeth. Kill everyone before the clock runs out."
	},
	bystander = {
		name = "a Bystander",
		color = Color(0, 120, 190),
		objective = "You have one minute to hide and find a weapon. Then the Shooter comes. Survive the next three minutes."
	}
}

local function CreateIntroFonts()
	surface.CreateFont("ZB_RampageIntroRole", {font = "ITC Garamond Book", size = ScreenScaleH(38), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RampageIntroName", {font = "ITC Garamond Book", size = ScreenScaleH(20), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RampageIntroLine", {font = "ITC Garamond Book", size = ScreenScaleH(13), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RampageIntroHead", {font = "Manrope", size = ScreenScaleH(8), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_RampageIntroTag", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
	surface.CreateFont("ZB_RampageAssault", {font = "Manrope", size = ScreenScaleH(8), weight = 800, extended = true, antialias = true})
end

CreateIntroFonts()
hook.Add("OnScreenSizeChanged", "ZB_RampageIntroFonts", CreateIntroFonts)

local INTRO_END = 9
local NAME_AT = 0.6
local ROLE_AT = 1.5
local DETAILS_AT = 2.4
local BARS_AT = 6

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

local function DrawDetails(details, y, alpha)
	local rowH = ScreenScaleH(13)
	local tagX = sw * 0.5 - ScreenScaleH(6)
	local textX = sw * 0.5 + ScreenScaleH(6)

	for i, detail in ipairs(details) do
		local a = alpha * math.Clamp(alpha * #details * 1.5 - (i - 1), 0, 1)
		local col = detail.col and Color(detail.col.r, detail.col.g, detail.col.b, 255 * a) or Color(255, 255, 255, 255 * a)
		draw.SimpleText(detail.tag, "ZB_RampageIntroTag", tagX, y, Color(255, 255, 255, 150 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(detail.text, "ZB_RampageIntroTag", textX, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		y = y + rowH
	end
end

local function DrawIntro(t)
	local ply = LocalPlayer()
	if not IsValid(ply) or ply:Team() == TEAM_SPECTATOR then return end

	local isShooter = shooters[ply] ~= nil
	local role = isShooter and roles.shooter or roles.bystander
	local out = 1 - Stage(t, INTRO_END - 1.2, 1.2)

	surface.SetDrawColor(0, 0, 0, 150 * out)
	surface.DrawRect(0, 0, sw, sh)

	local barH = math.ceil(sh * 0.11 * (1 - Stage(t, BARS_AT, 2)))
	if barH > 0 then
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(-2, -2, sw + 4, barH + 2)
		surface.DrawRect(-2, sh - barH, sw + 4, barH + 4)
	end

	local function ink(alpha)
		return Color(255, 255, 255, 255 * alpha * out)
	end

	zb.Intro.Header(t, game.GetMap() .. "  ·  " .. os.date("%H:%M"), "Rampage", sw * 0.5, sh * 0.13, 0.1, out, true)

	local nameAlpha = Stage(t, NAME_AT, 0.7)
	local charName = ply:GetPlayerName()
	if charName == "" then charName = ply:Nick() end

	local nameY = sh * 0.33
	DrawWobble(charName, "ZB_RampageIntroName", sw * 0.5, nameY, ink(nameAlpha), 1.3)

	surface.SetFont("ZB_RampageIntroName")
	local nameW = surface.GetTextSize(charName)
	local swatch = ply:GetPlayerColor():ToColor()
	surface.SetDrawColor(swatch.r, swatch.g, swatch.b, 255 * nameAlpha * out)
	surface.DrawRect(sw * 0.5 - nameW / 2, nameY + ScreenScaleH(12), nameW, ScreenScaleH(1))

	local roleAlpha = Stage(t, ROLE_AT, 0.7)
	local roleCol = Color(role.color.r, role.color.g, role.color.b, 255 * roleAlpha * out)
	DrawWobble(role.name, "ZB_RampageIntroRole", sw * 0.5, sh * 0.45, roleCol, 2.1)

	local detailAlpha = Stage(t, DETAILS_AT, 0.8)
	if detailAlpha <= 0 then return end

	local y = sh * 0.56
	for _, line in ipairs(Wrap(role.objective, "ZB_RampageIntroLine", sw * 0.52)) do
		draw.SimpleText(line, "ZB_RampageIntroLine", sw * 0.5 + 1, y + 1, Color(0, 0, 0, 200 * detailAlpha * out), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(line, "ZB_RampageIntroLine", sw * 0.5, y, ink(detailAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		y = y + ScreenScaleH(14)
	end

	local details = {}
	if isShooter then
		local loadoutName = shooters[ply]
		details[#details + 1] = {tag = "LOADOUT", text = loadoutName ~= "" and loadoutName or "Unknown"}
		details[#details + 1] = {tag = "HUNT", text = "Take as many as u cant with you", col = Color(255, 120, 40)}

		for _, other in ipairs(shooterList) do
			if other ~= ply and IsValid(other) then
				local name = other:GetPlayerName()
				if name == "" then name = other:Nick() end
				details[#details + 1] = {tag = "PARTNER", text = name .. "  ·  " .. (shooters[other] or "")}
			end
		end
	else
		details[#details + 1] = {tag = "HIDEOUT", text = "1 minute to hide", col = Color(0, 120, 190)}
		if #shooterList > 1 then
			details[#details + 1] = {tag = "THREAT", text = #shooterList .. " shooters", col = Color(255, 120, 40)}
		end
		details[#details + 1] = {tag = "BACKUP", text = "SWAT arrives soon"}
	end

	DrawDetails(details, y + ScreenScaleH(8), detailAlpha * out)
end

net.Receive("rampage_start", function()
	shooters = {}
	shooterList = {}
	for i = 1, net.ReadUInt(4) do
		local ply = net.ReadEntity()
		local loadout = net.ReadString()
		if IsValid(ply) then
			shooters[ply] = loadout
			shooterList[#shooterList + 1] = ply
		end
	end

	introStart = CurTime()
	phase = "hide"

	zb.RemoveFade()
	surface.PlaySound("other/activeshooter.mp3")
end)

net.Receive("rampage_hunt", function()
	phase = "hunt"
	huntStart = CurTime()
	assaultShown = false
end)

local ambientStation
local ambientFile

local function StopAmbient()
	ambientFile = nil

	if IsValid(ambientStation) then ambientStation:Stop() end
	ambientStation = nil
end

local function PlayAmbient(path, vol)
	if ambientFile == path then return end

	StopAmbient()
	ambientFile = path

	sound.PlayFile(path, "noblock noplay", function(station, err)
		if err or not IsValid(station) then return end
		if ambientFile ~= path then station:Stop() return end

		station:SetVolume((vol or 0.12) * GetConVar("snd_musicvolume"):GetFloat())
		station:EnableLooping(true)
		station:Play()

		ambientStation = station
	end)
end

local function UpdateAmbient()
	if phase == "hide" then
		PlayAmbient("sound/other/activeshooterpart1.MP3", 0.3)
	elseif phase == "hunt" then
		if CurTime() - huntStart > HUNT_TIME then
			PlayAmbient("sound/other/activeshooterpart3.MP3")
		else
			PlayAmbient("sound/other/activeshooterpart2.MP3")
		end
	end
end

local function DrawAssaultBanner()
	local overtimeT = CurTime() - huntStart - HUNT_TIME
	if overtimeT <= 0 or assaultShown then return end

	assaultShown = true
	hg.ShowAssaultBanner("POLICE ASSAULT IN PROGRESS", math.max(OVERTIME - overtimeT, 1))
end

local function ResetAssaultBanner()
	assaultShown = false
	hg.HideAssaultBanner()
end

function MODE:RenderScreenspaceEffects()
	local t = CurTime() - introStart
	if t < 0 or t > 2 then return end

	local fade = 1 - Stage(t, 0, 1.5)
	surface.SetDrawColor(0, 0, 0, 255 * fade)
	surface.DrawRect(-2, -2, sw + 4, sh + 4)
end

function MODE:HUDPaint()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	UpdateAmbient()

	if shooters[ply] and phase == "hide" then
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(0, 0, sw, sh)

		if introStart + INTRO_END > CurTime() then
			DrawIntro(CurTime() - introStart)
		else
			local left = math.max(HIDE_TIME - (CurTime() - introStart), 0)
			draw.SimpleText("You are the Shooter", "ZB_RampageIntroName", sw * 0.5, sh * 0.42, Color(190, 15, 15), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText("The hunt begins in " .. string.FormattedTime(left, "%02i:%02i"), "ZB_RampageIntroLine", sw * 0.5, sh * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText("Build your kit in the menu: Loadouts > SHOOTER", "ZB_RampageIntroTag", sw * 0.5, sh * 0.56, Color(255, 255, 255, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		return
	end

	if ply:Team() ~= TEAM_SPECTATOR and introStart + INTRO_END > CurTime() then
		DrawIntro(CurTime() - introStart)
	end

	if phase == "hunt" then
		if ply:Alive() then
			local elapsed = CurTime() - huntStart
			local left, col

			if elapsed <= HUNT_TIME then
				left = HUNT_TIME - elapsed
				col = Color(255, 255, 255, 200)
			else
				left = HUNT_TIME + OVERTIME - elapsed
				col = Color(255, 120, 40, 230)
			end

			draw.SimpleText(string.FormattedTime(math.max(left, 0), "%02i:%02i"), "ZB_RampageIntroTag", sw * 0.5, sh * 0.045, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		DrawAssaultBanner()
	end
end

net.Receive("rampage_end", function()
	local result = net.ReadString()
	local ended = {}
	for i = 1, net.ReadUInt(4) do
		local ent = net.ReadEntity()
		if IsValid(ent) then ended[#ended + 1] = ent end
	end

	StopAmbient()
	ResetAssaultBanner()

	for _, ent in ipairs(ended) do
		ent.won = result == "shooter" or nil
	end

	local several = #ended > 1
	local title
	if result == "shooter" then
		if several then
			title = "The shooters went on a rampage."
		else
			local ent = ended[1]
			title = IsValid(ent) and (ent:GetPlayerName() .. " went on a rampage.") or "The Shooter wins."
		end
	elseif result == "stopped" then
		title = several and "The shooters were stopped." or "The shooter was stopped."
	else
		title = several and "The shooters got rampage'd." or "The shooter got rampage'd."
	end

	zb.OpenEndScreen({title = title})
end)

function MODE:RoundStart()
	for i, ply in player.Iterator() do
		ply.won = nil
	end

	StopAmbient()
	ResetAssaultBanner()

	shooters = {}
	shooterList = {}
	phase = "hide"
end
