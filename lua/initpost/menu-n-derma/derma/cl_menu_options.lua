-- "addons\\loop\\lua\\initpost\\menu-n-derma\\derma\\cl_menu_options.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.settings = hg.settings or {}
hg.settings.tbl = hg.settings.tbl or {}
hg.settings.cats = hg.settings.cats or {}

function hg.settings:AddOpt(strCategory, strConVar, strTitle, bDecimals, bString, category)
    self.tbl[strCategory] = self.tbl[strCategory] or {}
    self.cats[strCategory] = self.cats[strCategory] or (table.Count(self.cats) + 1)
    self.n = (self.n or 0) + 1
    self.tbl[strCategory][strConVar] = {strCategory, strConVar, strTitle, bDecimals or false, bString or false, category, self.n}
end

CreateClientConVar("hg_firstperson_death", "0", true, false, "Toggle first-person death camera view", 0, 1)
CreateClientConVar("hg_attachment_draw_distance", 0, true, nil, "distance to draw attachments", 0, 4096)

xbars = 17
ybars = 30
gradient_l = Material("vgui/gradient-l")

hg.settings:AddOpt("Gameplay", "hg_old_notificate", "Old Notifications")
hg.settings:AddOpt("Gameplay", "hg_cheats", "Enable Cheats")
hg.settings:AddOpt("Gameplay", "hg_showthoughts", "Show thoughts")
hg.settings:AddOpt("Gameplay", "hg_newthoughts", "New third-person thoughts")
hg.settings:AddOpt("Gameplay", "hg_newthoughts_look", "New thoughts look")
hg.settings:AddOpt("Gameplay", "hg_hints", "Show hints")
hg.settings:AddOpt("Gameplay", "hg_stylemeter", "Show style meter")
hg.settings:AddOpt("Gameplay", "hg_gary", "Center weapon in fake")
hg.settings:AddOpt("Gameplay", "hg_deathfadeout", "Death fade out")
hg.settings:AddOpt("Gameplay", "cl_wavemusic", "Defense music")

if not game.IsDedicated() then
    hg.settings:AddOpt("Server-side settings", "hg_toughnpcs", "Tough npcs")
    hg.settings:AddOpt("Server-side settings", "hg_thirdperson", "Thirdperson (WIP)")
    hg.settings:AddOpt("Server-side settings", "hg_legacycam", "Legacy camera")
    hg.settings:AddOpt("Server-side settings", "hg_ragdollcombat", "Ragdoll combat mode")
    hg.settings:AddOpt("Server-side settings", "hg_movement_stamina_debuff", "Movement stamina debuff")
    hg.settings:AddOpt("Server-side settings", "hg_furcity", "Furcity")
    hg.settings:AddOpt("Server-side settings", "hg_appearance_access_for_all", "Appearance full access for all", nil, nil, "bool")
    hg.settings:AddOpt("Server-side settings", "hg_healanims", "Heal & food animations")
    hg.settings:AddOpt("Server-side settings", "hg_aimtoshoot", "Toggle DarkRP-like shooting system (aim to shoot): 0 - disabled; 1 - hipfire only; 2 - aiming only", nil, nil, "int")
    hg.settings:AddOpt("Server-side settings", "hg_slings", "Sling system")
    hg.settings:AddOpt("Server-side settings", "hg_allow_gopro", "Allow GoPro-like first-person camera")
    hg.settings:AddOpt("Server-side settings", "hg_allow_gopro_pos", "Allow editing GoPro camera position")
    hg.settings:AddOpt("Server-side settings", "hg_giveammomul", "Multiply given ammo for weapon spawned from spawnmenu")
    hg.settings:AddOpt("Server-side settings", "hg_ixanims", "Toggle Helix-like animations on NPC models for players. Experimental")
    hg.settings:AddOpt("Server-side settings", "hg_loadcontent", "Toggle loading content to clients using 'resource.AddWorkshop' (need server restart to apply)")
    hg.settings:AddOpt("Server-side settings", "homicide_traitoramount", "Homicide: Traitor Amount", nil, nil, "int")
end

hg.settings:AddOpt("Debug", "hg_show_hitposmuzzle", "Show weapon hitpos")
hg.settings:AddOpt("Debug", "hg_setzoompos", "Edit weapon zoompos, check console for results")
hg.settings:AddOpt("Debug", "hg_show_hitbox", "Show hitboxes")

hg.settings:AddOpt("Optimization", "hg_potatopc", "Potato PC Mode")
hg.settings:AddOpt("Optimization", "hg_anims_draw_distance", "Animations Draw Distance", true, nil, "int")
hg.settings:AddOpt("Optimization", "hg_anim_fps", "Animations FPS", nil, nil, "int")
hg.settings:AddOpt("Optimization", "hg_attachment_draw_distance", "Attachment Draw Distance", true, nil, "int")
hg.settings:AddOpt("Optimization", "hg_maxsmoketrails", "Maximum Smoke Trails", nil, nil, "int")
hg.settings:AddOpt("Optimization", "hg_tpik_distance", "TPIK Render Distance", true, nil, "int")

hg.settings:AddOpt("Blood", "hg_blood_draw_distance", "Blood Draw Distance")
hg.settings:AddOpt("Blood", "hg_blood_fps", "Blood FPS")
hg.settings:AddOpt("Blood", "hg_blood_sprites", "Blood Sprites (DISABLED FOR EVERYONE)")
hg.settings:AddOpt("Blood", "hg_old_blood", "Old blood")

hg.settings:AddOpt("UI", "hg_darkmode", "Dark mode")
hg.settings:AddOpt("UI", "hg_stamina_bars", "Stamina bars (0 - off, 1 - crosshair, 2 - bottom)", nil, nil, "int")
hg.settings:AddOpt("UI", "hg_loop_deathcam", "LOOP death cutscene")
hg.settings:AddOpt("UI", "hg_classic_weaponselector", "Classic weapon selector")
hg.settings:AddOpt("UI", "hg_levelup_sound", "Level up sound")
hg.settings:AddOpt("UI", "zmeyka", "Q-Menu snake/worm")

hg.settings:AddOpt("Weapons", "hg_weaponshotblur_enable", "Shooting Blur")
hg.settings:AddOpt("Weapons", "hg_dynamic_mags", "Dynamic Ammo Inspect")
hg.settings:AddOpt("Weapons", "hg_zoomsensitivity", "Scope sensitivity")
hg.settings:AddOpt("Weapons", "hg_highpitchgunfire", "Toggle high pitched gunfire sounds inside buildings")

hg.settings:AddOpt("View", "hg_firstperson_death", "First-Person Death")
hg.settings:AddOpt("View", "hg_fov", "Field Of View")
hg.settings:AddOpt("View", "hg_newspectate", "Smooth Spectator Camera")
hg.settings:AddOpt("View", "hg_cshs_fake", "C'sHS Ragdoll Camera")
hg.settings:AddOpt("View", "hg_gun_cam", "Gun Camera (ADMIN ONLY)")
hg.settings:AddOpt("View", "hg_nofovzoom", "Disable/Enable FOV Zoom")
hg.settings:AddOpt("View", "hg_realismcam", "Realism camera (shitty)")
hg.settings:AddOpt("View", "hg_gopro", "GoPro camera")
hg.settings:AddOpt("View", "hg_newfakecam", "New fake camera")
hg.settings:AddOpt("View", "hg_leancam_mul", "Lean camera mul", true, nil, "int")
hg.settings:AddOpt("View", "hg_gun_cam", "Gun camera (WIP Admin only)")

hg.settings:AddOpt("Sound", "hg_dmusic", "Dynamic Music")
hg.settings:AddOpt("Sound", "hg_quietshots", "Enable/Disable Quietshoot Sounds")

function hg.GetConVarType(convar)
    local stringv = convar:GetString()
    local floatVal = convar:GetFloat()
    local intVal = convar:GetInt()
    local boolVal = convar:GetBool()

    if (stringv == "0" and not boolVal) or (stringv == "1" and boolVal) then
        return "bool"
    end

    if tonumber(stringv) and math.floor(stringv) == floatVal then
        if intVal == floatVal then
            return "int"
        end
    end

    return "string"
end

local function SetConVarValue(convar, value)
    if not convar then return end
    local name = convar.GetName and convar:GetName()
    if not name or name == "" then return end

    if isbool(value) then
        RunConsoleCommand(name, value and "1" or "0")
        return
    end

    RunConsoleCommand(name, tostring(value))
end

local function Toggle(row, convar)
    local S = hg.MenuStyle
    local t = vgui.Create("DButton", row)
    t:SetText("")
    t:SetSize(ScreenScale(22), ScreenScale(10))
    t.K = convar:GetBool() and 1 or 0

    function t:Paint(w, h)
        self.K = S.Ease(self.K, convar:GetBool() and 1 or 0, 14)
        local inset = ScreenScale(1)
        local kw = h * 1.1
        S.Plate(0, 0, w, h, S.Mix(S.col.off, S.col.accent, self.K))
        S.Plate(Lerp(self.K, inset, w - kw - inset * 3), inset, kw, h - inset * 2, S.col.plate)
    end

    function t:DoClick()
        SetConVarValue(convar, not convar:GetBool())
        surface.PlaySound("glide/headlights_on.wav")
    end

    return t
end

local function Slider(row, convar, decimals)
    local S = hg.MenuStyle
    local min = convar:GetMin() or 0
    local max = convar:GetMax() or 100
    local label = ScreenScale(30)
    local sl = vgui.Create("DPanel", row)
    sl:SetSize(ScreenScale(110), ScreenScale(12))
    sl:SetCursor("hand")

    function sl:Apply(x)
        local f = math.Clamp((x - label) / (self:GetWide() - label), 0, 1)
        local v = min + f * (max - min)
        v = decimals > 0 and math.Round(v, decimals) or math.Round(v)
        if v != self.Last then
            self.Last = v
            SetConVarValue(convar, v)
        end
    end

    function sl:OnMousePressed(k)
        if k != MOUSE_LEFT then return end
        self.Drag = true
        self:MouseCapture(true)
        self:Apply(self:CursorPos())
    end

    function sl:OnMouseReleased()
        self.Drag = false
        self:MouseCapture(false)
    end

    function sl:Think()
        if self.Drag then self:Apply(self:CursorPos()) end
    end

    function sl:Paint(w, h)
        local cur = decimals > 0 and convar:GetFloat() or convar:GetInt()
        local f = math.Clamp((cur - min) / math.max(max - min, 0.0001), 0, 1)
        local tw = w - label
        local th = ScreenScale(1.2)
        local kw = ScreenScale(4)
        draw.SimpleText(decimals > 0 and string.format("%.2f", cur) or tostring(cur), "ZME_Small", label - ScreenScale(5), h / 2, S.col.ink, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(S.col.off)
        surface.DrawRect(label, (h - th) / 2, tw, th)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(label, (h - th) / 2, (tw - kw) * f, th)
        S.Plate(label + (tw - kw) * f, 0, kw, h, S.col.ink)
    end

    return sl
end

local function Text(row, convar)
    local S = hg.MenuStyle
    local e = S.Entry(row)
    e:SetSize(ScreenScale(90), ScreenScale(11))
    e:SetText(convar:GetString())
    e:SetUpdateOnType(true)

    function e:OnValueChange(val)
        SetConVarValue(convar, val)
    end

    return e
end

function hg.CreateCategory(ctgName, ParentPanel)
    local S = hg.MenuStyle
    local p = ParentPanel:Add("DPanel")
    p:Dock(TOP)
    p:SetTall(ScreenScale(18))
    p:DockMargin(0, ScreenScale(8), 0, ScreenScale(2))

    function p:Paint(w, h)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(0, h - ScreenScale(11), ScreenScale(2.5), ScreenScale(8))
        draw.SimpleText(string.upper(ctgName), "ZCity_setiings_category", ScreenScale(7), h - ScreenScale(4), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        surface.SetDrawColor(S.col.ink)
        surface.DrawRect(0, h - 2, w, 2)
    end

    return p
end

function hg.CreateButton(buttonData, convarName, ParentPanel)
    local convar = GetConVar(convarName)
    if not convar then return end

    local S = hg.MenuStyle
    local ctype = buttonData[6] or hg.GetConVarType(convar)
    local title = buttonData[3]
    local help = convar:GetHelpText()
    local hasHelp = help != nil and help != ""
    local pad = ScreenScale(6)

    local row = ParentPanel:Add("DPanel")
    row:Dock(TOP)
    row:SetTall(ScreenScale(hasHelp and 23 or 16))
    row.Hv = 0

    if ctype == "bool" then
        row.Ctrl = Toggle(row, convar)
    elseif ctype == "int" then
        row.Ctrl = Slider(row, convar, buttonData[4] and 2 or 0)
    else
        row.Ctrl = Text(row, convar)
    end

    function row:PerformLayout(w, h)
        local c = self.Ctrl
        c:SetPos(w - c:GetWide() - pad, (h - c:GetTall()) / 2)
        local room = w - c:GetWide() - pad * 3
        self.TitleFit = S.Fit(title, "ZME_OptTitle", room)
        self.HelpFit = hasHelp and S.Fit(help, "ZME_OptHelp", room) or nil
        if self.TitleFit != title then self:SetTooltip(title) end
    end

    function row:Paint(w, h)
        self.Hv = S.Ease(self.Hv, (self:IsHovered() or self:IsChildHovered()) and 1 or 0, 14)
        surface.SetDrawColor(S.col.ink.r, S.col.ink.g, S.col.ink.b, 9 * self.Hv)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(S.col.hair)
        surface.DrawRect(0, h - 1, w, 1)
        draw.SimpleText(self.TitleFit or title, "ZME_OptTitle", pad, hasHelp and h * 0.36 or h / 2, S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if hasHelp then
            draw.SimpleText(self.HelpFit or help, "ZME_OptHelp", pad, h * 0.74, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    return row
end

function hg.DrawSettings(ParentPanel)
    local S = hg.MenuStyle
    local pad = ScreenScale(10)

    ParentPanel:SetAlpha(0)
    ParentPanel:AlphaTo(255, 0.15, 0)

    local head = vgui.Create("DPanel", ParentPanel)
    head:Dock(TOP)
    head:SetTall(ScreenScale(26))
    head:DockMargin(pad, ScreenScale(10), pad, 0)

    function head:Paint(w, h)
        draw.SimpleText("SETTINGS", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))
    end

    local search = S.Entry(head)
    search:SetSize(ScreenScale(90), ScreenScale(11))
    search:SetPlaceholderText("Search...")
    search:SetUpdateOnType(true)

    function head:PerformLayout(w, h)
        search:SetPos(w - search:GetWide(), h - search:GetTall() - ScreenScale(4))
    end

    local tabs = vgui.Create("DIconLayout", ParentPanel)
    tabs:Dock(TOP)
    tabs:DockMargin(pad, ScreenScale(6), pad, 0)
    tabs:SetSpaceX(ScreenScale(2))
    tabs:SetSpaceY(ScreenScale(2))
    tabs:SetStretchHeight(true)

    local scroll = S.Scroll(ParentPanel)
    scroll:Dock(FILL)
    scroll:DockMargin(pad, pad, pad, pad)

    local order = {}
    for name in pairs(hg.settings.tbl) do order[#order + 1] = name end
    table.sort(order, function(a, b) return (hg.settings.cats[a] or 0) < (hg.settings.cats[b] or 0) end)

    local function GetItems(name, filter)
        local items = {}
        for _, data in pairs(hg.settings.tbl[name]) do
            if not GetConVar(data[2]) then continue end
            if filter != "" and not string.find(string.lower(data[3]), filter, 1, true) and not string.find(string.lower(data[2]), filter, 1, true) then continue end
            items[#items + 1] = data
        end
        table.sort(items, function(a, b) return (a[7] or 0) < (b[7] or 0) end)
        return items
    end

    local headers = {}
    local activeTab

    local function Build(filter)
        filter = string.lower(string.Trim(filter or ""))
        scroll:Clear()
        headers = {}

        for _, name in ipairs(order) do
            local items = GetItems(name, filter)
            if #items == 0 then continue end
            headers[name] = hg.CreateCategory(name, scroll)
            for _, data in ipairs(items) do
                hg.CreateButton(data, data[2], scroll)
            end
        end

        if next(headers) == nil then
            local empty = scroll:Add("DPanel")
            empty:Dock(TOP)
            empty:SetTall(ScreenScale(30))
            function empty:Paint(w, h)
                draw.SimpleText("NOTHING FOUND", "ZME_Small", w / 2, h / 2, S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end

    for _, name in ipairs(order) do
        if #GetItems(name, "") == 0 then continue end
        local label = string.upper(name)
        surface.SetFont("ZME_Small")
        local tw = surface.GetTextSize(label)

        local chip = tabs:Add("DButton")
        chip:SetText("")
        chip:SetSize(tw + ScreenScale(14), ScreenScale(11))
        chip.Hv = 0

        function chip:Paint(w, h)
            self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 14)
            local on = activeTab == name
            S.Plate(0, 0, w, h, on and S.col.ink or S.Mix(S.col.plate, S.col.off, self.Hv))
            draw.SimpleText(label, "ZME_Small", ScreenScale(5), h / 2, on and S.col.plate or S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        function chip:DoClick()
            S.Tap("shitty/tap_depress.wav")
            activeTab = name
            if IsValid(headers[name]) then scroll:ScrollToChild(headers[name]) end
        end
    end

    function search:OnValueChange(val)
        activeTab = nil
        Build(val)
    end

    Build("")
end
