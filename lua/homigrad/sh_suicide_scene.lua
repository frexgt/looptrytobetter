-- "addons\\loop\\lua\\homigrad\\sh_suicide_scene.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.SuicideScene = hg.SuicideScene or {}
local SC = hg.SuicideScene

SC.STAGE_NONE = 0
SC.STAGE_INTRO = 1
SC.STAGE_AIMED = 2
SC.STAGE_ARMED = 3

SC.IntroTime = 1.5
SC.FirstLineDelay = 2
SC.SecondLineDelay = 4
SC.AimAt = 5.5
SC.ShootAt = 7
SC.CancelShotBlock = 0.6
SC.CancelGrace = 0.75

function SC.GetStage(ply)
	return IsValid(ply) and ply:GetNWInt("hg_suicide_scene", 0) or 0
end

function SC.CanShoot(ply)
	local stage = SC.GetStage(ply)
	if stage == SC.STAGE_ARMED then return true end
	return stage == SC.STAGE_NONE and ply:GetNWFloat("hg_suicide_scene_block", 0) < CurTime()
end

function SC.IsMelee(wep)
	return IsValid(wep) and wep.ismelee2 and wep.CanSuicide and true or false
end

function SC.CanUse(ply)
	if not IsValid(ply) or not ply.GetActiveWeapon then return false end
	return hg.CanSuicide(ply) or SC.IsMelee(ply:GetActiveWeapon())
end

function SC.ShotSinceArmed(ply)
	if SC.GetStage(ply) ~= SC.STAGE_ARMED then return false end
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.LastShootTime then return false end
	return wep:LastShootTime() >= ply:GetNWFloat("hg_suicide_scene_time", 0)
end

if SERVER then
	util.AddNetworkString("hg_suicide_scene_shot")

	function SC.Locked(ply, wep)
		if not IsValid(ply) or not ply.hgSuicideForced or not ply:Alive() then return false end
		return wep == nil or wep == ply.hgSuicideWeapon
	end

	local playerMeta = FindMetaTable("Player")
	SC.BaseDropWeapon = SC.BaseDropWeapon or playerMeta.DropWeapon

	function playerMeta:DropWeapon(wep, ...)
		if SC.Locked(self, IsValid(wep) and wep or self:GetActiveWeapon()) then return end
		return SC.BaseDropWeapon(self, wep, ...)
	end

	hook.Add("PlayerSwitchWeapon", "hg_suicide_scene_lock", function(ply, oldWep, newWep)
		if SC.Locked(ply) and IsValid(ply.hgSuicideWeapon) and newWep ~= ply.hgSuicideWeapon then return true end
	end)

	hook.Add("StartCommand", "hg_suicide_scene_lock", function(ply, cmd)
		if SC.Locked(ply) then cmd:RemoveKey(IN_RELOAD) end
	end)

	function SC.SetStage(ply, stage)
		ply:SetNWInt("hg_suicide_scene", stage)
		ply:SetNWFloat("hg_suicide_scene_time", CurTime())
		ply:SetNWBool("hg_suicide_force", stage == SC.STAGE_ARMED)
	end

	function SC.Start(ply)
		if not ply:Alive() or not SC.CanUse(ply) then return end
		ply.suiciding = SC.IsMelee(ply:GetActiveWeapon())
		ply.hgSuicideSceneStart = CurTime()
		ply.hgSuicideShotSent = nil
		SC.SetStage(ply, SC.STAGE_INTRO)
	end

	function SC.Cancel(ply, reason)
		ply.suiciding = false
		SC.SetStage(ply, SC.STAGE_NONE)
	end

	function SC.OnShot(ply, delay)
		if ply.hgSuicideShotSent then return end
		ply.hgSuicideShotSent = true

		net.Start("hg_suicide_scene_shot")
		net.Send(ply)

		timer.Simple(delay or 0, function()
			if IsValid(ply) and SC.GetStage(ply) == SC.STAGE_ARMED then SC.Cancel(ply) end
		end)
	end

	hook.Add("KeyPress", "hg_suicide_scene", function(ply, key)
		if key ~= IN_ATTACK then return end
		if ply.hgSuicideForced then return end
		local stage = SC.GetStage(ply)
		if stage ~= SC.STAGE_INTRO and stage ~= SC.STAGE_AIMED then return end
		if CurTime() - (ply.hgSuicideSceneStart or 0) < SC.CancelGrace then return end

		ply:SetNWFloat("hg_suicide_scene_block", CurTime() + SC.CancelShotBlock)
		SC.Cancel(ply, "LMB")
	end)

	hook.Add("Player Think", "hg_suicide_scene", function(ply)
		local stage = SC.GetStage(ply)
		if stage == SC.STAGE_NONE then return end

		if SC.ShotSinceArmed(ply) then
			SC.OnShot(ply)
			return
		end

		if not ply:Alive() then
			SC.Cancel(ply, "dead")
			return
		end

		if not SC.CanUse(ply) then
			SC.Cancel(ply, "weapon changed or reloading")
			return
		end

		local elapsed = CurTime() - (ply.hgSuicideSceneStart or CurTime())

		if stage == SC.STAGE_INTRO and elapsed >= SC.AimAt then
			ply.suiciding = true
			SC.SetStage(ply, SC.STAGE_AIMED)
		elseif stage == SC.STAGE_AIMED and elapsed >= SC.ShootAt then
			SC.SetStage(ply, SC.STAGE_ARMED)
			local wep = ply:GetActiveWeapon()
			if SC.IsMelee(wep) then return end
			local armedAt = CurTime()
			if IsValid(wep) and wep.PrimaryAttack then wep:PrimaryAttack(true) end
			local fired = not ply:Alive() or SC.GetStage(ply) ~= SC.STAGE_ARMED or (IsValid(wep) and wep.LastShootTime and wep:LastShootTime() >= armedAt)
			if fired then SC.OnShot(ply) end

			-- dry click on his own head, so he survived this game
			if ply:Alive() and IsValid(wep) and wep.LastPrimaryDryFire and wep.LastPrimaryDryFire >= armedAt then
				if hg.achievements and hg.achievements.DeadlyGambling then hg.achievements.DeadlyGambling(ply) end
			end
		elseif stage == SC.STAGE_ARMED and CurTime() - ply:GetNWFloat("hg_suicide_scene_time", 0) > 1 then
			SC.Cancel(ply, "the shot did not happen")
		end
	end)

	hook.Add("DoPlayerDeath", "hg_suicide_scene_unlock", function(ply)
		ply.hgSuicideForced = nil
		ply.hgSuicideWeapon = nil
	end)

	hook.Add("PlayerDeath", "hg_suicide_scene", function(ply)
		local stage = SC.GetStage(ply)
		if stage == SC.STAGE_ARMED then SC.OnShot(ply) end
		if stage ~= SC.STAGE_NONE then SC.Cancel(ply, "dead") end
	end)

	hook.Add("PlayerSpawn", "hg_suicide_scene", function(ply)
		SC.SetStage(ply, SC.STAGE_NONE)
	end)

	return
end

local introSound = "other/notaweaponanoption.mp3"
local aftermathSound = "sound/other/aftermath.mp3"

local function CreateFonts()
	surface.CreateFont("HGSuicideText", {font = "ITC Garamond Book", size = ScreenScaleH(28), weight = 500, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "hg_suicide_scene_fonts", CreateFonts)

local fade = 0
local textFade = 0
local textFade2 = 0
local lastStage = SC.STAGE_NONE
local wasAlive = true
local startTime = 0
local intro
local aftermath
local muteUntil = 0

local function StopIntro()
	if intro then
		intro:Stop()
		intro = nil
	end
end

local function StopAftermath()
	if IsValid(aftermath) then aftermath:Stop() end
	aftermath = nil
	muteUntil = 0
end

local lastAftermath = 0

local function PlayAftermath(source)
	if lastAftermath + 3 > CurTime() then return end
	lastAftermath = CurTime()

	StopIntro()
	StopAftermath()
	RunConsoleCommand("stopsound")
	muteUntil = CurTime() + 15

	timer.Simple(0.2, function()
		sound.PlayFile(aftermathSound, "noplay", function(station, errCode, errStr)
			if not IsValid(station) then
				surface.PlaySound("other/aftermath.mp3")
				return
			end
			aftermath = station
			station:SetVolume(1)
			station:Play()
			local length = station:GetLength()
			if length and length > 0 then muteUntil = CurTime() + length end
		end)
	end)
end

net.Receive("hg_suicide_scene_shot", function() PlayAftermath("server") end)

hook.Add("Think", "hg_suicide_scene", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local stage = SC.GetStage(ply)
	local alive = ply:Alive()

	if alive and not wasAlive then StopAftermath() end
	if SC.ShotSinceArmed(ply) then PlayAftermath("client shot") end
	if not alive and wasAlive and lastStage == SC.STAGE_ARMED then PlayAftermath("death") end
	wasAlive = alive

	if stage ~= SC.STAGE_NONE and lastStage == SC.STAGE_NONE then
		startTime = CurTime()
		StopIntro()
		intro = CreateSound(ply, introSound)
		if intro then intro:Play() end
	end

	if stage == SC.STAGE_NONE and lastStage ~= SC.STAGE_NONE then
		StopIntro()
	end

	lastStage = alive and stage or SC.STAGE_NONE

	local active = alive and stage ~= SC.STAGE_NONE
	fade = math.Approach(fade, active and 1 or 0, FrameTime() / (active and SC.IntroTime or 0.4))
	local elapsed = CurTime() - startTime
	textFade = math.Approach(textFade, (active and elapsed > SC.FirstLineDelay) and 1 or 0, FrameTime() / 1.2)
	textFade2 = math.Approach(textFade2, (active and elapsed > SC.SecondLineDelay) and 1 or 0, FrameTime() / 1.2)
end)

hook.Add("EntityEmitSound", "hg_suicide_scene", function()
	if muteUntil > CurTime() then return false end
end)

local function DrawIsolated(ply)
	local target = IsValid(ply.FakeRagdoll) and ply.FakeRagdoll or ply
	cam.Start3D()
		render.ClearDepth()
		local ok, err = pcall(function()
			target:DrawModel()
		end)
		if not ok then ErrorNoHalt(tostring(err) .. "\n") end
	cam.End3D()
end

local skyColor = Color(52, 84, 114)

local function DrawSky(alpha)
	cam.Start2D()
		surface.SetDrawColor(skyColor.r, skyColor.g, skyColor.b, 255 * alpha)
		surface.DrawRect(0, 0, ScrW(), ScrH())
	cam.End2D()
end

hook.Add("RenderScreenspaceEffects", "hg_suicide_scene", function()
	if fade <= 0 then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end

	DrawSky(fade)

	if fade > 0.05 then DrawIsolated(ply) end
end)

local outlineCol = Color(12, 22, 34, 0)
local textCol = Color(255, 255, 255, 0)
local outlineDirs = {}
for i = 0, 11 do
	local a = i / 12 * math.pi * 2
	outlineDirs[#outlineDirs + 1] = {math.cos(a), math.sin(a)}
end

local function DrawLines(lines, x, y, align, alpha, seed)
	surface.SetFont("HGSuicideText")
	local _, lineH = surface.GetTextSize("A")
	local r = math.max(1.5, ScreenScaleH(0.8))
	local t = CurTime()
	outlineCol.a = 40 * alpha
	textCol.a = 255 * alpha

	for i, line in ipairs(lines) do
		local ly = y + (i - 1) * lineH * 0.9
		local phase = seed + i * 1.7
		local cx, cy = x, ly + lineH / 2
		local s = 1 + math.sin(t * 1.1 + phase) * 0.012

		local m = Matrix()
		m:Translate(Vector(cx + math.sin(t * 0.9 + phase) * 1.2, cy + math.cos(t * 0.7 + phase), 0))
		m:Rotate(Angle(0, math.sin(t * 0.6 + phase) * 0.6, 0))
		m:Scale(Vector(s, s, 1))
		m:Translate(Vector(-cx, -cy, 0))

		cam.PushModelMatrix(m, true)
			for _, d in ipairs(outlineDirs) do
				draw.SimpleText(line, "HGSuicideText", x + d[1] * r, ly + d[2] * r, outlineCol, align, TEXT_ALIGN_TOP)
				draw.SimpleText(line, "HGSuicideText", x + d[1] * r * 2.2, ly + d[2] * r * 2.2, outlineCol, align, TEXT_ALIGN_TOP)
			end
			draw.SimpleText(line, "HGSuicideText", x, ly, textCol, align, TEXT_ALIGN_TOP)
		cam.PopModelMatrix()
	end
end

hook.Add("HUDPaint", "hg_suicide_scene", function()
	if fade <= 0 or (textFade <= 0 and textFade2 <= 0) then return end
	local w, h = ScrW(), ScrH()

	DrawLines({"This is not", "a weapon"}, w * 0.72, h * 0.1, TEXT_ALIGN_CENTER, textFade, 0)
	DrawLines({"it is an", "option"}, w * 0.22, h * 0.66, TEXT_ALIGN_CENTER, textFade2, 3.1)
end)
