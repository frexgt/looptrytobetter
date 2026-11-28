-- "addons\\loop\\lua\\homigrad\\levels\\cl_leaderboard.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Levels = hg.Levels or {}
local LV = hg.Levels

LV.Board = LV.Board or {received = false, active = false, rank = 0, rows = {}}

local function RequestBoard()
	net.Start("hg_leaderboard")
	net.SendToServer()
end

net.Receive("hg_leaderboard", function()
	local board = {received = true}
	board.active = net.ReadBool()
	board.rank = net.ReadUInt(16)
	board.rows = {}
	for i = 1, net.ReadUInt(8) do
		board.rows[i] = {
			rank = i,
			steamid = net.ReadString(),
			name = net.ReadString(),
			xp = net.ReadUInt(32),
		}
	end
	LV.Board = board

	if LV.BoardPanel and LV.BoardPanel.Rebuild then
		LV.BoardPanel:Rebuild()
	end
end)

local function DrawLevelBar(x, y, w, h, xp, back, fill)
	local _, cur, need = LV.FromXP(xp)
	surface.SetDrawColor(back)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(fill)
	surface.DrawRect(x, y, w * math.Clamp(cur / math.max(need, 1), 0, 1), h)
end

function hg.DrawLeaderboard(ParentPanel)
	local S = hg.MenuStyle
	local pad = ScreenScale(10)

	ParentPanel:SetAlpha(0)
	ParentPanel:AlphaTo(255, 0.15, 0)

	local head = vgui.Create("DPanel", ParentPanel)
	head:Dock(TOP)
	head:SetTall(ScreenScale(26))
	head:DockMargin(pad, ScreenScale(10), pad, 0)

	function head:Paint(w, h)
		draw.SimpleText("LEADERBOARD", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		surface.SetDrawColor(S.col.accent)
		surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))

		local board = LV.Board
		if board.received and board.rank > 0 then
			draw.SimpleText("YOUR RANK  #" .. board.rank, "ZME_Small", w, h - ScreenScale(6), S.col.mute, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
		end
	end

	local me = vgui.Create("DButton", ParentPanel)
	me:SetText("")
	me:Dock(TOP)
	me:SetTall(ScreenScale(30))
	me:DockMargin(pad, ScreenScale(8), pad, 0)

	function me:DoClick()
		S.Tap("shitty/tap_depress.wav")
		hg.DrawProfile(ParentPanel, LocalPlayer():SteamID64())
	end

	function me:Paint(w, h)
		local lp = LocalPlayer()
		local xp = lp.HG_GetXP and lp:HG_GetXP() or 0
		local level, cur, need = LV.FromXP(xp)
		local p = ScreenScale(8)

		surface.SetDrawColor(S.col.ink)
		surface.DrawRect(0, 0, w, h)

		local rank = LV.Board.received and LV.Board.rank > 0 and ("#" .. LV.Board.rank) or "—"
		draw.SimpleText(rank, "ZME_Name", p, h / 2, S.col.plate, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local tx = p + ScreenScale(38)
		draw.SimpleText(string.upper(lp:Nick()), "ZME_OptTitle", tx, h * 0.38, S.col.plate, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("LEVEL " .. level .. "   ·   " .. cur .. " / " .. need .. " XP", "ZME_Small", tx, h * 0.68, S.col.off, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		draw.SimpleText(string.Comma(xp) .. " XP", "ZME_Button", w - p, h / 2, S.col.plate, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		DrawLevelBar(0, h - ScreenScale(1.5), w, ScreenScale(1.5), xp, S.col.mute, S.col.plate)
	end

	local scroll = S.Scroll(ParentPanel)
	scroll:Dock(FILL)
	scroll:DockMargin(pad, ScreenScale(8), pad, pad)

	function scroll:Paint(w, h)
		if #self:GetCanvas():GetChildren() > 0 then return end
		local board = LV.Board
		local text = "LOADING..."
		if board.received then
			text = board.active and "NO PLAYERS YET" or "DATABASE IS NOT CONNECTED"
		end
		draw.SimpleText(text, "ZME_Small", w / 2, ScreenScale(30), S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local holder = {}
	LV.BoardPanel = holder

	function holder:Rebuild()
		if not IsValid(scroll) then return end
		scroll:Clear()
		local mySteamID = LocalPlayer():SteamID64()

		for _, r in ipairs(LV.Board.rows) do
			local row = scroll:Add("DButton")
			row:SetText("")
			row:Dock(TOP)
			row:SetTall(ScreenScale(20))
			row:DockMargin(0, 0, ScreenScale(4), ScreenScale(1.5))
			row.Hv = 0

			function row:DoClick()
				S.Tap("shitty/tap_depress.wav")
				hg.DrawProfile(ParentPanel, r.steamid)
			end

			local level = LV.FromXP(r.xp)
			local isMe = r.steamid == mySteamID
			local podium = r.rank <= 3
			local name = string.upper(r.name ~= "" and r.name or r.steamid)

			function row:Paint(w, h)
				self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 14)
				local p = ScreenScale(8)
				local fg = isMe and S.col.plate or S.col.ink
				local sub = isMe and S.col.off or S.col.mute

				surface.SetDrawColor(isMe and S.col.ink or S.Mix(S.col.plate, S.col.sheet, self.Hv))
				surface.DrawRect(0, 0, w, h)
				if podium and not isMe then
					surface.SetDrawColor(S.col.accent)
					surface.DrawRect(0, 0, ScreenScale(2), h)
				end

				draw.SimpleText(string.format("%02d", r.rank), podium and "ZME_Button" or "ZME_OptTitle", p, h / 2, podium and fg or sub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

				local tx = p + ScreenScale(24)
				local xpText = string.Comma(r.xp) .. " XP"
				local levelText = "LVL " .. level
				surface.SetFont("ZME_Small")
				local xpW = surface.GetTextSize(xpText)
				local lvlW = surface.GetTextSize(levelText)
				local right = w - p
				local lvlX = right - xpW - ScreenScale(12) - lvlW

				if self.FitW ~= w then
					self.FitW = w
					self.Shown = S.Fit(name, "ZME_OptTitle", lvlX - tx - ScreenScale(8))
				end
				draw.SimpleText(self.Shown, "ZME_OptTitle", tx, h * 0.42, fg, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				DrawLevelBar(tx, h * 0.72, math.max(lvlX - tx - ScreenScale(8), 0), ScreenScale(1), r.xp, isMe and S.col.mute or S.col.off, fg)

				draw.SimpleText(levelText, "ZME_Small", lvlX, h / 2, fg, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				draw.SimpleText(xpText, "ZME_Small", right, h / 2, sub, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end
	end

	holder:Rebuild()
	RequestBoard()
end
