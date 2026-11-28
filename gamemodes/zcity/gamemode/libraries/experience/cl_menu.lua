-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\experience\\cl_menu.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--
zb = zb or {}

zb.Experience = zb.Experience or {}


local EXP = zb.Experience

EXP.OpenedMenu = EXP.OpenedMenu or nil

--local function BG()
--    
--end
local gradient_u = Material("vgui/gradient-u")

local blurMat = Material("pp/blurscreen")
local Dynamic = 0

BlurBackground = hg.DrawBlur

local function PaintFrame(self,w,h)
	BlurBackground(self)
    surface.SetDrawColor(30, 30, 30, 155)
    surface.SetMaterial(gradient_u)
    surface.DrawTexturedRect( 0, 0, w, h )

	surface.SetDrawColor(255, 255, 255, 90)
    surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )
end

function EXP.Menu( ply )
    if IsValid(EXP.OpenedMenu) then
        EXP.OpenedMenu:Remove()
        EXP.OpenedMenu = nil
    end

    EXP.OpenedMenu = vgui.Create( "ZFrame" )
    EXP.OpenedMenu:SetSize( ScrW()*0.2, ScrH()*0.5 )
    EXP.OpenedMenu:Center()
    EXP.OpenedMenu:MakePopup()
    EXP.OpenedMenu:SetTitle("Medal")

    EXP.OpenedMenu.Medal = vgui.Create( "ZB_ExpPanel", EXP.OpenedMenu )
    local ExpPanel = EXP.OpenedMenu.Medal
    ExpPanel:Dock( FILL )
    ExpPanel:SetPlayer( ply )

    function EXP.OpenedMenu:Paint( w,h )
        PaintFrame(self,w,h)
    end
end

function EXP.OpenMenu( ply )
    net.Start("zb_xp_get")
        net.WriteEntity( ply )
    net.SendToServer()
end

EXP.OpenedAccount = EXP.OpenedAccount or nil

net.Receive("zb_xp_get",function()
    local ply = net.ReadEntity()
    ply.skill = net.ReadFloat()
    ply.exp = net.ReadInt(19)
end)

function EXP.AccountMenu( ply )
    if not IsValid( ply ) then return end

    if IsValid(EXP.OpenedAccount) then
        EXP.OpenedAccount:Remove()
        EXP.OpenedAccount = nil
    end

    local frame = vgui.Create( "ZB_AccountFrame" )
    EXP.OpenedAccount = frame

    frame:SetSize( ScreenScaleH(300), ScreenScaleH(215) )
    frame:Center()
    frame:MakePopup()
    frame:SetTitle( "" )
    frame:SetPlayer( ply )

    function frame:OnKeyCodePressed( key )
        if key == KEY_ESCAPE then self:Close() end
    end

    function frame:Think()
        if input.IsKeyDown( KEY_ESCAPE ) then
            gui.HideGameUI()
            self:Close()
        end
    end
end