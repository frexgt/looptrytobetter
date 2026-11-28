-- "addons\\loop\\lua\\homigrad\\cl_loop_deathcam.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local deathcamVar = CreateClientConVar("hg_loop_deathcam", "1", true, false, "LOOP rewind cutscene on death", 0, 1)

local FRAME_COUNT = 60
local CAPTURE_RATE = 1 / 12
local RT_W, RT_H = 512, 288
local MIN_FRAMES = 12

local HOLD = 0.5
local REWIND = 3.2
local FLASH = 0.35
local LOGO = 2.6
local FADE = 0.8
local TOTAL = HOLD + REWIND + FLASH + LOGO + FADE

local rewindSound = "other/rewind.wav"
local againSound = "other/itbegins.mp3"

local frames = {}
local head = 0
local stored = 0
local nextCapture = 0

local playing = false
local playStart = 0
local order = {}
local wasAlive = true
local againPlayed = false
local suppressUntil = 0

net.Receive("hg_suppress_deathfx", function()
	suppressUntil = RealTime() + net.ReadFloat()
end)

local frameMat = CreateMaterial("hg_loop_rewind_frame", "UnlitGeneric", {
	["$basetexture"] = "color/white",
	["$vertexcolor"] = 1,
	["$vertexalpha"] = 1,
	["$ignorez"] = 1
})
local backgroundMat = Material("vgui/loopcutscene.png", "smooth")

local function CreateFonts()
	surface.CreateFont("HGLoopOSD", {font = "Courier New", size = ScreenScaleH(14), weight = 800, antialias = true})
	surface.CreateFont("HGLoopAgain", {font = "ITC Garamond Book", size = ScreenScaleH(26), weight = 500, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "hg_loop_deathcam_fonts", CreateFonts)

local function GetFrameRT(i)
	frames[i] = frames[i] or GetRenderTargetEx("hg_loop_frame_" .. i, RT_W, RT_H, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, 0, 0, IMAGE_FORMAT_RGB888)
	return frames[i]
end

local function ResetBuffer()
	head = 0
	stored = 0
end

local function PlayIfExists(path)
	if file.Exists("sound/" .. path, "GAME") then surface.PlaySound(path) end
end

local function StartPlayback()
	order = {}
	for k = 0, stored - 1 do
		local idx = (head - k - 1) % FRAME_COUNT + 1
		order[#order + 1] = idx
	end
	playing = true
	playStart = RealTime()
	againPlayed = false
	PlayIfExists(rewindSound)
end

hook.Add("RenderScreenspaceEffects", "hg_loop_capture", function()
	if playing or not deathcamVar:GetBool() then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if RealTime() < nextCapture then return end
	nextCapture = RealTime() + CAPTURE_RATE

	head = head % FRAME_COUNT + 1
	render.UpdateScreenEffectTexture()
	render.PushRenderTarget(GetFrameRT(head))
		render.DrawTextureToScreen(render.GetScreenEffectTexture())
	render.PopRenderTarget()
	stored = math.min(stored + 1, FRAME_COUNT)
end)

hook.Add("Think", "hg_loop_deathcam", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local alive = ply:Alive()

	if wasAlive and not alive and deathcamVar:GetBool() and stored >= MIN_FRAMES and RealTime() > suppressUntil then
		StartPlayback()
	end

	if alive and not wasAlive then
		playing = false
		ResetBuffer()
	end

	wasAlive = alive

	if playing and RealTime() - playStart > TOTAL then
		playing = false
		ResetBuffer()
	end
end)

local function DrawFrame(index, glitch, w, h)
	local rt = frames[index]
	if not rt then return end
	frameMat:SetTexture("$basetexture", rt)
	surface.SetMaterial(frameMat)

	local jitter = (math.random() - 0.5) * glitch * ScreenScaleH(6)
	local split = glitch * ScreenScaleH(4)

	render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_ADD)
		surface.SetDrawColor(255, 0, 0)
		surface.DrawTexturedRect(jitter - split, 0, w, h)
		surface.SetDrawColor(0, 255, 0)
		surface.DrawTexturedRect(jitter, 0, w, h)
		surface.SetDrawColor(0, 0, 255)
		surface.DrawTexturedRect(jitter + split, 0, w, h)
	render.OverrideBlend(false)

	if glitch > 0 then
		local bandH = h * 0.07
		local bandY = (RealTime() * h * (0.4 + glitch)) % (h + bandH) - bandH
		surface.SetDrawColor(255, 255, 255, 220)
		surface.DrawTexturedRectUV(jitter + split * 5, bandY, w, bandH, 0, math.Clamp(bandY / h, 0, 1), 1, math.Clamp((bandY + bandH) / h, 0, 1))
		draw.NoTexture()
		surface.SetDrawColor(255, 255, 255, 30 * glitch)
		surface.DrawRect(0, bandY, w, bandH)
	end

	draw.NoTexture()
	surface.SetDrawColor(0, 0, 0, 70)
	for y = 0, h, 3 do
		surface.DrawRect(0, y, w, 1)
	end
end

local osdShadow = Color(0, 0, 0, 200)

local function DrawOSD(text, x, y, align, alpha)
	osdShadow.a = 200 * alpha
	draw.SimpleText(text, "HGLoopOSD", x + 2, y + 2, osdShadow, align, TEXT_ALIGN_TOP)
	draw.SimpleText(text, "HGLoopOSD", x, y, Color(255, 255, 255, 255 * alpha), align, TEXT_ALIGN_TOP)
end

local function TapeCounter(index)
	local seconds = (#order - index) * CAPTURE_RATE
	return string.format("-%02i:%05.2f", math.floor(seconds / 60), seconds % 60)
end

hook.Add("DrawOverlay", "hg_loop_deathcam", function()
	if not playing then return end
	local t = RealTime() - playStart
	local w, h = ScrW(), ScrH()
	local m = ScreenScaleH(14)
	local fadeOut = math.Clamp((t - (TOTAL - FADE)) / FADE, 0, 1)

	surface.SetDrawColor(0, 0, 0, 255 * (1 - fadeOut))
	surface.DrawRect(0, 0, w, h)

	if t < HOLD then
		DrawFrame(order[1], 0.05, w, h)
		if math.floor(t * 4) % 2 == 0 then DrawOSD("PAUSE  ||", m, m, TEXT_ALIGN_LEFT, 1) end
		DrawOSD(TapeCounter(1), w - m, m, TEXT_ALIGN_RIGHT, 1)
	elseif t < HOLD + REWIND then
		local p = (t - HOLD) / REWIND
		local eased = p * p
		local index = math.Clamp(math.floor(eased * (#order - 1)) + 1, 1, #order)
		DrawFrame(order[index], 0.3 + p * 0.7, w, h)
		DrawOSD("<< REWIND", m, m, TEXT_ALIGN_LEFT, 1)
		DrawOSD(TapeCounter(index), w - m, m, TEXT_ALIGN_RIGHT, 1)
	elseif t < HOLD + REWIND + FLASH then
		local p = (t - HOLD - REWIND) / FLASH
		surface.SetDrawColor(255, 255, 255, 255 * (1 - p))
		surface.DrawRect(0, 0, w, h)
	else
		local lt = t - HOLD - REWIND - FLASH
		local logoAlpha = math.Clamp(lt / 0.8, 0, 1) * (1 - fadeOut)
		local textAlpha = math.Clamp((lt - 0.9) / 0.8, 0, 1) * (1 - fadeOut)

		if lt > 0.9 and not againPlayed then
			againPlayed = true
			PlayIfExists(againSound)
		end

		if backgroundMat and not backgroundMat:IsError() then
			surface.SetMaterial(backgroundMat)
			surface.SetDrawColor(255, 255, 255, 255 * logoAlpha)
			surface.DrawTexturedRect(0, 0, w, h)
		end

		draw.SimpleText("again", "HGLoopAgain", w / 2, h / 2, Color(255, 255, 255, 255 * textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end)
