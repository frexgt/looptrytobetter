-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\homicide\\cl_loadouts.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local SAVE_FILE = "hg_hmcd_loadouts.json"
local PRESET_FILE = "hg_hmcd_presets.json"
local currentTab = "traitor"

local function ReadJSON(path)
	return util.JSONToTable(file.Read(path, "DATA") or "") or {}
end

local saved = ReadJSON(SAVE_FILE)
local customPresets = ReadJSON(PRESET_FILE)

local cleaned = {}

local function Current(kind)
	if not cleaned[kind] then
		saved[kind] = MODE.SanitizeLoadout(kind, saved[kind])
		cleaned[kind] = true
	end
	return saved[kind]
end

local function SendLoadouts()
	Current("traitor")
	Current("gunman")
	Current("shooter")
	net.Start("hmcd_loadout")
		net.WriteString(util.TableToJSON(saved))
	net.SendToServer()
end

local function Changed()
	cleaned = {}
	Current("traitor")
	Current("gunman")
	Current("shooter")
	file.Write(SAVE_FILE, util.TableToJSON(saved))
	timer.Create("HMCD_LoadoutSend", 0.6, 1, SendLoadouts)
end

hook.Add("InitPostEntity", "HMCD_LoadoutSend", SendLoadouts)

local function SortedIDs(source)
	local ids = table.GetKeys(source or {})
	table.sort(ids, function(a, b)
		local x, y = source[a], source[b]
		if x.cost == y.cost then return x.name < y.name end
		return x.cost > y.cost
	end)
	return ids
end

local function ArmorIcon(info)
	local path = hg.armorIcons and hg.armorIcons[info.armor]
	return path and hg.InvUI.GetMaterial(path)
end

local function ItemIcon(id, info)
	if info.armor then return ArmorIcon(info), false, true end
	if info.attachment then
		local path = hg.attachmentsIcons and hg.attachmentsIcons[info.attachment]
		return path and hg.InvUI.GetMaterial(path), false, true
	end
	if weapons.GetStored(id) then return hg.InvUI.GetWeaponIcon(nil, id) end
end

local function ItemText(id, info)
	if info.desc then return info.desc end
	local stored = weapons.GetStored(id)
	if stored and isstring(stored.Instructions) and stored.Instructions ~= "" then return stored.Instructions end
	return ""
end

function hg.DrawLoadouts(ParentPanel)
	local S = hg.MenuStyle
	local UI = hg.InvUI
	local pad = ScreenScale(10)

	ParentPanel:SetAlpha(0)
	ParentPanel:AlphaTo(255, 0.15, 0)

	local head = vgui.Create("DPanel", ParentPanel)
	head:Dock(TOP)
	head:SetTall(ScreenScale(26))
	head:DockMargin(pad, ScreenScale(10), pad, 0)

	function head:Paint(w, h)
		draw.SimpleText("LOADOUTS", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		surface.SetDrawColor(S.col.accent)
		surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))
	end

	local clear = S.Button(head, "Clear all")
	clear.Font = "ZME_Small"
	clear:SetSize(ScreenScale(58), ScreenScale(12))

	function head:PerformLayout(w, h)
		clear:SetPos(w - clear:GetWide(), h - clear:GetTall() - ScreenScale(4))
	end

	local bar = vgui.Create("DPanel", ParentPanel)
	bar:Dock(TOP)
	bar:SetTall(ScreenScale(13))
	bar:DockMargin(pad, ScreenScale(6), pad, 0)
	bar.Paint = function() end

	local body = vgui.Create("DPanel", ParentPanel)
	body:Dock(FILL)
	body:DockMargin(pad, ScreenScale(6), pad, pad)
	body.Paint = function() end

	local side = vgui.Create("DPanel", body)
	side:Dock(RIGHT)
	side:SetWide(ParentPanel:GetWide() * 0.38)
	side:DockMargin(ScreenScale(6), 0, 0, 0)
	side.Paint = function() end

	local list = S.Scroll(body)
	list:Dock(FILL)

	local previewInfo

	local preview = vgui.Create("DPanel", side)
	preview:Dock(TOP)
	preview:SetTall(ScreenScale(112))

	function preview:Paint(w, h)
		local config = MODE.LoadoutConfigs[currentTab]
		local loadout = Current(currentTab)
		local points = MODE.LoadoutPoints(config, loadout)
		local p = ScreenScale(6)

		surface.SetDrawColor(S.col.plate)
		surface.DrawRect(0, 0, w, h)

		draw.SimpleText("POINTS", "ZME_Tiny", p, p, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(points .. " / " .. config.maxPoints, "ZME_Button", w - p, p, S.col.ink, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		local barY = p + ScreenScale(13)
		surface.SetDrawColor(S.col.off)
		surface.DrawRect(p, barY, w - p * 2, ScreenScale(1.5))
		surface.SetDrawColor(S.col.accent)
		surface.DrawRect(p, barY, (w - p * 2) * math.Clamp(points / config.maxPoints, 0, 1), ScreenScale(1.5))

		if not previewInfo then
			draw.SimpleText("HOVER OVER AN ITEM", "ZME_Tiny", w / 2, h * 0.6, S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end

		local iconY = barY + ScreenScale(6)
		if previewInfo.icon then
			UI.DrawIcon(previewInfo.icon, previewInfo.isTexture, previewInfo.quad, p, iconY, w - p * 2, ScreenScale(44), S.col.ink)
		end
		draw.SimpleText(S.Fit(previewInfo.name, "ZME_OptTitle", w - p * 2), "ZME_OptTitle", p, iconY + ScreenScale(46), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(previewInfo.cost .. " PTS", "ZME_Tiny", w - p, iconY + ScreenScale(48), S.col.mute, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
	end

	local description = vgui.Create("DLabel", preview)
	description:Dock(BOTTOM)
	description:SetTall(ScreenScale(26))
	description:DockMargin(ScreenScale(6), 0, ScreenScale(6), ScreenScale(3))
	description:SetFont("ZME_Tiny")
	description:SetWrap(true)
	description:SetContentAlignment(7)
	description:SetTextColor(S.col.label)
	description:SetText("")

	local function SetPreview(info, text)
		previewInfo = info
		description:SetText(text or "")
	end

	local presets = S.Scroll(side)
	presets:Dock(FILL)
	presets:DockMargin(0, ScreenScale(5), 0, 0)

	local Rebuild

	local function AddHeader(parent, text)
		local label = parent:Add("DPanel")
		label:Dock(TOP)
		label:SetTall(ScreenScale(12))
		label:DockMargin(0, ScreenScale(3), ScreenScale(4), 0)
		function label:Paint(w, h)
			draw.SimpleText(text, "ZME_Tiny", 0, h / 2, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local function AddRow(name, cost, indent, isSelected, isDisabled, onHover, onClick)
		local row = list:Add("DButton")
		row:SetText("")
		row:Dock(TOP)
		row:SetTall(ScreenScale(indent and 13 or 15))
		row:DockMargin(indent and ScreenScale(8) or 0, 0, ScreenScale(4), ScreenScale(1.2))
		row.Hv = 0

		function row:Paint(w, h)
			local selected = isSelected()
			local disabled = not selected and isDisabled()
			self.Hv = S.Ease(self.Hv, (self:IsHovered() and not disabled) and 1 or 0, 14)

			surface.SetDrawColor(selected and S.col.ink or S.Mix(S.col.plate, S.col.sheet, self.Hv))
			surface.DrawRect(0, 0, w, h)

			local p = ScreenScale(5)
			local textCol = selected and S.col.plate or (disabled and S.col.off or S.col.ink)
			local font = indent and "ZME_Small" or "ZME_Text"
			draw.SimpleText(name, font, p, h / 2, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(selected and "EQUIPPED" or (cost .. " PTS"), "ZME_Tiny", w - p, h / 2, selected and S.col.off or S.col.mute, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end

		row.OnCursorEntered = onHover
		row.DoClick = onClick
	end

	local function Deny()
		surface.PlaySound("buttons/button10.wav")
	end

	local function BuildList()
		local kind = currentTab
		local config = MODE.LoadoutConfigs[kind]
		local loadout = Current(kind)
		local scrollY = list:GetVBar():GetScroll()

		list:Clear()

		local function Has(id)
			return table.HasValue(loadout.items, id)
		end

		local function Toggle(id, cost, blocked)
			if Has(id) then
				table.RemoveByValue(loadout.items, id)
			elseif blocked() or MODE.LoadoutPoints(config, loadout) + cost > config.maxPoints then
				Deny()
				return
			else
				loadout.items[#loadout.items + 1] = id
			end

			S.Tap("shitty/tap_depress.wav")
			Changed()
			Rebuild()
		end

		if config.skillsets then
			if hg.achievements and hg.achievements.LoadAchievements then
				hg.achievements.LoadAchievements()
			end

			AddHeader(list, "SKILLSETS")
			for _, id in ipairs(SortedIDs(config.skillsets)) do
				local info = config.skillsets[id]
				local function Locked()
					return not MODE.IsSkillsetUnlocked(LocalPlayer(), kind, id)
				end

				AddRow(info.name .. (Locked() and "  [LOCKED]" or ""), info.cost, false, function()
					return Current(kind).skillset == id
				end, Locked, function()
					SetPreview({name = info.name, cost = info.cost}, info.desc)
				end, function()
					if Locked() then
						Deny()
						return
					end
					local before = config.skillsets[loadout.skillset].cost
					if MODE.LoadoutPoints(config, loadout) - before + info.cost > config.maxPoints then
						Deny()
						return
					end
					loadout.skillset = id
					S.Tap("shitty/tap_depress.wav")
					Changed()
					Rebuild()
				end)
			end
		end

		local function AddItems(ids)
			for _, id in ipairs(ids) do
				local info = config.items[id]

				local function Blocked()
					return MODE.LoadoutConflict(config, Current(kind).items, id)
				end

				AddRow(info.name, info.cost, false, function() return Has(id) end, Blocked, function()
					local icon, isTexture, quad = ItemIcon(id, info)
					SetPreview({name = info.name, cost = info.cost, icon = icon, isTexture = isTexture, quad = quad}, ItemText(id, info))
				end, function() Toggle(id, info.cost, Blocked) end)

				if Has(id) then
					for _, addonID in ipairs(SortedIDs(config.addons)) do
						local addon = config.addons[addonID]
						if addon.parent == id then
							AddRow(addon.name, addon.cost, true, function() return Has(addonID) end, function() return false end, function()
								local icon, isTexture, quad = ItemIcon(addonID, addon)
								SetPreview({name = addon.name, cost = addon.cost, icon = icon, isTexture = isTexture, quad = quad}, addon.desc or "")
							end, function() Toggle(addonID, addon.cost, function() return false end) end)
						end
					end
				end
			end
		end

		local listed = {}
		for _, category in ipairs(MODE.LoadoutCategories) do
			local subset = {}
			for _, id in ipairs(category.items) do
				if config.items[id] then
					subset[id] = config.items[id]
					listed[id] = true
				end
			end

			if next(subset) then
				AddHeader(list, category.title)
				AddItems(SortedIDs(subset))
			end
		end

		local other = {}
		for id, info in pairs(config.items) do
			if not listed[id] then other[id] = info end
		end

		if next(other) then
			AddHeader(list, "OTHER")
			AddItems(SortedIDs(other))
		end

		timer.Simple(0, function()
			if IsValid(list) then list:GetVBar():SetScroll(scrollY) end
		end)
	end

	local function ApplyPreset(preset)
		saved[currentTab] = MODE.SanitizeLoadout(currentTab, preset)
		S.Tap("shitty/tap_depress.wav")
		Changed()
		Rebuild()
	end

	local function PresetButton(text, onClick, onDelete)
		local row = presets:Add("DButton")
		row:SetText("")
		row:Dock(TOP)
		row:SetTall(ScreenScale(13))
		row:DockMargin(0, 0, ScreenScale(4), ScreenScale(1.2))
		row.Hv = 0

		function row:Paint(w, h)
			self.Hv = S.Ease(self.Hv, (self:IsHovered() or self:IsChildHovered()) and 1 or 0, 14)
			surface.SetDrawColor(S.Mix(S.col.plate, S.col.sheet, self.Hv))
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(S.col.accent)
			surface.DrawRect(0, 0, ScreenScale(2) * self.Hv, h)
			draw.SimpleText(S.Fit(text, "ZME_Small", w - ScreenScale(22)), "ZME_Small", ScreenScale(5), h / 2, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		row.DoClick = onClick

		if onDelete then
			local delete = vgui.Create("DButton", row)
			delete:SetText("")
			delete:Dock(RIGHT)
			delete:SetWide(ScreenScale(13))
			function delete:Paint(w, h)
				draw.SimpleText("X", "ZME_Tiny", w / 2, h / 2, self:IsHovered() and S.col.ink or S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			delete.DoClick = onDelete
		end
	end

	local function BuildPresets()
		local config = MODE.LoadoutConfigs[currentTab]
		customPresets[currentTab] = customPresets[currentTab] or {}
		local custom = customPresets[currentTab]

		presets:Clear()

		AddHeader(presets, "PRESETS")
		for _, preset in ipairs(config.presets) do
			PresetButton(preset.name, function() ApplyPreset(preset) end)
		end

		AddHeader(presets, "CUSTOM PRESETS")
		PresetButton("+ Save current as preset", function()
			Derma_StringRequest("New preset", "Name for this preset:", "Preset " .. (#custom + 1), function(text)
				local copy = table.Copy(Current(currentTab))
				copy.name = text
				custom[#custom + 1] = copy
				file.Write(PRESET_FILE, util.TableToJSON(customPresets))
				BuildPresets()
			end)
		end)

		for i, preset in ipairs(custom) do
			PresetButton(tostring(preset.name), function() ApplyPreset(preset) end, function()
				table.remove(custom, i)
				file.Write(PRESET_FILE, util.TableToJSON(customPresets))
				BuildPresets()
			end)
		end
	end

	Rebuild = function()
		BuildList()
	end

	function clear:DoClick()
		S.Tap("shitty/tap_release.wav")
		saved[currentTab] = nil
		Changed()
		Rebuild()
	end

	for _, tab in ipairs({"traitor", "gunman", "shooter"}) do
		local button = S.Button(bar, MODE.LoadoutConfigs[tab].title)
		button.Font = "ZME_Small"
		button:Dock(LEFT)
		button:SetWide(ScreenScale(62))
		button:DockMargin(0, 0, ScreenScale(2), 0)

		function button:Check()
			return currentTab == tab
		end

		function button:DoClick()
			S.Tap("shitty/tap_depress.wav")
			currentTab = tab
			SetPreview(nil)
			Rebuild()
			BuildPresets()
		end
	end

	Rebuild()
	BuildPresets()
end
