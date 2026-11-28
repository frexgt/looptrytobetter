-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\homicide\\cl_hud.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE
local vgui_color_main = Color(150, 80, 0, 255)
local vgui_color_warning = Color(150, 0, 0, 255)
local vgui_color_bg = Color(50, 50, 50, 255)
local vgui_color_ready = Color(0, 150, 50, 255)
local vgui_color_notready = Color(0, 50, 0, 255)
local vgui_color_text_main = Color(150, 50, 0, 255)
local vgui_color_text_shadow = Color(0, 0, 0, 255)

local mat_gradientdown = Material("vgui/gradient_down")

local function draw_shadow_text(text, cx, cy)
	draw.DrawText(text, "HomigradFontMedium", cx + 1, cy + 1, vgui_color_text_shadow, TEXT_ALIGN_CENTER)
	draw.DrawText(text, "HomigradFontMedium", cx, cy, vgui_color_text_main, TEXT_ALIGN_CENTER)
end

local vector_one = Vector(1, 1, 1)

local function draw_RotatedText(text, font, x, y, color, ang, scale)
	render.PushFilterMag(TEXFILTER.ANISOTROPIC)
	render.PushFilterMin(TEXFILTER.ANISOTROPIC)

	local m = Matrix()
	
	m:Translate(Vector(x, y, 0))
	m:Rotate(Angle(0, ang, 0))
	m:Scale(vector_one * (scale or 1))

	surface.SetFont(font)
	
	local w, h = surface.GetTextSize(text)

	m:Translate(Vector(-w / 2, -h / 2, 0))

	cam.PushModelMatrix(m, true)
		draw.DrawText(text, font, 0, 0, color)
	cam.PopModelMatrix()

	render.PopFilterMag()
	render.PopFilterMin()
end

hook.Add("HUDPaint", "HMCD_SubRoles_Abilities", function()
	local ply = LocalPlayer()
	local aim_ent, other_ply, trace = MODE.GetPlayerTraceToOther(ply)
	local after_text_offset = 5
	local y_offset = 30
	y_offset = y_offset + ScreenScale(15)
	
	surface.SetFont("HomigradFontMedium")
	
	if(ply:Alive())then
		if(ply.isTraitor)then
			if(ply.SubRole == "traitor_infiltrator" or ply.SubRole == "traitor_infiltrator_soe")then
				local text = "(HOLD)[ALT + E] Break Neck"
				local tw, th = surface.GetTextSize(text)
				local cx, cy = trace.HitPos:ToScreen().x, trace.HitPos:ToScreen().y
				cy = cy + y_offset
				
				if((IsValid(aim_ent) and other_ply and MODE.CanPlayerBreakOtherNeck(ply, aim_ent)) or ply.Ability_NeckBreak)then
					draw_shadow_text(text, cx, cy)
					
					if(ply.Ability_NeckBreak)then
						local frac = ply.Ability_NeckBreak.Progress / 100
						
						surface.SetDrawColor(vgui_color_text_main)
						surface.DrawRect(cx - tw / 2, cy, tw * frac, th)
					end
				
					y_offset = y_offset + th + after_text_offset
				end
				
			end

			if(ply.SubRole == "traitor_infiltrator" or ply.SubRole == "traitor_infiltrator_soe" or ply.SubRole == "traitor_hitman")then
				if(IsValid(aim_ent))then
					if(aim_ent:IsRagdoll())then
						local text = "[ALT + R] Exchange Appearances"
						local tw, th = surface.GetTextSize(text)
						local cx, cy = trace.HitPos:ToScreen().x, trace.HitPos:ToScreen().y

						draw_shadow_text(text, cx, cy + y_offset)

						y_offset = y_offset + th + after_text_offset
					end
				end
			end
			
			if(ply.SubRole == "traitor_assasin" or ply.SubRole == "traitor_assasin_soe" or ply.PlayerClassName == "sc_infiltrator")then
				local aim_ent, other_ply, trace = MODE.GetPlayerTraceToOther(ply, nil, MODE.DisarmReach)
				local text = "(HOLD)[ALT + E] Disarm"
				local tw, th = surface.GetTextSize(text)
				local cx, cy = trace.HitPos:ToScreen().x, trace.HitPos:ToScreen().y
				cy = cy + y_offset
				
				if((IsValid(aim_ent) and other_ply and MODE.CanPlayerDisarmOtherPly(ply, other_ply, MODE.DisarmReach) and MODE.CanPlayerDisarmOther(ply, aim_ent, MODE.DisarmReach)) or ply.Ability_Disarm)then
					draw_shadow_text(text, cx, cy)
					
					if(ply.Ability_Disarm)then
						local frac = ply.Ability_Disarm.Progress / 100
						
						surface.SetDrawColor(vgui_color_text_main)
						surface.DrawRect(cx - tw / 2, cy, tw * frac, th)
					end
					
					y_offset = y_offset + th + after_text_offset
				end
			end
			
			if(ply.SubRole == "traitor_chemist")then
				local after_side_bar_offset = 5
				local bar_border = 5
				local bar_width = ScreenScale(20)
				local bar_height = ScreenScale(80)
				local bar_y = (ScrH() - bar_height) / 2
				local bar_x = ScrW() - after_side_bar_offset
				ply.PassiveAbility_ChemicalAccumulation = ply.PassiveAbility_ChemicalAccumulation or {}
				ply.PassiveAbility_VGUI_ChemicalAccumulation = ply.PassiveAbility_VGUI_ChemicalAccumulation or {}
				
				for chemical_name, amt in pairs(ply.PassiveAbility_ChemicalAccumulation) do
					ply.PassiveAbility_VGUI_ChemicalAccumulation[chemical_name] = ply.PassiveAbility_VGUI_ChemicalAccumulation[chemical_name] or 0
					ply.PassiveAbility_VGUI_ChemicalAccumulation[chemical_name] = Lerp(FrameTime() * 3, ply.PassiveAbility_VGUI_ChemicalAccumulation[chemical_name], amt)
					if(ply.PassiveAbility_VGUI_ChemicalAccumulation[chemical_name] > 0.1)then
						surface.SetDrawColor(vgui_color_bg)
						surface.DrawRect(bar_x - bar_width, bar_y, bar_width, bar_height)
						
						local frac = math.min(ply.PassiveAbility_VGUI_ChemicalAccumulation[chemical_name] / 100, 1)
						local y_end = bar_y + bar_border + bar_height - bar_border * 2
						local y_start = y_end - ((bar_height - bar_border * 2) * frac)
						local height = y_end - y_start
						
						surface.SetDrawColor(vgui_color_main)
						surface.DrawRect(bar_x - bar_width + bar_border, y_start, bar_width - bar_border * 2, height)
						
						render.SetScissorRect(bar_x - bar_width + bar_border, y_start, bar_x - bar_border, y_start + height, true)
							surface.SetDrawColor(vgui_color_warning)
							surface.SetMaterial(mat_gradientdown)
							surface.DrawTexturedRect(bar_x - bar_width + bar_border, bar_y + bar_border, bar_width - bar_border * 2, bar_height - bar_border * 2)
						render.SetScissorRect(0, 0, 0, 0, false)
						
						local tcx, tcy = bar_x - bar_width / 2, bar_y + bar_height / 2
						
						draw_RotatedText(chemical_name, "HomigradFontMedium", tcx, tcy, vgui_color_text_shadow, 90, 1)
						
						bar_x = bar_x - bar_width - after_side_bar_offset
					end
				end
			end
		end
		
		--\\Professions
		
		--//
	end
end)


--// Я ебал это делать

local function CreateTraitorPanelFonts()
	surface.CreateFont("ZB_TPTitle", {font = "Manrope", size = ScreenScaleH(8.5), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_TPTag", {font = "Manrope", size = ScreenScaleH(6), weight = 700, extended = true, antialias = true})
	surface.CreateFont("ZB_TPWord", {font = "ITC Garamond Book", size = ScreenScaleH(17), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_TPName", {font = "Manrope", size = ScreenScaleH(7.5), weight = 700, extended = true, antialias = true})
end

CreateTraitorPanelFonts()
hook.Add("OnScreenSizeChanged", "ZB_TraitorPanelFonts", CreateTraitorPanelFonts)

local traitor_panel = {
	dead_anim = {},
	visible = true,
	smooth_toggle = 0,
	last_toggle_time = 0,
	toggle_cooldown = 0.3,
	assistant_status_cache = {},
	assistant_avatars = {},
}

local function CreateAvatarPanel(steamid)
	if not steamid or steamid == "" then return nil end

	local avatar = traitor_panel.assistant_avatars[steamid]
	if IsValid(avatar) then return avatar end

	avatar = vgui.Create("AvatarImage")
	avatar:SetPaintedManually(true)
	avatar:SetMouseInputEnabled(false)

	local ply = player.GetBySteamID(steamid)
	if IsValid(ply) then avatar:SetPlayer(ply, 32) end

	traitor_panel.assistant_avatars[steamid] = avatar
	return avatar
end

hook.Add("PlayerButtonDown", "TraitorPanelToggle", function(ply, btn)
	if ply ~= LocalPlayer() or btn ~= KEY_F4 then return end
	if not LocalPlayer().isTraitor then return end

	local current_time = CurTime()
	if current_time - traitor_panel.last_toggle_time < traitor_panel.toggle_cooldown then return end

	traitor_panel.last_toggle_time = current_time
	traitor_panel.visible = not traitor_panel.visible
	surface.PlaySound(traitor_panel.visible and "shitty/tap_depress.wav" or "shitty/tap_release.wav")
end)

net.Receive("HMCD_UpdateTraitorAssistants", function()
	local count = net.ReadUInt(8)
	MODE.TraitorsLocal = {}

	for i = 1, count do
		local color = net.ReadColor()
		local name = net.ReadString()
		local steamID = net.ReadString()

		table.insert(MODE.TraitorsLocal, {color, name, steamID})
	end
end)

net.Receive("HMCD_TraitorDeathState", function()
	local traitor_name = net.ReadString()
	local is_alive = net.ReadBool()

	if traitor_name and traitor_name ~= "" then
		traitor_panel.assistant_status_cache[traitor_name] = is_alive
	end
end)

local function GetPartners(ply)
	local partners = {}
	local ownName = ply.CurAppearance and ply.CurAppearance.AName or ply:GetPlayerName()

	for _, info in ipairs(MODE.TraitorsLocal or {}) do
		if not info or #info < 2 then continue end

		local steamID = info[3] or ""
		local found = steamID ~= "" and player.GetBySteamID(steamID) or nil
		if not IsValid(found) then
			for _, v in player.Iterator() do
				if v:GetPlayerName() == info[2] then
					found = v
					break
				end
			end
		end

		if found == ply or (not IsValid(found) and info[2] == ownName) then continue end

		local alive = traitor_panel.assistant_status_cache[info[2]] ~= false
		if IsValid(found) then
			alive = found:Alive() and not (found.organism and found.organism.incapacitated)
			traitor_panel.assistant_status_cache[info[2]] = alive
		end

		partners[#partners + 1] = {name = info[2], color = info[1], steamID = steamID, alive = alive}
	end

	return partners
end

hook.Add("HUDPaint", "DrawTraitorPanel", function()
	local ply = LocalPlayer()
	if not ply.isTraitor or not ply:Alive() then
		traitor_panel.visible = false
		return
	end

	local is_main = ply.MainTraitor
	local partners = is_main and GetPartners(ply) or {}

	local w = ScreenScaleH(150)
	local pad = ScreenScaleH(7)
	local headH = ScreenScaleH(22)
	local wordH = ScreenScaleH(20)
	local rowH = ScreenScaleH(18)
	local tagH = ScreenScaleH(12)

	local h = headH + tagH + wordH * 2 + pad
	if is_main then h = h + tagH + math.max(#partners, 1) * rowH + pad end

	local target = traitor_panel.visible and 0 or (w + ScreenScaleH(20))
	traitor_panel.smooth_toggle = Lerp(FrameTime() * 10, traitor_panel.smooth_toggle, target)

	local x = ScrW() - w - ScreenScaleH(10) + traitor_panel.smooth_toggle
	local y = ScrH() / 2 - h / 2
	local hint = 1 - math.Clamp(traitor_panel.smooth_toggle / (w * 0.5), 0, 1)

	if traitor_panel.smooth_toggle > w + ScreenScaleH(15) then
		draw.SimpleText("F4  TRAITOR", "ZB_TPTag", ScrW() - ScreenScaleH(10), ScrH() / 2, Color(255, 255, 255, 120), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		return
	end

	surface.SetDrawColor(10, 10, 10, 205)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(255, 255, 255, 30)
	surface.DrawOutlinedRect(x, y, w, h, 1)
	surface.SetDrawColor(255, 255, 255, 235)
	surface.DrawRect(x, y, ScreenScaleH(2), h)

	draw.SimpleText(is_main and "MAIN TRAITOR" or "ASSISTANT", "ZB_TPTitle", x + pad, y + headH / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	surface.SetFont("ZB_TPTag")
	local kw, kh = surface.GetTextSize("F4")
	local kp = ScreenScaleH(3)
	local kx = x + w - pad - kw - kp * 2
	surface.SetDrawColor(255, 255, 255, 220 * hint)
	surface.DrawRect(kx, y + headH / 2 - (kh + kp) / 2, kw + kp * 2, kh + kp)
	draw.SimpleText("F4", "ZB_TPTag", kx + kp, y + headH / 2, Color(12, 12, 12, 255 * hint), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	surface.SetDrawColor(255, 255, 255, 30)
	surface.DrawRect(x + pad, y + headH, w - pad * 2, 1)

	local cy = y + headH
	draw.SimpleText("SECRET WORDS", "ZB_TPTag", x + pad, cy + tagH / 2, Color(255, 255, 255, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	cy = cy + tagH

	for i, word in ipairs({MODE.TraitorWord or "", MODE.TraitorWordSecond or ""}) do
		draw.SimpleText(string.format("%02d", i), "ZB_TPTag", x + pad, cy + wordH / 2, Color(255, 255, 255, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local text = word ~= "" and word or "—"
		draw.SimpleText(hg.InvUI.FitText(text, "ZB_TPWord", w - pad * 2 - ScreenScaleH(16)), "ZB_TPWord", x + pad + ScreenScaleH(14), cy + wordH / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		cy = cy + wordH
	end

	if not is_main then return end

	cy = cy + pad
	draw.SimpleText("PARTNERS", "ZB_TPTag", x + pad, cy + tagH / 2, Color(255, 255, 255, 140), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	cy = cy + tagH

	if #partners == 0 then
		draw.SimpleText("YOU ARE ALONE", "ZB_TPTag", x + pad, cy + rowH / 2, Color(255, 255, 255, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		return
	end

	for _, partner in ipairs(partners) do
		local alpha = partner.alive and 255 or 110
		local size = rowH - ScreenScaleH(4)
		local ax = x + pad

		local avatar = CreateAvatarPanel(partner.steamID)
		if IsValid(avatar) then
			avatar:SetPos(ax, cy + ScreenScaleH(2))
			avatar:SetSize(size, size)
			avatar:SetAlpha(alpha)
			avatar:PaintManual()
		else
			surface.SetDrawColor(255, 255, 255, 20)
			surface.DrawRect(ax, cy + ScreenScaleH(2), size, size)
		end

		local color = IsColor(partner.color) and partner.color or color_white
		surface.SetDrawColor(color.r, color.g, color.b, alpha)
		surface.DrawRect(ax + size + ScreenScaleH(4), cy + ScreenScaleH(3), ScreenScaleH(1.5), size - ScreenScaleH(2))

		local nameX = ax + size + ScreenScaleH(9)
		local status = partner.alive and "ALIVE" or "DEAD"
		draw.SimpleText(status, "ZB_TPTag", x + w - pad, cy + rowH / 2, Color(255, 255, 255, partner.alive and 150 or 90), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(hg.InvUI.FitText(partner.name, "ZB_TPName", x + w - pad - ScreenScaleH(30) - nameX), "ZB_TPName", nameX, cy + rowH / 2, Color(255, 255, 255, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		cy = cy + rowH
	end
end)


hook.Add("PostPlayerDeath", "ClearTraitorPanel", function(ply)
    if ply == LocalPlayer() then
        traitor_panel.dead_anim = {}
        traitor_panel.smooth_toggle = 0
        traitor_panel.visible = false
        
        for steamid, avatar in pairs(traitor_panel.assistant_avatars) do
            if IsValid(avatar) then
                avatar:SetVisible(false)
            end
        end
    end
end)


hook.Add("Think", "UpdateTraitorAssistants", function()
	if not LocalPlayer().isTraitor or not LocalPlayer().MainTraitor then return end

	if not traitor_panel.next_assistant_check or traitor_panel.next_assistant_check < CurTime() then
		traitor_panel.next_assistant_check = CurTime() + 0.5
		
		for name, alpha in pairs(traitor_panel.dead_anim) do
			local is_alive = false
			for _, v in player.Iterator() do
				if v.isTraitor and v.CurAppearance and v.CurAppearance.AName == name then
					is_alive = v:Alive() and (not v.organism or not v.organism.incapacitated)
					break
				end
			end
			
			if is_alive then
				traitor_panel.dead_anim[name] = nil
			end
		end
	end
end)


hook.Add("Think", "RequestTraitorStatus", function()
	if not LocalPlayer().isTraitor or not LocalPlayer().MainTraitor then return end
	
	if not traitor_panel.next_status_request or traitor_panel.next_status_request < CurTime() then
		traitor_panel.next_status_request = CurTime() + 2
		
		net.Start("HMCD_RequestTraitorStatuses")
		net.SendToServer()
	end
end)
