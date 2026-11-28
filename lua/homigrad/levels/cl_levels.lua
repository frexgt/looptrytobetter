-- "addons\\loop\\lua\\homigrad\\levels\\cl_levels.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Levels = hg.Levels or {}
local LV = hg.Levels

local soundVar = CreateClientConVar("hg_levelup_sound", "1", true, false, "Play a sound on level up", 0, 1)

local reasonNames = {
	kill = "KILL",
	survived = "SURVIVED THE ROUND",
	playtime = "TIME PLAYED",
	admin = "ADMIN",
	mvp = "ROUND MVP",
}

local function CreateFonts()
	surface.CreateFont("HGLevelGain", {font = "Manrope", size = ScreenScaleH(8), weight = 800, extended = true, antialias = true})
	surface.CreateFont("HGLevelReason", {font = "Manrope", size = ScreenScaleH(5.5), weight = 700, extended = true, antialias = true})
	surface.CreateFont("HGLevelUpTitle", {font = "ITC Garamond Book", size = ScreenScaleH(26), weight = 500, extended = true, antialias = true})
	surface.CreateFont("HGLevelUpSub", {font = "Manrope", size = ScreenScaleH(7), weight = 700, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "HG_LevelsFonts", CreateFonts)

local gains = {}
local levelUp

local function SummaryMode()
	return engine.ActiveGamemode() == "zcity"
end

local summary = {list = {}, byReason = {}, total = 0}

function LV.ResetRoundSummary()
	summary = {list = {}, byReason = {}, total = 0}
end

function LV.GetRoundSummary()
	return summary
end

local function AddToSummary(amount, reason)
	local entry = summary.byReason[reason]
	if not entry then
		entry = {reason = reason, name = reasonNames[reason] or string.upper(reason), count = 0, xp = 0}
		summary.byReason[reason] = entry
		summary.list[#summary.list + 1] = entry
	end
	entry.count = entry.count + 1
	entry.xp = entry.xp + amount
	summary.total = summary.total + amount
end

local lastState
hook.Add("Think", "HG_LevelsSummaryState", function()
	local state = zb and zb.ROUND_STATE
	if state == lastState then return end
	if state == 1 and lastState ~= 1 then
		LV.ResetRoundSummary()
	end
	if state == 3 then
		summary.endedAt = CurTime()
	end
	lastState = state
end)

net.Receive("hg_levels_xp", function()
	local amount = net.ReadInt(32)
	local reason = net.ReadString()
	local level = net.ReadUInt(8)
	local leveledUp = net.ReadBool()

	if SummaryMode() then
		if amount ~= 0 then AddToSummary(amount, reason) end
		if leveledUp then
			summary.levelUp = level
			summary.levelSoundPlayed = false
		end
		return
	end

	if amount ~= 0 then
		table.insert(gains, 1, {amount = amount, reason = reasonNames[reason] or string.upper(reason), time = CurTime()})
		if #gains > 5 then gains[#gains] = nil end
	end

	if leveledUp then
		levelUp = {level = level, time = CurTime()}
		if soundVar:GetBool() then surface.PlaySound("other/levelup.mp3") end
	end
end)

function LV.PlaySummaryLevelSound()
	if summary.levelUp and not summary.levelSoundPlayed then
		summary.levelSoundPlayed = true
		if soundVar:GetBool() then surface.PlaySound("other/levelup.mp3") end
	end
end

function LV.DrawRoundSummary(x, y, w, h, alpha, fontBig, fontSmall)
	alpha = alpha or 1
	local p = ScreenScaleH(6)
	local col = function(a) return Color(255, 255, 255, a * alpha) end

	draw.SimpleText("YOUR ROUND", fontSmall, x + p, y + p, col(150), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont(fontBig)
	local _, bigH = surface.GetTextSize("0")
	surface.SetFont(fontSmall)
	local _, smallH = surface.GetTextSize("0")
	local chipH = bigH + smallH + ScreenScaleH(2)

	local cx = x + p
	local rowY = y + p + smallH + ScreenScaleH(3)
	if #summary.list == 0 then
		draw.SimpleText("No experience earned this round", fontSmall, cx, rowY + ScreenScaleH(5), col(110), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	for _, entry in ipairs(summary.list) do
		local label = entry.name .. (entry.count > 1 and ("  ×" .. entry.count) or "")
		local value = (entry.xp >= 0 and "+" or "") .. entry.xp .. " XP"
		surface.SetFont(fontSmall)
		local lw = surface.GetTextSize(label)
		surface.SetFont(fontBig)
		local vw = surface.GetTextSize(value)
		local chipW = math.max(lw, vw) + ScreenScaleH(10)
		if cx + chipW > x + w * 0.62 and cx > x + p then
			cx = x + p
			rowY = rowY + chipH + ScreenScaleH(3)
		end
		surface.SetDrawColor(255, 255, 255, 14 * alpha)
		surface.DrawRect(cx, rowY, chipW, chipH)
		draw.SimpleText(value, fontBig, cx + ScreenScaleH(5), rowY + ScreenScaleH(1), col(240), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(label, fontSmall, cx + ScreenScaleH(5), rowY + chipH - ScreenScaleH(1), col(140), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		cx = cx + chipW + ScreenScaleH(4)
	end

	local rx = x + w - p
	local total = summary.total
	draw.SimpleText((total >= 0 and "+" or "") .. total .. " XP", fontBig, rx, y + p, col(255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

	local lp = LocalPlayer()
	local level, cur, need = LV.FromXP(lp.HG_GetXP and lp:HG_GetXP() or 0)
	local levelText = summary.levelUp and ("LEVEL UP  ·  LEVEL " .. summary.levelUp) or ("LEVEL " .. level)
	draw.SimpleText(levelText, fontSmall, rx, y + p + ScreenScaleH(13), col(summary.levelUp and 255 or 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

	local barW = w * 0.32
	local barY = y + h - p - ScreenScaleH(2)
	surface.SetDrawColor(255, 255, 255, 35 * alpha)
	surface.DrawRect(rx - barW, barY, barW, ScreenScaleH(1.5))
	surface.SetDrawColor(255, 255, 255, 230 * alpha)
	surface.DrawRect(rx - barW, barY, barW * math.Clamp(cur / math.max(need, 1), 0, 1), ScreenScaleH(1.5))
	draw.SimpleText(cur .. " / " .. need .. " XP", fontSmall, rx, barY - ScreenScaleH(2), col(120), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
end

local outlineDirs = {}
for i = 0, 7 do
	local a = i / 8 * math.pi * 2
	outlineDirs[#outlineDirs + 1] = {math.cos(a), math.sin(a)}
end

local shadowCol = Color(8, 12, 18, 0)
local textCol = Color(255, 255, 255, 0)

local function SoftText(text, font, x, y, alpha, alignX, alignY, col)
	shadowCol.a = 60 * alpha
	for _, d in ipairs(outlineDirs) do
		draw.SimpleText(text, font, x + d[1] * 1.5, y + d[2] * 1.5, shadowCol, alignX, alignY)
	end
	local c = col or textCol
	c.a = 255 * alpha
	draw.SimpleText(text, font, x, y, c, alignX, alignY)
end

local GAIN_TIME = 3
local LEVELUP_TIME = 5
local mutedCol = Color(255, 255, 255, 0)

local function C(r, g, b, a, mul)
	return Color(r, g, b, a * mul)
end

local function DrawLevelUpWindow(data, t, w, h)
	local inT = math.Clamp(t / 0.45, 0, 1)
	local outT = math.Clamp((t - (LEVELUP_TIME - 0.5)) / 0.5, 0, 1)
	local slide = math.ease.OutBack(inT) - math.ease.InCubic(outT)
	local alpha = math.Clamp(inT * 2, 0, 1) * (1 - outT)

	local ww, wh = ScreenScaleH(180), ScreenScaleH(56)
	local x = (w - ww) / 2
	local y = -wh + slide * (wh + ScreenScaleH(14))
	local p = ScreenScaleH(6)

	surface.SetDrawColor(C(10, 10, 10, 220, alpha))
	surface.DrawRect(x, y, ww, wh)
	surface.SetDrawColor(C(255, 255, 255, 70, alpha))
	surface.DrawOutlinedRect(x, y, ww, wh, 1)

	local box = wh - p * 2
	surface.SetDrawColor(C(240, 240, 240, 255, alpha))
	surface.DrawRect(x + p, y + p, box, box)
	draw.SimpleText(tostring(data.level), "HGLevelUpTitle", x + p + box / 2, y + p + box / 2, C(12, 12, 12, 255, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	local tx = x + p * 2 + box
	local tw = ww - (tx - x) - p
	draw.SimpleText("LEVEL UP", "HGLevelReason", tx, y + p, C(255, 255, 255, 150, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText("Level " .. data.level .. " reached", "HGLevelGain", tx, y + p + ScreenScaleH(8), C(255, 255, 255, 245, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local lp = LocalPlayer()
	local _, cur, need = LV.FromXP(lp.HG_GetXP and lp:HG_GetXP() or 0)
	local fill = math.Clamp(cur / math.max(need, 1), 0, 1) * math.ease.OutCubic(math.Clamp((t - 0.4) / 0.8, 0, 1))
	local barY = y + wh - p - ScreenScaleH(9)
	surface.SetDrawColor(C(255, 255, 255, 40, alpha))
	surface.DrawRect(tx, barY, tw, ScreenScaleH(1.5))
	surface.SetDrawColor(C(255, 255, 255, 230, alpha))
	surface.DrawRect(tx, barY, tw * fill, ScreenScaleH(1.5))
	draw.SimpleText("NEXT LEVEL  " .. cur .. " / " .. need .. " XP", "HGLevelReason", tx, y + wh - p, C(255, 255, 255, 140, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
end

hook.Add("HUDPaint", "HG_LevelsHUD", function()
	local w, h = ScrW(), ScrH()
	local now = CurTime()
	local m = ScreenScaleH(10)

	local y = h * 0.62
	for i = #gains, 1, -1 do
		local g = gains[i]
		local t = now - g.time
		if t > GAIN_TIME then
			table.remove(gains, i)
			continue
		end
	end

	for i, g in ipairs(gains) do
		local t = now - g.time
		local alpha = math.Clamp(t / 0.2, 0, 1) * math.Clamp((GAIN_TIME - t) / 0.6, 0, 1)
		local rise = (1 - math.Clamp(t / 0.25, 0, 1)) * ScreenScaleH(6)
		local ly = y - (i - 1) * ScreenScaleH(17) + rise
		local sign = g.amount > 0 and "+" or ""
		SoftText(sign .. g.amount .. " XP", "HGLevelGain", w - m, ly, alpha, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
		mutedCol.r, mutedCol.g, mutedCol.b = 200, 200, 200
		SoftText(g.reason, "HGLevelReason", w - m, ly, alpha * 0.8, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP, mutedCol)
	end

	if levelUp then
		local t = now - levelUp.time
		if t > LEVELUP_TIME then
			levelUp = nil
		else
			DrawLevelUpWindow(levelUp, t, w, h)
		end
	end

	if SummaryMode() and summary.endedAt and zb and zb.ROUND_STATE == 3 and not IsValid(hmcdEndMenu) and (#summary.list > 0 or summary.levelUp) then
		local t = now - summary.endedAt - 3
		if t > 0 and t < 10 then
			LV.PlaySummaryLevelSound()
			local alpha = math.Clamp(t / 0.4, 0, 1) * math.Clamp((10 - t) / 0.6, 0, 1)
			local cw, ch = ScreenScaleH(260), ScreenScaleH(64)
			local slide = (1 - math.ease.OutCubic(math.Clamp(t / 0.4, 0, 1))) * ScreenScaleH(20)
			local cx, cy = w - cw - m + slide, h * 0.62
			surface.SetDrawColor(10, 10, 10, 215 * alpha)
			surface.DrawRect(cx, cy, cw, ch)
			surface.SetDrawColor(255, 255, 255, 40 * alpha)
			surface.DrawOutlinedRect(cx, cy, cw, ch, 1)
			LV.DrawRoundSummary(cx, cy, cw, ch, alpha, "HGLevelGain", "HGLevelReason")
		end
	end
end)
