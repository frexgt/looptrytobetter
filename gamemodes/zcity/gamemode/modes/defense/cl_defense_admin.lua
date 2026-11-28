-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\defense\\cl_defense_admin.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local adminWaveMenu = nil


function CreateAdminWaveMenu(subMode, currentWave, totalWaves, isActive)
    if IsValid(adminWaveMenu) then
        adminWaveMenu:Remove()
        adminWaveMenu = nil
    end

    local UI = hg.InvUI
    local C = UI.Col

    local w, h = ScrW() * 0.3, ScrH() * 0.78
    local pad = ScreenScaleH(10)
    local head = ScreenScaleH(26)
    local footerH = ScreenScaleH(16)
    local gap = ScreenScaleH(5)
    local infoH = ScreenScaleH(24)

    local frame = vgui.Create("ZFrame")
    adminWaveMenu = frame

    frame:SetSize(w, h)
    frame:Center()
    frame:SetTitle("")
    frame:SetDraggable(true)
    frame:ShowCloseButton(false)
    frame:MakePopup()

    frame.Paint = function(self, pw, ph)
        UI.DrawBox(0, 0, pw, ph, self)
        UI.DrawHeader(pad, pad, head, "WAVE CONTROL", "ADMIN PANEL  ·  " .. tostring(subMode or "?"), pw - pad * 2 - ScreenScaleH(24))
    end

    frame.OnRemove = function()
        adminWaveMenu = nil
    end

    UI.CreateCloseButton(frame, w - pad - ScreenScaleH(11), pad + ScreenScaleH(2), ScreenScaleH(11), function()
        frame:Close()
    end)

    local infoPanel = vgui.Create("DPanel", frame)
    infoPanel:SetPos(pad, head + pad)
    infoPanel:SetSize(w - pad * 2, infoH)
    infoPanel.Paint = function(self, pw, ph)
        UI.DrawTile(pw, ph, 0)

        local status = isActive and "ACTIVE" or "PREPARE"
        local statusCol = isActive and Color(140, 220, 140) or C.muted
        local colW = pw / 3
        local p = ScreenScaleH(6)

        draw.SimpleText("WAVE", "HGInv_Tag", p, ScreenScaleH(5), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(currentWave .. " / " .. totalWaves, "HGInv_Item", p, ph - ScreenScaleH(4), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

        draw.SimpleText("STATUS", "HGInv_Tag", colW + p, ScreenScaleH(5), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(status, "HGInv_Item", colW + p, ph - ScreenScaleH(4), statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

        draw.SimpleText("PROGRESS", "HGInv_Tag", colW * 2 + p, ScreenScaleH(5), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(math.floor(math.Clamp(currentWave / math.max(totalWaves, 1), 0, 1) * 100) .. "%", "HGInv_Item", colW * 2 + p, ph - ScreenScaleH(4), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end

    local scrollY = head + pad + infoH + gap

    local waveScroll = vgui.Create("DScrollPanel", frame)
    waveScroll:SetPos(pad, scrollY)
    waveScroll:SetSize(w - pad * 2, h - scrollY - pad - footerH - gap)
    UI.StyleScroll(waveScroll)

    for i = 1, totalWaves do
        local waveIndex = i
        local isCurrent = waveIndex == currentWave

        local row = vgui.Create("DButton", waveScroll)
        row:SetText("")
        row:SetTall(ScreenScaleH(18))
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, ScreenScaleH(3))

        local textCol = Color(0, 0, 0)

        row.Paint = function(self, pw, ph)
            self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
            UI.DrawTile(pw, ph, self.hover)

            if isCurrent then
                surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, 255)
                surface.DrawRect(0, 0, ScreenScaleH(2), ph)
            end

            UI.LerpCol(textCol, self.hover, isCurrent and C.text or C.muted, C.onAccent)

            local p = ScreenScaleH(7)
            draw.SimpleText(string.format("WAVE %02d", waveIndex), "HGInv_Item", p, ph * 0.5, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            if isCurrent then
                draw.SimpleText("CURRENT", "HGInv_Tag", pw - p, ph * 0.5, textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText("JUMP", "HGInv_Tag", pw - p, ph * 0.5, textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end

        row.DoClick = function()
            net.Start("defense_admin_wave_skip")
            net.WriteInt(waveIndex, 8)
            net.SendToServer()

            surface.PlaySound("ui/buttonclick.wav")
            frame:Close()
        end
    end

    local footer = vgui.Create("DPanel", frame)
    footer:SetPos(pad, h - pad - footerH)
    footer:SetSize(w - pad * 2, footerH)
    footer.Paint = function(self, pw, ph)
        UI.DrawTile(pw, ph, 0)
        draw.SimpleText("CLICK A WAVE TO START IT IMMEDIATELY", "HGInv_Tag", pw * 0.5, ph * 0.5, C.muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end


net.Receive("defense_admin_wave_menu", function()
    local subMode = net.ReadString()
    local currentWave = net.ReadInt(8)
    local totalWaves = net.ReadInt(8)
    local isActive = net.ReadBool()

    CreateAdminWaveMenu(subMode, currentWave, totalWaves, isActive)
end)


hook.Add("OnPlayerChat", "DefenseAdminWavesChat", function(ply, text)
    if ply ~= LocalPlayer() then return end

    if text:lower() == "!waves" or text:lower() == "/waves" then
        RunConsoleCommand("defense_waves_admin")
        return true
    end
end)
