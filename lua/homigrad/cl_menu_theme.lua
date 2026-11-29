-- "addons\\loop\\lua\\homigrad\\cl_menu_theme.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.MenuStyle = hg.MenuStyle or {}
local S = hg.MenuStyle

S.slantTop = 0.34
S.slantBottom = 0.45
S.gap = ScreenScale(5)
S.shadow = ScreenScale(2)

S.palettes = {
    light = {
        panel = Color(208, 208, 208),
        plate = Color(255, 255, 255),
        sheet = Color(247, 247, 247),
        ink = Color(16, 16, 16),
        mute = Color(112, 112, 112),
        label = Color(70, 70, 70),
        off = Color(196, 196, 196),
        accent = Color(16, 16, 16),
        hoverBackground = Color(0, 0, 0),
        hoverText = Color(255, 255, 255),
        hoverMuted = Color(185, 185, 185),
        veil = Color(255, 255, 255, 36),
        shade = Color(0, 0, 0, 38),
        hair = Color(0, 0, 0, 22),
        select = Color(16, 16, 16, 60),
        icon = Color(228, 228, 228)
    },
    dark = {
        panel = Color(24, 24, 26),
        plate = Color(38, 38, 41),
        sheet = Color(18, 18, 20),
        ink = Color(238, 238, 238),
        mute = Color(150, 150, 150),
        label = Color(185, 185, 185),
        off = Color(72, 72, 76),
        accent = Color(238, 238, 238),
        hoverBackground = Color(255, 255, 255),
        hoverText = Color(16, 16, 16),
        hoverMuted = Color(96, 96, 96),
        veil = Color(0, 0, 0, 110),
        shade = Color(0, 0, 0, 90),
        hair = Color(255, 255, 255, 24),
        select = Color(238, 238, 238, 60),
        icon = Color(58, 58, 62)
    }
}

S.col = S.col or {}

local darkMode = CreateClientConVar("hg_darkmode", "0", true, false, "Dark theme for the menus", 0, 1)

function S.ApplyTheme()
    local palette = darkMode:GetBool() and S.palettes.dark or S.palettes.light
    for key, clr in pairs(palette) do
        if IsColor(S.col[key]) then
            S.col[key].r, S.col[key].g, S.col[key].b, S.col[key].a = clr.r, clr.g, clr.b, clr.a
        else
            S.col[key] = Color(clr.r, clr.g, clr.b, clr.a)
        end
    end
end

S.ApplyTheme()
cvars.AddChangeCallback("hg_darkmode", function() S.ApplyTheme() end, "hg_menu_theme")

function S.Face()
    return "Manrope"
end

function S.BuildFonts()
    local face = S.Face()
    local function make(name, size, weight)
        surface.CreateFont(name, {font = face, size = size, weight = weight, antialias = true})
    end
    make("ZME_Title", ScreenScale(13), 800)
    make("ZME_Name", ScreenScale(12), 800)
    make("ZME_Button", ScreenScale(10), 700)
    make("ZME_Text", ScreenScale(8), 500)
    make("ZME_Small", ScreenScale(7), 600)
    make("ZME_Tiny", ScreenScale(6), 500)
    make("ZME_OptTitle", ScreenScale(9.5), 600)
    make("ZME_OptHelp", ScreenScale(7), 500)
    make("ZCity_setiings_tiny", ScreenScale(7), 500)
    make("ZCity_setiings_fine", ScreenScale(9), 600)
    make("ZCity_setiings_category", ScreenScale(13), 700)
end

S.BuildFonts()

local quad = {{}, {}, {}, {}}

function S.Quad(ax, ay, bx, by, cx, cy, dx, dy, col)
    quad[1].x, quad[1].y = ax, ay
    quad[2].x, quad[2].y = bx, by
    quad[3].x, quad[3].y = cx, cy
    quad[4].x, quad[4].y = dx, dy
    draw.NoTexture()
    surface.SetDrawColor(col)
    surface.DrawPoly(quad)
end

function S.Slope()
    return (S.slantBottom - S.slantTop) * ScrW() / ScrH()
end

function S.EdgeX(y)
    return ScrW() * S.slantTop + S.Slope() * y
end

function S.Plate(x, y, w, h, col)
    local s = S.Slope() * h
    S.Quad(x, y, x + w - s, y, x + w, y + h, x, y + h, col)
end

function S.Ease(from, to, speed)
    return Lerp(math.min(FrameTime() * speed, 1), from, to)
end

function S.Mix(a, b, t)
    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b))
end

function S.Tap(snd)
    for i = 1, 3 do surface.PlaySound(snd) end
end

function S.Fit(text, font, maxw)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxw then return text end
    while #text > 1 and surface.GetTextSize(text .. "...") > maxw do
        text = text:sub(1, -2)
    end
    return text .. "..."
end

function S.Button(parent, text)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b.Hv = 0
    b.Label = string.upper(text)
    b.Font = "ZME_Button"

    function b:Paint(w, h)
        local hovered = self:IsHovered() or self:IsChildHovered()
        local themedHover = self.ThemeHover and hovered
        local hover = hovered and 1 or 0
        self.Hv = self.ThemeHover and hover or S.Ease(self.Hv, hover, 14)
        local active = self.Check and self:Check() or self.Active
        local inset = ScreenScale(3)
        local off = self.ThemeHover and 0 or self.Hv * inset
        local solid = self.Primary or active
        S.Plate(off, 0, w - inset, h, themedHover and S.col.hoverBackground or (self.Primary and S.col.accent or (active and S.col.ink or S.col.plate)))
        if not self.Primary and not self.ThemeHover then
            local c = S.col.accent
            surface.SetDrawColor(c.r, c.g, c.b, 255 * math.max(self.Hv, active and 1 or 0))
            surface.DrawRect(off, 0, ScreenScale(2), h)
        end
        local textX = off + ScreenScale(10)
        if self.Index then
            draw.SimpleText(self.Index, "ZME_Small", textX, h / 2, themedHover and S.col.hoverMuted or (solid and S.col.off or S.col.mute), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            textX = textX + ScreenScale(14)
        end
        draw.SimpleText(self.Label, self.Font, textX, h / 2, themedHover and S.col.hoverText or (solid and S.col.plate or (self.Muted and S.col.mute or S.col.ink)), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return b
end

function S.Scroll(parent)
    local s = vgui.Create("DScrollPanel", parent)
    local bar = s:GetVBar()
    bar:SetWide(ScreenScale(2))
    bar:SetHideButtons(true)
    function bar:Paint() end
    function bar.btnGrip:Paint(w, h)
        surface.SetDrawColor(self:IsHovered() and S.col.ink or S.col.mute)
        surface.DrawRect(0, 0, w, h)
    end
    return s
end

function S.Entry(parent)
    local e = vgui.Create("DTextEntry", parent)
    e:SetFont("ZME_Small")

    function e:Paint(w, h)
        surface.SetDrawColor(S.col.plate)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(S.col.ink)
        surface.DrawRect(0, h - 2, w, 2)
        local ph = self:GetPlaceholderText()
        if self:GetText() == "" and ph and ph != "" then
            draw.SimpleText(ph, "ZME_Small", 4, h / 2, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        self:DrawTextEntryText(S.col.ink, S.col.select, S.col.ink)
    end

    return e
end
