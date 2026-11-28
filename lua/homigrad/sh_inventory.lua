-- "addons\\loop\\lua\\homigrad\\sh_inventory.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
-- need to rewrite this shit, make cool gui, also rewrite serverside
hg.TraitorLoot = {
	["weapon_sogknife"] = 10,
	["weapon_buck200knife"] = 10,
	["weapon_hg_shuriken"] = 9,
	["weapon_p22"] = 9,
	["weapon_traitor_ied"] = 8,
	["weapon_traitor_poison1"] = 7,
	["weapon_traitor_poison2"] = 6,
	["weapon_traitor_poison3"] = 5,
	["weapon_hg_smokenade_tpik"] = 4,
	["weapon_hg_rgd_tpik"] = 3,
	["weapon_walkie_talkie"] = 2,
	["weapon_adrenaline"] = 1,
	["hg_flashlight"] = 1,
}

if CLIENT then
	hook.Add("Player_Death","foundloot",function(ply)
		if IsValid(ply.FakeRagdoll) then ply.FakeRagdoll.foundloot = table.Copy(ply.foundloot) end
		ply.foundloot = {}
	end)

	local OpenInv
	net.Receive("should_open_inv", function()
		local ent = net.ReadEntity()
		OpenInv(ent)
	end)

	local colRed = Color(255, 0, 0, 255)
	local colBlack2 = Color(100, 100, 100)
	local colBlack3 = Color(50, 50, 50, 120)
	local colBlue = Color(150, 150, 150)
	local buttons = {}
	local function nameThings(i, thing)
		local weps = weapons.Get(i)
		local entss = scripted_ents.Get(i)
		if weps then return weps.PrintName end
		if entss then return entss.PrintName end
		if hg.armor and hg.armor[i] and hg.armor[i][thing] then return thing end
		if hg.attachmentslaunguage and hg.attachmentslaunguage[thing] then return thing end
		if i == "Money" then return "Money, " .. tostring(thing) .. "$" end
		local tryEnt = Entity(thing)
		if tryEnt and IsValid(tryEnt) then return tryEnt.PrintName end
		return tostring(i)
	end

	local function getIconThing(i, thing, tab)
		if tab == "Weapons" and weapons.Get(i) then
			local GunTable = weapons.Get(i)
			--print(GunTable.WepSelectIcon2)
			local Icon = (GunTable.WepSelectIcon2 ~= nil and GunTable.WepSelectIcon2) or GunTable.WepSelectIcon
			local Overide = GunTable.WepSelectIcon2 == nil and true or false
			local HaveIcon = true
			return Icon, HaveIcon, Overide, GunTable.WepSelectIcon2box
		end

		if tab == "Equipment" and IsValid(Entity(thing)) then
			local EquipTable = Entity(thing)
			--print(GunTable.WepSelectIcon2)
			local Icon = EquipTable.IconOverride
			local HaveIcon = true

			if string.len(Icon) < 1 then return end
			return Icon, HaveIcon, false, true
		end

		if tab == "Attachments" and hg.attachmentsIcons[thing] then
			local AttIcon = hg.attachmentsIcons[thing]
			local HaveIcon = true
			return AttIcon, HaveIcon, false, true
		end

		if tab == "Armor" then
			local AttIcon = hg.armorIcons[thing]
			local HaveIcon = true
			return AttIcon, HaveIcon, false, true
		end

		if tab == "Money" then
			local AttIcon = "scrappers/money_icon.png"
			local HaveIcon = true
			return AttIcon, HaveIcon, false
		end
	end

	local functions2 = {
		["Weapons"] = function(ply, ent, wep)
			if true then return true end
		end,
		["Ammo"] = function(ply, ent, ammo, amt)
			if true then return true end
		end,
		["Armor"] = function(ply, ent, placement, armor)
			if hg.armor[placement][armor].nodrop then return false end
			if true then return true end
		end,
		["Attachments"] = function(ply, ent, att, tbl)
			if true then return true end
		end,
		["Equipment"] = function(ply, ent, att, tbl)
			if true then return true end
		end,
		["Money"] = function(ply, ent)
			if true then return true end
		end,
	}

	local functions = {
		["Weapons"] = function(ply, ent, wep)
			local weapon = weapons.Get(wep)
			if (ent:IsPlayer() and IsValid(ent:GetActiveWeapon()) and ent:GetActiveWeapon() == wep) then return end
			--if not hg.weaponInv.CanInsert(ply, weapon) or ply:HasWeapon(wep) then return false end
			return true
		end,
		["Ammo"] = function(ply, ent, ammo, amt)
			if true then return true end
		end,
		["Armor"] = function(ply, ent, placement, armor)
			local armors = ply:GetNetVar("Armor",{})
			if armors[placement] then return false end
			if true then return true end
		end,
		["Attachments"] = function(ply, ent, att, tbl)
			if true then return true end
		end,
		["Equipment"] = function(ply, ent, att, tbl)
			if true then return true end
		end,
		["Money"] = function(ply, ent)
			if true then return true end
		end,
	}

	local cooldown = 0

	local function TakeItem(tblIndex, thing, item, owner)
		local item = istable(item) and item or {item}

		net.Start("ply_take_item")
			net.WriteString(tblIndex)
			net.WriteString(thing)
			net.WriteTable(item)
			net.WriteEntity(owner)
		net.SendToServer()
	end

	local function PutItem(tab, key, owner)
		net.Start("ply_put_item")
			net.WriteString(tab)
			net.WriteString(tostring(key))
			net.WriteEntity(owner)
		net.SendToServer()
	end

	local plyMenu
	BlurBackground = BlurBackground or hg.DrawBlur

	hook.Add("OnNetVarSet", "inventory_netvar", function(index, key, var)
		if not IsValid(plyMenu) then return end
		if key ~= "Inventory" and key ~= "Armor" and key ~= "zc_equipment" then return end

		if index == plyMenu.entindex then
			timer.Create("HGInv_RebuildLoot", 0, 1, function()
				if IsValid(plyMenu) and plyMenu.RebuildLoot then plyMenu:RebuildLoot() end
			end)
		end

		if index == LocalPlayer():EntIndex() then
			timer.Create("HGInv_RebuildOwn", 0, 1, function()
				if IsValid(plyMenu) and plyMenu.RebuildOwn then plyMenu:RebuildOwn() end
			end)
		end
	end)

	local tabTags = {
		["Weapons"] = "WEAPON",
		["Ammo"] = "AMMO",
		["Armor"] = "ARMOR",
		["Attachments"] = "ATTACHMENT",
		["Equipment"] = "GEAR",
		["Money"] = "CASH",
	}

	local ownOrder = {["Weapons"] = 1, ["Armor"] = 2, ["Equipment"] = 3, ["Ammo"] = 4}

	OpenInv = function(ent)
		if IsValid(plyMenu) then
			plyMenu:Remove()
			plyMenu = nil
		end

		cooldown = CurTime()

		if not IsValid(ent) then return end
		if not ent:GetNetVar("Inventory") then return end

		local UI = hg.InvUI
		local C = UI.Col
		local ply = LocalPlayer()

		local nameStr = "CONTAINER"
		if ent:IsPlayer() or ent:IsRagdoll() then
			nameStr = ent:GetPlayerName() or string.NiceName(ent:GetClass())
		end
		nameStr = string.upper(nameStr)
		local canStore = not ent:IsPlayer()

		local sizeX, sizeY = math.Clamp(ScrW() * 0.66, 760, 1280), math.Clamp(ScrH() * 0.5, 420, 720)
		local pad = ScreenScaleH(6)
		local headerH = ScreenScaleH(32)
		local footerH = ScreenScaleH(18)
		local split = math.floor(sizeX * 0.6)
		local boxGap = ScreenScaleH(5)
		local leftW = split - math.floor(boxGap / 2)
		local rightX = split + math.ceil(boxGap / 2)
		local areaY = headerH + ScreenScaleH(4)
		local areaH = sizeY - areaY - footerH
		local rowH = ScreenScaleH(21)

		plyMenu = vgui.Create("ZFrame")
		plyMenu.ent = ent
		plyMenu.entindex = ent:EntIndex()

		plyMenu:SetTitle("")
		plyMenu:SetSize(sizeX, sizeY)
		plyMenu:Center()
		plyMenu:MakePopup()
		plyMenu:SetKeyBoardInputEnabled(false)
		plyMenu:ShowCloseButton(false)
		plyMenu:SetVisible(true)
		plyMenu.Created = CurTime()
		plyMenu.revealAt = {}
		plyMenu.revealQueue = 0
		plyMenu.lootButtons = {}
		plyMenu.ownCount = 0

		local searchEnd

		local function RevealedCount()
			local n = 0
			for _, btn in ipairs(plyMenu.lootButtons) do
				if IsValid(btn) and not btn.pending then n = n + 1 end
			end
			return n
		end

		plyMenu.Paint = function(self, w, h)
			UI.DrawBox(0, 0, leftW, h, self)
			UI.DrawBox(rightX, 0, w - rightX, h, self)

			local searching = searchEnd and searchEnd > CurTime()
			UI.DrawHeader(pad, pad, headerH - pad * 2, nameStr, nil, split * 0.6)
			local subY = headerH - pad
			local subX = pad + ScreenScaleH(7)
			if searching then
				local a = 155 + math.sin(CurTime() * 8) * 100
				draw.SimpleText("SEARCHING", "HGInv_Sub", subX, subY, ColorAlpha(C.text, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			else
				draw.SimpleText(string.format("INVENTORY · %02d ITEMS", RevealedCount()), "HGInv_Sub", subX, subY, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			end

			local lineY = headerH - ScreenScaleH(3)
			surface.SetDrawColor(C.line)
			surface.DrawRect(pad, lineY, leftW - pad * 2, 1)
			if searchEnd then
				local frac = math.Clamp((CurTime() - self.Created) / math.max(searchEnd - self.Created, 0.01), 0, 1)
				surface.SetDrawColor(C.accent)
				surface.DrawRect(pad, lineY - 1, (leftW - pad * 2) * frac, 3)
			end

			UI.DrawHeader(rightX + pad, pad, headerH - pad * 2, "YOU", string.format("YOUR INVENTORY · %02d", self.ownCount), w - rightX - pad * 4)
			surface.SetDrawColor(C.line)
			surface.DrawRect(rightX + pad, lineY, w - rightX - pad * 2, 1)

			local fy = h - footerH / 2
			UI.DrawHints({{"LMB", "TAKE"}}, pad, fy)
			UI.DrawHints(canStore and {{"LMB", "STORE"}} or {{"CAN'T STORE HERE"}}, rightX + pad, fy)
		end

		function plyMenu:Think()
			local ent = self.ent
			if not IsValid(ent) then self:Close() return end
			if LocalPlayer().organism.otrub or not LocalPlayer():Alive() then self:Remove() return end
			if (ent:GetPos() - LocalPlayer():GetPos()):LengthSqr() > 125^2 then self:Remove() return end
			if ent:IsPlayer() and not IsValid(ent.FakeRagdoll) and not IsValid(ent:GetNWEntity("FakeRagdoll")) then self:Remove() return end
			if (self.nextSigCheck or 0) > CurTime() or not self.RebuildOwn then return end
			self.nextSigCheck = CurTime() + 0.15
			if UI.GetOwnSignature(LocalPlayer()) ~= self.ownSignature then self:RebuildOwn() end
		end

		local closeSize = ScreenScaleH(12)
		UI.CreateCloseButton(plyMenu, sizeX - pad - closeSize, pad, closeSize, function() plyMenu:Close() end)

		local lootW = leftW - pad * 2
		local lootScroll = vgui.Create("DScrollPanel", plyMenu)
		lootScroll:SetPos(pad, areaY)
		lootScroll:SetSize(lootW, areaH)
		UI.StyleScroll(lootScroll)

		function lootScroll:Paint(w, h)
			if RevealedCount() > 0 then return end
			if searchEnd and searchEnd > CurTime() then
				local barW = w * 0.25
				local t = (CurTime() * 0.8) % 1
				surface.SetDrawColor(C.line)
				surface.DrawRect(w / 2 - barW / 2, h / 2 + ScreenScaleH(8), barW, 2)
				surface.SetDrawColor(C.accent)
				surface.DrawRect(w / 2 - barW / 2 + (barW - barW * 0.3) * (0.5 + math.sin(t * math.pi * 2) * 0.5), h / 2 + ScreenScaleH(8), barW * 0.3, 2)
				draw.SimpleText("SEARCHING", "HGInv_Item", w / 2, h / 2, C.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			else
				draw.SimpleText("NOTHING FOUND", "HGInv_Item", w / 2, h / 2, C.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		local ownScroll = vgui.Create("DScrollPanel", plyMenu)
		ownScroll:SetPos(rightX + pad, areaY)
		ownScroll:SetSize(sizeX - rightX - pad * 2, areaH)
		UI.StyleScroll(ownScroll)
		function ownScroll:Paint(w, h)
			if plyMenu.ownCount > 0 then return end
			draw.SimpleText("EMPTY", "HGInv_Item", w / 2, h / 2, C.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local sbarW = ScreenScaleH(3)
		local gap = ScreenScaleH(3)
		local cols = 4
		local colWide = math.floor((lootW - sbarW - gap) / cols)
		local tileW = colWide - gap
		local tileH = math.floor(tileW * 1.12)

		local function CreateLootTile(grid, tab, i, thing)
			local thing1 = istable(thing) and thing or {thing}
			local rkey = tab .. "|" .. tostring(i)

			if not plyMenu.revealAt[rkey] then
				if ent.foundloot[i] then
					plyMenu.revealAt[rkey] = 0
				else
					plyMenu.revealQueue = plyMenu.revealQueue + 1
					plyMenu.revealAt[rkey] = math.max(CurTime(), plyMenu.Created + 2) + plyMenu.revealQueue
				end
			end

			local button = vgui.Create("DButton", plyMenu)
			button:SetText("")
			plyMenu.lootButtons[#plyMenu.lootButtons + 1] = button

			if plyMenu.revealAt[rkey] <= CurTime() then
				button:SetSize(tileW, tileH)
			else
				button:SetSize(0, 0)
				button.pending = true
			end

			button.Think = function(self)
				if self.pending and plyMenu.revealAt[rkey] < CurTime() then
					self:SetSize(tileW, tileH)
					self:SetAlpha(0)
					UI.PlayPouch(false)
					self:AlphaTo(255, 0.3, 0)
					ent.foundloot[i] = true
					self.pending = nil
				end
			end

			button.DoClick = function()
				if cooldown > CurTime() then return end
				cooldown = CurTime() + 0.5

				if not functions[tab](ply, ent, i, unpack(thing1)) then
					local OptionsMenu = DermaMenu()
						OptionsMenu:AddOption("You have item like this", function() end)
					OptionsMenu:Open()
					return
				end
				if istable(thing) then
					thing["render"] = {}
				end

				UI.PlayPouch(false)
				grid.SoundKD = CurTime() + 0.2
				button:Remove()
				TakeItem(tab, i, thing, ent)
			end

			local displayName
			if tab == "Ammo" then
				displayName = game.GetAmmoName(tonumber(i)) or tostring(i)
			else
				displayName = language.GetPhrase(nameThings(i, thing))
			end
			displayName = string.upper(displayName)

			local bigText, cornerText, ammoIcon
			if tab == "Ammo" then
				ammoIcon = UI.GetAmmoIcon(i)
				if isnumber(thing) then
					if ammoIcon then cornerText = "×" .. thing else bigText = "×" .. thing end
				end
			end
			if tab == "Money" then bigText = tostring(thing) .. "$" end

			local tag = tabTags[tab] or string.upper(tab)
			local textCol, iconCol, tagCol = Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)
			local inner = ScreenScaleH(3)

			button.Paint = function(self, w, h)
				local hovered = self:IsHovered()
				if hovered then
					self.SoundKD = self.SoundKD or 0
					if (grid.SoundKD or 0) < CurTime() and self.SoundKD < CurTime() then UI.PlayPouch(true) end
					self.SoundKD = CurTime() + 0.1
				end
				self.hover = Lerp(FrameTime() * 14, self.hover or 0, hovered and 1 or 0)
				local hv = self.hover

				UI.DrawTile(w, h, hv, true)

				UI.LerpCol(textCol, hv, C.text, C.onAccent)
				UI.LerpCol(iconCol, hv, C.text, C.onAccent)
				UI.LerpCol(tagCol, hv, C.muted, C.onAccent)

				draw.SimpleText(tag, "HGInv_Tag", inner, inner, tagCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				if cornerText then
					draw.SimpleText(cornerText, "HGInv_Item", w - inner, inner - ScreenScaleH(0.5), textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
				end

				if self.fitW ~= w then
					self.fitW = w
					self.fitName = UI.FitText(displayName, "HGInv_Item", w - inner * 2)
				end
				draw.SimpleText(self.fitName, "HGInv_Item", inner, h - inner, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

				local iconX, iconY = inner, inner + ScreenScaleH(8)
				local iconW, iconH = w - inner * 2, h - inner * 2 - ScreenScaleH(18)

				if bigText then
					draw.SimpleText(bigText, "HGInv_Big", w / 2, iconY + iconH / 2, iconCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					return
				end

				if ammoIcon then
					UI.DrawIcon(ammoIcon, false, true, iconX, iconY, iconW, iconH, iconCol)
					return
				end

				local generated = tab == "Weapons" and hg.WeaponIcons and hg.WeaponIcons.Get(thing, i)
				if generated then
					UI.DrawIcon(generated, false, false, iconX, iconY, iconW, iconH, iconCol)
					return
				end

				local Icon, HaveIcon, Overide, Quad = getIconThing(i, thing, tab)
				if Icon then
					self.Icon = self.Icon or (isstring(Icon) and Material(Icon)) or Icon
				end

				if HaveIcon and self.Icon then
					UI.DrawIcon(self.Icon, Overide and isnumber(self.Icon), Quad, iconX, iconY, iconW, iconH, iconCol)
				end
			end

			grid:AddItem(button)
		end

		function plyMenu:RebuildLoot()
			local netInv = ent:GetNetVar("Inventory")
			if not netInv then return end

			local inv = table.Copy(netInv)
			inv["Money"] = {}
			inv["Armor"] = ent:GetNetVar("Armor")
			inv["Equipment"] = ent:GetEquipments()
			ent.foundloot = ent.foundloot or {}

			if not searchEnd then
				local count = 0
				for tab, things in pairs(inv) do
					if not istable(things) then continue end
					for i, thing in pairs(things) do
						count = count + ((ent:IsPlayer() or ent:IsRagdoll()) and ((hg.TraitorLoot[i] and ent:IsPlayer()) and 2 or 0.5) or 1) * (not ent.foundloot[i] and 1 or 0)
					end
				end
				searchEnd = self.Created + count + 3
			end

			if IsValid(self.grid) then self.grid:Remove() end
			table.Empty(self.lootButtons)

			local grid = vgui.Create("DGrid", lootScroll)
			grid:Dock(TOP)
			grid:SetCols(cols)
			grid:SetColWide(colWide)
			grid:SetRowHeight(tileH + gap)
			self.grid = grid

			for tab, things in pairs(inv) do
				if not istable(things) or not functions2[tab] then continue end
				local keys = table.GetKeys(things)
				table.sort(keys, function(a, b)
					return (ent.foundloot[a] and 1 or 0) > (ent.foundloot[b] and 1 or 0)
				end)

				for _, i in ipairs(keys) do
					local thing = things[i]
					local thing1 = istable(thing) and thing or {thing}
					if not functions2[tab](ply, ent, i, unpack(thing1)) then continue end
					if ent:IsPlayer() and IsValid(ent:GetActiveWeapon()) and ent:GetActiveWeapon():GetClass() == i then continue end
					CreateLootTile(grid, tab, i, thing)
				end
			end
		end

		function plyMenu:RebuildOwn()
			self.ownSignature = UI.GetOwnSignature(LocalPlayer())
			ownScroll:Clear()
			self.ownCount = 0

			local items = UI.GetOwnItems(LocalPlayer())
			table.sort(items, function(a, b)
				local oa, ob = ownOrder[a.tab] or 9, ownOrder[b.tab] or 9
				if oa ~= ob then return oa < ob end
				return a.name < b.name
			end)

			for _, item in ipairs(items) do
				local row = UI.CreateRow(ownScroll, item, rowH)
				local storable = canStore and item.tab ~= "Equipment" and not item.nodrop and item.key ~= "hg_sling" and not (IsValid(item.wep) and item.wep.NoDrop)
				row.disabled = not storable
				self.ownCount = self.ownCount + 1

				row.DoClick = function()
					if not storable or cooldown > CurTime() then return end
					cooldown = CurTime() + 0.5
					ent.foundloot = ent.foundloot or {}
					ent.foundloot[item.placement or item.key] = true
					UI.PlayPouch(false)
					PutItem(item.tab, item.key, ent)
				end
			end
		end

		plyMenu:RebuildLoot()
		plyMenu:RebuildOwn()

		UI.LootMenu = plyMenu
	end
end
