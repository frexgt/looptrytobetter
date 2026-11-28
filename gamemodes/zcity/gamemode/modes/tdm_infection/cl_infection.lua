-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_infection\\cl_infection.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local FLASH_TIME = 4.5
local BANNER_TIME = 3.5

local function CreateFonts()
	surface.CreateFont("INF_Clock", {font = "Manrope", size = ScreenScaleH(15), weight = 800, extended = true, antialias = true})
	surface.CreateFont("INF_Label", {font = "Manrope", size = ScreenScaleH(5.5), weight = 800, extended = true, antialias = true})
	surface.CreateFont("INF_Hour", {font = "ITC Garamond Book", size = ScreenScaleH(40), weight = 500, extended = true, antialias = true})
	surface.CreateFont("INF_Line", {font = "ITC Garamond Book", size = ScreenScaleH(14), weight = 500, extended = true, antialias = true})
	surface.CreateFont("INF_Reward", {font = "Manrope", size = ScreenScaleH(7.5), weight = 800, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "INF_Fonts", CreateFonts)

local colShadow = Color(0, 0, 0)
local colWarm = Color(255, 236, 205)
local colInfected = Color(150, 175, 120)

local station
local flashAt = 0
local banner, bannerLine, bannerAt = nil, nil, 0
local echoIndex = 0

local function StopMusic()
	if IsValid(station) then station:Stop() end
	station = nil
end

local function PlayMusic(path, volume)
	StopMusic()
	sound.PlayFile("sound/" .. path, "noblock", function(ch)
		if not IsValid(ch) then return end
		ch:SetVolume(volume or 0.8)
		ch:Play()
		station = ch
	end)
end

local function HourName(hour)
	return (hour == 0 and 12 or hour) .. " AM"
end

local function ShowBanner(text, line)
	banner, bannerLine, bannerAt = text, line, CurTime()
end

local function Shadowed(text, font, x, y, col, ax, ay)
	colShadow.a = col.a * 0.6
	draw.SimpleText(text, font, x + 1, y + 1, colShadow, ax, ay)
	draw.SimpleText(text, font, x, y, col, ax, ay)
end

net.Receive("inf_start", function()
	zb.RemoveFade()
	flashAt, banner, echoIndex = 0, nil, 0
	PlayMusic("infection/lastdayonearth.mp3", 0.6)
end)

net.Receive("inf_song", function()
	if IsValid(hg.CSBuyMenu) then hg.CSBuyMenu:Remove() end
	PlayMusic("infection/Infectionstart.MP3", 0.9)
end)

net.Receive("inf_outbreak", function()
	flashAt = CurTime()
	ShowBanner(HourName(0), "The night begins.")
end)

net.Receive("inf_hour", function()
	local hour = net.ReadUInt(4)
	echoIndex = echoIndex % 2 + 1
	surface.PlaySound("infection/zomb/echo" .. echoIndex .. ".MP3")
	ShowBanner(HourName(hour), hour >= MODE.Hours - 1 and "One more hour." or nil)
end)

net.Receive("inf_dawn", function()
	surface.PlaySound("infection/zomb/echo2.MP3")
	ShowBanner(HourName(MODE.Hours), "Dawn. They burn.")
end)

local REWARD_TIME = 3.5
local MAX_CARDS = 4
local cards = {}

local function RemoveCard(card)
	if IsValid(card.avatar) then card.avatar:Remove() end
end

net.Receive("inf_reward", function()
	local victim = net.ReadEntity()
	local kill = net.ReadBool()
	local money = net.ReadUInt(16)
	local xp = net.ReadUInt(16)

	local name = IsValid(victim) and victim:GetPlayerName() or ""
	if name == "" and IsValid(victim) then name = victim:Nick() end

	local avatar
	if IsValid(victim) then
		avatar = vgui.Create("AvatarImage")
		avatar:SetPaintedManually(true)
		avatar:SetPlayer(victim, 64)
	end

	table.insert(cards, 1, {
		name = name ~= "" and name or "Unknown",
		kill = kill,
		zombie = zb.IsInfected(victim),
		money = money,
		xp = xp,
		born = CurTime(),
		avatar = avatar,
	})

	while #cards > MAX_CARDS do RemoveCard(table.remove(cards)) end
	surface.PlaySound(kill and "buttons/lightswitch2.wav" or "buttons/button15.wav")
end)

local function DrawRewards()
	local w, h = ScrW(), ScrH()
	local cw, ch = ScreenScaleH(118), ScreenScaleH(26)
	local gap = ScreenScaleH(3)
	local right = w - ScreenScaleH(12)
	local baseY = h * 0.62

	for i = #cards, 1, -1 do
		local card = cards[i]
		local age = CurTime() - card.born
		if age > REWARD_TIME then
			RemoveCard(card)
			table.remove(cards, i)
		end
	end

	for i, card in ipairs(cards) do
		local age = CurTime() - card.born
		local inK = math.ease.OutCubic(math.Clamp(age / 0.25, 0, 1))
		local outK = math.Clamp((REWARD_TIME - age) / 0.4, 0, 1)
		local a = math.min(inK, outK)
		local x = right - cw + (1 - inK) * ScreenScaleH(30)
		local y = baseY - (i - 1) * (ch + gap)
		local pad = ScreenScaleH(3)

		surface.SetDrawColor(10, 10, 12, 215 * a)
		surface.DrawRect(x, y, cw, ch)
		surface.SetDrawColor(255, 255, 255, 30 * a)
		surface.DrawOutlinedRect(x, y, cw, ch, 1)

		local s = ch - pad * 2
		if IsValid(card.avatar) then
			card.avatar:SetPos(x + pad, y + pad)
			card.avatar:SetSize(s, s)
			card.avatar:SetAlpha(255 * a)
			card.avatar:PaintManual()
		end

		local tx = x + pad * 2 + s
		local label = card.kill and "KILL: " or "ASSIST: "
		surface.SetFont("INF_Label")
		local lw = surface.GetTextSize(label)
		local nameCol = card.zombie and Color(colInfected.r, colInfected.g, colInfected.b, 255 * a) or Color(255, 255, 255, 255 * a)
		draw.SimpleText(label, "INF_Label", tx, y + ch * 0.32, Color(255, 255, 255, 170 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(card.name, "INF_Label", tx + lw, y + ch * 0.32, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local moneyText = "+$" .. card.money
		surface.SetFont("INF_Reward")
		local mw = surface.GetTextSize(moneyText)
		draw.SimpleText(moneyText, "INF_Reward", tx, y + ch * 0.7, Color(130, 205, 120, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("+" .. card.xp .. "XP", "INF_Reward", tx + mw + ScreenScaleH(5), y + ch * 0.7, Color(110, 160, 230, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

net.Receive("inf_end", function()
	local survivorsWon = net.ReadBool()
	StopMusic()
	surface.PlaySound(survivorsWon and "infection/survwin.mp3" or "infection/zombieswin.mp3")
	zb.OpenEndScreen({title = survivorsWon and "The survivors made it to dawn." or "The infection took everyone."})
end)

function MODE:RoundStart()
end

function MODE:AddHudPaint()
end

function MODE:RenderScreenspaceEffects()
	local t = CurTime() - (zb.ROUND_START or 0)
	if t < 8.5 then zb.Intro.Screen(t) end

	local flash = CurTime() - flashAt
	if flashAt > 0 and flash < FLASH_TIME then
		local k = flash < 0.15 and flash / 0.15 or 1 - math.ease.InQuad((flash - 0.15) / (FLASH_TIME - 0.15))
		surface.SetDrawColor(colWarm.r, colWarm.g, colWarm.b, 255 * math.Clamp(k, 0, 1))
		surface.DrawRect(-1, -1, ScrW() + 2, ScrH() + 2)
	end

	if GetGlobalBool("inf_dawn", false) then
		DrawColorModify({
			["$pp_colour_addr"] = 0.06,
			["$pp_colour_addg"] = 0.03,
			["$pp_colour_addb"] = 0,
			["$pp_colour_brightness"] = 0.04,
			["$pp_colour_contrast"] = 1.05,
			["$pp_colour_colour"] = 1.1,
			["$pp_colour_mulr"] = 0,
			["$pp_colour_mulg"] = 0,
			["$pp_colour_mulb"] = 0,
		})
	end
end

local function DrawBuyPhase()
	local left = MODE.SongAt() - CurTime()
	if left <= 0 then return end

	local x, y = ScrW() / 2, ScreenScaleH(12)
	local key = string.upper(input.LookupBinding("gm_showspare1") or "F3")
	Shadowed("BUY TIME   ·   PRESS " .. key, "INF_Label", x, y, Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	Shadowed(string.FormattedTime(left, "%02i:%02i"), "INF_Clock", x, y + ScreenScaleH(7), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	Shadowed("$" .. LocalPlayer():GetNWInt("TDM_Money", 0), "INF_Clock", ScreenScaleH(12), ScrH() - ScreenScaleH(12), Color(130, 205, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
end

local function DrawNightClock()
	if not GetGlobalBool("inf_outbreak", false) then return end
	local start = GetGlobalFloat("inf_outbreak_at", CurTime())
	local elapsed = math.max(CurTime() - start, 0)
	local hour = math.min(math.floor(elapsed / MODE.HourTime), MODE.Hours)
	local minute = hour >= MODE.Hours and 0 or math.floor((elapsed % MODE.HourTime) / MODE.HourTime * 60)

	local humans, zombies = 0, 0
	for _, ply in player.Iterator() do
		if ply:Alive() and ply:Team() ~= TEAM_SPECTATOR then
			if zb.IsInfected(ply) then zombies = zombies + 1 else humans = humans + 1 end
		end
	end

	local x, y = ScrW() / 2, ScreenScaleH(12)
	local infected = zb.IsInfected(LocalPlayer())
	local label = GetGlobalBool("inf_dawn", false) and "DAWN" or (infected and "INFECT THEM BEFORE DAWN" or "SURVIVE UNTIL 7 AM")
	Shadowed(label, "INF_Label", x, y, Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	Shadowed(string.format("%d:%02d AM", hour == 0 and 12 or hour, minute), "INF_Clock", x, y + ScreenScaleH(7), infected and colInfected or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	Shadowed(humans .. " ALIVE   ·   " .. zombies .. " INFECTED", "INF_Label", x, y + ScreenScaleH(26), Color(255, 255, 255, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function DrawBanner()
	if not banner then return end
	local age = CurTime() - bannerAt
	if age > BANNER_TIME then banner = nil return end

	local a = math.Clamp(math.min(age / 0.4, (BANNER_TIME - age) / 0.8), 0, 1)
	local y = ScrH() * 0.36 + (1 - math.ease.OutCubic(math.min(age / 0.6, 1))) * ScreenScaleH(6)
	Shadowed(banner, "INF_Hour", ScrW() / 2, y, Color(255, 255, 255, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	if bannerLine then
		Shadowed(bannerLine, "INF_Line", ScrW() / 2, y + ScreenScaleH(26), Color(255, 255, 255, 220 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

function MODE:HUDPaint()
	if zb.ROUND_STATE ~= 1 and zb.ROUND_STATE ~= 0 then return end
	local ply = LocalPlayer()
	local t = CurTime() - (zb.ROUND_START or 0)

	if t < 8.5 and ply:Alive() then
		zb.RemoveFade()
		zb.Intro.Draw(t, {
			label = "Survive the night.",
			title = "Infection",
			role = {text = "You are a Survivor.", color = color_white},
			line = "Buy what you can. Something is coming.",
			rules = MODE.BuyTime .. " seconds to buy   ·   Survive until 7 AM",
		})
	end

	if MODE.InSong() and ply:Alive() then
		Shadowed("SOMETHING IS WRONG", "INF_Label", ScrW() / 2, ScreenScaleH(12), Color(255, 255, 255, 120 + 80 * math.abs(math.sin(CurTime() * 2))), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end

	local respawnAt = ply:GetNWFloat("infRespawnAt", 0)
	if not ply:Alive() and zb.IsInfected(ply) and respawnAt > CurTime() then
		Shadowed("Rising in " .. math.ceil(respawnAt - CurTime()), "INF_Line", ScrW() / 2, ScrH() * 0.72, Color(colInfected.r, colInfected.g, colInfected.b, 235), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	DrawBuyPhase()
	DrawNightClock()
	DrawBanner()
	DrawRewards()
end

local colPrey = Color(255, 236, 205)

hook.Add("PreDrawHalos", "INF_ZombieSense", function()
	local rnd = CurrentRound and CurrentRound()
	if not rnd or rnd.name ~= "infection" then return end
	local ply = LocalPlayer()
	if not ply:Alive() or not zb.IsInfected(ply) or GetGlobalInt("inf_hour", 0) < (MODE.WallhackHour or 1) then return end

	local prey = {}
	for _, other in player.Iterator() do
		if other ~= ply and other:Alive() and not zb.IsInfected(other) and other:Team() ~= TEAM_SPECTATOR then
			local body = hg.GetCurrentCharacter and hg.GetCurrentCharacter(other) or other
			prey[#prey + 1] = IsValid(body) and body or other
		end
	end
	if #prey > 0 then halo.Add(prey, colPrey, 2, 2, 1, true, true) end
end)
