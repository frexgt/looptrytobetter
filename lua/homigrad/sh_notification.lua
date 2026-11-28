-- "addons\\loop\\lua\\homigrad\\sh_notification.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local hg_furcity = ConVarExists("hg_furcity") and GetConVar("hg_furcity") or CreateConVar("hg_furcity", 0, bit.bor(FCVAR_REPLICATED, FCVAR_ARCHIVE, FCVAR_LUA_SERVER), "Toggle phrase furryfier :3", 0, 1)

hg.fur = {
	" rawr~",
	" mrrrph~~",
	" meow :3",
	" uwu",
	" >w<",
	" OwO",
	" ^w^",
	" *blushes*",
	" -w-",
	" ~w~",
	" mrrawr~~",
	" mrrp~",
	" mrreow~",
	" mwah~",
	"~",
	"~~"
}

local translateSymbol = {
	["r"] = "w",
	["R"] = "W",
	["l"] = "w",
	["L"] = "W",
	["з"] = "в",
	["З"] = "В",
	["ш"] = "ф",
	["Ш"] = "Ф",
	--["ч"] = "т",
	--["Ч"] = "Т",
	--["у"] = "ю",
	--["У"] = "Ю",
	--["т"] = "в",
	--["Т"] = "В",
}

local repeating = {
	["r"] = true,
	["R"] = true,
	["р"] = true,
	["Р"] = true,
}

// можно сделать чтобы оно просто брало стринг, текущее местоположение буквы и добавляло ещё сверху
//



local secondPerson = {
	["i"] = "you",
	["i'm"] = "you're",
	["im"] = "you're",
	["i've"] = "you've",
	["ive"] = "you've",
	["i'll"] = "you'll",
	["i'd"] = "you'd",
	["me"] = "you",
	["my"] = "your",
	["mine"] = "yours",
	["myself"] = "yourself",
	["am"] = "are",
}

local secondPersonOverrides = {
	["IT'S FUCKING BROKEN. I THINK.."] = "IT'S FUCKING BROKEN. PRETTY SURE..",
	["I think I'm okay... I think..."] = "You seem to be okay... probably...",
	["I think I'm gonna faint right now..."] = "You feel like you're gonna faint right now...",
	["I-I think-k my face is num-mb.."] = "Y-your face feels num-mb..",
	["I-I thought I was going to die..."] = "Y-you thought you were going to die...",
	["I bet there's a lesson in this... if I survive."] = "There's probably a lesson in this... if you survive.",
	["GET ME A MEDIC, NOW!"] = "YOU NEED A MEDIC, NOW!",
	["I CAN'T GET UP! HELP ME!"] = "YOU CAN'T GET UP! YOU NEED HELP!",
	["LOOK AT ME! I'M IN PIECES!"] = "LOOK AT YOURSELF! YOU'RE IN PIECES!",
	["Make me unconscious. PLEASE"] = "You just want to pass out. PLEASE",
	["Please... just let me breathe."] = "You just need to breathe... please...",
	["Someone help me. Please. Someone."] = "You need someone's help. Please. Anyone.",
	["God give me strength"] = "You pray for strength.",
	["I'm at my limits here!"] = "You're at your limit!",
	["I can't hold much longer..."] = "You can't hold on much longer...",
}

local function isSentenceStart(prefix)
	if prefix:match("^[%s\"%(%*]*$") then return true end
	if prefix:match("[%.!%?]+[%s\"%)]*$") then return true end
	if prefix:match("\226\128\166[%s\"]*$") then return true end
	return false
end

function hg.ThirdPersonThought(msg)
	if not isstring(msg) or msg == "" then return msg end

	msg = msg:gsub("\226\128\153", "'")
	if secondPersonOverrides[msg] then return secondPersonOverrides[msg] end

	msg = msg:gsub("([,%.]+)%s*([Ii]) ([Tt])([Hh][Ii][Nn][Kk])(%.*)$", function(punct, i, t, _, dots)
		local caps = t == "T"
		return punct .. " " .. (caps and "PROBABLY" or (punct:find("%.") and "Probably" or "probably")) .. dots
	end)
	msg = msg:gsub("%f[%a]([Ii])(%s+)([Ww])([Aa])([Ss])%f[%A]", function(i, s, w, a)
		local caps = w == "W" and a == "A"
		return i .. s .. (caps and "WERE" or (w == "W" and "Were" or "were"))
	end)
	msg = msg:gsub("%f[%a]([Ww])([Aa])([Ss])(%s+)I%f[%A]", function(w, a, _, s)
		local caps = w == "W" and a == "A"
		return (caps and "WERE" or (w == "W" and "Were" or "were")) .. s .. "I"
	end)

	return (msg:gsub("()([%a']+)", function(pos, word)
		local rep = secondPerson[word:lower()]
		if not rep then return word end

		local caps = #word > 1 and word == word:upper() and word ~= word:lower()
		if word == "I" then
			local after = msg:sub(pos + 1):match("^%s+(%a+)")
			caps = after and #after > 1 and after == after:upper() or false
		end

		if caps then return rep:upper() end
		if isSentenceStart(msg:sub(1, pos - 1)) then
			return rep:sub(1, 1):upper() .. rep:sub(2)
		end
		return rep
	end))
end

function hg.FurrifyPhrase(msg)
	local iter = utf8.codes(msg)
	local len = 0
	local chars = {}

	for i, code in iter do
		len = len + 1
		chars[len] = utf8.char(code)
	end

	-- local lastpos = 0
	-- while lastpos != -1 do
	--     local newpos = string.find(msg, "[rR]", lastpos)

	-- end


	--i нельзя менять
	for i = #chars, 1, -1 do
		if repeating[chars[i]] and math.random(2) == 1 then
			for i2 = 1, math.random(3) do
				table.insert(chars, i, chars[i])
			end
		elseif translateSymbol[chars[i]] and math.random(2) == 1 then
			chars[i] = translateSymbol[chars[i]]
		end
	end--legendary

	msg = table.concat(chars)

	if math.random(4) == 1 then
		msg = msg..hg.fur[math.random(#hg.fur)]
	end

	return msg
end

if CLIENT then
	local hg_old_notificate = ConVarExists("hg_old_notificate") and GetConVar("hg_old_notificate") or CreateConVar("hg_old_notificate",0,{FCVAR_USERINFO,FCVAR_ARCHIVE},"Toggle old notifications (chatprints)",0,1)
	local hg_newthoughts = ConVarExists("hg_newthoughts") and GetConVar("hg_newthoughts") or CreateClientConVar("hg_newthoughts","1",true,true,"Enable new third-person thoughts (You feel...)",0,1)
	local hg_newthoughts_look = ConVarExists("hg_newthoughts_look") and GetConVar("hg_newthoughts_look") or CreateClientConVar("hg_newthoughts_look","1",true,false,"New thoughts look",0,1)

	surface.CreateFont("BerserkFont", {
		font = "Who asks Satan",
		size = ScreenScale(25),
		extended = true,
		weight = 400,
		antialias = true,
	})

	surface.CreateFont("HuyFont", {
		font = "BudgetLabel",
		extended = true,
		size = ScreenScale(9),
		weight = 0,
		blursize = 0,
		scanlines = 0,
		antialias = true,
		strikeout = false,
		shadow = false,
		outline = false,
	})

	surface.CreateFont("SmallHuyFont", {
		font = "BudgetLabel",
		extended = true,
		size = ScreenScale(7),
		weight = 0,
		blursize = 0,
		scanlines = 0,
		antialias = true,
		strikeout = false,
		shadow = false,
		outline = false,
	})

	surface.CreateFont("hg_thought", {
		font = "Arial",
		size = 30,
		weight = 400,
		antialias = true,
		additive = true,
	})

	hg.notifications = hg.notifications or {}
	hg.notificationFont = "HuyFont"
	local hintBarMat = Material("misc/hint_bar.png")

	hook.Add("Player_Death","removeNotifications",function(ply)
		if ply != lply then return end

		//hg.currentNotification = nil
		hg.notifications = {}
		hg.thoughtPrevA = {}
	end)

	hook.Add("Player Spawn","removeNotificationsa",function(ply)
		if ply != lply then return end

		hg.currentNotification = nil
		hg.notifications = {}
		hg.thoughtPrevA = {}
	end)

	hook.Add("HG_OnOtrub","removeNotificationsb",function(ply)
		if ply != lply then return end

		//hg.currentNotification = nil
		hg.notifications = {}
		hg.thoughtPrevA = {}
	end)

	local defaultShowTimer = 3

	local function CreateNotification(msg, showTimer, clr)
		lply = IsValid(lply) and lply or LocalPlayer()
		if not IsValid(lply) then return end

		if hg_newthoughts:GetBool() then msg = hg.ThirdPersonThought(msg) end

		if hg_furcity:GetBool() or lply.PlayerClassName == "furry" then
			msg = hg.FurrifyPhrase(msg)
		end

		if lply:IsBerserk() then
			return
		end

		table.insert(hg.notifications, {msg, (showTimer or defaultShowTimer), clr or Color(255, 255, 255, 255)})
	end

	local function CreateNotificationBerserk(msg, showTimer, clr)
		lply = IsValid(lply) and lply or LocalPlayer()
		if not IsValid(lply) then return end

		if hg_newthoughts:GetBool() then msg = hg.ThirdPersonThought(msg) end

		if hg_furcity:GetBool() or lply.PlayerClassName == "furry" then
			msg = hg.FurrifyPhrase(msg) -- uhhhh... hate to break it to you but-
		end

		local tbl = hg.currentNotification

		local clr = tbl and tbl[4] and IsColor(tbl[4]) and tbl[4] or Color(255, 255, 255, 255)
		if tbl and clr and tbl[1] then
			chat.AddText(Color(clr.r, clr.g, clr.b, 255), (last_message or tbl[1]).."\n")
		end

		hg.currentNotification = nil
		hg.notifications = {}

		table.insert(hg.notifications, {msg, (showTimer or defaultShowTimer), clr or Color(255, 255, 255, 255)})
	end

	local PLAYER = FindMetaTable("Player")

	function PLAYER:Notify(...)
		return CreateNotification(...)
	end

	function PLAYER:NotifyBerserk(...)
		return CreateNotificationBerserk(...)
	end

	net.Receive("HGNotificate",function()
		local msg = net.ReadString()
		local clr = net.ReadColor()

		if msg == "" then return end

		CreateNotification(msg, showtime, clr)
	end)

	net.Receive("HGNotificateBerserk",function()
		local msg = net.ReadString()
		local clr = net.ReadColor()

		if msg == "" then return end

		CreateNotificationBerserk(msg, showtime, clr)
	end)

	hg.CreateNotification = CreateNotification
	hg.CreateNotificationBerserk = CreateNotificationBerserk
	local colred = Color(255,0,0)

	local time_spent = CurTime()
	local coloruse = Color(255,255,255,255)
	local thoughtHoldTime = 2.5
	local function NotificationsThink()
		//if hg.currentNotification or #hg.notifications == 0 then return end
		if #hg.notifications == 0 then return end
		if !lply:Alive() then hg.notifications = {} return end
		if lply.organism and lply.organism.otrub then return end

		local cur = hg.currentNotification
		if cur then
			if not hg_newthoughts_look:GetBool() or lply:IsBerserk() then return end

			local c = IsColor(cur[4]) and cur[4] or color_white
			chat.AddText(Color(c.r, c.g, c.b, 255), cur[1] .. "\n")

			hg.thoughtPrevA = hg.thoughtPrevA or {}
			hg.thoughtPrevA[cur[1]] = {a = 255, r = c.r, g = c.g, b = c.b, hold = CurTime() + thoughtHoldTime}
			hg.currentNotification = nil
		end

		local tbl = hg.notifications[1]

		if tbl and istable(tbl) and not table.IsEmpty(tbl) then
			/*if hg.currentNotification then
				local tbl2 = hg.currentNotification

				local clr = tbl2 and tbl2[4] and IsColor(tbl2[4]) and tbl2[4] or Color(255, 255, 255, 255)
				if tbl2 and clr and tbl2[1] then
					chat.AddText(Color(coloruse.r, coloruse.g, coloruse.b, 255), (last_message or tbl2[1]).."\n")
				end

				hg.currentNotification = nil
			end*/

			local prev = hg.thoughtPrevA and hg.thoughtPrevA[tbl[1]]
			hg.currentNotification = {tbl[1], time_spent, tbl[2], tbl[3], skipType = hg_newthoughts_look:GetBool() and prev and prev.a > 1 or nil}

			table.remove(hg.notifications,1)
		end--показываем только одну нотификацию за раз (остальные держим в уме....)
	end

	local colBrown = Color(40,40,40)
	local ColorNotification = Color(48,4,4,0)
	local maxtimefade = 1
	local oldclick = 0

	sound.Add({
		name = "peepsnd",
		channel = CHAN_AUTO,
		volume = 0.5,
		level = 30,
		pitch = {150, 150},
		sound = "snd_jack_peep.wav"
	})

	local last_message
	local last_time

	local vector_one = Vector( 1, 1, 0)

	local bluewhite = Color(187, 187, 255)

	local function NotificationsDraw()
		time_spent = CurTime()
		lply = LocalPlayer()
		local org = lply.organism
		if not org or not org.pain or not org.brain then return end
		//if org.otrub and !last_message then return end

		//if hg_old_notificate:GetBool() then return end
		local tbl = hg.currentNotification

		if tbl and istable(tbl) and not table.IsEmpty(tbl) then
			local msg, time, timeshow, clr = tbl[1], tbl[2], tbl[3], tbl[4]

			local mul = ((org.brain > 0.1 or org.pulse < 50) and 3 or 1)// * (org.fear > 0 and math.max(1 - org.fear, 0.6) or 1)
			local time_one_symbol = 0.06 * mul//(lply.organism and lply.organism.fear >= 0.5 and 0.5 or 1)
			local time_to_read = (utf8.len(msg) * time_one_symbol)
			local part = tbl.skipType and 1 or math.min(1 - (time + time_to_read - time_spent) / time_to_read, 1)

			if part >= 1 and not tbl[5] then tbl[5] = time_spent end
			local holdEnd = (tbl[5] or (time + time_to_read)) + 2.5 + (timeshow or 0)
			local fadeEnd = holdEnd + 1

			if time_spent < fadeEnd then
				local part2 = math.Clamp((fadeEnd - time_spent) / 1, 0, 1)

				local click = math.ceil(part * utf8.len(msg))

				if not last_message and utf8.len(msg) != click and utf8.sub(utf8.force(msg), click, click) == "." then
					tbl[2] = tbl[2] + FrameTime() / 1.5
				end

				if tbl.skipType then
					oldclick = click
				elseif click != oldclick and not last_message then
					sound.Play("peepsnd", render.GetViewSetup().origin - vector_up * 10)
					//surface.PlaySound("peepsnd")
					oldclick = click
				end

				local txt = utf8.sub(utf8.force(msg), 1, click)

				coloruse.r = clr.r
				coloruse.g = math.min(math.Clamp(((90 - org.pain) / 90) * 255, 0, 255), clr.g)
				coloruse.b = math.min(math.Clamp(((90 - org.pain) / 90) * 255, 0, 255), clr.g)

				if (org.otrub or !lply:Alive()) then
					if not last_message then
						txt = utf8.sub(txt, utf8.len(txt), utf8.len(txt)) == utf8.force(" ") and utf8.sub(txt, 1, utf8.len(txt) - 1) or txt
						last_message = txt..(click != utf8.len(msg) and "-" or "")
						last_time = time_spent
						tbl[4] = Color(coloruse.r, coloruse.g, coloruse.b, 255)
					end
				else
					last_message = nil
					last_time = nil
				end

				local font = hg.notificationFont

				surface.SetFont(font)
				local txtw, txth = surface.GetTextSize(last_message or txt)

				local col = coloruse
				col.a = 255 * (last_time and (last_time + 2 - time_spent) or part2)
				colBrown.a = 255 * (last_time and (last_time + 2 - time_spent) or part2)

				if hg.underberserk2 then
					local scale = 1

					scale = (1 + ((hg.berserkIntensity or 0) / 4))

					local rand = org.berserk * 2 * (col.a / 255)

					local x, y = ScrW() / 2 + math.Rand(-rand, rand), ScrH() - ScrH() / 6 + math.Rand(-rand, rand)

					local m = Matrix()
					m:Translate( Vector( x, y, 0 ) )
					m:Scale( vector_one * ( scale or 3) )
					m:Translate( Vector( -txtw / 2, 0, 0 ) )

					col.r = col.r + math.min(1, hg.berserkIntensity) * 255
					col.g = col.g - math.min(1, hg.berserkIntensity) * 200
					col.b = col.b - math.min(1, hg.berserkIntensity) * 200

					render.PushFilterMag( TEXFILTER.ANISOTROPIC )

					cam.PushModelMatrix( m, true )
					DisableClipping(true)
						local col2
						for i = 1, 40 do // erm maybe 40 is too much? idk i don't care :3 :3 :3
							col2 = HSVToColor(350 + (math.sin(SysTime() + i / 50) * 10 * hg.berserkIntensity), 0.8, 0.9)
							local posX = -math.sin(RealTime() * 7) * i / 2 * hg.berserkIntensity
							local posY = -math.cos(RealTime() * 7) * i / 2 * hg.berserkIntensity
							draw.SimpleText(last_message or txt, font, posX, posY, ColorAlpha(col2, col.a - i * 5), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
						end

						draw.GlowingText(last_message or txt, font, 0, 0, ColorAlpha(col2, col.a), ColorAlpha(col2, math.min(col.a, 50)), ColorAlpha(col2, math.min(col.a, 10)), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
						-- draw.SimpleTextOutlined(last_message or txt, font, 0, 0, ColorAlpha(col, col.a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, colBrown)
					DisableClipping(false)
					cam.PopModelMatrix()

					render.PopFilterMag()
				elseif lply.PlayerClassName == "furry" then
					local x, y = ScrW() / 2 - txtw / 2 + math.Rand(0, org.pain > 10 and org.pain / 10 or 0) + math.Rand(0, (255 - clr.g) / 255 * 2), ScrH() - ScrH() / 6 + math.Rand(0, org.pain > 10 and org.pain / 10 or 0) + math.Rand(0, (255 - clr.g) / 255 * 2)

					draw.SimpleText(last_message or txt, "ZB_ProotOSMedium", x + 2, y + 2, ColorAlpha(color_black, col.a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					draw.SimpleText(last_message or txt, "ZB_ProotOSMedium", x, y, ColorAlpha(bluewhite, col.a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				else
					if hg_newthoughts_look:GetBool() then
					surface.SetFont("hg_thought")
					local txtw, txth = surface.GetTextSize(last_message or txt)

					local fadeIn = tbl.skipType and 1 or math.Clamp((time_spent - time) / 0.4, 0, 1)
					local rows = {{txt = (last_message or txt), w = txtw, c = Color(col.r, col.g, col.b, col.a * fadeIn)}}

					hg.thoughtPrevA = hg.thoughtPrevA or {}
					hg.thoughtPrevA[tbl[1]] = nil
					local seen = {[tbl[1]] = true}
					local fadeSpeed = FrameTime() * 400

					for i = 1, math.min(3, #hg.notifications) do
						local q = hg.notifications[i]
						if q and q[1] and not seen[q[1]] then
							seen[q[1]] = true
							local qc = q[3] or color_white
							local e = hg.thoughtPrevA[q[1]] or {a = 0}
							e.a = math.Approach(e.a, 150, fadeSpeed)
							e.r, e.g, e.b = qc.r, qc.g, qc.b
							hg.thoughtPrevA[q[1]] = e
							if e.a > 1 then
								local qw = surface.GetTextSize(q[1])
								rows[#rows + 1] = {txt = q[1], w = qw, c = Color(e.r, e.g, e.b, e.a)}
							end
						end
					end

					local deadKeys = nil
					for m, e in pairs(hg.thoughtPrevA) do
						if not seen[m] then
							if not e.hold or e.hold < time_spent then
								e.a = math.Approach(e.a, 0, fadeSpeed)
							end
							if e.a <= 1 then
								deadKeys = deadKeys or {}
								deadKeys[#deadKeys + 1] = m
							else
								local qw = surface.GetTextSize(m)
								rows[#rows + 1] = {txt = m, w = qw, c = Color(e.r, e.g, e.b, e.a)}
							end
						end
					end
					if deadKeys then
						for _, m in ipairs(deadKeys) do hg.thoughtPrevA[m] = nil end
					end

					local barH = 68
					local baseY = ScrH() - ScrH() / 8

					for i, row in ipairs(rows) do
						local barW = math.Clamp(row.w + 200, 560, ScrW() - 100)
						local x, y = ScrW() / 2, baseY - (i - 1) * (barH + 8)

						surface.SetDrawColor(255, 255, 255, row.c.a)
						surface.SetMaterial(hintBarMat)
						surface.DrawTexturedRect(x - barW / 2, y - barH / 2, barW, barH)

						draw.SimpleText(row.txt, "hg_thought", x, y, row.c, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					end
					else
						local x, y = ScrW() / 2 - txtw / 2 + math.Rand(0, org.pain > 10 and org.pain / 10 or 0) + math.Rand(0, (255 - clr.g) / 255 * 2), ScrH() - ScrH() / 6 + math.Rand(0, org.pain > 10 and org.pain / 10 or 0) + math.Rand(0, (255 - clr.g) / 255 * 2)

						draw.SimpleTextOutlined(last_message or txt, font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1.5, colBrown)
					end
				end
			else
				local tbl = hg.currentNotification

				local clr = tbl and tbl[4] and IsColor(tbl[4]) and tbl[4] or Color(255, 255, 255, 255)
				if tbl and clr and tbl[1] then
					//MsgC(Color(clr.r, clr.g, clr.b, 255), (last_message or tbl[1]).."\n")
					chat.AddText(Color(clr.r, clr.g, clr.b, 255), (last_message or tbl[1]).."\n")
				end

				last_message = nil
				last_time = nil

				hg.currentNotification = nil
			end
		end
	end

	hook.Add("DrawOverlay", "HGNotificationsThink", NotificationsDraw)
	hook.Add("Think", "HGNotificationsThink", NotificationsThink)
else
	concommand.Add("hg_notify", function(ply, cmd, args)
		if not ply:IsAdmin() then return end
		for i, ply in pairs(player.GetListByName(args[1])) do
			//(ply, msg, delay, msgKey, showTime, func, clr)
			ply:Notify(args[2], 6, nil, 0, nil, Color(args[3] or 255, args[4] or 255, args[5] or 255))
		end
	end)
end