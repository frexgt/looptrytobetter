-- "addons\\loop\\gamemodes\\zcity\\gamemode\\libraries\\rtv\\derma\\cl_derma_menu.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--
local PANEL = {}

local blurMat = Material("pp/blurscreen")
local Dynamic = 0

BlurBackground = hg.DrawBlur

function PANEL:Paint( w, h )

    local text = "Time to Rock The Vote"

	BlurBackground(self)

	surface.SetFont( "ZB_InterfaceMediumLarge" )
	surface.SetTextColor( color_white )
	local lengthX, lengthY = surface.GetTextSize( text )
	surface.SetTextPos( w / 2 - lengthX/2,20 )
	surface.DrawText( text )

	surface.SetDrawColor(255, 255, 255, 90)
    surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )

end

vgui.Register( "ZB_RTVMenu", PANEL, "ZFrame")