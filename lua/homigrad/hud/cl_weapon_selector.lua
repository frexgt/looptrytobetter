-- "addons\\loop\\lua\\homigrad\\hud\\cl_weapon_selector.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--
hg = hg or {}
hg.WeaponSelector = hg.WeaponSelector or {}
local WS = hg.WeaponSelector

function WS.GetPrintName( self )
	local class = self:GetClass()
	local phrase = language.GetPhrase(class)
	return phrase ~= class and phrase or self:GetPrintName()
end

WS.Show = 0
WS.Transparent = 0
WS.LastSelectedSlot = 0
WS.LastSelectedSlotPos = 0

WS.SelectedSlot = 0
WS.SelectedSlotPos = 0

WS.Reveal = 0
WS.RevealTime = 0.4

function WS.GetSelectedWeapon()
    if not IsValid( LocalPlayer() ) or not LocalPlayer():Alive() then return end
    local Weapons = WS.GetWeaponTable( LocalPlayer() )
    return Weapons[WS.SelectedSlot] and Weapons[WS.SelectedSlot][WS.SelectedSlotPos] or Weapons[WS.LastSelectedSlot][WS.LastSelectedSlotPos] or Weapons[0][0]
end

function WS.GetWeaponTable( ply )
    if not IsValid( ply ) or not ply:Alive() then return end
    local WeaponsGet = ply:GetWeapons()
    local FormatedTable = {
        [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {},
    }

    table.sort(WeaponsGet, function(a, b) return (a.SlotPos or 0) > (b.SlotPos or 0) end)

    for k,wep in ipairs(WeaponsGet) do
        local tTbl = FormatedTable[wep.Slot or 0]
        local iMinPos = math.min( (wep.SlotPos and wep.SlotPos) or 1, ((#tTbl or 0) + 1)) - 1
        local iPos = tTbl[ iMinPos ] and #tTbl + 1 or iMinPos
        tTbl[ iPos ] = wep
    end
    return FormatedTable
end

local function CreateFonts()
	surface.CreateFont("HGSelectMain", {font = "ITC Garamond Book", size = ScreenScaleH(24), weight = 500, extended = true, antialias = true})
	surface.CreateFont("HGSelectSide", {font = "ITC Garamond Book", size = ScreenScaleH(14), weight = 500, extended = true, antialias = true})
	surface.CreateFont("HGSelectInfo", {font = "Manrope", size = ScreenScaleH(6), weight = 700, extended = true, antialias = true})
	surface.CreateFont("HGSelectDesc", {font = "Manrope", size = ScreenScaleH(8), weight = 600, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "WeaponSelector_Fonts", CreateFonts)

local outlineDirs = {}
for i = 0, 7 do
	local a = i / 8 * math.pi * 2
	outlineDirs[#outlineDirs + 1] = {math.cos(a), math.sin(a)}
end

local shadowCol = Color(8, 12, 18, 0)
local textCol = Color(255, 255, 255, 0)

local function DrawSoftText(text, font, x, y, alpha, radius, align)
	align = align or TEXT_ALIGN_CENTER
	shadowCol.a = 60 * alpha
	textCol.a = 255 * alpha
	for _, d in ipairs(outlineDirs) do
		draw.SimpleText(text, font, x + d[1] * radius, y + d[2] * radius, shadowCol, align, TEXT_ALIGN_CENTER)
		draw.SimpleText(text, font, x + d[1] * radius * 2, y + d[2] * radius * 2, shadowCol, align, TEXT_ALIGN_CENTER)
	end
	draw.SimpleText(text, font, x, y, textCol, align, TEXT_ALIGN_CENTER)
end

local function AmmoText(ply, wep)
	if not wep.Clip1 or wep:GetMaxClip1() <= 0 or wep:Clip1() < 0 then return end
	return wep:Clip1() .. " / " .. ply:GetAmmoCount(wep:GetPrimaryAmmoType())
end

local function IconAspect(icon, isTexture, quad)
	if quad then return 1 end
	local iw, ih
	if isTexture then
		iw, ih = surface.GetTextureSize(icon)
	elseif type(icon) == "IMaterial" then
		iw, ih = icon:Width(), icon:Height()
	end
	if iw and ih and iw > 0 and ih > 0 then return iw / ih end
	return 2
end

local function GetIcon(wep)
	if not (hg.InvUI and hg.InvUI.GetWeaponIcon) then return end
	local icon, isTexture, quad = hg.InvUI.GetWeaponIcon(wep, wep:GetClass())
	if not icon then return end
	return icon, isTexture, IconAspect(icon, isTexture, quad)
end

local function DrawIcon(icon, isTexture, aspect, rightX, cy, h, alpha)
	local w = h * aspect
	if isTexture then
		surface.SetTexture(icon)
	else
		surface.SetMaterial(icon)
	end
	surface.SetDrawColor(8, 12, 18, 60 * alpha)
	surface.DrawTexturedRect(rightX - w + 2, cy - h / 2 + 2, w, h)
	surface.SetDrawColor(255, 255, 255, 235 * alpha)
	surface.DrawTexturedRect(rightX - w, cy - h / 2, w, h)
end

local function DrawEntry(wep, font, iconH, cx, cy, alpha, radius)
	local name = WS.GetPrintName(wep) or ""
	surface.SetFont(font)
	local tw = surface.GetTextSize(name)
	local icon, isTexture, aspect = GetIcon(wep)
	local gap = ScreenScaleH(6)
	local iconW = icon and math.min(iconH * aspect, iconH * 3) or 0
	local totalW = tw + (icon and iconW + gap or 0)
	local left = cx - totalW / 2

	if icon then
		DrawIcon(icon, isTexture, iconW / iconH, left + iconW, cy, iconH, alpha)
	end
	DrawSoftText(name, font, left + (icon and iconW + gap or 0), cy, alpha, radius, TEXT_ALIGN_LEFT)
end

local descCache = {}

local function GetDescription(wep, maxW)
	local source = wep.Instructions or wep.Purpose or ""
	local key = wep:GetClass() .. "|" .. math.floor(maxW) .. "|" .. source
	if descCache[key] then return descCache[key] end

	local raw = language.GetPhrase(source)
	raw = string.gsub(raw, "<[^>]*>", " ")
	raw = string.Trim(string.gsub(raw, "%s+", " "))
	if raw == "" then
		descCache[key] = {}
		return descCache[key]
	end

	surface.SetFont("HGSelectDesc")
	local lines, line = {}, ""
	for word in string.gmatch(raw, "%S+") do
		local try = line == "" and word or line .. " " .. word
		if surface.GetTextSize(try) > maxW and line ~= "" then
			lines[#lines + 1] = line
			line = word
		else
			line = try
		end
	end
	if line ~= "" then lines[#lines + 1] = line end

	if #lines > 3 then
		lines = {lines[1], lines[2], lines[3]}
		local last = lines[3]
		while #last > 1 and surface.GetTextSize(last .. "…") > maxW do
			last = utf8.sub(last, 1, -2) or string.sub(last, 1, -2)
		end
		lines[3] = last .. "…"
	end

	descCache[key] = lines
	return lines
end

local function WrapDelta(target, current, count)
	local d = target - current
	if count > 0 then
		d = (d + count / 2) % count - count / 2
	end
	return d
end

local classicVar = CreateClientConVar("hg_classic_weaponselector", "0", true, false, "Classic slot-column weapon selector", 0, 1)

local fallbackCol = {
	bg = Color(12, 12, 12, 165),
	tileBorder = Color(255, 255, 255, 30),
	text = Color(255, 255, 255, 245),
	muted = Color(255, 255, 255, 170),
	accent = Color(255, 255, 255, 235),
	onAccent = Color(12, 12, 12, 255),
}

local function Faded(col, alpha)
	return Color(col.r, col.g, col.b, (col.a or 255) * alpha)
end

local function Fit(text, font, maxW)
	if hg.InvUI and hg.InvUI.FitText then return hg.InvUI.FitText(text, font, maxW) end
	return text
end

local function DrawIconBox(icon, isTexture, aspect, x, y, w, h, col)
	local iw, ih = w, w / aspect
	if ih > h then
		ih = h
		iw = h * aspect
	end
	if isTexture then
		surface.SetTexture(icon)
	else
		surface.SetMaterial(icon)
	end
	if hg.WeaponIcons and hg.WeaponIcons.IsGenerated(icon) then
		surface.SetDrawColor(255, 255, 255, col.a)
	else
		surface.SetDrawColor(col)
	end
	surface.DrawTexturedRect(x + (w - iw) / 2, y + (h - ih) / 2, iw, ih)
end

local function DrawClassic(ply, Weapons, SelectedWep, eased, alpha)
	local C = (hg.InvUI and hg.InvUI.Col) or fallbackCol
	local scrW = ScrW()

	local colW = ScreenScaleH(86)
	local gap = ScreenScaleH(3)
	local headH = ScreenScaleH(14)
	local rowH = ScreenScaleH(15)
	local selH = ScreenScaleH(52)
	local pad = ScreenScaleH(4)

	local slots = {}
	for i = 0, #Weapons do
		if table.Count(Weapons[i]) > 0 then slots[#slots + 1] = i end
	end

	local totalW = #slots * colW + (#slots - 1) * gap
	local startX = scrW / 2 - totalW / 2 + WS.ParX
	local top = ScreenScaleH(10) + WS.ParY - (1 - eased) * ScreenScaleH(20)

	local text = Faded(C.text, alpha)
	local muted = Faded(C.muted, alpha)
	local fill = Faded(C.bg, alpha)
	local border = Faded(C.tileBorder, alpha)
	local accent = Faded(C.accent, alpha)
	local onAccent = Faded(C.onAccent, alpha)
	local iconMuted = Faded(C.muted, alpha * 0.6)

	for column, i in ipairs(slots) do
		local slotTbl = Weapons[i]
		local x = startX + (column - 1) * (colW + gap)

		local active = false
		for _, wep in pairs(slotTbl) do
			if wep == SelectedWep then active = true break end
		end

		DrawSoftText(string.format("%02d", i + 1), "HGSelectInfo", x + pad, top + headH / 2, active and alpha or alpha * 0.55, 1, TEXT_ALIGN_LEFT)
		surface.SetDrawColor(active and accent or border)
		surface.DrawRect(x, top + headH - ScreenScaleH(1.5), colW, active and ScreenScaleH(1.5) or 1)

		local y = top + headH + gap
		for Id = 0, #slotTbl do
			local wep = slotTbl[Id]
			if not IsValid(wep) then continue end

			local name = string.upper(WS.GetPrintName(wep) or "")
			local icon, isTexture, aspect = GetIcon(wep)

			if wep == SelectedWep then
				surface.SetDrawColor(accent)
				surface.DrawRect(x, y, colW, selH)

				draw.SimpleText(Fit(name, "HGSelectInfo", colW - pad * 2), "HGSelectInfo", x + pad, y + rowH / 2, onAccent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

				local ammo = AmmoText(ply, wep)
				local iconTop = y + rowH
				local iconH = selH - rowH - (ammo and ScreenScaleH(10) or pad)
				if icon then
					DrawIconBox(icon, isTexture, aspect, x + pad, iconTop, colW - pad * 2, iconH, onAccent)
				end
				if ammo then
					draw.SimpleText(ammo, "HGSelectInfo", x + colW - pad, y + selH - pad, onAccent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
				end

				y = y + selH + gap
			else
				surface.SetDrawColor(fill)
				surface.DrawRect(x, y, colW, rowH)
				surface.SetDrawColor(border)
				surface.DrawOutlinedRect(x, y, colW, rowH, 1)

				local iconW = 0
				if icon then
					local ih = rowH - pad
					iconW = math.min(ih * aspect, colW * 0.35)
					DrawIconBox(icon, isTexture, aspect, x + colW - pad - iconW, y + pad / 2, iconW, ih, iconMuted)
				end

				draw.SimpleText(Fit(name, "HGSelectInfo", colW - pad * 3 - iconW), "HGSelectInfo", x + pad, y + rowH / 2, muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				y = y + rowH + gap
			end
		end
	end
end

function WS.WeaponSelectorDraw( ply )
	if not IsValid( ply ) or not ply:Alive() or GetGlobalBool("RadialInventory", false) then return end
	if WS.Show < CurTime() then
		WS.SelectedSlot = WS.LastSelectedSlot
		WS.SelectedSlotPos = -1
		WS.Reveal = 0
		WS.Transparent = 0
		WS.Scroll = nil

		return
	end
	local Weapons = WS.GetWeaponTable( ply )
	local SelectedWep = WS.GetSelectedWeapon()
	if not IsValid(SelectedWep) then return end

	local scrW, scrH = ScrW(), ScrH()

	local eye = ply:EyeAngles()
	local baseYaw = WS.ParBaseYaw or eye.y
	local basePitch = WS.ParBasePitch or eye.p
	local dYaw = math.NormalizeAngle( eye.y - baseYaw )
	local dPitch = eye.p - basePitch
	WS.ParX = LerpFT( 0.1, WS.ParX or 0, -math.Clamp( dYaw / 25, -1, 1 ) * 6 )
	WS.ParY = LerpFT( 0.1, WS.ParY or 0, -math.Clamp( dPitch / 25, -1, 1 ) * 4 )

	WS.Transparent = LerpFT( 0.2, WS.Transparent, math.min( WS.Show - CurTime(), 1 ) )
	WS.Reveal = math.Approach( WS.Reveal, 1, FrameTime() / WS.RevealTime )
	local eased = 1 - ( 1 - WS.Reveal ) ^ 3
	local alpha = WS.Transparent * eased
	if alpha <= 0.01 then return end

	if classicVar:GetBool() then
		DrawClassic(ply, Weapons, SelectedWep, eased, alpha)
		return
	end

	local list = {}
	local selIndex = 1
	for i = 0, #Weapons do
		local slotTbl = Weapons[i]
		for Id = 0, #slotTbl do
			local wep = slotTbl[Id]
			if not IsValid(wep) then continue end
			list[#list + 1] = {wep = wep, slot = i}
			if wep == SelectedWep then selIndex = #list end
		end
	end

	local count = #list
	if not WS.Scroll then
		WS.Scroll = selIndex
	else
		WS.Scroll = WS.Scroll + WrapDelta(selIndex, WS.Scroll, count) * math.min(FrameTime() * 12, 1)
		if count > 0 then WS.Scroll = (WS.Scroll - 1) % count + 1 end
	end

	local cx = scrW / 2 + WS.ParX
	local cy = ScreenScaleH(62) + WS.ParY - (1 - eased) * ScreenScaleH(10)
	local spacing = ScreenScaleH(20)
	local push = ScreenScaleH(10)
	local descW = scrW * 0.36
	local descLineH = ScreenScaleH(10)

	local selected = list[selIndex]
	local descLines = selected and GetDescription(selected.wep, descW) or {}
	local extraBelow = ScreenScaleH(9) + #descLines * descLineH

	local maxSide = 0.6
	if count >= 5 then
		maxSide = 2.6
	elseif count >= 3 then
		maxSide = 1.6
	elseif count == 2 then
		maxSide = 1.1
	end
	local mainItem
	for i, item in ipairs(list) do
		local d = WrapDelta(i, WS.Scroll, count)
		local dist = math.abs(d)
		if dist > maxSide then continue end

		local offset = d * spacing + (d > 0 and 1 or -1) * push * math.min(dist, 1)
		if d > 0 then offset = offset + extraBelow * math.min(dist, 1) end
		local a = alpha * math.Clamp(1 - dist * 0.42, 0, 1)

		if dist < 0.5 then
			mainItem = {y = cy + offset, a = a, item = item}
		else
			DrawEntry(item.wep, "HGSelectSide", ScreenScaleH(9), cx, cy + offset, a * 0.8, 1)
		end
	end

	if mainItem then
		DrawEntry(mainItem.item.wep, "HGSelectMain", ScreenScaleH(17), cx, mainItem.y, mainItem.a, 1.5)

		local info = "SLOT " .. (mainItem.item.slot + 1)
		local ammo = AmmoText(ply, mainItem.item.wep)
		if ammo then info = info .. "   ·   " .. ammo end
		local infoY = mainItem.y + ScreenScaleH(15)
		DrawSoftText(info, "HGSelectInfo", cx, infoY, mainItem.a * 0.75, 1)

		for i, line in ipairs(descLines) do
			DrawSoftText(line, "HGSelectDesc", cx, infoY + ScreenScaleH(4) + i * descLineH, mainItem.a * 0.85, 1)
		end
	end
end

-- Changer
local tAcceptKeys = {
    ["slot1"] = 1,
    ["slot2"] = 2,
    ["slot3"] = 3,
    ["slot4"] = 4,
    ["slot5"] = 5,
    ["slot6"] = 6,
}

--[[
    Table:
        [1]	=	Weapon [52][weapon_hands_sh]
        [2]	=	Weapon [117][weapon_bigconsumable]
        [3]	=	Weapon [121][weapon_handcuffs_key]
        [4]	=	Weapon [122][weapon_handcuffs]
        [5]	=	Weapon [123][weapon_traitor_poison1]
        [6]	=	Weapon [124][weapon_traitor_suit]
        [7]	=	Weapon [125][weapon_matches]

    TableFormated:
    [0]:
		[0]	=	Weapon [126][weapon_physgun]
		[1]	=	Weapon [52][weapon_hands_sh]
    [1]:
    [2]:
    [3]:
		[1]	=	Weapon [117][weapon_bigconsumable]
		[2]	=	Weapon [121][weapon_handcuffs_key]
		[3]	=	Weapon [122][weapon_handcuffs]
		[4]	=	Weapon [123][weapon_traitor_poison1]
		[5]	=	Weapon [125][weapon_matches]
    [4]:
    [5]:
		[1]	=	Weapon [124][weapon_traitor_suit]
--]]

local function GetUpper(Weapons)
    if #LocalPlayer():GetWeapons() < 1 then return end
    WS.SelectedSlot = WS.SelectedSlot < 0 and #Weapons or WS.SelectedSlot - 1
    WS.SelectedSlotPos = Weapons[WS.SelectedSlot] and #Weapons[WS.SelectedSlot] or 0

    --print(WS.SelectedSlot, WS.SelectedSlotPos)

    if Weapons[WS.SelectedSlot] == nil or Weapons[WS.SelectedSlot][WS.SelectedSlotPos] == nil then
        GetUpper(Weapons)
    end
end

local function GetDown(Weapons)
    if #LocalPlayer():GetWeapons() < 1 then return end
    WS.SelectedSlot = WS.SelectedSlot > #Weapons and 0 or WS.SelectedSlot + 1
    WS.SelectedSlotPos = 0

    --print(WS.SelectedSlot, WS.SelectedSlotPos)

    if Weapons[WS.SelectedSlot] == nil or Weapons[WS.SelectedSlot][WS.SelectedSlotPos] == nil then
        GetDown(Weapons)
    end
end

local LastSelected = 0

local function get_active_tool(ply, tool)
    local activeWep = ply:GetActiveWeapon()
    if not IsValid(activeWep) or activeWep:GetClass() ~= "gmod_tool" or activeWep.Mode ~= tool then return end
    return activeWep:GetToolObject(tool)
end

local function canUseSelector(ply)
    local wep = ply:GetActiveWeapon()
    local tool = get_active_tool(ply, "submaterial")
    if tool and IsValid(ply:GetEyeTraceNoCursor().Entity) then
        return true
    end

    return IsAiming(ply) or (IsValid(wep) and wep:GetClass() == "weapon_physgun" and ply:KeyDown(IN_ATTACK)) or (lply.organism and lply.organism.pain and lply.organism.pain > 100) or GetGlobalBool("RadialInventory", false)
end

function WS.ChangeSelectionWep( ply, key )
    if not IsValid( ply ) or not ply:Alive() or GetGlobalBool("RadialInventory", false) then return end
    if ply.organism and ply.organism.otrub then return end
    if canUseSelector( ply ) then return end
    --print(canUseSelector( ply ))
    --print("Table")
    --PrintTable( WS.GetWeaponTable( ply ) )
    local iPos = tAcceptKeys[ key ]
    if iPos or key == "invnext" or key == "invprev" or key == "lastinv" then

        local Weapons = WS.GetWeaponTable( ply )

        WS.Show = CurTime() + 4
        local eye = ply:EyeAngles()
        WS.ParBaseYaw = eye.y
        WS.ParBasePitch = eye.p
        WS.ParX = 0
        WS.ParY = 0
        --print(key)
        surface.PlaySound("arc9_eft_shared/weapon_generic_rifle_spin"..math.random(10)..".ogg")
        if iPos then
            iPos = iPos - 1
            if LastSelected ~= iPos then 
                WS.SelectedSlotPos = -1
            end
            WS.SelectedSlotPos = (Weapons[iPos] and LastSelected == iPos and WS.SelectedSlotPos + 1 > #Weapons[iPos] and 0 or math.min( WS.SelectedSlotPos + 1, #Weapons[iPos] )) or 0
            WS.SelectedSlot = iPos
            LastSelected = iPos
            --print(WS.SelectedSlotPos)
            --print(iPos)
            --print( Weapons[WS.SelectedSlot][WS.SelectedSlotPos] )
        elseif key == "invprev" then
            WS.SelectedSlotPos = WS.SelectedSlotPos - 1
            --print(WS.SelectedSlotPos)
            if Weapons[WS.SelectedSlot] and WS.SelectedSlotPos < 0  then
                GetUpper(Weapons)
            end
            --WS.SelectedSlot = Weapons[WS.SelectedSlot] and #Weapons[WS.SelectedSlot] > (WS.SelectedSlotPos + 1) and WS.SelectedSlot + 1 or WS.SelectedSlot + 1 > #Weapons - 1 and 0 or 0
        elseif key == "invnext" then
            WS.SelectedSlotPos = WS.SelectedSlotPos + 1
            --print(WS.SelectedSlotPos)
            if Weapons[WS.SelectedSlot] and WS.SelectedSlotPos > #Weapons[WS.SelectedSlot] then
                GetDown(Weapons)
            end
        elseif key == "lastinv" and IsValid(WS.LastInv) then
            WS.Show = 0
            WS.LastInv = WS.LastInv or "weapon_hands_sh"
            local oldwep = ply:GetActiveWeapon()
            hg.RequestWeaponSwitch( WS.LastInv )
            WS.LastInv = oldwep
        end

    end
end

function WS.SetActuallyWeapon( ply, cmd )
    if not IsValid( ply ) or not ply:Alive() or GetGlobalBool("RadialInventory", false) then return end
    if (cmd:KeyDown( IN_ATTACK ) or cmd:KeyDown( IN_ATTACK2 )) and WS.Show > CurTime() then

        if WS.Selected and WS.Selected > CurTime() then 
            cmd:RemoveKey(IN_ATTACK) 
            cmd:RemoveKey(IN_ATTACK2) 
        else
            cmd:RemoveKey(IN_ATTACK)
            cmd:RemoveKey(IN_ATTACK2) 
            --print(WS.GetSelectedWeapon())
            
            if IsValid(WS.GetSelectedWeapon()) then
                WS.LastInv = WS.LastInv ~= ply:GetActiveWeapon() and WS.LastInv or ply:GetActiveWeapon()
                hg.RequestWeaponSwitch( WS.GetSelectedWeapon() )
            end
            cmd:RemoveKey(IN_ATTACK)
            cmd:RemoveKey(IN_ATTACK2) 

            WS.LastSelectedSlot = WS.SelectedSlot
            WS.LastSelectedSlotPos = WS.SelectedSlotPos
            WS.Selected = CurTime() + 0.2
            WS.Show = CurTime() + 0.2
            surface.PlaySound("arc9_eft_shared/weapon_generic_spin"..math.random(1,10)..".ogg")
        end
    end
end

hook.Add( "PlayerBindPress", "WeaponSelector_PlayerBindPress", WS.ChangeSelectionWep )

hook.Add( "HUDPaint", "WeaponSelector_Draw", function()
    WS.WeaponSelectorDraw( LocalPlayer() )
end)

hook.Add( "StartCommand", "WeaponSelector_StartCommand", WS.SetActuallyWeapon )

local tHideElements = {
    ["CHudWeaponSelection"] = true
}

hook.Add("HUDShouldDraw", "WeaponSelector_HUDShouldDraw", function(sElementName)
    if tHideElements[sElementName] then return false end
end)

-- Я ТАК ЗАДОЛБАЛСЯ ПРОСТО УБЕЙТЕ МЕНЯ ХАХАХАХАХАХАХАХАХАХААХАХАХАХАХАХА
-- ПОЛЧАСА Я ПЫТАЛСЯ СДЕЛАТЬ НОРМЛАЬНОЕ ПЕРЕКЛЮЧЕНИЕ ГОВНА!!!
-- ЗАТО ПОЛУЧИЛОСЬ!!!!
-- УЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭ
--[[
    /\_/\
    |_ _|
    |   |__
   /_|_____\ -- IT'S SO OVER
--]]