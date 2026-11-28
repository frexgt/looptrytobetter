-- "addons\\loop\\lua\\homigrad\\weaponicons\\cl_weapon_icons.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.WeaponIcons = hg.WeaponIcons or {}
local WI = hg.WeaponIcons

WI.W = 1024
WI.H = 512
WI.Super = 2
WI.Folder = "hg_icons"
WI.Margin = 1.08
WI.MaxAge = 14 * 86400
WI.MaxFiles = 100
WI.Cache = WI.Cache or {}
WI.Generated = WI.Generated or {}
WI.Queue = WI.Queue or {}

local flip = CreateClientConVar("hg_wepicon_flip", "0", true, false, "Muzzle points right instead of left", 0, 1)
local roll = CreateClientConVar("hg_wepicon_roll", "0", true, false, "Extra roll applied to the weapon", -180, 180)

local bigRT, smallRT, bigMat
local missUntil = {}
local nextCapture = 0

local function AttachmentKey(wep)
	local atts = wep:GetNetVar("attachments") or wep.attachments
	if not istable(atts) then return "" end

	local parts = {}
	for placement, att in pairs(atts) do
		if istable(att) and isstring(att[1]) and att[1] ~= "empty" then
			parts[#parts + 1] = placement .. "=" .. att[1]
		end
	end
	table.sort(parts)
	return table.concat(parts, ";")
end

local function IconKey(class, attKey)
	return class .. "_v2_" .. util.CRC(attKey)
end

local function IconPath(key)
	return WI.Folder .. "/" .. key .. ".png"
end

local function StoreIcon(key)
	local mat = Material("../data/" .. IconPath(key), "smooth mips")
	if mat:IsError() then
		WI.Cache[key] = false
		return false
	end
	WI.Cache[key] = mat
	WI.Generated[mat] = true
	return mat
end

local function LoadIcon(key)
	local cached = WI.Cache[key]
	if cached ~= nil then return cached end
	if (missUntil[key] or 0) > RealTime() then return end
	if file.Exists(IconPath(key), "DATA") then return StoreIcon(key) end
	missUntil[key] = RealTime() + 2
end

function WI.IsGenerated(icon)
	return WI.Generated[icon] == true
end

function WI.Get(wep, class)
	if not isentity(wep) or not IsValid(wep) or not wep.DrawAttachments or not wep.CreateWorldModel then
		if not class then return end
		return LoadIcon(IconKey(class, "")) or nil
	end

	local key = IconKey(wep:GetClass(), AttachmentKey(wep))
	local icon = LoadIcon(key)
	if icon then return icon end
	if icon == nil then WI.Queue[key] = wep end
end

local function Targets()
	if bigRT then return end
	local flags = bit.bor(4, 8, 256)
	bigRT = GetRenderTargetEx("hg_wepicon_big", WI.W * WI.Super, WI.H * WI.Super, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_SEPARATE, flags, 0, IMAGE_FORMAT_RGBA8888)
	smallRT = GetRenderTargetEx("hg_wepicon_small", WI.W, WI.H, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, flags, 0, IMAGE_FORMAT_RGBA8888)
	bigMat = CreateMaterial("hg_wepicon_big_mat", "UnlitGeneric", {
		["$basetexture"] = bigRT:GetName(),
		["$translucent"] = "1",
		["$vertexcolor"] = "1",
		["$vertexalpha"] = "1",
	})
	WI.PreviewMat = CreateMaterial("hg_wepicon_small_mat", "UnlitGeneric", {
		["$basetexture"] = smallRT:GetName(),
		["$translucent"] = "1",
		["$vertexcolor"] = "1",
		["$vertexalpha"] = "1",
	})
	bigMat:SetTexture("$basetexture", bigRT)
	WI.PreviewMat:SetTexture("$basetexture", smallRT)
end

local function Pose(wep)
	local pos, ang = LocalToWorld(wep.WorldPos or vector_origin, (wep.WorldAng or angle_zero) + (wep.WorldAng2 or angle_zero), vector_origin, Angle(0, 0, roll:GetFloat()))
	if wep:ShouldUseFakeModel() then
		pos, ang = LocalToWorld(wep.FakePos or vector_origin, wep.FakeAng or angle_zero, pos, ang)
	end
	return pos, ang
end

local function PlaceModel(wm, pos, ang)
	wm:SetRenderOrigin(pos)
	wm:SetRenderAngles(ang)
	wm:SetPos(pos)
	wm:SetAngles(ang)
	wm:InvalidateBoneCache()
end

local function DrawParts(wep, wm)
	wm:SetupBones()
	wm:DrawModel()

	if wep.DrawModularParts then wep:DrawModularParts() end
	wep:DrawAttachments()
end

local function DrawWeapon(wep, pos, ang)
	local wm = wep:GetWM() or wep:CreateWorldModel()
	if not IsValid(wm) then return end

	local oldPos, oldAng = wm:GetPos(), wm:GetAngles()
	local oldSeq, oldCycle = wm:GetSequence(), wm:GetCycle()
	local oldGetter = wep.GetWeaponEntity

	local seq = wm:LookupSequence(wep.AnimList and wep.AnimList.idle or "idle")
	if seq and seq >= 0 then wm:SetSequence(seq) end
	wm:SetCycle(0)
	PlaceModel(wm, pos, ang)
	wep.GetWeaponEntity = function() return wm end

	local ok, err = pcall(DrawParts, wep, wm)

	wep.GetWeaponEntity = oldGetter
	wm:SetSequence(oldSeq)
	wm:SetCycle(oldCycle)
	PlaceModel(wm, oldPos, oldAng)

	if not ok then error(err, 0) end
end

local function Lighting(pos)
	render.SuppressEngineLighting(true)
	render.SetLightingOrigin(pos)
	render.ResetModelLighting(0.3, 0.3, 0.32)
	render.SetModelLighting(BOX_TOP, 1, 1, 1)
	render.SetModelLighting(BOX_LEFT, 0.75, 0.75, 0.75)
	render.SetModelLighting(BOX_RIGHT, 0.75, 0.75, 0.75)
	render.SetModelLighting(BOX_FRONT, 0.45, 0.45, 0.45)
	render.SetModelLighting(BOX_BACK, 0.45, 0.45, 0.45)
	render.SetModelLighting(BOX_BOTTOM, 0.15, 0.15, 0.16)
	render.SetColorModulation(1, 1, 1)
	render.SetBlend(1)
	render.MaterialOverride()
end

local function RenderPass(wep, pos, ang, view)
	local w, h = WI.W * WI.Super, WI.H * WI.Super

	render.PushRenderTarget(bigRT)
	render.Clear(128, 128, 128, 0, true, true)

	render.SetStencilEnable(true)
	render.ClearStencil()
	render.SetStencilWriteMask(255)
	render.SetStencilTestMask(255)
	render.SetStencilReferenceValue(1)
	render.SetStencilCompareFunction(STENCIL_ALWAYS)
	render.SetStencilPassOperation(STENCIL_REPLACE)
	render.SetStencilFailOperation(STENCIL_KEEP)
	render.SetStencilZFailOperation(STENCIL_KEEP)

	cam.Start({
		type = "3D",
		origin = view.origin,
		angles = view.angles,
		x = 0, y = 0, w = w, h = h,
		znear = 1, zfar = 4096,
		ortho = {left = -view.x, right = view.x, top = -view.y, bottom = view.y},
	})
		render.SetWriteDepthToDestAlpha(false)
		Lighting(pos)
		local ok, err = pcall(DrawWeapon, wep, pos, ang)
		render.SuppressEngineLighting(false)
		render.SetWriteDepthToDestAlpha(true)
	cam.End3D()

	render.SetStencilCompareFunction(STENCIL_EQUAL)
	render.SetStencilPassOperation(STENCIL_KEEP)
	render.OverrideColorWriteEnable(true, false)
	render.OverrideAlphaWriteEnable(true, true)
	cam.Start2D()
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawRect(0, 0, w, h)
	cam.End2D()
	render.OverrideAlphaWriteEnable(false)
	render.OverrideColorWriteEnable(false)
	render.SetStencilEnable(false)

	render.PopRenderTarget()

	if not ok then ErrorNoHalt("[weapon icons] " .. tostring(err) .. "\n") end
	return ok
end

local function Scan(step)
	local w, h = WI.W * WI.Super, WI.H * WI.Super
	render.PushRenderTarget(bigRT)
	render.CapturePixels()
	local x0, y0, x1, y1 = w, h, -1, -1
	for y = 0, h - 1, step do
		for x = 0, w - 1, step do
			local r, g, b, a = render.ReadPixel(x, y)
			local filled
			if a then
				filled = a > 8
			else
				filled = math.abs(r - 128) + math.abs(g - 128) + math.abs(b - 128) > 12
			end
			if filled then
				if x < x0 then x0 = x end
				if y < y0 then y0 = y end
				if x > x1 then x1 = x end
				if y > y1 then y1 = y end
			end
		end
	end
	render.PopRenderTarget()
	if x1 < 0 then return end
	return x0, y0, x1 + step, y1 + step
end

local function Measure(view, x0, y0, x1, y1)
	local w, h = WI.W * WI.Super, WI.H * WI.Super
	local upp = view.x * 2 / w
	return {
		right = ((x0 + x1) / 2 - w / 2) * upp,
		up = (h / 2 - (y0 + y1) / 2) * upp,
		halfW = (x1 - x0) / 2 * upp,
		halfH = (y1 - y0) / 2 * upp,
	}
end

local function MakeView(center, camAng, offRight, offUp, halfX)
	return {
		origin = center + camAng:Right() * offRight + camAng:Up() * offUp - camAng:Forward() * 1024,
		angles = camAng,
		x = halfX,
		y = halfX * WI.H / WI.W,
	}
end

local function Downsample()
	render.PushRenderTarget(smallRT)
	render.Clear(0, 0, 0, 0, true, true)
	cam.Start2D()
		render.OverrideBlend(true, BLEND_ONE, BLEND_ZERO, BLENDFUNC_ADD, BLEND_ONE, BLEND_ZERO, BLENDFUNC_ADD)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(bigMat)
		surface.DrawTexturedRect(0, 0, WI.W, WI.H)
		render.OverrideBlend(false)
		local data = render.Capture({format = "png", x = 0, y = 0, w = WI.W, h = WI.H, alpha = true})
	cam.End2D()
	render.PopRenderTarget()
	return data
end

local function Axis(p0, p1)
	if math.abs(p0) < 0.01 then return 1 end
	return (p0 - p1) / p0 < 0 and -1 or 1
end

function WI.Capture(wep, preview)
	Targets()

	local class = wep:GetClass()
	local key = IconKey(class, AttachmentKey(wep))
	WI.Cache[key] = WI.Cache[key] or false
	local pos, ang = Pose(wep)
	local camAng = flip:GetBool() and Angle(0, 90, 0) or Angle(0, -90, 0)
	local center = Vector(pos)

	local probe = MakeView(center, camAng, 0, 0, 96)
	if not RenderPass(wep, pos, ang, probe) then return end
	local x0, y0, x1, y1 = Scan(6)
	if not x0 then
		print("[weapon icons] " .. class .. ": nothing was drawn")
		return
	end

	local m = Measure(probe, x0, y0, x1, y1)
	local halfX = math.max(m.halfW, m.halfH * WI.W / WI.H) * WI.Margin

	local shifted = MakeView(center, camAng, m.right, m.up, probe.x)
	if not RenderPass(wep, pos, ang, shifted) then return end
	local sx0, sy0, sx1, sy1 = Scan(6)
	if not sx0 then
		print("[weapon icons] " .. class .. ": lost the weapon while centering")
		return
	end
	local s = Measure(shifted, sx0, sy0, sx1, sy1)
	local offRight = m.right * Axis(m.right, s.right)
	local offUp = m.up * Axis(m.up, s.up)

	local view = MakeView(center, camAng, offRight, offUp, halfX)
	if not RenderPass(wep, pos, ang, view) then return end
	local fx0, fy0, fx1, fy1 = Scan(8)
	if not fx0 then
		print("[weapon icons] " .. class .. ": final frame is empty")
		return
	end
	local f = Measure(view, fx0, fy0, fx1, fy1)
	if math.abs(f.right) > view.x * 0.25 or math.abs(f.up) > view.y * 0.25 then
		print("[weapon icons] " .. class .. ": centering failed")
		return
	end

	local data = Downsample()
	if not data then
		print("[weapon icons] " .. class .. ": capture failed")
		return
	end

	file.CreateDir(WI.Folder)
	local path = IconPath(key)
	file.Write(path, data)

	local mat = WI.Cache[key] or StoreIcon(key)
	local tex = mat and mat:GetTexture("$basetexture")
	if tex then tex:Download() end

	if preview then
		print("[weapon icons] saved data/" .. path .. " (" .. string.NiceSize(#data) .. ")")
		WI.OpenPreview(class, "data/" .. path)
	end
end

function WI.Render(wep)
	hook.Add("PostRender", "HG_WeaponIconRender", function()
		hook.Remove("PostRender", "HG_WeaponIconRender")
		if IsValid(wep) then WI.Capture(wep, true) end
	end)
end

hook.Add("PostRender", "HG_WeaponIconQueue", function()
	if RealTime() < nextCapture then return end

	local key, wep = next(WI.Queue)
	if not key then return end
	WI.Queue[key] = nil
	nextCapture = RealTime() + 0.25

	if IsValid(wep) and not wep.reload and IconKey(wep:GetClass(), AttachmentKey(wep)) == key then
		WI.Capture(wep)
	end
end)

function WI.OpenPreview(class, path)
	if IsValid(WI.Preview) then WI.Preview:Remove() end
	local S = hg.MenuStyle

	local frame = vgui.Create("EditablePanel")
	WI.Preview = frame
	local fw = math.min(ScrW() * 0.6, ScreenScale(320))
	local iconH = fw / 2 * WI.H / WI.W
	local head = ScreenScale(22)
	frame:SetSize(fw, head + iconH + ScreenScale(14))
	frame:Center()
	frame:MakePopup()

	local close = vgui.Create("DButton", frame)
	close:SetText("")
	close:SetSize(ScreenScale(12), ScreenScale(12))
	close:SetPos(fw - ScreenScale(16), ScreenScale(5))
	function close:Paint(w, h)
		surface.SetDrawColor(self:IsHovered() and S.col.ink or S.col.mute)
		local p = w * 0.25
		surface.DrawLine(p, p, w - p, h - p)
		surface.DrawLine(w - p, p, p, h - p)
	end
	function close:DoClick() frame:Remove() end

	function frame:Paint(w, h)
		surface.SetDrawColor(S.col.plate)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(S.col.hair)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		local p = ScreenScale(6)
		draw.SimpleText("WEAPON ICON", "ZME_Small", p, p, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(string.upper(class), "ZME_Tiny", p, head - p, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

		local half = w / 2
		surface.SetDrawColor(236, 236, 236)
		surface.DrawRect(0, head, half, iconH)
		surface.SetDrawColor(18, 18, 18)
		surface.DrawRect(half, head, half, iconH)

		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(WI.PreviewMat)
		surface.DrawTexturedRect(0, head, half, iconH)
		surface.DrawTexturedRect(half, head, half, iconH)

		draw.SimpleText(path, "ZME_Tiny", p, h - ScreenScale(7), S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

net.Receive("hg_wepicon_ready", function()
	local index = net.ReadUInt(16)
	local class = net.ReadString()
	local needAtts = net.ReadBool()
	local tries = 0

	timer.Create("HG_WeaponIconWait", 0.1, 40, function()
		tries = tries + 1
		local wep = Entity(index)
		local ready = IsValid(wep) and wep:GetClass() == class and (not needAtts or wep:GetNetVar("attachments") ~= nil)
		if ready then
			timer.Remove("HG_WeaponIconWait")
			WI.Render(wep)
		elseif tries >= 40 then
			print("[weapon icons] " .. class .. ": entity did not arrive")
		end
	end)
end)

function WI.Cleanup()
	local now = os.time()
	local kept = {}

	for _, name in ipairs(file.Find(WI.Folder .. "/*.png", "DATA")) do
		local path = WI.Folder .. "/" .. name
		local time = file.Time(path, "DATA")
		if not string.find(name, "_v2_%d+%.png$") or now - time > WI.MaxAge then
			file.Delete(path)
		else
			kept[#kept + 1] = {path = path, time = time}
		end
	end

	table.sort(kept, function(a, b) return a.time > b.time end)
	for i = WI.MaxFiles + 1, #kept do
		file.Delete(kept[i].path)
	end
end

hook.Add("InitPostEntity", "HG_WeaponIconCleanup", WI.Cleanup)

concommand.Add("hg_weapon_icon_clear", function()
	local files = file.Find(WI.Folder .. "/*.png", "DATA")
	for _, name in ipairs(files) do
		file.Delete(WI.Folder .. "/" .. name)
	end
	WI.Cache = {}
	WI.Generated = {}
	WI.Queue = {}
	missUntil = {}
	print("[weapon icons] removed " .. #files .. " icons")
end)

concommand.Add("hg_weapon_icon", function(ply, cmd, args)
	local class = args[1] or "weapon_famas"
	net.Start("hg_wepicon_request")
		net.WriteString(class)
		local count = math.min(#args - 1, 15)
		net.WriteUInt(math.max(count, 0), 4)
		for i = 1, count do net.WriteString(args[i + 1]) end
	net.SendToServer()
end)
