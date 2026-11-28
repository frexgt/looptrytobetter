-- "addons\\loop\\lua\\entities\\bomb\\cl_init.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
include("shared.lua")

function BombInSite(pos, site)
	local pts = zb.ClPoints and zb.ClPoints["BOMB_ZONE_" .. (site == 1 and "A" or "B")] or {}

	local vec1
	local vec2

	if #pts >= 2 then
		vec1 = -(-pts[1].pos)
		vec1[3] = vec1[3] - 256
		vec2 = -(-pts[2].pos)
		vec2[3] = vec2[3] + 256
	end

	return (#pts < 2 or pos:WithinAABox(vec1, vec2))
end

local SCREEN_W, SCREEN_H = 460, 640
local SCREEN_SCALE = 0.0085
local SCREEN_SHIFT_X, SCREEN_SHIFT_Y = 6.1, 0.68
local LCD_X, LCD_Y, LCD_W, LCD_H = 55, -88, 430, 80

surface.CreateFont("Bomb3D_LCD", {font = "Manrope", size = 78, weight = 800, extended = true, antialias = true})
surface.CreateFont("Bomb3D_LCDSmall", {font = "Manrope", size = 38, weight = 800, extended = true, antialias = true})
surface.CreateFont("Bomb3D_Key", {font = "Manrope", size = 62, weight = 800, extended = true, antialias = true})
surface.CreateFont("Bomb3D_Text", {font = "Manrope", size = 30, weight = 800, extended = true, antialias = true})

local function CreateHintFont()
	surface.CreateFont("Bomb_Hint", {font = "Manrope", size = ScreenScaleH(7), weight = 600, extended = true, antialias = true})
	surface.CreateFont("Bomb_HoldText", {font = "Manrope", size = ScreenScaleH(9), weight = 800, extended = true, antialias = true})
end
CreateHintFont()
hook.Add("OnScreenSizeChanged", "BombMenuFonts", CreateHintFont)

local offsetAng = Angle(-90, 0, 0)
local offsetVec = Vector(0, 0, 0)

local addDir = Angle(0, 0, 0)
local addDirAdd = Angle(0, 0, 0)

local vecZero, angZero = Vector(0, 0, 0), Angle(0, 0, 0)

ENT.nextbeep = 0
local mat = Material("engine/lightsprite")
local colorRed = Color(255, 40, 40)

local offsetVec1, offsetAng1 = Vector(3, 8.25, 3), Angle(0, -90, 0)

local white = Color(255, 255, 255)
local faint = Color(255, 255, 255, 60)
local green = Color(150, 205, 80)
local amber = Color(235, 175, 80)

if IsValid(modelHuybombb) then
	modelHuybombb:Remove()
	modelHuybombb = nil
end

modelHuybombb = ClientsideModel(ENT.Model)
modelHuybombb:SetNoDraw(true)

function ENT:Draw()
	local view = render.GetViewSetup(true)

	if not IsValid(modelHuybombb) then
		modelHuybombb = ClientsideModel(self.Model)
		modelHuybombb:SetNoDraw(true)
	end

	local pos = view.origin + view.angles:Forward() * 25
	local ang = Angle(view.angles.p, view.angles.y, view.angles.r)

	addDir = Lerp(0.9, angZero, addDir)
	addDirAdd = Lerp(0.2, addDirAdd, addDir)

	local dir = util.AimVector(view.angles, view.fov, gui.MouseX(), gui.MouseY(), ScrW(), ScrH())
	dir = dir:Angle()
	local _, localDir = WorldToLocal(vecZero, dir, vecZero, view.angles)
	localDir[2] = -localDir[2]
	localDir[1] = -localDir[1]
	localDir = localDir / 3
	localDir = localDir + addDirAdd
	ang:Add(localDir)

	local heldPos, heldAng = LocalToWorld(offsetVec, offsetAng, pos, ang)

	self:SetRenderOrigin()
	self:SetRenderAngles()

	if self:GetNetVar("timer") then
		if self.nextbeep < CurTime() and self:GetNetVar("timer") > CurTime() then
			self.nextbeep = CurTime() + math.max((self:GetNetVar("timer") - CurTime()) / self.ExplodeTime, 0.05)
		end
	end

	self.looklerp = Lerp(0.1, self.looklerp or 1, self.islooked and 0 or 1)
	self.desiredpos = LerpVector(self.looklerp, heldPos, self:GetPos())
	self.desiredang = LerpAngle(self.looklerp, heldAng, self:GetAngles())

	modelHuybombb:SetRenderOrigin(self.desiredpos)
	modelHuybombb:SetRenderAngles(self.desiredang)
	modelHuybombb:SetPos(self.desiredpos)
	modelHuybombb:SetAngles(self.desiredang)
	modelHuybombb:SetModelScale(self:GetModelScale())

	self.pos = self.desiredpos
	self.ang = self.desiredang
	modelHuybombb:SetupBones()
	modelHuybombb:DrawModel()

	if IsValid(bombMenu) and bombMenu.bomb == self and IsValid(bombMenu.screen) then
		local spos, sang = LocalToWorld(offsetVec1, offsetAng1, self.pos, self.ang)
		spos = spos + sang:Forward() * SCREEN_SHIFT_X + sang:Right() * SCREEN_SHIFT_Y

		vgui.Start3D2D(spos, sang, SCREEN_SCALE)
			bombMenu.screen:Paint3D2D()
			if bombMenu.DrawLCD then bombMenu.DrawLCD() end
			if bombMenu.DrawCursor then bombMenu.DrawCursor() end
		vgui.End3D2D()
	end

	if self:GetNetVar("timer") and self.nextbeep - 0.05 < CurTime() then
		render.SetMaterial(mat)
		local spritePos = self:GetPos() + self:GetAngles():Up() * 6
		local tr = util.TraceLine({
			start = spritePos,
			endpos = view.origin,
			filter = {self, LocalPlayer()},
			mask = MASK_VISIBLE
		})
		if not tr.Hit then
			render.DrawSprite(spritePos, 10, 10, colorRed)
		end
	end
end

function ENT:Think()
end

function ENT:Initialize()
end

function ENT:OnRemove()
end

local CreateMenu

local function CloseMenu()
	if IsValid(bombMenu) then
		if IsValid(bombMenu.bomb) then bombMenu.bomb.islooked = nil end
		bombMenu:Remove()
	end
	bombMenu = nil
end

local bomb
net.Receive("bomb_look", function()
	if IsValid(bomb) then
		bomb.islooked = false
	end
	bomb = net.ReadEntity()
	bomb = IsValid(bomb) and bomb

	if bomb then
		bomb.islooked = true
	end

	CreateMenu(bomb)
end)

CloseMenu()

local function CloseOnEscape()
	if not IsValid(bombMenu) then return end
	CloseMenu()
	return false
end

hook.Add("OnPauseMenuShow", "BombMenuEscape", CloseOnEscape)
hook.Add("OnShowZCityPause", "BombMenuEscape", CloseOnEscape)

local function ScreenKey(parent, x, y, w, h, label, font, onPress, accent)
	local key = vgui.Create("DPanel", parent)
	key:SetPos(x, y)
	key:SetSize(w, h)
	key:SetMouseInputEnabled(true)
	key.hover = 0
	key.press = 0

	function key:TestHover()
		return false
	end

	function key:Flash()
		self.press = 1
	end

	function key:OnMousePressed(code)
		if code ~= MOUSE_LEFT then return end
		self:Flash()
		onPress()
	end

	function key:Paint(pw, ph)
		self.hover = Lerp(FrameTime() * 16, self.hover, self.Hovered and 1 or 0)
		self.press = math.max(self.press - FrameTime() * 6, 0)
		local t = math.max(self.hover * 0.85, self.press)
		surface.SetDrawColor(255, 255, 255, 18 + 200 * t)
		surface.DrawRect(0, 0, pw, ph)
		surface.SetDrawColor(accent and accent() or Color(255, 255, 255, 70))
		surface.DrawOutlinedRect(0, 0, pw, ph, 2)
		local c = 255 - 240 * t
		draw.SimpleText(isfunction(label) and label() or label, font, pw / 2, ph / 2, Color(c, c, c), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	return key
end

local function HasBit(mask, i)
	return math.floor(mask / 2 ^ (i - 1)) % 2 == 1
end

local function WireRow(parent, x, y, w, h, index, state, target, onPress)
	local row = vgui.Create("DPanel", parent)
	row:SetPos(x, y)
	row:SetSize(w, h)
	row:SetMouseInputEnabled(true)
	row.hover = 0
	row.press = 0

	local wire = BOMB_WIRES[index]

	function row:TestHover()
		return false
	end

	function row:Flash()
		self.press = 1
	end

	function row:IsCut()
		return not state.arming and IsValid(target) and HasBit(target:GetNWInt("wiresCut", 0), index)
	end

	function row:IsDummy()
		return not state.arming and IsValid(target) and HasBit(target:GetNWInt("wireHints", 0), index)
	end

	function row:OnMousePressed(code)
		if code ~= MOUSE_LEFT or self:IsCut() then return end
		self:Flash()
		onPress(index)
	end

	function row:Paint(pw, ph)
		local cut = self:IsCut()
		local selected = state.selected == index
		self.hover = Lerp(FrameTime() * 16, self.hover, (self.Hovered and not cut) and 1 or 0)
		self.press = math.max(self.press - FrameTime() * 6, 0)
		local t = math.max(self.hover * 0.5, self.press)

		surface.SetDrawColor(255, 255, 255, cut and 6 or (12 + 60 * t + (selected and 30 or 0)))
		surface.DrawRect(0, 0, pw, ph)
		surface.SetDrawColor(selected and white or Color(255, 255, 255, cut and 20 or 50))
		surface.DrawOutlinedRect(0, 0, pw, ph, selected and 3 or 2)

		draw.SimpleText(tostring(index), "Bomb3D_Text", 20, ph / 2, Color(255, 255, 255, cut and 60 or 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local wx1, wx2 = 44, pw * 0.62
		local wy = ph / 2
		local thick = 12
		local col = wire.color
		local alpha = cut and 110 or 255

		surface.SetDrawColor(70, 70, 70, alpha)
		surface.DrawRect(wx1 - 6, wy - 12, 12, 24)
		surface.DrawRect(wx2 - 6, wy - 12, 12, 24)

		surface.SetDrawColor(col.r, col.g, col.b, alpha)
		if cut then
			local mid = (wx1 + wx2) / 2
			surface.DrawRect(wx1, wy - thick / 2, mid - wx1 - 14, thick)
			surface.DrawRect(mid + 14, wy - thick / 2, wx2 - mid - 14, thick)
			surface.SetDrawColor(200, 170, 120, alpha)
			surface.DrawRect(mid - 16, wy - 3, 4, 6)
			surface.DrawRect(mid + 12, wy - 3, 4, 6)
		else
			local sag = math.sin(CurTime() * 2 + index) * 2
			surface.DrawRect(wx1, wy - thick / 2 + sag, wx2 - wx1, thick)
			surface.SetDrawColor(255, 255, 255, 50)
			surface.DrawRect(wx1, wy - thick / 2 + sag + 2, wx2 - wx1, 3)
		end

		local labelX = pw - 14
		local label = wire.name
		local labelCol = Color(255, 255, 255, cut and 70 or 230)
		if cut then
			label = wire.name .. "  ·  CUT"
		elseif self:IsDummy() then
			label = wire.name .. "  ·  DUMMY"
			labelCol = amber
		end
		draw.SimpleText(label, "Bomb3D_Text", labelX, ph / 2, labelCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	return row
end

CreateMenu = function(target)
	CloseMenu()
	if not target then return end

	local state = {arming = not target:GetNWBool("active"), selected = nil, shake = 0}
	local keys = {}
	local rows = {}

	local menu = vgui.Create("EditablePanel")
	bombMenu = menu
	menu.bomb = target
	menu:SetSize(ScrW(), ScrH())
	menu:MakePopup()
	menu:SetKeyboardInputEnabled(true)
	menu:SetCursor("blank")

	local screen = vgui.Create("EditablePanel")
	menu.screen = screen
	screen:SetPos(0, 0)
	screen:SetSize(SCREEN_W, SCREEN_H)
	screen:SetPaintedManually(true)
	screen:SetMouseInputEnabled(true)
	screen:SetKeyboardInputEnabled(false)

	function menu:OnRemove()
		if IsValid(screen) then screen:Remove() end
	end

	local function Deny()
		state.shake = CurTime()
		surface.PlaySound("buttons/button16.wav")
	end

	local function SiteName()
		if not IsValid(target) then return end
		local pts = zb.ClPoints or {}
		local hasA = pts.BOMB_ZONE_A and #pts.BOMB_ZONE_A >= 2
		local hasB = pts.BOMB_ZONE_B and #pts.BOMB_ZONE_B >= 2
		if not hasA and not hasB then return "ANY" end
		if hasA and BombInSite(target:GetPos(), 1) then return "A" end
		if hasB and BombInSite(target:GetPos(), 2) then return "B" end
	end

	local function IsCut(i)
		return not state.arming and IsValid(target) and HasBit(target:GetNWInt("wiresCut", 0), i)
	end

	local function Select(i)
		if not BOMB_WIRES[i] or IsCut(i) then return Deny() end
		state.selected = i
		surface.PlaySound("weapons/p99/fireselect.wav")
	end

	local function Randomize()
		state.selected = math.random(#BOMB_WIRES)
		surface.PlaySound("weapons/p99/fireselect.wav")
	end

	local function Confirm()
		if not state.selected or IsCut(state.selected) then return Deny() end

		if state.arming then
			if not SiteName() then return Deny() end
			surface.PlaySound("weapons/tfa_ins2_sr25_eft/m14_empty.wav")
			net.Start("bomb_arm")
				net.WriteUInt(state.selected, 3)
			net.SendToServer()
			CloseMenu()
			return
		end

		surface.PlaySound("weapons/tfa_ins2_sr25_eft/m14_empty.wav")
		net.Start("bomb_cut")
			net.WriteUInt(state.selected, 3)
		net.SendToServer()
		state.selected = nil
	end

	local pad = 16
	local gap = 10
	local headerH = 46

	function screen:Paint(w, h)
		surface.SetDrawColor(10, 12, 10, 235)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(255, 255, 255, 40)
		surface.DrawOutlinedRect(0, 0, w, h, 2)

		local text, col
		if state.arming then
			local site = SiteName()
			text = site == "ANY" and "PICK THE SAFE WIRE" or (site and ("BOMBSITE " .. site) or "NOT ON A BOMBSITE")
			col = site and green or amber
		else
			text, col = "ONE WIRE IS A TRAP", amber
		end
		draw.SimpleText(state.arming and "ARM" or "DEFUSE", "Bomb3D_Text", pad, headerH / 2 + 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(text, "Bomb3D_Text", w - pad, headerH / 2 + 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(255, 255, 255, 30)
		surface.DrawRect(pad, headerH, w - pad * 2, 2)
	end

	local lcdDark = Color(28, 32, 8, 235)
	local lcdGhost = Color(28, 32, 8, 90)

	function menu.DrawLCD()
		local offset = 0
		local since = CurTime() - state.shake
		if since < 0.3 then offset = math.sin(since * 60) * 8 * (1 - since / 0.3) end

		local x = LCD_X + LCD_W * 0.04 + offset
		local cy = LCD_Y + LCD_H / 2
		local right = LCD_X + LCD_W * 0.97

		if state.arming then
			local wire = state.selected and BOMB_WIRES[state.selected]
			draw.SimpleText(wire and wire.name or "-----", "Bomb3D_LCD", x, cy, wire and lcdDark or lcdGhost, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText("SAFE", "Bomb3D_LCDSmall", right, cy, lcdDark, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			return
		end

		if not IsValid(target) then return end
		local left = math.max((target:GetNetVar("timer") or CurTime()) - CurTime(), 0)
		draw.SimpleText(string.format("%02d:%02d", math.floor(left / 60), math.floor(left % 60)), "Bomb3D_LCD", x, cy, lcdDark, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local hints, total = 0, #BOMB_WIRES - 2
		local mask = target:GetNWInt("wireHints", 0)
		for i = 1, #BOMB_WIRES do
			if HasBit(mask, i) then hints = hints + 1 end
		end
		draw.SimpleText("INTEL " .. hints .. "/" .. total, "Bomb3D_LCDSmall", right, cy, lcdDark, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local outlinePoly = {{}, {}, {}}
	local fillPoly = {{}, {}, {}}

	local function SetTri(poly, x, y, a, b, c)
		poly[1].x, poly[1].y = x + a[1], y + a[2]
		poly[2].x, poly[2].y = x + b[1], y + b[2]
		poly[3].x, poly[3].y = x + c[1], y + c[2]
	end

	function menu.DrawCursor()
		local cx, cy = vgui.getCursorPos3D2D()
		if not cx then return end
		local mx, my = cx / SCREEN_SCALE, cy / SCREEN_SCALE
		if mx < LCD_X - 60 or mx > SCREEN_W + 60 or my < LCD_Y - 60 or my > SCREEN_H + 60 then return end

		local pulse = 0.5 + 0.5 * math.sin(CurTime() * 6)
		surface.SetDrawColor(255, 255, 255, 60 + 60 * pulse)
		surface.DrawOutlinedRect(mx - 18 - pulse * 4, my - 18 - pulse * 4, 36 + pulse * 8, 36 + pulse * 8, 3)

		draw.NoTexture()
		SetTri(outlinePoly, mx, my, {-5, -9}, {29, 27}, {-5, 44})
		surface.SetDrawColor(0, 0, 0, 240)
		surface.DrawPoly(outlinePoly)

		SetTri(fillPoly, mx, my, {0, 0}, {20, 24}, {0, 32})
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawPoly(fillPoly)
	end

	local actionsH = 54
	local rowsY = headerH + 14
	local rowH = math.floor((SCREEN_H - rowsY - actionsH - pad - gap * #BOMB_WIRES) / #BOMB_WIRES)
	for i = 1, #BOMB_WIRES do
		rows[i] = WireRow(screen, pad, rowsY + (i - 1) * (rowH + gap), SCREEN_W - pad * 2, rowH, i, state, target, Select)
	end

	local actions = {}
	if state.arming then actions[#actions + 1] = {"RANDOM", Randomize} end
	actions[#actions + 1] = {"CANCEL", CloseMenu}
	actions[#actions + 1] = {state.arming and "ARM" or "CUT", Confirm, true}

	local actionsY = rowsY + (rowH + gap) * #BOMB_WIRES
	local actionW = math.floor((SCREEN_W - pad * 2 - gap * (#actions - 1)) / #actions)
	for i, action in ipairs(actions) do
		local accent = action[3] and function() return state.selected and green or faint end or nil
		keys[action[1]] = ScreenKey(screen, pad + (i - 1) * (actionW + gap), actionsY, actionW, actionsH, action[1], "Bomb3D_Text", action[2], accent)
	end

	function menu:Paint(w, h)
		surface.SetDrawColor(0, 0, 0, 60)
		surface.DrawRect(0, 0, w, h)
		local hint = state.arming and "1-5 PICK THE SAFE WIRE  ·  ENTER ARM  ·  ESC CANCEL" or "1-5 PICK A WIRE  ·  ENTER CUT  ·  DUMMY = TIMER x2 SPEED  ·  TRAP = BOOM  ·  ESC CANCEL"
		draw.SimpleText(hint, "Bomb_Hint", w / 2, h - ScreenScaleH(14), faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	function menu:OnMousePressed(code)
		if code == MOUSE_RIGHT then CloseMenu() end
	end

	local watched = {KEY_ENTER, KEY_PAD_ENTER}
	for k = KEY_1, KEY_5 do watched[#watched + 1] = k end
	for k = KEY_PAD_1, KEY_PAD_5 do watched[#watched + 1] = k end
	local keyState = {}
	for _, k in ipairs(watched) do keyState[k] = input.IsKeyDown(k) end

	local function HandleKey(k)
		if k == KEY_ENTER or k == KEY_PAD_ENTER then
			local btn = keys[state.arming and "ARM" or "CUT"]
			if IsValid(btn) then btn:Flash() end
			Confirm()
			return
		end
		local index = (k >= KEY_PAD_1 and k <= KEY_PAD_5) and (k - KEY_PAD_1 + 1) or (k - KEY_1 + 1)
		if IsValid(rows[index]) then rows[index]:Flash() end
		Select(index)
	end

	function menu:Think()
		if not IsValid(target) or not LocalPlayer():Alive() then
			CloseMenu()
			return
		end
		if state.arming ~= not target:GetNWBool("active") then
			CloseMenu()
			return
		end
		if state.selected and IsCut(state.selected) then state.selected = nil end

		for _, k in ipairs(watched) do
			local down = input.IsKeyDown(k)
			if down and not keyState[k] then
				keyState[k] = true
				HandleKey(k)
				if not IsValid(self) then return end
			elseif not down then
				keyState[k] = false
			end
		end
	end

	return menu
end

hook.Add("HUDPaint", "BombDefuseHold", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local ent = ply:GetNWEntity("bombHold")
	if not IsValid(ent) then return end

	local start, finish = ply:GetNWFloat("bombHoldStart", 0), ply:GetNWFloat("bombHoldEnd", 0)
	if finish <= start then return end
	local p = math.Clamp((CurTime() - start) / (finish - start), 0, 1)

	local w, h = ScreenScaleH(160), ScreenScaleH(4)
	local x, y = ScrW() / 2 - w / 2, ScrH() * 0.64

	draw.SimpleText("DEFUSING  ·  HOLD E, DON'T MOVE", "Bomb_HoldText", ScrW() / 2, y - ScreenScaleH(5), white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	surface.SetDrawColor(10, 10, 10, 200)
	surface.DrawRect(x - 2, y - 2, w + 4, h + 4)
	surface.SetDrawColor(255, 255, 255, 40)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(green)
	surface.DrawRect(x, y, w * p, h)
	draw.SimpleText(string.format("%.1f", math.max(finish - CurTime(), 0)), "Bomb_Hint", ScrW() / 2, y + h + ScreenScaleH(4), faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end)
