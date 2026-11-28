-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\defense\\cl_defense.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
MODE.name = "defense"

local MODE = MODE


local highlightNPCs = {}


net.Receive("npc_defense_start",function()
    surface.PlaySound("csgo_round.wav")
end)

local teams = {
	[0] = {
		objective = "Defend your base from the attack of the combines.",
		name = "a Refugee",
		color1 = Color(240,109,1),
		color2 = Color(190,95,0)
	},
	[1] = {
		objective = "Defend your base from the attack of the combines.",
		name = "a Refugee",
		color1 = Color(240,109,1),
		color2 = Color(190,95,0)
	},
}

local function TeamColor(col, alpha)
	if not col then return Color(255, 255, 255, alpha or 255) end

	return Color(
		tonumber(col.r) or 255,
		tonumber(col.g) or 255,
		tonumber(col.b) or 255,
		alpha or tonumber(col.a) or 255
	)
end

function MODE:RenderScreenspaceEffects()
    local t = CurTime() - zb.ROUND_START
    if t > 8.5 then return end
    zb.Intro.Screen(t)
end

local NextWave_Time = 0

net.Receive("npc_defense_newwave", function()
	local time = net.ReadFloat()
	NextWave_Time = time
end)

local timePos = 0

function MODE:HUDPaint()
	local UI = hg.InvUI
	local C = UI.Col

	if NextWave_Time > CurTime() then
		timePos = Lerp( FrameTime()*5, timePos, 1-math.min((NextWave_Time - CurTime())/1,1) )
		local time = string.FormattedTime(NextWave_Time - CurTime())
		time.s = (time.s < 10 and "0" or "")..time.s
		time.m = (time.m < 10 and "0" or "")..time.m

		local bw, bh = ScreenScaleH(105), ScreenScaleH(15)
		local bx, by = sw * 0.5 - bw * 0.5, sh * (0.9 + timePos)

		surface.SetDrawColor(C.bg.r, C.bg.g, C.bg.b, C.bg.a)
		surface.DrawRect(bx, by, bw, bh)
		surface.SetDrawColor(C.border.r, C.border.g, C.border.b, C.border.a)
		surface.DrawOutlinedRect(bx, by, bw, bh, 1)
		surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, C.accent.a)
		surface.DrawRect(bx, by, ScreenScaleH(2), bh)

		local p = ScreenScaleH(7)
		draw.SimpleText("NEXT WAVE", "HGInv_Tag", bx + p, by + bh * 0.5, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(time.m .. ":" .. time.s, "HGInv_Item", bx + bw - p, by + bh * 0.5, C.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

    local t = CurTime() - zb.ROUND_START
    if t > 8.5 then return end
	if not lply:Alive() then return end

    local playerRole = lply:GetNWString("PlayerRole", "Refugee")
    local teamInfo = teams[lply:Team()] or teams[1]

    zb.Intro.Draw(t, {
        label = "Defense Operation",
        title = "NPC Defense",
        role = {text = "You are a " .. playerRole .. ".", color = teamInfo.color1},
        rules = teamInfo.objective,
    })
end


net.Receive("defense_highlight_last_npcs", function()
    local npcs = net.ReadTable()
    highlightNPCs = {}
    
    for _, entIndex in ipairs(npcs) do
        local ent = Entity(entIndex)
        if IsValid(ent) then
            highlightNPCs[entIndex] = ent
        end
    end
end)



hook.Add("SetupOutlines", "HighlightLastNPCs", function(outline_Add)

    for entIndex, npc in pairs(highlightNPCs) do
        if not IsValid(npc) then
            highlightNPCs[entIndex] = nil
            continue
        end
        
        outline_Add(npc, Color(255, 50, 50), OUTLINE_MODE_BOTH)
    end
end)



local currentMusic
local musicGeneration = 0
local musicFadeUntil = 0
local lastMusicFile

local MUSIC_VOLUME_MULT = 0.4
local fadeDuration = 0.6
local fadeInterval = 0.1

local musicConvar = CreateConVar("cl_wavemusic", "1", FCVAR_ARCHIVE, "Toggle music during enemy waves.")

local function FadeOutMusic(station, duration, interval)
    if not IsValid(station) then return end

    local volume = station:GetVolume()
    local steps = math.max(1, math.floor(duration / interval))
    local stepDecrease = volume / steps

    timer.Create("MusicFadeOut", interval, steps, function()
        if not IsValid(station) then
            timer.Remove("MusicFadeOut")
            return
        end

        volume = volume - stepDecrease
        if volume <= 0 then
            station:Stop()
            timer.Remove("MusicFadeOut")
        else
            station:SetVolume(volume)
        end
    end)
end

local function StopCurrentMusic(fade)
    local station = currentMusic
    currentMusic = nil

    if not IsValid(station) then return end

    if fade then
        musicFadeUntil = CurTime() + fadeDuration
        FadeOutMusic(station, fadeDuration, fadeInterval)
    else
        timer.Remove("MusicFadeOut")
        musicFadeUntil = 0
        station:Stop()
    end
end

local function PlayMusic(musicFile)
    local generation = musicGeneration

    sound.PlayFile("sound/" .. musicFile, "", function(station)
        if not IsValid(station) then return end

        if generation ~= musicGeneration then
            station:Stop()
            return
        end

        currentMusic = station

        local musicVolume = GetConVar("snd_musicvolume"):GetFloat()
        station:SetVolume(musicVolume * MUSIC_VOLUME_MULT)
        station:Play()
        station:EnableLooping(true)
    end)
end

local function TransitionMusic(musicFile)
    lastMusicFile = musicFile
    musicGeneration = musicGeneration + 1
    local generation = musicGeneration

    local delay = 0
    if IsValid(currentMusic) then
        StopCurrentMusic(true)
        delay = fadeDuration
    elseif musicFadeUntil > CurTime() then
        delay = musicFadeUntil - CurTime()
    end

    local function start()
        if generation ~= musicGeneration then return end
        if not musicConvar:GetBool() then return end
        PlayMusic(musicFile)
    end

    if delay > 0 then
        timer.Simple(delay + 0.05, start)
    else
        start()
    end
end

local CreateEndMenu

net.Receive("npc_defense_roundend",function()
    CreateEndMenu()
    musicGeneration = musicGeneration + 1
    StopCurrentMusic()
end)


local col = Color(255,255,255,255)




BlurBackground = BlurBackground or hg.DrawBlur


if IsValid(hmcdEndMenu) then
    hmcdEndMenu:Remove()
    hmcdEndMenu = nil
end

CreateEndMenu = function()
	zb.OpenEndScreen({title = "Defense over"})
end

function MODE:RoundStart()
    if IsValid(hmcdEndMenu) then
        hmcdEndMenu:Remove()
        hmcdEndMenu = nil
    end
end


function createSupportMenu()
    local UI = hg.InvUI
    local C = UI.Col

    local frame = vgui.Create("ZFrame")
    local w, h = ScrW() * 0.24, ScrH() * 0.34
    local pad = ScreenScaleH(10)
    local head = ScreenScaleH(24)

    frame:SetSize(w, h)
    frame:Center()
    frame:SetTitle("")
    frame:SetDraggable(true)
    frame:ShowCloseButton(false)
    frame:MakePopup()

    function frame:Paint(pw, ph)
        UI.DrawBox(0, 0, pw, ph, self)
        UI.DrawHeader(pad, pad, head, "REQUEST SUPPORT", "COMMANDER", pw - pad * 2 - ScreenScaleH(24))
    end

    UI.CreateCloseButton(frame, w - pad - ScreenScaleH(11), pad + ScreenScaleH(2), ScreenScaleH(11), function()
        frame:Close()
    end)

    local list = vgui.Create("DScrollPanel", frame)
    list:SetPos(pad, head + pad)
    list:SetSize(w - pad * 2, h - head - pad * 2)
    UI.StyleScroll(list)

    local options = {
        { label = "ARMOR", desc = "Plates, helmets and vests", command = "Armor" },
        { label = "MEDICATIONS", desc = "Bandages, painkillers and blood", command = "Medications" },
        { label = "AMMUNITION", desc = "Ammo crates for the squad", command = "Ammunition" },
    }

    for _, option in ipairs(options) do
        local opt = option

        local row = vgui.Create("DButton", list)
        row:SetText("")
        row:SetTall(ScreenScaleH(20))
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, ScreenScaleH(4))

        local textCol = Color(0, 0, 0)
        local subCol = Color(0, 0, 0)

        function row:Paint(pw, ph)
            self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
            UI.DrawTile(pw, ph, self.hover)

            UI.LerpCol(textCol, self.hover, C.text, C.onAccent)
            UI.LerpCol(subCol, self.hover, C.muted, C.onAccent)

            local p = ScreenScaleH(6)
            draw.SimpleText(opt.label, "HGInv_Item", p, ph * 0.33, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.FitText(opt.desc, "HGInv_Tag", pw - p * 2), "HGInv_Tag", p, ph * 0.72, subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        row.DoClick = function()
            net.Start("RequestSupport")
            net.WriteString(opt.command)
            net.SendToServer()
            surface.PlaySound("ui/buttonclick.wav")
            frame:Close()
        end
    end
end


hook.Add("radialOptions", "CommanderSupportOptions", function()
    local ply = LocalPlayer()
    local organism = ply.organism or {}

    if ply:GetNWString("PlayerRole") == "Commander" and not organism.otrub then
        local tbl = {createSupportMenu, "Request support"}
        hg.radialOptions[#hg.radialOptions + 1] = tbl
    end
end)

net.Receive("StartWaveMusic", function()
    local musicFile = net.ReadString()

    game.RemoveRagdolls()

    TransitionMusic(musicFile)
end)

net.Receive("StopWaveMusic", function()
    musicGeneration = musicGeneration + 1
    StopCurrentMusic(true)
end)

cvars.AddChangeCallback("cl_wavemusic", function(convar_name, old_value, new_value)
    if tonumber(new_value) == 0 then
        musicGeneration = musicGeneration + 1
        StopCurrentMusic(true)
    elseif tonumber(new_value) == 1 and lastMusicFile and not IsValid(currentMusic) then
        if zb and zb.ROUND_STATE == 1 then
            musicGeneration = musicGeneration + 1
            PlayMusic(lastMusicFile)
        end
    end
end)

cvars.AddChangeCallback("snd_musicvolume", function(convar_name, old_value, new_value)
    if IsValid(currentMusic) then
        currentMusic:SetVolume(tonumber(new_value) * MUSIC_VOLUME_MULT)
    end
end)

local voteEndTime = 0
local selectedMode = nil
local voteMenu = nil
local currentSubMode = nil
local showSelectedMode = false
local selectedModeDisplayTime = 0
local selectedModeDisplayDuration = 5
local voteResults = {0, 0, 0}
local totalVotes = 0

local voteModes = {
    {
        key = 1,
        name = "STANDARD",
        desc = "Classic 6 waves of combine attacks",
        color = Color(80, 140, 255),
    },
    {
        key = 2,
        name = "EXTENDED",
        desc = "12 waves with bosses and special enemies",
        color = Color(255, 150, 60),
    },
    {
        key = 3,
        name = "ZOMBIE",
        desc = "6 waves of zombie apocalypse",
        color = Color(90, 220, 110),
    },
}

local function CreateVoteMenu()
    if IsValid(voteMenu) then
        voteMenu:Remove()
        voteMenu = nil
    end

    local UI = hg.InvUI
    local C = UI.Col

    local frame = vgui.Create("ZFrame")
    voteMenu = frame

    local w, h = ScrW() * 0.5, ScrH() * 0.72
    local pad = ScreenScaleH(10)
    local head = ScreenScaleH(26)
    local footerH = ScreenScaleH(18)

    frame:SetSize(w, h)
    frame:Center()
    frame:SetTitle("")
    frame:SetDraggable(false)
    frame:ShowCloseButton(false)
    frame:SetKeyboardInputEnabled(false)
    frame:MakePopup()

    function frame:Paint(pw, ph)
        UI.DrawBox(0, 0, pw, ph, self)
        UI.DrawHeader(pad, pad, head, "SELECT SUBMODE", "DEFENSE OPERATION", pw - pad * 2 - ScreenScaleH(24))
    end

    frame.OnRemove = function()
        voteMenu = nil
    end

    local list = vgui.Create("DScrollPanel", frame)
    list:SetPos(pad, head + pad)
    list:SetSize(w - pad * 2, h - head - pad * 3 - footerH)
    UI.StyleScroll(list)

    for _, info in ipairs(voteModes) do
        local modeInfo = info

        local row = vgui.Create("DButton", list)
        row:SetText("")
        row:SetTall(ScreenScaleH(34))
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, ScreenScaleH(4))
        row.modeInfo = modeInfo
        row.selectedFrac = 0

        local textCol = Color(0, 0, 0)
        local subCol = Color(0, 0, 0)
        local rightCol = Color(0, 0, 0)

        function row:Paint(pw, ph)
            self.hover = Lerp(FrameTime() * 14, self.hover or 0, self:IsHovered() and 1 or 0)
            self.selectedFrac = Lerp(FrameTime() * 10, self.selectedFrac or 0, selectedMode == self.modeInfo.key and 1 or 0)

            UI.DrawTile(pw, ph, self.hover)

            local hv = math.max(self.hover, self.selectedFrac)

            surface.SetDrawColor(self.modeInfo.color.r, self.modeInfo.color.g, self.modeInfo.color.b, 255 * (0.4 + 0.6 * hv))
            surface.DrawRect(0, 0, ScreenScaleH(2), ph)

            if self.selectedFrac > 0.01 then
                surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, 255 * self.selectedFrac)
                surface.DrawRect(pw - ScreenScaleH(3), 0, ScreenScaleH(3), ph)
            end

            UI.LerpCol(textCol, self.hover, C.text, C.onAccent)
            UI.LerpCol(subCol, self.hover, C.muted, C.onAccent)
            UI.LerpCol(rightCol, self.hover, C.muted, C.onAccent)

            local p = ScreenScaleH(7)
            local textW = pw - ScreenScaleH(70) - p * 2

            draw.SimpleText(UI.FitText(self.modeInfo.name, "HGInv_Item", textW), "HGInv_Item", p, ph * 0.33, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.FitText(self.modeInfo.desc, "HGInv_Tag", textW), "HGInv_Tag", p, ph * 0.72, subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local votes = voteResults[self.modeInfo.key] or 0
            local percent = totalVotes > 0 and math.floor(votes / totalVotes * 100) or 0

            draw.SimpleText(percent .. "%", "HGInv_Item", pw - p, ph * 0.33, rightCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText(votes .. " VOTES", "HGInv_Tag", pw - p, ph * 0.72, rightCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        row.DoClick = function()
            local previousSelection = selectedMode
            if previousSelection == modeInfo.key then return end

            selectedMode = modeInfo.key
            surface.PlaySound("ui/buttonclick.wav")

            if previousSelection then
                net.Start("defense_change_vote")
                net.WriteInt(previousSelection, 4)
                net.WriteInt(modeInfo.key, 4)
                net.SendToServer()
            else
                net.Start("defense_submit_vote")
                net.WriteInt(modeInfo.key, 4)
                net.SendToServer()
            end
        end
    end

    local footer = vgui.Create("DPanel", frame)
    footer:SetPos(pad, h - pad - footerH)
    footer:SetSize(w - pad * 2, footerH)
    footer.Paint = function(self, pw, ph)
        UI.DrawTile(pw, ph, 0)

        local timeLeft = math.max(0, math.ceil(voteEndTime - CurTime()))
        local timeCol = C.text
        if timeLeft <= 10 then
            timeCol = Color(255, 90, 90)
        elseif timeLeft <= 20 then
            timeCol = Color(255, 210, 90)
        end

        local p = ScreenScaleH(6)
        draw.SimpleText("TIME LEFT", "HGInv_Tag", p, ph * 0.5, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(string.FormattedTime(timeLeft, "%02i:%02i"), "HGInv_Item", p + ScreenScaleH(38), ph * 0.5, timeCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("TOTAL VOTES  " .. totalVotes, "HGInv_Tag", pw - p, ph * 0.5, C.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    frame.Think = function()
        if IsValid(frame) and CurTime() >= voteEndTime + 2 then
            frame:Remove()
        end
    end
end

net.Receive("defense_start_vote", function()
    voteEndTime = net.ReadFloat()
    selectedMode = nil
    voteResults = {0, 0, 0}
    totalVotes = 0
    CreateVoteMenu()
end)

net.Receive("defense_vote_update", function()
    voteResults = net.ReadTable()
    totalVotes = 0
    for _, votes in pairs(voteResults) do
        totalVotes = totalVotes + votes
    end
end)

net.Receive("defense_vote_result", function()
    currentSubMode = net.ReadString()
    voteResults = net.ReadTable()
    
    if IsValid(voteMenu) then
        voteMenu:Remove()
    end
    
    surface.PlaySound("buttons/button14.wav")
end)

net.Receive("defense_show_selected_mode", function()
    local mode = net.ReadString()
    currentSubMode = mode
    showSelectedMode = true
    selectedModeDisplayTime = CurTime()
    
    if mode == "ZOMBIE" then
        surface.PlaySound("npc/zombie/zombie_alert1.wav")
    elseif mode == "EXTENDED" then
        surface.PlaySound("ambient/alarms/klaxon1.wav")
    else
        surface.PlaySound("buttons/combine_button1.wav")
    end
end)

local originalHUDPaint = MODE.HUDPaint
MODE.HUDPaint = function(self)
    if originalHUDPaint then
        originalHUDPaint(self)
    end
    
    local showFor = CurTime() - selectedModeDisplayTime
    if showSelectedMode and showFor < selectedModeDisplayDuration then
        local alpha = 255
        if showFor > selectedModeDisplayDuration - 1 then
            alpha = 255 * (1 - (showFor - (selectedModeDisplayDuration - 1)))
        end

        local modeName, description = "UNKNOWN", ""
        if currentSubMode == "STANDARD" then
            modeName, description = "STANDARD", "Classic 6 waves of combine attacks"
        elseif currentSubMode == "EXTENDED" then
            modeName, description = "EXTENDED", "12 waves with bosses and special enemies"
        elseif currentSubMode == "ZOMBIE" then
            modeName, description = "ZOMBIE", "6 waves of zombie apocalypse"
        end

        local UI = hg.InvUI
        local C = UI.Col
        local a = alpha / 255
        local bw, bh = ScrW() * 0.32, ScreenScaleH(34)
        local bx, by = ScrW() * 0.5 - bw / 2, ScrH() * 0.26

        surface.SetDrawColor(C.bg.r, C.bg.g, C.bg.b, C.bg.a * a)
        surface.DrawRect(bx, by, bw, bh)
        surface.SetDrawColor(C.border.r, C.border.g, C.border.b, C.border.a * a)
        surface.DrawOutlinedRect(bx, by, bw, bh, 1)
        surface.SetDrawColor(C.accent.r, C.accent.g, C.accent.b, C.accent.a * a)
        surface.DrawRect(bx, by, ScreenScaleH(2), bh)

        draw.SimpleText("DEFENSE SUBMODE", "HGInv_Tag", bx + ScreenScaleH(8), by + ScreenScaleH(7), Color(C.muted.r, C.muted.g, C.muted.b, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(modeName, "HGInv_Item", bx + ScreenScaleH(8), by + ScreenScaleH(18), Color(C.text.r, C.text.g, C.text.b, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(description, "HGInv_Tag", bx + bw - ScreenScaleH(8), by + bh * 0.5, Color(C.muted.r, C.muted.g, C.muted.b, 255 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    if showSelectedMode and showFor >= selectedModeDisplayDuration then
        showSelectedMode = false
    end
end




hook.Remove("radialOptions", "CommanderSupportOptions")

hook.Add("Think", "MonitorPlayerRoleChange", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    
    local currentRole = ply:GetNWString("PlayerRole", "")
    
    if not ply.lastRole then
        ply.lastRole = currentRole
    elseif ply.lastRole ~= currentRole then
        hook.Run("OnLocalPlayerRoleChanged", ply.lastRole, currentRole)
        ply.lastRole = currentRole
    end
end)


local bossWaveData = {
    active = false,
    startTime = 0,
    duration = 6, 
    fadeInTime = 0.5, 
    showTime = 5,
    fadeOutTime = 0.5, 
    scale = 0,
    targetScale = 1
}

local bossBannerColors = {
    main = Color(220, 30, 30),
    text = Color(255, 255, 255),
    background = Color(10, 10, 10, 200),
    border = Color(255, 255, 255, 90)
}


net.Receive("defense_boss_incoming", function()
    bossWaveData.active = true
    bossWaveData.startTime = CurTime()
    bossWaveData.scale = 0
    

    surface.PlaySound("ambient/alarms/razortrain_horn1.wav")
    timer.Simple(0.8, function()
        surface.PlaySound("ambient/alarms/klaxon1.wav")
    end)
end)


local function DrawBossIncomingBanner()
    if not bossWaveData.active then return end

    local elapsedTime = CurTime() - bossWaveData.startTime

    if elapsedTime > bossWaveData.duration then
        bossWaveData.active = false
        return
    end

    local alpha = 255
    if elapsedTime < bossWaveData.fadeInTime then
        alpha = 255 * (elapsedTime / bossWaveData.fadeInTime)
    elseif elapsedTime > (bossWaveData.duration - bossWaveData.fadeOutTime) then
        alpha = 255 * (1 - (elapsedTime - (bossWaveData.duration - bossWaveData.fadeOutTime)) / bossWaveData.fadeOutTime)
    end

    local UI = hg.InvUI
    local C = UI.Col
    local a = alpha / 255

    local bw, bh = ScrW() * 0.34, ScreenScaleH(46)
    local x, y = ScrW() * 0.5 - bw / 2, ScrH() * 0.2 - bh / 2

    surface.SetDrawColor(0, 0, 0, alpha * 0.18)
    surface.DrawRect(0, 0, ScrW(), ScrH())

    surface.SetDrawColor(C.bg.r, C.bg.g, C.bg.b, C.bg.a * a)
    surface.DrawRect(x, y, bw, bh)
    surface.SetDrawColor(C.border.r, C.border.g, C.border.b, C.border.a * a)
    surface.DrawOutlinedRect(x, y, bw, bh, 1)

    surface.SetDrawColor(bossBannerColors.main.r, bossBannerColors.main.g, bossBannerColors.main.b, alpha)
    surface.DrawRect(x, y, ScreenScaleH(3), bh)

    draw.SimpleText("BOSS INCOMING", "HGInv_Title", x + ScreenScaleH(10), y + ScreenScaleH(13), Color(255, 255, 255, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("PREPARE FOR A POWERFUL ENEMY", "HGInv_Tag", x + ScreenScaleH(10), y + ScreenScaleH(29), Color(C.muted.r, C.muted.g, C.muted.b, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local barH = ScreenScaleH(2)
    surface.SetDrawColor(C.line.r, C.line.g, C.line.b, C.line.a * a)
    surface.DrawRect(x, y + bh - barH, bw, barH)

    local progress = math.Clamp(1 - elapsedTime / bossWaveData.duration, 0, 1)
    surface.SetDrawColor(bossBannerColors.main.r, bossBannerColors.main.g, bossBannerColors.main.b, alpha)
    surface.DrawRect(x, y + bh - barH, bw * progress, barH)
end


hook.Add("HUDPaint", "DrawBossIncomingBanner", DrawBossIncomingBanner)


--[[concommand.Add("defense_test_boss_banner", function()
	if not LocalPlayer():IsAdmin() then return end
    bossWaveData.active = true
    bossWaveData.startTime = CurTime()
    bossWaveData.scale = 0
    

    surface.PlaySound("ambient/alarms/razortrain_horn1.wav")
    timer.Simple(0.8, function()
        surface.PlaySound("ambient/alarms/klaxon1.wav")
    end)
    
    --chat.AddText(Color(255, 50, 50), "[DEFENSE] ", Color(255, 255, 255), "Boss banner test activated!")
end)]]



