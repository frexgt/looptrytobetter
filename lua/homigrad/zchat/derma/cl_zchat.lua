-- "addons\\loop\\lua\\homigrad\\zchat\\derma\\cl_zchat.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--made by mrrp :3

local maxLength = GetConVar("zchat_maxmessagelength")

local NoDrop = CreateClientConVar("zchat_dropcharacters", 1, true, false, "Play the character dropping animation when erasing text", 0, 1)
local ShowTextBoxInactive = CreateClientConVar("zchat_showtextboxinactive", 1, true, false, "Showing your text in textbox while chat is turned off", 0, 1)

local DEFAULT_RECT = {x = 0.02, y = 0.62, w = 0.3, h = 0.25}
local MIN_W, MIN_H = 0.16, 0.12
local MAX_W, MAX_H = 0.7, 0.8

local rectVars = {
	x = CreateClientConVar("zchat_x", DEFAULT_RECT.x, true, false, "Chat X position (fraction of screen)", 0, 1),
	y = CreateClientConVar("zchat_y", DEFAULT_RECT.y, true, false, "Chat Y position (fraction of screen)", 0, 1),
	w = CreateClientConVar("zchat_w", DEFAULT_RECT.w, true, false, "Chat width (fraction of screen)", MIN_W, MAX_W),
	h = CreateClientConVar("zchat_h", DEFAULT_RECT.h, true, false, "Chat height (fraction of screen)", MIN_H, MAX_H),
}

local function ClampRect(x, y, w, h)
	local sw, sh = ScrW(), ScrH()
	w = math.Clamp(w, sw * MIN_W, sw * MAX_W)
	h = math.Clamp(h, sh * MIN_H, sh * MAX_H)
	x = math.Clamp(x, 0, sw - w)
	y = math.Clamp(y, 0, sh - h - ScreenScaleH(10))
	return math.Round(x), math.Round(y), math.Round(w), math.Round(h)
end

local function SaveRect(panel)
	local x, y = panel:GetPos()
	local w, h = panel:GetSize()
	RunConsoleCommand("zchat_x", tostring(x / ScrW()))
	RunConsoleCommand("zchat_y", tostring(y / ScrH()))
	RunConsoleCommand("zchat_w", tostring(w / ScrW()))
	RunConsoleCommand("zchat_h", tostring(h / ScrH()))
end

local function CreateUIFonts()
	surface.CreateFont("zChatUI", {font = "Manrope", size = ScreenScaleH(6), weight = 800, extended = true, antialias = true})
	surface.CreateFont("zChatUISmall", {font = "Manrope", size = ScreenScaleH(5), weight = 700, extended = true, antialias = true})
end
CreateUIFonts()
hook.Add("OnScreenSizeChanged", "zChatUIFonts", CreateUIFonts)

local function CallbackBind(self, callback)
	return function(_, ...)
		return callback(self, ...)
	end
end

local function PaintMarkupOverride(text, font, x, y, color, alignX, alignY, alpha)
	alpha = alpha or 255

	-- background for easier reading
	surface.SetTextPos(x + 1, y + 1)
	surface.SetTextColor(0, 0, 0, alpha)
	surface.SetFont(font)
	surface.DrawText(text)

	surface.SetTextPos(x, y)
	surface.SetTextColor(color.r, color.g, color.b, alpha)
	surface.SetFont(font)
	surface.DrawText(text)
end

local PANEL = {}

function PANEL:Init()
	self.text = ""
	self.alpha = 0
	self.fadeDelay = 15
	self.fadeDuration = 5
	self.yAnimDuration = 1

	self.yAnim = 5
end

function PANEL:SetMarkup(text)
	self.text = text

	self.markup = hg.markup.Parse(self.text, self:GetWide())
	self.markup.onDrawText = PaintMarkupOverride

	self:SetTall(self.markup:GetHeight())

	timer.Simple(self.fadeDelay, function()
		if (!IsValid(self)) then
			return
		end

		self:CreateAnimation(self.fadeDuration, {
			index = 3,
			target = {alpha = 0}
		})
	end)

	self:CreateAnimation(self.yAnimDuration, {
		index = 4,
		target = {yAnim = 0},
		easing = "outQuint"
	})

	self:CreateAnimation(0.5, {
		index = 3,
		target = {alpha = 255},
	})
end

function PANEL:PerformLayout(width, height)
	self.markup = hg.markup.Parse(self.text, width)
	self.markup.onDrawText = PaintMarkupOverride

	self:SetTall(self.markup:GetHeight())
end

function PANEL:Paint(width, height)
	local newAlpha

	if (hg.chat:GetActive()) then
		newAlpha = math.max(hg.chat.alpha, self.alpha)
	else
		newAlpha = self.alpha - (255 - hg.chat.realAlpha)
	end

	DisableClipping(true)
		local chatboxX, chatboxY = hg.chat:GetPos()
		local wide, tall = hg.chat:GetSize()

		render.SetScissorRect(chatboxX, chatboxY, chatboxX + wide, chatboxY + tall, true)
			self.markup:draw(0, self.yAnim, nil, nil, newAlpha)
		render.SetScissorRect(0, 0, 0, 0, false)
	DisableClipping(false)
end

vgui.Register("zChatMessage", PANEL, "Panel")

PANEL = {}

DEFINE_BASECLASS("DTextEntry")

function PANEL:Init()
	self:SetFont("zChatFont")
	self:SetUpdateOnType(true)
	self:SetHistoryEnabled(true)

	self.History = hg.chat.messageHistory
	self.droppedCharacters = {}

	self.prevText = ""

	self:SetTextColor(color_white)

	self:SetPaintBackground(false)

	self.m_bLoseFocusOnClickAway = false
end

function PANEL:AllowInput(newCharacter)
	local text = self:GetText()
	local maxLen = maxLength:GetInt()

	-- we can't check for the proper length using utf-8 since AllowInput is called for single bytes instead of full characters
	if (string.len(text .. newCharacter) > maxLen) then
		surface.PlaySound("common/talk.wav")
		return true
	end
end

function PANEL:Think()
	local text = self:GetText()
	local maxLen = maxLength:GetInt()

	if (text:utf8len() > maxLen) then
		local newText = text:utf8sub(0, maxLen)

		self:SetText(newText)
		self:SetCaretPos(newText:utf8len())
	end
end


function PANEL:Paint(w, h)
	local whisper = hg.chat:GetActive() and input.IsKeyDown(KEY_LALT)
	surface.SetDrawColor(255, 255, 255, 10)
	surface.DrawRect(0, 0, w, h)
	surface.SetDrawColor(255, 255, 255, whisper and 120 or (self:HasFocus() and 200 or 60))
	surface.DrawRect(0, h - 1, w, 1)

	if hg.chat:GetActive() and self:GetText() == "" then
		surface.SetFont("zChatFont")
		surface.SetTextColor(255, 255, 255, 50)
		surface.SetTextPos(3, h / 2 - select(2, surface.GetTextSize("S")) / 2)
		surface.DrawText(whisper and "Whisper..." or "Say something...")
	end

	if whisper then
		draw.SimpleText("WHISPER", "zChatUISmall", w - 4, h / 2, Color(255, 255, 255, 170), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	for k, v in ipairs(self.droppedCharacters) do
		local text = v.text

		v.velocityY = v.velocityY + (5 * FrameTime())
		v.y = v.y + v.velocityY

		v.x = v.x + v.velocityX

		v.alpha = v.alpha - FrameTime() * 750

		DisableClipping(true)
			surface.SetTextColor(150, 150, 150, v.alpha)
			surface.SetTextPos(v.x, v.y)
			surface.SetFont("zChatFont")
			surface.DrawText(text)
		DisableClipping(false)

		if v.alpha <= 0 then
			table.remove(self.droppedCharacters, k)
		end
	end

	if ShowTextBoxInactive:GetBool() and !hg.chat:GetActive() and self.prevText != "" then
		DisableClipping(true)
		surface.SetAlphaMultiplier(1)
			surface.SetTextColor(150, 150, 150, 55)
			surface.SetTextPos(0, 0)
			surface.SetFont("zChatFont")
			surface.DrawText(self.prevText)
		surface.SetAlphaMultiplier(0)
		DisableClipping(false)
	end

	BaseClass.Paint(self, w, h)
end

function PANEL:OnValueChange(text)
	local prevText = self.prevText

	if NoDrop:GetBool() then
		local len1, len2 = string.utf8len(prevText), string.utf8len(text)

		if len1 > len2 then
			local droppedText = string.utf8sub(prevText, self:GetCaretPos() + 1, self:GetCaretPos() + (len1 - len2))

			local droppedChars = string.Explode(utf8.charpattern, droppedText)
			for k, v in ipairs(droppedChars) do
				local data = {}
				data.text = v

				surface.SetFont("zChatFont")
				-- local tw1 = surface.GetTextSize(text)
				local tw2 = surface.GetTextSize(v)

				data.x = tw2 * (self:GetCaretPos())

				-- local panelWide = self:GetWide()

				-- if data.x > panelWide then
				-- 	data.x = data.x - (data.x - panelWide)
				-- end

				data.y = 8

				data.velocityX = math.Rand(-0.1, 0.1)
				data.velocityY = -1

				data.alpha = 255

				table.insert(self.droppedCharacters, data)
			end
		end
	end

	self.prevText = text
end

vgui.Register("zChatboxEntry", PANEL, "DTextEntry")

PANEL = {}

AccessorFunc(PANEL, "bActive", "Active", FORCE_BOOL)
AccessorFunc(PANEL, "realAlpha", "RealAlpha", FORCE_BOOL)

function PANEL:Init()
	hg.chat = self

	self.entries = {}
	self.messageHistory = {}

	self.alpha = 255
	self.realAlpha = 255

	self:ApplySavedRect()

	local headerH = ScreenScaleH(11)
	self.header = self:Add("Panel")
	self.header:Dock(TOP)
	self.header:SetTall(headerH)
	self.header:SetCursor("sizeall")
	self.header.Paint = function(pnl, w, h)
		local hovered = pnl:IsHovered() or self.dragging
		draw.SimpleText("CHAT", "zChatUI", 6, h / 2, Color(255, 255, 255, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(hovered and "DRAG TO MOVE" or "", "zChatUISmall", w / 2, h / 2, Color(255, 255, 255, 90), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(255, 255, 255, 25)
		surface.DrawRect(0, h - 1, w, 1)
	end
	self.header.OnMousePressed = function(pnl, code)
		if code ~= MOUSE_LEFT then return end
		local mx, my = gui.MousePos()
		local x, y = self:GetPos()
		self.dragging = {mx - x, my - y}
	end

	local reset = self.header:Add("DButton")
	reset:Dock(RIGHT)
	reset:SetText("")
	reset:SetWide(ScreenScaleH(26))
	reset.Paint = function(pnl, w, h)
		local hov = pnl:IsHovered()
		if hov then
			surface.SetDrawColor(255, 255, 255, 220)
			surface.DrawRect(0, 2, w, h - 4)
		end
		draw.SimpleText("RESET", "zChatUISmall", w / 2, h / 2, hov and Color(15, 15, 15) or Color(255, 255, 255, 120), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	reset.DoClick = function()
		self:SetBounds(ScrW() * DEFAULT_RECT.x, ScrH() * DEFAULT_RECT.y, ScrW() * DEFAULT_RECT.w, ScrH() * DEFAULT_RECT.h)
		SaveRect(self)
		surface.PlaySound("buttons/lightswitch2.wav")
	end

	local entryPanel = self:Add("Panel")
	entryPanel:SetZPos(1)
	entryPanel:Dock(BOTTOM)
	entryPanel:DockMargin(6, 0, 6, 6)

	self.entry = entryPanel:Add("zChatboxEntry")
	self.entry:Dock(FILL)
	self.entry.OnEnter = CallbackBind(self, self.OnMessageSent)

	self.history = self:Add("DScrollPanel")
	self.history:Dock(FILL)
	self.history:DockMargin(6, 4, 6, 4)

	local bar = self.history:GetVBar()
	bar:SetWide(ScreenScaleH(2))
	bar:SetHideButtons(true)
	bar.Paint = function() end
	bar.btnGrip.Paint = function(pnl, w, h)
		surface.SetDrawColor(255, 255, 255, pnl:IsHovered() and 140 or 60)
		surface.DrawRect(0, 0, w, h)
	end

	self.grip = self:Add("Panel")
	self.grip:SetSize(ScreenScaleH(8), ScreenScaleH(8))
	self.grip:SetZPos(10)
	self.grip:SetCursor("sizenwse")
	self.grip.Paint = function(pnl, w, h)
		local a = (pnl:IsHovered() or self.resizing) and 220 or 90
		surface.SetDrawColor(255, 255, 255, a)
		for i = 1, 3 do
			local o = i * 2 + 1
			surface.DrawRect(w - o, h - 2, 1, 1)
			surface.DrawRect(w - 2, h - o, 1, 1)
			surface.DrawLine(w - o * 1.5, h - 1, w - 1, h - o * 1.5)
		end
	end
	self.grip.OnMousePressed = function(pnl, code)
		if code ~= MOUSE_LEFT then return end
		local mx, my = gui.MousePos()
		local w, h = self:GetSize()
		self.resizing = {mx - w, my - h}
	end

	self:SetActive(false)
end

function PANEL:ApplySavedRect()
	local x, y, w, h = ClampRect(
		ScrW() * rectVars.x:GetFloat(),
		ScrH() * rectVars.y:GetFloat(),
		ScrW() * rectVars.w:GetFloat(),
		ScrH() * rectVars.h:GetFloat()
	)
	self:SetPos(x, y)
	self:SetSize(w, h)
end

function PANEL:SetBounds(x, y, w, h)
	x, y, w, h = ClampRect(x, y, w, h)
	self:SetPos(x, y)
	if w ~= self:GetWide() or h ~= self:GetTall() then
		self:SetSize(w, h)
		self:InvalidateLayout(true)
		if IsValid(self.history) then
			self.history:InvalidateLayout(true)
			for _, entry in ipairs(self.entries) do
				if IsValid(entry) then entry:InvalidateLayout(true) end
			end
		end
	end
end

function PANEL:PerformLayout(w, h)
	if IsValid(self.grip) then
		self.grip:SetPos(w - self.grip:GetWide(), h - self.grip:GetTall())
	end
end

function PANEL:Think()
	if not self.dragging and not self.resizing then return end

	if not input.IsMouseDown(MOUSE_LEFT) or not self.bActive then
		self.dragging = nil
		self.resizing = nil
		SaveRect(self)
		return
	end

	local mx, my = gui.MousePos()
	local x, y = self:GetPos()
	local w, h = self:GetSize()

	if self.dragging then
		self:SetBounds(mx - self.dragging[1], my - self.dragging[2], w, h)
	else
		self:SetBounds(x, y, mx - self.resizing[1], my - self.resizing[2])
	end
end

local gray = Color(255, 255, 255, 110)
local black = Color(0, 0, 0, 200)

function PANEL:Paint(w, h)
	surface.SetDrawColor(10, 10, 12, 215)
	surface.DrawRect(0, 0, w, h)
	surface.SetDrawColor(255, 255, 255, 28)
	surface.DrawOutlinedRect(0, 0, w, h, 1)
	surface.SetDrawColor(255, 255, 255, 200)
	surface.DrawRect(0, 0, ScreenScaleH(14), 2)

	surface.SetAlphaMultiplier(1)
		self.history:PaintManual()
		local bar = self.history:GetVBar()
		bar:SetAlpha(self:GetAlpha())
	surface.SetAlphaMultiplier(self:GetAlpha() / 255)

	DisableClipping(true)
		draw.SimpleText("LEFT ALT + ENTER TO WHISPER", "zChatUISmall", 5, h + ScreenScaleH(2) + 1, black)
		draw.SimpleText("LEFT ALT + ENTER TO WHISPER", "zChatUISmall", 4, h + ScreenScaleH(2), gray)

		if LocalPlayer().organism and LocalPlayer().organism.otrub then
			draw.SimpleText("NOBODY CAN SEE YOUR MESSAGES RIGHT NOW", "zChatUISmall", w + 1, h + ScreenScaleH(2) + 1, black, TEXT_ALIGN_RIGHT)
			draw.SimpleText("NOBODY CAN SEE YOUR MESSAGES RIGHT NOW", "zChatUISmall", w, h + ScreenScaleH(2), gray, TEXT_ALIGN_RIGHT)
		end
	DisableClipping(false)

	if self.bActive then
		self:SetAlpha(self.alpha - (255 - self.realAlpha))
	end
end

function PANEL:SetActive(bActive, bRemovePrev)
	if (bActive) then
		self:SetAlpha(255)
		self:MakePopup()
		self.entry:RequestFocus()

		input.SetCursorPos(self:LocalToScreen(10, self:GetTall() + 10))

		hook.Run("StartChat")
	else
		self:SetAlpha(0)
		self:SetMouseInputEnabled(false)
		self:SetKeyboardInputEnabled(false)

		if bRemovePrev then
			self.entry:SetText("")
			self.entry.prevText = ""
		end

		gui.EnableScreenClicker(false)

		hook.Run("FinishChat")
	end

	self.bActive = bActive

	local bar = self.history:GetVBar()
	bar:SetScroll(bar.CanvasSize)
end

function PANEL:AnimateAlpha(newAlpha)
	self:CreateAnimation(1, {
		index = 1,
		target = {alpha = newAlpha},
	})
end

function PANEL:AnimateRealAlpha(newAlpha)
	self:CreateAnimation(1, {
		index = 2,
		target = {realAlpha = newAlpha},
	})
end

function PANEL:SetRealAlpha(alpha)
	self.realAlpha = alpha
end

function PANEL:OnMessageSent()
	local text = self.entry:GetText()

	if (text:find("%S")) then
		local lastEntry = hg.chat.messageHistory[#hg.chat.messageHistory]

		-- only add line to textentry history if it isn't the same message
		if (lastEntry != text) then
			if (#hg.chat.messageHistory >= 20) then
				table.remove(hg.chat.messageHistory, 1)
			end

			hg.chat.messageHistory[#hg.chat.messageHistory + 1] = text
		end

		net.Start("zChatMessage")
			net.WriteString(text)
		net.SendToServer()
	end

	self:SetActive(false, true)
end

function PANEL:AddLine(elements)
	local buffer = {
		"<font=zChatFont>"
	}

	buffer = hook.Run("ModifyMessageBuffer", buffer, CHAT_SPEAKER) or buffer

	for _, v in ipairs(elements) do
		if (type(v) == "IMaterial") then
			local texture = v:GetName()

			if (texture) then
				buffer[#buffer + 1] = string.format("<img=%s,%dx%d> ", texture, v:Width(), v:Height())
			end
		elseif (istable(v) and v.r and v.g and v.b) then
			buffer[#buffer + 1] = string.format("<color=%d,%d,%d>", v.r, v.g, v.b)
		elseif (type(v) == "Player") then
			local color = team.GetColor(v:Team())

			buffer[#buffer + 1] = string.format("<color=%d,%d,%d>%s", color.r, color.g, color.b,
				v:GetName():gsub("<", "&lt;"):gsub(">", "&gt;"))
		else
			buffer[#buffer + 1] = tostring(v):gsub("<", "&lt;"):gsub(">", "&gt;")
		end
	end

	local panel = self.history:Add("zChatMessage")
	panel:Dock(TOP)
	panel:InvalidateParent(true)
	panel:SetMarkup(table.concat(buffer))

	if (#self.entries >= 100) then
		local oldPanel = table.remove(self.entries, 1)

		if (IsValid(oldPanel)) then
			oldPanel:Remove()
		end
	end

	local bar = self.history:GetVBar()
	local bScroll = !self:GetActive() or bar.Scroll == bar.CanvasSize -- only scroll when we're not at the bottom/inactive

	if bScroll then
		bar:SetScroll(bar.CanvasSize)
	end

	self.entries[#self.entries + 1] = panel
	return panel
end

function PANEL:AddMessage(...)
	self:AddLine({...})

	chat.PlaySound()
end

vgui.Register("zChatbox", PANEL, "EditablePanel")