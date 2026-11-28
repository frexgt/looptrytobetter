-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_style.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Style = hg.Style or {}
local Style = hg.Style

Style.Ranks = {
	{letter = "D", title = "DULL", need = 0, col = Color(160, 160, 160)},
	{letter = "C", title = "COOL", need = 120, col = Color(90, 160, 255)},
	{letter = "B", title = "BOLD", need = 280, col = Color(90, 220, 140)},
	{letter = "A", title = "AWESOME", need = 480, col = Color(255, 210, 60)},
	{letter = "S", title = "SLICK", need = 750, col = Color(255, 140, 40)},
	{letter = "SS", title = "SAVAGE", need = 1100, col = Color(255, 70, 50)},
	{letter = "SSS", title = "STYLISH", need = 1500, col = Color(255, 40, 140)},
}
Style.Max = 1800
Style.DecayDelay = 1.5
Style.DecayBase = 50
Style.DecayFrac = 0.06
Style.RunSpeed = 180
Style.RunDecayMul = 0.3

function Style.RankIndex(meter)
	local index = 1
	for i, rank in ipairs(Style.Ranks) do
		if meter >= rank.need then index = i end
	end
	return index
end

function Style.IsRunning(ply)
	return ply:GetVelocity():Length2D() >= Style.RunSpeed
end

function Style.Decay(meter, idle, dt, running)
	if idle < Style.DecayDelay or dt <= 0 then return meter end
	local rate = (Style.DecayBase + meter * Style.DecayFrac) * (running and Style.RunDecayMul or 1)
	return math.max(meter - rate * dt, 0)
end

if SERVER then
	util.AddNetworkString("hg_style")
	util.AddNetworkString("hg_style_round")

	local tricks = {
		vault = {"VAULT", 30},
		vaulthigh = {"HIGH VAULT", 45},
		vaultkong = {"KONG VAULT", 60},
		vaultonto = {"MANTLE", 25},
		vaultontohigh = {"HIGH MANTLE", 40},
		wallrunh = {"WALLRUN", 55},
		wallrunv = {"WALL CLIMB", 45},
		jumpwallrun = {"WALL JUMP", 65},
		slide = {"SLIDE", 25},
		roll = {"ROLL", 40},
		springboard = {"SPRINGBOARD", 55},
		climb = {"CLIMB", 20},
		climbhard = {"HARD CLIMB", 35},
		hangjump = {"LEDGE JUMP", 45},
		hangjumpup = {"LEDGE HOP", 45},
		coiljump = {"COIL JUMP", 50},
		landcoil = {"COIL LANDING", 30},
		ladderclimbdownfast = {"LADDER SLIDE", 30},
	}

	local FRESH_COST = 0.3
	local FRESH_MIN = 0.05
	local FRESH_REGEN = 0.04
	local FRESH_VARIETY = 0.15
	local CHAIN_RESET = 1.2
	local CHAIN_STEP = 0.1
	local CHAIN_MAX = 10
	local MULTI_WINDOW = 4
	local LAST_HIT_WINDOW = 5

	local function NewState()
		return {meter = 0, last = 0, settled = CurTime(), total = 0, best = 1, chain = 0, chainTime = 0, fresh = {}, kills = {}}
	end

	local function State(ply)
		ply.styleState = ply.styleState or NewState()
		return ply.styleState
	end

	local function Sync(ply, st, label, points)
		net.Start("hg_style")
			net.WriteString(label or "")
			net.WriteUInt(points or 0, 12)
			net.WriteFloat(st.meter)
			net.WriteUInt(math.min(st.chain, 63), 6)
		net.Send(ply)
	end

	local function Settle(st, ply)
		local now = CurTime()
		if LoopGet(ply, "LoopSlide") ~= 0 then st.last = now end
		st.meter = Style.Decay(st.meter, now - st.last, now - st.settled, Style.IsRunning(ply))
		st.settled = now
	end

	function Style.Add(ply, key, label, points, fresh)
		if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return end
		local st = State(ply)
		Settle(st, ply)

		local now = CurTime()
		local mul = 1 + math.min(math.max(st.chain - 1, 0), CHAIN_MAX) * CHAIN_STEP
		if fresh ~= false then
			for other, f in pairs(st.fresh) do
				if other ~= key then
					f.value = math.min(f.value + (now - f.time) * FRESH_REGEN + FRESH_VARIETY, 1)
					f.time = now
				end
			end

			local f = st.fresh[key]
			local value = f and math.min(f.value + (now - f.time) * FRESH_REGEN, 1) or 1
			mul = mul * value
			st.fresh[key] = {value = math.max(value - FRESH_COST, FRESH_MIN), time = now}
			if value < 0.5 then label = label .. "  (STALE)" end
		end

		local gained = math.Round(points * mul)
		if gained <= 0 then return end

		st.meter = math.min(st.meter + gained, Style.Max)
		st.total = st.total + gained
		st.last = now
		st.best = math.max(st.best, Style.RankIndex(st.meter))
		Sync(ply, st, label, gained)
	end

	hg.StyleEvent = Style.Add

	local function Trick(ply, key, label, points)
		local st = State(ply)
		if st.lastTrick ~= key then st.chain = st.chain + 1 end
		st.lastTrick = key
		st.chainTime = CurTime()
		Style.Add(ply, key, label, points)
	end

	hook.Add("LoopParkour", "hg_style", function(event, ply)
		local trick = tricks[event]
		if not trick or not IsValid(ply) then return end
		Trick(ply, event, trick[1], trick[2])
	end)

	local UNITS_PER_METER = 52.49
	local SLIDE_MIN_METERS = 2
	local SLIDE_POINTS_PER_METER = 6
	local SLIDE_MAX_POINTS = 150
	local AIR_MIN_TIME = 0.25
	local FLIP_SAFE = 45
	local FLIP_FALL = 110
	local FLIP_POINTS = 80

	local airSpins = {
		{1050, "1080", 230},
		{690, "720", 150},
		{330, "360", 80},
		{160, "180", 40},
	}

	local flipPrefix = {"", "DOUBLE ", "TRIPLE ", "QUAD "}

	function Style.Flip(ply, spin, off)
		local flips = math.floor((math.abs(spin) + FLIP_SAFE) / 360)
		if flips < 1 or off > FLIP_FALL then return end

		local label = (flipPrefix[flips] or (flips .. "X ")) .. (spin > 0 and "FRONTFLIP" or "BACKFLIP")
		local points = FLIP_POINTS * flips ^ 1.3
		if off > FLIP_SAFE then
			label = "SLOPPY " .. label
			points = points * 0.5
		end
		Trick(ply, "flip", label, points)
	end

	hg.StyleFlip = Style.Flip

	local function Airborne(ply)
		return not ply:OnGround() and ply:GetMoveType() == MOVETYPE_WALK and LoopGet(ply, "LoopWallrun") == 0 and LoopGet(ply, "LoopClimb") == 0
			and LoopGet(ply, "LoopLadder") == 0 and LoopGet(ply, "LoopMantle") == 0
	end

	hook.Add("SetupMove", "hg_style", function(ply, mv)
		if not ply:Alive() or IsValid(ply.FakeRagdoll) then
			ply.styleSlide, ply.styleAir = nil, nil
			return
		end

		local origin = mv:GetOrigin()
		if LoopGet(ply, "LoopSlide") ~= 0 then
			local slide = ply.styleSlide
			if slide then
				slide.dist = slide.dist + (origin - slide.prev):Length2D()
				slide.prev = origin
			else
				ply.styleSlide = {dist = 0, prev = origin}
			end
		elseif ply.styleSlide then
			local meters = ply.styleSlide.dist / UNITS_PER_METER
			ply.styleSlide = nil
			if meters >= SLIDE_MIN_METERS then
				Trick(ply, "slidedist", string.format("SLIDE %.1fM", meters), math.min(meters * SLIDE_POINTS_PER_METER, SLIDE_MAX_POINTS))
			end
		end

		local yaw = mv:GetAngles().y
		if Airborne(ply) then
			local air = ply.styleAir
			if air then
				air.turn = air.turn + math.AngleDifference(yaw, air.yaw)
				air.yaw = yaw
			else
				ply.styleAir = {yaw = yaw, turn = 0, start = CurTime()}
			end
		elseif ply.styleAir then
			local air = ply.styleAir
			ply.styleAir = nil
			if not ply:OnGround() or CurTime() - air.start < AIR_MIN_TIME then return end

			local turn = math.abs(air.turn)
			for _, spin in ipairs(airSpins) do
				if turn >= spin[1] then
					Trick(ply, "spin" .. spin[2], spin[2], spin[3])
					break
				end
			end
		end
	end)

	local nextThink = 0
	hook.Add("Think", "hg_style", function()
		local now = CurTime()
		if nextThink > now then return end
		nextThink = now + 0.2

		for _, ply in player.Iterator() do
			local st = ply.styleState
			if not st then continue end
			Settle(st, ply)
			if st.chain > 0 and now - st.chainTime > CHAIN_RESET and ply:OnGround() and LoopGet(ply, "LoopSlide") == 0 then
				st.chain = 0
				st.lastTrick = nil
				Sync(ply, st)
			end
		end
	end)

	hook.Add("HomigradDamage", "hg_style", function(ply, dmgInfo, hitgroup)
		if not IsValid(ply) or not ply:IsPlayer() then return end
		local attacker = dmgInfo:GetAttacker()
		if IsValid(attacker) and not attacker:IsPlayer() and IsValid(attacker:GetOwner()) then attacker = attacker:GetOwner() end
		ply.styleLastHit = {attacker = attacker, hitgroup = hitgroup, inflictor = dmgInfo:GetInflictor(), time = CurTime()}
	end)

	local function KillStyle(killer, victim)
		local st = State(killer)
		local now = CurTime()
		local hit = IsValid(victim) and victim.styleLastHit
		if hit and hit.attacker == killer and now - hit.time < LAST_HIT_WINDOW then
			local inflictor = hit.inflictor
			if IsValid(inflictor) and (inflictor.ismelee or inflictor.ismelee2) then Style.Add(killer, "brutal", "BRUTAL", 50, false) end
		end

		if IsValid(killer.FakeRagdoll) then
			Style.Add(killer, "floorkill", "FROM THE FLOOR", 60, false)
		elseif LoopGet(killer, "LoopWallrun") ~= 0 then
			Style.Add(killer, "wallrunkill", "WALLRUN KILL", 90, false)
		elseif LoopGet(killer, "LoopSlide") ~= 0 then
			Style.Add(killer, "slidekill", "SLIDE KILL", 70, false)
		elseif not killer:OnGround() and killer:GetMoveType() == MOVETYPE_WALK then
			Style.Add(killer, "airkill", "AIRSHOT", 70, false)
		end

		local recent = {}
		for _, t in ipairs(st.kills) do
			if now - t < MULTI_WINDOW then recent[#recent + 1] = t end
		end
		recent[#recent + 1] = now
		st.kills = recent

		if #recent == 2 then
			Style.Add(killer, "multikill", "DOUBLE KILL", 80, false)
		elseif #recent == 3 then
			Style.Add(killer, "multikill", "TRIPLE KILL", 150, false)
		elseif #recent >= 4 then
			Style.Add(killer, "multikill", "MASSACRE", 250, false)
		end
	end

	hook.Add("HG_LevelsDeathResolved", "hg_style", function(victim, killer)
		if not IsValid(killer) or not killer:IsPlayer() or killer == victim then return end
		KillStyle(killer, victim)
	end)

	hook.Add("OnNPCKilled", "hg_style", function(npc, attacker)
		if IsValid(attacker) and attacker:IsPlayer() then KillStyle(attacker) end
	end)

	hook.Add("PlayerDeath", "hg_style", function(ply)
		local st = ply.styleState
		if not st then return end
		st.meter = 0
		st.chain = 0
		Sync(ply, st)
	end)

	hook.Add("ZB_StartRound", "hg_style", function()
		for _, ply in player.Iterator() do
			if not ply.styleState then continue end
			ply.styleState = NewState()
			Sync(ply, ply.styleState)
		end
	end)

	hook.Add("ZB_EndRound", "hg_style", function()
		local list = {}
		for _, ply in player.Iterator() do
			local st = ply.styleState
			if st and st.total > 0 then list[#list + 1] = ply end
		end

		net.Start("hg_style_round")
			net.WriteUInt(#list, 8)
			for _, ply in ipairs(list) do
				net.WriteEntity(ply)
				net.WriteUInt(math.min(ply.styleState.total, 1048575), 20)
				net.WriteUInt(ply.styleState.best, 3)
			end
		net.Broadcast()
	end)

	return
end

local FEED_TIME = 3
local FEED_MAX = 6
local SEGMENTS = 12

local hg_stylemeter = ConVarExists("hg_stylemeter") and GetConVar("hg_stylemeter") or CreateClientConVar("hg_stylemeter", "1", true, false, "Show the style meter", 0, 1)

local UNITS_PER_METER = 52.49

local meter, chain, lastEvent, settled = 0, 0, 0, 0
local slideDist, slidePrev = 0, nil
local feed = {}
local shownRank = 1
local rankPunch, gainPulse = 0, 0

local function CreateFonts()
	surface.CreateFont("HGStyle_Rank", {font = "Manrope", size = ScreenScaleH(40), weight = 900, italic = true, extended = true, antialias = true})
	surface.CreateFont("HGStyle_RankGlow", {font = "Manrope", size = ScreenScaleH(40), weight = 900, italic = true, extended = true, antialias = true, blursize = 8, additive = true})
	surface.CreateFont("HGStyle_Ghost", {font = "Manrope", size = ScreenScaleH(70), weight = 900, italic = true, extended = true, antialias = true})
	surface.CreateFont("HGStyle_Title", {font = "Manrope", size = ScreenScaleH(9), weight = 900, italic = true, extended = true, antialias = true})
	surface.CreateFont("HGStyle_Small", {font = "Manrope", size = ScreenScaleH(5.5), weight = 800, extended = true, antialias = true})
	surface.CreateFont("HGStyle_Feed", {font = "Manrope", size = ScreenScaleH(6.5), weight = 800, italic = true, extended = true, antialias = true})
	surface.CreateFont("HGStyle_FeedBig", {font = "Manrope", size = ScreenScaleH(8), weight = 900, italic = true, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "HGStyle_Fonts", CreateFonts)

net.Receive("hg_style", function()
	local label = net.ReadString()
	local points = net.ReadUInt(12)
	meter = net.ReadFloat()
	chain = net.ReadUInt(6)
	settled = CurTime()

	if label ~= "" then
		lastEvent = CurTime()
		gainPulse = CurTime()
		table.insert(feed, 1, {label = label, points = points, time = CurTime(), stale = string.find(label, "(STALE)", 1, true) ~= nil})
		feed[FEED_MAX + 1] = nil
	end
end)

net.Receive("hg_style_round", function()
	local results = {}
	for i = 1, net.ReadUInt(8) do
		local ply = net.ReadEntity()
		local total = net.ReadUInt(20)
		local best = net.ReadUInt(3)
		if IsValid(ply) then results[ply] = {total = total, best = best} end
	end
	Style.Round = results
end)

local poly = {{}, {}, {}, {}}

local function Skew(x, y, w, h, k, r, g, b, a)
	poly[1].x, poly[1].y = x + k, y
	poly[2].x, poly[2].y = x + w + k, y
	poly[3].x, poly[3].y = x + w, y + h
	poly[4].x, poly[4].y = x, y + h
	draw.NoTexture()
	surface.SetDrawColor(r, g, b, a)
	surface.DrawPoly(poly)
end

local function Text(text, font, x, y, col, alignX, alignY)
	draw.SimpleText(text, font, x + 2, y + 2, Color(0, 0, 0, col.a * 0.7), alignX, alignY)
	draw.SimpleText(text, font, x, y, col, alignX, alignY)
end

hook.Add("HUDPaint", "hg_style", function()
	if not hg_stylemeter:GetBool() then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end

	local now = CurTime()
	local sliding = LoopGet(ply, "LoopSlide") ~= 0
	if sliding then
		lastEvent = now
		local pos = ply:GetPos()
		slideDist = slidePrev and slideDist + (pos - slidePrev):Length2D() or 0
		slidePrev = pos
	else
		slideDist, slidePrev = 0, nil
	end

	meter = Style.Decay(meter, now - lastEvent, now - settled, Style.IsRunning(ply))
	settled = now

	for i = #feed, 1, -1 do
		if now - feed[i].time > FEED_TIME then table.remove(feed, i) end
	end

	local index = Style.RankIndex(meter)
	if index > shownRank then
		rankPunch = now
		surface.PlaySound("gui/sndtypewriterding.wav")
	end
	shownRank = index

	local slideMeters = slideDist / UNITS_PER_METER
	if meter <= 0 and #feed == 0 and slideMeters < 1 then return end

	local rank = Style.Ranks[index]
	local nextRank = Style.Ranks[index + 1]
	local frac = math.Clamp(nextRank and (meter - rank.need) / (nextRank.need - rank.need) or meter / Style.Max, 0, 1)
	local rc = rank.col

	local alpha = math.Clamp(meter / 40, 0.4, 1)
	local punch = math.max(1 - (now - rankPunch) / 0.5, 0)
	local pulse = math.max(1 - (now - gainPulse) / 0.25, 0)

	local w = ScreenScaleH(150)
	local h = ScreenScaleH(46)
	local k = ScreenScaleH(10)
	local x = ScrW() - w - k - ScreenScaleH(14) - pulse * ScreenScaleH(3)
	local y = ScrH() * 0.26

	Skew(x, y, w, h, k, 8, 8, 12, 190 * alpha)
	Skew(x - ScreenScaleH(4), y, ScreenScaleH(3), h, k, rc.r, rc.g, rc.b, 255 * alpha)

	render.SetScissorRect(x, y, x + w + k, y + h, true)
	local ghostX = x + w * 0.62 + math.sin(now * 0.8) * ScreenScaleH(2)
	draw.SimpleText(rank.letter, "HGStyle_Ghost", ghostX, y + h * 0.5, Color(rc.r, rc.g, rc.b, 22 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	render.SetScissorRect(0, 0, 0, 0, false)

	local letterX = x + k * 0.6 + ScreenScaleH(6)
	local letterY = y + h * 0.46
	local shake = punch * ScreenScaleH(3)
	local lx, ly = letterX + math.Rand(-shake, shake), letterY + math.Rand(-shake, shake)
	local split = ScreenScaleH(1) + punch * ScreenScaleH(4)

	draw.SimpleText(rank.letter, "HGStyle_RankGlow", lx, ly, Color(rc.r, rc.g, rc.b, (90 + 160 * punch) * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(rank.letter, "HGStyle_Rank", lx - split, ly, Color(255, 40, 60, 110 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(rank.letter, "HGStyle_Rank", lx + split, ly, Color(40, 160, 255, 110 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(rank.letter, "HGStyle_Rank", lx, ly, Color(255, 255, 255, 255 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	surface.SetFont("HGStyle_Rank")
	local letterW = surface.GetTextSize(rank.letter)
	local infoX = letterX + letterW + ScreenScaleH(8)

	Text(rank.title, "HGStyle_Title", infoX, y + ScreenScaleH(8), Color(rc.r, rc.g, rc.b, 255 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	local nextText = nextRank and ("NEXT  " .. nextRank.letter) or "MAXED OUT"
	draw.SimpleText(nextText, "HGStyle_Small", infoX + ScreenScaleH(1), y + ScreenScaleH(20), Color(255, 255, 255, 120 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	if chain > 1 then
		local mul = string.format("x%.1f", 1 + math.min(chain - 1, 10) * 0.1)
		surface.SetFont("HGStyle_Title")
		local cw = surface.GetTextSize(mul) + ScreenScaleH(10)
		local ch = ScreenScaleH(12)
		local cx = x - cw - ScreenScaleH(12)
		local cy = y + h / 2 - ch / 2 - ScreenScaleH(3)
		local bump = pulse * ScreenScaleH(2)
		Skew(cx - bump, cy - bump, cw + bump * 2, ch + bump * 2, ScreenScaleH(4), rc.r, rc.g, rc.b, 230 * alpha)
		draw.SimpleText(mul, "HGStyle_Title", cx + cw / 2 + ScreenScaleH(2), cy + ch / 2, Color(10, 10, 14, 255 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("COMBO", "HGStyle_Small", cx + cw / 2, cy + ch + ScreenScaleH(5), Color(255, 255, 255, 150 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local barX = infoX
	local barY = y + h - ScreenScaleH(11)
	local barW = x + w - barX - ScreenScaleH(2)
	local segH = ScreenScaleH(5)
	local gap = ScreenScaleH(1.5)
	local segW = (barW - gap * (SEGMENTS - 1)) / SEGMENTS
	local lit = frac * SEGMENTS
	for i = 0, SEGMENTS - 1 do
		local fill = math.Clamp(lit - i, 0, 1)
		local sx = barX + i * (segW + gap)
		Skew(sx, barY, segW, segH, ScreenScaleH(2), 255, 255, 255, 25 * alpha)
		if fill > 0 then
			local flash = (i == math.floor(lit) and pulse or 0) * 255
			Skew(sx, barY, segW * fill, segH, ScreenScaleH(2) * fill, math.min(rc.r + flash, 255), math.min(rc.g + flash, 255), math.min(rc.b + flash, 255), 255 * alpha)
		end
	end

	local lineY = y + h + ScreenScaleH(5)
	if slideMeters >= 1 then
		local rowH = ScreenScaleH(13)
		local rowW = w * 0.95
		local rx = x + w + k - rowW
		local wobble = math.sin(now * 30) * ScreenScaleH(0.6)
		Skew(rx, lineY, rowW, rowH, ScreenScaleH(4), rc.r, rc.g, rc.b, 220)
		draw.SimpleText("SLIDING", "HGStyle_FeedBig", rx + ScreenScaleH(6), lineY + rowH / 2 + wobble, Color(10, 10, 14), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(string.format("%.1f M", slideMeters), "HGStyle_FeedBig", rx + rowW - ScreenScaleH(2), lineY + rowH / 2 + wobble, Color(10, 10, 14), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		lineY = lineY + rowH + ScreenScaleH(2)
	end

	for i, entry in ipairs(feed) do
		local age = now - entry.time
		local fade = 1 - math.Clamp((age - FEED_TIME + 0.5) / 0.5, 0, 1)
		local enter = math.ease.OutCubic(math.Clamp(age / 0.18, 0, 1))
		local big = i == 1 and age < 0.6
		local font = big and "HGStyle_FeedBig" or "HGStyle_Feed"
		local rowH = big and ScreenScaleH(13) or ScreenScaleH(10)
		local rowW = w * (big and 0.95 or 0.82)
		local rx = x + w + k - rowW + (1 - enter) * ScreenScaleH(40) - (i - 1) * ScreenScaleH(2.5)

		local tint = entry.stale and 120 or 255
		Skew(rx, lineY, rowW, rowH, ScreenScaleH(4), 8, 8, 12, 170 * fade * enter)
		if not entry.stale then
			Skew(rx - ScreenScaleH(2), lineY, ScreenScaleH(2), rowH, ScreenScaleH(4), rc.r, rc.g, rc.b, 230 * fade * enter)
		end
		draw.SimpleText(entry.label, font, rx + ScreenScaleH(6), lineY + rowH / 2, Color(tint, tint, tint, 240 * fade * enter), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local pts = entry.stale and Color(150, 150, 150, 200 * fade * enter) or Color(rc.r, rc.g, rc.b, 255 * fade * enter)
		draw.SimpleText("+" .. entry.points, font, rx + rowW - ScreenScaleH(2), lineY + rowH / 2, pts, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		lineY = lineY + rowH + ScreenScaleH(2)
	end
end)
