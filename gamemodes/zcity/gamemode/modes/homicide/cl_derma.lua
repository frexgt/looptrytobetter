-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\homicide\\cl_derma.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local function set_role(role, mode)
	if mode == "soe" then
		RunConsoleCommand(MODE.ConVarName_SubRole_Traitor_SOE, role)
	else
		RunConsoleCommand(MODE.ConVarName_SubRole_Traitor, role)
	end
end

local function get_role(mode)
	if mode == "soe" then return MODE.ConVar_SubRole_Traitor_SOE:GetString() end
	return MODE.ConVar_SubRole_Traitor:GetString()
end

local function CreateFonts()
	surface.CreateFont("ZB_RoleTitle", {font = "ITC Garamond Book", size = ScreenScaleH(28), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RoleRow", {font = "Manrope", size = ScreenScaleH(9), weight = 700, extended = true, antialias = true})
	surface.CreateFont("ZB_RoleText", {font = "Manrope", size = ScreenScaleH(8), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_RoleTag", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "ZB_RolePanelFonts", CreateFonts)

--\\SubRole row
local PANEL = {}

function PANEL:Construct()
	self:SetText("")
	self:Dock(TOP)
	self:SetTall(ScreenScaleH(20))
	self:DockMargin(0, 0, ScreenScaleH(4), ScreenScaleH(2))
	self.TextCol = Color(0, 0, 0)
	self.SubCol = Color(0, 0, 0)
end

function PANEL:Paint(w, h)
	local UI = hg.InvUI
	local C = UI.Col
	local selected = get_role(self.Mode) == self.Role

	self.hover = Lerp(FrameTime() * 14, self.hover or 0, (self:IsHovered() or selected) and 1 or 0)
	UI.DrawTile(w, h, self.hover, false)
	UI.LerpCol(self.TextCol, self.hover, C.text, C.onAccent)
	UI.LerpCol(self.SubCol, self.hover, C.muted, C.onAccent)

	local p = ScreenScaleH(6)
	local right = w - p
	local locked = not MODE.IsSubRoleUnlocked(LocalPlayer(), self.Role)
	if locked then
		draw.SimpleText("LOCKED", "ZB_RoleTag", right, h / 2, self.SubCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		right = right - ScreenScaleH(40)
	elseif selected then
		draw.SimpleText("SELECTED", "ZB_RoleTag", right, h / 2, self.SubCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		right = right - ScreenScaleH(40)
	end
	draw.SimpleText(UI.FitText(self.Title, "ZB_RoleRow", right - p), "ZB_RoleRow", p, h / 2, locked and self.SubCol or self.TextCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:DoClick()
	if not MODE.IsSubRoleUnlocked(LocalPlayer(), self.Role) then
		surface.PlaySound("buttons/button10.wav")
		local info = MODE.SubRoles[self.Role]
		chat.AddText(Color(255, 120, 120), "Locked. Earn the achievement \"" .. (info.RequiredAchievementName or info.RequiredAchievement) .. "\" to unlock this subclass.")
		return
	end

	surface.PlaySound("shitty/tap_depress.wav")
	set_role(self.Role, self.Mode)
end

function PANEL:OnCursorEntered()
	self.List.Preview = self.Role
end

function PANEL:OnCursorExited()
	if self.List.Preview == self.Role then self.List.Preview = nil end
end

derma.DefineControl("HMCD_RolePanel", "", PANEL, "DButton")
--||SubRole window
local PANEL = {}

function PANEL:Construct()
	local UI = hg.InvUI
	local C = UI.Col

	self.RolesIDsList = self.RolesIDsList or MODE.RoleChooseRoundTypes["standard"].Traitor
	self.Mode = self.Mode or "soe"

	if hg.achievements and hg.achievements.LoadAchievements then
		hg.achievements.LoadAchievements()
	end

	self:SetSize(ScrW() * 0.62, ScrH() * 0.68)
	self:Center()

	local pad = ScreenScaleH(10)
	self.Pad = pad
	self:DockPadding(pad, ScreenScaleH(26), pad, pad)

	local footer = vgui.Create("DPanel", self)
	footer:Dock(BOTTOM)
	footer:SetTall(ScreenScaleH(17))
	footer:DockMargin(0, pad, 0, 0)

	function footer:Paint(w, h)
		local left = math.ceil((MODE.DynamicFadeScreenEndTime or 0) - CurTime())
		if left > 0 then
			draw.SimpleText("ROUND STARTS IN " .. left, "ZB_RoleTag", 0, h / 2, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local apply = vgui.Create("DButton", footer)
	apply:SetText("")
	apply:Dock(RIGHT)
	apply:SetWide(ScreenScaleH(70))

	function apply:Paint(w, h)
		surface.SetDrawColor(C.accent)
		surface.DrawRect(0, 0, w, h)
		draw.SimpleText("APPLY", "ZB_RoleRow", w / 2, h / 2, C.onAccent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		if self:IsHovered() then
			surface.SetDrawColor(C.onAccent)
			surface.DrawOutlinedRect(2, 2, w - 4, h - 4, 1)
		end
	end

	function apply:DoClick()
		surface.PlaySound("shitty/tap_release.wav")
		if IsValid(VGUI_HMCD_RolePanelList) then
			VGUI_HMCD_RolePanelList:Remove()
		end
	end

	local list = vgui.Create("DScrollPanel", self)
	list:Dock(LEFT)
	list:SetWide(self:GetWide() * 0.34)
	list:DockMargin(0, 0, pad, 0)
	UI.StyleScroll(list)

	local roles = {}
	for role_id in pairs(self.RolesIDsList) do
		local role_info = MODE.SubRoles[role_id]
		if role_info then
			roles[#roles + 1] = {id = role_id, name = role_info.Name or role_id}
		end
	end
	table.sort(roles, function(a, b) return a.name < b.name end)

	self.FirstRole = roles[1] and roles[1].id

	for _, role in ipairs(roles) do
		local row = list:Add("HMCD_RolePanel")
		row.Title = role.name
		row.Role = role.id
		row.Mode = self.Mode
		row.List = self
		row:Construct()
	end

	local list_panel = self
	local head = ScreenScaleH(36)

	local detail = vgui.Create("DPanel", self)
	detail:Dock(FILL)
	detail:DockPadding(0, head, 0, 0)

	function detail:Paint(w, h)
		local role = list_panel:GetShownRole()
		local info = role and MODE.SubRoles[role]
		if not info then return end

		draw.SimpleText(UI.FitText(info.Name or role, "ZB_RoleTitle", w), "ZB_RoleTitle", 0, 0, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		surface.SetDrawColor(C.line)
		surface.DrawRect(0, head - ScreenScaleH(4), w, 1)
	end

	local scroll = vgui.Create("DScrollPanel", detail)
	scroll:Dock(FILL)
	UI.StyleScroll(scroll)

	local description = scroll:Add("DLabel")
	description:Dock(TOP)
	description:DockMargin(0, 0, ScreenScaleH(6), 0)
	description:SetFont("ZB_RoleText")
	description:SetTextColor(C.text)
	description:SetWrap(true)
	description:SetAutoStretchVertical(true)
	description:SetText("")

	function detail:Think()
		local role = list_panel:GetShownRole()
		if role == self.ShownRole then return end
		self.ShownRole = role

		local info = role and MODE.SubRoles[role]
		description:SetText(info and info.Description or "")
		scroll:GetVBar():SetScroll(0)
	end
end

function PANEL:GetShownRole()
	if self.Preview then return self.Preview end

	local selected = get_role(self.Mode)
	if self.RolesIDsList[selected] and MODE.SubRoles[selected] then return selected end
	return self.FirstRole
end

function PANEL:Paint(w, h)
	local UI = hg.InvUI
	local C = UI.Col
	local pad = self.Pad or 0

	UI.DrawBox(0, 0, w, h, self)
	draw.SimpleText("CHOOSE YOUR ROLE", "ZB_RoleRow", pad, ScreenScaleH(8), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(string.upper(MODE.TypeNames and MODE.TypeNames[self.Mode] or self.Mode or ""), "ZB_RoleTag", w - pad, ScreenScaleH(9), C.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
end

derma.DefineControl("HMCD_RolePanelList", "", PANEL, "DPanel")
--//

--\\Manual Click detection
local delta = 0
hook.Add("CreateMove", "HMCD_RolePanelClick", function(cmd)
	local dlta = (input.WasMousePressed(MOUSE_WHEEL_DOWN) and -1) or (input.WasMousePressed(MOUSE_WHEEL_UP) and 1) or 0

	delta = LerpFT(0.05, delta, dlta)
	local delta = delta * 2

	if(math.abs(delta) > 0.01)then
		local hovered_panel = vgui.GetHoveredPanel()

		local parent_panel = IsValid(hovered_panel) and hovered_panel:GetParent()
		local parent_panel2 = IsValid(parent_panel) and parent_panel:GetParent()
		local parent_panel3 = IsValid(parent_panel2) and parent_panel2:GetParent()
		local parent_panel4 = IsValid(parent_panel3) and parent_panel3:GetParent()
		local parent_panel5 = IsValid(parent_panel4) and parent_panel4:GetParent()

		if IsValid(hovered_panel) and hovered_panel.OnMouseWheeled then
			hovered_panel:OnMouseWheeled(delta)
		end

		if IsValid(parent_panel) and parent_panel.OnMouseWheeled then
			parent_panel:OnMouseWheeled(delta)
		end

		if IsValid(parent_panel2) and parent_panel2.OnMouseWheeled then
			parent_panel2:OnMouseWheeled(delta)
		end

		if IsValid(parent_panel3) and parent_panel3.OnMouseWheeled then
			parent_panel3:OnMouseWheeled(delta)
		end

		if IsValid(parent_panel4) and parent_panel4.OnMouseWheeled then
			parent_panel4:OnMouseWheeled(delta)
		end

		if IsValid(parent_panel5) and parent_panel5.OnMouseWheeled then
			parent_panel5:OnMouseWheeled(delta)
		end
	end

	if(input.WasMousePressed(MOUSE_LEFT))then
			-- print("Left mouse button was pressed")
		local hovered_panel = vgui.GetHoveredPanel()
		
		if(IsValid(hovered_panel) and IsValid(hovered_panel.ZRolePanel))then
			set_role(hovered_panel.ZRolePanel.Role, hovered_panel.ZRolePanel.Mode)
		end
	end
end)
--//

--\\https://github.com/Facepunch/garrysmod/blob/master/garrysmod/lua/vgui/dhorizontalscroller.lua
local PANEL = {}

AccessorFunc( PANEL, "m_iOverlap",			"Overlap" )
AccessorFunc( PANEL, "m_bShowDropTargets",	"ShowDropTargets", FORCE_BOOL )

function PANEL:Init()

	self.Panels = {}
	self.OffsetX = 0
	self.FrameTime = 0

	self.pnlCanvas = vgui.Create( "DDragBase", self )
	self.pnlCanvas:SetDropPos( "6" )
	self.pnlCanvas:SetUseLiveDrag( false )
	self.pnlCanvas.OnModified = function() self:OnDragModified() end

	self.pnlCanvas.UpdateDropTarget = function( Canvas, drop, pnl )
		if ( !self:GetShowDropTargets() ) then return end
		DDragBase.UpdateDropTarget( Canvas, drop, pnl )
	end

	self.pnlCanvas.OnChildAdded = function( Canvas, child )

		local dn = Canvas:GetDnD()
		if ( dn ) then

			child:Droppable( dn )
			child.OnDrop = function()

				local x, y = Canvas:LocalCursorPos()
				local closest, id = self.pnlCanvas:GetClosestChild( x, Canvas:GetTall() / 2 ), 0

				for k, v in pairs( self.Panels ) do
					if ( v == closest ) then id = k break end
				end

				table.RemoveByValue( self.Panels, child )
				table.insert( self.Panels, id, child )

				self:InvalidateLayout()

				return child

			end
		end

	end

	self:SetOverlap( 0 )

	self.btnLeft = vgui.Create( "DButton", self )
	self.btnLeft:SetText( "" )
	self.btnLeft.Paint = function( panel, w, h ) derma.SkinHook( "Paint", "ButtonLeft", panel, w, h ) end

	self.btnRight = vgui.Create( "DButton", self )
	self.btnRight:SetText( "" )
	self.btnRight.Paint = function( panel, w, h ) derma.SkinHook( "Paint", "ButtonRight", panel, w, h ) end

end

function PANEL:GetCanvas()
	return self.pnlCanvas
end

function PANEL:ScrollToChild( panel )

	-- make sure our size is all good
	self:InvalidateLayout( true )

	local x, y = self.pnlCanvas:GetChildPosition( panel )
	local w, h = panel:GetSize()

	x = x + w * 0.5
	x = x - self:GetWide() * 0.5

	self:SetScroll( x )

end

function PANEL:SetScroll( x )

	self.OffsetX = x
	self:InvalidateLayout( true )

end

function PANEL:SetUseLiveDrag( bool )
	self.pnlCanvas:SetUseLiveDrag( bool )
end

function PANEL:MakeDroppable( name, allowCopy )
	self.pnlCanvas:MakeDroppable( name, allowCopy )
end

function PANEL:AddPanel( pnl )

	table.insert( self.Panels, pnl )

	pnl:SetParent( self.pnlCanvas )
	self:InvalidateLayout( true )

end

function PANEL:Clear()
	self.pnlCanvas:Clear()
	self.Panels = {}
end

function PANEL:OnMouseWheeled( dlta )

	self.OffsetX = self.OffsetX + dlta * -30
	self:InvalidateLayout( true )

	return true

end

function PANEL:Think()

	-- Hmm.. This needs to really just be done in one place
	-- and made available to everyone.
	local FrameRate = VGUIFrameTime() - self.FrameTime
	self.FrameTime = VGUIFrameTime()

	if ( self.btnRight:IsDown() ) then
		self.OffsetX = self.OffsetX + ( 500 * FrameRate )
		self:InvalidateLayout( true )
	end

	if ( self.btnLeft:IsDown() ) then
		self.OffsetX = self.OffsetX - ( 500 * FrameRate )
		self:InvalidateLayout( true )
	end

	if ( dragndrop.IsDragging() ) then

		local x, y = self:LocalCursorPos()

		if ( x < 30 ) then
			self.OffsetX = self.OffsetX - ( 350 * FrameRate )
		elseif ( x > self:GetWide() - 30 ) then
			self.OffsetX = self.OffsetX + ( 350 * FrameRate )
		end

		self:InvalidateLayout( true )

	end

end

function PANEL:PerformLayout()

	local w, h = self:GetSize()

	self.pnlCanvas:SetTall( h )

	local x = 0

	for k, v in pairs( self.Panels ) do
		if ( !IsValid( v ) ) then continue end
		if ( !v:IsVisible() ) then continue end

		v:SetPos( x, 0 )
		v:SetTall( h )
		if ( v.ApplySchemeSettings ) then v:ApplySchemeSettings() end

		x = x + v:GetWide() - self.m_iOverlap

	end

	self.pnlCanvas:SetWide( x + self.m_iOverlap )

	if ( w < self.pnlCanvas:GetWide() ) then
		self.OffsetX = math.Clamp( self.OffsetX, 0, self.pnlCanvas:GetWide() - self:GetWide() )
	else
		self.OffsetX = 0
	end

	self.pnlCanvas.x = self.OffsetX * -1

	self.btnLeft:SetSize( 15, 15 )
	self.btnLeft:AlignLeft( 4 )
	self.btnLeft:AlignBottom( 5 )

	self.btnRight:SetSize( 15, 15 )
	self.btnRight:AlignRight( 4 )
	self.btnRight:AlignBottom( 5 )

	self.btnLeft:SetVisible( self.pnlCanvas.x < 0 )
	self.btnRight:SetVisible( self.pnlCanvas.x + self.pnlCanvas:GetWide() > self:GetWide() )

end

function PANEL:OnDragModified()
	-- Override me
end

derma.DefineControl( "ZHorizontalScroller", "", PANEL, "Panel" )
--//