-- "addons\\loop\\gamemodes\\zcity\\gamemode\\cl_init.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
zb = zb or {}
include("shared.lua")
include("loader.lua")

if not ConVarExists("hg_newspectate") then
    CreateClientConVar("hg_newspectate", "1", true, false, "Enables smooth spectator camera transitions", 0, 1)
end

function CurrentRound()
	return zb.modes[zb.CROUND]
end

zb.ROUND_STATE = 0
--0 = players can join, 1 = round is active, 2 = endround
local vecZero = Vector(0.2, 0.2, 0.2)
local vecFull = Vector(1, 1, 1)
spect,prevspect,viewmode = nil,nil,1
local hullscale = Vector(0,0,0)
net.Receive("ZB_SpectatePlayer", function(len)
	spect = net.ReadEntity()
	prevspect = net.ReadEntity()
	viewmode = net.ReadInt(4)

	timer.Simple(0.1,function()
		-- LocalPlayer():BoneScaleChange()
		LocalPlayer():SetHull(-hullscale,hullscale)
		LocalPlayer():SetHullDuck(-hullscale,hullscale)

		if viewmode == 3 then
			LocalPlayer():SetMoveType(MOVETYPE_NOCLIP)
		end
	end)
end)

zb.ROUND_TIME = zb.ROUND_TIME or 400
zb.ROUND_START = zb.ROUND_START or CurTime()
zb.ROUND_BEGIN = zb.ROUND_BEGIN or CurTime() + 5

net.Receive("updtime",function()
	local time = net.ReadFloat()
	local time2 = net.ReadFloat()
	local time3 = net.ReadFloat()

	zb.ROUND_TIME = time
	zb.ROUND_START = time2
	zb.ROUND_BEGIN = time3
end)

local blur = Material("pp/blurscreen")
local blur2 = Material("effects/shaders/zb_blur" )
local blursettings = {}
local hg_potatopc
hg = hg or {}
function hg.DrawBlur(panel, amount, passes, alpha)
	if is3d2d then return end
	amount = amount or 5
	hg_potatopc = hg_potatopc or hg.ConVars.potatopc

	// old blur
	if(hg_potatopc:GetBool())then
		surface.SetDrawColor(0, 0, 0, alpha or (amount * 20))
		surface.DrawRect(0, 0, panel:GetWide(), panel:GetTall())
	else
		surface.SetMaterial(blur)
		surface.SetDrawColor(0, 0, 0, alpha or 125)
		surface.DrawRect(0, 0, panel:GetWide(), panel:GetTall())
		local x, y = panel:LocalToScreen(0, 0)
		if blursettings and blursettings[1] == amount and blursettings[2] == passes then
			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(x * -1, y * -1, ScrW(), ScrH())
			return
		end
		blursettings = {amount, passes}
		for i = -(passes or 0.2), 1, 0.2 do
			blur:SetFloat("$blur", i * amount)
			blur:Recompute()

			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(x * -1, y * -1, ScrW(), ScrH())
		end
	end

	--surface.SetMaterial(blur2)
	--surface.SetDrawColor(color_white)
	--local x, y = panel:LocalToScreen(0, 0)
--
	--// those are currently hardcoded cuz it would be too much of a hassle to change this
	--blur2:SetFloat("$c0_x", (amount or 5) * 2500) // density
	--blur2:SetFloat("$c0_y", (passes or 0.2) * 2000) // noise (inverted)
	--blur2:SetFloat("$c0_z", 1) // blending
--
	--render.UpdateScreenEffectTexture()
	--surface.DrawTexturedRect(x * -1, y * -1, ScrW(), ScrH())

	-- surface.SetDrawColor(0, 0, 0, alpha or 125)
	-- surface.DrawRect(0, 0, panel:GetWide(), panel:GetTall())
end

BlurBackground = BlurBackground or hg.DrawBlur

local keydownattack
local keydownattack2
local keydownreload

hook.Add("HG_CalcView", "zzzzzzzUwU", function(ply, pos, angles, fov)
	if not lply:Alive() then
		if lply:KeyDown(IN_ATTACK) then
			if not keydownattack then
				keydownattack = true
				net.Start("ZB_ChooseSpecPly")
				net.WriteInt(IN_ATTACK,32)
				net.SendToServer()
			end
		else
			keydownattack = false
		end

		if lply:KeyDown(IN_ATTACK2) then
			if not keydownattack2 then
				keydownattack2 = true
				net.Start("ZB_ChooseSpecPly")
				net.WriteInt(IN_ATTACK2,32)
				net.SendToServer()
			end
		else
			keydownattack2 = false
		end

		if lply:KeyDown(IN_RELOAD) then
			if not keydownreload then
				keydownreload = true
				net.Start("ZB_ChooseSpecPly")
				net.WriteInt(IN_RELOAD,32)
				net.SendToServer()
			end
		else
			keydownreload = false
		end

		local spect = lply:GetNWEntity("spect",spect)
		if not IsValid(spect) then return end

		local viewmode = lply:GetNWInt("viewmode",viewmode)
		
		if viewmode == 3 then
			if lply:GetMoveType()!=MOVETYPE_NOCLIP then
				lply:SetMoveType(MOVETYPE_NOCLIP)
			end
			lply:SetObserverMode(OBS_MODE_ROAMING)
			return
		else
			lply:SetPos(spect:GetPos())
		end
		
		local ent = hg.GetCurrentCharacter(spect)
		if not IsValid(ent) then return end
		
		local headBone = ent:LookupBone("ValveBiped.Bip01_Head1") or ent:LookupBone("ValveBiped.Bip01_Spine1") or 1
		local bon = ent:GetBoneMatrix(headBone)
		
		if not bon then 
			local eyePos = ent:EyePos()
			if eyePos and eyePos ~= vector_origin then
				pos = eyePos
				ang = ent:EyeAngles()
			else
				pos = ent:GetPos() + Vector(0, 0, 64)
				ang = ent:GetAngles()
			end
		else
			pos, ang = bon:GetTranslation(), bon:GetAngles()
		end

		local eyePos, eyeAng = lply:EyePos(), lply:EyeAngles()
		
		local tr = {}
		tr.start = pos
		tr.endpos = pos + eyeAng:Forward() * -120
		tr.filter = {ent, lply, spect}
		tr.mins = Vector(-4, -4, -4)
		tr.maxs = Vector(4, 4, 4)
		tr = util.TraceHull(tr)

		if viewmode == 2 then
			pos = tr.HitPos + eyeAng:Forward() * 8
			ang = eyeAng
		elseif viewmode == 1 then
			if ent ~= spect and IsValid(ent) then
				local eyeAtt = ent:GetAttachment(ent:LookupAttachment("eyes"))
				if eyeAtt then
					ang = eyeAtt.Ang
				else
					ang = spect:EyeAngles()
				end
			else
				ang = spect:EyeAngles()
			end
			pos = pos + spect:EyeAngles():Forward() * 8
		else
			pos = eyePos
			ang = eyeAng
		end
		
		ang[3] = 0
		
		local view
		local hg_newspectate = GetConVar("hg_newspectate")
		if hg_newspectate and hg_newspectate:GetBool() then
			if not lply.spectLastPos then
				lply.spectLastPos = pos
				lply.spectLastAng = ang
			end
			
			local lerpFactor = FrameTime() * 10
			lply.spectLastPos = LerpVector(lerpFactor, lply.spectLastPos, pos)
			lply.spectLastAng = LerpAngle(lerpFactor, lply.spectLastAng, ang)

			view = {
				origin = lply.spectLastPos,
				angles = lply.spectLastAng,
				fov = fov,
			}
		else
			view = {
				origin = pos,
				angles = ang,
				fov = fov,
			}
		end

		return view
	else
		lply.spectLastPos = nil
		lply.spectLastAng = nil
		lply:SetObserverMode(OBS_MODE_NONE)
	end
end)

zb.fade = zb.fade or 0

hook.Add("RenderScreenspaceEffects", "huyhuyUwU", function()
	if zb.fade > 0 then
		zb.fade = math.Approach(zb.fade, 0, FrameTime() * 1)

		surface.SetDrawColor(0, 0, 0, 255 * math.min(zb.fade, 1))
		surface.DrawRect(-1, -1, ScrW() + 1, ScrH() + 1 )
	end
end)

zb.ROUND_STATE = 0
net.Receive("RoundInfo", function()
	local rnd = net.ReadString()
	
	hook.Run("RoundInfoCalled", rnd)

	if zb.CROUND ~= rnd then
		if hg.DynaMusic then
			hg.DynaMusic:Stop()
		end
	end

	zb.CROUND = rnd

	local previousState = zb.ROUND_STATE
	zb.ROUND_STATE = net.ReadInt(4)

	if zb.ROUND_STATE == 3 and previousState == 1 and zb.StartRoundEndEffect then
		zb.StartRoundEndEffect()
	end

	if zb.ROUND_STATE == 0 then
		zb.fade = 7
	end

	if zb.ROUND_STATE == 1 then
		zb.ResetRoundEnd()
	end

	if zb.CROUND ~= "" then
		if CurrentRound() then
			if zb.ROUND_STATE == 3 then
				if CurrentRound().EndRound then
					CurrentRound():EndRound()
				end
			elseif zb.ROUND_STATE == 1 then
				if CurrentRound().RoundStart then
					CurrentRound():RoundStart()
				end
			end
		end
	end
end)

if IsValid(scoreBoardMenu) then
	scoreBoardMenu:Remove()
	scoreBoardMenu = nil
end

hook.Add("Player Disconnected","retrymenu",function(data)
	if IsValid(scoreBoardMenu) then
		scoreBoardMenu:Remove()
		scoreBoardMenu = nil
	end
end)

--local hg_coolvetica = ConVarExists("hg_coolvetica") and GetConVar("hg_coolvetica") or CreateClientConVar("hg_coolvetica", "0", true, false, "changes every text to coolvetica because its good", 0, 1)
local font = function()
    return "Manrope"
end

surface.CreateFont("ZB_InterfaceSmall", {
    font = font(),
    size = ScreenScale(6),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceMedium", {
    font = font(),
    size = ScreenScale(10),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_ScrappersMedium", {
    font = font(),
    size = ScreenScale(10),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceMediumLarge", {
    font = font(),
    size = 35,
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceLarge", {
    font = font(),
    size = ScreenScale(20),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceHumongous", {
    font = font(),
    size = 200,
    weight = 400,
    antialias = true
})

hg.playerInfo = hg.playerInfo or {}

local function addToPlayerInfo(ply, muted, volume)
	hg.playerInfo[ply:SteamID()] = {muted and true or false, volume}

	local json = util.TableToJSON(hg.playerInfo)
	file.Write("zcity_muted.txt", json)

	if file.Exists("zcity_muted.txt", "DATA") then
		local json = file.Read("zcity_muted.txt", "DATA")

		if json then
			hg.playerInfo = util.JSONToTable(json)
		end
	end

	//PrintTable(hg.playerInfo)
end

gameevent.Listen("player_connect")
hook.Add("player_connect", "zcityhuy", function(data)
	local ply = Player(data.userid)
	if IsValid(ply) and ply.SetMuted and hg.playerInfo and hg.playerInfo[data.networkid] then
		ply:SetMuted(hg.playerInfo[data.networkid][1])
		ply:SetVoiceVolumeScale(hg.playerInfo[data.networkid][2])
	end
end)

hook.Add("InitPostEntity", "furryhuy", function()
	if file.Exists("zcity_muted.txt", "DATA") then
		local json = file.Read("zcity_muted.txt", "DATA")

		if json then
			hg.playerInfo = util.JSONToTable(json)
		end

		if hg.playerInfo then
			for i, ply in player.Iterator() do
				if not istable(hg.playerInfo[ply:SteamID()]) then
					local muted = hg.playerInfo[ply:SteamID()]
					hg.playerInfo[ply:SteamID()] = {}
					hg.playerInfo[ply:SteamID()][1] = muted
					hg.playerInfo[ply:SteamID()][2] = 1
				end//compatibility with old json

				if hg.playerInfo[ply:SteamID()] then
					ply:SetMuted(hg.playerInfo[ply:SteamID()][1])
					ply:SetVoiceVolumeScale(hg.playerInfo[ply:SteamID()][2])
				end
			end	
		end
	end
end)

local colGray = Color(122,122,122,255)
local colBlue = Color(130,10,10)
local colBlueUp = Color(160,30,30)
local col = Color(255,255,255,255)

local colSpect1 = Color(75,75,75,255)
local colSpect2 = Color(85,85,85,255)

local colorBG = Color(55,55,55,255)
local colorBGBlacky = Color(40,40,40,255)

hg.muteall = false
hg.mutespect = false

local function OpenPlayerSoundSettings(selfa, ply)
	local Menu = DermaMenu()
	
	if not hg.playerInfo[ply:SteamID()] or not istable(hg.playerInfo[ply:SteamID()]) then addToPlayerInfo(ply, false, 1) end

	local mute = Menu:AddOption( "Mute", function(self)
		if hg.muteall || hg.mutespect then return end
		
		self:SetChecked(not ply:IsMuted())
		ply:SetMuted( not ply:IsMuted() )
		addToPlayerInfo(ply, ply:IsMuted(), hg.playerInfo[ply:SteamID()][2])
	end ) -- get your stupid one line ass outta here

	mute:SetIsCheckable( true )
	mute:SetChecked( ply:IsMuted() )
	local volumeSlider = vgui.Create("DSlider", Menu)
	volumeSlider:SetLockY( 0.5 )
	volumeSlider:SetTrapInside( true )
	volumeSlider:SetSlideX(hg.playerInfo[ply:SteamID()][2]) 
	volumeSlider.OnValueChanged = function(self, x, y)
		if not IsValid(ply) then return end
		if hg.muteall or (hg.mutespect && !ply:Alive()) then return end
		hg.playerInfo[ply:SteamID()][2] = x
		ply:SetVoiceVolumeScale(hg.playerInfo[ply:SteamID()][2])
		addToPlayerInfo(ply, ply:IsMuted(), hg.playerInfo[ply:SteamID()][2])
	end

	function volumeSlider:Paint(w,h)
		draw.RoundedBox( 0, 0, 0, w, h, Color( 0, 0, 0 ) )
		draw.RoundedBox( 0, 0, 0, w*self:GetSlideX(), h, Color( 90, 90, 90 ) )
		draw.DrawText( ( math.Round( 100*self:GetSlideX(), 0 ) ).."%", "DermaDefault", w/2, h/4, color_white, TEXT_ALIGN_CENTER )
	end
	function volumeSlider.Knob.Paint(self) end

	Menu:AddPanel(volumeSlider)
	Menu:Open()
end



hook.Add("Player Getup", "nomorespect", function(ply)
	if not hg.mutespect then return end

	//ply:SetMuted(ply.oldmutedspect)
	ply:SetVoiceVolumeScale(!hg.muteall and (hg.playerInfo[ply:SteamID()] and hg.playerInfo[ply:SteamID()][2] or 1) or 0)
	//ply.oldmutedspect = nil

	//if IsValid(ply.soundButton) then
		//ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
	//end
end)

hook.Add("Player_Death", "fixSpectatorVoiceMute", function(ply)
	if not hg.mutespect then return end

	//ply.oldmutedspect = ply:IsMuted()
	//ply:SetMuted(hg.mutespect)
	ply:SetVoiceVolumeScale(0)
	//if IsValid(ply.soundButton) then
		//ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
	//end
end)

hook.Add("Player_Death", "fixSpectatorVoiceEffect", function(ply)
	if eightbit and eightbit.EnableEffect and ply.UserID then
		eightbit.EnableEffect(ply:UserID(), 0)
	end
end)

local function ScoreboardVoiceText(ply)
	if ply:IsMuted() then return "MUTED" end
	local info = hg.playerInfo[ply:SteamID()]
	local volume = istable(info) and info[2] or 1
	return math.Round(volume * 100) .. "%"
end

local function ScoreboardMatches(ply, spectators)
	if (ply:Team() == TEAM_SPECTATOR) ~= spectators then return false end
	local round = CurrentRound()
	if round and round.name == "fear" and not ply:Alive() then return false end
	if lply:GetNetVar("disappearance", nil) and ply ~= lply then return false end
	return true
end

local function ScoreboardList(spectators)
	local list = {}
	for _, ply in player.Iterator() do
		if ScoreboardMatches(ply, spectators) then list[#list + 1] = ply end
	end
	table.sort(list, function(a, b) return string.lower(a:Nick()) < string.lower(b:Nick()) end)
	return list
end

local function ScoreboardSignature()
	local parts = {}
	for _, ply in player.Iterator() do
		parts[#parts + 1] = ply:UserID() .. ":" .. ply:Team()
	end
	return table.concat(parts, "|")
end

local function CreateScoreRow(parent, ply)
	local UI = hg.InvUI
	local C = UI.Col
	local S = hg.MenuStyle

	local row = parent:Add("DButton")
	row:SetText("")
	row:Dock(TOP)
	row:SetTall(ScreenScaleH(22))
	row:DockMargin(0, 0, ScreenScaleH(4), ScreenScaleH(2))

	local avatar = vgui.Create("AvatarImage", row)
	avatar:SetPlayer(ply, 64)
	avatar:SetMouseInputEnabled(false)

	local voice = vgui.Create("DButton", row)
	voice:SetText("")

	function row:PerformLayout(w, h)
		local p = ScreenScaleH(3)
		avatar:SetPos(p, p)
		avatar:SetSize(h - p * 2, h - p * 2)
		voice:SetSize(ScreenScaleH(30), h)
		voice:SetPos(w - voice:GetWide(), 0)
	end

	local textCol, subCol = Color(0, 0, 0), Color(0, 0, 0)

	function row:Paint(w, h)
		if not IsValid(ply) then return end
		self.hover = Lerp(FrameTime() * 14, self.hover or 0, (self:IsHovered() or self:IsChildHovered()) and 1 or 0)
		local hv = self.hover
		UI.DrawTile(w, h, hv, false)
		UI.LerpCol(textCol, hv, C.text, C.onAccent)
		UI.LerpCol(subCol, hv, C.muted, C.onAccent)

		if ply == lply then
			surface.SetDrawColor(hv > 0.5 and C.onAccent or C.accent)
			surface.DrawRect(0, 0, ScreenScaleH(1.5), h)
		end

		local right = w - voice:GetWide()
		draw.SimpleText(ply:Ping() .. " MS", "ZME_Tiny", right, h / 2, subCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		right = right - ScreenScaleH(34)

		if ply.HG_GetLevel then
			draw.SimpleText("LVL " .. ply:HG_GetLevel(), "ZME_Small", right, h / 2, textCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			right = right - ScreenScaleH(34)
		end

		local textX = h + ScreenScaleH(2)
		draw.SimpleText(S.Fit(ply:Name(), "ZME_Small", right - textX), "ZME_Small", textX, h / 2, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	function voice:Paint(w, h)
		if not IsValid(ply) then return end
		draw.SimpleText(ScoreboardVoiceText(ply), "ZME_Tiny", w - ScreenScaleH(5), h / 2, self:IsHovered() and C.onAccent or subCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	function voice:DoClick()
		if IsValid(ply) then OpenPlayerSoundSettings(self, ply) end
	end

	function row:DoClick()
		if not IsValid(ply) or ply:IsBot() then return end
		gui.OpenURL("https://steamcommunity.com/profiles/" .. ply:SteamID64())
	end

	function row:DoRightClick()
		if not IsValid(ply) then return end
		local menu = DermaMenu()
		menu:AddOption("Account", function()
			zb.Experience.AccountMenu(ply)
		end)
		menu:AddOption("Copy SteamID", function()
			SetClipboardText(ply:SteamID())
		end)

		if IsValid(lply) and lply:IsAdmin() and not ply:IsBot() then
			menu:AddSpacer()
			menu:AddOption("Traitor next round", function()
				net.Start("HMCD_AdminNextTraitor")
					net.WriteEntity(ply)
					net.WriteBool(true)
				net.SendToServer()
			end)
			menu:AddOption("Remove next-round traitor", function()
				net.Start("HMCD_AdminNextTraitor")
					net.WriteEntity(ply)
					net.WriteBool(false)
				net.SendToServer()
			end)
		end

		menu:Open()
	end

	return row
end

local function CreateScoreColumn(parent, title)
	local UI = hg.InvUI
	local C = UI.Col

	local column = vgui.Create("DPanel", parent)
	local head = ScreenScaleH(14)
	column:DockPadding(0, head, 0, 0)

	function column:Paint(w, h)
		draw.SimpleText(title, "ZME_Tiny", 0, head / 2 - ScreenScaleH(1), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(tostring(self.Count or 0), "ZME_Tiny", w - ScreenScaleH(4), head / 2 - ScreenScaleH(1), C.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local scroll = vgui.Create("DScrollPanel", column)
	scroll:Dock(FILL)
	UI.StyleScroll(scroll)

	function column:Fill(list)
		scroll:Clear()
		self.Count = #list
		for _, ply in ipairs(list) do
			CreateScoreRow(scroll, ply)
		end
	end

	return column
end

local function CreateScoreButton(parent, label, isActive, onClick)
	local UI = hg.InvUI
	local C = UI.Col

	local btn = vgui.Create("DButton", parent)
	btn:SetText("")
	btn:Dock(RIGHT)
	btn:SetWide(ScreenScaleH(66))
	btn:DockMargin(ScreenScaleH(3), 0, 0, 0)

	local textCol = Color(0, 0, 0)

	function btn:Paint(w, h)
		local active = isActive and isActive()
		self.hover = Lerp(FrameTime() * 14, self.hover or 0, (self:IsHovered() or active) and 1 or 0)
		UI.DrawTile(w, h, self.hover, false)
		UI.LerpCol(textCol, self.hover, C.text, C.onAccent)
		draw.SimpleText(isfunction(label) and label() or label, "ZME_Tiny", w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	btn.DoClick = onClick
	return btn
end

local function ToggleMuteAll()
	hg.muteall = not hg.muteall

	for _, ply in player.Iterator() do
		if hg.muteall then
			ply:SetVoiceVolumeScale(0)
		else
			ply:SetVoiceVolumeScale((not hg.mutespect or ply:Alive()) and (hg.playerInfo[ply:SteamID()] and hg.playerInfo[ply:SteamID()][2] or 1) or 0)
		end
	end
end

local function ToggleMuteSpectators()
	hg.mutespect = not hg.mutespect

	for _, ply in player.Iterator() do
		if ply:Alive() then continue end

		if hg.mutespect then
			ply:SetVoiceVolumeScale(0)
		else
			ply:SetVoiceVolumeScale(not hg.muteall and (hg.playerInfo[ply:SteamID()] and hg.playerInfo[ply:SteamID()][2] or 1) or 0)
		end
	end
end

function GM:ScoreboardShow()
	if IsValid(scoreBoardMenu) then
		scoreBoardMenu:Remove()
		scoreBoardMenu = nil
	end

	local UI = hg.InvUI
	local C = UI.Col

	surface.PlaySound("gui/wpn_hudoff.wav")

	scoreBoardMenu = vgui.Create("ZFrame")
	local frame = scoreBoardMenu

	local sizeX, sizeY = ScrW() * 0.72, ScrH() * 0.82
	local pad = ScreenScaleH(10)
	local head = ScreenScaleH(34)

	frame:SetSize(sizeX, sizeY)
	frame:Center()
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame:ShowCloseButton(false)
	frame:SetDraggable(false)
	frame:DockPadding(pad, head, pad, pad)

	local serverName = GetHostName() or "ZCity"

	function frame:Paint(w, h)
		UI.DrawBox(0, 0, w, h, self)

		local round = CurrentRound()
		local modeName = round and (round.PrintName or round.name) or "LOBBY"
		local info = string.upper(tostring(modeName)) .. "   ·   " .. game.GetMap() .. "   ·   " .. player.GetCount() .. " / " .. game.MaxPlayers()

		draw.SimpleText(UI.FitText(serverName, "ZME_Title", w * 0.7), "ZME_Title", pad, ScreenScaleH(8), C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(info, "ZME_Tiny", pad, head - ScreenScaleH(4), C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

		local tick = math.Round(1 / engine.ServerFrameTime())
		draw.SimpleText("TICK " .. tick, "ZME_Tiny", w - pad, ScreenScaleH(10), C.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
		draw.SimpleText(hg.Version or "", "ZME_Tiny", w - pad, head - ScreenScaleH(4), C.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
	end

	local footer = vgui.Create("DPanel", frame)
	footer:Dock(BOTTOM)
	footer:SetTall(ScreenScaleH(15))
	footer:DockMargin(0, pad / 2, 0, 0)
	footer.Paint = function() end

	CreateScoreButton(footer, "MUTE SPECTATORS", function() return hg.mutespect end, ToggleMuteSpectators)
	CreateScoreButton(footer, "MUTE ALL", function() return hg.muteall end, ToggleMuteAll)
	CreateScoreButton(footer, function()
		return LocalPlayer():Team() == TEAM_SPECTATOR and "JOIN GAME" or "SPECTATE"
	end, nil, function()
		net.Start("ZB_SpecMode")
			net.WriteBool(LocalPlayer():Team() ~= TEAM_SPECTATOR)
		net.SendToServer()
		frame:Remove()
		scoreBoardMenu = nil
	end)

	local body = vgui.Create("DPanel", frame)
	body:Dock(FILL)
	body.Paint = function() end

	local players = CreateScoreColumn(body, "PLAYERS")
	local spectators = CreateScoreColumn(body, "SPECTATORS")

	function body:PerformLayout(w, h)
		local leftW = w * 0.64
		players:SetPos(0, 0)
		players:SetSize(leftW - pad / 2, h)
		spectators:SetPos(leftW + pad / 2, 0)
		spectators:SetSize(w - leftW - pad / 2, h)
	end

	local signature, nextCheck = nil, 0

	function body:Think()
		if nextCheck > RealTime() then return end
		nextCheck = RealTime() + 1

		local current = ScoreboardSignature()
		if current == signature then return end
		signature = current

		players:Fill(ScoreboardList(false))
		spectators:Fill(ScoreboardList(true))
	end

	return true
end

function GM:ScoreboardHide()
	if IsValid(scoreBoardMenu) then
		scoreBoardMenu:Close()
		scoreBoardMenu = nil
	end
end

-- свет от молнии а саму молнию я не сделал skill issue
if CLIENT then
	net.Receive("PunishLightningEffect", function()
		local target = net.ReadEntity()
		if not IsValid(target) then return end
		local dlight = DynamicLight(target:EntIndex())
		if dlight then
			dlight.pos = target:GetPos()
			dlight.r = 126
			dlight.g = 139
			dlight.b = 212
			dlight.brightness = 1
			dlight.Decay = 1000
			dlight.Size = 500
			dlight.DieTime = CurTime() + 1
		end
	end)
end

/*  -- а кстати зачем здесь нэт, это же можно было на клиенте полностью сделать...
	if CLIENT then
		net.Receive("PluvCommand", function()
			local specialSteamID = "STEAM_0:1:81850653" 
			local playerSteamID = LocalPlayer():SteamID() 

			local imageURLs = {"https://sadsalat.github.io/salatis/music/boof.gif", "https://i.ibb.co/drt1Lks/KtvCLSs.webp", "https://media.tenor.com/kG4PmVvJuRIAAAAC/rain-world-rain-world-saint.gif"} 
			local soundURLs = {"https://sadsalat.github.io/salatis/music/sus-rock.mp3", "https://sadsalat.github.io/salatis/music/tiktok-raaaah-scream.mp3", "https://sadsalat.github.io/salatis/music/sus-rock.mp3"} 

			local chosenImage = imageURLs[math.random(#imageURLs)]
			local chosenSound = soundURLs[math.random(#soundURLs)]

			sound.PlayURL(chosenSound, "", function(station)
				if IsValid(station) then
					station:Play()
				else
					print("Unable to play the sound.")
				end
			end)

			local html = vgui.Create("HTML")
			html:OpenURL(chosenImage)
			html:SetSize(ScrW(), ScrH())
			html:Center()
			html:MakePopup()

			timer.Simple(3, function()
				if IsValid(html) then
					html:Remove()
				end
			end)
		end)
	end
*/

local lightningMaterial = Material("sprites/lgtning")

net.Receive("AnotherLightningEffect", function()
    local target = net.ReadEntity()
	if not IsValid(target) then return end
    local points = {}
    for i = 1, 27 do
        points[i] = target:GetPos() + Vector(0, 0, i * 50) + Vector(math.Rand(-20,20),math.Rand(-20,20),math.Rand(-20,20))
    end
    hook.Add( "PreDrawTranslucentRenderables", "LightningExample", function(isDrawingDepth, isDrawingSkybox)
        if isDrawingDepth or isDrawingSkybox then return end
        local uv = math.Rand(0, 1)
        render.OverrideBlend( true, BLEND_SRC_COLOR, BLEND_SRC_ALPHA, BLENDFUNC_ADD, BLEND_ONE, BLEND_ZERO, BLENDFUNC_ADD )
        render.SetMaterial(lightningMaterial)
        render.StartBeam(27)
        for i = 1, 27 do
            render.AddBeam(points[i], 20, uv * i, Color(255,255,255,255))
        end
        render.EndBeam()
        render.OverrideBlend( false )
    end )
    timer.Simple(0.1, function()
        hook.Remove("PreDrawTranslucentRenderables", "LightningExample")
    end)
end)

function GM:AddHint( name, delay )
	return false
end

local snakeGameOpen = false

concommand.Add("zb_snake", function() -- вот как здесь!
    if snakeGameOpen then
        print("[Snake Game] Игра уже запущена!")
        return
    end

    local frame = vgui.Create("ZFrame")
    frame:SetTitle("Snake Game")
    frame:SetSize(400, 400)
    frame:Center()
    frame:MakePopup()
    frame:SetDeleteOnClose(true)  
    snakeGameOpen = true  

    local gridSize = 20
    local gridWidth = 19  
    local gridHeight = 19  
    local snakePanel = vgui.Create("DPanel", frame)
    snakePanel:SetSize(380, 380)
    snakePanel:SetPos(10, 10)

    
    frame:SetDraggable(true)
    frame:ShowCloseButton(true)

    local snake = {
        {x = 10, y = 10},
    }
	
    local snakeDirection = "RIGHT"
    local food = nil
    local score = 0
    local gameRunning = true

  
    local function spawnFood()
        local validPosition = false
        while not validPosition do
            local newFood = {
                x = math.random(0, gridWidth - 1), 
                y = math.random(0, gridHeight - 1)
            }
            validPosition = true

        
            for _, segment in ipairs(snake) do
                if segment.x == newFood.x and segment.y == newFood.y then
                    validPosition = false  
                    break
                end
            end

            
            if validPosition then
                food = newFood
            end
        end
    end

    
    local function drawSnake()
        surface.SetDrawColor(0, 255, 0, 255)
        for _, segment in ipairs(snake) do
            surface.DrawRect(segment.x * gridSize, segment.y * gridSize, gridSize - 1, gridSize - 1)
        end
    end

  
    local function drawFood()
        if food then
            surface.SetDrawColor(255, 0, 0, 255)
            surface.DrawRect(food.x * gridSize, food.y * gridSize, gridSize - 1, gridSize - 1)
        end
    end

   
    local function moveSnake()
        if not gameRunning then return end

        local head = table.Copy(snake[1])

        if snakeDirection == "UP" then
            head.y = head.y - 1
        elseif snakeDirection == "DOWN" then
            head.y = head.y + 1
        elseif snakeDirection == "LEFT" then
            head.x = head.x - 1
        elseif snakeDirection == "RIGHT" then
            head.x = head.x + 1
        end

        
        if head.x < 0 or head.x >= gridWidth or head.y < 0 or head.y >= gridHeight then
            gameRunning = false
        end

       
        for _, segment in ipairs(snake) do
            if segment.x == head.x and segment.y == head.y then
                gameRunning = false
            end
        end

       
        table.insert(snake, 1, head)


        if food and head.x == food.x and head.y == food.y then
            score = score + 1
            spawnFood()  
        else
            
            table.remove(snake)
        end
    end


    local function resetGame()
        snake = {{x = 10, y = 10}}
        snakeDirection = "RIGHT"
        score = 0
        gameRunning = true
        spawnFood()  
    end


    function snakePanel:Paint(w, h)
        surface.SetDrawColor(50, 50, 50, 255)
        surface.DrawRect(0, 0, w, h)

        if gameRunning then
            drawSnake()
            drawFood()
        else
            draw.SimpleText("Game Over! Press R to restart", "DermaDefault", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        draw.SimpleText("Score: " .. score, "DermaDefault", 10, 10, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end


    function frame:OnKeyCodePressed(key) -- ФУРИ МУВ теперь понятно почему лагает змейка
        if key == KEY_W and snakeDirection ~= "DOWN" then
            snakeDirection = "UP"
        elseif key == KEY_S and snakeDirection ~= "UP" then
            snakeDirection = "DOWN"
        elseif key == KEY_A and snakeDirection ~= "RIGHT" then
            snakeDirection = "LEFT"
        elseif key == KEY_D and snakeDirection ~= "LEFT" then
            snakeDirection = "RIGHT"
        elseif key == KEY_R then
            resetGame()
        end
    end


    timer.Create("SnakeGameTimer", 0.2, 0, function()
        if gameRunning then
            moveSnake()
        end
        snakePanel:InvalidateLayout(true)
    end)


    frame.OnClose = function()
        timer.Remove("SnakeGameTimer")
        snakeGameOpen = false  
        print("[Snake Game] Игра закрыта.") -- НЕ РАБОТАЕТ
    end


    resetGame()
end)

hook.Add("Player Spawn", "GuiltKnown",function(ply)
	if ply == LocalPlayer() then
		system.FlashWindow()
	end
end)
