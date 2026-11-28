-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike\\cl_cs_buymenu.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local ATTACHMENT_PRICE = 50
local PAGE_SIZE = 6

local CATEGORIES = {
	{name = "PISTOLS", classes = {
		weapon_usp = true, weapon_glock17 = true, weapon_glock18c = true, weapon_p22 = true,
		weapon_px4beretta = true, weapon_pl15 = true, weapon_cz75 = true, weapon_browninghp = true,
	}, sources = {"Pistols"}},
	{name = "SMG", sources = {"Submachine"}},
	{name = "RIFLES", sources = {"Assault", "Carbines"}},
	{name = "SHOTGUNS", sources = {"Shotguns"}},
	{name = "MARKSMAN", sources = {"Marksman/Sniper", "Special"}},
	{name = "MACHINE GUNS", sources = {"Heavy"}},
	{name = "ARMOR", sources = {"Equipment"}},
	{name = "MEDICAL", sources = {"Medical"}},
	{name = "MELEE", sources = {"Melee"}},
}

local MOD_TABS = {
	{id = "sight", name = "SIGHTS"},
	{id = "barrel", name = "MUZZLE"},
	{id = "grip", name = "GRIPS"},
	{id = "underbarrel", name = "TACTICAL"},
	{id = "ammo", name = "AMMO"},
}

local green = Color(150, 205, 80)
local red = Color(220, 70, 60)

local function Money()
	return LocalPlayer():GetNWInt("TDM_Money", 0)
end

local function BuyTimeLeft()
	return (zb.ROUND_START or 0) + zb.GetBuyTime() - CurTime()
end

local function SortByPrice(list)
	table.sort(list, function(a, b)
		if a.price == b.price then return a.name < b.name end
		return a.price < b.price
	end)
end

local function BuildCategories()
	local round = CurrentRound()
	local buyItems = round and round.BuyItems or {}
	local myTeam = LocalPlayer():Team()

	local cats = {}
	local byName = {}
	for i, def in ipairs(CATEGORIES) do
		cats[i] = {name = def.name, def = def, items = {}}
		byName[def.name] = cats[i]
	end

	local ammo = {name = "AMMO", def = {}, items = {}, all = {}, ammo = true}
	local byClass = {}

	local function place(item)
		byClass[item.data.ItemClass] = byClass[item.data.ItemClass] or item

		if item.data.Type == "Ammo" then
			ammo.all[#ammo.all + 1] = item
			return
		end

		for _, cat in ipairs(cats) do
			if cat.def.classes and cat.def.classes[item.data.ItemClass] then
				cat.items[#cat.items + 1] = item
				return
			end
		end
		for _, cat in ipairs(cats) do
			if cat.def.sources and table.HasValue(cat.def.sources, item.category) then
				cat.items[#cat.items + 1] = item
				return
			end
		end

		local name = string.upper(item.category)
		if not byName[name] then
			byName[name] = {name = name, def = {}, items = {}}
			cats[#cats + 1] = byName[name]
		end
		table.insert(byName[name].items, item)
	end

	for categoryName, category in pairs(buyItems) do
		if not istable(category) then continue end
		for itemName, item in pairs(category) do
			if itemName == "Priority" or not istable(item) then continue end
			if item.TeamBased ~= nil and item.TeamBased ~= myTeam then continue end
			place({name = itemName, category = categoryName, data = item, price = tonumber(item.Price) or 0})
		end
	end

	local result = {}
	for _, cat in ipairs(cats) do
		if #cat.items > 0 then
			SortByPrice(cat.items)
			result[#result + 1] = cat
		end
	end
	if #ammo.all > 0 then
		SortByPrice(ammo.all)
		result[#result + 1] = ammo
	end
	return result, byClass, ammo
end

local function AmmoClass(name)
	return "ent_ammo_" .. string.lower(string.Replace(name, " ", ""))
end

local ammoCache = {}

local function AmmoClassesFor(class)
	if ammoCache[class] then return ammoCache[class] end

	local swep = weapons.GetStored(class) and weapons.Get(class)
	local base = swep and swep.Primary and swep.Primary.Ammo
	local list = {}
	if isstring(base) and base ~= "" and base ~= "none" then
		list[1] = AmmoClass(base)
		local variants = swep.AmmoTypes2 and swep.AmmoTypes2[base]
		if istable(variants) then
			for _, variant in ipairs(variants) do
				local cls = istable(variant) and isstring(variant[1]) and AmmoClass(variant[1])
				if cls and not table.HasValue(list, cls) then list[#list + 1] = cls end
			end
		end
	end

	ammoCache[class] = list
	return list
end

local function AmmoItemsFor(class, byClass)
	local items = {}
	for _, cls in ipairs(AmmoClassesFor(class)) do
		if byClass[cls] then items[#items + 1] = byClass[cls] end
	end
	return items
end

local function ItemIcon(class)
	if weapons.GetStored(class) and hg.InvUI and hg.InvUI.GetWeaponIcon then
		return hg.InvUI.GetWeaponIcon(nil, class)
	end

	local ent = scripted_ents.GetStored(class)
	local path = ent and ent.t and ent.t.IconOverride
	if isstring(path) and path ~= "" then return hg.InvUI.GetMaterial(path), false, true end
end

local statCache = {}

local function WeaponStats(class)
	if statCache[class] ~= nil then return statCache[class] end

	local swep = weapons.GetStored(class) and weapons.Get(class)
	if not swep or not swep.Primary or (swep.Primary.ClipSize or -1) <= 0 then
		statCache[class] = false
		return false
	end

	local wait = tonumber(swep.Primary.Wait) or 0.1
	local rpm = wait > 0 and math.Round(60 / wait) or 0
	local recoil = tonumber(swep.WeaponRecoilMul) or 1
	local weight = tonumber(swep.weight) or 1

	local stats = {
		clip = swep.Primary.ClipSize,
		ammo = swep.Primary.Ammo,
		rows = {
			{"DAMAGE", tonumber(swep.Primary.Damage) or 0, 100},
			{"FIRE RATE", rpm, 1200, " RPM"},
			{"RECOIL CONTROL", math.Round((1 - math.Clamp(recoil, 0, 1.5) / 1.5) * 100), 100},
			{"MOBILITY", math.Round(math.Clamp(1 - weight / 10, 0, 1) * 100), 100},
			{"PENETRATION", tonumber(swep.Penetration) or 0, 40},
		},
	}
	statCache[class] = stats
	return stats
end

local function Buy(item, attachment)
	net.Start("tdm_buyitem")
		net.WriteTable({item.category, item.name, attachment})
	net.SendToServer()
end

local quad = {{}, {}, {}, {}}
local quadRev = {{}, {}, {}, {}}

local function DrawRingSegment(cx, cy, r1, r2, a1, a2, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	local steps = math.max(math.ceil((a2 - a1) / 5), 2)
	for i = 0, steps - 1 do
		local s = math.rad(a1 + (a2 - a1) * i / steps)
		local e = math.rad(a1 + (a2 - a1) * (i + 1) / steps)
		quad[1].x, quad[1].y = cx + math.cos(s) * r2, cy + math.sin(s) * r2
		quad[2].x, quad[2].y = cx + math.cos(e) * r2, cy + math.sin(e) * r2
		quad[3].x, quad[3].y = cx + math.cos(e) * r1, cy + math.sin(e) * r1
		quad[4].x, quad[4].y = cx + math.cos(s) * r1, cy + math.sin(s) * r1
		for k = 1, 4 do
			quadRev[k].x, quadRev[k].y = quad[5 - k].x, quad[5 - k].y
		end
		surface.DrawPoly(quad)
		surface.DrawPoly(quadRev)
	end
end

local function DrawCircleLine(cx, cy, r, col)
	surface.SetDrawColor(col)
	local steps = 72
	for i = 0, steps - 1 do
		local a1, a2 = i / steps * math.pi * 2, (i + 1) / steps * math.pi * 2
		surface.DrawLine(cx + math.cos(a1) * r, cy + math.sin(a1) * r, cx + math.cos(a2) * r, cy + math.sin(a2) * r)
	end
end

local function DrawPanelBox(x, y, w, h)
	surface.SetDrawColor(14, 14, 14, 225)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(255, 255, 255, 30)
	surface.DrawOutlinedRect(x, y, w, h, 1)
end

local function DrawStatBar(x, y, w, label, value, max, suffix)
	local labelCol = Color(255, 255, 255, 150)
	draw.SimpleText(label, "CS_Small", x, y, labelCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(tostring(value) .. (suffix or ""), "CS_Small", x + w, y, labelCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

	local barY = y + ScreenScaleH(9)
	local segments = 30
	local segW = w / segments
	local filled = math.Clamp(value / max, 0, 1) * segments
	for i = 0, segments - 1 do
		local col = i < filled and Color(130, 200, 170) or Color(255, 255, 255, 35)
		if i < filled and i > segments * 0.55 then col = Color(150, 205, 80) end
		surface.SetDrawColor(col)
		surface.DrawRect(x + i * segW, barY, math.max(segW - 1, 1), ScreenScaleH(2.5))
	end
	return ScreenScaleH(16)
end

local function PaintButton(self, w, h, text, font, active, disabled)
	self.hover = Lerp(FrameTime() * 14, self.hover or 0, (self:IsHovered() and not disabled) and 1 or 0)
	local fill = active and 60 or (14 + 190 * self.hover)
	surface.SetDrawColor(255, 255, 255, disabled and 8 or fill)
	surface.DrawRect(0, 0, w, h)
	surface.SetDrawColor(active and green or Color(255, 255, 255, disabled and 25 or 70))
	surface.DrawOutlinedRect(0, 0, w, h, 1)
	local c = 255 - 240 * self.hover
	if text then
		draw.SimpleText(text, font or "CS_Small", w / 2, h / 2, disabled and Color(255, 255, 255, 60) or Color(c, c, c), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	return c
end

function hg.OpenCSBuyMenu()
	if IsValid(hg.CSBuyMenu) then
		hg.CSBuyMenu:Remove()
		return
	end

	local ply = LocalPlayer()
	if not ply:Alive() or BuyTimeLeft() <= 0 then
		surface.PlaySound("buttons/button10.wav")
		return
	end

	local CS = zb.CS
	local UI = hg.InvUI
	local teamCol = CS.TeamColor(ply:Team())
	local cats, byClass, ammoCat = BuildCategories()

	local frame = vgui.Create("EditablePanel")
	hg.CSBuyMenu = frame
	frame:SetSize(ScrW(), ScrH())
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(true)
	frame.Cat = nil
	frame.Page = 1
	frame.WheelHover = nil
	frame.SelectedItem = nil
	frame.ModClass = nil
	frame.ModTab = nil
	frame.Flash = 0

	local W, H = ScrW(), ScrH()
	local barH = ScreenScaleH(18)
	local wheelR = math.min(H * 0.3, W * 0.2)
	local innerR = wheelR * 0.19
	local cx, cy = W * 0.29, H * 0.52
	local gap = ScreenScaleH(6)
	local detailX, detailY = W * 0.5, H * 0.17
	local detailW, detailH = W * 0.2, H * 0.5
	local invX, invW = detailX + detailW + gap, W * 0.14
	local invY, invH = detailY, detailH
	local modY = detailY + detailH + gap
	local modW = invX + invW - detailX
	local modH = H - barH - ScreenScaleH(12) - modY

	local function RefreshAmmo()
		if not ammoCat then return end
		local seen, items = {}, {}
		for _, wep in ipairs(ply:GetWeapons()) do
			for _, item in ipairs(AmmoItemsFor(wep:GetClass(), byClass)) do
				if not seen[item] then
					seen[item] = true
					items[#items + 1] = item
				end
			end
		end
		ammoCat.filtered = #items > 0
		ammoCat.items = #items > 0 and items or ammoCat.all
		SortByPrice(ammoCat.items)
	end
	RefreshAmmo()

	local function Entries()
		if not frame.Cat then
			local list = {}
			for i, cat in ipairs(cats) do
				list[i] = {cat = cat}
			end
			return list
		end

		local cat = cats[frame.Cat]
		local list = {}
		local first = (frame.Page - 1) * PAGE_SIZE + 1
		for i = first, math.min(first + PAGE_SIZE - 1, #cat.items) do
			list[#list + 1] = {item = cat.items[i]}
		end
		return list
	end

	local function Pages()
		if not frame.Cat then return 1 end
		return math.max(math.ceil(#cats[frame.Cat].items / PAGE_SIZE), 1)
	end

	local function Geometry(count)
		local span = 360 / math.max(count, 1)
		return -90 - span, span
	end

	local function SectorAt(mx, my, count)
		local dx, dy = mx - cx, my - cy
		local dist = math.sqrt(dx * dx + dy * dy)
		if dist < innerR or dist > wheelR or count == 0 then return end
		local start, span = Geometry(count)
		local angle = math.deg(math.atan2(dy, dx))
		return math.Clamp(math.floor(((angle - start) % 360) / span) + 1, 1, count)
	end

	local function IsOwned(item)
		return item.data.Type ~= "Ammo" and ply:HasWeapon(item.data.ItemClass)
	end

	local function Modifiable(class)
		local item = byClass[class]
		if not item then return false end
		return #hg.GetBuyableAttachments(class) > 0 or #AmmoItemsFor(class, byClass) > 0
	end

	local function Open(index)
		if not cats[index] then return end
		if cats[index].ammo then RefreshAmmo() end
		frame.Cat = index
		frame.Page = 1
		frame.SelectedItem = nil
		surface.PlaySound("shitty/tap-resonant.wav")
	end

	local function Back()
		if frame.Cat then
			frame.Cat = nil
			frame.SelectedItem = nil
		else
			frame:Remove()
		end
	end

	local function Purchase(item, attachment)
		local price = attachment and ATTACHMENT_PRICE or item.price
		if Money() < price then
			surface.PlaySound("buttons/button10.wav")
			return false
		end
		Buy(item, attachment)
		frame.Flash = CurTime()
		surface.PlaySound("shitty/tap_depress.wav")
		timer.Simple(0.3, function()
			if not IsValid(frame) then return end
			RefreshAmmo()
			frame:RebuildInventory(true)
		end)
		return true
	end

	local function TryBuy(item)
		frame.SelectedItem = item
		if IsOwned(item) and Modifiable(item.data.ItemClass) then
			frame:SetModWeapon(item.data.ItemClass)
			surface.PlaySound("shitty/tap-resonant.wav")
			return
		end
		if Purchase(item) and item.data.Type == "Weapon" then
			timer.Simple(0.35, function()
				if IsValid(frame) and ply:HasWeapon(item.data.ItemClass) and Modifiable(item.data.ItemClass) then
					frame:SetModWeapon(item.data.ItemClass)
				end
			end)
		end
	end

	local function RefillAll()
		local bought = false
		for _, wep in ipairs(ply:GetWeapons()) do
			local base = AmmoItemsFor(wep:GetClass(), byClass)[1]
			if base and Money() >= base.price then
				Buy(base)
				bought = true
			end
		end
		if bought then
			frame.Flash = CurTime()
			surface.PlaySound("shitty/tap_depress.wav")
			timer.Simple(0.3, function()
				if IsValid(frame) then frame:RebuildInventory(true) end
			end)
		else
			surface.PlaySound("buttons/button10.wav")
		end
	end

	local function Choose(index)
		local entry = Entries()[index]
		if not entry then return end
		if entry.cat then
			Open(index)
		else
			TryBuy(entry.item)
		end
	end

	local function FocusItem()
		if not frame.Cat then return end
		local entries = Entries()
		local hovered = frame.WheelHover and entries[frame.WheelHover]
		return (hovered and hovered.item) or frame.SelectedItem or (entries[1] and entries[1].item)
	end

	local function DrawDetail()
		DrawPanelBox(detailX, detailY, detailW, detailH)
		local p = ScreenScaleH(6)
		local x, w = detailX + p, detailW - p * 2
		local y = detailY + p

		if not frame.Cat then
			local entry = frame.WheelHover and Entries()[frame.WheelHover]
			local cat = entry and entry.cat
			if not cat then
				draw.SimpleText("SELECT A CATEGORY", "CS_Text", detailX + detailW / 2, detailY + detailH / 2, Color(255, 255, 255, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				return
			end

			draw.SimpleText(cat.name, "CS_Mid", x, y, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + ScreenScaleH(18)
			surface.SetDrawColor(255, 255, 255, 30)
			surface.DrawRect(x, y, w, 1)
			y = y + ScreenScaleH(5)
			if cat.ammo and cat.filtered then
				draw.SimpleText("FOR YOUR WEAPONS", "CS_Small", x, y, green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				y = y + ScreenScaleH(11)
			end
			for _, item in ipairs(cat.items) do
				if y > detailY + detailH - ScreenScaleH(12) then break end
				local affordable = Money() >= item.price
				local owned = IsOwned(item)
				draw.SimpleText(UI.FitText(item.name, "CS_Small", w * 0.7), "CS_Small", x, y, owned and green or Color(255, 255, 255, affordable and 220 or 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				draw.SimpleText(owned and "OWNED" or ("$" .. item.price), "CS_Small", x + w, y, owned and green or (affordable and green or red), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
				y = y + ScreenScaleH(10)
			end
			return
		end

		local cat = cats[frame.Cat]
		local item = FocusItem()
		draw.SimpleText(cat.name, "CS_Mid", x, y, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		y = y + ScreenScaleH(17)
		surface.SetDrawColor(255, 255, 255, 30)
		surface.DrawRect(x, y, w, 1)
		y = y + ScreenScaleH(4)
		if not item then return end

		local imageH = w * 0.42
		surface.SetDrawColor(255, 255, 255, 14)
		surface.DrawRect(x, y, w, imageH)
		draw.SimpleText(UI.FitText(item.name, "CS_Text", w - p * 2), "CS_Text", x + p, y + p, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		local icon, isTexture, quadIcon = ItemIcon(item.data.ItemClass)
		if icon then
			UI.DrawIcon(icon, isTexture, quadIcon, x + p, y + ScreenScaleH(14), w - p * 2, imageH - ScreenScaleH(18), color_white)
		end
		y = y + imageH + ScreenScaleH(6)

		local function Line(label, value, col)
			draw.SimpleText(label, "CS_Small", x, y, Color(255, 255, 255, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(value, "CS_Text", x + w, y - ScreenScaleH(1), col or color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			y = y + ScreenScaleH(11)
		end

		local owned = IsOwned(item)
		local affordable = Money() >= item.price
		Line("COST:", "$" .. item.price, affordable and color_white or red)

		local stats = WeaponStats(item.data.ItemClass)
		if stats then
			Line("AMMO:", stats.clip .. " · " .. tostring(stats.ammo or "?"))
			Line("STATUS:", owned and "OWNED · CLICK TO MODIFY" or "CLICK TO BUY", owned and green or color_white)
			y = y + ScreenScaleH(3)
			surface.SetDrawColor(255, 255, 255, 30)
			surface.DrawRect(x, y, w, 1)
			y = y + ScreenScaleH(5)
			for _, row in ipairs(stats.rows) do
				if y > detailY + detailH - ScreenScaleH(16) then break end
				y = y + DrawStatBar(x, y, w, row[1], row[2], row[3], row[4])
			end
		elseif item.data.Type == "Ammo" then
			Line("ROUNDS:", tostring(item.data.Amount or "?"))
			local users = {}
			for _, wep in ipairs(ply:GetWeapons()) do
				if table.HasValue(AmmoClassesFor(wep:GetClass()), item.data.ItemClass) then
					users[#users + 1] = language.GetPhrase(wep:GetPrintName())
				end
			end
			Line("FITS:", #users > 0 and UI.FitText(table.concat(users, ", "), "CS_Text", w * 0.7) or "—", #users > 0 and green or nil)
		else
			Line("TYPE:", item.data.Type and string.upper(item.data.Type) or "ITEM")
			Line("STATUS:", owned and "OWNED" or "CLICK TO BUY", owned and green or color_white)
		end
	end

	function frame:Paint(w, h)
		surface.SetDrawColor(0, 0, 0, 185)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(255, 255, 255, 25)
		surface.DrawRect(0, H * 0.13, w, 1)
		surface.DrawRect(0, h - barH - ScreenScaleH(8), w, 1)

		draw.SimpleText(frame.Cat and ("SELECT " .. cats[frame.Cat].name) or "BUY MENU", "CS_Big", W * 0.04, H * 0.15, Color(255, 255, 255, 170), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local left = math.max(BuyTimeLeft(), 0)
		draw.SimpleText("Buy Time Left : " .. string.FormattedTime(left, "%02i:%02i"), "CS_Mid", detailX + modW / 2, H * 0.1, left < 10 and red or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local flash = math.Clamp(1 - (CurTime() - frame.Flash) / 0.5, 0, 1)
		draw.SimpleText("$" .. Money(), "CS_Money", W * 0.04, H * 0.22, Color(Lerp(flash, green.r, 255), Lerp(flash, green.g, 255), Lerp(flash, green.b, 255)), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local entries = Entries()
		local count = #entries
		local mx, my = self:CursorPos()
		self.WheelHover = SectorAt(mx, my, count)
		local start, span = Geometry(count)

		DrawRingSegment(cx, cy, innerR, wheelR, 0, 360, Color(16, 16, 16, 225))

		for i, entry in ipairs(entries) do
			local a1 = start + (i - 1) * span
			local a2 = a1 + span
			local hover = self.WheelHover == i
			local selected = entry.item and self.SelectedItem == entry.item
			if hover or selected then
				DrawRingSegment(cx, cy, innerR, wheelR, a1, a2, Color(255, 255, 255, hover and 55 or 30))
			end

			local mid = math.rad(a1 + span / 2)
			local lx, ly = cx + math.cos(mid) * wheelR * 0.63, cy + math.sin(mid) * wheelR * 0.63

			if entry.cat then
				draw.SimpleText(entry.cat.name, "CS_Text", lx, ly, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			else
				local item = entry.item
				local owned = IsOwned(item)
				local affordable = Money() >= item.price
				draw.SimpleText(owned and "OWNED" or ("$" .. item.price), "CS_Text", lx, ly - ScreenScaleH(5), (owned or affordable) and green or red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				draw.SimpleText(UI.FitText(item.name, "CS_Small", wheelR * 0.55), "CS_Small", lx, ly + ScreenScaleH(5), Color(255, 255, 255, (owned or affordable) and 255 or 120), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			local key = i <= 9 and tostring(i) or (i == 10 and "0" or "")
			draw.SimpleText(key, "CS_Small", cx + math.cos(mid) * innerR * 1.5, cy + math.sin(mid) * innerR * 1.5, Color(255, 255, 255, 140), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			local edge = math.rad(a1)
			surface.SetDrawColor(255, 255, 255, 50)
			surface.DrawLine(cx + math.cos(edge) * innerR, cy + math.sin(edge) * innerR, cx + math.cos(edge) * wheelR, cy + math.sin(edge) * wheelR)
		end

		DrawCircleLine(cx, cy, wheelR, Color(255, 255, 255, 150))
		DrawCircleLine(cx, cy, innerR, Color(255, 255, 255, 150))
		DrawRingSegment(cx, cy, 0, innerR * 0.94, 0, 360, Color(teamCol.r * 0.3, teamCol.g * 0.3, teamCol.b * 0.3, 240))
		local emblem = innerR * 1.3
		if not CS.DrawTeamIcon(ply:Team(), cx - emblem / 2, cy - emblem / 2, emblem) then
			draw.SimpleText(ply:Team() == 1 and "CT" or "T", "CS_Mid", cx, cy, teamCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local pages = Pages()
		if pages > 1 then
			draw.SimpleText("PAGE " .. frame.Page .. " / " .. pages .. "    [Q] PREV   [E] NEXT", "CS_Small", cx, cy + wheelR + ScreenScaleH(10), Color(255, 255, 255, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		DrawDetail()
		DrawPanelBox(invX, invY, invW, invH)

		surface.SetDrawColor(0, 0, 0, 200)
		surface.DrawRect(0, h - barH, w, barH)
		local hint = "[1-9] Select    [RMB] Back    [R] Refill ammo"
		if pages > 1 then hint = hint .. "    [Q] [E] Page" end
		draw.SimpleText(hint, "CS_Text", W * 0.5, h - barH / 2, Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local function FooterButton(text, x, onClick, visible)
		local btn = vgui.Create("DButton", frame)
		btn:SetText("")
		surface.SetFont("CS_Text")
		local tw = surface.GetTextSize(text)
		btn:SetSize(tw + ScreenScaleH(24), barH - ScreenScaleH(4))
		btn:SetPos(x, H - barH + ScreenScaleH(2))
		function btn:Paint(w, h)
			if visible and not visible() then return end
			PaintButton(self, w, h, text, "CS_Text")
		end
		function btn:DoClick()
			if visible and not visible() then return end
			surface.PlaySound("shitty/tap-resonant.wav")
			onClick()
		end
		return btn
	end

	FooterButton("BACK", ScreenScaleH(10), Back, function() return frame.Cat ~= nil end)
	local closeBtn = FooterButton("CLOSE", 0, function() frame:Remove() end)
	closeBtn:SetX(W - closeBtn:GetWide() - ScreenScaleH(10))

	local wheelBtn = vgui.Create("DButton", frame)
	wheelBtn:SetText("")
	wheelBtn:SetPos(cx - wheelR, cy - wheelR)
	wheelBtn:SetSize(wheelR * 2, wheelR * 2)
	wheelBtn.Paint = function() end
	function wheelBtn:DoClick()
		local mx, my = frame:CursorPos()
		local index = SectorAt(mx, my, #Entries())
		if index then Choose(index) end
	end
	function wheelBtn:DoRightClick()
		Back()
	end
	function wheelBtn:OnMouseWheeled(delta)
		if not frame.Cat then return end
		frame.Page = math.Clamp(frame.Page - delta, 1, Pages())
		return true
	end

	function frame:OnMousePressed(code)
		if code == MOUSE_RIGHT then Back() end
	end

	local p = ScreenScaleH(6)

	local invHeader = vgui.Create("DPanel", frame)
	invHeader:SetPos(invX, invY)
	invHeader:SetSize(invW, ScreenScaleH(20))
	function invHeader:Paint(w, h)
		draw.SimpleText("INVENTORY", "CS_Text", p, p, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		surface.SetDrawColor(255, 255, 255, 30)
		surface.DrawRect(p, h - 1, w - p * 2, 1)
	end

	local refill = vgui.Create("DButton", invHeader)
	refill:SetText("")
	surface.SetFont("CS_Small")
	refill:SetSize(surface.GetTextSize("REFILL ALL") + ScreenScaleH(10), ScreenScaleH(11))
	refill:SetPos(invW - refill:GetWide() - p, ScreenScaleH(5))
	function refill:Paint(w, h) PaintButton(self, w, h, "REFILL ALL") end
	refill.DoClick = RefillAll

	local invScroll = vgui.Create("DScrollPanel", frame)
	invScroll:SetPos(invX + ScreenScaleH(3), invY + ScreenScaleH(23))
	invScroll:SetSize(invW - ScreenScaleH(6), invH - ScreenScaleH(26))
	if UI.StyleScroll then UI.StyleScroll(invScroll) end

	local invSignature

	function frame:RebuildInventory(force)
		local weps = {}
		for _, wep in ipairs(ply:GetWeapons()) do
			local class = wep:GetClass()
			if class == "weapon_hands_sh" or (UI.Blacklist and UI.Blacklist[class]) then continue end
			weps[#weps + 1] = wep
		end

		local sig = {}
		for i, wep in ipairs(weps) do sig[i] = wep:EntIndex() end
		sig = table.concat(sig, ",")
		if not force and sig == invSignature then return end
		invSignature = sig

		invScroll:Clear()
		local rowH = ScreenScaleH(30)
		for _, wep in ipairs(weps) do
			local class = wep:GetClass()
			local ammoItem = AmmoItemsFor(class, byClass)[1]
			local canMod = Modifiable(class)

			local row = invScroll:Add("DButton")
			row:SetText("")
			row:Dock(TOP)
			row:SetTall(rowH)
			row:DockMargin(0, 0, 0, ScreenScaleH(3))
			function row:Paint(w, h)
				if not IsValid(wep) then return end
				local active = frame.ModClass == class
				self.hover = Lerp(FrameTime() * 14, self.hover or 0, (self:IsHovered() and canMod) and 1 or 0)
				surface.SetDrawColor(255, 255, 255, active and 40 or (8 + 30 * self.hover))
				surface.DrawRect(0, 0, w, h)
				if active then
					surface.SetDrawColor(green)
					surface.DrawRect(0, 0, 2, h)
				end

				local icon, isTexture, quadIcon = UI.GetWeaponIcon(wep, class)
				if icon then
					UI.DrawIcon(icon, isTexture, quadIcon, ScreenScaleH(4), ScreenScaleH(2), w * 0.6, h - ScreenScaleH(13), Color(220, 205, 160))
				end
				draw.SimpleText(UI.FitText(language.GetPhrase(wep:GetPrintName()), "CS_Small", w * 0.62), "CS_Small", ScreenScaleH(4), h - ScreenScaleH(2), Color(255, 255, 255, 190), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

				if wep.GetPrimaryAmmoType and wep:GetPrimaryAmmoType() >= 0 and wep:GetMaxClip1() > 0 then
					draw.SimpleText(wep:Clip1() .. " / " .. ply:GetAmmoCount(wep:GetPrimaryAmmoType()), "CS_Small", w - ScreenScaleH(4), ScreenScaleH(3), color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
				end
			end
			function row:DoClick()
				if not canMod then return end
				frame:SetModWeapon(class)
				surface.PlaySound("shitty/tap-resonant.wav")
			end

			if ammoItem then
				local ammoBtn = vgui.Create("DButton", row)
				ammoBtn:SetText("")
				local label = "+AMMO $" .. ammoItem.price
				surface.SetFont("CS_Small")
				ammoBtn:SetSize(surface.GetTextSize(label) + ScreenScaleH(8), ScreenScaleH(11))
				function row:PerformLayout(w, h)
					ammoBtn:SetPos(w - ammoBtn:GetWide() - ScreenScaleH(3), h - ammoBtn:GetTall() - ScreenScaleH(3))
				end
				function ammoBtn:Paint(w, h)
					PaintButton(self, w, h, label, "CS_Small", false, Money() < ammoItem.price)
				end
				function ammoBtn:DoClick()
					Purchase(ammoItem)
				end
			end
		end
	end

	local modPanel = vgui.Create("DPanel", frame)
	modPanel:SetPos(detailX, modY)
	modPanel:SetSize(modW, modH)
	function modPanel:Paint(w, h)
		DrawPanelBox(0, 0, w, h)
		if not frame.ModClass then
			draw.SimpleText("CLICK AN OWNED WEAPON TO MODIFY IT", "CS_Text", w / 2, h / 2, Color(255, 255, 255, 90), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end
		local item = byClass[frame.ModClass]
		draw.SimpleText("MODIFY  ·  " .. (item and item.name or frame.ModClass), "CS_Text", p, ScreenScaleH(4), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		local note = frame.ModTab == "ammo" and "AMMO PACKS" or ("$" .. ATTACHMENT_PRICE .. " EACH")
		draw.SimpleText(note, "CS_Small", w - p, ScreenScaleH(5), Color(255, 255, 255, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
	end

	local tabBar = vgui.Create("DPanel", modPanel)
	tabBar:Dock(TOP)
	tabBar:SetTall(ScreenScaleH(14))
	tabBar:DockMargin(p, ScreenScaleH(17), p, ScreenScaleH(4))
	tabBar.Paint = function() end

	local modScroll = vgui.Create("DScrollPanel", modPanel)
	modScroll:Dock(FILL)
	modScroll:DockMargin(p, 0, p, ScreenScaleH(4))
	if UI.StyleScroll then UI.StyleScroll(modScroll) end

	local modLayout = vgui.Create("DIconLayout", modScroll)
	modLayout:Dock(TOP)
	modLayout:SetSpaceX(ScreenScaleH(3))
	modLayout:SetSpaceY(ScreenScaleH(3))

	local function Installed(wep, placement, att)
		local atts = wep.attachments or wep:GetNetVar("attachments")
		local slot = atts and atts[placement]
		return istable(slot) and slot[1] == att
	end

	local function ModOptions(class)
		local groups = {}
		for _, entry in ipairs(hg.GetBuyableAttachments(class)) do
			groups[entry.placement] = groups[entry.placement] or {}
			table.insert(groups[entry.placement], entry)
		end
		local ammo = AmmoItemsFor(class, byClass)
		if #ammo > 0 then groups.ammo = ammo end
		return groups
	end

	local function Chip(text, sub, isActive, isDisabled, onClick)
		surface.SetFont("CS_Small")
		local tw = surface.GetTextSize(text)
		local sw = sub and surface.GetTextSize(sub) or 0
		local chip = modLayout:Add("DButton")
		chip:SetText("")
		chip:SetSize(tw + sw + ScreenScaleH(sub and 16 or 10), ScreenScaleH(14))
		function chip:Paint(w, h)
			local active, disabled = isActive(), isDisabled()
			local c = PaintButton(self, w, h, nil, nil, active, disabled)
			local col = active and green or (disabled and Color(255, 255, 255, 60) or Color(c, c, c))
			draw.SimpleText(text, "CS_Small", ScreenScaleH(5), h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if sub then
				draw.SimpleText(sub, "CS_Small", w - ScreenScaleH(5), h / 2, active and green or (disabled and red or green), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end
		chip.DoClick = onClick
	end

	function frame:RebuildMod()
		tabBar:Clear()
		modLayout:Clear()

		local class = self.ModClass
		local wep = class and ply:GetWeapon(class)
		local item = class and byClass[class]
		if not IsValid(wep) or not item then
			self.ModClass = nil
			return
		end

		local groups = ModOptions(class)
		if not self.ModTab or not groups[self.ModTab] then
			for _, tab in ipairs(MOD_TABS) do
				if groups[tab.id] then
					self.ModTab = tab.id
					break
				end
			end
		end

		for _, tab in ipairs(MOD_TABS) do
			local list = groups[tab.id]
			if not list then continue end
			local label = tab.name .. "  " .. #list
			surface.SetFont("CS_Small")
			local btn = vgui.Create("DButton", tabBar)
			btn:SetText("")
			btn:Dock(LEFT)
			btn:DockMargin(0, 0, ScreenScaleH(3), 0)
			btn:SetWide(surface.GetTextSize(label) + ScreenScaleH(14))
			function btn:Paint(w, h)
				PaintButton(self, w, h, label, "CS_Small", frame.ModTab == tab.id)
			end
			function btn:DoClick()
				frame.ModTab = tab.id
				frame:RebuildMod()
				surface.PlaySound("shitty/tap-resonant.wav")
			end
		end

		local list = groups[self.ModTab] or {}
		if self.ModTab == "ammo" then
			for _, ammoItem in ipairs(list) do
				Chip(ammoItem.name, "$" .. ammoItem.price,
					function() return false end,
					function() return Money() < ammoItem.price end,
					function() Purchase(ammoItem) end)
			end
			return
		end

		for _, entry in ipairs(list) do
			local att, placement = entry.att, entry.placement
			local name = (hg.attachmentslaunguage and hg.attachmentslaunguage[att]) or att
			Chip(name, nil,
				function() return IsValid(wep) and Installed(wep, placement, att) end,
				function() return Money() < ATTACHMENT_PRICE end,
				function()
					if not IsValid(wep) or Installed(wep, placement, att) then return end
					Purchase(item, att)
				end)
		end
	end

	function frame:SetModWeapon(class)
		if self.ModClass ~= class then self.ModTab = nil end
		self.ModClass = class
		self:RebuildMod()
	end


	function frame:OnRemove()
		if hg.CSBuyMenu == self then hg.CSBuyMenu = nil end
	end

	function frame:Think()
		if not ply:Alive() or BuyTimeLeft() <= 0 or not zb.UsesCSBuyMenu() then
			self:Remove()
			return
		end

		if self.PollKeys then
			self:PollKeys()
			if not IsValid(self) then return end
		end

		if (self.NextRefresh or 0) < CurTime() then
			self.NextRefresh = CurTime() + 0.4
			self:RebuildInventory()
			if self.ModClass and not ply:HasWeapon(self.ModClass) then
				self.ModClass = nil
				self:RebuildMod()
			end
		end
	end

	local spareBind = input.LookupBinding("gm_showspare1")
	local spareKey = spareBind and input.GetKeyCode(spareBind) or KEY_F3
	if not spareKey or spareKey <= 0 then spareKey = KEY_F3 end

	local function HandleKey(code)
		if code == spareKey then
			frame:Remove()
			return
		end

		if code == KEY_BACKSPACE then
			Back()
			return
		end

		if code == KEY_R then
			RefillAll()
			return
		end

		if code == KEY_Q then
			frame.Page = math.max(frame.Page - 1, 1)
			return
		elseif code == KEY_E then
			frame.Page = math.min(frame.Page + 1, Pages())
			return
		end

		local num = code - KEY_0
		if num == 0 then num = 10 end
		if num < 1 or num > 10 then return end
		Choose(num)
	end

	local watchedKeys = {spareKey, KEY_BACKSPACE, KEY_R, KEY_Q, KEY_E}
	for code = KEY_0, KEY_9 do watchedKeys[#watchedKeys + 1] = code end
	for code = KEY_PAD_0, KEY_PAD_9 do watchedKeys[#watchedKeys + 1] = code end

	local keyState = {}
	for _, code in ipairs(watchedKeys) do keyState[code] = input.IsKeyDown(code) end

	function frame:PollKeys()
		if vgui.GetKeyboardFocus() and vgui.GetKeyboardFocus() ~= self then return end
		for _, code in ipairs(watchedKeys) do
			local down = input.IsKeyDown(code)
			if down and not keyState[code] then
				keyState[code] = true
				local mapped = code
				if code >= KEY_PAD_0 and code <= KEY_PAD_9 then mapped = KEY_0 + (code - KEY_PAD_0) end
				HandleKey(mapped)
				if not IsValid(self) then return end
			elseif not down then
				keyState[code] = false
			end
		end
	end

	frame:RebuildInventory(true)
end

local function CloseOnEscape()
	if not IsValid(hg.CSBuyMenu) then return end
	hg.CSBuyMenu:Remove()
	return false
end

hook.Add("OnPauseMenuShow", "CS_BuyMenuEscape", CloseOnEscape)
hook.Add("OnShowZCityPause", "CS_BuyMenuEscape", CloseOnEscape)

hook.Remove("PlayerButtonDown", "CS_BuyMenuKey")
