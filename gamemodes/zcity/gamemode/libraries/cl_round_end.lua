-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\cl_round_end.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
zb = zb or {}

local function CreateFonts()
	surface.CreateFont("ZB_EndTitle", {font = "ITC Garamond Book", size = ScreenScaleH(30), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_EndMVPName", {font = "ITC Garamond Book", size = ScreenScaleH(22), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_EndMVPBig", {font = "ITC Garamond Book", size = ScreenScaleH(92), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_EndStat", {font = "Manrope", size = ScreenScaleH(15), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_EndRow", {font = "Manrope", size = ScreenScaleH(9), weight = 700, extended = true, antialias = true})
	surface.CreateFont("ZB_EndSmall", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "ZB_RoundEndFonts", CreateFonts)

net.Receive("zb_round_mvp", function()
	zb.RoundKills = {}
	for i = 1, net.ReadUInt(8) do
		local ply = net.ReadEntity()
		local kills = net.ReadUInt(12)
		if IsValid(ply) then zb.RoundKills[ply] = kills end
	end

	if not net.ReadBool() then
		zb.RoundMVP = {none = true}
		return
	end

	zb.RoundMVP = {
		ent = net.ReadEntity(),
		nick = net.ReadString(),
		name = net.ReadString(),
		steamid = net.ReadString(),
		label = net.ReadString(),
		kills = net.ReadUInt(12),
		damage = net.ReadUInt(20),
		xp = net.ReadUInt(12),
		score = net.ReadUInt(16),
		alive = net.ReadBool(),
	}

	timer.Create("ZB_MVPBanner", 3, 1, function()
		if zb.RoundMVP and not zb.RoundMVP.none and not zb.EndScreenShown then
			zb.MVPBannerStart = CurTime()
		end
	end)
end)

function zb.ResetRoundEnd()
	zb.RoundMVP = nil
	zb.RoundKills = nil
	zb.EndScreenShown = false
	zb.MVPBannerStart = nil
	timer.Remove("ZB_MVPBanner")
	if zb.StopRoundEndEffect then zb.StopRoundEndEffect() end
end

function zb.CloseEndScreen()
	if IsValid(hmcdEndMenu) then hmcdEndMenu:Remove() end
	hmcdEndMenu = nil
end

function zb.EndScreenRows()
	local rows = {}
	for _, ply in player.Iterator() do
		if ply:Team() == TEAM_SPECTATOR then continue end

		local charName = ply:GetPlayerName()
		rows[#rows + 1] = {
			ply = ply,
			name = charName ~= "" and charName or ply:Nick(),
			nick = ply:Nick(),
			color = ply:GetPlayerColor():ToColor(),
			frags = ply:Frags(),
			tag = (ply.won and "WINNER") or (ply.most_violent_player and "MOST VIOLENT") or nil,
			status = (not ply:Alive() and "DIED") or nil,
			steamid = not ply:IsBot() and ply:SteamID64() or nil,
		}
	end

	table.sort(rows, function(a, b)
		if a.frags ~= b.frags then return a.frags > b.frags end
		return a.name < b.name
	end)
	return rows
end

local function CreateRow(parent, info)
	local UI = hg.InvUI
	local C = UI.Col

	local row = parent:Add("DButton")
	row:SetText("")
	row:Dock(TOP)
	row:SetTall(ScreenScaleH(21))
	row:DockMargin(0, 0, ScreenScaleH(4), ScreenScaleH(2))

	local textCol, subCol = Color(0, 0, 0), Color(0, 0, 0)

	function row:Paint(w, h)
		self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
		local hv = self.hover
		UI.DrawTile(w, h, hv, false)
		UI.LerpCol(textCol, hv, info.status and C.muted or C.text, C.onAccent)
		UI.LerpCol(subCol, hv, C.muted, C.onAccent)

		local p = ScreenScaleH(6)
		surface.SetDrawColor(info.color)
		surface.DrawRect(0, 0, ScreenScaleH(2), h)

		local kills = zb.RoundKills and zb.RoundKills[info.ply] or 0
		draw.SimpleText(tostring(kills), "ZB_EndRow", w - p, h / 2, textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		local mvp = zb.RoundMVP
		local isMVP = mvp and not mvp.none and IsValid(info.ply) and mvp.ent == info.ply
		local tag = isMVP and "MVP" or info.tag
		local right = w - p - ScreenScaleH(22)
		local gap = ScreenScaleH(8)
		surface.SetFont("ZB_EndSmall")
		if info.status then
			draw.SimpleText(info.status, "ZB_EndSmall", right, h / 2, subCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			right = right - surface.GetTextSize(info.status) - gap
		end
		if tag then
			draw.SimpleText(tag, "ZB_EndSmall", right, h / 2, textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			right = right - surface.GetTextSize(tag) - gap
		end
		local style = hg.Style and hg.Style.Round and hg.Style.Round[info.ply]
		if style then
			local rank = hg.Style.Ranks[style.best]
			local text = rank.letter .. "  " .. style.total
			draw.SimpleText(text, "ZB_EndSmall", right, h / 2, rank.col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			right = right - surface.GetTextSize(text) - gap
		end

		local textX = p + ScreenScaleH(2)
		local maxW = right - textX
		draw.SimpleText(UI.FitText(info.name, "ZB_EndRow", maxW), "ZB_EndRow", textX, h * 0.38, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(UI.FitText(info.nick, "ZB_EndSmall", maxW), "ZB_EndSmall", textX, h * 0.74, subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	function row:DoClick()
		if info.steamid then gui.OpenURL("https://steamcommunity.com/profiles/" .. info.steamid) end
	end

	return row
end

local function DrawStat(x, y, w, value, label, valueCol, labelCol)
	draw.SimpleText(value, "ZB_EndStat", x + w / 2, y, valueCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(label, "ZB_EndSmall", x + w / 2, y + ScreenScaleH(17), labelCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function SetupMVPModel(panel, source)
	panel:SetModel(source:GetModel())

	local ent = panel:GetEntity()
	if not IsValid(ent) then return false end

	ent:SetSkin(source:GetSkin())
	for i = 0, source:GetNumBodyGroups() - 1 do
		ent:SetBodygroup(i, source:GetBodygroup(i))
	end
	for i = 0, #source:GetMaterials() - 1 do
		local material = source:GetSubMaterial(i)
		if material ~= "" then ent:SetSubMaterial(i, material) end
	end

	local color = source:GetPlayerColor()
	function ent:GetPlayerColor() return color end
	hg.CopyAccessoryColor(source, ent)

	local accessories = source:GetNetVar("Accessories")
	if isstring(accessories) then accessories = accessories ~= "" and {accessories} or {} end
	if not istable(accessories) then accessories = {} end

	function panel:PostDrawModel(drawn)
		if not DrawAccesories then return end
		for _, name in ipairs(accessories) do
			local data = hg.Accessories and hg.Accessories[name]
			if data then DrawAccesories(drawn, drawn, name, data, false, true) end
		end
		drawn:SetupBones()
	end

	local sequence = ent:LookupSequence("idle_all_01")
	if sequence and sequence >= 0 then ent:ResetSequence(sequence) end

	panel:SetFOV(26)
	panel:SetCamPos(Vector(240, 0, 40))
	panel:SetLookAt(Vector(0, 0, 36))
	return true
end

local function CreateMVPCard(parent)
	local UI = hg.InvUI
	local C = UI.Col
	local S = hg.MenuStyle

	local card = vgui.Create("DPanel", parent)
	card.Reveal = 0
	card:SetPaintBackground(true)

	local model = vgui.Create("DModelPanel", card)
	model:SetMouseInputEnabled(false)
	model:SetVisible(false)

	function model:LayoutEntity(ent)
		ent:SetAngles(Angle(0, 18 + math.sin(RealTime() * 0.6) * 10, 0))
		self:RunAnimation()
	end

	local avatar = vgui.Create("AvatarImage", card)
	avatar:SetVisible(false)

	local function FooterHeight(h)
		return ScreenScaleH(104)
	end

	function card:Think()
		local mvp = zb.RoundMVP
		local ready = mvp and not mvp.none and self.Reveal > 0.9
		avatar:SetVisible(ready and true or false)
		model:SetVisible((ready and self.HasModel) and true or false)

		if mvp == self.Shown then return end
		self.Shown = mvp
		self.HasModel = false
		if not mvp or mvp.none then return end

		if IsValid(mvp.ent) then
			avatar:SetPlayer(mvp.ent, 184)
			self.HasModel = SetupMVPModel(model, mvp.ent)
		elseif mvp.steamid ~= "" then
			avatar:SetSteamID(mvp.steamid, 184)
		end

		self.Reveal = 0
		S.Tap("shitty/tap_release.wav")
	end

	function card:PerformLayout(w, h)
		local footer = FooterHeight(h)
		local p = ScreenScaleH(8)
		local size = ScreenScaleH(26)
		model:SetPos(0, 0)
		model:SetSize(w, h - footer)
		avatar:SetPos(p, h - footer + p)
		avatar:SetSize(size, size)
	end

	function card:Paint(w, h)
		local mvp = zb.RoundMVP
		local p = ScreenScaleH(8)

		if not mvp or mvp.none then
			surface.SetDrawColor(C.tile)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(C.tileBorder)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
			draw.SimpleText("MVP", "ZB_EndMVPBig", w / 2, h / 2, Color(255, 255, 255, 14), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(mvp and "NO MVP THIS ROUND" or "...", "ZB_EndSmall", w / 2, h / 2, C.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end

		self.Reveal = S.Ease(self.Reveal, 1, 7)
		surface.SetDrawColor(C.accent)
		surface.DrawRect(0, h * (1 - self.Reveal), w, h * self.Reveal)
		if self.Reveal < 0.9 then return end

		local footer = FooterHeight(h)
		local top = h - footer
		local ink = C.onAccent

		local px, py = self:LocalToScreen(0, 0)
		render.SetScissorRect(px, py, px + w, py + top, true)
		surface.SetDrawColor(ink.r, ink.g, ink.b, 16)
		local step = math.max(ScreenScaleH(6), 4)
		for o = -top, w, step do
			surface.DrawLine(o, top, o + top, 0)
		end
		render.SetScissorRect(0, 0, 0, 0, false)

		draw.SimpleText("MVP", "ZB_EndMVPBig", w / 2, top * 0.46, Color(ink.r, ink.g, ink.b, 34), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("ROUND MVP", "ZB_EndSmall", p, p, ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(mvp.alive and "SURVIVED" or "FELL IN BATTLE", "ZB_EndSmall", w - p, p, Color(ink.r, ink.g, ink.b, 170), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		surface.SetDrawColor(ink)
		surface.DrawRect(0, top, w, footer)

		local plate = C.white
		local mute = Color(255, 255, 255, 150)
		local textX = p * 2 + ScreenScaleH(26)
		local maxW = w - textX - p

		draw.SimpleText(UI.FitText(mvp.name, "ZB_EndMVPName", maxW), "ZB_EndMVPName", textX, top + p - ScreenScaleH(3), plate, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(UI.FitText(mvp.nick, "ZB_EndSmall", maxW), "ZB_EndSmall", textX, top + p + ScreenScaleH(19), mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local labelY = top + p + ScreenScaleH(33)
		surface.SetFont("ZB_EndRow")
		local labelW, labelH = surface.GetTextSize(mvp.label)
		local pillPad = ScreenScaleH(4)
		surface.SetDrawColor(plate)
		surface.DrawRect(p, labelY, labelW + pillPad * 2, labelH + ScreenScaleH(2))
		draw.SimpleText(mvp.label, "ZB_EndRow", p + pillPad, labelY + ScreenScaleH(1), ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local statY = h - p - ScreenScaleH(26)
		local stats = {
			{tostring(mvp.kills), "KILLS"},
			{tostring(mvp.damage), "DAMAGE"},
			{tostring(mvp.score), "SCORE"},
		}
		if mvp.xp > 0 then stats[#stats + 1] = {"+" .. mvp.xp, "XP"} end

		local col = (w - p * 2) / #stats
		surface.SetDrawColor(255, 255, 255, 40)
		surface.DrawRect(p, statY - ScreenScaleH(4), w - p * 2, 1)
		for i, stat in ipairs(stats) do
			local x = p + col * (i - 1)
			DrawStat(x, statY, col, stat[1], stat[2], plate, mute)
			if i > 1 then
				surface.SetDrawColor(255, 255, 255, 40)
				surface.DrawRect(x, statY, 1, ScreenScaleH(24))
			end
		end
	end

	return card
end

local function BuildEndScreen(opts)
	zb.CloseEndScreen()
	opts = opts or {}

	local UI = hg.InvUI
	local C = UI.Col
	local rows = opts.rows or zb.EndScreenRows()

	zb.EndScreenShown = true
	zb.MVPBannerStart = nil
	surface.PlaySound("gui/wpn_moveselect.wav")

	local frame = vgui.Create("ZFrame")
	hmcdEndMenu = frame

	local w, h = ScrW() * 0.66, ScrH() * 0.76
	local pad = ScreenScaleH(10)
	local head = ScreenScaleH(44)
	frame:SetSize(w, h)
	frame:Center()
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame:ShowCloseButton(false)
	frame:SetDraggable(false)
	frame:DockPadding(pad, head, pad, pad)

	local title = opts.title or "Round over"
	local subtitle = opts.subtitle

	function frame:Paint(pw, ph)
		UI.DrawBox(0, 0, pw, ph, self)
		draw.SimpleText(UI.FitText(title, "ZB_EndTitle", pw - pad * 2 - ScreenScaleH(24)), "ZB_EndTitle", pad, ScreenScaleH(5), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		if subtitle then
			draw.SimpleText(UI.FitText(subtitle, "ZB_EndSmall", pw - pad * 2), "ZB_EndSmall", pad, ScreenScaleH(35), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local closeSize = ScreenScaleH(14)
	UI.CreateCloseButton(frame, w - pad - closeSize, pad, closeSize, zb.CloseEndScreen)

	local LV = hg.Levels
	if LV and LV.DrawRoundSummary and engine.ActiveGamemode() == "zcity" then
		local summaryPanel = vgui.Create("DPanel", frame)
		summaryPanel:Dock(BOTTOM)
		summaryPanel:SetTall(ScreenScaleH(60))
		summaryPanel:DockMargin(0, pad, 0, 0)
		summaryPanel.opened = CurTime()
		function summaryPanel:Paint(pw, ph)
			local a = math.Clamp((CurTime() - self.opened - 0.3) / 0.4, 0, 1)
			if a > 0 and LV.PlaySummaryLevelSound then LV.PlaySummaryLevelSound() end
			surface.SetDrawColor(255, 255, 255, 10 * a)
			surface.DrawRect(0, 0, pw, ph)
			surface.SetDrawColor(255, 255, 255, 30 * a)
			surface.DrawRect(0, 0, pw, 1)
			LV.DrawRoundSummary(0, 0, pw, ph, a, "ZB_EndRow", "ZB_EndSmall")
		end
	end

	local card = CreateMVPCard(frame)
	card:Dock(LEFT)
	card:SetWide(w * 0.34)
	card:DockMargin(0, 0, pad, 0)

	local scroll = vgui.Create("DScrollPanel", frame)
	scroll:Dock(FILL)
	UI.StyleScroll(scroll)

	for _, info in ipairs(rows) do
		CreateRow(scroll, info)
	end

	return frame
end

hook.Add("HUDPaint", "ZB_MVPBanner", function()
	local start = zb.MVPBannerStart
	local mvp = zb.RoundMVP
	if not start or not mvp or mvp.none then return end

	local t = CurTime() - start
	if t > 7 then
		zb.MVPBannerStart = nil
		return
	end

	local alpha = math.min(t / 0.3, (7 - t) / 0.5, 1)
	if zb.DrawMVPBanner and zb.DrawMVPBanner(mvp, t, alpha) then return end

	local w, h = ScreenScaleH(170), ScreenScaleH(36)
	local x, y = ScrW() / 2 - w / 2, ScrH() * 0.14

	surface.SetDrawColor(255, 255, 255, 235 * alpha)
	surface.DrawRect(x, y, w, h)

	local ink = Color(12, 12, 12, 255 * alpha)
	local p = ScreenScaleH(7)
	draw.SimpleText("MVP  ·  " .. mvp.label, "ZB_EndSmall", x + p, y + p * 0.7, ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(hg.InvUI.FitText(mvp.name, "ZB_EndMVPName", w - p * 2), "ZB_EndMVPName", x + p, y + h - p * 0.4, ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
end)

local FX_DURATION = 2.8
local FX_RELEASE = 2.0
local fx = {active = false}
local shotRT, shotMat

local grayscale = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_brightness"] = -0.04,
	["$pp_colour_contrast"] = 1.18,
	["$pp_colour_colour"] = 0.08,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0,
}

local gradientU = Material("vgui/gradient-u")
local gradientD = Material("vgui/gradient-d")

surface.CreateFont("ZB_FxTitle", {font = "ITC Garamond Book", size = ScreenScaleH(46), weight = 500, extended = true, antialias = true})

local function ShotMaterial()
	if not shotRT then
		shotRT = GetRenderTargetEx("zb_roundend_shot", ScrW(), ScrH(), RT_SIZE_FULL_FRAME_BUFFER, MATERIAL_RT_DEPTH_NONE, 0, 0, IMAGE_FORMAT_RGB888)
		shotMat = CreateMaterial("zb_roundend_shot_mat", "UnlitGeneric", {
			["$basetexture"] = shotRT:GetName(),
			["$vertexcolor"] = "1",
			["$vertexalpha"] = "1",
		})
		shotMat:SetTexture("$basetexture", shotRT)
	end
	return shotMat
end

local function Release()
	if fx.released then return end
	fx.released = true
	if fx.queue then
		local opts = fx.queue
		fx.queue = nil
		BuildEndScreen(opts)
	end
end

function zb.StartRoundEndEffect(force)
	if not force and zb.IsCSMode and zb.IsCSMode() then return end

	ShotMaterial()
	fx.active = true
	fx.pending = true
	fx.released = false
	fx.start = nil
	fx.queue = nil

	local round = CurrentRound and CurrentRound()
	fx.subtitle = string.upper(tostring(round and (round.PrintName or round.name) or ""))
end

function zb.StopRoundEndEffect()
	fx.active = false
	fx.pending = false
	fx.queue = nil
end

function zb.OpenEndScreen(opts)
	if fx.active and not fx.released then
		fx.queue = opts or {}
		zb.EndScreenShown = true
		zb.MVPBannerStart = nil
		return
	end
	return BuildEndScreen(opts)
end

hook.Add("RenderScreenspaceEffects", "ZB_RoundEndCapture", function()
	if not fx.pending then return end
	fx.pending = false

	render.UpdateScreenEffectTexture()
	render.CopyTexture(render.GetScreenEffectTexture(), shotRT)
	fx.start = RealTime()
	surface.PlaySound("other/cameraflash.mp3")
end)

hook.Add("DrawOverlay", "ZB_RoundEndEffect", function()
	if not fx.active or not fx.start then return end

	local t = RealTime() - fx.start
	if t >= FX_RELEASE then Release() end
	if t >= FX_DURATION then
		fx.active = false
		return
	end

	local w, h = ScrW(), ScrH()
	local outro = math.Clamp((t - FX_RELEASE) / (FX_DURATION - FX_RELEASE), 0, 1)
	local alpha = 1 - math.ease.InOutCubic(outro)

	local zoom = 1 + 0.06 * math.ease.OutCubic(math.Clamp(t / FX_DURATION, 0, 1))
	local zw, zh = w * zoom, h * zoom

	surface.SetMaterial(shotMat)
	surface.SetDrawColor(255, 255, 255, 255 * alpha)
	surface.DrawTexturedRect((w - zw) / 2, (h - zh) / 2, zw, zh)

	if alpha > 0.98 then DrawColorModify(grayscale) end

	local edge = h * 0.35
	surface.SetDrawColor(0, 0, 0, 200 * alpha)
	surface.SetMaterial(gradientU)
	surface.DrawTexturedRect(0, 0, w, edge)
	surface.SetMaterial(gradientD)
	surface.DrawTexturedRect(0, h - edge, w, edge)

	local bar = math.ceil(h * 0.1 * math.ease.OutCubic(math.Clamp(t / 0.6, 0, 1)) * alpha)
	if bar > 0 then
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(-2, -2, w + 4, bar + 2)
		surface.DrawRect(-2, h - bar, w + 4, bar + 4)
	end

	local textA = math.Clamp((t - 0.35) / 0.5, 0, 1) * alpha
	if textA > 0 then
		local rise = (1 - math.ease.OutCubic(math.Clamp((t - 0.35) / 0.7, 0, 1))) * ScreenScaleH(8)
		draw.SimpleText("Round over", "ZB_FxTitle", w / 2 + 2, h * 0.46 + rise + 2, Color(0, 0, 0, 180 * textA), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("Round over", "ZB_FxTitle", w / 2, h * 0.46 + rise, Color(255, 255, 255, 255 * textA), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		surface.SetFont("ZB_FxTitle")
		local tw = surface.GetTextSize("Round over")
		local lineW = tw * math.ease.OutCubic(math.Clamp((t - 0.6) / 0.6, 0, 1))
		surface.SetDrawColor(255, 255, 255, 220 * textA)
		surface.DrawRect(w / 2 - lineW / 2, h * 0.46 + ScreenScaleH(26), lineW, math.max(ScreenScaleH(0.8), 1))

		if fx.subtitle ~= "" then
			draw.SimpleText(fx.subtitle, "ZB_EndSmall", w / 2, h * 0.46 + ScreenScaleH(36), Color(255, 255, 255, 170 * textA), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local flash = 1 - math.Clamp(t / 0.3, 0, 1)
	if flash > 0 then
		surface.SetDrawColor(255, 255, 255, 255 * flash * flash)
		surface.DrawRect(0, 0, w, h)
	end
end)
