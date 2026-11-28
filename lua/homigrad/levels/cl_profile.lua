-- "addons\\loop\\lua\\homigrad\\levels\\cl_profile.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Levels = hg.Levels or {}
local LV = hg.Levels

LV.Profiles = LV.Profiles or {}

local STAT_FIELDS = {"kills", "deaths", "suicides", "survived", "best_streak", "playtime", "first_seen", "last_seen"}

net.Receive("hg_profile", function()
	local profile = {received = true}
	profile.steamid = net.ReadString()
	profile.found = net.ReadBool()
	profile.name = net.ReadString()
	profile.online = net.ReadBool()
	profile.xp = net.ReadUInt(32)
	for _, field in ipairs(STAT_FIELDS) do
		profile[field] = net.ReadUInt(32)
	end
	LV.Profiles[profile.steamid] = profile
end)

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
	{"KILLS", function(p) return string.Comma(p.kills) end},
	{"DEATHS", function(p) return string.Comma(p.deaths) end},
	{"K / D", function(p) return KD(p.kills, p.deaths) end},
	{"SUICIDES", function(p) return string.Comma(p.suicides) end},
	{"BEST KILL STREAK", function(p) return tostring(p.best_streak) end},
	{"ROUNDS SURVIVED", function(p) return string.Comma(p.survived) end},
	{"TIME PLAYED", function(p) return FormatPlaytime(p.playtime) end},
	{"FIRST SEEN", function(p) return FormatDate(p.first_seen) end},
	{"LAST SEEN", function(p) return p.online and "ONLINE NOW" or FormatDate(p.last_seen) end},
}

function hg.DrawProfile(ParentPanel, steamID64, onBack)
	local S = hg.MenuStyle
	local pad = ScreenScale(10)

	ParentPanel:Clear()
	ParentPanel:SetAlpha(0)
	ParentPanel:AlphaTo(255, 0.15, 0)

	LV.Profiles[steamID64] = nil
	net.Start("hg_profile")
		net.WriteString(steamID64)
	net.SendToServer()

	local head = vgui.Create("DPanel", ParentPanel)
	head:Dock(TOP)
	head:SetTall(ScreenScale(26))
	head:DockMargin(pad, ScreenScale(10), pad, 0)

	function head:Paint(w, h)
		draw.SimpleText("PLAYER", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		surface.SetDrawColor(S.col.accent)
		surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))
	end

	local back = S.Button(head, onBack and "Close" or "Back")
	back.Font = "ZME_Small"
	back:SetSize(ScreenScale(46), ScreenScale(12))

	function head:PerformLayout(w, h)
		back:SetPos(w - back:GetWide(), h - back:GetTall() - ScreenScale(4))
	end

	function back:DoClick()
		S.Tap("shitty/tap_release.wav")

		if onBack then
			onBack()
			return
		end

		ParentPanel:Clear()
		hg.DrawLeaderboard(ParentPanel)
	end

	local card = vgui.Create("DPanel", ParentPanel)
	card:Dock(TOP)
	card:SetTall(ScreenScale(46))
	card:DockMargin(pad, ScreenScale(8), pad, 0)

	local avatar = vgui.Create("AvatarImage", card)
	avatar:SetSteamID(steamID64, 184)

	function card:PerformLayout(w, h)
		local p = ScreenScale(6)
		avatar:SetPos(p, p)
		avatar:SetSize(h - p * 2, h - p * 2)
	end

	function card:Paint(w, h)
		local profile = LV.Profiles[steamID64]
		local p = ScreenScale(6)
		surface.SetDrawColor(S.col.ink)
		surface.DrawRect(0, 0, w, h)

		local tx = h + ScreenScale(2)
		if not profile then
			draw.SimpleText("LOADING...", "ZME_Small", tx, h / 2, S.col.off, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			return
		end

		local level, cur, need = LV.FromXP(profile.xp)
		local name = profile.name ~= "" and profile.name or steamID64

		draw.SimpleText(S.Fit(string.upper(name), "ZME_Name", w * 0.55 - tx), "ZME_Name", tx, h * 0.34, S.col.plate, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local tag = profile.online and "ONLINE" or "OFFLINE"
		surface.SetFont("ZME_Tiny")
		local tw, th = surface.GetTextSize(tag)
		local tagPad = ScreenScale(2)
		local tagY = h * 0.66 - (th + tagPad) / 2
		surface.SetDrawColor(profile.online and S.col.plate or S.col.mute)
		surface.DrawRect(tx, tagY, tw + tagPad * 2, th + tagPad)
		draw.SimpleText(tag, "ZME_Tiny", tx + tagPad, h * 0.66, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(steamID64, "ZME_Tiny", tx + tw + tagPad * 2 + ScreenScale(5), h * 0.66, S.col.off, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		draw.SimpleText("LVL " .. level, "ZME_Title", w - p, h * 0.36, S.col.plate, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(cur .. " / " .. need .. " XP", "ZME_Small", w - p, h * 0.7, S.col.off, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		local barH = ScreenScale(1.5)
		surface.SetDrawColor(S.col.mute)
		surface.DrawRect(0, h - barH, w, barH)
		surface.SetDrawColor(S.col.plate)
		surface.DrawRect(0, h - barH, w * math.Clamp(cur / math.max(need, 1), 0, 1), barH)
	end

	local grid = vgui.Create("DPanel", ParentPanel)
	grid:Dock(FILL)
	grid:DockMargin(pad, ScreenScale(8), pad, pad)

	function grid:Paint(w, h)
		local profile = LV.Profiles[steamID64]
		if not profile then return end

		if not profile.found then
			draw.SimpleText("NO DATA FOR THIS PLAYER", "ZME_Small", w / 2, ScreenScale(30), S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end

		local cols = 3
		local gap = ScreenScale(3)
		local tileW = (w - gap * (cols - 1)) / cols
		local tileH = ScreenScale(30)
		local p = ScreenScale(6)

		for i, tile in ipairs(statTiles) do
			local col = (i - 1) % cols
			local row = math.floor((i - 1) / cols)
			local x = col * (tileW + gap)
			local y = row * (tileH + gap)

			surface.SetDrawColor(S.col.plate)
			surface.DrawRect(x, y, tileW, tileH)
			surface.SetDrawColor(S.col.hair)
			surface.DrawOutlinedRect(x, y, tileW, tileH, 1)

			draw.SimpleText(tile[1], "ZME_Tiny", x + p, y + p, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(tile[2](profile), "ZME_Title", x + p, y + tileH - p, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		end
	end
end
