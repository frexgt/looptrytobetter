-- "addons\\loop\\lua\\initpost\\menu-n-derma\\derma\\cl_menu_panel.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local PANEL = {}
local logoLock = false
local menuLogo = Material("vgui/logo1.png", "smooth")
local vignetteLeft = Material("vgui/gradient-l")
local vignetteRight = Material("vgui/gradient-r")
local vignetteTop = Material("vgui/gradient-u")
local vignetteBottom = Material("vgui/gradient-d")
local clickSound = "other/itbegins.mp3"

DISCORD_URL = "https://discord.gg/475EmEdTgH"

hg.MenuJoinTime = hg.MenuJoinTime or RealTime()

local Selects = {
    {Title = "Appearance", Overlay = function(menu) hg.CreateApperanceMenu(menu) end},
    {Title = "Settings", Panel = function(menu, pp) hg.DrawSettings(pp) end},
    {Title = "Keybinds", Panel = function(menu, pp) hg.DrawBinds(pp) end},
    {Title = "Achievements", Panel = function(menu, pp) hg.DrawAchievmentsMenu(pp) end},
    {Title = "Leaderboard", Panel = function(menu, pp) hg.DrawLeaderboard(pp) end},
    {Title = "Loadouts", GamemodeOnly = true, Panel = function(menu, pp) hg.DrawLoadouts(pp) end},
    {Title = "Credits", Panel = function(menu, pp) hg.DrawCredits(pp) end},
    {Title = "Discord", Group = "system", Func = function(menu) menu:Close() gui.OpenURL(DISCORD_URL) end},
    {Title = "Main Menu", Group = "system", Func = function(menu) gui.ActivateGameUI() menu:Close() end},
    {Title = "Disconnect", Group = "system", Func = function() RunConsoleCommand("disconnect") end}
}

function PANEL:Init()
    local S = hg.MenuStyle
    local T = hg.MenuTheme
    local menu = self

    logoLock = false
    self.Current = nil
    self.SheetA = 0
    self.Buttons = {}
    self.Layer = {}

    self:SetAlpha(0)
    self:SetSize(ScrW(), ScrH())
    self:SetPos(0, 0)
    self:SetTitle("")
    self:SetDraggable(false)
    self:SetBorder(false)
    self:SetColorBG(S.col.veil)
    self:ShowCloseButton(false)

    if hg.PluvTown and hg.PluvTown.Active then
        self.SelectedPluv = table.Random(hg.PluvTown.PluvMats)
    end

    timer.Simple(0, function()
        if IsValid(self) and self.First then self:First() end
    end)

    local mx = ScreenScale(12)
    local top = ScreenScale(12)
    local lw = ScreenScale(T and T.logoWidth or 60)
    local lh = lw * (T and T.logoAspect or 0.5)
    if menuLogo and not menuLogo:IsError() then
        local mw, mh = menuLogo:Width(), menuLogo:Height()
        if mw > 0 and mh > 0 then lh = lw * mh / mw end
    end
    self.LogoRect = {mx, top, lw, lh}

    local logo = vgui.Create("DButton", self)
    logo:SetText("")
    logo:SetPos(mx, top)
    logo:SetSize(lw, lh)
    logo.Press = 0

    function logo:Paint(w, h)
        if not menuLogo or menuLogo:IsError() then return end
        self.Press = S.Ease(self.Press, logoLock and 1 or 0, 14)
        local k = 1 - self.Press * 0.08
        surface.SetDrawColor(S.col.ink)
        surface.SetMaterial(menuLogo)
        surface.DrawTexturedRect(w * (1 - k) / 2, h * (1 - k) / 2, w * k, h * k)
    end

    function logo:DoClick()
        if logoLock then return end
        logoLock = true
        surface.PlaySound(clickSound)
        if T and T.logoSound then surface.PlaySound(T.logoSound) end
        timer.Simple(0.15, function()
            if IsValid(menu) then menu:Close(0.3) end
            logoLock = false
        end)
    end

    self.Layer[#self.Layer + 1] = logo

    local bh = ScreenScale(15)
    local y = top + lh + ScreenScale(16)
    local index = 0
    local lastGroup
    for _, data in ipairs(Selects) do
        if data.GamemodeOnly and engine.ActiveGamemode() != "zcity" then continue end
        if index > 0 and data.Group != lastGroup then y = y + ScreenScale(8) end
        lastGroup = data.Group
        index = index + 1
        local w = math.floor(S.EdgeX(y + bh) - mx - S.gap)
        local btn = self:AddSelect(data, mx, y, w, bh)
        btn.Index = string.format("%02d", index)
        btn.Muted = data.Group == "system"
        self.Buttons[#self.Buttons + 1] = btn
        self.Layer[#self.Layer + 1] = btn
        y = y + bh + ScreenScale(2)
    end

    surface.SetFont("ZME_Tiny")
    local _, lineH = surface.GetTextSize("A")
    lineH = lineH + ScreenScale(1)
    self.LineH = lineH
    self.Margin = mx
    self.Footer = {"Authors: uzelezz, Sadsalat, Mr.Point, Zac90, Deka, Mannytko", tostring(hg.Version or "")}

    local repo = "github.com/" .. tostring(hg.GitHub_ReposOwner) .. "/" .. tostring(hg.GitHub_ReposName)
    local ghText = "GitHub: " .. repo
    local gh = vgui.Create("DButton", self)
    gh:SetText("")
    gh:SetSize(surface.GetTextSize(ghText), lineH)
    gh:SetPos(mx, ScrH() - mx - lineH)

    function gh:Paint(w, h)
        draw.SimpleText(ghText, "ZME_Tiny", 0, h / 2, self:IsHovered() and S.col.accent or S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    function gh:DoClick()
        gui.OpenURL("https://" .. repo)
    end

    self.Layer[#self.Layer + 1] = gh

    local infoY = y + ScreenScale(8)
    local infoH = ScreenScale(78)
    local infoBottom = ScrH() - mx - lineH * (#self.Footer + 1) - ScreenScale(8)
    if infoY + infoH <= infoBottom then
        local infoW = math.floor(S.EdgeX(infoY + infoH) - mx - S.gap)
        self.Layer[#self.Layer + 1] = self:CreateServerInfo(mx, infoY, infoW, infoH)
    end

    local ap = hg.Appearance
    if ap and ap.CreateViewer and ap.SelectedAppearance then
        local tbl = ap.LoadAppearanceFile(ap.SelectedAppearance:GetString()) or ap.GetRandomAppearance()
        local vx = math.floor(ScrW() * S.slantBottom)
        local viewer = ap.CreateViewer(self, function() return tbl end, function() return "Torso" end)
        viewer:SetPos(vx, 0)
        viewer:SetSize(ScrW() - vx, ScrH())

        function viewer:PaintOver(w, h)
            local name = tostring(tbl.AName or "")
            if name == "" then return end
            surface.SetFont("ZME_Name")
            local tw, th = surface.GetTextSize(name)
            local padx, pady = ScreenScale(8), ScreenScale(3)
            local pw, ph = tw + padx * 2, th + pady * 2
            local px, py = (w - pw) / 2, ScrH() * 0.025
            S.Plate(px, py, pw, ph, S.col.plate)
            surface.SetDrawColor(S.col.accent)
            surface.DrawRect(px, py, ScreenScale(2), ph)
            draw.SimpleText(name, "ZME_Name", px + padx, py + ph / 2, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local lp = LocalPlayer()
            if not lp.HG_GetLevelProgress then return end
            local level, cur, need = lp:HG_GetLevelProgress()
            local bw = math.max(pw, ScreenScale(110))
            local bx, by = (w - bw) / 2, py + ph + ScreenScale(4)
            local barH = ScreenScale(1.5)

            draw.SimpleText("LEVEL " .. level, "ZME_Small", bx, by, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(cur .. " / " .. need .. " XP", "ZME_Small", bx + bw, by, S.col.mute, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

            local barY = by + ScreenScale(10)
            surface.SetDrawColor(S.col.off)
            surface.DrawRect(bx, barY, bw, barH)
            surface.SetDrawColor(S.col.accent)
            surface.DrawRect(bx, barY, bw * math.Clamp(cur / math.max(need, 1), 0, 1), barH)
        end

        self.viewer = viewer
    end

end

function PANEL:CreateServerInfo(x, y, w, h)
    local S = hg.MenuStyle
    local pad = ScreenScale(6)
    local slant = S.Slope() * h
    local topW = w - slant

    local info = vgui.Create("DPanel", self)
    info:SetPos(x, y)
    info:SetSize(w, h)


    local function Stat(label, value, sx, sy, sw)
        draw.SimpleText(label, "ZME_Small", sx, sy, S.col.label, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(S.Fit(value, "ZME_Button", sw), "ZME_Button", sx, sy + ScreenScale(8), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    function info:Paint(pw, ph)
        S.Plate(0, 0, pw, ph, S.col.plate)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(0, 0, ScreenScale(2), ph)

        local inner = topW - pad * 2
        local elapsed = math.floor(RealTime() - (hg.MenuJoinTime or RealTime()))
        local time = string.format("%02i:%02i:%02i", math.floor(elapsed / 3600), math.floor(elapsed / 60) % 60, elapsed % 60)
        draw.SimpleText("SERVER", "ZME_Small", pad, pad, S.col.label, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("IN GAME " .. time, "ZME_Small", topW - pad, pad, S.col.label, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        draw.SimpleText(S.Fit(GetHostName(), "ZME_Name", inner), "ZME_Name", pad, pad + ScreenScale(9), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local mode = (zb and isstring(zb.CROUND) and zb.CROUND) or (GAMEMODE and GAMEMODE.Name) or engine.ActiveGamemode()
        local colW = inner / 2
        local row1 = pad + ScreenScale(26)
        local row2 = row1 + ScreenScale(21)
        Stat("MAP", game.GetMap(), pad, row1, colW - pad)
        Stat("MODE", string.upper(mode), pad + colW, row1, colW - pad)
        Stat("PLAYERS", player.GetCount() .. " / " .. game.MaxPlayers(), pad, row2, colW - pad)
        Stat("PING", LocalPlayer():Ping() .. " MS", pad + colW, row2, colW - pad)
    end

    return info
end

function PANEL:AddSelect(data, x, y, w, h)
    local S = hg.MenuStyle
    local menu = self
    local btn = S.Button(self, data.Title)
    btn.ThemeHover = true
    btn:SetPos(x, y)
    btn:SetSize(w, h)

    function btn:Check()
        return menu.Current == data.Title
    end

    function btn:OnCursorEntered()
        if not self:IsChildHovered() then surface.PlaySound("shitty/tap-resonant.wav") end
    end

    function btn:DoClick()
        if data.Sub then return end
        S.Tap("shitty/tap_depress.wav")
        if data.Panel then
            if menu.Current == data.Title then
                S.Tap("shitty/tap_release.wav")
                menu:CloseSection()
                return
            end
            menu:OpenSection(data.Title, data.Panel)
        elseif data.Overlay then
            data.Overlay(menu)
        elseif data.Func then
            data.Func(menu)
        end
    end

    if data.Sub then
        local sw = ScreenScale(26)
        for i, sub in ipairs(data.Sub) do
            local s = vgui.Create("DButton", btn)
            s:SetText("")
            s:SetSize(sw, h)
            s:SetPos(w - ScreenScale(12) - (#data.Sub - i + 1) * sw, 0)
            s.Hv = 0

            function s:Paint(pw, ph)
                self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 16)
                local c = ColorAlpha(S.Mix(S.col.hoverMuted, S.col.hoverText, self.Hv), 255 * btn.Hv)
                draw.SimpleText(sub.Title, "ZME_Small", pw / 2, ph / 2, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            function s:DoClick()
                S.Tap("shitty/tap_depress.wav")
                sub.Func(menu)
            end
        end
    end

    return btn
end

function PANEL:OpenSection(id, fn)
    local S = hg.MenuStyle
    if IsValid(self.panelparrent) then self.panelparrent:Remove() end
    self.Current = id
    if IsValid(self.viewer) then self.viewer:SetVisible(false) end

    local x = math.floor(ScrW() * S.slantBottom + S.gap)
    local pp = vgui.Create("DPanel", self)
    pp:SetPos(x, 0)
    pp:SetSize(ScrW() - x, ScrH())
    pp:SetAlpha(0)
    pp:AlphaTo(255, 0.15, 0)
    function pp:Paint() end

    self.panelparrent = pp
    fn(self, pp)
end

function PANEL:CloseSection()
    self.Current = nil
    if IsValid(self.panelparrent) then self.panelparrent:Remove() end
    self.panelparrent = nil
    if IsValid(self.viewer) then self.viewer:SetVisible(not self.Covered) end
end

function PANEL:SetCovered(state)
    self.Covered = state
    for _, p in ipairs(self.Layer) do
        if IsValid(p) then p:SetVisible(not state) end
    end
    if IsValid(self.panelparrent) then self.panelparrent:SetVisible(not state) end
    if IsValid(self.viewer) then self.viewer:SetVisible(not state and not self.Current) end
end

function PANEL:First()
    self:AlphaTo(255, 0.1, 0, nil)
end

function PANEL:Paint(w, h)
    local S = hg.MenuStyle
    surface.SetDrawColor(S.col.veil)
    surface.DrawRect(0, 0, w, h)
    hg.DrawBlur(self, 5)

    local edgeW, edgeH = w * 0.46, h * 0.48
    surface.SetDrawColor(0, 0, 0, 235)
    surface.SetMaterial(vignetteLeft)
    surface.DrawTexturedRect(0, 0, edgeW, h)
    surface.SetMaterial(vignetteRight)
    surface.DrawTexturedRect(w - edgeW, 0, edgeW, h)
    surface.SetMaterial(vignetteTop)
    surface.DrawTexturedRect(0, 0, w, edgeH)
    surface.SetMaterial(vignetteBottom)
    surface.DrawTexturedRect(0, h - edgeH, w, edgeH)

    if self.Covered then return end

    self.SheetA = S.Ease(self.SheetA, self.Current and 1 or 0, 12)
    local t, b = w * S.slantTop, w * S.slantBottom

    if self.SheetA > 0.01 then
        S.Quad(t + S.gap, 0, w, 0, w, h, b + S.gap, h, ColorAlpha(S.col.sheet, 244 * self.SheetA))
    end

    S.Quad(0, 0, t + S.shadow, 0, b + S.shadow, h, 0, h, S.col.shade)
    S.Quad(0, 0, t, 0, b, h, 0, h, S.col.panel)

    if self.SelectedPluv then
        local r = self.LogoRect
        surface.SetDrawColor(255, 255, 255)
        surface.SetMaterial(self.SelectedPluv)
        surface.DrawTexturedRect(r[1] + r[3] + ScreenScale(6), r[2], ScreenScale(35), ScreenScale(27))
    end

    local base = h - self.Margin - self.LineH
    for i, line in ipairs(self.Footer) do
        draw.SimpleText(line, "ZME_Tiny", self.Margin, base - (#self.Footer - i) * self.LineH, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end
end

function PANEL:Close(t)
    self:AlphaTo(0, t or 0.1, 0, function() if IsValid(self) then self:Remove() end end)
    self:SetKeyboardInputEnabled(false)
    self:SetMouseInputEnabled(false)
end

vgui.Register("ZMainMenu", PANEL, "ZFrame")

hook.Add("OnPauseMenuShow", "OpenMainMenu", function()
    local run = hook.Run("OnShowZCityPause")
    if run != nil then
        return run
    end

    if MainMenu and IsValid(MainMenu) then
        MainMenu:Close()
        MainMenu = nil
        return false
    end

    MainMenu = vgui.Create("ZMainMenu")
    MainMenu:MakePopup()
    return false
end)
