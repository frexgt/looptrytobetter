-- "addons\\loop\\lua\\homigrad\\new_appearance\\derma\\cl_appearance_editor.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Appearance = hg.Appearance or {}
local APmodule = hg.Appearance
local PANEL = {}

local presetsDir = "zcity/appearances/presets/"

local function SavePreset(strName, tblAppearance)
    file.CreateDir(presetsDir)
    file.Write(presetsDir .. strName .. ".json", util.TableToJSON(tblAppearance, true))
end

local function LoadPreset(strName)
    if not file.Exists(presetsDir .. strName .. ".json", "DATA") then return nil end
    return util.JSONToTable(file.Read(presetsDir .. strName .. ".json", "DATA"))
end

local function GetPresetList()
    file.CreateDir(presetsDir)
    local files = file.Find(presetsDir .. "*.json", "DATA")
    local presets = {}
    for _, f in ipairs(files or {}) do
        table.insert(presets, string.StripExtension(f))
    end
    table.sort(presets)
    return presets
end

local function DeletePreset(strName)
    if file.Exists(presetsDir .. strName .. ".json", "DATA") then
        file.Delete(presetsDir .. strName .. ".json")
        return true
    end
    return false
end

APmodule.SavePreset = SavePreset
APmodule.LoadPreset = LoadPreset
APmodule.GetPresetList = GetPresetList
APmodule.DeletePreset = DeletePreset

local modelsPrecached = false
local function PrecacheAccessoryModels()
    if modelsPrecached then return end
    modelsPrecached = true

    timer.Simple(0.1, function()
        if APmodule.PlayerModels then
            for _, sexModels in SortedPairs(APmodule.PlayerModels) do
                for _, modelData in SortedPairs(sexModels) do
                    if modelData.mdl then
                        util.PrecacheModel(modelData.mdl)
                    end
                end
            end
        end

        if hg.Accessories then
            for _, accessory in SortedPairs(hg.Accessories) do
                if accessory.model then
                    util.PrecacheModel(accessory.model)
                end
            end
        end
    end)
end

hook.Add("InitPostEntity", "HG_PrecacheAppearanceModels", function()
    timer.Simple(5, PrecacheAccessoryModels)
end)

APmodule.PrecacheModels = PrecacheAccessoryModels

local function ModelOf(tbl)
    return APmodule.PlayerModels[1][tbl.AModel] or APmodule.PlayerModels[2][tbl.AModel] or select(2, next(APmodule.PlayerModels[1]))
end

APmodule.ModelOf = ModelOf

local lights = {
    {BOX_RIGHT, Color(255, 255, 255)},
    {BOX_LEFT, Color(170, 170, 170)},
    {BOX_FRONT, Color(160, 160, 160)},
    {BOX_BACK, Color(0, 0, 0)},
    {BOX_TOP, Color(255, 255, 255)},
    {BOX_BOTTOM, Color(0, 0, 0)}
}

local offsets = {All = 1, Head = 1.15, Face = 1.1, Torso = 0.9, Legs = 0.4, Boots = 0.1, Hands = 0.5}

function APmodule.CreateViewer(parent, getTbl, getFocus)
    local S = hg.MenuStyle
    local viewer = vgui.Create("DModelPanel", parent)
    local mdl = ModelOf(getTbl())

    viewer:SetModel(util.IsValidModel(tostring(mdl.mdl)) and tostring(mdl.mdl) or "models/player/group01/female_01.mdl")
    viewer:SetFOV(75)
    viewer:SetLookAng(Angle(11, 180, 0))
    viewer:SetCamPos(Vector(100, 0, 55))
    for _, l in ipairs(lights) do viewer:SetDirectionalLight(l[1], l[2]) end
    viewer:SetAmbientLight(Color(40, 40, 40, 255))

    function viewer.Entity:GetPlayerColor() return end

    function viewer:Think()
        local focus = getFocus()
        local all = focus == "All"
        self.SmoothFOV = S.Ease(self.SmoothFOV or 75, all and 75 or 35, 4)
        self.Pitch = S.Ease(self.Pitch or 11, all and 11 or 0, 4)
        self.OffsetY = S.Ease(self.OffsetY or 0, offsets[focus] or 1, 6)
        self:SetFOV(self.SmoothFOV)
        self:SetLookAng(Angle(self.Pitch, 180, 0))
    end

    function viewer:LayoutEntity(Entity)
        local tbl = getTbl()
        local m = ModelOf(tbl)
        local sx = m.sex and 2 or 1
        local lookX, lookY = input.GetCursorPos()
        lookX = lookX / ScrW() - 0.5
        lookY = lookY / ScrH() - 0.5

        Entity.Angles = LerpAngle(FrameTime() * 5, Entity.Angles or Angle(0, 0, 0), Angle(lookY * 2, (self.Rotate and -179 or 0) - lookX * 75, 0))
        Entity:SetNWVector("PlayerColor", Vector(tbl.AColor.r / 255, tbl.AColor.g / 255, tbl.AColor.b / 255))
        hg.SetAccessoryColor(Entity, tbl.AAccColor)
        Entity:SetAngles(Entity.Angles)
        Entity:SetSequence(Entity:LookupSequence("idle_suitcase"))
        Entity:SetSubMaterial()
        self:SetCamPos(Vector(100, 0, 55 * (self.OffsetY or 1)))

        if Entity:GetModel() != m.mdl then
            Entity:SetModel(m.mdl)
            self:SetModel(m.mdl)
            tbl.AFacemap = "Default"
            return
        end

        local mats = Entity:GetMaterials()
        local clothes = APmodule.Clothes[sx]
        for k, v in pairs(m.submatSlots) do
            local slot = 1
            for i = 1, #mats do
                if mats[i] == v then slot = i - 1 break end
            end
            Entity:SetSubMaterial(slot, clothes[tbl.AClothes[k]] or clothes["normal"])
            Entity:SetNWString("Colthes" .. k, tbl.AClothes[k])
        end

        for i = 1, #mats do
            local fm = APmodule.FacemapsSlots[mats[i]]
            if fm and fm[tbl.AFacemap] then
                Entity:SetSubMaterial(i - 1, fm[tbl.AFacemap])
            end
        end

        tbl.ABodygroups = tbl.ABodygroups or {}
        for k, v in ipairs(Entity:GetBodyGroups()) do
            local want = tbl.ABodygroups[v.name]
            local group = APmodule.Bodygroups[v.name]
            local entry = want and group and group[sx] and group[sx][want]
            if not entry or entry.Glove then continue end
            for i = 0, (v.num or 1) - 1 do
                if entry[1] == (v.submodels[i] or "") then Entity:SetBodygroup(k - 1, i) end
            end
        end
    end

    function viewer:PreDrawModel(Entity)
        local glove = hg.Gloves.ByName[(getTbl().ABodygroups or {}).HANDS]
        if not glove or not file.Exists(glove.model, "GAME") then return end
        Entity:SetupBones()
        hg.Gloves.Shrink(Entity)
    end

    function viewer:PostDrawModel(Entity)
        hg.Gloves.Restore(Entity)
        local att = getTbl().AAttachments or {}
        Entity.PredictedAccessories = att
        for _, a in ipairs(att) do
            DrawAccesories(Entity, Entity, a, hg.Accessories[a], false, true)
        end
        Entity:SetupBones()
        hg.Gloves.Draw(Entity, hg.Gloves.ByName[(getTbl().ABodygroups or {}).HANDS])
    end

    return viewer
end

local function MakeIcon(parent, it, getTbl)
    local data = it.data
    local icon = vgui.Create("DModelPanel", parent)
    icon:SetMouseInputEnabled(false)
    icon:SetModel(it.model or "models/error.mdl")
    icon:SetFOV(15)
    icon:SetLookAt(data.vpos or Vector(0, 0, 0))

    function icon:PreDrawModel()
        if not data.bSetColor then return end
        local tbl = getTbl and getTbl()
        local clr = tbl and (tbl.AAccColor or tbl.AColor)
        local c = data.vecColorOveride or (clr and Vector(clr.r / 255, clr.g / 255, clr.b / 255)) or Vector(1, 1, 1)
        render.SetColorModulation(c[1], c[2], c[3])
    end

    function icon:PostDrawModel()
        if data.bSetColor then render.SetColorModulation(1, 1, 1) end
    end

    timer.Simple(0, function()
        if not IsValid(icon) or not IsValid(icon.Entity) then return end
        local ent = icon.Entity
        ent:SetSkin((isfunction(data.skin) and data.skin()) or (data.skin or 0))
        ent:SetBodyGroups(data.bodygroups or "0000000")
        if data.SubMat then ent:SetSubMaterial(0, data.SubMat) end
    end)

    return icon
end

local function Notify(text, kind, time)
    notification.AddLegacy(text, kind, time or 3)
end

local function BuildCats(main)
    local S = hg.MenuStyle

    local function Sex()
        return ModelOf(main.AppearanceTable).sex and 2 or 1
    end

    local function Accessory(name, focus, slot, placements)
        return {
            Name = name, Focus = focus, Foley = true,
            Items = function()
                local ply = lply or LocalPlayer()
                local out = {{key = "none", label = "None"}}
                for k, v in SortedPairs(hg.Accessories) do
                    if not placements[v.placement] then continue end
                    if not ply:PS_HasItem(k) and v.bPointShop and !APmodule.GetAccessToAll(ply) then continue end
                    out[#out + 1] = {key = k, label = string.NiceName(v.name or k), model = v.model, data = v}
                end
                return out
            end,
            Get = function() return main.AppearanceTable.AAttachments[slot] end,
            Set = function(k) main.AppearanceTable.AAttachments[slot] = k end
        }
    end

    local function Clothes(name, focus, field)
        return {
            Name = name, Focus = focus,
            Items = function()
                local out = {}
                for k in SortedPairs(APmodule.Clothes[Sex()]) do
                    local d = (APmodule.ClothesDesc or {})[k]
                    out[#out + 1] = {key = k, label = k, desc = d and d.desc, link = d and d.link}
                end
                return out
            end,
            Get = function() return main.AppearanceTable.AClothes[field] end,
            Set = function(k) main.AppearanceTable.AClothes[field] = k end
        }
    end

    return {
        {
            Name = "Model", Focus = "All", NoPreview = true,
            Items = function()
                local out = {}
                for _, group in ipairs({APmodule.PlayerModels[1], APmodule.PlayerModels[2]}) do
                    for k in SortedPairs(group) do out[#out + 1] = {key = k, label = k} end
                end
                return out
            end,
            Get = function() return main.AppearanceTable.AModel end,
            Set = function(k) main.AppearanceTable.AModel = k end
        },
        Accessory("Hat", "Head", 1, {head = true, ears = true}),
        Accessory("Face", "Face", 2, {face = true}),
        Accessory("Body", "Torso", 3, {torso = true, spine = true}),
        Clothes("Jacket", "Torso", "main"),
        {
            Name = "Color", Focus = "Torso",
            Build = function(_, body)
                local target = "clothes"
                local syncing = false

                local tabs = vgui.Create("DPanel", body)
                tabs:Dock(TOP)
                tabs:SetTall(ScreenScale(13))
                tabs:DockMargin(0, ScreenScale(4), ScreenScale(4), 0)
                function tabs:Paint() end

                local clothesTab = S.Button(tabs, "Clothes")
                clothesTab.Font = "ZME_Small"
                local accTab = S.Button(tabs, "Accessories")
                accTab.Font = "ZME_Small"

                function tabs:PerformLayout(w, h)
                    local half = math.floor((w - ScreenScale(1.5)) / 2)
                    clothesTab:SetPos(0, 0)
                    clothesTab:SetSize(half, h)
                    accTab:SetPos(w - half, 0)
                    accTab:SetSize(half, h)
                end

                local link = S.Button(body, "Same as clothes")
                link.Font = "ZME_Small"
                link:Dock(TOP)
                link:SetTall(ScreenScale(13))
                link:DockMargin(0, ScreenScale(3), ScreenScale(4), 0)
                function link:Check() return main.AppearanceTable.AAccColor == nil end

                local mixer = vgui.Create("DColorMixer", body)
                mixer:Dock(TOP)
                mixer:SetTall(ScreenScale(90))
                mixer:DockMargin(0, ScreenScale(4), ScreenScale(4), 0)
                mixer:SetPalette(false)
                mixer:SetAlphaBar(false)
                mixer:SetWangs(false)

                local function Refresh()
                    local tbl = main.AppearanceTable
                    local c = (target == "accessories" and tbl.AAccColor) or tbl.AColor
                    syncing = true
                    mixer:SetColor(Color(c.r, c.g, c.b))
                    syncing = false
                    link:SetVisible(target == "accessories")
                    body:InvalidateLayout()
                end

                function mixer:ValueChanged(col)
                    if syncing then return end
                    if target == "accessories" then
                        main.AppearanceTable.AAccColor = Color(col.r, col.g, col.b)
                    else
                        main.AppearanceTable.AColor = Color(col.r, col.g, col.b)
                    end
                end

                function clothesTab:Check() return target == "clothes" end
                function accTab:Check() return target == "accessories" end

                function clothesTab:DoClick()
                    target = "clothes"
                    surface.PlaySound("pwb2/weapons/iron.wav")
                    Refresh()
                end

                function accTab:DoClick()
                    target = "accessories"
                    surface.PlaySound("pwb2/weapons/iron.wav")
                    Refresh()
                end

                function link:DoClick()
                    local tbl = main.AppearanceTable
                    if tbl.AAccColor then
                        tbl.AAccColor = nil
                    else
                        tbl.AAccColor = Color(tbl.AColor.r, tbl.AColor.g, tbl.AColor.b)
                    end
                    surface.PlaySound("pwb2/weapons/iron.wav")
                    Refresh()
                end

                Refresh()
            end
        },
        Clothes("Pants", "Legs", "pants"),
        Clothes("Boots", "Boots", "boots"),
        {
            Name = "Gloves", Focus = "Hands",
            Build = function(_, body)
                local ply = lply or LocalPlayer()
                local Gloves = hg.Gloves
                local inset = ScreenScale(3)
                local gap = ScreenScale(1.5)

                local function GetHands() return (main.AppearanceTable.ABodygroups or {}).HANDS end
                local function SetHands(k)
                    main.AppearanceTable.ABodygroups = main.AppearanceTable.ABodygroups or {}
                    main.AppearanceTable.ABodygroups["HANDS"] = k
                end

                local committed = GetHands()
                main.Restore = function() SetHands(committed) end

                local tabs = {{id = "stock", title = "Standard", items = {}}}
                local byId = {stock = tabs[1]}
                for _, fam in ipairs(Gloves.Families) do
                    local tab = {id = fam.id, title = fam.title, items = {}, grid = true}
                    tabs[#tabs + 1] = tab
                    byId[fam.id] = tab
                end

                for k, v in SortedPairs(APmodule.Bodygroups["HANDS"][Sex()]) do
                    if not ply:PS_HasItem(v["ID"]) and v[2] and !APmodule.GetAccessToAll(ply) then continue end
                    local variant = v.Glove and Gloves.ByID[v.Glove]
                    local tab = variant and byId[variant.family.id] or tabs[1]
                    tab.items[#tab.items + 1] = {key = k, label = variant and variant.label or k, index = variant and variant.index}
                end

                local shown = {}
                for _, tab in ipairs(tabs) do
                    if #tab.items > 0 then
                        if tab.grid then table.sort(tab.items, function(a, b) return a.index < b.index end) end
                        shown[#shown + 1] = tab
                    end
                end

                local current = shown[1]
                local worn = committed and Gloves.ByName[committed]
                if worn and byId[worn.family.id] and #byId[worn.family.id].items > 0 then current = byId[worn.family.id] end

                local function Preview(k) SetHands(k) end
                local function Unpreview() SetHands(committed) end
                local function Commit(k)
                    committed = k
                    SetHands(k)
                    surface.PlaySound("player/weapon_draw_0" .. math.random(2, 5) .. ".wav")
                end

                local bar = vgui.Create("DPanel", body)
                bar:Dock(TOP)
                bar:DockMargin(0, ScreenScale(4), ScreenScale(4), 0)
                function bar:Paint() end

                local buttons = {}
                local Fill

                for _, tab in ipairs(shown) do
                    local b = S.Button(bar, tab.title)
                    b.Font = "ZME_Small"
                    function b:Check() return current == tab end
                    function b:DoClick()
                        if current == tab then return end
                        current = tab
                        surface.PlaySound("pwb2/weapons/iron.wav")
                        Fill()
                    end
                    buttons[#buttons + 1] = b
                end

                local tabH = ScreenScale(13)
                bar:SetTall(math.ceil(#buttons / 2) * (tabH + gap))
                function bar:PerformLayout(w)
                    local half = math.floor((w - gap) / 2)
                    for i, b in ipairs(buttons) do
                        local col = (i - 1) % 2
                        local row = math.floor((i - 1) / 2)
                        b:SetPos(col * (half + gap), row * (tabH + gap))
                        b:SetSize(half, tabH)
                    end
                end

                local caption = vgui.Create("DPanel", body)
                caption:Dock(TOP)
                caption:SetTall(ScreenScale(12))
                caption:DockMargin(0, ScreenScale(4), ScreenScale(4), 0)
                function caption:Paint(w, h)
                    if not current then return end
                    local count = #current.items
                    local text = string.upper(current.title) .. "  /  " .. count .. (current.grid and " SKINS" or " ITEMS")
                    draw.SimpleText(text, "ZME_Tiny", 0, h / 2, S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    surface.SetDrawColor(S.col.hair)
                    surface.DrawRect(0, h - 1, w, 1)
                end

                local scroll = S.Scroll(body)
                scroll:Dock(FILL)
                scroll:DockMargin(0, ScreenScale(3), 0, 0)

                local function Hover(btn, it)
                    function btn:OnCursorEntered() Preview(it.key) end
                    function btn:OnCursorExited() Unpreview() end
                    function btn:DoClick() Commit(it.key) end
                end

                local function Row(it)
                    local row = scroll:Add("DButton")
                    row:SetText("")
                    row:Dock(TOP)
                    row:SetTall(ScreenScale(13))
                    row:DockMargin(0, 0, ScreenScale(4), gap)
                    row.Hv = 0
                    function row:Paint(w, h)
                        self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 14)
                        local sel = committed == it.key
                        local off = self.Hv * inset
                        S.Plate(off, 0, w - inset, h, sel and S.col.ink or S.col.plate)
                        local c = S.col.accent
                        surface.SetDrawColor(c.r, c.g, c.b, 255 * math.max(self.Hv, sel and 1 or 0))
                        surface.DrawRect(off, 0, ScreenScale(2), h)
                        local tx = off + ScreenScale(8)
                        if self.FitW != w then
                            self.FitW = w
                            self.Shown = S.Fit(it.label, "ZME_Small", w - tx - ScreenScale(4))
                        end
                        draw.SimpleText(self.Shown, "ZME_Small", tx, h / 2, sel and S.col.plate or S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    end
                    Hover(row, it)
                end

                local function GlovePreview(parent, it)
                    local variant = Gloves.ByName[it.key]
                    if not variant then return end

                    local view = vgui.Create("DModelPanel", parent)
                    view:SetMouseInputEnabled(false)
                    view:SetModel(variant.model)
                    view:SetFOV(28)
                    view:SetAmbientLight(Color(90, 90, 90))

                    local ent = view.Entity
                    if not IsValid(ent) then return view end
                    Gloves.Dress(ent, variant)

                    function view:LayoutEntity(e)
                        if self.Framed then return end
                        e:SetupBones()
                        local bone = e:LookupBone("ValveBiped.Bip01_R_Hand")
                        local m = bone and e:GetBoneMatrix(bone)
                        if not m then return end
                        local ang = m:GetAngles()
                        local center = m:GetTranslation() + ang:Forward() * 3.5
                        self:SetLookAt(center)
                        self:SetCamPos(center + ang:Up() * 15 + ang:Forward() * 4)
                        self.Framed = true
                    end

                    return view
                end

                local function Grid(items)
                    local grid = scroll:Add("DPanel")
                    grid:Dock(TOP)
                    grid:DockMargin(0, 0, ScreenScale(4), 0)
                    function grid:Paint() end

                    local tileH = ScreenScale(46)
                    local textH = ScreenScale(13)
                    local tiles = {}
                    for _, it in ipairs(items) do
                        local tile = vgui.Create("DButton", grid)
                        tile:SetText("")
                        tile.Hv = 0
                        tile.View = GlovePreview(tile, it)
                        function tile:PerformLayout(w, h)
                            if not IsValid(self.View) then return end
                            self.View:SetPos(ScreenScale(4), ScreenScale(2))
                            self.View:SetSize(w - inset - S.Slope() * h - ScreenScale(6), h - textH - ScreenScale(2))
                        end
                        function tile:Paint(w, h)
                            self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 14)
                            local sel = committed == it.key
                            local off = self.Hv * inset
                            S.Plate(off, 0, w - inset, h, sel and S.col.ink or S.col.plate)
                            local c = S.col.accent
                            surface.SetDrawColor(c.r, c.g, c.b, 255 * math.max(self.Hv, sel and 1 or 0))
                            surface.DrawRect(off, 0, ScreenScale(2), h)
                            local tx = off + ScreenScale(7)
                            local ty = h - textH / 2
                            local num = string.format("%02d", it.index)
                            draw.SimpleText(num, "ZME_Tiny", tx, ty, sel and S.col.off or S.col.mute, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                            surface.SetFont("ZME_Tiny")
                            local lx = tx + surface.GetTextSize(num) + ScreenScale(4)
                            if self.FitW != w then
                                self.FitW = w
                                self.Shown = S.Fit(it.label, "ZME_Small", w - lx - inset - S.Slope() * textH - ScreenScale(2))
                            end
                            draw.SimpleText(self.Shown, "ZME_Small", lx, ty, sel and S.col.plate or S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        end
                        Hover(tile, it)
                        tiles[#tiles + 1] = tile
                    end

                    grid:SetTall(math.ceil(#tiles / 2) * (tileH + gap))
                    function grid:PerformLayout(w)
                        local half = math.floor((w - gap) / 2)
                        for i, tile in ipairs(tiles) do
                            local col = (i - 1) % 2
                            local row = math.floor((i - 1) / 2)
                            tile:SetPos(col * (half + gap), row * (tileH + gap))
                            tile:SetSize(half, tileH)
                        end
                    end
                end

                Fill = function()
                    scroll:Clear()
                    if not current then return end
                    if current.grid then
                        Grid(current.items)
                    else
                        for _, it in ipairs(current.items) do Row(it) end
                    end
                    scroll:InvalidateLayout()
                end

                Fill()
            end
        },
        {
            Name = "Facemap", Focus = "Face",
            Items = function()
                local out = {}
                local slots = APmodule.FacemapsSlots[APmodule.FacemapsModels[ModelOf(main.AppearanceTable).mdl]] or {}
                for k in SortedPairs(slots) do out[#out + 1] = {key = k, label = k} end
                return out
            end,
            Get = function() return main.AppearanceTable.AFacemap end,
            Set = function(k) main.AppearanceTable.AFacemap = k end
        },
        {
            Name = "Presets", Focus = "All",
            Build = function(_, body)
                local entry = S.Entry(body)
                entry:Dock(TOP)
                entry:SetTall(ScreenScale(12))
                entry:DockMargin(0, ScreenScale(4), ScreenScale(4), ScreenScale(3))
                entry:SetPlaceholderText("Preset name")

                local save = S.Button(body, "Save")
                save.Font = "ZME_Small"
                save:Dock(TOP)
                save:SetTall(ScreenScale(13))
                save:DockMargin(0, 0, ScreenScale(4), ScreenScale(6))

                local scroll = S.Scroll(body)
                scroll:Dock(FILL)

                local refresh
                refresh = function()
                    scroll:Clear()
                    for _, name in ipairs(GetPresetList()) do
                        local row = S.Button(scroll, name)
                        row.Font = "ZME_Small"
                        row:Dock(TOP)
                        row:SetTall(ScreenScale(13))
                        row:DockMargin(0, 0, ScreenScale(4), ScreenScale(1.5))

                        function row:DoClick()
                            local loaded = LoadPreset(name)
                            if not loaded then
                                surface.PlaySound("buttons/button10.wav")
                                Notify("Failed to load preset!", NOTIFY_ERROR)
                                return
                            end
                            main.AppearanceTable = loaded
                            main.NameEntry:SetText(loaded.AName or "")
                            entry:SetText(name)
                            surface.PlaySound("buttons/button14.wav")
                            Notify("Preset '" .. name .. "' loaded!", NOTIFY_GENERIC)
                        end

                        local del = vgui.Create("DButton", row)
                        del:SetText("")
                        del:Dock(RIGHT)
                        del:SetWide(ScreenScale(13))
                        function del:Paint(w, h)
                            draw.SimpleText("x", "ZME_Small", w / 2, h / 2, self:IsHovered() and S.col.accent or S.col.mute, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
                        function del:DoClick()
                            DeletePreset(name)
                            surface.PlaySound("buttons/button15.wav")
                            Notify("Preset deleted!", NOTIFY_HINT, 2)
                            refresh()
                        end
                    end
                end

                function save:DoClick()
                    local name = string.gsub(entry:GetValue(), "[^%w%s_-]", "")
                    if #name < 2 then
                        surface.PlaySound("buttons/button10.wav")
                        Notify("Enter a preset name (min 2 chars)", NOTIFY_ERROR)
                        return
                    end
                    SavePreset(name, main.AppearanceTable)
                    surface.PlaySound("buttons/button14.wav")
                    Notify("Preset '" .. name .. "' saved!", NOTIFY_GENERIC)
                    refresh()
                end

                refresh()
            end
        }
    }
end

function PANEL:SetAppearance(tAppearacne)
    self.AppearanceTable = tAppearacne
end

function PANEL:CallbackAppearance()
end

function PANEL:Init()
    self:SetAlpha(0)
    self.Host = self:GetParent()
    if IsValid(self.Host) and self.Host.SetCovered then self.Host:SetCovered(true) end
    timer.Simple(0, function()
        if IsValid(self) then self:Start() end
    end)
end

function PANEL:First()
end

function PANEL:Start()
    if self.Started then return end
    self.Started = true
    self:SetY(self:GetY() + self:GetTall())
    self:MoveTo(self:GetX(), self:GetY() - self:GetTall(), 0.35, 0, 0.2)
    self:AlphaTo(255, 0.2, 0.05)
    self:PostInit()
end

function PANEL:OnRemove()
    if IsValid(self.Host) and self.Host.SetCovered then self.Host:SetCovered(false) end
end

function PANEL:Paint(w, h)
    local S = hg.MenuStyle
    surface.SetDrawColor(S.col.veil)
    surface.DrawRect(0, 0, w, h)
    hg.DrawBlur(self, 5)
end

function PANEL:Select(def)
    local S = hg.MenuStyle
    if self.Restore then
        self.Restore()
        self.Restore = nil
    end

    self.Cat = def
    self.Focus = def.Focus
    self.Body:Clear()

    if def.Build then
        def.Build(self, self.Body)
        return
    end

    local items = def.Items()
    local list = {Committed = def.Get()}
    local icons = false
    for _, it in ipairs(items) do
        if it.model then icons = true break end
    end

    if not def.NoPreview then
        self.Restore = function() def.Set(list.Committed) end
    end

    local scroll = S.Scroll(self.Body)
    scroll:Dock(FILL)
    scroll:DockMargin(0, ScreenScale(4), 0, 0)

    local rowH = ScreenScale(icons and 22 or 13)
    local inset = ScreenScale(3)

    for _, it in ipairs(items) do
        local row = scroll:Add("DButton")
        row:SetText("")
        row:Dock(TOP)
        row:SetTall(rowH)
        row:DockMargin(0, 0, ScreenScale(4), ScreenScale(1.5))
        row.Hv = 0

        local icon
        if icons and it.data then icon = MakeIcon(row, it, function() return self.AppearanceTable end) end
        if it.desc then row:SetTooltip(it.desc) end

        function row:Paint(w, h)
            self.Hv = S.Ease(self.Hv, self:IsHovered() and 1 or 0, 14)
            local sel = list.Committed == it.key
            local off = self.Hv * inset
            S.Plate(off, 0, w - inset, h, sel and S.col.ink or S.col.plate)
            local c = S.col.accent
            surface.SetDrawColor(c.r, c.g, c.b, 255 * math.max(self.Hv, sel and 1 or 0))
            surface.DrawRect(off, 0, ScreenScale(2), h)

            local tx = off + ScreenScale(8)
            if icons then
                local s = h - ScreenScale(4)
                surface.SetDrawColor(S.col.icon)
                surface.DrawRect(tx, (h - s) / 2, s, s)
                if IsValid(icon) then
                    icon:SetPos(tx, (h - s) / 2)
                    icon:SetSize(s, s)
                end
                tx = tx + s + ScreenScale(6)
            end

            if self.FitW != w then
                self.FitW = w
                self.Shown = S.Fit(it.label, "ZME_Small", w - tx - ScreenScale(4))
            end
            draw.SimpleText(self.Shown, "ZME_Small", tx, h / 2, sel and S.col.plate or S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        if not def.NoPreview then
            function row:OnCursorEntered() def.Set(it.key) end
            function row:OnCursorExited() def.Set(list.Committed) end
        end

        function row:DoClick()
            list.Committed = it.key
            def.Set(it.key)
            surface.PlaySound(def.Foley and ("player/clothes_generic_foley_0" .. math.random(5) .. ".wav") or ("player/weapon_draw_0" .. math.random(2, 5) .. ".wav"))
        end

        if it.link then
            function row:DoRightClick() gui.OpenURL(it.link) end
        end
    end
end

function PANEL:PostInit()
    local main = self
    local S = hg.MenuStyle
    local W, H = ScrW(), ScrH()

    self:SetBorder(false)
    self:SetDraggable(false)
    self.Focus = "All"
    self.AppearanceTable = self.AppearanceTable or hg.Appearance.LoadAppearanceFile(hg.Appearance.SelectedAppearance:GetString()) or APmodule.GetRandomAppearance()

    local viewer = APmodule.CreateViewer(self, function() return main.AppearanceTable end, function() return main.Focus end)
    viewer:SetPos(0, 0)
    viewer:SetSize(W, H)
    self.viewer = viewer

    local pad = ScreenScale(10)
    local strip = S.shadow
    local sideW = math.floor(W * 0.2)

    local left = vgui.Create("DPanel", self)
    left:SetPos(0, 0)
    left:SetSize(sideW + strip, H)
    left:DockPadding(pad, pad, pad + strip, pad)
    function left:Paint(w, h)
        surface.SetDrawColor(S.col.panel)
        surface.DrawRect(0, 0, w - strip, h)
        surface.SetDrawColor(S.col.shade)
        surface.DrawRect(w - strip, 0, strip, h)
    end

    local right = vgui.Create("DPanel", self)
    right:SetPos(W - sideW - strip, 0)
    right:SetSize(sideW + strip, H)
    right:DockPadding(pad + strip, pad, pad, pad)
    function right:Paint(w, h)
        surface.SetDrawColor(S.col.panel)
        surface.DrawRect(strip, 0, w - strip, h)
        surface.SetDrawColor(S.col.shade)
        surface.DrawRect(0, 0, strip, h)
    end

    local title = vgui.Create("DPanel", left)
    title:Dock(TOP)
    title:SetTall(ScreenScale(24))
    function title:Paint(w, h)
        draw.SimpleText("APPEARANCE", "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))
    end

    local nameEntry = S.Entry(left)
    nameEntry:Dock(TOP)
    nameEntry:SetTall(ScreenScale(12))
    nameEntry:DockMargin(0, ScreenScale(8), 0, ScreenScale(10))
    nameEntry:SetPlaceholderText("Name")
    nameEntry:SetText(self.AppearanceTable.AName or "")
    function nameEntry:OnChange()
        main.AppearanceTable.AName = self:GetValue()
    end
    self.NameEntry = nameEntry

    local cats = BuildCats(self)
    for _, def in ipairs(cats) do
        local b = S.Button(left, def.Name)
        b.Font = "ZME_Small"
        b:Dock(TOP)
        b:SetTall(ScreenScale(13))
        b:DockMargin(0, 0, 0, ScreenScale(1.5))
        function b:Check() return main.Cat == def end
        function b:DoClick()
            main:Select(def)
            surface.PlaySound("pwb2/weapons/iron.wav")
        end
    end

    local back = S.Button(left, "Back")
    back.Font = "ZME_Small"
    back:Dock(BOTTOM)
    back:SetTall(ScreenScale(13))
    function back:DoClick()
        main:Close()
    end

    local apply = S.Button(left, "Apply")
    apply.Font = "ZME_Small"
    apply.Primary = true
    apply:Dock(BOTTOM)
    apply:SetTall(ScreenScale(13))
    apply:DockMargin(0, 0, 0, ScreenScale(1.5))
    function apply:DoClick()
        hg.Appearance.CreateAppearanceFile(hg.Appearance.SelectedAppearance:GetString(), main.AppearanceTable)
        net.Start("OnlyGet_Appearance")
            net.WriteTable(main.AppearanceTable)
        net.SendToServer()
        surface.PlaySound("pwb2/weapons/iron.wav")
    end

    local rotate = S.Button(left, "Rotate")
    rotate.Font = "ZME_Small"
    rotate:Dock(BOTTOM)
    rotate:SetTall(ScreenScale(13))
    rotate:DockMargin(0, 0, 0, ScreenScale(1.5))
    function rotate:Check() return viewer.Rotate end
    function rotate:DoClick()
        viewer.Rotate = not viewer.Rotate
        surface.PlaySound("pwb2/weapons/iron.wav")
    end

    local head = vgui.Create("DPanel", right)
    head:Dock(TOP)
    head:SetTall(ScreenScale(24))
    function head:Paint(w, h)
        draw.SimpleText(string.upper(main.Cat and main.Cat.Name or ""), "ZME_Title", 0, h - ScreenScale(5), S.col.ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        surface.SetDrawColor(S.col.accent)
        surface.DrawRect(0, h - ScreenScale(2), ScreenScale(22), ScreenScale(1.2))
    end

    local body = vgui.Create("DPanel", right)
    body:Dock(FILL)
    function body:Paint() end
    self.Body = body

    self:Select(cats[1])
    self:CallbackAppearance()
end

function PANEL:Close()
    if self.Closing then return end
    self.Closing = true
    if self.Restore then
        self.Restore()
        self.Restore = nil
    end
    self:AlphaTo(0, 0.12, 0, function()
        if IsValid(self) then self:Remove() end
    end)
end

vgui.Register("HG_AppearanceMenu", PANEL, "ZFrame")

concommand.Add("hg_appearance_menu", function()
    print("use esc menu")
end)

function hg.CreateApperanceMenu(ParentPanel)
    if hg.Appearance.PrecacheModels then
        hg.Appearance.PrecacheModels()
    end

    hg.PointShop:SendNET("SendPointShopVars", nil, function(data)
        if IsValid(zpan) then
            zpan:Close()
        end
        zpan = vgui.Create("HG_AppearanceMenu", ParentPanel)
        zpan:SetSize(ParentPanel:GetWide(), ParentPanel:GetTall())
        zpan:SetPos(0, 0)
    end)
end
