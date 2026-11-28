-- "addons\\loop\\lua\\homigrad\\cl_credits.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Credits = {
	{
		Title = "LOOP",
		Entries = {
			{Name = "Wiley", Role = "Loop build · modes, systems and interface", Image = "vgui/wiley.jpg", Link = "https://steamcommunity.com/id/wehadgoodtimes/"},
			{Name = "Lazzy", Role = "Co-author · whole gunplay", Image = "vgui/lazzy.jpg", Link = "https://steamcommunity.com/id/TimeToFuckinDie"},
			{Name = "homach", Role = "Co-coder", Image = "greh.png", Link = "https://steamcommunity.com/profiles/76561198421243822"},
		},
	},
}

hg.CreditsBase = {
	Text = "Based on Z-City by uzelezz, Sadsalat, Mr.Point, Zac90, Deka, Mannytko",
	Link = "https://github.com/uzelezz123/Z-City",
}

local function CreateFonts()
	surface.CreateFont("ZCredits_Name", {font = "Manrope", size = ScreenScale(15), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZCredits_Index", {font = "Manrope", size = ScreenScale(24), weight = 300, extended = true, antialias = true})
	surface.CreateFont("ZCredits_Initial", {font = "Manrope", size = ScreenScale(80), weight = 800, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "ZCredits_Fonts", CreateFonts)

local images = {}

local function Image(path)
	if not path then return end
	images[path] = images[path] or Material(path, "smooth mips")
	local mat = images[path]
	if mat:IsError() then return end
	return mat
end

local function DrawCover(mat, x, y, w, h, zoom)
	local mw, mh = mat:Width(), mat:Height()
	if mw <= 0 or mh <= 0 then mw, mh = 1, 1 end

	local uw, vh = 1, 1
	local imgAspect, boxAspect = mw / mh, w / h
	if imgAspect > boxAspect then uw = boxAspect / imgAspect else vh = imgAspect / boxAspect end
	uw, vh = uw / zoom, vh / zoom

	local u0 = 0.5 - uw / 2
	local v0 = math.Clamp(0.4 - vh / 2, 0, 1 - vh)
	surface.SetDrawColor(255, 255, 255)
	surface.SetMaterial(mat)
	surface.DrawTexturedRectUV(x, y, w, h, u0, v0, u0 + uw, v0 + vh)
end

local function CreateCard(parent, entry, index)
	local S = hg.MenuStyle
	local card = vgui.Create("DButton", parent)
	card:SetText("")
	card:SetCursor(entry.Link and "hand" or "arrow")
	card.Hv = 0
	card.Born = RealTime() + (index - 1) * 0.08
	card.Show = 0
	card:SetAlpha(0)

	function card:DoClick()
		if not entry.Link then return end
		S.Tap("shitty/tap_depress.wav")
		gui.OpenURL(entry.Link)
	end

	function card:OnCursorEntered()
		surface.PlaySound("shitty/tap-resonant.wav")
	end

	function card:Think()
		local t = math.Clamp((RealTime() - self.Born) / 0.45, 0, 1)
		self.Show = math.ease.OutCubic(t)
		self:SetAlpha(255 * self.Show)
		if self.BaseY then
			self:SetPos(self.BaseX, self.BaseY + (1 - self.Show) * ScreenScale(18))
		end
	end

	function card:Paint(w, h)
		self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 10)
		local hv = self.Hv
		local infoH = ScreenScale(46)
		local imgH = h - infoH
		local pad = ScreenScale(9)

		surface.SetDrawColor(S.col.ink)
		surface.DrawRect(0, 0, w, imgH)

		local mat = Image(entry.Image)
		if mat then
			DrawCover(mat, 0, 0, w, imgH, 1 + hv * 0.06)
		else
			local c = S.col.plate
			draw.SimpleText(string.upper(string.sub(entry.Name, 1, 1)), "ZCredits_Initial", w / 2, imgH / 2 - hv * ScreenScale(3), Color(c.r, c.g, c.b, 30 + hv * 20), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		draw.SimpleText(string.format("%02d", index), "ZCredits_Index", pad + 2, pad + 2, Color(0, 0, 0, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(string.format("%02d", index), "ZCredits_Index", pad, pad, Color(255, 255, 255, 235), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		S.Plate(0, imgH, w, infoH, S.col.plate)

		surface.SetDrawColor(S.col.accent)
		surface.DrawRect(0, imgH, ScreenScale(2), infoH)
		surface.DrawRect(0, imgH - ScreenScale(1.2), w * (0.18 + 0.82 * hv), ScreenScale(1.2))

		local textW = w - S.Slope() * infoH - pad * 2
		if self.FitW ~= w then
			self.FitW = w
			self.ShownName = S.Fit(string.upper(entry.Name), "ZCredits_Name", textW)
			self.ShownRole = S.Fit(string.upper(entry.Role), "ZME_Small", textW)
		end

		local tx = pad + ScreenScale(2) + hv * ScreenScale(3)
		draw.SimpleText(self.ShownName, "ZCredits_Name", tx, imgH + infoH * 0.4, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(self.ShownRole, "ZME_Small", tx, imgH + infoH * 0.72, S.Mix(S.col.mute, S.col.label, hv), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	return card
end

function hg.DrawCredits(ParentPanel)
	local S = hg.MenuStyle
	local pad = ScreenScale(10)

	ParentPanel:SetAlpha(0)
	ParentPanel:AlphaTo(255, 0.15, 0)

	local head = vgui.Create("DPanel", ParentPanel)
	head:Dock(TOP)
	head:SetTall(ScreenScale(26))
	head:DockMargin(pad, ScreenScale(10), pad, 0)

	function head:Paint(w, h)
		draw.SimpleText("CREDITS", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		surface.SetDrawColor(S.col.accent)
		surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))
		draw.SimpleText(tostring(hg.Version or ""), "ZME_Small", w, h - ScreenScale(6), S.col.mute, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
	end

	local base = hg.CreditsBase
	if base then
		local foot = vgui.Create("DButton", ParentPanel)
		foot:SetText("")
		foot:Dock(BOTTOM)
		foot:SetTall(ScreenScale(14))
		foot:DockMargin(pad, 0, pad, pad)
		foot:SetCursor("hand")
		foot.Hv = 0

		function foot:DoClick()
			S.Tap("shitty/tap_depress.wav")
			gui.OpenURL(base.Link)
		end

		function foot:Paint(w, h)
			self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 14)
			local col = S.Mix(S.col.mute, S.col.ink, self.Hv)
			local text = S.Fit(base.Text, "ZME_Small", w)
			draw.SimpleText(text, "ZME_Small", 0, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			surface.SetFont("ZME_Small")
			local tw = surface.GetTextSize(text)
			surface.SetDrawColor(col.r, col.g, col.b, 255 * self.Hv)
			surface.DrawRect(0, h / 2 + ScreenScale(4), tw, 1)
		end
	end

	local scroll = S.Scroll(ParentPanel)
	scroll:Dock(FILL)
	scroll:DockMargin(pad, ScreenScale(8), pad, pad)

	local index = 0
	for _, section in ipairs(hg.Credits) do
		local label = scroll:Add("DPanel")
		label:Dock(TOP)
		label:SetTall(ScreenScale(16))
		label:DockMargin(0, 0, ScreenScale(4), ScreenScale(4))

		function label:Paint(w, h)
			draw.SimpleText(section.Title, "ZME_Small", 0, h / 2, S.col.label, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			surface.SetFont("ZME_Small")
			local tw = surface.GetTextSize(section.Title)
			surface.SetDrawColor(S.col.hair)
			surface.DrawRect(tw + ScreenScale(6), h / 2, w - tw - ScreenScale(6), 1)
		end

		local grid = scroll:Add("DPanel")
		grid:Dock(TOP)
		grid:DockMargin(0, 0, ScreenScale(4), ScreenScale(10))
		function grid:Paint() end

		local cards = {}
		for _, entry in ipairs(section.Entries) do
			index = index + 1
			cards[#cards + 1] = CreateCard(grid, entry, index)
		end

		function grid:PerformLayout(w)
			local gap = ScreenScale(6)
			local cols = math.min(#cards, 3)
			if cols < 1 then self:SetTall(0) return end
			local cw = math.floor((w - gap * (cols - 1)) / cols)
			local ch = math.floor(math.min(cw * 1.3, ScrH() * 0.62))
			local rows = math.ceil(#cards / cols)
			self:SetTall(rows * ch + (rows - 1) * gap)

			for i, card in ipairs(cards) do
				local col = (i - 1) % cols
				local row = math.floor((i - 1) / cols)
				card:SetSize(cw, ch)
				card.BaseX = col * (cw + gap)
				card.BaseY = row * (ch + gap)
				card:SetPos(card.BaseX, card.BaseY + (1 - card.Show) * ScreenScale(18))
			end
		end
	end
end
