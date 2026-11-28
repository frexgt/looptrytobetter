-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\guilt\\cl_guilt.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--[[    TO-DO
    -- Добавить менюшку с прощением! |
    -- Добавить нетворкинг |
    -- Ну и все | 
--]]

hook.Add("OnNetVarSet", "Guilt",function(index, key, var)
    if key == "Karma" then
        Entity(index).Karma = var
    end
end)

hook.Add("Player Spawn", "GuiltKnown",function(ply)
    --if (ply == LocalPlayer()) and ply.Karma then
    --    ply:ChatPrint("Your current karma is "..tostring(math.Round(ply.Karma)).."")
    --end
end)

concommand.Add("hg_getkarma",function(ply)
    if not ply:IsAdmin() then return end

    net.Start("get_karma")
    net.SendToServer()
end)

net.Receive("get_karma",function(len)
    local tbl = net.ReadTable()
    local printTbl = "\nPlayers karma: \n"

    for id,karma in pairs(tbl) do
        printTbl = printTbl.."\t"..(Player(id):Name().."'s karma is "..math.Round(karma,2)).."\n"
    end

    LocalPlayer():PrintMessage(HUD_PRINTCONSOLE,printTbl)
end)

concommand.Add("hg_guilt_menu",function(ply, cmd, args)
    net.Start("open_guilt_menu")
    net.SendToServer()
end)

local OpenMenu

net.Receive("open_guilt_menu", function()
    local tbl = net.ReadTable()
    
    OpenMenu(tbl)
end)

local white = Color(255, 255, 255)
local dim = Color(255, 255, 255, 150)
local faint = Color(255, 255, 255, 70)

local function CreateFonts()
    surface.CreateFont("Guilt_Title", {font = "Manrope", size = ScreenScaleH(14), weight = 800, extended = true, antialias = true})
    surface.CreateFont("Guilt_Name", {font = "Manrope", size = ScreenScaleH(8.5), weight = 800, extended = true, antialias = true})
    surface.CreateFont("Guilt_Text", {font = "Manrope", size = ScreenScaleH(6.5), weight = 700, extended = true, antialias = true})
    surface.CreateFont("Guilt_Small", {font = "Manrope", size = ScreenScaleH(5.5), weight = 700, extended = true, antialias = true})
    surface.CreateFont("Guilt_Karma", {font = "Manrope", size = ScreenScaleH(11), weight = 800, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GuiltFonts", CreateFonts)

local function HarmText(harm)
    if harm >= 9 then
        return "KILLED YOU"
    elseif harm >= 5 then
        return "NEARLY KILLED YOU"
    elseif harm >= 2 then
        return "SERIOUSLY INJURED YOU"
    elseif harm >= 1 then
        return "INJURED YOU"
    end
    return "HURT YOU A BIT"
end

local function Button(parent, text, onClick)
    local btn = vgui.Create("DButton", parent)
    btn:SetText("")
    btn.hover = 0
    surface.SetFont("Guilt_Text")
    btn:SetSize(surface.GetTextSize(text) + ScreenScaleH(16), ScreenScaleH(15))
    function btn:Paint(w, h)
        local disabled = self.disabled
        self.hover = Lerp(FrameTime() * 14, self.hover, (self:IsHovered() and not disabled) and 1 or 0)
        surface.SetDrawColor(255, 255, 255, disabled and 6 or (14 + 210 * self.hover))
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(255, 255, 255, disabled and 25 or 90)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        local c = 255 - 240 * self.hover
        draw.SimpleText(self.label or text, "Guilt_Text", w / 2, h / 2, disabled and faint or Color(c, c, c), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    function btn:DoClick()
        if self.disabled then return end
        onClick(self)
    end
    return btn
end

local showstuff = CurTime() + 5
hook.Add("Player_Death","karmacheck",function(ply)
    if ply != LocalPlayer() then return end

    showstuff = CurTime() + 8
end)

local pressed
hook.Add("HUDPaint","shownotification",function()
    if LocalPlayer():Alive() then return end

    local left = showstuff - CurTime()
    if left > 0 and not IsValid(guiltMenu) then
        local a = math.Clamp(left / 0.6, 0, 1)
        local w, h = ScrW(), ScrH()
        surface.SetFont("Guilt_Text")
        local text = "FORGIVENESS MENU"
        local tw = surface.GetTextSize(text)
        local keyW = ScreenScaleH(12)
        local pw = tw + keyW + ScreenScaleH(18)
        local ph = ScreenScaleH(16)
        local x, y = w / 2 - pw / 2, h - ScreenScaleH(40)

        surface.SetDrawColor(10, 10, 10, 200 * a)
        surface.DrawRect(x, y, pw, ph)
        surface.SetDrawColor(255, 255, 255, 50 * a)
        surface.DrawOutlinedRect(x, y, pw, ph, 1)
        surface.SetDrawColor(255, 255, 255, 235 * a)
        surface.DrawRect(x + ScreenScaleH(3), y + ScreenScaleH(3), keyW, ph - ScreenScaleH(6))
        draw.SimpleText("F", "Guilt_Text", x + ScreenScaleH(3) + keyW / 2, y + ph / 2, Color(12, 12, 12, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(text, "Guilt_Text", x + keyW + ScreenScaleH(10), y + ph / 2, Color(255, 255, 255, 220 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    if input.IsKeyDown(KEY_F) and not gui.IsGameUIVisible() and not IsValid(vgui.GetKeyboardFocus()) then
        if not pressed then
            showstuff = 0
            if IsValid(guiltMenu) then
                guiltMenu:Remove()
            else
                RunConsoleCommand("hg_guilt_menu")
            end
            pressed = true
        end
    else
        pressed = nil
    end
end)

local function Forgive(ply)
    net.Start("forgive_player")
        net.WriteEntity(ply)
    net.SendToServer()
end

OpenMenu = function(tbl)
    if IsValid(guiltMenu) then
        guiltMenu:Remove()
        guiltMenu = nil
    end

    local entries = {}
    for ply, harm in pairs(tbl) do
        if IsValid(ply) and harm > 0.01 then
            entries[#entries + 1] = {ply = ply, harm = harm}
        end
    end
    table.sort(entries, function(a, b) return a.harm > b.harm end)

    local W, H = ScrW(), ScrH()
    local pad = ScreenScaleH(10)
    local rowH = ScreenScaleH(30)
    local headH = ScreenScaleH(46)
    local footH = ScreenScaleH(24)
    local w = math.min(W * 0.42, ScreenScaleH(330))
    local listH = math.Clamp(#entries, 1, 6) * (rowH + ScreenScaleH(3))
    local h = headH + listH + footH + pad * 2

    local frame = vgui.Create("EditablePanel")
    guiltMenu = frame
    frame:SetSize(w, h)
    frame:Center()
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(false)
    frame.open = 0

    function frame:Paint(pw, ph)
        self.open = Lerp(FrameTime() * 10, self.open, 1)
        if hg.DrawBlur then hg.DrawBlur(self, 3) end
        surface.SetDrawColor(10, 10, 12, 225)
        surface.DrawRect(0, 0, pw, ph)
        surface.SetDrawColor(255, 255, 255, 35)
        surface.DrawOutlinedRect(0, 0, pw, ph, 1)
        surface.SetDrawColor(255, 255, 255, 230)
        surface.DrawRect(0, 0, ScreenScaleH(18), 2)

        draw.SimpleText("FORGIVENESS", "Guilt_Title", pad, pad, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("Forgiving gives back the karma they lost for hurting you", "Guilt_Small", pad, pad + ScreenScaleH(17), dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local karma = LocalPlayer().Karma
        if karma then
            draw.SimpleText(tostring(math.Round(karma)), "Guilt_Karma", pw - pad - ScreenScaleH(24), pad, white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            draw.SimpleText("YOUR KARMA", "Guilt_Small", pw - pad - ScreenScaleH(24), pad + ScreenScaleH(14), faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        end

        surface.SetDrawColor(255, 255, 255, 25)
        surface.DrawRect(pad, headH, pw - pad * 2, 1)

        if #entries == 0 then
            draw.SimpleText("Nobody hurt you this round", "Guilt_Text", pw / 2, headH + pad + listH / 2, faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local close = vgui.Create("DButton", frame)
    close:SetText("")
    close:SetSize(ScreenScaleH(14), ScreenScaleH(14))
    close:SetPos(w - pad - ScreenScaleH(14), pad)
    close.hover = 0
    function close:Paint(cw, ch)
        self.hover = Lerp(FrameTime() * 14, self.hover, self:IsHovered() and 1 or 0)
        surface.SetDrawColor(255, 255, 255, 14 + 210 * self.hover)
        surface.DrawRect(0, 0, cw, ch)
        local c = 255 - 240 * self.hover
        surface.SetDrawColor(c, c, c, 255)
        local m = cw * 0.3
        surface.DrawLine(m, m, cw - m, ch - m)
        surface.DrawLine(cw - m, m, m, ch - m)
    end
    function close:DoClick()
        frame:Remove()
    end

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:SetPos(pad, headH + pad)
    scroll:SetSize(w - pad * 2, listH)
    if hg.InvUI and hg.InvUI.StyleScroll then hg.InvUI.StyleScroll(scroll) end

    local buttons = {}

    for _, entry in ipairs(entries) do
        local ply = entry.ply
        local row = scroll:Add("DPanel")
        row:Dock(TOP)
        row:SetTall(rowH)
        row:DockMargin(0, 0, 0, ScreenScaleH(3))
        row.forgiven = false

        local av = vgui.Create("AvatarImage", row)
        av:SetSize(rowH - ScreenScaleH(8), rowH - ScreenScaleH(8))
        av:SetPos(ScreenScaleH(4), ScreenScaleH(4))
        av:SetPlayer(ply, 64)
        av:SetMouseInputEnabled(false)

        local severity = math.Clamp(entry.harm / 9, 0, 1)
        local name = ply:Nick()
        local charName = ply.GetPlayerName and ply:GetPlayerName() or ""

        function row:Paint(rw, rh)
            local a = self.forgiven and 0.45 or 1
            surface.SetDrawColor(255, 255, 255, 10)
            surface.DrawRect(0, 0, rw, rh)

            local tx = rh + ScreenScaleH(2)
            local label = charName ~= "" and charName ~= name and (charName .. "  ·  " .. name) or name
            draw.SimpleText(label, "Guilt_Name", tx, ScreenScaleH(5), Color(255, 255, 255, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(self.forgiven and "FORGIVEN" or HarmText(entry.harm), "Guilt_Small", tx, rh - ScreenScaleH(11), Color(255, 255, 255, 150 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

            local barW = rw * 0.22
            local barY = rh - ScreenScaleH(6)
            surface.SetDrawColor(255, 255, 255, 30 * a)
            surface.DrawRect(tx, barY, barW, ScreenScaleH(1.5))
            surface.SetDrawColor(255, 255, 255, 210 * a)
            surface.DrawRect(tx, barY, barW * severity, ScreenScaleH(1.5))

            draw.SimpleText("+" .. math.Round(entry.harm, 1), "Guilt_Name", rw - ScreenScaleH(80), rh / 2 - ScreenScaleH(3), Color(255, 255, 255, 230 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText("KARMA", "Guilt_Small", rw - ScreenScaleH(80), rh / 2 + ScreenScaleH(6), Color(255, 255, 255, 110 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local btn = Button(row, "FORGIVE", function(self)
            if not IsValid(ply) then return end
            Forgive(ply)
            tbl[ply] = nil
            row.forgiven = true
            self.disabled = true
            self.label = "DONE"
            surface.PlaySound("buttons/lightswitch2.wav")
        end)
        buttons[#buttons + 1] = btn
        function row:PerformLayout(rw, rh)
            btn:SetPos(rw - btn:GetWide() - ScreenScaleH(6), (rh - btn:GetTall()) / 2)
        end
    end

    local all = Button(frame, "FORGIVE EVERYONE", function(self)
        for _, btn in ipairs(buttons) do
            if IsValid(btn) and not btn.disabled then btn:DoClick() end
        end
        self.disabled = true
    end)
    all:SetPos(w - pad - all:GetWide(), h - pad - all:GetTall())
    all.disabled = #entries == 0

    local hint = vgui.Create("DPanel", frame)
    hint:SetPos(pad, h - pad - all:GetTall())
    hint:SetSize(w - pad * 3 - all:GetWide(), all:GetTall())
    hint:SetMouseInputEnabled(false)
    function hint:Paint(hw, hh)
        draw.SimpleText("F  ·  CLOSE", "Guilt_Small", 0, hh / 2, faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end