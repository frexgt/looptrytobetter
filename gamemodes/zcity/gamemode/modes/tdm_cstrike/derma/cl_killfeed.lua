-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike\\derma\\cl_killfeed.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local feed = {}
local LIFETIME = 7
local MAX_ROWS = 6

local FLAG_HEADSHOT = 1
local FLAG_WALLBANG = 2
local FLAG_NOSCOPE = 4
local FLAG_SMOKE = 8
local FLAG_BLIND = 16
local FLAG_INAIR = 32

local icons = {
	headshot = Material("killfeed/headshot.png", "smooth mips"),
	wallbang = Material("killfeed/wallbang.png", "smooth mips"),
	noscope = Material("killfeed/noscope.png", "smooth mips"),
	smoke = Material("killfeed/smoke.png", "smooth mips"),
	blind = Material("killfeed/blind.png", "smooth mips"),
	inair = Material("killfeed/inairkill.png", "smooth mips"),
}

local function Has(flags, flag)
	return bit.band(flags, flag) ~= 0
end

net.Receive("CS_Killfeed", function()
	local killer = net.ReadEntity()
	local victim = net.ReadEntity()
	local weapon = net.ReadString()
	local flags = net.ReadUInt(6)

	if not IsValid(victim) then return end

	local entry = {
		victim = victim:Nick(),
		victimTeam = victim:Team(),
		weapon = weapon,
		flags = flags,
		time = CurTime(),
		involved = victim == LocalPlayer(),
	}

	if IsValid(killer) and killer ~= victim then
		entry.killer = killer:Nick()
		entry.killerTeam = killer:Team()
		entry.involved = entry.involved or killer == LocalPlayer()
	end

	if weapon ~= "" and hg.InvUI and hg.InvUI.GetWeaponIcon then
		entry.icon, entry.isTexture = hg.InvUI.GetWeaponIcon(nil, weapon)
	end

	if not entry.icon then
		local stored = weapon ~= "" and weapons.GetStored(weapon)
		entry.weaponText = stored and string.upper(language.GetPhrase(stored.PrintName or weapon)) or "✕"
	end

	table.insert(feed, 1, entry)
	while #feed > MAX_ROWS do table.remove(feed) end
end)

local function Parts(entry, h)
	local iconS = h * 0.78
	local parts = {}

	local function text(str, team)
		parts[#parts + 1] = {kind = "text", text = str, team = team}
	end
	local function icon(mat)
		if mat and not mat:IsError() then parts[#parts + 1] = {kind = "icon", mat = mat, w = iconS} end
	end

	text(entry.victim, entry.victimTeam)
	if Has(entry.flags, FLAG_HEADSHOT) then icon(icons.headshot) end
	if Has(entry.flags, FLAG_WALLBANG) then icon(icons.wallbang) end
	if Has(entry.flags, FLAG_SMOKE) then icon(icons.smoke) end
	if Has(entry.flags, FLAG_NOSCOPE) then icon(icons.noscope) end

	if entry.icon then
		parts[#parts + 1] = {kind = "weapon", w = iconS * 2}
	else
		parts[#parts + 1] = {kind = "weapontext", text = entry.weaponText}
	end

	if entry.killer then
		if Has(entry.flags, FLAG_INAIR) then icon(icons.inair) end
		text(entry.killer, entry.killerTeam)
		if Has(entry.flags, FLAG_BLIND) then icon(icons.blind) end
	end

	return parts, iconS
end

hook.Add("HUDPaint", "CS_Killfeed", function()
	if not zb.IsCSMode() or #feed == 0 then return end

	local CS = zb.CS
	local now = CurTime()
	local h = ScreenScaleH(13)
	local gap = ScreenScaleH(1.5)
	local pad = ScreenScaleH(5)
	local spacing = ScreenScaleH(3)
	local right = ScrW() - ScreenScaleH(10)
	local y = ScreenScaleH(40)

	for i = #feed, 1, -1 do
		if now - feed[i].time > LIFETIME then table.remove(feed, i) end
	end

	for _, entry in ipairs(feed) do
		local alpha = math.Clamp((LIFETIME - (now - entry.time)) / 0.5, 0, 1)
		local parts, iconS = Parts(entry, h)

		local width = pad * 2
		for i, part in ipairs(parts) do
			if part.kind == "text" then
				surface.SetFont("CS_Text")
				part.w = surface.GetTextSize(part.text)
			elseif part.kind == "weapontext" then
				surface.SetFont("CS_Small")
				part.w = surface.GetTextSize(part.text)
			end
			width = width + part.w + (i > 1 and spacing or 0)
		end

		local x = right - width
		if entry.involved then
			surface.SetDrawColor(45, 8, 8, 200 * alpha)
			surface.DrawRect(x, y, width, h)
			surface.SetDrawColor(215, 40, 40, 255 * alpha)
			surface.DrawOutlinedRect(x, y, width, h, math.max(ScreenScaleH(0.8), 2))
		else
			surface.SetDrawColor(10, 10, 10, 160 * alpha)
			surface.DrawRect(x, y, width, h)
		end

		local cx = right - pad
		local midY = y + h / 2
		for i, part in ipairs(parts) do
			if i > 1 then cx = cx - spacing end

			if part.kind == "text" then
				draw.SimpleText(part.text, "CS_Text", cx, midY, CS.TeamColor(part.team, 255 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			elseif part.kind == "weapontext" then
				draw.SimpleText(part.text, "CS_Small", cx, midY, Color(255, 255, 255, 255 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			elseif part.kind == "weapon" then
				if entry.isTexture then surface.SetTexture(entry.icon) else surface.SetMaterial(entry.icon) end
				surface.SetDrawColor(255, 255, 255, 255 * alpha)
				surface.DrawTexturedRect(cx - part.w, midY - iconS / 2, part.w, iconS)
			elseif part.kind == "icon" then
				surface.SetMaterial(part.mat)
				surface.SetDrawColor(255, 255, 255, 255 * alpha)
				surface.DrawTexturedRect(cx - part.w, midY - iconS / 2, part.w, iconS)
			end

			cx = cx - part.w
		end

		y = y + h + gap
	end
end)

function zb.CS.ClearKillfeed()
	feed = {}
end
