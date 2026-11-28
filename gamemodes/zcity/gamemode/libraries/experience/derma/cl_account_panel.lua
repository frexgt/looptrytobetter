-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\experience\\derma\\cl_account_panel.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local PANEL = {}

local function FormatPlaytime(minutes)
	minutes = minutes or 0
	local hours = math.floor(minutes / 60)
	if hours > 0 then return hours .. "H " .. (minutes % 60) .. "M" end
	return minutes .. "M"
end

local function FormatDate(ts)
	if not ts or ts <= 0 then return "—" end
	return os.date("%d.%m.%Y", ts)
end

local function KD(kills, deaths)
	if (deaths or 0) <= 0 then return tostring(kills or 0) end
	return string.format("%.2f", kills / deaths)
end

local statTiles = {
	{"KILLS", function(p) return string.Comma(p.kills or 0) end},
	{"DEATHS", function(p) return string.Comma(p.deaths or 0) end},
	{"K / D", function(p) return KD(p.kills, p.deaths) end},
	{"SUICIDES", function(p) return string.Comma(p.suicides or 0) end},
	{"BEST KILL STREAK", function(p) return tostring(p.best_streak or 0) end},
	{"ROUNDS SURVIVED", function(p) return string.Comma(p.survived or 0) end},
	{"TIME PLAYED", function(p) return FormatPlaytime(p.playtime) end},
	{"FIRST SEEN", function(p) return FormatDate(p.first_seen) end},
	{"LAST SEEN", function(p) return p.online and "ONLINE NOW" or FormatDate(p.last_seen) end},
}

function PANEL:GetProfile()
	if not hg or not hg.Levels or not hg.Levels.Profiles or not self.SteamID then return end
	return hg.Levels.Profiles[self.SteamID]
end

function PANEL:Init()
	self:SetTitle("")
	self:ShowCloseButton(false)
	self:SetDraggable(false)
	self:DockPadding(0, 0, 0, 0)

	self.avatarSize = ScreenScale(30)
	self.margin = ScreenScale(8)
	self.headerH = ScreenScale(38)

	self.Avatar = vgui.Create("AvatarImage", self)

	self.CloseBtn = hg.MenuStyle.Button(self, "Close")
	self.CloseBtn.Font = "ZME_Small"

	function self.CloseBtn:DoClick()
		hg.MenuStyle.Tap("shitty/tap_release.wav")
		local frame = self:GetParent()
		if IsValid(frame) then frame:Close() end
	end

	function self.CloseBtn:OnCursorEntered()
		surface.PlaySound("shitty/tap-resonant.wav")
	end
end

function PANEL:SetPlayer(ply)
	self.Player = ply
	self.SteamID = ply:SteamID64()

	self.Avatar:SetPlayer(ply, 184)

	if hg and hg.Levels then
		hg.Levels.Profiles = hg.Levels.Profiles or {}
		hg.Levels.Profiles[self.SteamID] = nil

		net.Start("hg_profile")
			net.WriteString(self.SteamID)
		net.SendToServer()
	end
end

function PANEL:PerformLayout(w, h)
	local m, avatar = self.margin, self.avatarSize
	local headerY = m + ScreenScale(15)

	self.Avatar:SetPos(m + ScreenScale(5), headerY + ScreenScale(5))
	self.Avatar:SetSize(avatar, avatar)

	local btnW, btnH = ScreenScale(46), ScreenScale(12)
	self.CloseBtn:SetPos(w - m - btnW, m)
	self.CloseBtn:SetSize(btnW, btnH)
end

function PANEL:PaintHeader(x, y, w, h, profile)
	local S = hg.MenuStyle
	local pad = ScreenScale(6)

	S.Plate(x, y, w, h, S.col.plate)

	surface.SetDrawColor(S.col.accent)
	surface.DrawRect(x, y, ScreenScale(2), h)

	local tx = x + pad * 2 + self.avatarSize + pad
	local name = IsValid(self.Player) and self.Player:Nick() or (profile and profile.name ~= "" and profile.name) or self.SteamID or "Unknown"
	draw.SimpleText(S.Fit(string.upper(name), "ZME_Name", w * 0.55), "ZME_Name", tx, y + pad + ScreenScale(7), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local online = IsValid(self.Player) or (profile and profile.online)
	local tag = online and "ONLINE" or "OFFLINE"

	surface.SetFont("ZME_Tiny")
	local tagW = surface.GetTextSize(tag)
	local tagPad = ScreenScale(2)
	local tagY = y + h - pad - (ScreenScale(6) + tagPad)
	surface.SetDrawColor(S.col.ink)
	surface.DrawRect(tx, tagY, tagW + tagPad * 2, ScreenScale(6) + tagPad)
	draw.SimpleText(tag, "ZME_Tiny", tx + tagPad, tagY + (ScreenScale(6) + tagPad) / 2, S.col.plate, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(self.SteamID or "", "ZME_Tiny", tx + tagW + tagPad * 2 + ScreenScale(5), tagY + (ScreenScale(6) + tagPad) / 2, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local xp = IsValid(self.Player) and self.Player.HG_GetXP and self.Player:HG_GetXP() or (profile and profile.xp) or 0
	local level, cur, need = 1, 0, 100
	if hg and hg.Levels and hg.Levels.FromXP then
		level, cur, need = hg.Levels.FromXP(xp)
	end

	local rx = x + w - pad - S.Slope() * h
	draw.SimpleText("LVL " .. level, "ZME_Title", rx, y + pad + ScreenScale(8), S.col.ink, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	draw.SimpleText(cur .. " / " .. need .. " XP", "ZME_Small", rx, y + h - pad - ScreenScale(4), S.col.mute, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local barH = ScreenScale(1.5)
	surface.SetDrawColor(S.col.off)
	surface.DrawRect(x, y + h - barH, w, barH)
	surface.SetDrawColor(S.col.accent)
	surface.DrawRect(x, y + h - barH, w * math.Clamp(cur / math.max(need, 1), 0, 1), barH)
end

function PANEL:PaintGrid(x, y, w, h, profile)
	local S = hg.MenuStyle

	if not profile then
		draw.SimpleText("LOADING...", "ZME_Small", x + w / 2, y + h / 2, S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	if not profile.found then
		draw.SimpleText("NO DATA FOR THIS PLAYER", "ZME_Small", x + w / 2, y + h / 2, S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	local cols, rows = 3, 3
	local gap = ScreenScale(3)
	local tileW = (w - gap * (cols - 1)) / cols
	local tileH = (h - gap * (rows - 1)) / rows
	local pad = ScreenScale(5)

	for i, tile in ipairs(statTiles) do
		local c = (i - 1) % cols
		local r = math.floor((i - 1) / cols)
		local tx = x + c * (tileW + gap)
		local ty = y + r * (tileH + gap)

		S.Plate(tx, ty, tileW, tileH, S.col.plate)
		surface.SetDrawColor(S.col.hair)
		surface.DrawOutlinedRect(tx, ty, tileW, tileH, 1)

		draw.SimpleText(tile[1], "ZME_Tiny", tx + pad, ty + pad, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(S.Fit(tile[2](profile), "ZME_Title", tileW - pad * 2), "ZME_Title", tx + pad, ty + tileH - pad, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	end
end

function PANEL:Paint(w, h)
	local S = hg.MenuStyle

	surface.SetDrawColor(S.col.sheet)
	surface.DrawRect(0, 0, w, h)

	if hg.DrawBlur then hg.DrawBlur(self, 4) end

	surface.SetDrawColor(S.col.hair)
	surface.DrawOutlinedRect(0, 0, w, h, 1)

	local m = self.margin
	local headerY = m + ScreenScale(15)

	draw.SimpleText("PLAYER PROFILE", "ZME_Title", m, m + ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	surface.SetDrawColor(S.col.accent)
	surface.DrawRect(m, m + ScreenScale(11), ScreenScale(22), ScreenScale(1.2))

	local profile = self:GetProfile()
	self:PaintHeader(m, headerY, w - m * 2, self.headerH, profile)

	local gridY = headerY + self.headerH + ScreenScale(5)
	self:PaintGrid(m, gridY, w - m * 2, h - gridY - m, profile)
end

vgui.Register("ZB_AccountFrame", PANEL, "ZFrame")
