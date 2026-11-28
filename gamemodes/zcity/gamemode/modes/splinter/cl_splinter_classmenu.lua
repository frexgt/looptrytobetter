-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\splinter\\cl_splinter_classmenu.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local function WeaponName(class)
	local stored = weapons.GetStored(class)
	return (stored and stored.PrintName ~= "" and stored.PrintName) or class
end

local function ArmorName(id)
	return id:gsub("%d*$", ""):gsub("^%l", string.upper)
end

local function SetSummary(item)
	local parts = {}
	for _, wep in ipairs(item.ItemTable or {}) do
		parts[#parts + 1] = WeaponName(wep)
	end
	for _, arm in ipairs(item.ArmorTable or {}) do
		parts[#parts + 1] = ArmorName(arm)
	end
	return table.concat(parts, " · ")
end

function OpenClassMenu()
	if IsValid(SC_OpenedClassMenu) then
		SC_OpenedClassMenu:Remove()
		SC_OpenedClassMenu = nil
	end

	local StartTime = zb.ROUND_START or CurTime()
	local lply = LocalPlayer()
	if not lply:Alive() or StartTime + MODE.BuyTime < CurTime() or not lply:GetNWBool("sc-canselect", true) then return end

	local UI = hg.InvUI
	local C = UI.Col

	local frame = vgui.Create("ZFrame")
	SC_OpenedClassMenu = frame

	local w, h = ScrW() * 0.28, ScrH() * 0.62
	local pad = ScreenScaleH(10)
	local head = ScreenScaleH(26)
	frame:SetSize(w, h)
	frame:Center()
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame:ShowCloseButton(false)
	frame:SetDraggable(false)
	frame:DockPadding(pad, head + pad, pad, pad)
	frame:SetTitle("")

	function frame:Paint(pw, ph)
		UI.DrawBox(0, 0, pw, ph, self)
		UI.DrawHeader(pad, pad, head, "SELECT CLASS", "GUARD EQUIPMENT", pw - pad * 2 - ScreenScaleH(20))
	end

	local closeSize = ScreenScaleH(14)
	UI.CreateCloseButton(frame, w - pad - closeSize, pad, closeSize, function()
		if IsValid(SC_OpenedClassMenu) then
			SC_OpenedClassMenu:Remove()
			SC_OpenedClassMenu = nil
		end
	end)

	local timeLeft = vgui.Create("DPanel", frame)
	timeLeft:Dock(BOTTOM)
	timeLeft:SetTall(ScreenScaleH(16))
	timeLeft:DockMargin(0, ScreenScaleH(6), 0, 0)
	timeLeft.Paint = function() end

	local timeText = vgui.Create("DLabel", timeLeft)
	timeText:Dock(FILL)
	timeText:SetFont("ZME_Small")
	timeText:SetTextColor(C.muted)
	timeText:SetContentAlignment(5)
	timeText:SetText("")

	local list = vgui.Create("DScrollPanel", frame)
	list:Dock(FILL)
	UI.StyleScroll(list)

	for name, item in pairs(MODE.BuySets) do
		local row = vgui.Create("DButton", list)
		row:SetText("")
		row:Dock(TOP)
		row:SetTall(ScreenScaleH(24))
		row:DockMargin(0, 0, ScreenScaleH(4), ScreenScaleH(2))
		row.Item = {item.ItemTable, name}
		row.ArmorItem = {item.ArmorTable, name}

		local summary = SetSummary(item)
		local textCol, subCol = Color(0, 0, 0), Color(0, 0, 0)

		function row:Paint(pw, ph)
			self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
			UI.DrawTile(pw, ph, self.hover, false)
			UI.LerpCol(textCol, self.hover, C.text, C.onAccent)
			UI.LerpCol(subCol, self.hover, C.muted, C.onAccent)

			local p = ScreenScaleH(6)
			draw.SimpleText(string.upper(name), "HGInv_Item", p, ph * 0.3, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(UI.FitText(summary, "HGInv_Tag", pw - p * 2), "HGInv_Tag", p, ph * 0.72, subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		function row:DoClick()
			net.Start("sc_buyitem")
				net.WriteTable(self.Item)
				net.WriteTable(self.ArmorItem)
			net.SendToServer()

			if IsValid(SC_OpenedClassMenu) then
				SC_OpenedClassMenu:Remove()
				SC_OpenedClassMenu = nil
			end
		end
	end

	function frame:Think()
		if not lply:Alive() or StartTime + MODE.BuyTime < CurTime() or not lply:GetNWBool("sc-canselect", true) then
			if IsValid(SC_OpenedClassMenu) then
				SC_OpenedClassMenu:Remove()
				SC_OpenedClassMenu = nil
			end
			return
		end
		timeText:SetText("TIME LEFT  " .. string.FormattedTime(math.max(StartTime + MODE.BuyTime - CurTime(), 0), "%02i:%02i"))
	end
end

net.Receive("sc_open_classmenu", function() OpenClassMenu() end)
SC_OpenedClassMenu = SC_OpenedClassMenu or nil
