-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike\\cl_cstrike.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local notified = false
local moneyGreen = Color(130, 205, 120)

function MODE:RenderScreenspaceEffects()
end

local avatars = {}

local function GetAvatar(ply)
	local avatar = avatars[ply]
	if not IsValid(avatar) then
		avatar = vgui.Create("AvatarImage")
		avatar:SetPaintedManually(true)
		avatar:SetMouseInputEnabled(false)
		avatar:SetPlayer(ply, 32)
		avatars[ply] = avatar
	end
	return avatar
end

local function CleanAvatars()
	for ply, avatar in pairs(avatars) do
		if not IsValid(ply) then
			if IsValid(avatar) then avatar:Remove() end
			avatars[ply] = nil
		end
	end
end

local skullMat = Material("vgui/skull.png", "smooth mips")

local function DrawSkull(x, y, s, col)
	local pad = s * 0.12
	surface.SetMaterial(skullMat)
	surface.SetDrawColor(col)
	surface.DrawTexturedRect(x + pad, y + pad, s - pad * 2, s - pad * 2)
end

local function DrawTeamSlots(players, edgeX, y, toRight, col)
	local s = ScreenScaleH(16)
	local gap = ScreenScaleH(2)
	local shown = math.min(#players, 10)

	table.sort(players, function(a, b) return a:EntIndex() < b:EntIndex() end)

	for i = 1, shown do
		local ply = players[i]
		local x = toRight and (edgeX + (i - 1) * (s + gap)) or (edgeX - i * (s + gap) + gap)

		local avatar = GetAvatar(ply)
		avatar:SetPos(x, y)
		avatar:SetSize(s, s)
		avatar:PaintManual()

		if ply:Alive() then
			surface.SetDrawColor(col)
			surface.DrawOutlinedRect(x, y, s, s, 1)
			surface.DrawRect(x, y + s - 2, s, 2)
		else
			surface.SetDrawColor(10, 10, 10, 175)
			surface.DrawRect(x, y, s, s)
			DrawSkull(x, y, s, Color(235, 235, 235, 230))
			surface.SetDrawColor(255, 255, 255, 30)
			surface.DrawOutlinedRect(x, y, s, s, 1)
		end
	end
end

local beepBomb, nextBeep, lastBeep = nil, 0, 0

local function TimerText()
	local now = CurTime()
	local start = zb.ROUND_START or now

	if now < start then
		return string.FormattedTime(start - now, "%i:%02i"), Color(255, 255, 255, 170)
	end

	local bomb = zb.CS.GetBomb()
	if IsValid(bomb) and bomb:GetNWBool("active") then
		local timer = bomb:GetNetVar("timer")
		local explodeTime = bomb.ExplodeTime or 90
		if beepBomb ~= bomb then
			beepBomb = bomb
			nextBeep = 0
		end
		if timer and timer > now and nextBeep <= now then
			lastBeep = now
			nextBeep = now + math.max((timer - now) / explodeTime, 0.05)
		end
		local flash = math.Clamp(1 - (now - lastBeep) / 0.25, 0, 1)
		return "BOMB", Color(235, 80, 70, 155 + 100 * flash), flash
	end

	local left = math.max(start + (zb.ROUND_TIME or 240) - now, 0)
	return string.FormattedTime(left, "%i:%02i"), left < 10 and Color(235, 80, 70) or color_white
end

local function DrawScoreboardBar()
	local CS = zb.CS
	local cx = ScrW() / 2
	local y = ScreenScaleH(4)
	local timerW, timerH = ScreenScaleH(48), ScreenScaleH(14)
	local scoreH = ScreenScaleH(12)

	local ctCol, tCol = CS.TeamColor(1), CS.TeamColor(0)

	surface.SetDrawColor(10, 10, 10, 190)
	surface.DrawRect(cx - timerW / 2, y, timerW, timerH)
	local timeText, timeCol, bombPulse = TimerText()
	if bombPulse and not CS.C4Icon:IsError() then
		local iconH = timerH * 0.9
		local iconW = iconH * 256 / 200
		local ix, iy = cx - iconW / 2, y + (timerH - iconH) / 2
		if not CS.C4Rays:IsError() then
			surface.SetMaterial(CS.C4Rays)
			surface.SetDrawColor(235, 80, 70, 255 * bombPulse)
			surface.DrawTexturedRect(ix, iy, iconW, iconH)
		end
		surface.SetMaterial(CS.C4Icon)
		surface.SetDrawColor(235, 80, 70, 255)
		surface.DrawTexturedRect(ix, iy, iconW, iconH)
	else
		draw.SimpleText(timeText, "CS_Text", cx, y + timerH / 2, timeCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local scoreY = y + timerH
	surface.SetDrawColor(10, 10, 10, 150)
	surface.DrawRect(cx - timerW / 2, scoreY, timerW, scoreH)
	surface.SetDrawColor(255, 255, 255, 30)
	surface.DrawRect(cx, scoreY + 2, 1, scoreH - 4)
	draw.SimpleText(tostring(CS.ct or 0), "CS_Text", cx - timerW * 0.16, scoreY + scoreH / 2, ctCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(tostring(CS.t or 0), "CS_Text", cx + timerW * 0.16, scoreY + scoreH / 2, tCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	local iconS = scoreH * 0.9
	local iconY = scoreY + (scoreH - iconS) / 2
	CS.DrawTeamIcon(1, cx - timerW / 2 + ScreenScaleH(2), iconY, iconS)
	CS.DrawTeamIcon(0, cx + timerW / 2 - ScreenScaleH(2) - iconS, iconY, iconS)

	local gap = ScreenScaleH(3)
	DrawTeamSlots(team.GetPlayers(1), cx - timerW / 2 - gap, y, false, ctCol)
	DrawTeamSlots(team.GetPlayers(0), cx + timerW / 2 + gap, y, true, tCol)

	draw.SimpleText("ROUND " .. math.min((CS.round or 0) + 1, CS.maxRounds or 5) .. " / " .. (CS.maxRounds or 5), "CS_Small", cx, scoreY + scoreH + ScreenScaleH(2), Color(255, 255, 255, 130), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	if (CS.nextAvatarClean or 0) < CurTime() then
		CS.nextAvatarClean = CurTime() + 5
		CleanAvatars()
	end
end

local function DrawMoney(self)
	local ply = LocalPlayer()
	local money = ply:GetNWInt("TDM_Money", 0)
	self.DisplayMoney = Lerp(FrameTime() * 8, self.DisplayMoney or money, money)
	self.LastMoney = self.LastMoney or money
	self.MoneyAnims = self.MoneyAnims or {}

	if money ~= self.LastMoney then
		table.insert(self.MoneyAnims, {amount = money - self.LastMoney, start = CurTime()})
		self.LastMoney = money
	end

	local x, y = ScreenScaleH(10), ScreenScaleH(60)
	draw.SimpleText("$", "CS_Money", x, y, moneyGreen, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	surface.SetFont("CS_Money")
	local dw = surface.GetTextSize("$ ")
	draw.SimpleText(tostring(math.Round(self.DisplayMoney)), "CS_Money", x + dw, y, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	for i = #self.MoneyAnims, 1, -1 do
		local anim = self.MoneyAnims[i]
		local p = (CurTime() - anim.start) / 1.6
		if p >= 1 then
			table.remove(self.MoneyAnims, i)
		else
			local gain = anim.amount > 0
			local text = (gain and "+$" or "-$") .. math.abs(anim.amount)
			local col = gain and moneyGreen or Color(235, 80, 70)
			draw.SimpleText(text, "CS_Text", x, y + ScreenScaleH(18) + p * ScreenScaleH(10), Color(col.r, col.g, col.b, 255 * (1 - p)), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
	end

	local buyLeft = (zb.ROUND_START or 0) + zb.GetBuyTime() - CurTime()
	if buyLeft > 0 then
		local key = string.upper(input.LookupBinding("gm_showspare1") or "F3")
		draw.SimpleText("B / " .. key .. "  BUY MENU   " .. string.FormattedTime(buyLeft, "%i:%02i"), "CS_Small", x, y + ScreenScaleH(32), Color(255, 255, 255, 170), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end

local function SiteMarker(pos, label, sub, highlight)
	local scr = (pos + Vector(0, 0, 48)):ToScreen()
	if not scr.visible then return end

	local size = ScreenScaleH(14)
	local x, y = math.Clamp(scr.x, size, ScrW() - size), math.Clamp(scr.y, size * 4, ScrH() - size * 2)

	surface.SetDrawColor(10, 10, 10, 180)
	surface.DrawRect(x - size / 2, y - size / 2, size, size)
	surface.SetDrawColor(255, 255, 255, highlight and 255 or 120)
	surface.DrawOutlinedRect(x - size / 2, y - size / 2, size, size, 1)
	draw.SimpleText(label, "CS_Text", x, y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(sub, "CS_Small", x, y + size * 0.8, Color(255, 255, 255, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function SiteCenter(points)
	if not points or #points < 2 then return end
	return (points[1].pos + points[2].pos) / 2
end

local function DrawObjectives()
	local ply = LocalPlayer()
	local eye = ply:EyePos()

	if zb.rtype == "bomb" then
		local a = zb.ClPoints and zb.ClPoints["BOMB_ZONE_A"]
		local b = zb.ClPoints and zb.ClPoints["BOMB_ZONE_B"]

		if (not a or #a < 2) and not notified then
			ply:PrintMessage(HUD_PRINTTALK, "Gamemode is bomb and there's less than 2 points for bomb sites. Ask server admin to make exactly 2 points of each bomb sites using toolgun.")
			notified = true
		end

		for i, info in ipairs({{a, "A"}, {b, "B"}}) do
			local center = SiteCenter(info[1])
			if center then
				local onSite = BombInSite and BombInSite(eye, i)
				SiteMarker(center, info[2], onSite and "ON SITE" or (math.Round(center:Distance(eye) * 0.0254) .. " M"), onSite)
			end
		end
	elseif zb.rtype == "hostage" then
		if ply:Team() ~= 1 then return end

		local pts = zb.ClPoints and zb.ClPoints["HOSTAGE_DELIVERY_ZONE"]
		if not pts or #pts == 0 then return end

		local center = pts[1].pos
		if #pts > 1 then
			local sum = Vector(0, 0, 0)
			for _, point in ipairs(pts) do sum:Add(point.pos) end
			center = sum / #pts
		end
		SiteMarker(center, "H", math.Round(center:Distance(eye) * 0.0254) .. " M")
	end
end

function MODE:HUDPaint()
	if zb.ROUND_STATE ~= 1 and zb.ROUND_STATE ~= 0 and zb.ROUND_STATE ~= 3 then return end

	DrawScoreboardBar()

	local ply = LocalPlayer()
	local CS = zb.CS
	if CS.IntroStart and IsValid(ply) and ply:Team() ~= TEAM_SPECTATOR then
		local t = CurTime() - CS.IntroStart
		if t > 8.5 then
			CS.IntroStart = nil
		else
			local teamID = CS.IntroTeam or ply:Team()
			local name = teamID == 0 and "Terrorist" or "Counter-Terrorist"
			zb.Intro.Draw(t, {
				label = "Match start",
				title = "Counter-Strike",
				role = {text = "You are a " .. name .. ".", color = CS.TeamColor(teamID)},
				rules = (CS.maxRounds or 5) .. " rounds   ·   Press " .. string.upper(input.LookupBinding("gm_showspare1") or "F3") .. " to buy",
				dim = true,
				start = 0.3,
				outAt = 6.5,
			})
		end
	end

	if not IsValid(ply) or not ply:Alive() then return end

	zb.RemoveFade()
	DrawObjectives()
	DrawMoney(self)
end

function MODE:AddHudPaint()
end
