-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\mtdm\\cl_mtdm.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

MODE.name = "mtdm"

local TEAM_AUD = 0

local COL_AUD = Color(150, 110, 235)
local COL_AUD_DIM = Color(90, 65, 145)
local COL_TEXT = Color(235, 230, 245)
local COL_BG = Color(10, 8, 14)

local INTRO_FADE = 12.4
local INTRO_END = 12.6

local MTDM = {
	prepEnd = nil,
	deployed = false,
	menu = nil,
	points = {},
	votes = {},
	selected = nil,
	hover = nil,
	mapMin = nil,
	mapMax = nil,
	mapCenter = nil,
	dismissed = false,
}

surface.CreateFont("MTDM_HUD", {
	font = "Manrope",
	size = ScreenScale(9),
	weight = 800,
	antialias = true,
})

surface.CreateFont("MTDM_Title", {
	font = "Manrope",
	size = ScreenScale(22),
	weight = 900,
	antialias = true,
})

surface.CreateFont("MTDM_Vote", {
	font = "Manrope",
	size = ScreenScale(10),
	weight = 800,
	antialias = true,
})

surface.CreateFont("MTDM_PointNum", {
	font = "Manrope",
	size = ScreenScale(8),
	weight = 900,
	antialias = true,
})

surface.CreateFont("MTDM_Small", {
	font = "Manrope",
	size = ScreenScale(6.5),
	weight = 700,
	antialias = true,
})

local function PrepRemaining()
	local prepEnd = MTDM.prepEnd

	if not prepEnd then
		local begin = zb.ROUND_BEGIN
		if begin and begin < CurTime() then
			prepEnd = begin + ((MODE and MODE.PrepTime) or 60)
		end
	end

	if not prepEnd then return 0 end

	return math.max(0, prepEnd - CurTime())
end

local function CloseMenu()
	if IsValid(MTDM.menu) then MTDM.menu:Remove() end
	MTDM.menu = nil
	MTDM.hover = nil
end

local function PickSpawn(idx)
	net.Start("mtdm_spawn")
		net.WriteUInt(idx or 0, 8)
	net.SendToServer()

	MTDM.selected = (idx and idx > 0) and idx or nil
	surface.PlaySound("buttons/button14.wav")
end

local function EnsureMapBounds()
	if MTDM.serverBounds and MTDM.mapMin and MTDM.mapMax then return end
	if MTDM.mapMin and MTDM.mapMax then return end

	local min, max = Vector(-4096, -4096, -4096), Vector(4096, 4096, 4096)
	local world = game.GetWorld()

	if IsValid(world) then
		local ok, mn, mx = pcall(world.GetModelBounds, world)
		if ok and isvector(mn) and isvector(mx) and mn ~= mx then
			min, max = mn, mx
		end
	end

	MTDM.mapMin = min
	MTDM.mapMax = max
	MTDM.mapCenter = (min + max) * 0.5
end

local function NoDrawFunc() return true end

local MAP_ANGLES = Angle(90, 270, 0)
local MAP_RT_NAME = "mtdm_map_target"
local MAP_MAT_NAME = "mtdm_map_material"
local MAP_RT_SIZE = 1024

local function MapGeometry(rect, mapMin, mapMax)
	local halfX = math.max((mapMax.x - mapMin.x) * 0.5, 512)
	local halfY = math.max((mapMax.y - mapMin.y) * 0.5, 512)
	local depth = math.max(mapMax.z - mapMin.z, 512)

	local k = math.min(rect.w / (halfX * 2), rect.h / (halfY * 2))
	if k <= 0 then return k, 0, 0, depth end

	local halfW = (rect.w * 0.5) / k
	local halfH = (rect.h * 0.5) / k

	return k, halfW, halfH, depth
end

local function EnsureMapTarget()
	if not MTDM.rt then
		MTDM.rt = GetRenderTarget(MAP_RT_NAME, MAP_RT_SIZE, MAP_RT_SIZE)
	end

	if not MTDM.mapMaterial then
		MTDM.mapMaterial = CreateMaterial(MAP_MAT_NAME, "UnlitGeneric", {
			["$basetexture"] = MAP_RT_NAME,
			["$vertexcolor"] = 1,
			["$vertexalpha"] = 1,
			["$nolod"] = 1,
		})
	end
end

local function RenderMapToTarget(rect)
	local center = MTDM.mapCenter
	local mapMin = MTDM.mapMin
	local mapMax = MTDM.mapMax
	if not center or not mapMin or not mapMax then return end

	EnsureMapTarget()
	if not MTDM.rt then return end

	local k, halfW, halfH, depth = MapGeometry(rect, mapMin, mapMax)
	if not k or k <= 0 then return end

	MTDM.mapK = k

	local hookId = "mtdm_maprender"
	hook.Add("PreDrawSkyBox", hookId, NoDrawFunc)
	hook.Add("PreDrawViewModel", hookId, NoDrawFunc)
	hook.Add("PrePlayerDraw", hookId, NoDrawFunc)

	render.PushRenderTarget(MTDM.rt)
	render.Clear(0, 0, 0, 255, true, true)

	render.SetLightingMode(0)
	render.SetStencilEnable(false)
	render.PushFilterMin(TEXFILTER.LINEAR)
	render.PushFilterMag(TEXFILTER.LINEAR)

	local offset = 512
	local camZ = mapMax.z + offset

	local clips = DisableClipping(true)

	cam.Start2D()
		render.RenderView({
			origin = Vector(center.x, center.y, camZ),
			angles = MAP_ANGLES,
			x = 0,
			y = 0,
			w = MAP_RT_SIZE,
			h = MAP_RT_SIZE,
			znear = 64,
			zfar = offset + depth + 32768,
			drawhud = false,
			drawmonitors = false,
			drawviewmodel = false,
			dopostprocess = false,
			viewid = 2,
			ortho = {
				left = -halfW,
				right = halfW,
				top = -halfH,
				bottom = halfH,
			},
		})
	cam.End2D()

	DisableClipping(clips)

	render.SetLightingMode(0)
	render.PopFilterMin()
	render.PopFilterMag()

	render.PopRenderTarget()

	hook.Remove("PreDrawSkyBox", hookId)
	hook.Remove("PreDrawViewModel", hookId)
	hook.Remove("PrePlayerDraw", hookId)
end

hook.Add("PreDrawEffects", "MTDM_MapRender", function()
	if MTDM.renderingMap then return end
	if not IsValid(MTDM.menu) then return end

	local rect = MTDM.mapRect
	if not rect then return end

	local now = CurTime()
	if (MTDM.nextMapRender or 0) > now then return end
	MTDM.nextMapRender = now + 0.1

	MTDM.renderingMap = true
	RenderMapToTarget(rect)
	MTDM.renderingMap = false
end)

local function WorldToScreen(pos, rect, center, k)
	return rect.x + rect.w * 0.5 + (pos.x - center.x) * k, rect.y + rect.h * 0.5 + (pos.y - center.y) * k
end

local function DrawCircle(x, y, r, col)
	surface.SetDrawColor(col)
	surface.DrawCircle(x, y, r, col.r, col.g, col.b, col.a)
end

local function OpenMenu()
	CloseMenu()

	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	if ply:Team() ~= TEAM_AUD or MTDM.deployed then return end
	if zb.CROUND ~= "mtdm" or zb.ROUND_STATE ~= 1 then return end
	if PrepRemaining() <= 0 then return end

	EnsureMapBounds()

	local frame = vgui.Create("EditablePanel")
	MTDM.menu = frame

	frame:SetSize(ScrW(), ScrH())
	frame:SetPos(0, 0)
	frame:SetZPos(32767)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame:SetMouseInputEnabled(true)

	frame.mapRect = nil
	frame.circles = {}

	local function Layout()
		local w, h = frame:GetSize()
		local top = ScreenScale(54)
		local bottom = ScreenScale(40)
		local margin = ScreenScale(10)

		return {
			x = margin,
			y = top,
			w = math.max(w - margin * 2, 64),
			h = math.max(h - top - bottom, 64),
		}
	end

	EnsureMapBounds()
	MTDM.mapRect = Layout()

	frame.Paint = function(self, w, h)
		EnsureMapBounds()

		surface.SetDrawColor(COL_BG)
		surface.DrawRect(0, 0, w, h)

		local rect = Layout()
		MTDM.mapRect = rect
		local center = MTDM.mapCenter

		surface.SetDrawColor(16, 13, 22)
		surface.DrawRect(rect.x, rect.y, rect.w, rect.h)

		surface.SetDrawColor(26, 22, 36)
		local step = ScreenScale(32)
		for gx = rect.x + step, rect.x + rect.w - 1, step do
			surface.DrawRect(gx, rect.y, 1, rect.h)
		end
		for gy = rect.y + step, rect.y + rect.h - 1, step do
			surface.DrawRect(rect.x, gy, rect.w, 1)
		end

		if MTDM.mapMaterial then
			surface.SetMaterial(MTDM.mapMaterial)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(rect.x, rect.y, rect.w, rect.h)
		end

		local k = math.min(rect.w / (math.max(MTDM.mapMax.x - MTDM.mapMin.x, 1024)),
			rect.h / (math.max(MTDM.mapMax.y - MTDM.mapMin.y, 1024)))

		surface.SetDrawColor(COL_AUD_DIM)
		surface.DrawOutlinedRect(rect.x, rect.y, rect.w, rect.h, 1)

		surface.SetDrawColor(0, 0, 0, 90)
		surface.DrawRect(0, 0, w, ScreenScale(54))
		surface.DrawRect(0, h - ScreenScale(40), w, ScreenScale(40))

		draw.SimpleText("AUDITOR INSERTION", "MTDM_Title", ScreenScale(14), ScreenScale(12), COL_AUD, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local left = PrepRemaining()
		local timerText = "DEPLOYMENT IN " .. string.FormattedTime(left, "%02i:%02i")
		draw.SimpleText(timerText, "MTDM_HUD", w - ScreenScale(14), ScreenScale(14), COL_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		local circles = {}
		local mouseX, mouseY = gui.MousePos()
		local hover = nil

		if k and k > 0 then
			local radius = math.Clamp(math.min(rect.w, rect.h) * 0.016, 10, 26)
			local pad = radius + ScreenScale(6)

			for i, point in ipairs(MTDM.points) do
				local x, y = WorldToScreen(point.pos, rect, center, k)
				local cx = math.Clamp(x, rect.x + pad, rect.x + rect.w - pad)
				local cy = math.Clamp(y, rect.y + pad, rect.y + rect.h - pad)

				local distSqr = (mouseX - cx) * (mouseX - cx) + (mouseY - cy) * (mouseY - cy)
				local isHover = distSqr <= (radius + ScreenScale(4)) * (radius + ScreenScale(4))

				if isHover then hover = i end

				circles[i] = {x = cx, y = cy, r = radius, off = (cx ~= x or cy ~= y), ox = x, oy = y}
			end

			for i, circle in pairs(circles) do
				local point = MTDM.points[i]
				local isHover = hover == i
				local isSelected = MTDM.selected == i
				local votes = MTDM.votes[i] or 0

				local x, y, r = circle.x, circle.y, circle.r

				local col = isSelected and Color(120, 220, 150) or (isHover and Color(80, 160, 255) or COL_AUD)

				DrawCircle(x, y, r + ScreenScale(5), Color(col.r, col.g, col.b, isHover and 80 or 40))
				DrawCircle(x, y, r, Color(col.r, col.g, col.b, 235))
				DrawCircle(x, y, r - ScreenScale(2), Color(18, 14, 26, isHover and 235 or 210))
				DrawCircle(x, y, r * 0.34, Color(col.r, col.g, col.b, 200))

				draw.SimpleTextOutlined(tostring(point.group), "MTDM_PointNum", x, y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)

				local voteText = "(" .. votes .. ")"
				draw.SimpleTextOutlined(voteText, "MTDM_Vote", x, y - r - ScreenScale(6), isSelected and Color(140, 255, 170) or color_white,
					TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, color_black)

				if circle.off then
					local dx, dy = circle.ox - x, circle.oy - y
					local len = math.max(math.sqrt(dx * dx + dy * dy), 1)
					dx, dy = dx / len, dy / len

					surface.SetDrawColor(col.r, col.g, col.b, 220)
					surface.DrawLine(x + dx * (r + 2), y + dy * (r + 2), x + dx * (r + ScreenScale(10)), y + dy * (r + ScreenScale(10)))
				end
			end
		end

		MTDM.hover = hover
		self.circles = circles

		if #MTDM.points == 0 then
			draw.SimpleTextOutlined("No insertion points placed on this map. You will spawn randomly.",
				"MTDM_Small", w * 0.5, rect.y + rect.h * 0.5, Color(255, 210, 120),
				TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
		end

		local hint
		if MTDM.selected then
			hint = "Insertion point selected. You can change it until the auditors deploy."
		else
			hint = "Click a circle to pick your insertion point."
		end

		draw.SimpleText(hint, "MTDM_Small", ScreenScale(14), h - ScreenScale(31),
			Color(200, 190, 220, 190), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	frame.Think = function(self)
		if PrepRemaining() <= 0 or MTDM.deployed or zb.CROUND ~= "mtdm" or zb.ROUND_STATE ~= 1 then
			CloseMenu()
			return
		end

		local ply = LocalPlayer()
		if not IsValid(ply) or ply:Team() ~= TEAM_AUD then
			CloseMenu()
		end
	end

	frame.OnMousePressed = function(self, key)
		if key ~= MOUSE_LEFT then return end

		local mouseX, mouseY = gui.MousePos()

		for i, circle in pairs(self.circles or {}) do
			local dx, dy = mouseX - circle.x, mouseY - circle.y
			if dx * dx + dy * dy <= (circle.r + ScreenScale(5)) * (circle.r + ScreenScale(5)) then
				PickSpawn(i)
				return
			end
		end
	end
end

local function OpenMenuAfterIntro()
	local start = zb.ROUND_START or CurTime()
	local delay = (start + INTRO_END + 0.2) - CurTime()
	if delay < 0.25 then delay = 0.25 end

	timer.Simple(delay, function()
		if zb.CROUND ~= "mtdm" or zb.ROUND_STATE ~= 1 then return end
		if not IsValid(LocalPlayer()) or LocalPlayer():Team() ~= TEAM_AUD then return end
		OpenMenu()
	end)
end

hook.Add("StartCommand", "MTDM_IntroFreeze", function(ply, mv)
	if zb.CROUND ~= "mtdm" then return end
	if (zb.ROUND_START or 0) + INTRO_FADE > CurTime() then
		mv:RemoveKey(IN_ATTACK)
		mv:RemoveKey(IN_ATTACK2)
		mv:RemoveKey(IN_FORWARD)
		mv:RemoveKey(IN_BACK)
		mv:RemoveKey(IN_MOVELEFT)
		mv:RemoveKey(IN_MOVERIGHT)
		mv:RemoveKey(IN_JUMP)
	end
end)

local MUSIC = {
	station = nil,
	track = nil,
	state = nil,
	since = 0,
}

local function StopMusic()
	if IsValid(MUSIC.station) then MUSIC.station:Stop() end
	MUSIC.station = nil
	MUSIC.track = nil
	MUSIC.state = nil
end

local MUSIC_PATHS = {
	"sound/mtdm/%s.mp3",
	"mtdm/%s.mp3",
}

local function PlayTrack(name, loop, volume)
	if IsValid(MUSIC.station) then MUSIC.station:Stop() end
	MUSIC.station = nil
	MUSIC.track = name
	MUSIC.since = CurTime()
	MUSIC.loading = true

	local index = 0

	local function TryNext()
		index = index + 1
		local pattern = MUSIC_PATHS[index]

		if not pattern then
			MUSIC.loading = false
			return
		end

		local path = string.format(pattern, name)

		sound.PlayFile(path, "noblock", function(station, errCode, errStr)
			if not IsValid(station) then
				TryNext()
				return
			end

			MUSIC.loading = false

			if MUSIC.track ~= name then
				station:Stop()
				return
			end

			station:SetVolume(volume)
			if loop then station:EnableLooping(true) end
			station:Play()
			MUSIC.station = station
			MUSIC.lastTime = 0
			MUSIC.lastAdvance = CurTime()
		end)
	end

	TryNext()
end

local function StopStation()
	if IsValid(MUSIC.station) then MUSIC.station:Stop() end
	MUSIC.station = nil
	MUSIC.track = nil
end

hook.Add("Think", "MTDM_Music", function()
	if zb.CROUND ~= "mtdm" then
		if MUSIC.state then StopMusic() end
		return
	end

	if MUSIC.state == "gap" then
		if CurTime() < (MUSIC.gapUntil or 0) then return end

		MUSIC.state = "preparation"
		PlayTrack("preparation", true, 0.3)

		return
	end

	if MUSIC.state ~= "auditors" then return end
	if MUSIC.loading then return end
	if CurTime() - (MUSIC.since or 0) < 5 then return end

	local station = MUSIC.station

	local ended = false

	if not IsValid(station) then
		ended = true
	elseif station:GetState() == GMOD_CHANNEL_STOPPED then
		ended = true
	else
		local t = station:GetTime() or -1

		if t >= 0 then
			if t > (MUSIC.lastTime or 0) + 0.001 then
				MUSIC.lastTime = t
				MUSIC.lastAdvance = CurTime()
			elseif CurTime() - (MUSIC.lastAdvance or CurTime()) > 1.5 then
				ended = true
			end
		else
			ended = not station:IsPlaying()
		end
	end

	if not ended then return end

	StopStation()
	MUSIC.state = "gap"
	MUSIC.gapUntil = CurTime() + 3
end)

function MODE:RenderScreenspaceEffects()
	if zb.CROUND ~= "mtdm" then return end

	local t = CurTime() - (zb.ROUND_START or CurTime())
	if t > INTRO_END then return end

	zb.Intro.Screen(t, INTRO_FADE)
end

function MODE:HUDPaint()
	if zb.CROUND ~= "mtdm" or zb.ROUND_STATE ~= 1 then return end

	local t = CurTime() - (zb.ROUND_START or CurTime())
	if t > INTRO_END then return end

	zb.RemoveFade()

	local ply = LocalPlayer()
	local isAud = IsValid(ply) and ply:Team() == TEAM_AUD
	local roleCol = isAud and COL_AUD or Color(214, 138, 62)

	zb.Intro.Draw(t, {
		start = 0.8,
		outAt = 10.9,
		outLen = 1.6,
		label = game.GetMap() .. "   -   " .. os.date("%H:%M"),
		title = "MTDM",
		role = {text = isAud and "Auditor" or "Vagrant", color = roleCol},
		line = isAud and "Nanotrasen sent you to clean the streets." or "They sent auditors after you. Outlive them.",
		rules = isAud and "HUNT EVERY VAGRANT BEFORE THE AUDIT CLOSES" or "SURVIVE THE AUDIT AND WIPE OUT THE NANOTRASEN TEAM",
	})
end
net.Receive("mtdm_start", function()
	if zb.CloseEndScreen then zb.CloseEndScreen() end
	if zb.ResetRoundEnd then zb.ResetRoundEnd() end
	if zb.RemoveFade then zb.RemoveFade() end

	CloseMenu()
	StopMusic()

	zb.fade = 0

	MTDM.prepEnd = nil
	MTDM.deployed = false
	MTDM.selected = nil
	MTDM.points = {}
	MTDM.votes = {}
	MTDM.hover = nil
	MTDM.dismissed = false
end)

net.Receive("mtdm_points", function()
	local count = net.ReadUInt(8)
	local points = {}

	for i = 1, count do
		local pos = net.ReadVector()
		local group = net.ReadUInt(4)
		points[i] = {pos = pos, group = group}
	end

	MTDM.points = points
	MTDM.votes = {}

	local hasBounds = net.ReadBool()
	if hasBounds then
		MTDM.mapMin = net.ReadVector()
		MTDM.mapMax = net.ReadVector()
		MTDM.mapCenter = (MTDM.mapMin + MTDM.mapMax) * 0.5
		MTDM.serverBounds = true
	end

	if IsValid(MTDM.menu) then
		MTDM.menu.circles = {}
	end

	if not MTDM.dismissed then
		OpenMenuAfterIntro()
	end
end)

net.Receive("mtdm_votes", function()
	local count = net.ReadUInt(8)
	local votes = {}

	for i = 1, count do
		votes[i] = net.ReadUInt(8)
	end

	MTDM.votes = votes
end)

net.Receive("mtdm_begin", function()
	local prep = net.ReadFloat()

	MTDM.prepEnd = CurTime() + prep
	MTDM.deployed = false
	MTDM.dismissed = false

	MUSIC.state = "auditors"
	PlayTrack("auditors", false, 0.4)

	if LocalPlayer():Team() == TEAM_AUD then
		OpenMenuAfterIntro()
	end
end)

local function PlayOneShot(name, volume)
	local index = 0

	local function TryNext()
		index = index + 1
		local pattern = MUSIC_PATHS[index]
		if not pattern then return end

		local path = string.format(pattern, name)

		sound.PlayFile(path, "noblock", function(station)
			if not IsValid(station) then
				TryNext()
				return
			end

			station:SetVolume(volume)
			station:Play()
		end)
	end

	TryNext()
end

net.Receive("mtdm_trauma", function()
	PlayOneShot("trauma", 0.5)
end)

net.Receive("mtdm_spawned", function()
	MTDM.deployed = true
	CloseMenu()

	MUSIC.state = "raid"
	PlayTrack(math.random(2) == 1 and "raid1" or "raid2", true, 0.32)
end)

net.Receive("mtdm_end", function()
	local winner = net.ReadUInt(4)

	MTDM.deployed = true
	CloseMenu()
	StopMusic()

	timer.Simple(1.2, function()
		local title, subtitle

		if winner == 0 then
			title = "AUDITORS WIN"
			subtitle = "Nanotrasen has purged the vagrants."
		elseif winner == 1 then
			title = "VAGRANTS WIN"
			subtitle = "The vagrants survived the audit."
		else
			title = "ROUND OVER"
			subtitle = "No clear winner."
		end

		zb.OpenEndScreen({title = title, subtitle = subtitle})
	end)
end)

hook.Add("HUDPaint", "MTDM_PrepHUD", function()
	if zb.CROUND ~= "mtdm" or zb.ROUND_STATE ~= 1 then return end
	if CurTime() - (zb.ROUND_START or 0) < INTRO_END then return end

	local ply = LocalPlayer()
	if not IsValid(ply) or ply:Team() ~= TEAM_AUD then return end
	if MTDM.deployed then return end
	if IsValid(MTDM.menu) then return end

	local left = PrepRemaining()
	if left <= 0 then return end

	local w, h = ScrW(), ScrH()
	local text = "AUDITORS DEPLOY IN " .. string.FormattedTime(left, "%02i:%02i")

	draw.SimpleText(text, "MTDM_HUD", w * 0.5 + 1, h * 0.055 + 1, Color(0, 0, 0, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(text, "MTDM_HUD", w * 0.5, h * 0.055, COL_AUD, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end)

hook.Add("HG_NoSoundproof", "MTDM_AuditorNoSoundproof", function(talker, listener)
	if zb.CROUND ~= "mtdm" then return end
	if not IsValid(talker) or not IsValid(listener) then return end
	if talker:Team() ~= TEAM_AUD or listener:Team() ~= TEAM_AUD then return end

	return true
end)