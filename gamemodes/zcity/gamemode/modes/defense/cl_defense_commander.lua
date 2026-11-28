-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\defense\\cl_defense_commander.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local COMMANDER_UI = {
    BACKGROUND_COLOR = Color(0, 0, 0, 180),
    PRIMARY_COLOR = Color(180, 40, 40), 
    SECONDARY_COLOR = Color(40, 40, 40),
    TEXT_COLOR = Color(255, 255, 255),
    HOVER_COLOR = Color(200, 60, 60), 
    UNAVAILABLE_COLOR = Color(100, 100, 100),
    PANEL_WIDTH = 900,
    PANEL_HEIGHT = 650
}

local iconCache = {}


local iconExtensions = {".vmt", ".png", ".jpg", ".vtf", ""}

local function GetItemIcon(entityName, customIcon)
    if iconCache[entityName] then
        return iconCache[entityName]
    end
    
    local icon = nil
    

    if customIcon then
        for _, ext in ipairs(iconExtensions) do
            local fullPath = "materials/" .. customIcon .. ext
            if file.Exists(fullPath, "GAME") then
                if ext == ".png" then
                    icon = Material(customIcon .. ext, "smooth mips")
                else
                    icon = Material(customIcon)
                end
                break
            end
        end
        
        if not icon and not string.find(customIcon, "materials/") then
            if not string.find(customIcon, "vgui/") then
                local vguiPath = "vgui/entities/" .. customIcon
                for _, ext in ipairs(iconExtensions) do
                    if file.Exists("materials/" .. vguiPath .. ext, "GAME") then
                        icon = Material(vguiPath)
                        break
                    end
                end
            end
        end
    end
    
  
    if not icon or icon:IsError() then
        if weapons.Get(entityName) then
            local weaponData = weapons.Get(entityName)
            if weaponData.IconTexture then
                for _, ext in ipairs(iconExtensions) do
                    if file.Exists("materials/" .. weaponData.IconTexture .. ext, "GAME") then
                        if ext == ".png" then
                            icon = Material(weaponData.IconTexture .. ext, "smooth mips")
                        else
                            icon = Material(weaponData.IconTexture)
                        end
                        break
                    end
                end
            elseif weaponData.WepSelectIcon then
                if type(weaponData.WepSelectIcon) == "number" then
                    icon = Material("vgui/entities/weapon_pistol")
                else
                    icon = weaponData.WepSelectIcon
                end
            end
        elseif scripted_ents.Get(entityName) then
            local entTable = scripted_ents.Get(entityName)
            if entTable.IconTexture then
                for _, ext in ipairs(iconExtensions) do
                    if file.Exists("materials/" .. entTable.IconTexture .. ext, "GAME") then
                        if ext == ".png" then
                            icon = Material(entTable.IconTexture .. ext, "smooth mips")
                        else
                            icon = Material(entTable.IconTexture)
                        end
                        break
                    end
                end
            end
        end
    end
    
    if not icon or icon:IsError() then
        if string.find(entityName, "weapon_") then
            if string.find(entityName, "grenade") or string.find(entityName, "explosive") then
                for _, ext in ipairs(iconExtensions) do
                    if file.Exists("materials/vgui/entities/weapon_frag" .. ext, "GAME") then
                        icon = Material("vgui/entities/weapon_frag" .. (ext == ".png" and ext or ""))
                        break
                    end
                end
                if not icon or icon:IsError() then
                    icon = Material("vgui/entities/weapon_frag")
                end
            else
                for _, ext in ipairs(iconExtensions) do
                    if file.Exists("materials/vgui/entities/weapon_pistol" .. ext, "GAME") then
                        icon = Material("vgui/entities/weapon_pistol" .. (ext == ".png" and ext or ""))
                        break
                    end
                end
                if not icon or icon:IsError() then
                    icon = Material("vgui/entities/weapon_pistol")
                end
            end
        elseif string.find(entityName, "ent_armor_") then
            for _, ext in ipairs(iconExtensions) do
                if file.Exists("materials/vgui/entities/item_item_crate" .. ext, "GAME") then
                    icon = Material("vgui/entities/item_item_crate" .. (ext == ".png" and ext or ""))
                    break
                end
            end
            if not icon or icon:IsError() then
                icon = Material("vgui/entities/item_item_crate")
            end
        elseif string.find(entityName, "ent_ammo_") then
            for _, ext in ipairs(iconExtensions) do
                if file.Exists("materials/vgui/entities/item_ammo_pistol" .. ext, "GAME") then
                    icon = Material("vgui/entities/item_ammo_pistol" .. (ext == ".png" and ext or ""))
                    break
                end
            end
            if not icon or icon:IsError() then
                icon = Material("vgui/entities/item_ammo_pistol")
            end
        elseif entityName == "player_reinforcements" then
            icon = Material("icon16/user_add.png", "smooth mips")
        elseif entityName == "support_team" then
            icon = Material("icon16/group.png", "smooth mips")
        else
            icon = Material("vgui/entities/item_item_crate")
        end
    end
    
    if not icon or icon:IsError() then
        icon = Material("icon16/box.png", "smooth mips")
    end
    
    iconCache[entityName] = icon
    return icon
end


local commanderMenu = nil
local currentCart = {}
local availableItems = {}
local UpdateCartDisplay


local function CalculateCartCost()
    local totalCost = 0
    for _, item in pairs(currentCart) do
        totalCost = totalCost + (item.price * (item.quantity or 1))
    end
    return totalCost
end


function CreateCommanderMenu()
    if IsValid(commanderMenu) then
        commanderMenu:Remove()
        commanderMenu = nil
    end

    local UI = hg.InvUI
    local C = UI.Col
    local ply = LocalPlayer()
    local points = ply:GetNWInt("CommanderPoints", 0)

    local frame = vgui.Create("ZFrame")
    commanderMenu = frame

    local w, h = ScrW() * 0.62, ScrH() * 0.8
    local pad = ScreenScaleH(10)
    local head = ScreenScaleH(26)
    local footerH = ScreenScaleH(64)
    local gap = ScreenScaleH(6)

    frame:SetSize(w, h)
    frame:Center()
    frame:SetTitle("")
    frame:SetDraggable(true)
    frame:ShowCloseButton(false)
    frame:MakePopup()

    function frame:Paint(pw, ph)
        UI.DrawBox(0, 0, pw, ph, self)
        UI.DrawHeader(pad, pad, head, "SUPPLY REQUISITION", "COMMANDER  ·  " .. points .. " PTS", pw - pad * 2 - ScreenScaleH(24))
    end

    frame.OnRemove = function()
        commanderMenu = nil
    end

    UI.CreateCloseButton(frame, w - pad - ScreenScaleH(11), pad + ScreenScaleH(2), ScreenScaleH(11), function()
        frame:Close()
    end)

    local contentX, contentY = pad, head + pad
    local contentW, contentH = w - pad * 2, h - contentY - pad
    local catW = contentW * 0.2

    local categoryPanel = vgui.Create("DScrollPanel", frame)
    categoryPanel:SetPos(contentX, contentY)
    categoryPanel:SetSize(catW, contentH)
    UI.StyleScroll(categoryPanel)

    local itemsPanel = vgui.Create("DScrollPanel", frame)
    itemsPanel:SetPos(contentX + catW + gap, contentY)
    itemsPanel:SetSize(contentW - catW - gap, contentH - footerH - gap)
    UI.StyleScroll(itemsPanel)

    local cartPanel = vgui.Create("DPanel", frame)
    cartPanel:SetPos(contentX + catW + gap, contentY + contentH - footerH)
    cartPanel:SetSize(contentW - catW - gap, footerH)
    cartPanel.Paint = function(self, pw, ph)
        UI.DrawTile(pw, ph, 0)

        draw.SimpleText("YOUR ORDER", "HGInv_Item", ScreenScaleH(6), ScreenScaleH(8), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local cost = CalculateCartCost()
        local costCol = cost > points and Color(255, 90, 90) or C.muted
        draw.SimpleText("TOTAL  " .. cost .. " PTS", "HGInv_Tag", pw - ScreenScaleH(6), ScreenScaleH(9), costCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    local cartScroll = vgui.Create("DScrollPanel", cartPanel)
    cartScroll:SetPos(ScreenScaleH(5), ScreenScaleH(16))
    cartScroll:SetSize(cartPanel:GetWide() - ScreenScaleH(10) - ScreenScaleH(76), cartPanel:GetTall() - ScreenScaleH(20))
    UI.StyleScroll(cartScroll)

    local orderButton = vgui.Create("DButton", cartPanel)
    orderButton:SetText("")
    orderButton:SetSize(ScreenScaleH(70), ScreenScaleH(18))
    orderButton:SetPos(cartPanel:GetWide() - ScreenScaleH(75), cartPanel:GetTall() - ScreenScaleH(23))
    orderButton.Paint = function(self, pw, ph)
        local cost = CalculateCartCost()
        local enabled = #currentCart > 0 and cost <= points
        self.hover = Lerp(FrameTime() * 14, self.hover or 0, (self:IsHovered() and enabled) and 1 or 0)

        UI.DrawTile(pw, ph, self.hover)

        local col = Color(0, 0, 0)
        UI.LerpCol(col, self.hover, enabled and C.text or C.muted, C.onAccent)
        draw.SimpleText("PLACE ORDER", "HGInv_Tag", pw / 2, ph / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    orderButton.DoClick = function()
        if #currentCart == 0 then return end

        local totalCost = CalculateCartCost()
        if totalCost > points then
            chat.AddText(COMMANDER_UI.PRIMARY_COLOR, "Not enough supply points!")
            surface.PlaySound("buttons/button10.wav")
            return
        end

        net.Start("defense_commander_purchase")
        net.WriteTable(currentCart)
        net.SendToServer()

        currentCart = {}
        UpdateCartDisplay()

        surface.PlaySound("items/ammocrate_open.wav")
        frame:Close()
    end

    local function AddToCart(item)
        if item.price > points then
            chat.AddText(COMMANDER_UI.PRIMARY_COLOR, "Not enough supply points for this item!")
            surface.PlaySound("buttons/button10.wav")
            return
        end

        for _, cartItem in ipairs(currentCart) do
            if cartItem.entity == item.entity then
                cartItem.quantity = (cartItem.quantity or 1) + 1
                UpdateCartDisplay()
                surface.PlaySound("ui/buttonclick.wav")
                return
            end
        end

        table.insert(currentCart, {
            name = item.name,
            entity = item.entity,
            price = item.price,
            quantity = 1,
            special = item.special,
            icon = item.icon
        })

        UpdateCartDisplay()
        surface.PlaySound("ui/buttonclick.wav")
    end

    local function PopulateItems(category)
        itemsPanel:Clear()

        if not availableItems[category] then return end

        for _, item in ipairs(availableItems[category]) do
            local entry = item

            local row = vgui.Create("DButton", itemsPanel)
            row:SetText("")
            row:SetTall(ScreenScaleH(34))
            row:Dock(TOP)
            row:DockMargin(0, 0, 0, ScreenScaleH(4))
            row.item = entry

            local textCol = Color(0, 0, 0)
            local subCol = Color(0, 0, 0)
            local priceCol = Color(0, 0, 0)

            function row:Paint(pw, ph)
                self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
                UI.DrawTile(pw, ph, self.hover)

                UI.LerpCol(textCol, self.hover, C.text, C.onAccent)
                UI.LerpCol(subCol, self.hover, C.muted, C.onAccent)
                UI.LerpCol(priceCol, self.hover, entry.price > points and Color(255, 120, 120) or C.text, C.onAccent)

                local p = ScreenScaleH(6)
                local iconSize = ph - p * 2

                local iconMat = GetItemIcon(entry.entity, entry.icon)
                if iconMat and type(iconMat) ~= "number" then
                    surface.SetDrawColor(255, 255, 255, 255)
                    surface.SetMaterial(iconMat)
                    surface.DrawTexturedRect(p, p, iconSize, iconSize)
                end

                local tx = p + iconSize + ScreenScaleH(6)
                local textW = pw - tx - ScreenScaleH(90)
                draw.SimpleText(UI.FitText(entry.name, "HGInv_Item", textW), "HGInv_Item", tx, ph * 0.33, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(UI.FitText(entry.desc or "", "HGInv_Tag", textW), "HGInv_Tag", tx, ph * 0.72, subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                draw.SimpleText(entry.price .. " PTS", "HGInv_Item", pw - p, ph * 0.33, priceCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                draw.SimpleText("CLICK TO ADD", "HGInv_Tag", pw - p, ph * 0.72, subCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end

            row.DoClick = function()
                AddToCart(entry)
            end
        end
    end

    UpdateCartDisplay = function()
        cartScroll:Clear()

        for index, item in ipairs(currentCart) do
            local cartIndex = index
            local cartItem = item

            local row = vgui.Create("DPanel", cartScroll)
            row:SetTall(ScreenScaleH(14))
            row:Dock(TOP)
            row:DockMargin(0, 0, 0, ScreenScaleH(2))

            local removeBtn = vgui.Create("DButton", row)
            removeBtn:SetText("X")
            removeBtn:SetFont("HGInv_Tag")
            removeBtn:SetTextColor(C.text)
            removeBtn.Paint = function(self, pw, ph)
                surface.SetDrawColor((self:IsHovered() and Color(200, 60, 60) or C.tileBorder))
                surface.DrawRect(0, 0, pw, ph)
            end
            removeBtn.DoClick = function()
                table.remove(currentCart, cartIndex)
                UpdateCartDisplay()
                surface.PlaySound("ui/buttonclickrelease.wav")
            end

            local minusBtn = vgui.Create("DButton", row)
            minusBtn:SetText("-")
            minusBtn:SetFont("HGInv_Tag")
            minusBtn:SetTextColor(C.text)
            minusBtn.Paint = function(self, pw, ph)
                surface.SetDrawColor((self:IsHovered() and C.accent or C.tileBorder))
                surface.DrawRect(0, 0, pw, ph)
            end
            minusBtn.DoClick = function()
                cartItem.quantity = math.max(1, (cartItem.quantity or 1) - 1)
                UpdateCartDisplay()
                surface.PlaySound("ui/buttonclick.wav")
            end

            local plusBtn = vgui.Create("DButton", row)
            plusBtn:SetText("+")
            plusBtn:SetFont("HGInv_Tag")
            plusBtn:SetTextColor(C.text)
            plusBtn.Paint = function(self, pw, ph)
                surface.SetDrawColor((self:IsHovered() and C.accent or C.tileBorder))
                surface.DrawRect(0, 0, pw, ph)
            end
            plusBtn.DoClick = function()
                local cost = CalculateCartCost()
                if cost + cartItem.price > points then
                    chat.AddText(COMMANDER_UI.PRIMARY_COLOR, "Not enough supply points!")
                    surface.PlaySound("buttons/button10.wav")
                    return
                end
                cartItem.quantity = (cartItem.quantity or 1) + 1
                UpdateCartDisplay()
                surface.PlaySound("ui/buttonclick.wav")
            end

            row.Paint = function(self, pw, ph)
                UI.DrawTile(pw, ph, 0)

                local p = ScreenScaleH(4)
                local btnW = ScreenScaleH(9)
                local right = btnW * 3 + ScreenScaleH(10)

                draw.SimpleText(UI.FitText(cartItem.name, "HGInv_Tag", pw - right - p * 2), "HGInv_Tag", p, ph * 0.5, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText("x" .. (cartItem.quantity or 1) .. "  ·  " .. (cartItem.price * (cartItem.quantity or 1)) .. " PTS", "HGInv_Tag", pw - right, ph * 0.5, C.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end

            function row:PerformLayout(pw, ph)
                local btnW = ScreenScaleH(9)
                local btnY = (ph - btnW) / 2
                minusBtn:SetSize(btnW, btnW)
                minusBtn:SetPos(pw - btnW * 3 - ScreenScaleH(4), btnY)
                plusBtn:SetSize(btnW, btnW)
                plusBtn:SetPos(pw - btnW * 2, btnY)
                removeBtn:SetSize(btnW, btnW)
                removeBtn:SetPos(pw - btnW, btnY)
            end
        end
    end

    local categoryButtons = {}

    local function SetCategory(category)
        for cat, btn in pairs(categoryButtons) do
            btn.selected = (cat == category)
        end
        PopulateItems(category)
    end

    for category, _ in pairs(availableItems) do
        local catName = category

        local btn = vgui.Create("DButton", categoryPanel)
        btn:SetText("")
        btn:SetTall(ScreenScaleH(18))
        btn:Dock(TOP)
        btn:DockMargin(0, 0, 0, ScreenScaleH(3))
        btn.category = catName

        local textCol = Color(0, 0, 0)

        function btn:Paint(pw, ph)
            self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
            UI.DrawTile(pw, ph, self.hover)

            if self.selected then
                surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, 255)
                surface.DrawRect(0, 0, ScreenScaleH(2), ph)
            end

            UI.LerpCol(textCol, self.hover, self.selected and C.text or C.muted, C.onAccent)
            draw.SimpleText(catName, "HGInv_Tag", ScreenScaleH(7), ph * 0.5, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        btn.DoClick = function()
            SetCategory(catName)
            surface.PlaySound("ui/buttonclick.wav")
        end

        categoryButtons[catName] = btn
    end

    local firstCategory
    for category, _ in pairs(availableItems) do
        firstCategory = category
        break
    end

    if firstCategory then
        SetCategory(firstCategory)
    end

    UpdateCartDisplay()
end

net.Receive("defense_commander_menu", function()
    availableItems = net.ReadTable()
    CreateCommanderMenu()
end)


net.Receive("defense_commander_notification", function()
    local message = net.ReadString()
    local pointChange = net.ReadInt(16)
    
    local color = Color(255, 255, 255)
    if pointChange > 0 then
        color = Color(50, 255, 50)
    elseif pointChange < 0 then
        color = Color(255, 50, 50)
    end
    
    chat.AddText(color, message)
    
    if pointChange ~= 0 then
        surface.PlaySound("items/ammo_pickup.wav")
    end
end)


hook.Add("radialOptions", "CommanderSupplyMenu", function()
    local ply = LocalPlayer()
    
    if ply:GetNWString("PlayerRole") == "Commander" and ply:Alive() then
        local points = ply:GetNWInt("CommanderPoints", 0)
        local tbl = {
            function()
                net.Start("defense_commander_menu")
                net.SendToServer()
            end,
            "Order Supplies (" .. points .. " pts)"
        }
        hg.radialOptions[#hg.radialOptions + 1] = tbl
    end
end)


local COMMANDER_HINT = {
    active = false,
    alpha = 0,
    startTime = 0,
    typewriterText = "",
    typewriterIndex = 0,
    typewriterSpeed = 0.025, 
    nextTypewriterTime = 0,
    iconPos = Vector(0, 0, 0),
    targetIconPos = Vector(0, 0, 0),
    text = [[As a Commander, you are responsible for supporting your team!  
    
Use the Q-menu to order equipment and support for your soldiers.

You get supply points after each wave. Use them wisely!

Your team relies on your leadership and tactical decisions!]]
}


if file.Exists("materials/hint/info.png", "GAME") then
    COMMANDER_HINT.iconMaterial = Material("hint/info.png", "noclamp smooth")
else

    COMMANDER_HINT.iconMaterial = Material("icon16/information.png")
end


function CheckAndShowCommanderHint()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    
    if ply:GetNWString("PlayerRole") == "Commander" and ply:Alive() then
        if not COMMANDER_HINT.shownThisRound then
            ShowCommanderHint()
            COMMANDER_HINT.shownThisRound = true
            --print("[DEFENSE] Showing commander hint")
        end
    end
end


local function ShowCommanderHint()
    COMMANDER_HINT.active = true
    COMMANDER_HINT.alpha = 0
    COMMANDER_HINT.startTime = CurTime()
    COMMANDER_HINT.typewriterText = ""
    COMMANDER_HINT.typewriterIndex = 0
    COMMANDER_HINT.nextTypewriterTime = CurTime()
    
    COMMANDER_HINT.iconPos = Vector(-50, ScrH() * 0.3, 0)
    

    COMMANDER_HINT.targetIconPos = Vector(0, 0, 0) 
    
    COMMANDER_HINT.endTime = nil

    surface.PlaySound("buttons/button24.wav")
    --print("[DEFENSE] Commander hint activated")
end


local function DrawCommanderHint()
    if not COMMANDER_HINT.active then return end
    
    local currentTime = CurTime()
    

    local panelWidth = ScrW() * 0.35  
    local panelHeight = ScrH() * 0.25  
    local panelX = ScrW() * 0.5 - panelWidth * 0.5
    local panelY = ScrH() * 0.15 
    

    if COMMANDER_HINT.targetIconPos.x == 0 then
        COMMANDER_HINT.targetIconPos = Vector(panelX + panelWidth - ScreenScaleH(18), panelY + ScreenScaleH(16), 0)
    end
    

    local fadeInTime = 0.8
    if currentTime - COMMANDER_HINT.startTime < fadeInTime then
        COMMANDER_HINT.alpha = math.Clamp((currentTime - COMMANDER_HINT.startTime) / fadeInTime, 0, 1) * 230
    else
        COMMANDER_HINT.alpha = 230
    end
    

    if COMMANDER_HINT.endTime and currentTime > COMMANDER_HINT.endTime then
        local fadeOutProgress = (currentTime - COMMANDER_HINT.endTime) / 1.5
        COMMANDER_HINT.alpha = 230 * (1 - fadeOutProgress)
        
        if fadeOutProgress >= 1 then
            COMMANDER_HINT.active = false
            return
        end
    end
    

    local UI = hg.InvUI
    local C = UI.Col
    local a = COMMANDER_HINT.alpha / 255

    surface.SetDrawColor(C.bg.r, C.bg.g, C.bg.b, C.bg.a * a)
    surface.DrawRect(panelX, panelY, panelWidth, panelHeight)

    surface.SetDrawColor(C.border.r, C.border.g, C.border.b, C.border.a * a)
    surface.DrawOutlinedRect(panelX, panelY, panelWidth, panelHeight, 1)

    surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, C.accent.a * a)
    surface.DrawRect(panelX, panelY, ScreenScaleH(2), panelHeight)

    local pad = ScreenScaleH(9)
    draw.SimpleText("COMMANDER DIRECTIVE", "HGInv_Sub", panelX + pad, panelY + pad, Color(C.muted.r, C.muted.g, C.muted.b, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    surface.SetDrawColor(C.line.r, C.line.g, C.line.b, C.line.a * a)
    surface.DrawRect(panelX + pad, panelY + ScreenScaleH(19), panelWidth - pad * 2, 1)

    local iconAnimSpeed = 0.1
    COMMANDER_HINT.iconPos.x = Lerp(iconAnimSpeed, COMMANDER_HINT.iconPos.x, COMMANDER_HINT.targetIconPos.x)
    COMMANDER_HINT.iconPos.y = Lerp(iconAnimSpeed, COMMANDER_HINT.iconPos.y, COMMANDER_HINT.targetIconPos.y)
    

    local iconSize = ScreenScaleH(20)
    local iconAlpha = math.min(COMMANDER_HINT.alpha, 255)
    surface.SetDrawColor(255, 255, 255, iconAlpha)
    surface.SetMaterial(COMMANDER_HINT.iconMaterial)
    surface.DrawTexturedRect(COMMANDER_HINT.iconPos.x - iconSize/2, COMMANDER_HINT.iconPos.y - iconSize/2, iconSize, iconSize)
    

    if COMMANDER_HINT.typewriterIndex < string.len(COMMANDER_HINT.text) and currentTime >= COMMANDER_HINT.nextTypewriterTime then
        COMMANDER_HINT.typewriterIndex = COMMANDER_HINT.typewriterIndex + 1
        COMMANDER_HINT.typewriterText = string.sub(COMMANDER_HINT.text, 1, COMMANDER_HINT.typewriterIndex)
        COMMANDER_HINT.nextTypewriterTime = currentTime + COMMANDER_HINT.typewriterSpeed
        

        if math.random(1, 3) == 1 then 
            surface.PlaySound("ui/buttonclick.wav")
        end
    end
    
    if COMMANDER_HINT.typewriterIndex == string.len(COMMANDER_HINT.text) and not COMMANDER_HINT.endTime then
        COMMANDER_HINT.endTime = currentTime + 5 
    end
    

    draw.DrawText(COMMANDER_HINT.typewriterText, "HGInv_Item", panelX + pad, panelY + ScreenScaleH(26),
                 Color(C.text.r, C.text.g, C.text.b, COMMANDER_HINT.alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end


hook.Add("HUDPaint", "DrawCommanderHint", DrawCommanderHint)


hook.Add("OnEntityCreated", "CheckCommanderForHint", function(ent)
    if not IsValid(ent) then return end
    if not ent:IsPlayer() then return end
    
    timer.Simple(1, function()
        if not IsValid(ent) then return end
        if ent ~= LocalPlayer() then return end
        
        if ent:GetNWString("PlayerRole") == "Commander" and ent:Alive() then
            if not COMMANDER_HINT.shownThisRound then
                ShowCommanderHint()
                COMMANDER_HINT.shownThisRound = true
            end
        end
    end)
end)

hook.Add("InitPostEntity", "ResetCommanderHintFlag", function()
    COMMANDER_HINT.shownThisRound = false
end)

net.Receive("npc_defense_start", function()
    COMMANDER_HINT.shownThisRound = false
end)


hook.Add("OnPlayerSpawn", "CheckPlayerCommanderRole", function(ply)
    if not IsValid(ply) then return end
    if ply ~= LocalPlayer() then return end
    
    timer.Simple(1, function()
        if not IsValid(ply) then return end
        if ply:GetNWString("PlayerRole") == "Commander" and ply:Alive() then
            if not COMMANDER_HINT.shownThisRound then
                ShowCommanderHint()
                COMMANDER_HINT.shownThisRound = true
            end
        end
    end)
end)

hook.Add("InitPostEntity", "InitCommanderHint", function()
    COMMANDER_HINT.shownThisRound = false
    timer.Simple(2, CheckAndShowCommanderHint)
end)


hook.Add("HUDPaint", "CheckForCommanderStatus", function()
    if not COMMANDER_HINT.haveCheckedInitially then
        timer.Simple(5, function()
            CheckAndShowCommanderHint()
            COMMANDER_HINT.haveCheckedInitially = true
        end)
    end
end)


timer.Create("CommanderHintChecker", 1, 0, function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    

    if ply:GetNWString("PlayerRole") == "Commander" and ply:Alive() and not COMMANDER_HINT.shownThisRound then
        ShowCommanderHint()
        COMMANDER_HINT.shownThisRound = true
        print("[DEFENSE] Commander hint triggered by timer")
    end
end)


net.Receive("npc_defense_start", function()
    COMMANDER_HINT.shownThisRound = false
    timer.Simple(2, CheckAndShowCommanderHint)
    print("[DEFENSE] Reset hint status on defense start")
end)

net.Receive("npc_defense_prepphase", function()
    timer.Simple(1, CheckAndShowCommanderHint)
    print("[DEFENSE] Checking hint on prep phase")
end)


hook.Add("OnLocalPlayerRoleChanged", "CheckCommanderRoleChange", function(oldRole, newRole)
    if newRole == "Commander" and not COMMANDER_HINT.shownThisRound then
        ShowCommanderHint()
        COMMANDER_HINT.shownThisRound = true
        --print("[DEFENSE] Commander hint triggered by role change")
    end
end)


concommand.Add("defense_show_hint", function()
    ShowCommanderHint()
    --print("[DEFENSE] Commander hint triggered by console command")
end)
