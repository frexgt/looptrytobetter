-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\cl_spectator_hud.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
zb = zb or {}

local death = {}
local avatar

local CAMERA_NAMES = {
	[1] = "FIRST PERSON",
	[2] = "THIRD PERSON",
	[3] = "FREE CAMERA",
}

local function CreateFonts()
	surface.CreateFont("ZB_SpecMode", {font = "Manrope", size = ScreenScaleH(10), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_SpecName", {font = "ITC Garamond Book", size = ScreenScaleH(15), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_SpecLine", {font = "ITC Garamond Book", size = ScreenScaleH(12), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_SpecTag", {font = "Manrope", size = ScreenScaleH(6), weight = 700, extended = true, antialias = true})
	surface.CreateFont("ZB_SpecSmall", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "ZB_SpecFonts", CreateFonts)

net.Receive("zb_killedby", function()
	death.killer = net.ReadString()
	death.suicide = net.ReadBool()
	death.time = CurTime()
end)

local function GetAvatar()
	if not IsValid(avatar) then
		avatar = vgui.Create("AvatarImage")
		avatar:SetPaintedManually(true)
		avatar:SetMouseInputEnabled(false)
	end
	return avatar
end

local function KeyName(bind, fallback)
	return string.upper(input.LookupBinding(bind) or fallback)
end

local function AlivePlayers()
	local list = {}
	for _, ply in player.Iterator() do
		if ply:Alive() and ply:Team() ~= TEAM_SPECTATOR then list[#list + 1] = ply end
	end
	return list
end

local function DrawKey(x, y, key, label)
	surface.SetFont("ZB_SpecTag")
	local kw, kh = surface.GetTextSize(key)
	local pad = ScreenScaleH(3)
	local boxW, boxH = kw + pad * 2, kh + pad

	surface.SetDrawColor(255, 255, 255, 235)
	surface.DrawRect(x, y - boxH / 2, boxW, boxH)
	draw.SimpleText(key, "ZB_SpecTag", x + pad, y, Color(12, 12, 12), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local lw = surface.GetTextSize(label)
	draw.SimpleText(label, "ZB_SpecTag", x + boxW + pad * 2, y, Color(255, 255, 255, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	return x + boxW + pad * 2 + lw + ScreenScaleH(10)
end

local function DrawTarget(target, cx, y)
	local w, h = ScreenScaleH(190), ScreenScaleH(34)
	local x = cx - w / 2
	local p = ScreenScaleH(4)

	surface.SetDrawColor(10, 10, 10, 200)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(255, 255, 255, 235)
	surface.DrawRect(x, y, ScreenScaleH(2), h)

	local size = h - p * 2
	local av = GetAvatar()
	if av.Target ~= target then
		av:SetPlayer(target, 64)
		av.Target = target
	end
	av:SetPos(x + p + ScreenScaleH(2), y + p)
	av:SetSize(size, size)
	av:PaintManual()

	local textX = x + size + p * 3
	local maxW = x + w - textX - p
	local name = target:GetPlayerName()
	if name == "" then name = target:Nick() end

	draw.SimpleText(hg.InvUI.FitText(name, "ZB_SpecName", maxW), "ZB_SpecName", textX, y + p - ScreenScaleH(1), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(hg.InvUI.FitText(target:Nick(), "ZB_SpecSmall", maxW), "ZB_SpecSmall", textX, y + h * 0.56, Color(255, 255, 255, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local wep = target:GetActiveWeapon()
	local wepName = IsValid(wep) and wep:GetClass() ~= "weapon_hands_sh" and language.GetPhrase(wep:GetPrintName()) or "NO WEAPON"
	draw.SimpleText("WEAPON  " .. string.upper(wepName), "ZB_SpecTag", textX, y + h - p, Color(255, 255, 255, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
end

hook.Add("HUDPaint", "ZB_SpectatorHUD", function()
	if not IsValid(lply) then return end
	if lply:Alive() then
		death.killer = nil
		return
	end
	if lply:GetNWBool("zmMaster", false) then return end

	local w, h = ScrW(), ScrH()
	local m = ScreenScaleH(10)
	local topH, bottomH = ScreenScaleH(26), ScreenScaleH(24)
	local mode = lply:GetNWInt("viewmode", viewmode or 1)
	local target = lply:GetNWEntity("spect")
	local alive = AlivePlayers()

	surface.SetDrawColor(0, 0, 0, 165)
	surface.DrawRect(0, 0, w, topH)
	surface.DrawRect(0, h - bottomH, w, bottomH)
	surface.SetDrawColor(255, 255, 255, 30)
	surface.DrawRect(0, topH, w, 1)
	surface.DrawRect(0, h - bottomH - 1, w, 1)

	local round = CurrentRound()
	local modeName = round and (round.PrintName or round.name) or "LOBBY"
	draw.SimpleText("SPECTATING", "ZB_SpecTag", m, topH * 0.3, Color(255, 255, 255, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(string.upper(tostring(modeName)), "ZB_SpecMode", m, topH * 0.66, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	draw.SimpleText(#alive .. " ALIVE", "ZB_SpecMode", w - m, topH / 2, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local legendY = h - bottomH / 2
	local x = DrawKey(m, legendY, KeyName("+attack", "MOUSE1"), "NEXT")
	x = DrawKey(x, legendY, KeyName("+attack2", "MOUSE2"), "PREVIOUS")
	DrawKey(x, legendY, KeyName("+reload", "R"), "CAMERA: " .. (CAMERA_NAMES[mode] or "FIRST PERSON"))

	if IsValid(target) and mode ~= 3 then
		local index = 0
		for i, ply in ipairs(alive) do
			if ply == target then index = i end
		end
		if index > 0 then
			draw.SimpleText(index .. " / " .. #alive, "ZB_SpecTag", w - m, legendY, Color(255, 255, 255, 200), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		if target:IsPlayer() then
			DrawTarget(target, w / 2, h - bottomH - ScreenScaleH(42))
		end
	end

	if death.killer and death.time then
		local alpha = 255 * math.Clamp((CurTime() - death.time) / 0.6, 0, 1)
		local text
		if death.suicide then
			text = "You took your own life."
		elseif death.killer ~= "" then
			text = "You were killed by " .. death.killer .. "."
		else
			text = "You died."
		end
		draw.SimpleText(text, "ZB_SpecLine", m, h - bottomH - ScreenScaleH(10), Color(255, 255, 255, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	end
end)
