-- "addons\\loop\\lua\\homigrad\\cl_hud.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local hide = {
	["CHudHealth"] = true,
	["CHudBattery"] = true,
	["CHudSecondaryAmmo"] = true,
	["CHudCrosshair"] = true,
	["CHudDamageIndicator"] = true,
	["CHudGeiger"] = true,
	["CHudSquadStatus"] = true,
	["CHudTrain"] = true,
	["CHudZoom"] = true,
	["CHudSuitPower"] = true,
	["CHUDQuickInfo"] = true,
	["CHudHistoryResource"] = true,
}

local gordon_hide = {
	["CHudHealth"] = true,
	["CHudBattery"] = true,
	["CHudSecondaryAmmo"] = true,
	["CHudCrosshair"] = true,
	["CHudSuitPower"] = true,
}

hook.Add("HUDShouldDraw", "homigrad", function(name)
	if not lply then return end
	if hide[name] or lply.PlayerClassName and lply.PlayerClassName == "Gordon" and gordon_hide[name] then
		return false
	end
end)
hook.Add("HUDDrawTargetID", "homigrad", function()
	return false
end)

hook.Add("DrawDeathNotice", "homigrad", function()
	return false
end)

hook.Add("HUDWeaponPickedUp", "HidePickedStuff", function(wep)
	--if not IsValid(lply) or not lply:Alive() then return end
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	--[[if not IsValid(wep) then return end
	if not wep.GetPrintName then return end
	
	lply:Notify("+ " .. wep:GetPrintName(), 0)]]

	return false
end)

hook.Add("HUDAmmoPickedUp", "HidePickedStuff", function(ammoname, amt)
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	return false
end)

hook.Add("HUDItemPickedUp", "HidePickedStuff", function(itemname)
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	return false
end)

hook.Add("HUDDrawPickupHistory", "HidePickedStuff", function()
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	return false
end)

--local hg_coolvetica = ConVarExists("hg_coolvetica") and GetConVar("hg_coolvetica") or CreateClientConVar("hg_coolvetica", "0", true, false, "changes every text to coolvetica because its good", 0, 1)
local font = function()
    return "Manrope"
end

--atlaschat.coolvetica
surface.CreateFont("HomigradFont", {
	font = font(),
	size = ScreenScale(10),
	weight = 1100,
	outline = false
})

surface.CreateFont("ScoreboardPlayer", {
	font = font(),
	size = ScreenScale(7),
	weight = 1100,
	outline = false
})

surface.CreateFont("HomigradFontBig", {
	font = font(),
	size = ScreenScale(12),
	weight = 1100,
	outline = false,
	shadow = true
})

surface.CreateFont("HomigradFontMedium", {
	font = font(),
	size = ScreenScale(8),
	weight = 1100,
	outline = false,
})

surface.CreateFont("HomigradFontLarge", {
	font = font(),
	size = ScreenScale(15),
	weight = 1100,
	outline = false
})

surface.CreateFont("HomigradFontGigantoNormous", {
	font = font(),
	size = ScreenScale(25),
	weight = 1100,
	outline = false,
	shadow = false
})

surface.CreateFont("HomigradFontSmall", {
	font = font(),
	size = 17,
	weight = 1100,
	outline = false
})

surface.CreateFont("HomigradFontVSmall", {
	font = font(),
	size = 12,
	weight = 400,
	outline = false
})

local w, h

hook.Add("HUDPaint", "homigrad-dev", function()
	if engine.ActiveGamemode() ~= "sandbox" then return end
	w, h = ScrW(), ScrH()
end)

--draw.SimpleText(lply:Health(),"HomigradFontBig",100,h - 50,white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
function draw.CirclePart(x, y, radius, seg, parts, pos)
	local cir = {}
	table.insert(cir, {
		x = x,
		y = y,
		u = 0.5,
		v = 0.5
	})

	for i = 0, seg do
		local a = math.rad((i / seg) * -360 / parts - pos * 360 / parts) + math.pi
		table.insert(cir, {
			x = x + math.sin(a) * radius,
			y = y + math.cos(a) * radius,
			u = math.sin(a) / 2 + 0.5,
			v = math.cos(a) / 2 + 0.5
		})
		--draw.DrawText("asd","HomigradFontBig",x + math.sin(a) * radius,y + math.cos(a) * radius)
	end

	--local a = math.rad(0)
	--table.insert(cir, {x = x + math.sin(a) * radius, y = y + math.cos(a) * radius, u = math.sin(a) / 2 + 0.5, v = math.cos(a) / 2 + 0.5})
	render.PushFilterMin(TEXFILTER.ANISOTROPIC)
	surface.DrawPoly(cir)
	render.PopFilterMin()
end

local function HUD_DrawRing(cx, cy, radius, segments, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	local step = (math.pi * 2) / segments
	local px, py = cx + radius, cy
	for i = 1, segments do
		local a = i * step
		local nx, ny = cx + math.cos(a) * radius, cy + math.sin(a) * radius
		surface.DrawLine(px, py, nx, ny)
		px, py = nx, ny
	end
end

if IsValid(MENUPANELHUYHUY) then
	MENUPANELHUYHUY:Remove()
	MENUPANELHUYHUY = nil
end

hg.radialOptions = hg.radialOptions or {}
local colBlack = Color(0, 0, 0, 170)
local colOption = Color(18, 18, 18, 215)
local colWhite = Color(255, 255, 255, 255)
local colWhiteTransparent = Color(255, 255, 255, 62)
local colTransparent = Color(0, 0, 0, 0)
local colRing = Color(255, 255, 255, 46)
local colDivider = Color(255, 255, 255, 20)
local colHub = Color(10, 10, 10, 235)
local matHuy = Material("vgui/white")
local vecXY = Vector(0, 0)
local vecDown = Vector(0, 1)
local isMouseIntersecting = false
local isMouseOnRadial = false
local current_option = 1
local current_option_select = 1
local hook_Run = hook.Run

local incoentCol = Color(170,170,170)
local taitorCol = Color(155,155,155)

local menuPanel

local colBack = Color(0,0,0)
local surface, draw, hook, IsColor, IsValid, math, input = surface, draw, hook, IsColor, IsValid, math, input

local radialQuad = {{}, {}, {}, {}}
local radialQuadRev = {{}, {}, {}, {}}

local function RadialPoint(cx, cy, radius, deg)
	local a = math.rad(deg) + math.pi
	return cx + math.sin(a) * radius, cy + math.cos(a) * radius
end

local function DrawArc(cx, cy, rIn, rOut, fromDeg, toDeg, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	local steps = math.max(3, math.ceil(math.abs(toDeg - fromDeg) / 4))
	for i = 0, steps - 1 do
		local d1 = Lerp(i / steps, fromDeg, toDeg)
		local d2 = Lerp((i + 1) / steps, fromDeg, toDeg)
		local ox1, oy1 = RadialPoint(cx, cy, rOut, d1)
		local ox2, oy2 = RadialPoint(cx, cy, rOut, d2)
		local ix2, iy2 = RadialPoint(cx, cy, rIn, d2)
		local ix1, iy1 = RadialPoint(cx, cy, rIn, d1)

		radialQuad[1].x, radialQuad[1].y = ox1, oy1
		radialQuad[2].x, radialQuad[2].y = ox2, oy2
		radialQuad[3].x, radialQuad[3].y = ix2, iy2
		radialQuad[4].x, radialQuad[4].y = ix1, iy1
		surface.DrawPoly(radialQuad)

		radialQuadRev[1].x, radialQuadRev[1].y = ix1, iy1
		radialQuadRev[2].x, radialQuadRev[2].y = ix2, iy2
		radialQuadRev[3].x, radialQuadRev[3].y = ox2, oy2
		radialQuadRev[4].x, radialQuadRev[4].y = ox1, oy1
		surface.DrawPoly(radialQuadRev)
	end
end

local function DrawArcLine(cx, cy, radius, fromDeg, toDeg, col)
	surface.SetDrawColor(col)
	local steps = math.max(3, math.ceil(math.abs(toDeg - fromDeg) / 4))
	local px, py = RadialPoint(cx, cy, radius, fromDeg)
	for i = 1, steps do
		local nx, ny = RadialPoint(cx, cy, radius, Lerp(i / steps, fromDeg, toDeg))
		surface.DrawLine(px, py, nx, ny)
		px, py = nx, ny
	end
end

local radialFill = Color(14, 14, 14, 165)
local radialFillHover = Color(240, 240, 240, 235)
local radialEdge = Color(255, 255, 255, 60)
local radialText = Color(255, 255, 255, 240)
local radialTextHover = Color(14, 14, 14, 255)
local radialMuted = Color(255, 255, 255, 140)
local radialHub = Color(10, 10, 10, 210)
local radialDim = Color(0, 0, 0, 90)

local function MixColor(a, b, t)
	return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b), Lerp(t, a.a or 255, b.a or 255))
end

local function CreateRadialMenu(options_arg, bAutoClose)
	local sizeX, sizeY = ScrW(), ScrH()
	hg.radialOptions = {}
	local paining = lply.organism and lply.organism.pain and (lply.organism.pain > 100 or lply.organism.brain > 0.2) or false
	
	if !options_arg then
		local functions = hook.GetTable()["radialOptions"]
		for i, func in SortedPairs(functions) do
			func()
		end
	end

	//hook_Run("radialOptions")
	local options1 = options_arg or hg.radialOptions

	hg.radialOptions = options1
	
	if IsValid(MENUPANELHUYHUY) then
		MENUPANELHUYHUY:Remove()
		MENUPANELHUYHUY = nil
	end

	local scrH, scrW = ScrH(), ScrW()

	MENUPANELHUYHUY = vgui.Create("DPanel")
	menuPanel = MENUPANELHUYHUY
	menuPanel:SetPos(scrW / 2 - sizeX / 2, scrH / 2 - sizeY / 2)
	menuPanel:SetSize(sizeX, sizeY)
	menuPanel:MakePopup()
	menuPanel:SetKeyBoardInputEnabled(false)
	menuPanel:SetAlpha(0)
	menuPanel:AlphaTo(255,0.2)
	menuPanel.bAutoClose = bAutoClose
	if !options_arg then input.SetCursorPos(sizeX / 2, sizeY / 2) end

	function menuPanel:Close()
		if not IsValid(menuPanel) then return end
		menuPanel:AlphaTo(0,0.1,0,function()
			if IsValid(menuPanel) then
				menuPanel:Remove()
				menuPanel = nil
			end
		end)
	end

	local thinkwait = 0
	if !options_arg then
		menuPanel.Think = function()
			if menuPanel:GetAlpha() < 255 then return end
			if thinkwait > CurTime() then return end
			thinkwait = CurTime() + 0.25
			table.Empty(hg.radialOptions)
			local functions = hook.GetTable()["radialOptions"]
			
			for i, func in SortedPairs(functions) do
				//if i == "zmeyka_test" then continue end
				func()
			end
		end
	end
	
	local sizePan = 0
	local optionSelected = {}
	menuPanel.Paint = function(self, w, h)
		local x, y = input.GetCursorPos()
		x = x - sizeX / 2
		y = y - sizeY / 2
		vecXY.x = x
		vecXY.y = y
		local deg = (vecXY:GetNormalized() - vecDown):Angle()
		deg = math.NormalizeAngle((deg[2] - 180) * 2) + 180

		local options = {}
		if paining then
			options[#options + 1] = {function() RunConsoleCommand("hg_phrase") end, ""}
		else
			options = options1
		end

		sizePan = LerpFT(menuPanel:GetAlpha() > 100 and 0.05 or 0.25, sizePan, (menuPanel:GetAlpha() / 255))
		local viewLerp = Lerp(math.ease.OutExpo(sizePan), 0, 1)
		local cx, cy = w / 2, h / 2
		local r = scrH * (options_arg ~= nil and 0.36 or 0.4) * viewLerp
		local rIn = r * 0.42
		local count = #options
		local partDeg = 360 / math.max(count, 1)
		local gap = count > 1 and math.min(1.2, partDeg * 0.05) or 0
		local sqrt = math.sqrt(x ^ 2 + y ^ 2)
		local hoveredLabel

		surface.SetDrawColor(radialDim.r, radialDim.g, radialDim.b, radialDim.a * viewLerp)
		surface.DrawRect(0, 0, w, h)

		for num, option in ipairs(options) do
			local num = num - 1

			isMouseOnRadial = sqrt <= r * 1.1 and sqrt > 4
			isMouseIntersecting = isMouseOnRadial and deg > num * partDeg and deg < (num + 1) * partDeg
			if isMouseIntersecting then current_option = num + 1 end
			if sqrt > 0 and current_option > 0 and num and !intersect_xyPartDeg then return end

			optionSelected[num] = LerpFT(0.15, optionSelected[num] or 0, isMouseIntersecting and 1 or 0)
			local sel = optionSelected[num]
			local fromDeg = -num * partDeg - gap
			local toDeg = -(num + 1) * partDeg + gap
			local midDeg = -num * partDeg - partDeg / 2
			local outer = r * (1 + 0.06 * sel)

			if option[3] then
				local subs = option[4] or {}
				local subCount = math.max(#subs, 1)
				local band = (outer - rIn) / subCount
				local selectedPart = math.Clamp(math.floor((sqrt - rIn) / band) + 1, 1, subCount)
				if isMouseIntersecting then current_option_select = selectedPart end

				DrawArc(cx, cy, rIn, outer, fromDeg, toDeg, radialFill)
				for i, opt in ipairs(subs) do
					local inner = rIn + band * (i - 1)
					local ringOuter = inner + band
					local selected = isMouseIntersecting and selectedPart == i
					if paining then opt = "" end
					if selected then
						DrawArc(cx, cy, inner + 1, ringOuter - 1, fromDeg, toDeg, radialFillHover)
						hoveredLabel = opt
					end
					DrawArcLine(cx, cy, ringOuter, fromDeg, toDeg, radialEdge)
					local tx, ty = RadialPoint(cx, cy, (inner + ringOuter) / 2, midDeg)
					draw.SimpleText(string.upper(tostring(opt)), "HGInv_Tag", tx, ty, selected and radialTextHover or radialText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end
				DrawArcLine(cx, cy, rIn, fromDeg, toDeg, radialEdge)

				continue
			end

			local base = (option[6] and IsColor(option[6])) and option[6] or radialFill
			local hover = (option[7] and IsColor(option[7])) and option[7] or radialFillHover
			DrawArc(cx, cy, rIn, outer, fromDeg, toDeg, MixColor(base, hover, sel))
			DrawArcLine(cx, cy, outer, fromDeg, toDeg, radialEdge)
			DrawArcLine(cx, cy, rIn, fromDeg, toDeg, radialEdge)

			local lx, ly = RadialPoint(cx, cy, (rIn + outer) / 2, midDeg)
			if option[5] then
				local s = (outer - rIn) * 0.55
				surface.SetMaterial(option[5])
				surface.SetDrawColor(color_white)
				surface.DrawTexturedRect(lx - s / 2, ly - s / 2, s, s)
				if isMouseIntersecting then hoveredLabel = option[2] end
			else
				local txt = option[2]
				if txt and !options_old then return end
				if paining then
					math.randomseed(math.Round(CurTime() / 5 + num, 0))
					txt = hg.get_status_message(ply)
					math.randomseed(os.time())
				end
				if isMouseIntersecting then hoveredLabel = txt end

				local textCol = MixColor(radialText, radialTextHover, sel)
				local lines = string.Explode("\n", string.upper(tostring(txt or "")))
				local lineH = ScreenScaleH(8)
				for i, line in ipairs(lines) do
					draw.SimpleText(line, "HGInv_Item", lx, ly + (i - (#lines + 1) / 2) * lineH, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end
			end
		end

		local hubR = rIn - ScreenScaleH(2)
		DrawArc(cx, cy, 0, hubR, 0, -360, radialHub)
		DrawArcLine(cx, cy, hubR, 0, -360, radialEdge)

		if sqrt > 4 then
			local markDeg = math.deg(math.atan2(-x / sqrt, -y / sqrt))
			local mx, my = RadialPoint(cx, cy, r * 1.1, markDeg)
			draw.NoTexture()
			surface.SetDrawColor(255, 255, 255, 220 * viewLerp)
			surface.DrawRect(mx - 3, my - 3, 6, 6)
		end

		if !paining then
			local title, sub
			if hoveredLabel and hoveredLabel ~= "" then
				title = string.upper((tostring(hoveredLabel):gsub("\n", " ")))
			else
				title = string.upper(lply:GetPlayerName() or "")
				sub = lply.role and lply.role.name
			end

			local fit = hg.InvUI and hg.InvUI.FitText
			if fit then title = fit(title, "HGInv_Title", hubR * 1.7) end
			draw.SimpleText(title, "HGInv_Title", cx, cy - (sub and ScreenScaleH(4) or 0), radialText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			if sub and sub ~= "" then
				draw.SimpleText(string.upper(sub), "HGInv_Tag", cx, cy + ScreenScaleH(7), lply.role.color or radialMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end
end

local function PressRadialMenu(mouseClick)
	local options = hg.radialOptions
	--print(options[current_option][1])
	--[[if lply.organism and lply.organism.pain and lply.organism.pain > 100 then
		hook_Run("RadialMenuPressed")

		if IsValid(menuPanel) then
			menuPanel:Close()
		end

		return
	end--]]

	hook_Run("RadialMenuPressed")

	local needed_mouseclick
	if IsValid(menuPanel) and options[current_option] and isMouseOnRadial then
		local func = options[current_option][1]
		if isfunction(func) then needed_mouseclick = func(mouseClick, current_option_select) end
	end

	if needed_mouseclick != -1 and IsValid(menuPanel) and mouseClick != (needed_mouseclick or 2) and not menuPanel.bAutoClose then
		menuPanel:Close()
	end
end

hg.CreateRadialMenu = CreateRadialMenu
hg.PressRadialMenu = PressRadialMenu

local firstTime = true
local firstTime2 = true
local firstTime3 = true
local firstTime4 = true
local firstTime5 = true
local firstTime6 = true

-- first time?..

hook.Add("HG_OnOtrub", "resetshit", function(ply)
	if ply == lply then
		hook_Run("RadialMenuPressed")

		if IsValid(menuPanel) then
			menuPanel:Close()
		end
	end
end)

hook.Add( "PlayerBindPress", "PlayerBindPressExample2huy", function( ply, bind, pressed )
	if string.find(bind, "+menu") then

		if (lply.organism and lply.organism.otrub) then
			return (bind == "+menu") or nil
		end

		if (bind == "+menu") then
			if pressed and !IsValid(MENUPANELHUYHUY) then
				CreateRadialMenu()
			else
				PressRadialMenu(1)
			end
		else
			if lply:IsAdmin() then return end
		end

		return true
	end
end)

hook.Add("Think", "hg-radial-menu", function()
	if (lply.organism and lply.organism.otrub) then

		if IsValid(menuPanel) then
			hook_Run("RadialMenuPressed")
			menuPanel:Close()
		end

		return
	end
	
	if (engine.ActiveGamemode() ~= "sandbox" and input.IsKeyDown(KEY_Q)) or (engine.ActiveGamemode() == "sandbox" and input.IsKeyDown(KEY_C)) then
		if firstTime then
			firstTime = false
			--CreateRadialMenu()
		end

		firstTime4 = true
	else
		if firstTime4 then
			firstTime4 = false
			--PressRadialMenu()
		end

		firstTime = true
	end

	if input.IsMouseDown(MOUSE_LEFT) then
		if firstTime2 then
			firstTime2 = false
			--print("pressed")
		end

		firstTime3 = true
	else
		if firstTime3 then
			firstTime3 = false
			--print("released")
			PressRadialMenu(1)
		end

		firstTime2 = true
	end

	if input.IsMouseDown(MOUSE_RIGHT) then
		if firstTime5 then
			firstTime5 = false
			--print("pressed")
		end

		firstTime6 = true
	else
		if firstTime6 then
			firstTime6 = false
			--print("released")
			PressRadialMenu(2)
		end

		firstTime5 = true
	end
end)

local function dropWeapon()
	RunConsoleCommand("drop")
end

hook.Add("radialOptions", "77", function()
	local organism = lply.organism or {}
	if not organism.otrub and IsValid(lply:GetActiveWeapon()) and lply:GetActiveWeapon():GetClass() ~= "weapon_hands_sh" then
		local tbl = {dropWeapon, "Drop Weapon"}
		hg.radialOptions[#hg.radialOptions + 1] = tbl
	end
end)

local randomGestures = {
	"wave",
	"salute",
	"halt",
	"group",
	"forward",
	"disagree",
	--"agree",
	"becon",
	{"point", function() RunConsoleCommand("hg_hand_gesture", "point") end},
	{"fuck you", function() RunConsoleCommand("hg_hand_gesture", "fuckyou") end},
	{"thumb_up", function() RunConsoleCommand("hg_hand_gesture" , "thumb_up") end},
}

hook.Add("radialOptions", "7", function()
    local ply = LocalPlayer()
    local organism = ply.organism or {}

    if ply:Alive() and not organism.otrub and hg.GetCurrentCharacter(ply) == ply then
        if ply.GetPlayerClass and ply:GetPlayerClass() and ply:GetPlayerClass().CanUseGestures ~= nil and not ply:GetPlayerClass().CanUseGestures then return end
		local tbl = {function(mouseClick)
			if mouseClick == 1 then
				RunConsoleCommand("act", randomGestures[math.random(#randomGestures)])
				if (ply.NextFoley or 0) < CurTime() then
					ply:EmitSound("player/clothes_generic_foley_0" .. math.random(5) .. ".wav", 55)
					ply.NextFoley = CurTime() + 1
				end
			else
				local commands = {}
				for i, str in ipairs(randomGestures) do
					commands[i] = {
						[1] = function()
							if istable(str) then
								str[2]()
							else
								RunConsoleCommand("act", str)
								if (ply.NextFoley or 0) < CurTime() then
									ply:EmitSound("player/clothes_generic_foley_0" .. math.random(5) .. ".wav", 55)
									ply.NextFoley = CurTime() + 1
								end
							end
						end,
						[2] = string.NiceName(istable(str) and str[1] or str)
					}
				end
				CreateRadialMenu(commands)
			end
		end, "Do Gesture\nRMB - Menu"}
        hg.radialOptions[#hg.radialOptions + 1] = tbl
    end
end)

local font_size = 50
surface.CreateFont("HG_font", {
	font = "Arial",
	extended = false,
	size = font_size,
	weight = 500,
	outline = true
})

local CurTime = CurTime

local vector_one = Vector( 1, 1, 1 )

local function CopyRight( text, font, x, y, color, ang, scale )
	--render.PushFilterMag( TEXFILTER.ANISOTROPIC )
	--render.PushFilterMin( TEXFILTER.ANISOTROPIC )

	local m = Matrix()
	m:Translate( Vector( x, y, 0 ) )
	m:Rotate( Angle( 0, ang, 0 ) )
	m:Scale( vector_one * ( scale or 1 ) )

	surface.SetFont( font )
	local w, h = surface.GetTextSize( text )

	m:Translate( Vector( -(w / 2)-25, -h / 2, 0 ) )

	cam.PushModelMatrix( m, true )
		draw.RoundedBox(5,0,2,w+52,h+2,Color(0,0,0))
		draw.RoundedBox(5,0,2,w+50,h,Color(210,210,210))
		draw.DrawText( text, font, 25, 0, color )	
	cam.PopModelMatrix()

	--render.PopFilterMag()
	--render.PopFilterMin()
end

--hook.Add("HUDPaint","homigrad-copyright",function()
	--local i = 1
	--CopyRight("ЖДИ ДОКС ЖДИ СВАТ","HomigradFontBig",ScrW()/2 +(math.cos(CurTime()*1)*15*i),ScrH()/2+(math.sin(CurTime()*1)*55*i)+15,Color(255,255,255),math.cos(CurTime()*1)*1,2+math.sin(CurTime()*1)*0.5)
--end)

hook.Add("HUDPaint","Identifier",function()
	if lply.organism and lply.organism.otrub then return end
	if !lply:Alive() then return end
	if lply:GetNetVar("disappearance", nil) then return end 
	
	local trace = hg.eyeTrace(lply)
	
	if not trace then return end

	local Size = math.max(math.min(1 - trace.Fraction, 1), 0.1)
	local x, y = trace.HitPos:ToScreen().x, trace.HitPos:ToScreen().y

	if trace.Hit and (trace.Entity:IsRagdoll() or trace.Entity:IsPlayer()) then
		if trace.Entity.PlayerClassName == "sc_infiltrator" then return end
		if trace.Entity:GetNetVar("disappearance", nil) then return end

		draw.NoTexture()

		local col = trace.Entity:GetPlayerColor():ToColor()
		col.a = 255 * Size * 1.5

		local coloutline = (col.r < 50 and col.g < 50 and col.b < 50) and Color(100,100,100) or Color(0,0,0)
		coloutline.a = 255 * Size * 1

		draw.DrawText(trace.Entity:GetPlayerName() or "", "HomigradFontLarge", x + 1, y + 31, coloutline, TEXT_ALIGN_CENTER)

		draw.DrawText(trace.Entity:GetPlayerName() or "", "HomigradFontLarge", x, y + 30, col, TEXT_ALIGN_CENTER)
	end
end)

--sound.PlayURL("https://cdn.discordapp.com/attachments/1254022273661145108/1257385761414582382/pon_pon_016eb317d_1.mp4?ex=66882bbe&is=6686da3e&hm=429f0e4427bdc9d80673d3bfa2eccf48221ae5572ec508fb7699274c2c7041ef&","",function() end)

function scare()
	-- hook.Add("RenderScreenspaceEffects","Scare",function()
		-- for i = 1, 5 do
		-- CopyRight("Плывиски","HomigradFontBig",ScrW()/2 +(math.cos(CurTime()*1)*15*i),ScrH()/2+(math.sin(CurTime()*1)*55*i)+15,Color(255,255,255),math.cos(CurTime()*1)*1,2+math.sin(CurTime()*1)*0.5)
		-- end
	-- end)
	-- for i = 1, 15 do
		-- sound.PlayURL("https://cdn.discordapp.com/attachments/1254022273661145108/1257385761414582382/pon_pon_016eb317d_1.mp4?ex=66882bbe&is=6686da3e&hm=429f0e4427bdc9d80673d3bfa2eccf48221ae5572ec508fb7699274c2c7041ef&","",function() end)
	-- end
end

local hint
local hg_hints = ConVarExists("hg_hints") and GetConVar("hg_hints") or CreateClientConVar("hg_hints", "1", true, false, "Toggle UI hints")

local HintBackgroundColor = Color( 0, 0, 0, 200 )

hook.Add("HUDPaint","EntHints",function()
	if not hg_hints:GetBool() then return end 
	if lply.organism and lply.organism.otrub then return end
	if !lply:Alive() then return end
	
	local trace = hg.eyeTrace(lply)

	if not trace then return end

	HintBackgroundColor.a = LerpFT(0.1, HintBackgroundColor.a, (IsValid(trace.Entity) and trace.Entity.HudHintMarkup) and 200 or 0)

	hg.BasicHudHint(trace.Entity, trace, hint)
end)

function hg.BasicHudHint(ent, trace)
	hint = (IsValid(ent) and ent.HudHintMarkup) or hint

	if not hint then return end

	local x, y = trace.HitPos:ToScreen().x, trace.HitPos:ToScreen().y
	y = y + 145 + -45

	draw.RoundedBox(2, x - hint:GetWidth() / 2 - 2.5, y - 2.5, hint:GetWidth() + 5, hint:GetHeight() + 5, HintBackgroundColor)
	
	hint:Draw(x, y, TEXT_ALIGN_CENTER, nil, 175 * (HintBackgroundColor.a / 200), TEXT_ALIGN_CENTER)

	if ent.AdditionalInfoFunc then
		local str = ent.AdditionalInfoFunc()

		local w, h = surface.GetTextSize(str)
		surface.SetFont("ZCity_Tiny")
		surface.SetTextColor(color_white)
		surface.SetTextPos(x - w * 0.5, y + hint:GetHeight() + h)
		surface.DrawText(str)
	end
end

local leg = Material("zbattle/medical/broken_bone.png", "")

local white = Color(255, 255, 255, 255)
local bkg = Color(30, 30, 30)
hook.Add("HUDPaint","afflictionlist",function()
	--[[if lply.organism and lply.organism.otrub then return end
	if !lply:Alive() then return end
	
	local org = lply.organism

	if org.lleg >= 0.99 then
		local w, h = 200, 200

		local ent = hg.GetCurrentCharacter(lply)
		local lkp = ent:LookupBone("ValveBiped.Bip01_R_Thigh")
		local matrix = ent:GetBoneMatrix(lkp)

		if matrix then
			local pos = matrix:GetTranslation() + matrix:GetForward() * ent:BoneLength(lkp + 1) * 0.5
			local scrpos = pos:ToScreen()

			surface.SetMaterial(leg)
			surface.SetDrawColor(white)
			--surface.DrawRect(sw / 2 - w / 2, sh / 2 - h / 2, w, h)
			surface.SetDrawColor(white)
			surface.DrawTexturedRect(scrpos.x - w / 2, scrpos.y - h / 2, w, h)
		end
	end--]]
end)

-- Now playable :steamhappy:
-- No. fuc kyouy
if game.SinglePlayer() then
	hook.Add("HUDPaint","Exit the singleplayer",function()
		draw.SimpleText("Z-City is not meant to be played in singleplayer, in map selection menu change SINGLEPLAYER (green button top right corner) to 2 players or any.", "HomigradFontMedium", ScrW() / 2,ScrH() / 2, nil, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("A lot of stuff won't work and we won't provide any fixes to singleplayer EVER", "HomigradFontMedium", ScrW() / 2,ScrH() * 7 / 12, nil,TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end)
end
