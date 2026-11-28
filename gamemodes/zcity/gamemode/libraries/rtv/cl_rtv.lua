-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\rtv\\cl_rtv.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local maps = {}
local time = 0
local votes = {}
local voters = {}
local winmap = ""
local myVote
local rtvStarted = false
local rtvEnded = false
local endedAt = 0

local VoteCD = 0

local white = Color(255, 255, 255)
local dim = Color(255, 255, 255, 150)
local faint = Color(255, 255, 255, 60)
local amber = Color(235, 175, 80)

local function CreateFonts()
	surface.CreateFont("RTV_Title", {font = "Manrope", size = ScreenScaleH(16), weight = 800, extended = true, antialias = true})
	surface.CreateFont("RTV_Timer", {font = "Manrope", size = ScreenScaleH(12), weight = 800, extended = true, antialias = true})
	surface.CreateFont("RTV_Big", {font = "Manrope", size = ScreenScaleH(26), weight = 800, extended = true, antialias = true})
	surface.CreateFont("RTV_Name", {font = "Manrope", size = ScreenScaleH(11), weight = 800, extended = true, antialias = true})
	surface.CreateFont("RTV_Count", {font = "Manrope", size = ScreenScaleH(20), weight = 800, extended = true, antialias = true})
	surface.CreateFont("RTV_Text", {font = "Manrope", size = ScreenScaleH(7), weight = 700, extended = true, antialias = true})
	surface.CreateFont("RTV_Small", {font = "Manrope", size = ScreenScaleH(5.5), weight = 700, extended = true, antialias = true})
	surface.CreateFont("RTV_Random", {font = "Manrope", size = ScreenScaleH(70), weight = 800, extended = true, antialias = true})
	surface.CreateFont("RTV_Cinema", {font = "ITC Garamond Book", size = ScreenScaleH(48), weight = 500, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "RTV_Fonts", CreateFonts)

local gradientD = Material("vgui/gradient-d")
local gradientU = Material("vgui/gradient-u")

local function PrettyName(map)
	if not map or map == "" then return "" end
	if map == "random" then return "Random Map" end
	local parts = string.Explode("_", map)
	if #parts > 1 then table.remove(parts, 1) end
	for i, part in ipairs(parts) do
		parts[i] = string.upper(string.Left(part, 1)) .. string.sub(part, 2)
	end
	return table.concat(parts, " ")
end

local function MapPrefix(map)
	if map == "random" then return "???" end
	local prefix = string.match(map or "", "^([^_]+)_")
	return prefix and string.upper(prefix) or "MAP"
end

local thumbCache = {}

local function Thumb(map)
	if not map or map == "random" then return false end
	if thumbCache[map] ~= nil then return thumbCache[map] end
	local mat = Material("maps/thumb/" .. map .. ".png", "smooth")
	if mat:IsError() then mat = Material("maps/" .. map .. ".png", "smooth") end
	thumbCache[map] = not mat:IsError() and mat or false
	return thumbCache[map]
end

local function TotalVotes()
	local total = 0
	for _, count in pairs(votes) do total = total + count end
	return total
end

local STYLE_RES = 96
local LEVELS = 6
local POINT_FLAGS = 1 + 4 + 8
local WRAP_FLAGS = 1

local styleCache = {}
local styleQueue = {}
local noiseMat, scanMat

local function Styled(map)
	if styleCache[map] ~= nil then return styleCache[map] end
	if not Thumb(map) then
		styleCache[map] = false
		return false
	end
	styleQueue[map] = true
end

local function MakeMaterial(name, rt)
	local mat = CreateMaterial(name .. "_mat", "UnlitGeneric", {
		["$basetexture"] = rt:GetName(),
		["$vertexcolor"] = "1",
		["$vertexalpha"] = "1",
	})
	mat:SetTexture("$basetexture", rt)
	return mat
end

local function BuildStyled(map)
	local thumb = Thumb(map)
	local id = string.gsub(map, "[^%w_]", "_")
	local src = GetRenderTargetEx("rtv_style_src", STYLE_RES, STYLE_RES, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, 0, 0, IMAGE_FORMAT_RGB888)
	local dst = GetRenderTargetEx("rtv_style_" .. id, STYLE_RES, STYLE_RES, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, POINT_FLAGS, 0, IMAGE_FORMAT_RGB888)

	local lum = {}
	local lo, hi = 1, 0

	render.PushRenderTarget(src)
		render.Clear(0, 0, 0, 255, true, true)
		cam.Start2D()
			surface.SetMaterial(thumb)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(0, 0, STYLE_RES, STYLE_RES)
		cam.End2D()
		render.CapturePixels()
		for y = 0, STYLE_RES - 1 do
			for x = 0, STYLE_RES - 1 do
				local r, g, b = render.ReadPixel(x, y)
				local l = (0.299 * r + 0.587 * g + 0.114 * b) / 255
				lum[y * STYLE_RES + x] = l
				if l < lo then lo = l end
				if l > hi then hi = l end
			end
		end
	render.PopRenderTarget()

	local range = math.max(hi - lo, 0.05)

	render.PushRenderTarget(dst)
		render.Clear(0, 0, 0, 255, true, true)
		cam.Start2D()
			draw.NoTexture()
			for y = 0, STYLE_RES - 1 do
				for x = 0, STYLE_RES - 1 do
					local t = math.Clamp((lum[y * STYLE_RES + x] - lo) / range, 0, 1)
					t = t * t * (3 - 2 * t)
					t = t * t * (3 - 2 * t)
					t = math.Round(t * (LEVELS - 1)) / (LEVELS - 1)
					local v = 12 + 236 * t
					surface.SetDrawColor(v, v, v, 255)
					surface.DrawRect(x, y, 1, 1)
				end
			end
		cam.End2D()
	render.PopRenderTarget()

	styleCache[map] = MakeMaterial("rtv_style_" .. id, dst)
end

local function BuildOverlays()
	local noise = GetRenderTargetEx("rtv_noise", 128, 128, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, WRAP_FLAGS, 0, IMAGE_FORMAT_RGBA8888)
	render.PushRenderTarget(noise)
		render.Clear(0, 0, 0, 0, true, true)
		cam.Start2D()
			draw.NoTexture()
			for y = 0, 127 do
				for x = 0, 127 do
					local v = math.random(0, 255)
					surface.SetDrawColor(v, v, v, 255)
					surface.DrawRect(x, y, 1, 1)
				end
			end
		cam.End2D()
	render.PopRenderTarget()
	noiseMat = MakeMaterial("rtv_noise", noise)

	local scan = GetRenderTargetEx("rtv_scan", 4, 4, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, WRAP_FLAGS, 0, IMAGE_FORMAT_RGBA8888)
	render.PushRenderTarget(scan)
		render.Clear(255, 255, 255, 255, true, true)
		cam.Start2D()
			draw.NoTexture()
			surface.SetDrawColor(0, 0, 0, 255)
			surface.DrawRect(0, 0, 4, 1)
		cam.End2D()
	render.PopRenderTarget()
	scanMat = MakeMaterial("rtv_scan", scan)
end

hook.Add("PostRender", "RTV_BuildStyle", function()
	if not noiseMat then
		BuildOverlays()
		return
	end
	local map = next(styleQueue)
	if not map then return end
	styleQueue[map] = nil
	if styleCache[map] == nil then BuildStyled(map) end
end)

local function DrawFilm(w, h, strength)
	if not noiseMat then return end
	surface.SetMaterial(scanMat)
	surface.SetDrawColor(0, 0, 0, 70 * strength)
	surface.DrawTexturedRectUV(0, 0, w, h, 0, 0, w / ScreenScaleH(1.5) / 4, h / ScreenScaleH(1.5) / 4)

	local ox, oy = math.random(), math.random()
	surface.SetMaterial(noiseMat)
	surface.SetDrawColor(255, 255, 255, 14 * strength)
	surface.DrawTexturedRectUV(0, 0, w, h, ox, oy, ox + w / 256, oy + h / 256)
end

local function DrawThumbCard(thumb, x, y, size, alpha)
	surface.SetDrawColor(0, 0, 0, 160 * alpha / 255)
	surface.DrawRect(x + ScreenScaleH(3), y + ScreenScaleH(3), size, size)
	surface.SetMaterial(thumb)
	surface.SetDrawColor(255, 255, 255, alpha)
	surface.DrawTexturedRect(x, y, size, size)
	surface.SetDrawColor(255, 255, 255, 200 * alpha / 255)
	surface.DrawOutlinedRect(x, y, size, size, math.max(ScreenScaleH(1), 1))
end

local function DrawCover(mat, x, y, w, h, tint)
	local tw, th = mat:Width(), mat:Height()
	if tw <= 0 or th <= 0 then tw, th = 1, 1 end
	local scale = math.max(w / tw, h / th)
	local dw, dh = tw * scale, th * scale
	surface.SetMaterial(mat)
	surface.SetDrawColor(tint, tint, tint, 255)
	surface.DrawTexturedRect(x + (w - dw) / 2, y + (h - dh) / 2, dw, dh)
end

local function DrawRotatedText(panel, text, font, x, y, col)
	local sx, sy = panel:LocalToScreen(x, y)
	local m = Matrix()
	m:Translate(Vector(sx, sy, 0))
	m:Rotate(Angle(0, -90, 0))
	cam.PushModelMatrix(m, true)
		draw.SimpleText(text, font, 0, 0, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	cam.PopModelMatrix()
end


local function Strip(frame, map, index)
	local strip = vgui.Create("DButton", frame)
	strip:SetText("")
	strip.Map = map
	strip.weight = 1
	strip.expand = 0
	strip.flash = 0
	strip.reveal = 0
	strip.revealDelay = index * 0.06

	function strip:Paint(w, h)
		local count = votes[map] or 0
		local mine = myVote == map
		local won = rtvEnded and winmap == map
		local p = ScreenScaleH(10)
		self.flash = math.max(self.flash - FrameTime() * 2.5, 0)
		self.reveal = math.Clamp((CurTime() - frame.openedAt - self.revealDelay) / 0.5, 0, 1)
		local reveal = math.ease.OutCubic(self.reveal)

		local tint = 95 + 160 * math.max(self.expand, won and 1 or 0)
		local thumb = Thumb(map)
		local styled = thumb and Styled(map)
		if styled then
			DrawCover(styled, 0, 0, w, h, tint * reveal)
		elseif thumb then
			surface.SetDrawColor(14, 14, 14, 255)
			surface.DrawRect(0, 0, w, h)
		else
			surface.SetDrawColor(18, 18, 18, 255)
			surface.DrawRect(0, 0, w, h)
			draw.SimpleText(map == "random" and "?" or MapPrefix(map), "RTV_Random", w / 2, h * 0.42, Color(255, 255, 255, (15 + 30 * self.expand) * reveal), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		surface.SetMaterial(gradientD)
		surface.SetDrawColor(0, 0, 0, 245)
		surface.DrawTexturedRect(0, h * 0.45, w, h * 0.55)
		surface.SetMaterial(gradientU)
		surface.SetDrawColor(0, 0, 0, 170)
		surface.DrawTexturedRect(0, 0, w, h * 0.25)

		DrawFilm(w, h, 1)

		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(w - 1, 0, 1, h)

		if mine or won then
			surface.SetDrawColor(255, 255, 255, 240)
			surface.DrawRect(0, 0, w, ScreenScaleH(2))
		end

		local textAlpha = reveal * (rtvEnded and not won and 0 or 1)
		draw.SimpleText(tostring(count), "RTV_Count", p, ScreenScaleH(58), Color(255, 255, 255, 230 * textAlpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(count == 1 and "VOTE" or "VOTES", "RTV_Small", p, ScreenScaleH(80), Color(255, 255, 255, 140 * textAlpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		if mine then
			draw.SimpleText("YOUR VOTE", "RTV_Small", p, ScreenScaleH(90), Color(255, 255, 255, 230 * textAlpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		local wide = math.Clamp((w - ScreenScaleH(90)) / ScreenScaleH(80), 0, 1)
		if wide < 1 then
			DrawRotatedText(self, string.upper(PrettyName(map)), "RTV_Name", p + ScreenScaleH(12), h - ScreenScaleH(46), Color(255, 255, 255, 230 * (1 - wide) * textAlpha))
		end
		if wide > 0 then
			local a = wide * textAlpha
			if styled and not rtvEnded then
				local size = math.min(ScreenScaleH(80), w - p * 2)
				DrawThumbCard(styled, p, h - ScreenScaleH(80) - size - (1 - wide) * ScreenScaleH(10), size, 255 * a)
			end
			draw.SimpleText(MapPrefix(map), "RTV_Text", p, h - ScreenScaleH(66), Color(255, 255, 255, 150 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			local name = PrettyName(map)
			if hg.InvUI and hg.InvUI.FitText then name = hg.InvUI.FitText(name, "RTV_Big", w - p * 2) end
			draw.SimpleText(name, "RTV_Big", p, h - ScreenScaleH(36), Color(255, 255, 255, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		end

		if self.flash > 0 then
			surface.SetDrawColor(255, 255, 255, 110 * self.flash)
			surface.DrawRect(0, 0, w, h)
		end

		if reveal < 1 then
			surface.SetDrawColor(0, 0, 0, 255 * (1 - reveal))
			surface.DrawRect(0, 0, w, h)
		end
	end

	function strip:DoClick()
		if rtvEnded or VoteCD > CurTime() or myVote == map then return end
		net.Start("ZB_RockTheVote_vote")
			net.WriteString(map)
		net.SendToServer()
		VoteCD = CurTime() + 1
		myVote = map
		self.flash = 1
		surface.PlaySound("buttons/lightswitch2.wav")
	end

	return strip
end

function zb.RTVMenu()
	if IsValid(zb.RTVPanel) then zb.RTVPanel:Remove() end
	system.FlashWindow()

	local W, H = ScrW(), ScrH()

	local frame = vgui.Create("EditablePanel")
	zb.RTVPanel = frame
	frame:SetSize(W, H)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame.openedAt = CurTime()
	frame.winSound = false
	frame.avatars = {}

	local strips = {}
	for i, map in ipairs(maps) do
		strips[i] = Strip(frame, map, i)
	end

	local function StripOf(map)
		for _, strip in ipairs(strips) do
			if strip.Map == map then return strip end
		end
	end

	local function LayoutAvatars()
		local s = ScreenScaleH(15)
		local gap = ScreenScaleH(2)
		local slots = {}
		local alive = {}

		for idx, map in pairs(voters) do
			local ply = Entity(tonumber(idx) or 0)
			local strip = StripOf(map)
			if not IsValid(ply) or not ply:IsPlayer() or not IsValid(strip) then continue end
			alive[ply] = true

			slots[strip] = (slots[strip] or 0) + 1
			local slot = slots[strip] - 1
			local sx, sy = strip:GetPos()
			local sw, sh = strip:GetSize()
			local cols = math.max(math.floor((sw - ScreenScaleH(20) + gap) / (s + gap)), 1)
			local col = slot % cols
			local row = math.floor(slot / cols)
			local tx = sx + ScreenScaleH(10) + col * (s + gap)
			local ty = sh - ScreenScaleH(30) + ScreenScaleH(8) - row * (s + gap)

			local av = frame.avatars[ply]
			if not IsValid(av) then
				av = vgui.Create("AvatarImage", frame)
				av:SetPlayer(ply, 64)
				av:SetSize(s, s)
				av:SetMouseInputEnabled(false)
				av.x, av.y = W / 2, H + s
				av.pop = 0
				frame.avatars[ply] = av
			end
			av.tx, av.ty = tx, ty
			av.visible = not rtvEnded or map == winmap
		end

		for ply, av in pairs(frame.avatars) do
			if not alive[ply] then
				if IsValid(av) then av:Remove() end
				frame.avatars[ply] = nil
			elseif IsValid(av) then
				av.x = Lerp(FrameTime() * 9, av.x, av.tx)
				av.y = Lerp(FrameTime() * 9, av.y, av.ty)
				av.pop = math.min((av.pop or 0) + FrameTime() * 4, 1)
				local size = s * (0.4 + 0.6 * math.ease.OutBack(av.pop))
				av:SetSize(size, size)
				av:SetPos(av.x + (s - size) / 2, av.y + (s - size) / 2)
				av:SetAlpha(av.visible and 255 or 0)
				av:MoveToFront()
			end
		end
	end

	function frame:Think()
		local hovered
		for _, strip in ipairs(strips) do
			if strip:IsHovered() then hovered = strip.Map end
		end

		local n = math.max(#strips, 1)
		local focusWeight = n > 2 and (n - 1) or 1.6
		local total = 0
		for _, strip in ipairs(strips) do
			local target
			if rtvEnded then
				target = strip.Map == winmap and 1 or 0.0001
			else
				target = strip.Map == hovered and focusWeight or 1
			end
			strip.weight = Lerp(FrameTime() * (rtvEnded and 4 or 9), strip.weight, target)
			strip.expand = Lerp(FrameTime() * 9, strip.expand, (strip.Map == hovered and not rtvEnded) and 1 or 0)
			total = total + strip.weight
		end

		local x = 0
		for i, strip in ipairs(strips) do
			local w = (i == #strips) and (W - math.floor(x)) or math.floor(W * strip.weight / total)
			strip:SetPos(math.floor(x), 0)
			strip:SetSize(math.max(w, 0), H)
			x = x + w
		end

		LayoutAvatars()

		if rtvEnded and not self.winSound then
			self.winSound = true
			surface.PlaySound("buttons/blip1.wav")
		end
	end

	local overlay = vgui.Create("DPanel", frame)
	overlay:SetSize(W, H)
	overlay:SetMouseInputEnabled(false)
	function overlay:Paint(w, h)
		local x, y = ScreenScaleH(18), ScreenScaleH(16)

		if not rtvEnded then
			draw.SimpleText("ROCK THE VOTE", "RTV_Title", x, y, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(TotalVotes() .. " / " .. player.GetCount() .. " VOTED  ·  CLICK A MAP TO VOTE", "RTV_Text", x, y + ScreenScaleH(20), dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

			local left = math.max(time - CurTime(), 0)
			draw.SimpleText(string.FormattedTime(left, "%02i:%02i"), "RTV_Timer", w / 2, y, left < 10 and amber or white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			draw.SimpleText("TIME LEFT", "RTV_Small", w / 2, y + ScreenScaleH(16), faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			return
		end

		local t = CurTime() - endedAt
		local a = math.Clamp((t - 0.6) / 0.8, 0, 1)
		if a <= 0 then return end

		surface.SetDrawColor(0, 0, 0, 120 * a)
		surface.DrawRect(0, 0, w, h)

		local rise = (1 - math.ease.OutCubic(a)) * ScreenScaleH(10)
		local thumb = Styled(winmap)
		if thumb then
			local size = ScreenScaleH(90)
			DrawThumbCard(thumb, w / 2 - size / 2, h * 0.42 - ScreenScaleH(16) - size + rise, size, 255 * a)
		end
		draw.SimpleText("NEXT MAP", "RTV_Text", w / 2, h * 0.42 + rise, Color(255, 255, 255, 180 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
		draw.SimpleText(PrettyName(winmap), "RTV_Cinema", w / 2, h * 0.43 + rise, Color(255, 255, 255, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

		local lineW = ScreenScaleH(120) * math.ease.OutCubic(a)
		surface.SetDrawColor(255, 255, 255, 120 * a)
		surface.DrawRect(w / 2 - lineW / 2, h * 0.43 + ScreenScaleH(56) + rise, lineW, 1)

		local count = votes[winmap] or 0
		draw.SimpleText(count .. (count == 1 and " VOTE" or " VOTES") .. "  ·  CHANGING MAP", "RTV_Small", w / 2, h * 0.43 + ScreenScaleH(62) + rise, Color(255, 255, 255, 150 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end

	local close = vgui.Create("DButton", frame)
	close:SetText("")
	surface.SetFont("RTV_Text")
	local cw = surface.GetTextSize("CLOSE") + ScreenScaleH(20)
	close:SetSize(cw, ScreenScaleH(16))
	close:SetPos(W - cw - ScreenScaleH(18), ScreenScaleH(16))
	close.hover = 0
	function close:Paint(w, h)
		self.hover = Lerp(FrameTime() * 14, self.hover, self:IsHovered() and 1 or 0)
		surface.SetDrawColor(0, 0, 0, 140)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(255, 255, 255, 14 + 200 * self.hover)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(255, 255, 255, 80)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		local c = 255 - 240 * self.hover
		draw.SimpleText("CLOSE", "RTV_Text", w / 2, h / 2, Color(c, c, c), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	function close:DoClick()
		frame:Remove()
	end

	return frame
end

function zb.StartRTV()
	maps = net.ReadTable()
	time = net.ReadFloat()
	votes = {}
	voters = {}
	winmap = ""
	myVote = nil
	rtvEnded = false
	zb.RTVMenu()
	rtvStarted = true
end

net.Receive("RTVMenu", function()
	zb.RTVMenu()
end)

function zb.RTVregVote()
	votes = net.ReadTable()
	voters = net.ReadTable() or {}
	local mine = voters[LocalPlayer():EntIndex()]
	if mine then myVote = mine end
end

function zb.EndRTV()
	winmap = net.ReadString()
	rtvEnded = true
	endedAt = CurTime()
	if not IsValid(zb.RTVPanel) and rtvStarted then zb.RTVMenu() end
end

net.Receive("ZB_RockTheVote_start", zb.StartRTV)
net.Receive("ZB_RockTheVote_voteCLreg", zb.RTVregVote)
net.Receive("ZB_RockTheVote_end", zb.EndRTV)
