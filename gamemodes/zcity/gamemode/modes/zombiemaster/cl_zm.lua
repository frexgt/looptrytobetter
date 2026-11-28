-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\zombiemaster\\cl_zm.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local TRACE_DIST = 8000
local NOTIFY_TIME = 1.8

local function CreateFonts()
	surface.CreateFont("ZM_Points", {font = "Manrope", size = ScreenScaleH(17), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZM_Label", {font = "Manrope", size = ScreenScaleH(5.5), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZM_Item", {font = "Manrope", size = ScreenScaleH(7.5), weight = 700, extended = true, antialias = true})
	surface.CreateFont("ZM_Small", {font = "Manrope", size = ScreenScaleH(6.5), weight = 700, extended = true, antialias = true})
	surface.CreateFont("ZM_Timer", {font = "Manrope", size = ScreenScaleH(14), weight = 800, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "ZM_Fonts", CreateFonts)

local colAmber = Color(255, 205, 70)
local colMaster = Color(150, 175, 120)
local colPanel = Color(12, 12, 14, 220)
local colShadow = Color(0, 0, 0, 160)
local colInk = Color(16, 16, 16)

local doorClasses = {prop_door_rotating = true, func_door = true, func_door_rotating = true}

local selected = 1
local cursorOn = false
local buttons = {}
local notice, noticeAt, noticeX, noticeY = nil, 0, 0, 0
local lastActionX, lastActionY = 0, 0
local keyState = {}

local function Active()
	local rnd = CurrentRound and CurrentRound()
	return rnd and rnd.name == "zm"
end

local function IsMaster()
	local ply = LocalPlayer()
	return Active() and IsValid(ply) and ply:GetNWBool("zmMaster", false)
end

local function IsGhost()
	return IsMaster() and not LocalPlayer():Alive()
end

local function IsPossessed()
	return IsMaster() and LocalPlayer():Alive() and LocalPlayer():GetNWBool("zmPossessed", false)
end

local function SendCommand(kind)
	lastActionX, lastActionY = ScrW() / 2, ScrH() / 2
	net.Start("zm_command")
	net.WriteUInt(kind, 2)
	net.SendToServer()
end

local function SlotKey(i)
	return i == 10 and KEY_0 or KEY_1 + i - 1
end

local function Tools()
	return MODE.Tools and MODE.Tools() or {}
end

local function AimTrace(dir)
	return util.TraceLine({
		start = EyePos(),
		endpos = EyePos() + dir * TRACE_DIST,
		mask = MASK_SHOT,
		filter = LocalPlayer(),
	})
end

local function CursorDir()
	if cursorOn then
		local mx, my = input.GetCursorPos()
		return util.AimVector(EyeAngles(), LocalPlayer():GetFOV(), mx, my, ScrW(), ScrH())
	end
	return EyeAngles():Forward()
end

local function ValidTarget(tool, ent)
	if not IsValid(ent) then return false end
	local zombie = (ent:IsNPC() or ent:IsNextBot()) and ent:Health() > 0
	if tool.target == "zombie" then return zombie end
	if tool.target == "sleep" then return zombie or ent:GetNWBool("zmSleeper", false) end
	if tool.target == "door" then return doorClasses[ent:GetClass()] == true end
	return false
end

local function UseTool(dir)
	local tool = Tools()[selected]
	if not tool then return end
	local tr = AimTrace(dir)

	if cursorOn then
		lastActionX, lastActionY = input.GetCursorPos()
	else
		lastActionX, lastActionY = ScrW() / 2, ScrH() / 2
	end

	if tool.kind == "spawn" then
		if not tr.Hit then return end
		net.Start("zm_spawn")
		net.WriteUInt(tool.index, 4)
		net.WriteVector(tr.HitPos)
		net.SendToServer()
		return
	end

	net.Start("zm_ability")
	net.WriteString(tool.id)
	net.WriteVector(tr.HitPos)
	net.WriteEntity(IsValid(tr.Entity) and tr.Entity or NULL)
	net.SendToServer()
end

net.Receive("zm_notify", function()
	notice = net.ReadString()
	noticeAt = CurTime()
	noticeX, noticeY = lastActionX, lastActionY
	surface.PlaySound("buttons/button10.wav")
end)

net.Receive("zm_start", function()
	zb.RemoveFade()
	selected = 1
	surface.PlaySound("infection/zomb/echo2.MP3")
end)

net.Receive("zm_guard", function()
	surface.PlaySound("snd_jack_hmcd_heli2.mp3")
end)

net.Receive("zm_end", function()
	local survivorsWon = net.ReadBool()
	local master = net.ReadEntity()
	local rescued = net.ReadUInt(7)
	for i = 1, rescued do net.ReadEntity() end

	if cursorOn then
		cursorOn = false
		gui.EnableScreenClicker(false)
	end

	local title
	if survivorsWon then
		title = rescued > 0 and (rescued == 1 and "1 survivor was evacuated." or rescued .. " survivors were evacuated.") or "The Zombie Master is gone."
	else
		local name = IsValid(master) and master:GetPlayerName() or ""
		if name == "" and IsValid(master) then name = master:Nick() end
		title = name ~= "" and (name .. " left nobody alive.") or "Nobody made it out."
	end
	zb.OpenEndScreen({title = title})
end)

local function KeyPressed(key)
	local down = input.IsKeyDown(key) and not vgui.GetKeyboardFocus() and not gui.IsGameUIVisible()
	local was = keyState[key]
	keyState[key] = down
	return down and not was
end

hook.Add("Think", "ZM_MasterInput", function()
	local ghost = IsGhost()
	local want = ghost and input.IsMouseDown(MOUSE_RIGHT) and not gui.IsGameUIVisible()

	if want ~= cursorOn then
		cursorOn = want
		gui.EnableScreenClicker(want)
	end

	if IsPossessed() then
		if KeyPressed(KEY_K) then SendCommand(1) end
		if KeyPressed(KEY_N) then SendCommand(3) end
		return
	end
	if not ghost then return end

	local count = #Tools()
	for i = 1, math.min(count, 10) do
		if KeyPressed(SlotKey(i)) then
			selected = i
			surface.PlaySound("buttons/lightswitch2.wav")
		end
	end
end)

hook.Add("PlayerBindPress", "ZM_MasterClick", function(ply, bind, pressed)
	if IsPossessed() then
		if string.find(bind, "+attack2", 1, true) then
			if pressed then SendCommand(2) end
			return true
		end
		return
	end
	if not IsGhost() then return end
	if string.find(bind, "+attack2", 1, true) then return true end
	if string.find(bind, "+attack", 1, true) then
		if pressed then UseTool(EyeAngles():Forward()) end
		return true
	end
	if string.find(bind, "+reload", 1, true) then return true end
end)

hook.Add("GUIMousePressed", "ZM_MasterCursor", function(code, dir)
	if not IsGhost() or not cursorOn or code ~= MOUSE_LEFT then return end

	local mx, my = input.GetCursorPos()
	for i, rect in pairs(buttons) do
		if mx >= rect[1] and my >= rect[2] and mx < rect[1] + rect[3] and my < rect[2] + rect[4] then
			selected = i
			surface.PlaySound("buttons/lightswitch2.wav")
			return
		end
	end

	UseTool(dir)
end)

hook.Add("PreDrawHalos", "ZM_MasterHalos", function()
	if not IsMaster() then return end
	local zombies, people, marked, sleepers = {}, {}, {}, {}

	local undead = ents.FindByClass("npc_*")
	table.Add(undead, ents.FindByClass("terminator_nextbot_zambie*"))
	for _, ent in ipairs(undead) do
		if ent:Health() > 0 then
			if ent:GetNWBool("zmGrenade", false) or ent:GetNWBool("zmPossessing", false) then marked[#marked + 1] = ent else zombies[#zombies + 1] = ent end
		end
	end
	for _, ent in ipairs(ents.FindByClass("prop_*")) do
		if ent:GetNWBool("zmBox", false) or ent:GetNWBool("zmTrap", false) then marked[#marked + 1] = ent end
		if ent:GetNWBool("zmSleeper", false) then sleepers[#sleepers + 1] = ent end
	end
	for _, ent in ipairs(ents.FindByClass("func_door*")) do
		if ent:GetNWBool("zmTrap", false) then marked[#marked + 1] = ent end
	end
	for _, ply in player.Iterator() do
		if ply:Alive() and ply ~= LocalPlayer() then
			local body = hg.GetCurrentCharacter and hg.GetCurrentCharacter(ply) or ply
			people[#people + 1] = IsValid(body) and body or ply
		end
	end

	halo.Add(zombies, colMaster, 1, 1, 1, true, true)
	halo.Add(sleepers, Color(120, 120, 120), 1, 1, 1, true, true)
	halo.Add(marked, colAmber, 1, 1, 1, true, true)
	halo.Add(people, color_white, 1, 1, 1, true, true)
end)

local NPC_MINS, NPC_MAXS = Vector(-16, -16, 0), Vector(16, 16, 72)
local CRATE_MINS, CRATE_MAXS = Vector(-20, -20, 0), Vector(20, 20, 40)

hook.Add("PostDrawTranslucentRenderables", "ZM_MasterPreview", function(depth, sky, sky3d)
	if sky or sky3d or not IsGhost() then return end
	local tool = Tools()[selected]
	if not tool then return end

	local tr = AimTrace(CursorDir())
	local afford = LocalPlayer():GetNWInt("zmPoints", 0) >= tool.cost
	local col = afford and color_white or colAmber

	if tool.target == "ground" then
		if not tr.Hit then return end
		local big = tool.id == "box"
		render.DrawWireframeBox(tr.HitPos, angle_zero, big and CRATE_MINS or NPC_MINS, big and CRATE_MAXS or NPC_MAXS, col, false)
		return
	end

	local ent = tr.Entity
	if ValidTarget(tool, ent) then
		render.DrawWireframeBox(ent:GetPos(), ent:GetAngles(), ent:OBBMins(), ent:OBBMaxs(), col, false)
	end
end)

local function Shadowed(text, font, x, y, col, ax, ay)
	colShadow.a = col.a * 0.6
	draw.SimpleText(text, font, x + 1, y + 1, colShadow, ax, ay)
	draw.SimpleText(text, font, x, y, col, ax, ay)
end

local function Keycap(key, label, x, y)
	surface.SetFont("ZM_Label")
	local kw, kh = surface.GetTextSize(key)
	local pad = ScreenScaleH(2.5)
	local bw, bh = kw + pad * 2, kh + pad
	draw.RoundedBox(3, x, y, bw, bh, Color(255, 255, 255, 40))
	draw.SimpleText(key, "ZM_Label", x + bw / 2, y + bh / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	local lw = surface.GetTextSize(label)
	draw.SimpleText(label, "ZM_Label", x + bw + pad, y + bh / 2, Color(255, 255, 255, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	return bw + pad + lw + ScreenScaleH(6)
end

local function CostText(tool)
	if tool.cost <= 0 then return tool.id == "kill" and "REFUND" or "FREE" end
	return tool.cost .. " PTS"
end

local DESCRIPTIONS = {
	Shambler = "Slow and tough. The backbone of the horde.",
	Runner = "Fast and fragile. Closes the distance in seconds.",
	Zombine = "Armored and hits hard.",
	Poison = "Very tough. Throws headcrabs.",
	Boomer = "Swollen and slow. Bursts when it gets close.",
	Reanimator = "Brings fallen zombies back to their feet.",
	kill = "Remove your zombie and get its cost back.",
	possess = "Four seconds of convulsions, then the body is yours.",
	sleep = "Drop a zombie asleep. Click the body again to wake it.",
	grenade = "Goes off when a human gets close, or when it dies.",
	trap = "The door slams and locks when a human walks through.",
	box = "Looks like loot. A legless zombie crawls out.",
}

local SEGMENT = 25
local slotLift = {}
local cardPoly = {{}, {}, {}, {}}

local function Card(x, y, w, h, slant, col)
	cardPoly[1].x, cardPoly[1].y = x + slant, y
	cardPoly[2].x, cardPoly[2].y = x + w, y
	cardPoly[3].x, cardPoly[3].y = x + w - slant, y + h
	cardPoly[4].x, cardPoly[4].y = x, y + h
	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawPoly(cardPoly)
end

local function Fit(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return text end
	while #text > 1 and surface.GetTextSize(text .. "...") > maxW do
		text = string.sub(text, 1, -2)
	end
	return text .. "..."
end

local function ShortName(name, font, maxW)
	local upper = string.upper(name)
	surface.SetFont(font)
	if surface.GetTextSize(upper) <= maxW then return upper end
	return Fit(string.upper(string.Explode(" ", name)[1]), font, maxW)
end

local function DrawBiomass(x, y, w, h, points, cap, cost)
	local segments = math.max(math.ceil(cap / SEGMENT), 1)
	local gap = math.max(ScreenScaleH(1), 2)
	local segW = (w - gap * (segments - 1)) / segments
	local spendFrom = math.max(points - cost, 0)

	for k = 0, segments - 1 do
		local sx = x + k * (segW + gap)
		local lo = k * SEGMENT
		local fill = math.Clamp((points - lo) / SEGMENT, 0, 1)
		local spend = math.Clamp((points - math.max(spendFrom, lo)) / SEGMENT, 0, 1)

		surface.SetDrawColor(255, 255, 255, 28)
		surface.DrawRect(sx, y, segW, h)

		if fill > 0 then
			surface.SetDrawColor(235, 235, 235, 230)
			surface.DrawRect(sx, y, segW * fill, h)
		end

		if cost > 0 and spend > 0 and points >= cost then
			local from = math.Clamp((math.max(spendFrom, lo) - lo) / SEGMENT, 0, 1)
			surface.SetDrawColor(colAmber)
			surface.DrawRect(sx + segW * from, y, segW * (fill - from), h)
		end
	end
end

local function DrawMasterHud()
	local w, h = ScrW(), ScrH()
	local ply = LocalPlayer()
	local points = ply:GetNWInt("zmPoints", 0)
	local cap = math.max(ply:GetNWInt("zmCap", MODE.BaseCap or 300), 1)
	local count = ply:GetNWInt("zmCount", 0)
	local tools = Tools()
	local tool = tools[selected] or tools[1]
	if not tool then return end

	local cw, ch = ScreenScaleH(40), ScreenScaleH(34)
	local gap, groupGap = ScreenScaleH(3), ScreenScaleH(12)
	local slant = ScreenScaleH(5)
	local pad = ScreenScaleH(4)
	local spawnCount = #(MODE.ZombieTypes or {})
	local total = #tools * cw + (#tools - 1) * gap + groupGap
	local x0 = math.floor((w - total) / 2)
	local y0 = h - ScreenScaleH(24) - ch
	local mx, my = input.GetCursorPos()

	local labelY = y0 - ScreenScaleH(15)
	local barY = labelY - ScreenScaleH(7)
	local barH = math.max(ScreenScaleH(2.5), 4)
	local rowY = barY - ScreenScaleH(4)

	surface.SetFont("ZM_Points")
	local pw, ph = surface.GetTextSize(points)
	Shadowed(points, "ZM_Points", x0, rowY, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	Shadowed("/ " .. cap .. "  BIOMASS", "ZM_Label", x0 + pw + ScreenScaleH(4), rowY - ScreenScaleH(3), Color(255, 255, 255, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	Shadowed(count .. " ZOMBIES", "ZM_Label", x0 + total, rowY - ScreenScaleH(3), Color(255, 255, 255, 140), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)

	local desc = DESCRIPTIONS[tool.id or tool.name] or ""
	local descW = total - pw - ScreenScaleH(170)
	if descW > ScreenScaleH(60) then
		Shadowed(Fit(string.upper(tool.name) .. "   ·   " .. desc, "ZM_Small", descW), "ZM_Small", x0 + total / 2 + ScreenScaleH(10), rowY - ScreenScaleH(3), Color(255, 255, 255, 210), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end

	DrawBiomass(x0, barY, total, barH, points, cap, tool.cost)

	Shadowed("SPAWN", "ZM_Label", x0 + slant, labelY, Color(255, 255, 255, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	Shadowed("ABILITIES", "ZM_Label", x0 + spawnCount * (cw + gap) + groupGap + slant, labelY, Color(255, 255, 255, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	buttons = {}
	local x = x0
	for i, t in ipairs(tools) do
		if i == spawnCount + 1 then x = x + groupGap end

		local active = i == selected
		local afford = points >= t.cost
		local hover = cursorOn and mx >= x and my >= y0 - ScreenScaleH(8) and mx < x + cw and my < y0 + ch
		slotLift[i] = Lerp(math.min(FrameTime() * 14, 1), slotLift[i] or 0, active and 1 or (hover and 0.45 or 0))
		local cy = y0 - slotLift[i] * ScreenScaleH(7)
		buttons[i] = {x, cy, cw, ch}

		Card(x + 2, cy + 2, cw, ch, slant, Color(0, 0, 0, 120))
		Card(x, cy, cw, ch, slant, active and Color(240, 240, 240, 245) or colPanel)

		if not active then
			local accent = i <= spawnCount and colMaster or Color(220, 220, 220)
			surface.SetDrawColor(accent.r, accent.g, accent.b, afford and 230 or 50)
			surface.DrawRect(x, cy + ch - 2, cw - slant, 2)
		end

		local fg = active and colInk or Color(255, 255, 255, afford and 230 or 80)
		local key = i == 10 and "0" or tostring(i)
		draw.SimpleText(key, "ZM_Label", x + slant + pad, cy + pad, active and Color(16, 16, 16, 140) or Color(255, 255, 255, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(t.cost > 0 and tostring(t.cost) or "+", "ZM_Label", x + cw - pad, cy + pad, afford and fg or colAmber, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
		draw.SimpleText(ShortName(t.name, "ZM_Label", cw - slant - pad * 2), "ZM_Label", x + (cw - slant) / 2, cy + ch - pad - 2, fg, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

		x = x + cw + gap
	end

	local ky = h - ScreenScaleH(14)
	local kx = x0
	kx = kx + Keycap("LMB", "Use", kx, ky)
	kx = kx + Keycap("RMB", "Cursor", kx, ky)
	Keycap(#tools >= 10 and "1-0" or ("1-" .. #tools), "Select", kx, ky)
end

local function DrawPossessedHud()
	local w, h = ScrW(), ScrH()
	local m = ScreenScaleH(10)
	local ply = LocalPlayer()
	local cw, ch = ScreenScaleH(150), ScreenScaleH(52)
	local cx, cy = w - m - cw, h - m - ch
	local pad = ScreenScaleH(8)

	surface.SetDrawColor(colPanel)
	surface.DrawRect(cx, cy, cw, ch)
	surface.SetDrawColor(colMaster)
	surface.DrawRect(cx, cy, ScreenScaleH(2), ch)

	draw.SimpleText("IN A BODY", "ZM_Label", cx + pad, cy + pad, Color(255, 255, 255, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(ply:GetNWInt("zmPoints", 0) .. " / " .. ply:GetNWInt("zmCap", 300) .. " PTS", "ZM_Label", cx + cw - pad, cy + pad, Color(255, 255, 255, 120), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

	local frac = math.Clamp(ply:Health() / math.max(ply:GetMaxHealth(), 1), 0, 1)
	local barY = cy + pad + ScreenScaleH(11)
	local barW = cw - pad * 2
	surface.SetDrawColor(255, 255, 255, 30)
	surface.DrawRect(cx + pad, barY, barW, 3)
	surface.SetDrawColor(frac < 0.3 and colAmber or colMaster)
	surface.DrawRect(cx + pad, barY, barW * frac, 3)

	local ky = barY + ScreenScaleH(9)
	local kx = cx + pad
	kx = kx + Keycap("K", "Follow me", kx, ky)
	kx = kx + Keycap("RMB", "Send", kx, ky)
	Keycap("N", "Leave", kx, ky)
end

local function DrawNotice()
	if not notice then return end
	local age = CurTime() - noticeAt
	if age > NOTIFY_TIME then notice = nil return end
	local a = 255 * math.Clamp((NOTIFY_TIME - age) / 0.4, 0, 1)
	Shadowed(notice, "ZM_Small", noticeX, noticeY + ScreenScaleH(12) - age * ScreenScaleH(6), Color(colAmber.r, colAmber.g, colAmber.b, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function DrawTimer()
	local x, y = ScrW() / 2, ScreenScaleH(12)
	local label, left

	if GetGlobalBool("zm_evac_on", false) then
		label = "REACH THE EXTRACTION"
		left = GetGlobalFloat("zm_evac_end", 0) - CurTime()
	else
		label = "NATIONAL GUARD ARRIVES IN"
		left = GetGlobalFloat("zm_guard_at", 0) - CurTime()
	end
	if left < -1 then return end
	left = math.max(left, 0)

	local urgent = GetGlobalBool("zm_evac_on", false) and left < 20
	local pulse = urgent and (0.5 + 0.5 * math.sin(CurTime() * 8)) or 0
	Shadowed(label, "ZM_Label", x, y, Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	Shadowed(string.FormattedTime(left, "%02i:%02i"), "ZM_Timer", x, y + ScreenScaleH(7), urgent and Color(colAmber.r, colAmber.g, colAmber.b, 255 - pulse * 90) or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function DrawEvacMarker()
	if not GetGlobalBool("zm_evac_on", false) then return end
	local pos = GetGlobalVector("zm_evac", vector_origin)
	local screen = (pos + Vector(0, 0, 64)):ToScreen()
	local w, h = ScrW(), ScrH()
	local m = ScreenScaleH(30)
	local x, y = math.Clamp(screen.x, m, w - m), math.Clamp(screen.y, m, h - m)
	if not screen.visible then
		x = screen.x < w / 2 and m or w - m
	end

	local s = ScreenScaleH(5)
	surface.SetDrawColor(255, 255, 255, 230)
	surface.DrawOutlinedRect(x - s, y - s, s * 2, s * 2, 2)
	local dist = math.Round(LocalPlayer():GetPos():Distance(pos) * 0.01905)
	Shadowed("EXTRACTION  " .. dist .. " M", "ZM_Label", x, y + s + ScreenScaleH(3), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local FEAR_SEGMENTS = 10
local fearStates = {{0.85, "PANIC"}, {0.55, "AFRAID"}, {0.25, "UNEASY"}, {0, "CALM"}}
local fearShown, fearAlpha = 0, 0
local gradU = Material("vgui/gradient-u")
local gradD = Material("vgui/gradient-d")
local gradL = Material("vgui/gradient-l")
local gradR = Material("vgui/gradient-r")

local function Heartbeat()
	local ply = LocalPlayer()
	local org = ply.new_organism or ply.organism
	local bpm = org and org.heartbeat or 70
	if bpm <= 0 then return 0 end
	local phase = (CurTime() * bpm / 60) % 1
	return math.max(1 - phase * 4, 0)
end

local function DrawFearVignette(fear, beat)
	local a = math.Clamp((fear - 0.4) / 0.6, 0, 1) * (150 + beat * 70)
	if a <= 1 then return end
	local w, h = ScrW(), ScrH()
	local edge = h * 0.3
	surface.SetDrawColor(0, 0, 0, a)
	surface.SetMaterial(gradU)
	surface.DrawTexturedRect(0, 0, w, edge)
	surface.SetMaterial(gradD)
	surface.DrawTexturedRect(0, h - edge, w, edge)
	surface.SetMaterial(gradL)
	surface.DrawTexturedRect(0, 0, edge, h)
	surface.SetMaterial(gradR)
	surface.DrawTexturedRect(w - edge, 0, edge, h)
end

local function DrawFear()
	local ply = LocalPlayer()
	if not ply:Alive() then
		fearShown, fearAlpha = 0, 0
		return
	end

	local fear = ply:GetNWFloat("zmFear", 0)
	fearShown = Lerp(math.min(FrameTime() * 4, 1), fearShown, fear)
	fearAlpha = Lerp(math.min(FrameTime() * 3, 1), fearAlpha, fear > 0.02 and 1 or 0)
	if fearAlpha < 0.01 then return end

	local beat = Heartbeat() * math.Clamp(fearShown * 1.5, 0, 1)
	DrawFearVignette(fearShown, beat)

	local state = "CALM"
	for _, entry in ipairs(fearStates) do
		if fearShown >= entry[1] then
			state = entry[2]
			break
		end
	end

	local barW = ScreenScaleH(80)
	local barH = math.max(ScreenScaleH(2.5), 4)
	local x, y = ScrW() / 2 - barW / 2, ScreenScaleH(44)
	local gap = math.max(ScreenScaleH(1), 2)
	local segW = (barW - gap * (FEAR_SEGMENTS - 1)) / FEAR_SEGMENTS
	local a = 255 * fearAlpha
	local col = Color(Lerp(fearShown, 255, colAmber.r), Lerp(fearShown, 255, colAmber.g), Lerp(fearShown, 255, colAmber.b), a * (0.75 + beat * 0.25))

	Shadowed("FEAR", "ZM_Label", x, y - ScreenScaleH(2), Color(255, 255, 255, 150 * fearAlpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	Shadowed(state, "ZM_Label", x + barW, y - ScreenScaleH(2), Color(col.r, col.g, col.b, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)

	for k = 0, FEAR_SEGMENTS - 1 do
		local sx = x + k * (segW + gap)
		local fill = math.Clamp(fearShown * FEAR_SEGMENTS - k, 0, 1)
		surface.SetDrawColor(255, 255, 255, 30 * fearAlpha)
		surface.DrawRect(sx, y, segW, barH)
		if fill > 0 then
			local lift = beat * ScreenScaleH(1) * fill
			surface.SetDrawColor(col)
			surface.DrawRect(sx, y - lift, segW * fill, barH + lift)
		end
	end
end

function MODE:RenderScreenspaceEffects()
	local t = CurTime() - (zb.ROUND_START or 0)
	if t > 8.5 then return end
	zb.Intro.Screen(t)
end

function MODE:HUDPaint()
	if zb.ROUND_STATE ~= 1 then return end
	local ply = LocalPlayer()
	local t = CurTime() - (zb.ROUND_START or 0)

	if t < 8.5 and (ply:Alive() or IsMaster()) then
		zb.RemoveFade()
		local master = IsMaster()
		zb.Intro.Draw(t, master and {
			label = "CHS special",
			title = "Zombie Master",
			role = {text = "You are the Zombie Master.", color = colMaster},
			line = "Nobody leaves.",
			rules = "Hold RMB for cursor   ·   LMB use   ·   Kill survivors to raise your limit",
		} or {
			label = "CHS special",
			title = "Zombie Master",
			role = {text = "You are a Survivor.", color = color_white},
			line = "Hold out until the National Guard arrives.",
			rules = math.floor((MODE.GuardTime or 480) / 60) .. " minutes   ·   Then reach the extraction",
		})
	end

	if not IsMaster() then DrawFear() end
	if t > 3 then DrawTimer() end
	DrawEvacMarker()

	if IsPossessed() then
		DrawPossessedHud()
		DrawNotice()
	elseif IsGhost() then
		DrawMasterHud()
		DrawNotice()
	end
end
