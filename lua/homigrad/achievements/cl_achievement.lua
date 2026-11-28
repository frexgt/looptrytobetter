-- "addons\\loop\\lua\\homigrad\\achievements\\cl_achievement.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.achievements = hg.achievements or {}
hg.achievements.achievements_data = hg.achievements.achievements_data or {}
hg.achievements.achievements_data.player_achievements = hg.achievements.achievements_data.player_achievements or {}
hg.achievements.achievements_data.created_achevements = {}
hg.achievements.completion_counts = hg.achievements.completion_counts or {}

hg.achievements.MenuPanel = hg.achievements.MenuPanel or nil

local curent_panel_ach

concommand.Add("hg_achievements", function()
    print("use esc menu")
end)

BlurBackground = BlurBackground or hg.DrawBlur
gradient_r = Material("vgui/gradient-r")

local function Progress(ach)
    local own = hg.achievements.GetLocalAchievements() or {}
    local val = own[ach.key] and own[ach.key].value or ach.start_value or 0
    local need = ach.needed_value or 0
    local pct = need > 0 and math.Clamp(val / need, 0, 1) or 0
    return val, need, pct
end

local function Wrap(text, font, maxw)
    surface.SetFont(font)
    local lines = {}
    for _, para in ipairs(string.Explode("\n", (tostring(text or ""):gsub("\\n", "\n")))) do
        local line = ""
        for word in para:gmatch("%S+") do
            local try = line == "" and word or line .. " " .. word
            if surface.GetTextSize(try) > maxw and line != "" then
                lines[#lines + 1] = line
                line = word
            else
                line = try
            end
        end
        lines[#lines + 1] = line
    end
    return lines
end

local function IsDone(ach)
    local _, need, pct = Progress(ach)
    return need > 0 and pct >= 1
end

local function DrawIcon(ach, x, y, size, faded)
    local S = hg.MenuStyle
    surface.SetDrawColor(S.col.icon)
    surface.DrawRect(x, y, size, size)
    if ach.img and not ach.img:IsError() then
        surface.SetDrawColor(S.col.ink.r, S.col.ink.g, S.col.ink.b, faded and 90 or 255)
        surface.SetMaterial(ach.img)
        surface.DrawTexturedRect(x, y, size, size)
    else
        draw.SimpleText("?", "ZME_Button", x + size / 2, y + size / 2, S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function DrawBar(x, y, w, h, pct, back, fill)
    surface.SetDrawColor(back)
    surface.DrawRect(x, y, w, h)
    surface.SetDrawColor(fill)
    surface.DrawRect(x, y, w * pct, h)
end

function hg.DrawAchievmentsMenu(ParentPanel)
    local S = hg.MenuStyle
    hg.achievements.LoadAchievements()

    if IsValid(hg.achievements.MenuPanel) then
        hg.achievements.MenuPanel:Remove()
        hg.achievements.MenuPanel = nil
    end

    local pad = ScreenScale(10)

    ParentPanel:SetAlpha(0)
    ParentPanel:AlphaTo(255, 0.15, 0)

    local head = vgui.Create("DPanel", ParentPanel)
    head:Dock(TOP)
    head:SetTall(ScreenScale(26))
    head:DockMargin(pad, ScreenScale(10), pad, 0)

    function head:Paint(w, h)
        draw.SimpleText("ACHIEVEMENTS", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))

        local total, done = 0, 0
        for _, ach in pairs(hg.achievements.achievements_data.created_achevements) do
            total = total + 1
            if IsDone(ach) then done = done + 1 end
        end
        draw.SimpleText(done .. " / " .. total .. " COMPLETED", "ZME_Small", w, h - ScreenScale(6), S.col.mute, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
    end

    local frame = vgui.Create("DPanel", ParentPanel)
    frame:Dock(FILL)
    frame:DockMargin(pad, pad, pad, pad)
    function frame:Paint() end
    hg.achievements.MenuPanel = frame

    local scroll = S.Scroll(frame)
    scroll:Dock(LEFT)
    scroll:SetWide(ParentPanel:GetWide() * 0.42)
    scroll:DockMargin(0, 0, pad, 0)
    frame.scroll = scroll

    local detail = vgui.Create("DPanel", frame)
    detail:Dock(FILL)

    function detail:Paint(w, h)
        local ach = curent_panel_ach
        if not ach then return end

        surface.SetDrawColor(S.col.plate)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(0, 0, ScreenScale(2), h)

        local m = ScreenScale(10)
        local isz = ScreenScale(40)
        local done = IsDone(ach)
        DrawIcon(ach, m, m, isz, not done)

        local tx = m + isz + m
        local y = m
        local titleH = ScreenScale(13)
        local lines = Wrap(string.upper(ach.name or ""), "ZME_Name", w - tx - m)
        for i = 1, math.min(#lines, 2) do
            draw.SimpleText(lines[i], "ZME_Name", tx, y, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            y = y + titleH
        end

        local tag = done and "COMPLETED" or "IN PROGRESS"
        surface.SetFont("ZME_Tiny")
        local tw, th = surface.GetTextSize(tag)
        local tagPad = ScreenScale(3)
        y = y + ScreenScale(3)
        surface.SetDrawColor(done and S.col.ink or S.col.off)
        surface.DrawRect(tx, y, tw + tagPad * 2, th + tagPad)
        draw.SimpleText(tag, "ZME_Tiny", tx + tagPad, y + (th + tagPad) / 2, done and S.col.plate or S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        y = math.max(y + th + tagPad, m + isz) + m
        surface.SetDrawColor(S.col.hair)
        surface.DrawRect(m, y, w - m * 2, 1)
        y = y + m

        local lh = ScreenScale(10)
        for _, line in ipairs(Wrap(ach.description, "ZME_Text", w - m * 2)) do
            draw.SimpleText(line, "ZME_Text", m, y, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            y = y + lh
        end

        local counts = hg.achievements.completion_counts or {}
        local count = counts[ach.key]
        local completedBy = tonumber(istable(count) and count.owners or count) or 0
        y = y + ScreenScale(4)
        draw.SimpleText(completedBy .. (completedBy == 1 and " PLAYER COMPLETED" or " PLAYERS COMPLETED"), "ZME_Small", m, y, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local val, need, pct = Progress(ach)
        if need > 1 or ach.showpercent then
            local bh = ScreenScale(3)
            local by = h - m - bh
            draw.SimpleText("PROGRESS", "ZME_Tiny", m, by - ScreenScale(12), S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(val .. " / " .. need, "ZME_Small", m, by - ScreenScale(3), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(math.floor(pct * 100) .. "%", "ZME_Button", w - m, by - ScreenScale(3), S.col.ink, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
            DrawBar(m, by, w - m * 2, bh, pct, S.col.off, S.col.accent)
        end
    end

    function frame:UpdateValues()
        local list = hg.achievements.achievements_data.created_achevements
        local keep
        self.scroll:Clear()

        local sorted = {}
        for _, ach in pairs(list) do
            ach.img = isstring(ach.img) and Material(ach.img) or ach.img
            if curent_panel_ach and curent_panel_ach.key == ach.key then keep = ach end
            sorted[#sorted + 1] = ach
        end
        curent_panel_ach = keep

        table.sort(sorted, function(a, b)
            local da, db = IsDone(a), IsDone(b)
            if da ~= db then return da end
            return tostring(a.name) < tostring(b.name)
        end)


        for _, ach in ipairs(sorted) do
            curent_panel_ach = curent_panel_ach or ach
            local name = string.upper(ach.name or "")

            local row = self.scroll:Add("DButton")
            row:SetText("")
            row:Dock(TOP)
            row:SetTall(ScreenScale(20))
            row:DockMargin(0, 0, ScreenScale(4), ScreenScale(1.5))
            row.Hv = 0

            function row:Paint(w, h)
                self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 14)
                local sel = curent_panel_ach and curent_panel_ach.key == ach.key
                local done = IsDone(ach)
                local fg = sel and S.col.plate or S.col.ink
                local sub = sel and S.col.off or S.col.mute
                local _, _, pct = Progress(ach)

                surface.SetDrawColor(sel and S.col.ink or S.Mix(S.col.plate, S.col.sheet, self.Hv))
                surface.DrawRect(0, 0, w, h)
                if not sel and self.Hv > 0.01 then
                    surface.SetDrawColor(S.col.accent.r, S.col.accent.g, S.col.accent.b, 255 * self.Hv)
                    surface.DrawRect(0, 0, ScreenScale(2), h)
                end

                local inset = ScreenScale(3)
                local isz = h - inset * 2
                DrawIcon(ach, inset + ScreenScale(2), inset, isz, not done)

                local tx = inset * 2 + ScreenScale(2) + isz
                local right = w - ScreenScale(6)
                local status = done and "DONE" or (ach.showpercent and (math.floor(pct * 100) .. "%") or "")
                surface.SetFont("ZME_Tiny")
                local sw = surface.GetTextSize(status)

                if self.FitW ~= w then
                    self.FitW = w
                    self.Shown = S.Fit(name, "ZME_Small", right - tx - sw - ScreenScale(6))
                end
                draw.SimpleText(self.Shown, "ZME_Small", tx, h * 0.4, fg, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(status, "ZME_Tiny", right, h * 0.4, done and fg or sub, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

                DrawBar(tx, h * 0.72, right - tx, ScreenScale(1), pct, sel and S.col.mute or S.col.off, fg)
            end

            function row:DoClick()
                curent_panel_ach = ach
                S.Tap("shitty/tap_depress.wav")
            end
        end
    end

    frame:UpdateValues()
end

local time_wait = 0
function hg.achievements.LoadAchievements()
    if time_wait > CurTime() then return end
    time_wait = CurTime() + 2

    net.Start("req_ach")
    net.SendToServer()
end

function hg.achievements.GetLocalAchievements()
    return hg.achievements.achievements_data.player_achievements[tostring(LocalPlayer():SteamID())]
end

net.Receive("req_ach", function()
    hg.achievements.achievements_data.created_achevements = net.ReadTable()
    hg.achievements.achievements_data.player_achievements[tostring(LocalPlayer():SteamID())] = net.ReadTable()
    hg.achievements.completion_counts = net.ReadTable() or {}

    if IsValid(hg.achievements.MenuPanel) then
        hg.achievements.MenuPanel:UpdateValues()
    end
end)


hg.achievements.NewAchievements = hg.achievements.NewAchievements or {}
local AchTable = hg.achievements.NewAchievements

local ACH_LIFE = 6.5
local ACH_TAG = "ACHIEVEMENT UNLOCKED"

surface.CreateFont("HGAch_Tag", {font = "Manrope", size = ScreenScale(5), weight = 800, extended = true, antialias = true})
surface.CreateFont("HGAch_Name", {font = "Manrope", size = ScreenScale(9.5), weight = 700, extended = true, antialias = true})
surface.CreateFont("HGAch_Desc", {font = "Manrope", size = ScreenScale(5.5), weight = 500, extended = true, antialias = true})

local gradL = Material("vgui/gradient-l")
local gradR = Material("vgui/gradient-r")

local function Seg(t, a, b)
    return math.Clamp((t - a) / (b - a), 0, 1)
end

local function Ease(x)
    return math.ease.OutCubic(x)
end

local function Cut(text, p)
    local n = utf8.len(text) or #text
    local k = math.floor(n * p)
    if k >= n then return text end
    local pos = utf8.offset(text, k + 1)
    return pos and text:sub(1, pos - 1) or text
end

local function Fit(text, font, maxw)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxw then return text end
    local n = utf8.len(text) or #text
    for k = n - 1, 1, -1 do
        local s = Cut(text, k / n) .. "…"
        if surface.GetTextSize(s) <= maxw then return s end
    end
    return ""
end

local function FindDescription(name)
    for _, a in pairs(hg.achievements.achievements_data.created_achevements or {}) do
        if a.name == name and a.description then
            return string.Explode("\n", (tostring(a.description):gsub("\\n", "\n")))[1]
        end
    end
end

net.Receive("hg_NewAchievement", function()
    local name, img = net.ReadString(), net.ReadString()
    table.insert(AchTable, 1, {
        start = CurTime(),
        name = string.upper(name),
        desc = FindDescription(name),
        img = Material(img),
        sparks = {}
    })
    surface.PlaySound("homigrad/vgui/achievement_earned.wav")
end)

local function SpawnSparks(ach)
    for i = 1, 10 do
        local ang = math.Rand(0, math.pi * 2)
        local spd = math.Rand(0.6, 1.4) * ScreenScale(70)
        ach.sparks[i] = {vx = math.cos(ang) * spd, vy = math.sin(ang) * spd, size = math.Rand(1, 2.2) * ScreenScale(1), life = math.Rand(0.4, 0.8)}
    end
end

hook.Add("HUDPaint", "hg_NewAchievement", function()
    local now = CurTime()
    for i = #AchTable, 1, -1 do
        if now - AchTable[i].start > ACH_LIFE then table.remove(AchTable, i) end
    end
    if #AchTable == 0 then return end

    local pad = ScreenScale(5)
    local h = ScreenScale(32)
    local isz = h - pad * 2
    local edge = ScreenScale(1.5)
    local right = ScrW() - ScreenScale(12)
    local baseY = ScrH() * 0.24
    local gap = ScreenScale(4)
    local slot = 0
    local ft = math.min(FrameTime() * 10, 1)

    for _, ach in ipairs(AchTable) do
        local t = now - ach.start
        local out = Ease(Seg(t, ACH_LIFE - 0.5, ACH_LIFE))
        local alpha = 1 - out

        local targetY = baseY + slot * (h + gap)
        ach.y = ach.y and Lerp(ft, ach.y, targetY) or targetY
        slot = slot + alpha

        surface.SetFont("HGAch_Name")
        local nw = surface.GetTextSize(ach.name)
        surface.SetFont("HGAch_Tag")
        local tw = surface.GetTextSize(ACH_TAG)
        local maxw = ScrW() * 0.32
        local w = math.Clamp(math.max(nw, tw) + isz + pad * 4 + edge, ScreenScale(140), maxw)
        local textW = w - isz - pad * 4 - edge
        local name = Fit(ach.name, "HGAch_Name", textW)
        local desc = ach.desc and Fit(ach.desc, "HGAch_Desc", textW)

        local x = right - w + out * ScreenScale(40)
        local y = ach.y

        local line = Ease(Seg(t, 0, 0.28))
        local open = Ease(Seg(t, 0.22, 0.5))
        local ch = math.max(ScreenScale(1), h * open)
        local cw = w * line
        local cx, cy = x + w - cw, y + (h - ch) / 2

        surface.SetDrawColor(0, 0, 0, 90 * alpha * open)
        surface.DrawRect(cx + ScreenScale(1.5), cy + ScreenScale(1.5), cw, ch)
        surface.SetDrawColor(12, 12, 14, 235 * alpha)
        surface.DrawRect(cx, cy, cw, ch)
        surface.SetDrawColor(255, 255, 255, 255 * alpha)
        surface.DrawRect(x + w - edge, cy, edge, ch)

        if open < 1 then
            surface.SetDrawColor(255, 255, 255, 255 * alpha * (1 - open))
            surface.DrawRect(cx, y + h / 2 - ScreenScale(0.5), cw, ScreenScale(1))
            continue
        end

        local ix, iy = x + pad, y + pad
        local icx, icy = ix + isz / 2, iy + isz / 2
        local reveal = Ease(Seg(t, 0.5, 0.75))
        local flash = 1 - Seg(t, 0.55, 0.95)
        local sz = isz * Lerp(reveal, 1.25, 1)

        if t >= 0.55 and not ach.sparked then
            ach.sparked = true
            SpawnSparks(ach)
        end

        surface.SetDrawColor(30, 30, 34, 255 * alpha)
        surface.DrawRect(ix, iy, isz, isz)
        if ach.img and not ach.img:IsError() then
            surface.SetDrawColor(255, 255, 255, 255 * alpha * reveal)
            surface.SetMaterial(ach.img)
            surface.DrawTexturedRect(icx - sz / 2, icy - sz / 2, sz, sz)
        end
        surface.SetDrawColor(255, 255, 255, 255 * alpha * flash * reveal)
        surface.DrawRect(icx - sz / 2, icy - sz / 2, sz, sz)
        surface.SetDrawColor(255, 255, 255, 60 * alpha)
        surface.DrawOutlinedRect(ix, iy, isz, isz, 1)

        if ach.sparked then
            local st = t - 0.55
            for _, s in ipairs(ach.sparks) do
                local p = st / s.life
                if p >= 1 then continue end
                local k = Ease(p)
                surface.SetDrawColor(255, 255, 255, 255 * (1 - p) * alpha)
                surface.DrawRect(icx + s.vx * k - s.size / 2, icy + s.vy * k - s.size / 2, s.size, s.size)
            end
        end

        local tx = ix + isz + pad * 1.5
        local typed = Seg(t, 0.55, 0.95)
        local tag = Cut(ACH_TAG, typed)
        local tagY = y + pad
        draw.SimpleText(tag, "HGAch_Tag", tx, tagY, Color(255, 255, 255, 150 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        if t < 1.4 and (typed < 1 or math.floor(t * 6) % 2 == 0) then
            surface.SetFont("HGAch_Tag")
            local cw2, chh = surface.GetTextSize(tag)
            surface.SetDrawColor(255, 255, 255, 200 * alpha)
            surface.DrawRect(tx + cw2 + ScreenScale(1), tagY + chh * 0.15, ScreenScale(2.5), chh * 0.7)
        end

        local nameP = Ease(Seg(t, 0.7, 1.05))
        local nameY = y + h / 2 + (desc and -ScreenScale(1) or ScreenScale(2))
        surface.SetFont("HGAch_Name")
        local nameW, nameH = surface.GetTextSize(name)
        render.SetScissorRect(tx, y, tx + nameW * nameP + 1, y + h, true)
            draw.SimpleText(name, "HGAch_Name", tx + (1 - nameP) * ScreenScale(6), nameY, Color(255, 255, 255, 255 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        render.SetScissorRect(0, 0, 0, 0, false)
        if nameP < 1 then
            surface.SetDrawColor(255, 255, 255, 255 * alpha)
            surface.DrawRect(tx + nameW * nameP, nameY - nameH / 2, ScreenScale(0.8), nameH)
        end

        if desc then
            local dp = Ease(Seg(t, 0.95, 1.3))
            draw.SimpleText(desc, "HGAch_Desc", tx, y + h - pad + (1 - dp) * ScreenScale(3), Color(255, 255, 255, 120 * alpha * dp), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        end

        local shine = Seg(t, 1.05, 1.65)
        if shine > 0 and shine < 1 then
            local bw = ScreenScale(40)
            local sx = x - bw + (w + bw * 2) * math.ease.InOutSine(shine)
            render.SetScissorRect(x, y, x + w, y + h, true)
                surface.SetDrawColor(255, 255, 255, 28 * alpha)
                surface.SetMaterial(gradL)
                surface.DrawTexturedRect(sx, y, bw, h)
                surface.SetMaterial(gradR)
                surface.DrawTexturedRect(sx - bw, y, bw, h)
            render.SetScissorRect(0, 0, 0, 0, false)
        end

        local life = 1 - Seg(t, 1, ACH_LIFE - 0.5)
        surface.SetDrawColor(255, 255, 255, 110 * alpha)
        surface.DrawRect(x, y + h - ScreenScale(0.8), (w - edge) * life, ScreenScale(0.8))
    end
end)
