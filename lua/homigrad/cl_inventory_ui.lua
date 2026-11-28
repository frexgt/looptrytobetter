-- "addons\\loop\\lua\\homigrad\\cl_inventory_ui.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.InvUI = hg.InvUI or {}
local UI = hg.InvUI

UI.Col = {
	bg = Color(10, 10, 10, 165),
	border = Color(255, 255, 255, 90),
	tile = Color(255, 255, 255, 14),
	tileBorder = Color(255, 255, 255, 30),
	line = Color(255, 255, 255, 45),
	text = Color(255, 255, 255, 245),
	muted = Color(255, 255, 255, 170),
	accent = Color(255, 255, 255, 235),
	onAccent = Color(12, 12, 12, 255),
	white = Color(255, 255, 255),
}
local C = UI.Col

local blurMat = Material("pp/blurscreen")
local hatchCol = Color(255, 255, 255, 7)

local function IsPotato()
	local cvar = hg.ConVars and hg.ConVars.potatopc
	return cvar and cvar:GetBool()
end

local function DrawBlurRect(panel, x, y, w, h)
	local px, py = panel:LocalToScreen(0, 0)
	render.SetScissorRect(px + x, py + y, px + x + w, py + y + h, true)
	surface.SetMaterial(blurMat)
	surface.SetDrawColor(255, 255, 255, 255)
	for i = 1, 3 do
		blurMat:SetFloat("$blur", i * 2)
		blurMat:Recompute()
		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect(-px, -py, ScrW(), ScrH())
	end
	render.SetScissorRect(0, 0, 0, 0, false)
end

local function DrawHatch(panel, x, y, w, h)
	local px, py = panel:LocalToScreen(0, 0)
	local step = math.max(ScreenScaleH(6), 4)
	render.SetScissorRect(px + x, py + y, px + x + w, py + y + h, true)
	surface.SetDrawColor(hatchCol)
	for o = -h, w, step do
		surface.DrawLine(x + o, y + h, x + o + h, y)
	end
	render.SetScissorRect(0, 0, 0, 0, false)
end

local bg3D = Color(10, 10, 12, 238)

function UI.DrawBox(x, y, w, h, panel)
	if IsValid(panel) and not IsPotato() and not UI.Render3D then
		DrawBlurRect(panel, x, y, w, h)
	end
	surface.SetDrawColor(UI.Render3D and bg3D or C.bg)
	surface.DrawRect(x, y, w, h)
	if IsValid(panel) then
		DrawHatch(panel, x, y, w, h)
	end
	surface.SetDrawColor(C.border)
	surface.DrawOutlinedRect(x, y, w, h, 1)
end

function UI.DrawTile(w, h, hv, fromBottom)
	surface.SetDrawColor(C.tile)
	surface.DrawRect(0, 0, w, h)
	surface.SetDrawColor(C.tileBorder)
	surface.DrawOutlinedRect(0, 0, w, h, 1)
	if hv > 0.005 then
		surface.SetDrawColor(C.accent)
		if fromBottom then
			surface.DrawRect(0, h - h * hv, w, h * hv)
		else
			surface.DrawRect(0, 0, w * hv, h)
		end
	end
end

UI.Blacklist = {
	["weapon_hands_sh"] = true,
	["weapon_zombclaws"] = true,
}

UI.VirtualItems = {"hg_flashlight", "hg_sling", "hg_brassknuckles"}

local placementOrder = {"head", "face", "ears", "torso"}
UI.PlacementOrder = placementOrder

local function CreateFonts()
	surface.CreateFont("HGInv_Title", {font = "Manrope", size = ScreenScaleH(10), weight = 800, extended = true})
	surface.CreateFont("HGInv_Sub", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true})
	surface.CreateFont("HGInv_Item", {font = "Manrope", size = ScreenScaleH(7.5), weight = 700, extended = true})
	surface.CreateFont("HGInv_Tag", {font = "Manrope", size = ScreenScaleH(5.5), weight = 700, extended = true})
	surface.CreateFont("HGInv_Big", {font = "Manrope", size = ScreenScaleH(12), weight = 800, extended = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "HGInv_Fonts", CreateFonts)

function UI.FitText(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return text end
	local len = utf8.len(text) or #text
	while len > 1 do
		len = len - 1
		local cut = utf8.sub(text, 1, len) .. "…"
		if surface.GetTextSize(cut) <= maxW then return cut end
	end
	return "…"
end

function UI.LerpCol(out, t, a, b)
	out.r = Lerp(t, a.r, b.r)
	out.g = Lerp(t, a.g, b.g)
	out.b = Lerp(t, a.b, b.b)
	out.a = Lerp(t, a.a, b.a)
	return out
end

function UI.DrawCross(x, y, s, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawTexturedRectRotated(x, y, s, math.max(2, s / 7), 45)
	surface.DrawTexturedRectRotated(x, y, s, math.max(2, s / 7), -45)
end

function UI.DrawHints(hints, x, y)
	local chipPad = ScreenScaleH(2.5)
	for _, hint in ipairs(hints) do
		surface.SetFont("HGInv_Tag")
		if hint[2] then
			local kw, kh = surface.GetTextSize(hint[1])
			local cw, ch = kw + chipPad * 2, kh + chipPad
			surface.SetDrawColor(C.accent)
			surface.DrawRect(x, y - ch / 2, cw, ch)
			draw.SimpleText(hint[1], "HGInv_Tag", x + cw / 2, y, C.onAccent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			x = x + cw + chipPad * 1.5
			surface.SetFont("HGInv_Tag")
			local lw = surface.GetTextSize(hint[2])
			draw.SimpleText(hint[2], "HGInv_Tag", x, y, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			x = x + lw + ScreenScaleH(8)
		else
			local lw = surface.GetTextSize(hint[1])
			draw.SimpleText(hint[1], "HGInv_Tag", x, y, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			x = x + lw + ScreenScaleH(8)
		end
	end
	return x
end

function UI.DrawHeader(x, y, h, title, sub, maxW)
	local accentW = ScreenScaleH(2)
	surface.SetDrawColor(C.accent)
	surface.DrawRect(x, y, accentW, h)
	local textX = x + accentW + ScreenScaleH(5)
	draw.SimpleText(UI.FitText(title, "HGInv_Title", maxW or 9999), "HGInv_Title", textX, y - ScreenScaleH(2), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	if sub then
		draw.SimpleText(sub, "HGInv_Sub", textX, y + h, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	end
end

function UI.StyleScroll(scroll)
	local sbar = scroll:GetVBar()
	sbar:SetHideButtons(true)
	sbar:SetWide(ScreenScaleH(3))
	function sbar:Paint(w, h)
		surface.SetDrawColor(C.line)
		surface.DrawRect(w / 2, 0, 1, h)
	end
	function sbar.btnGrip:Paint(w, h)
		surface.SetDrawColor(C.accent)
		surface.DrawRect(0, 0, w, h)
	end
end

function UI.CreateCloseButton(parent, x, y, size, onClick)
	local btn = vgui.Create("DButton", parent)
	btn:SetText("")
	btn:SetSize(size, size)
	btn:SetPos(x, y)
	btn.Paint = function(self, w, h)
		self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
		UI.DrawTile(w, h, 0)
		if self.hover > 0.01 then
			surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, C.accent.a * self.hover)
			surface.DrawRect(0, 0, w, h)
		end
		UI.DrawCross(w / 2, h / 2, w * 0.55, self.hover > 0.5 and C.onAccent or C.text)
	end
	btn.DoClick = onClick
	return btn
end

local matCache = {}
function UI.GetMaterial(path)
	if not path or path == "" then return end
	matCache[path] = matCache[path] or Material(path)
	return matCache[path]
end

function UI.GetWeaponIcon(wep, class)
	local generated = hg.WeaponIcons and hg.WeaponIcons.Get(wep, class)
	if generated then return generated, false, false end

	local tbl = IsValid(wep) and wep or weapons.Get(class)
	if not tbl then return end
	local icon2 = tbl.WepSelectIcon2
	if icon2 ~= nil then
		if isstring(icon2) then icon2 = UI.GetMaterial(icon2) end
		return icon2, false, tbl.WepSelectIcon2box
	end
	local icon = tbl.WepSelectIcon
	if isnumber(icon) then return icon, true, false end
	if type(icon) == "IMaterial" then return icon, false, false end
	if isstring(icon) then return UI.GetMaterial(icon), false, false end
end

function UI.GetAmmoIcon(id)
	local name = game.GetAmmoName(tonumber(id) or -1)
	if not name then return end
	local stored = scripted_ents.Get("ent_ammo_" .. string.lower(string.Replace(name, " ", "")))
	if stored and isstring(stored.IconOverride) then return UI.GetMaterial(stored.IconOverride) end
	local data = hg.ammotypeshuy and hg.ammotypeshuy[name]
	local icon = data and data.BulletSettings and data.BulletSettings.Icon
	if type(icon) == "IMaterial" then return icon end
	if isstring(icon) then return UI.GetMaterial(icon) end
end

function UI.DrawIcon(icon, isTexture, quad, x, y, w, h, col)
	if not icon then return end
	if isTexture then
		surface.SetTexture(icon)
	else
		surface.SetMaterial(icon)
	end
	local iw, ih
	if quad then
		iw = math.min(w, h)
		ih = iw
	else
		iw = math.min(w, h * 2)
		ih = iw / 2
	end
	if hg.WeaponIcons and hg.WeaponIcons.IsGenerated(icon) then
		surface.SetDrawColor(255, 255, 255, 255)
	else
		surface.SetDrawColor(col)
	end
	surface.DrawTexturedRect(x + (w - iw) / 2, y + (h - ih) / 2, iw, ih)
end

function UI.PlayPouch(out)
	surface.PlaySound("arc9_eft_shared/generic_mag_pouch_" .. (out and "out" or "in") .. math.random(7) .. ".ogg")
end

function UI.GetOwnItems(ply)
	ply = ply or LocalPlayer()
	local items = {}
	local inv = ply:GetNetVar("Inventory", {}) or {}
	local invWeps = inv.Weapons or {}

	for _, wep in ipairs(ply:GetWeapons()) do
		local class = wep:GetClass()
		if UI.Blacklist[class] then continue end
		local icon, isTexture, quad = UI.GetWeaponIcon(wep, class)
		items[#items + 1] = {
			tab = "Weapons",
			key = class,
			wep = wep,
			name = language.GetPhrase(wep:GetPrintName()),
			tag = "WEAPON",
			icon = icon,
			isTexture = isTexture,
			quad = quad,
		}
	end

	for _, class in ipairs(UI.VirtualItems) do
		if invWeps[class] and not ply:HasWeapon(class) then
			local stored = scripted_ents.Get(class) or weapons.Get(class)
			items[#items + 1] = {
				tab = "Weapons",
				key = class,
				virtual = true,
				name = stored and stored.PrintName and language.GetPhrase(stored.PrintName) or string.NiceName(class),
				tag = "GEAR",
				icon = stored and UI.GetMaterial(stored.IconOverride),
				quad = true,
			}
		end
	end

	for placement, armor in pairs(ply:GetNetVar("Armor", {}) or {}) do
		if not armor or not isstring(armor) then continue end
		local data = hg.armor[placement] and hg.armor[placement][armor]
		if data and data.hidden then continue end
		items[#items + 1] = {
			tab = "Armor",
			key = armor,
			placement = placement,
			name = language.GetPhrase(armor),
			tag = string.upper(placement),
			icon = hg.armorIcons and UI.GetMaterial(hg.armorIcons[armor]),
			quad = true,
			nodrop = data and data.nodrop,
		}
	end

	if ply.GetEquipments then
		for idx, entIndex in ipairs(ply:GetEquipments() or {}) do
			local equip = Entity(entIndex)
			if not IsValid(equip) then continue end
			items[#items + 1] = {
				tab = "Equipment",
				key = idx,
				name = language.GetPhrase(equip.PrintName or equip:GetClass()),
				tag = "GEAR",
				icon = isstring(equip.IconOverride) and UI.GetMaterial(equip.IconOverride),
				quad = true,
			}
		end
	end

	for id, count in pairs(ply:GetAmmo()) do
		if count <= 0 then continue end
		items[#items + 1] = {
			tab = "Ammo",
			key = id,
			name = game.GetAmmoName(id) or tostring(id),
			tag = "AMMO",
			count = count,
			icon = UI.GetAmmoIcon(id),
			quad = true,
		}
	end

	return items
end

function UI.GetOwnSignature(ply)
	local parts = {}
	for _, wep in ipairs(ply:GetWeapons()) do
		parts[#parts + 1] = wep:GetClass()
	end
	local inv = ply:GetNetVar("Inventory", {}) or {}
	local invWeps = inv.Weapons or {}
	for _, class in ipairs(UI.VirtualItems) do
		if invWeps[class] then parts[#parts + 1] = "v:" .. class end
	end
	for placement, armor in pairs(ply:GetNetVar("Armor", {}) or {}) do
		parts[#parts + 1] = "a:" .. tostring(placement) .. "=" .. tostring(armor)
	end
	for id, count in pairs(ply:GetAmmo()) do
		parts[#parts + 1] = "m:" .. id .. "=" .. count
	end
	if ply.GetEquipments then
		for _, entIndex in ipairs(ply:GetEquipments() or {}) do
			parts[#parts + 1] = "e:" .. tostring(entIndex)
		end
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

function UI.CreateRow(parent, item, h)
	local row = vgui.Create("DButton", parent)
	row:SetText("")
	row:SetTall(h)
	row:Dock(TOP)
	row:DockMargin(0, 0, 0, ScreenScaleH(2))
	row.item = item

	local textCol, tagCol, iconCol = Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)
	local name = string.upper(item.name or "")

	row.Paint = function(self, w, h)
		local it = self.item
		local lp = LocalPlayer()
		self.hover = Lerp(FrameTime() * 14, self.hover or 0, (self:IsHovered() and not self.disabled) and 1 or 0)
		local hv = self.hover

		UI.DrawTile(w, h, hv, false)

		local active = IsValid(it.wep) and it.wep == lp:GetActiveWeapon()
		if active then
			surface.SetDrawColor(hv > 0.5 and C.onAccent or C.accent)
			surface.DrawRect(0, 0, ScreenScaleH(1.5), h)
		end

		UI.LerpCol(textCol, hv, (self.disabled or it.empty) and C.muted or C.text, C.onAccent)
		UI.LerpCol(tagCol, hv, C.muted, C.onAccent)
		UI.LerpCol(iconCol, hv, C.text, C.onAccent)

		local pad = ScreenScaleH(3)
		local iconW = h * 1.8
		if IsValid(it.wep) then
			it.icon, it.isTexture, it.quad = UI.GetWeaponIcon(it.wep, it.key)
		end
		if it.icon then
			UI.DrawIcon(it.icon, it.isTexture, it.quad, pad, pad * 0.5, iconW, h - pad, iconCol)
		else
			surface.SetDrawColor(tagCol)
			surface.DrawRect(pad + iconW / 2 - ScreenScaleH(3), h / 2, ScreenScaleH(6), 1)
		end

		local value
		if IsValid(it.wep) and it.wep:GetMaxClip1() > 0 and it.wep:Clip1() >= 0 then
			value = it.wep:Clip1() .. "/" .. it.wep:GetMaxClip1()
		elseif it.count then
			value = tostring(it.count)
		end

		local x = pad * 2 + iconW
		local valueW = 0
		if value then
			surface.SetFont("HGInv_Item")
			valueW = surface.GetTextSize(value) + pad
			draw.SimpleText(value, "HGInv_Item", w - pad * 2, h / 2, textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end

		if self.fitW ~= w or self.fitValue ~= value then
			self.fitW = w
			self.fitValue = value
			self.fitName = UI.FitText(name, "HGInv_Item", w - x - valueW - pad * 2)
		end

		local tag = active and (it.tag .. " · IN HANDS") or it.tag
		draw.SimpleText(self.fitName, "HGInv_Item", x, h / 2 + 1, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		draw.SimpleText(tag, "HGInv_Tag", x, h / 2 + 1, tagCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	return row
end

local viewLights = {
	{BOX_RIGHT, Color(255, 255, 255)},
	{BOX_LEFT, Color(150, 150, 150)},
	{BOX_FRONT, Color(170, 170, 170)},
	{BOX_BACK, Color(0, 0, 0)},
	{BOX_TOP, Color(255, 255, 255)},
	{BOX_BOTTOM, Color(0, 0, 0)},
}

local fitHeight, fitWidth = 75, 30
local worldEntity

local function ThirdPersonViewEntity()
	worldEntity = IsValid(worldEntity) and worldEntity or game.GetWorld()
	return worldEntity
end

local function GetPreviewTarget(ply)
	local ragdoll = ply.FakeRagdoll
	if IsValid(ragdoll) then return ragdoll, true end
	return ply, false
end

local function GetPreviewCenter(target, isRagdoll)
	if isRagdoll then
		local bone = target:LookupBone("ValveBiped.Bip01_Spine")
		local matrix = bone and target:GetBoneMatrix(bone)
		if matrix then return matrix:GetTranslation() end
		return target:WorldSpaceCenter()
	end
	return target:GetPos() + Vector(0, 0, fitHeight / 2)
end

local function DrawCharacter(ply, target)
	local oldViewEntity = GetViewEntity
	local oldTransmit = ply.shouldTransmit
	local oldTargetTransmit = target.shouldTransmit
	GetViewEntity = ThirdPersonViewEntity
	ply.shouldTransmit = true
	target.shouldTransmit = true

	local ok, err = pcall(function()
		ply:SetupBones()
		if target ~= ply then target:SetupBones() end
		target:DrawModel()
	end)

	GetViewEntity = oldViewEntity
	ply.shouldTransmit = oldTransmit
	target.shouldTransmit = oldTargetTransmit
	if not ok then ErrorNoHalt(tostring(err) .. "\n") end
end

function UI.CreateCharacterView(parent)
	local view = vgui.Create("DPanel", parent)
	view:Dock(TOP)
	view:DockMargin(0, 0, 0, ScreenScaleH(3))
	view.yaw = 20
	view.fov = 30

	function view:Think()
		if not self.dragging then return end
		local x = gui.MouseX()
		self.yaw = self.yaw - (x - self.lastX) * 0.6
		self.lastX = x
	end

	function view:Paint(w, h)
		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:Alive() then return end
		local target, isRagdoll = GetPreviewTarget(ply)
		if not IsValid(target) then return end

		local center = GetPreviewCenter(target, isRagdoll)
		local th = math.tan(math.rad(self.fov / 2))
		local tv = th * (h / math.max(w, 1))
		local dist = math.max((fitHeight / 2) / tv, (fitWidth / 2) / th)

		local dir = Angle(0, ply:EyeAngles().y + self.yaw, 0):Forward()
		local camPos = center + dir * dist
		local camAng = (-dir):Angle()

		local x, y = self:LocalToScreen(0, 0)
		cam.Start3D(camPos, camAng, self.fov, x, y, w, h, 5, dist + 200)
			render.ClearDepth()
			render.SuppressEngineLighting(true)
			render.SetLightingOrigin(center)
			render.ResetModelLighting(50 / 255, 50 / 255, 50 / 255)
			render.SetColorModulation(1, 1, 1)
			render.SetBlend(1)
			for _, l in ipairs(viewLights) do
				render.SetModelLighting(l[1], l[2].r / 255, l[2].g / 255, l[2].b / 255)
			end

			DrawCharacter(ply, target)

			render.SuppressEngineLighting(false)
		cam.End3D()
	end

	function view:OnMousePressed(code)
		if code ~= MOUSE_LEFT then return end
		self.dragging = true
		self.lastX = gui.MouseX()
		self:MouseCapture(true)
	end

	function view:OnMouseReleased(code)
		if code ~= MOUSE_LEFT then return end
		self.dragging = false
		self:MouseCapture(false)
	end

	return view
end

UI.DropCount = UI.DropCount or 10

local invFrame

local function CreateColumn(parent, title, hints, buildTop, rightText, onClose)
	local col = vgui.Create("DPanel", parent)
	local p = ScreenScaleH(5)
	local rowHead = ScreenScaleH(12)
	local headY = p + rowHead / 2
	local lineY = p + rowHead + ScreenScaleH(2)
	local footH = ScreenScaleH(15)
	local closeSize = rowHead
	col:DockPadding(p, lineY + ScreenScaleH(4), p, footH)
	col.count = 0

	if onClose then
		col.closeBtn = UI.CreateCloseButton(col, 0, p, closeSize, onClose)
		col.PerformLayout = function(self, w, h)
			self.closeBtn:SetX(w - p - closeSize)
		end
	end

	col.Paint = function(self, w, h)
		UI.DrawBox(0, 0, w, h, self)
		local rightX = onClose and (w - p - closeSize - ScreenScaleH(4)) or (w - p)
		draw.SimpleText(title, "HGInv_Item", p, headY, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(rightText or string.format("%02d", self.count), "HGInv_Tag", rightX, headY, C.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(C.line)
		surface.DrawRect(p, lineY, w - p * 2, 1)
		UI.DrawHints(hints, p, h - footH / 2)
	end

	if buildTop then buildTop(col) end

	local scroll = vgui.Create("DScrollPanel", col)
	scroll:Dock(FILL)
	UI.StyleScroll(scroll)
	scroll.Paint = function(self, w, h)
		if #self:GetCanvas():GetChildren() > 0 then return end
		draw.SimpleText("EMPTY", "HGInv_Tag", w / 2, h / 2, C.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	col.scroll = scroll

	return col
end

local function CreateStepper(col)
	local h = ScreenScaleH(16)
	local stepper = vgui.Create("DPanel", col)
	stepper:Dock(TOP)
	stepper:SetTall(h)
	stepper:DockMargin(0, 0, 0, ScreenScaleH(3))

	local function MakeButton(text, delta)
		local btn = vgui.Create("DButton", stepper)
		btn:SetText("")
		btn:Dock(RIGHT)
		btn:SetWide(h)
		btn:DockMargin(ScreenScaleH(1), 0, 0, 0)
		btn.Paint = function(self, w, bh)
			self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
			UI.DrawTile(w, bh, 0)
			if self.hover > 0.01 then
				surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, C.accent.a * self.hover)
				surface.DrawRect(0, 0, w, bh)
			end
			draw.SimpleText(text, "HGInv_Item", w / 2, bh / 2, self.hover > 0.5 and C.onAccent or C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		btn.DoClick = function()
			UI.DropCount = math.Clamp(UI.DropCount + delta, 1, 100)
		end
		return btn
	end

	MakeButton("+", 5)
	MakeButton("−", -5)

	stepper.Paint = function(self, w, sh)
		draw.SimpleText("DROP COUNT", "HGInv_Tag", 0, sh / 2, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(tostring(UI.DropCount), "HGInv_Item", w - h * 2 - ScreenScaleH(5), sh / 2, C.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
	stepper.OnMouseWheeled = function(self, delta)
		UI.DropCount = math.Clamp(UI.DropCount + delta, 1, 100)
		return true
	end
end

local function DropAmmo(id, count)
	net.Start("drop_ammo")
		net.WriteFloat(id)
		net.WriteFloat(count)
	net.SendToServer()
end

function UI.OpenPersonal()
	if IsValid(invFrame) then
		invFrame:Close()
		return
	end

	local ply = LocalPlayer()
	if not ply:Alive() then return end

	local sizeX, sizeY = math.Clamp(ScrW() * 0.72, 760, 1300), math.Clamp(ScrH() * 0.58, 440, 740)
	local gap = ScreenScaleH(5)
	local rowH = ScreenScaleH(21)

	local nameStr = string.upper(ply.GetPlayerName and ply:GetPlayerName() or ply:Nick())

	invFrame = vgui.Create("ZFrame")
	invFrame:SetTitle("")
	invFrame:SetSize(sizeX, sizeY)
	invFrame:Center()
	invFrame:MakePopup()
	invFrame:SetKeyBoardInputEnabled(false)
	invFrame:ShowCloseButton(false)
	invFrame:DockPadding(0, 0, 0, 0)
	invFrame.Paint = function() end

	invFrame.Think = function(self)
		local lp = LocalPlayer()
		if not lp:Alive() or (lp.organism and lp.organism.otrub) or (hg.otrubWakeBlock or 0) > CurTime() then self:Remove() return end
		if (self.nextSigCheck or 0) > CurTime() or not self.Rebuild then return end
		self.nextSigCheck = CurTime() + 0.15
		if UI.GetOwnSignature(lp) ~= self.signature then self:Rebuild() end
	end

	local body = vgui.Create("DPanel", invFrame)
	body:Dock(FILL)
	body.Paint = function() end

	local colBody = CreateColumn(body, "CHARACTER", {{"LMB", "DROP"}}, function(col)
		col.view = UI.CreateCharacterView(col)
	end, nameStr)
	local colWeapons = CreateColumn(body, "WEAPONS", {{"LMB", "EQUIP"}, {"RMB", "DROP"}})
	local colAmmo = CreateColumn(body, "AMMO", {{"LMB", "DROP COUNT"}, {"RMB", "DROP ALL"}}, CreateStepper, nil, function()
		if IsValid(invFrame) then invFrame:Close() end
	end)

	body.PerformLayout = function(self, w, h)
		local w1 = math.floor((w - gap * 2) * 0.3)
		local w2 = math.floor((w - gap * 2) * 0.4)
		local w3 = w - gap * 2 - w1 - w2
		colBody:SetPos(0, 0)
		colBody:SetSize(w1, h)
		if IsValid(colBody.view) then colBody.view:SetTall(math.floor(h * 0.6)) end
		colWeapons:SetPos(w1 + gap, 0)
		colWeapons:SetSize(w2, h)
		colAmmo:SetPos(w1 + w2 + gap * 2, 0)
		colAmmo:SetSize(w3, h)
	end

	function invFrame:Rebuild()
		self.signature = UI.GetOwnSignature(LocalPlayer())
		for _, col in ipairs({colBody, colWeapons, colAmmo}) do
			col.scroll:Clear()
			col.count = 0
		end

		local items = UI.GetOwnItems(LocalPlayer())
		local armorBySlot, gear, weps, ammo = {}, {}, {}, {}
		for _, item in ipairs(items) do
			if item.tab == "Armor" then
				armorBySlot[item.placement] = item
			elseif item.tab == "Equipment" or item.virtual then
				gear[#gear + 1] = item
			elseif item.tab == "Weapons" then
				weps[#weps + 1] = item
			elseif item.tab == "Ammo" then
				ammo[#ammo + 1] = item
			end
		end

		table.sort(weps, function(a, b) return a.name < b.name end)
		table.sort(ammo, function(a, b) return a.name < b.name end)

		for _, placement in ipairs(placementOrder) do
			local item = armorBySlot[placement] or {tab = "Armor", empty = true, name = "Empty", tag = string.upper(placement)}
			armorBySlot[placement] = nil
			local row = UI.CreateRow(colBody.scroll, item, rowH)
			row.disabled = item.empty or item.nodrop
			if not item.empty then colBody.count = colBody.count + 1 end
			row.DoClick = function()
				if row.disabled then return end
				UI.PlayPouch(true)
				RunConsoleCommand("hg_drop_equipment", item.key)
			end
		end

		for _, item in pairs(armorBySlot) do
			gear[#gear + 1] = item
		end

		for _, item in ipairs(gear) do
			local row = UI.CreateRow(colBody.scroll, item, rowH)
			row.disabled = item.nodrop
			colBody.count = colBody.count + 1
			row.DoClick = function()
				if row.disabled then return end
				UI.PlayPouch(true)
				if item.tab == "Equipment" then
					RunConsoleCommand("hg_drop_new_equipment", item.key)
				else
					RunConsoleCommand("hg_drop_equipment", item.key)
				end
			end
		end

		for _, item in ipairs(weps) do
			local row = UI.CreateRow(colWeapons.scroll, item, rowH)
			colWeapons.count = colWeapons.count + 1
			row.DoClick = function()
				if not IsValid(item.wep) then return end
				if item.wep ~= LocalPlayer():GetActiveWeapon() then
					surface.PlaySound("arc9_eft_shared/weapon_generic_spin" .. math.random(10) .. ".ogg")
				end
				hg.RequestWeaponSwitch(item.wep)
			end
			row.DoRightClick = function()
				if not IsValid(item.wep) then return end
				UI.PlayPouch(true)
				net.Start("hg_inv_drop_weapon")
					net.WriteEntity(item.wep)
				net.SendToServer()
			end
		end

		for _, item in ipairs(ammo) do
			local row = UI.CreateRow(colAmmo.scroll, item, rowH)
			colAmmo.count = colAmmo.count + 1
			row.DoClick = function()
				UI.PlayPouch(true)
				DropAmmo(item.key, math.min(UI.DropCount, item.count))
			end
			row.DoRightClick = function()
				UI.PlayPouch(true)
				DropAmmo(item.key, item.count)
			end
		end
	end

	invFrame:Rebuild()
end

hook.Add("OnNetVarSet", "HGInv_PersonalRefresh", function(index, key, var)
	if not IsValid(invFrame) then return end
	if key ~= "Inventory" and key ~= "Armor" and key ~= "zc_equipment" then return end
	if index ~= LocalPlayer():EntIndex() then return end
	timer.Create("HGInv_PersonalRebuild", 0, 1, function()
		if IsValid(invFrame) and invFrame.Rebuild then invFrame:Rebuild() end
	end)
end)

concommand.Add("hg_inventory", function()
	UI.OpenPersonal()
end)

hook.Add("radialOptions", "0_hg_inventory", function()
	local lp = LocalPlayer()
	local organism = lp.organism or {}
	if not lp:Alive() or organism.otrub or (hg.otrubWakeBlock or 0) > CurTime() then return end
	hg.radialOptions[#hg.radialOptions + 1] = {
		function()
			UI.OpenPersonal()
			return 0
		end,
		"Inventory"
	}
end)


local loot3D = CreateClientConVar("hg_loot3d", "1", true, false, "Show the looting menu as a floating 3D screen", 0, 1)
local LOOT3D_WIDTH = 36
local LOOT3D_DISTANCE = 30
local LOOT3D_DROP = 1
local LOOT3D_SCREEN = 0.72
local LOOT3D_CLOSE = 0.25

local panelRTs = {}

local function PanelRT(w, h)
	local key = w .. "x" .. h
	local cached = panelRTs[key]
	if cached then return cached.rt, cached.mat end

	local rt = GetRenderTargetEx("hg_inv3d_" .. key, w, h, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, 4 + 8, 0, IMAGE_FORMAT_RGBA8888)
	local mat = CreateMaterial("hg_inv3d_mat_" .. key, "UnlitGeneric", {
		["$basetexture"] = rt:GetName(),
		["$translucent"] = "1",
		["$vertexalpha"] = "1",
		["$vertexcolor"] = "1",
	})
	mat:SetTexture("$basetexture", rt)
	panelRTs[key] = {rt = rt, mat = mat}
	return rt, mat
end

local function AnchorEntity(ent)
	if ent:IsPlayer() then
		local rag = IsValid(ent.FakeRagdoll) and ent.FakeRagdoll or ent:GetNWEntity("FakeRagdoll")
		if IsValid(rag) then return rag end
	end
	return ent
end

local function Root()
	local root = UI.Active3D
	if IsValid(root) then return root end
	UI.Active3D = nil
end

local function InRoot(root, pnl)
	return pnl == root or root:IsOurChild(pnl)
end

local PanelMeta = FindMetaTable("Panel")
UI.BaseIsHovered = UI.BaseIsHovered or PanelMeta.IsHovered
UI.BaseIsChildHovered = UI.BaseIsChildHovered or PanelMeta.IsChildHovered

function PanelMeta:IsHovered()
	local root = Root()
	if root and InRoot(root, self) then return self.Hovered3D == true end
	return UI.BaseIsHovered(self)
end

function PanelMeta:IsChildHovered(...)
	local root = Root()
	if root and InRoot(root, self) then
		local hovered = UI.Hovered3D
		return IsValid(hovered) and hovered ~= self and self:IsOurChild(hovered)
	end
	return UI.BaseIsChildHovered(self, ...)
end

local function PanelAt(pnl, x, y)
	if not pnl:IsVisible() then return end
	local px, py = pnl:LocalToScreen(0, 0)
	local w, h = pnl:GetSize()
	if x < px or y < py or x >= px + w or y >= py + h then return end

	local children = pnl:GetChildren()
	for i = #children, 1, -1 do
		local child = children[i]
		if child:IsMouseInputEnabled() or #child:GetChildren() > 0 then
			local hit = PanelAt(child, x, y)
			if hit then return hit end
		end
	end
	return pnl
end

local function SetHovered(pnl)
	local old = UI.Hovered3D
	if old == pnl then return end
	if IsValid(old) then
		old.Hovered3D = nil
		old.Hovered = false
		if old.OnCursorExited then old:OnCursorExited() end
	end
	UI.Hovered3D = pnl
	if IsValid(pnl) then
		pnl.Hovered3D = true
		pnl.Hovered = true
		if pnl.OnCursorEntered then pnl:OnCursorEntered() end
	end
end

local function Bubble(pnl, method, ...)
	local root = Root()
	while IsValid(pnl) do
		if pnl[method] then
			local result = pnl[method](pnl, ...)
			if method ~= "OnMouseWheeled" or result then return pnl end
		end
		if pnl == root then return end
		pnl = pnl:GetParent()
	end
end

function UI.Attach3D(panel, ent)
	if not loot3D:GetBool() or not IsValid(panel) then return end

	panel:SetPaintedManually(true)
	panel:Stop()
	panel:SetAlpha(255)
	panel:SetPos(0, 0)
	panel.First = function() end
	panel.Close = function(self)
		if self.close3D then return end
		self.close3D = CurTime()
		SetHovered(nil)
		if IsValid(self.capture3D) then self.capture3D:Remove() end
		timer.Simple(LOOT3D_CLOSE, function()
			if not IsValid(self) then return end
			if self.OnClose then self:OnClose() end
			self:Remove()
		end)
	end
	panel:SetMouseInputEnabled(false)
	panel:SetKeyboardInputEnabled(false)
	panel.ent3D = ent
	panel.open3D = CurTime()
	UI.Active3D = panel
	UI.Hovered3D = nil

	local capture = vgui.Create("EditablePanel")
	capture:SetSize(ScrW(), ScrH())
	capture:MakePopup()
	capture:SetKeyboardInputEnabled(false)
	capture.Paint = function() end
	panel.capture3D = capture

	function capture:Think()
		if not IsValid(panel) or UI.Active3D ~= panel then
			SetHovered(nil)
			self:Remove()
		end
	end

	function capture:OnMousePressed(code)
		local target = UI.Hovered3D
		if not IsValid(target) then
			if code == MOUSE_RIGHT then panel:Remove() end
			return
		end
		self.pressed = target
		if target.OnMousePressed then target:OnMousePressed(code) end
	end

	function capture:OnMouseReleased(code)
		local target = self.pressed
		self.pressed = nil
		if not IsValid(target) then return end
		if target.OnMouseReleased then target:OnMouseReleased(code) end
		if UI.Hovered3D ~= target then return end
		if target.Depressed then return end
		if code == MOUSE_LEFT and not target.OnMouseReleased then Bubble(target, "DoClick") end
		if code == MOUSE_RIGHT and not target.OnMouseReleased then Bubble(target, "DoRightClick") end
	end

	function capture:OnMouseWheeled(delta)
		Bubble(UI.Hovered3D, "OnMouseWheeled", delta)
	end

	local oldRemove = panel.OnRemove
	function panel:OnRemove()
		if IsValid(self.capture3D) then self.capture3D:Remove() end
		if UI.Active3D == self then
			SetHovered(nil)
			UI.Active3D = nil
		end
		if oldRemove then oldRemove(self) end
	end
end

local function OpenLootMenu()
	local panel = Root()
	if panel then return panel end
	panel = UI.LootMenu
	if IsValid(panel) and panel:IsVisible() then return panel end
end

hook.Add("PlayerBindPress", "HGInv_3DReloadClose", function(ply, bind, pressed)
	if not string.find(bind, "+reload", 1, true) then return end
	if OpenLootMenu() then return true end
end)

hook.Add("Think", "HGInv_ReloadClose", function()
	local key = input.LookupBinding("+reload")
	local code = key and input.GetKeyCode(key) or 0
	local down = code > 0 and input.IsKeyDown(code)
	local wasDown = UI.ReloadHeld
	UI.ReloadHeld = down
	if not down or wasDown then return end

	local panel = OpenLootMenu()
	if not panel or panel.close3D or panel.closingByKey then return end
	if gui.IsConsoleVisible() or gui.IsGameUIVisible() then return end
	local focus = vgui.GetKeyboardFocus()
	if IsValid(focus) and focus:GetClassName() == "TextEntry" then return end

	panel.closingByKey = true
	panel:Close()
end)

hook.Add("PostRender", "HGInv_3DPaint", function()
	local panel = Root()
	if not panel then return end

	local w, h = panel:GetSize()
	if w <= 0 or h <= 0 then return end
	local rt = PanelRT(w, h)

	render.PushRenderTarget(rt)
		render.SetScissorRect(0, 0, 0, 0, false)
		render.OverrideAlphaWriteEnable(true, true)
		render.Clear(0, 0, 0, 0, true, true)
		cam.Start2D()
			UI.Render3D = true
			panel:PaintManual()
			UI.Render3D = false
		cam.End2D()
		render.OverrideAlphaWriteEnable(false)
	render.PopRenderTarget()
end)

local function DrawBracket(x, y, len, thick, sx, sy)
	surface.DrawRect(sx > 0 and x or x - len, sy > 0 and y or y - thick, len, thick)
	surface.DrawRect(sx > 0 and x or x - thick, sy > 0 and y or y - len, thick, len)
end

hook.Add("PostDrawTranslucentRenderables", "HGInv_3D", function(depth, skybox, skybox3d)
	if skybox or skybox3d then return end

	local panel = Root()
	if not panel then return end

	local w, h = panel:GetSize()
	if w <= 0 or h <= 0 then return end
	local _, mat = PanelRT(w, h)

	local view = render.GetViewSetup()
	local now = CurTime()
	local open = math.ease.OutCubic(math.Clamp((now - (panel.open3D or 0)) / 0.45, 0, 1))
	if panel.close3D then
		open = open * (1 - math.ease.InCubic(math.Clamp((now - panel.close3D) / LOOT3D_CLOSE, 0, 1)))
	end

	local visibleW = 2 * LOOT3D_DISTANCE * math.tan(math.rad(view.fov / 2))
	local worldW = math.min(visibleW * LOOT3D_SCREEN, LOOT3D_WIDTH * 2)
	local scale = worldW / w * (0.9 + 0.1 * open)
	local worldH = h * scale

	local vang = view.angles
	local target = view.origin + vang:Forward() * LOOT3D_DISTANCE - vang:Up() * LOOT3D_DROP
	panel.anchor3D = target
	local anchor = target

	local mx, my = input.GetCursorPos()

	local ang = Angle(vang.p, vang.y, vang.r)
	ang:RotateAroundAxis(ang:Up(), -90)
	ang:RotateAroundAxis(ang:Forward(), 90 + (1 - open) * 12)

	local right, down, normal = ang:Forward(), ang:Right(), ang:Up()
	local topLeft = anchor - right * (worldW / 2) - down * (worldH / 2)

	cam.IgnoreZ(true)
	cam.Start3D2D(topLeft - normal * 0.6, ang, scale)
		surface.SetDrawColor(0, 0, 0, 110 * open)
		surface.DrawRect(18, 22, w, h)
	cam.End3D2D()

	cam.Start3D2D(topLeft, ang, scale)
		surface.SetMaterial(mat)
		surface.SetDrawColor(255, 255, 255, 255 * open)
		surface.DrawTexturedRect(0, 0, w, h)

		draw.NoTexture()
		local gap = 14 + (1 - open) * 40
		local len, thick = 46, 4
		surface.SetDrawColor(255, 255, 255, 230 * open)
		DrawBracket(-gap, -gap, len, thick, 1, 1)
		DrawBracket(w + gap, -gap, len, thick, -1, 1)
		DrawBracket(-gap, h + gap, len, thick, 1, -1)
		DrawBracket(w + gap, h + gap, len, thick, -1, -1)

		local pulse = 0.5 + 0.5 * math.sin(now * 3)
		surface.SetDrawColor(255, 255, 255, (40 + 60 * pulse) * open)
		surface.DrawRect(w * 0.5 - 60, h + gap + 6, 120, 2)
	cam.End3D2D()
	cam.IgnoreZ(false)

	local hovered
	local dir = util.AimVector(view.angles, view.fov, mx, my, ScrW(), ScrH())
	local hit = util.IntersectRayWithPlane(view.origin, dir, topLeft, normal)
	if hit and not panel.close3D then
		local rel = hit - topLeft
		local lx, ly = rel:Dot(right) / scale, rel:Dot(down) / scale
		if lx >= 0 and ly >= 0 and lx < w and ly < h then
			local rx, ry = panel:LocalToScreen(0, 0)
			hovered = PanelAt(panel, rx + lx, ry + ly)
		end
	end
	SetHovered(hovered)
end)
