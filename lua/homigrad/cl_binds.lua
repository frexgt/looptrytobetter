-- "addons\\loop\\lua\\homigrad\\cl_binds.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local binds = {}

binds.actions = {
	{id = "ragdoll", title = "Ragdoll (fake)", cmd = "fake", hold = false, def = KEY_B},
	{id = "kick", title = "Kick", cmd = "+hg_kick", hold = true, def = KEY_V},
	{id = "leanleft", title = "Lean Left", cmd = "+alt1", hold = true, def = KEY_Q},
	{id = "leanright", title = "Lean Right", cmd = "+alt2", hold = true, def = KEY_E},
	{id = "freelook", title = "Free Look", cmd = "+altlook", hold = true, def = KEY_CAPSLOCK},
	{id = "holdbreath", title = "Hold Breath", cmd = "+hmcd_holdbreath", hold = true, def = KEY_N},
	{id = "zoom", title = "Zoom", cmd = "hg_zoom", hold = false, def = KEY_M},
	{id = "dive", title = "Dive", cmd = "+hg_dive", hold = true, def = KEY_G},
}

for _, a in ipairs(binds.actions) do
	a.cvar = CreateClientConVar("hg_bind_" .. a.id, "0", true, false)
end

if cookie.GetNumber("hg_binds_nodefaults", 0) ~= 1 then
	for _, a in ipairs(binds.actions) do
		if a.cvar:GetInt() == a.def then a.cvar:SetInt(0) end
	end
	cookie.Set("hg_binds_nodefaults", "1")
end

local keyNames = {}

local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
for i = 1, #letters do
	local l = string.sub(letters, i, i)
	keyNames[_G["KEY_" .. l]] = l
end

for i = 0, 9 do
	keyNames[_G["KEY_" .. i]] = tostring(i)
end

local extraKeys = {
	[KEY_LSHIFT] = "L SHIFT", [KEY_RSHIFT] = "R SHIFT",
	[KEY_LCONTROL] = "L CTRL", [KEY_RCONTROL] = "R CTRL",
	[KEY_LALT] = "L ALT", [KEY_RALT] = "R ALT",
	[KEY_SPACE] = "SPACE", [KEY_ENTER] = "ENTER",
	[KEY_TAB] = "TAB", [KEY_CAPSLOCK] = "CAPSLOCK",
	[KEY_BACKSPACE] = "BACKSPACE", [KEY_ESCAPE] = "ESCAPE",
	[KEY_INSERT] = "INSERT", [KEY_DELETE] = "DELETE",
	[KEY_HOME] = "HOME", [KEY_END] = "END",
	[KEY_PAGEUP] = "PAGE UP", [KEY_PAGEDOWN] = "PAGE DOWN",
	[KEY_UP] = "UP", [KEY_DOWN] = "DOWN",
	[KEY_LEFT] = "LEFT", [KEY_RIGHT] = "RIGHT",
	[KEY_PAD_0] = "PAD 0", [KEY_PAD_1] = "PAD 1", [KEY_PAD_2] = "PAD 2",
	[KEY_PAD_3] = "PAD 3", [KEY_PAD_4] = "PAD 4", [KEY_PAD_5] = "PAD 5",
	[KEY_PAD_6] = "PAD 6", [KEY_PAD_7] = "PAD 7", [KEY_PAD_8] = "PAD 8",
	[KEY_PAD_9] = "PAD 9", [KEY_PAD_DIVIDE] = "PAD /", [KEY_PAD_MULTIPLY] = "PAD *",
	[KEY_PAD_MINUS] = "PAD -", [KEY_PAD_PLUS] = "PAD +", [KEY_PAD_ENTER] = "PAD ENTER",
	[KEY_PAD_DECIMAL] = "PAD .",
}

for k, v in pairs(extraKeys) do
	keyNames[k] = v
end

for i = 1, 12 do
	keyNames[_G["KEY_F" .. i]] = "F" .. i
end

function binds.keyName(code)
	if not code or code <= 0 then return "UNBOUND" end
	return keyNames[code] or "KEY " .. code
end

local states = {}

hook.Add("Think", "hg_binds", function()
	local blocked = gui.IsGameUIVisible() or IsValid(vgui.GetKeyboardFocus())

	for _, a in ipairs(binds.actions) do
		local code = a.cvar:GetInt()
		local down = code > 0 and input.IsKeyDown(code) and not blocked

		if a.hold then
			if down != (states[a.id] or false) then
				states[a.id] = down
				if down then
					RunConsoleCommand(a.cmd)
				else
					RunConsoleCommand("-" .. string.sub(a.cmd, 2))
				end
			end
		else
			if down and not (states[a.id] or false) then
				RunConsoleCommand(a.cmd)
			end
			states[a.id] = down
		end
	end
end)

local function createRow(a, parent)
	local S = hg.MenuStyle
	local pad = ScreenScale(6)

	local row = parent:Add("DPanel")
	row:Dock(TOP)
	row:SetTall(ScreenScale(16))
	row:DockMargin(0, 0, 0, ScreenScale(1))
	row.Hv = 0

	local keyBtn = vgui.Create("DButton", row)
	keyBtn:SetText("")
	keyBtn:SetSize(ScreenScale(60), ScreenScale(11))

	function keyBtn:Paint(w, h)
		local txt
		if self.Listen then
			txt = "PRESS A KEY..."
		elseif self.Pending then
			txt = binds.keyName(self.Pending) .. " - CLICK TO SET"
		else
			txt = binds.keyName(a.cvar:GetInt())
		end
		S.Plate(0, 0, w, h, (self.Listen or self.Pending) and S.col.off or S.col.plate)
		draw.SimpleText(txt, "ZME_Small", w / 2, h / 2, S.col.ink, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	function keyBtn:DoClick()
		if self.Listen then
			self.Listen = false
			self:KillFocus()
			return
		end
		if self.Pending then
			a.cvar:SetInt(self.Pending)
			self.Pending = nil
			surface.PlaySound("glide/headlights_on.wav")
			return
		end
		self.Listen = true
		self:RequestFocus()
	end

	function keyBtn:DoRightClick()
		if self.Pending or self.Listen then
			self.Pending = nil
			self.Listen = false
			self:KillFocus()
			return
		end
		a.cvar:SetInt(0)
	end

	function keyBtn:OnKeyCodePressed(code)
		if not self.Listen then return end
		self.Listen = false
		self:KillFocus()
		if code == KEY_ESCAPE then return end
		self.Pending = code
	end

	function row:PerformLayout(w, h)
		keyBtn:SetPos(w - keyBtn:GetWide() - pad, (h - keyBtn:GetTall()) / 2)
	end

	function row:Paint(w, h)
		self.Hv = S.Ease(self.Hv, (self:IsHovered() or self:IsChildHovered()) and 1 or 0, 14)
		surface.SetDrawColor(S.col.ink.r, S.col.ink.g, S.col.ink.b, 9 * self.Hv)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(S.col.hair)
		surface.DrawRect(0, h - 1, w, 1)
		draw.SimpleText(a.title, "ZME_OptTitle", pad, h / 2, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	return row
end

function hg.DrawBinds(ParentPanel)
	local S = hg.MenuStyle
	local pad = ScreenScale(10)

	ParentPanel:SetAlpha(0)
	ParentPanel:AlphaTo(255, 0.15, 0)

	local head = vgui.Create("DPanel", ParentPanel)
	head:Dock(TOP)
	head:SetTall(ScreenScale(26))
	head:DockMargin(pad, ScreenScale(10), pad, 0)

	function head:Paint(w, h)
		draw.SimpleText("KEYBINDS", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		surface.SetDrawColor(S.col.accent)
		surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))
	end

	local scroll = S.Scroll(ParentPanel)
	scroll:Dock(FILL)
	scroll:DockMargin(pad, pad, pad, pad)

	for _, a in ipairs(binds.actions) do
		createRow(a, scroll)
	end

	local hint = scroll:Add("DPanel")
	hint:Dock(TOP)
	hint:SetTall(ScreenScale(14))

	function hint:Paint(w, h)
		draw.SimpleText("Click to rebind, click again to confirm, right-click to cancel/unbind", "ZME_Small", pad, h / 2, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end
