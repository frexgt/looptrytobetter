-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\homicide\\cl_schizo.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local function CreateFonts()
	surface.CreateFont("HMCD_Schizo", {font = "ITC Garamond Book", size = ScreenScaleH(15), weight = 500, extended = true, antialias = true})
	surface.CreateFont("HMCD_SchizoBig", {font = "ITC Garamond Book", size = ScreenScaleH(26), weight = 500, extended = true, antialias = true})
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "HMCD_SchizoFonts", CreateFonts)

local LINES = {
	{"they will notice", "too quiet", "why are you waiting", "someone is watching", "it's been too long"},
	{"do it", "you need this", "nobody will miss them", "look behind you", "they know what you are", "one of them. now."},
	{"DO IT", "you are wasting it", "it is still hungry", "your hands are shaking", "they are laughing at you", "if not them"},
	{"then you", "end it", "there is another way", "you know what to do", "it is an option", "just once more"},
}

local WHISPER_DELAY = {{30, 45}, {14, 22}, {6, 10}, {2.5, 4}}
local SOUND_DELAY = {nil, {20, 35}, {10, 18}, {5, 9}}
local STEP_DELAY = {nil, {16, 30}, {8, 15}, {5, 9}}
local GLITCH_DELAY = {nil, nil, {5, 9}, {2.5, 5}}
local MAX_ALPHA = {0.3, 0.45, 0.65, 0.85}

local stage = 0
local level = 0
local glitch = 0
local whispers = {}
local nextWhisper, nextSound, nextStep, nextGlitch = 0, 0, 0, 0

local function Delay(range)
	return range and math.Rand(range[1], range[2])
end

local function Schedule(now)
	nextWhisper = now + (Delay(WHISPER_DELAY[stage]) or 0)
	nextSound = now + (Delay(SOUND_DELAY[stage]) or math.huge)
	nextStep = now + (Delay(STEP_DELAY[stage]) or math.huge)
	nextGlitch = now + (Delay(GLITCH_DELAY[stage]) or math.huge)
end

net.Receive("hmcd_schizo", function()
	local new = net.ReadUInt(3)
	if new == stage then return end
	stage = new
	if stage == 0 then whispers = {} end
	Schedule(CurTime())
	if stage > 0 then nextWhisper = CurTime() + math.Rand(1, 3) end
end)

local function SpawnWhisper(now)
	local pool = LINES[math.random(1, stage)]
	local big = stage >= 3 and math.random() < 0.3
	whispers[#whispers + 1] = {
		text = pool[math.random(#pool)],
		x = math.Rand(0.12, 0.88),
		y = math.Rand(0.14, 0.84),
		born = now,
		life = math.Rand(2.5, 4),
		font = big and "HMCD_SchizoBig" or "HMCD_Schizo",
		phase = math.Rand(0, 10),
	}
end

local function PlaySteps()
	local ply = LocalPlayer()
	local ang = EyeAngles()
	local pos = EyePos() - ang:Forward() * math.Rand(90, 170) + ang:Right() * math.Rand(-80, 80) - Vector(0, 0, 50)
	local count = math.random(2, 4)
	for i = 0, count - 1 do
		timer.Simple(i * 0.38, function()
			if not IsValid(ply) or stage < 2 then return end
			sound.Play("player/footsteps/concrete" .. math.random(1, 4) .. ".wav", pos, 65, math.random(92, 104), 0.7)
		end)
	end
end

hook.Add("Think", "HMCD_Schizo", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	if not ply:Alive() and stage > 0 then
		stage = 0
		whispers = {}
	end

	level = LerpFT(0.02, level, stage / 4)
	glitch = math.max(glitch - FrameTime() * 2.5, 0)
	if stage == 0 then return end

	local now = CurTime()
	if now >= nextWhisper then
		SpawnWhisper(now)
		nextWhisper = now + Delay(WHISPER_DELAY[stage])
	end
	if now >= nextSound then
		ply:EmitSound("other/strange.ogg", 60, math.random(92, 104), 0.06 + 0.04 * stage)
		nextSound = now + Delay(SOUND_DELAY[stage])
	end
	if now >= nextStep then
		PlaySteps()
		nextStep = now + Delay(STEP_DELAY[stage])
	end
	if now >= nextGlitch then
		glitch = 1
		nextGlitch = now + Delay(GLITCH_DELAY[stage])
	end
end)

local colorMod = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0,
}

hook.Add("RenderScreenspaceEffects", "HMCD_Schizo", function()
	if level < 0.01 and glitch <= 0 then return end

	colorMod["$pp_colour_colour"] = 1 - level * 0.65
	colorMod["$pp_colour_contrast"] = 1 + level * 0.25 + glitch * 0.3
	colorMod["$pp_colour_brightness"] = -level * 0.05 - glitch * 0.04
	DrawColorModify(colorMod)

	if glitch > 0 then
		DrawMotionBlur(0.15, glitch * 0.85, 0.01)
		DrawSharpen(glitch * 2.5, 1.3)
	end
end)

local gradU = Material("vgui/gradient-u")
local gradD = Material("vgui/gradient-d")
local gradL = Material("vgui/gradient-l")
local gradR = Material("vgui/gradient-r")
local textCol = Color(235, 235, 235)
local ghostCol = Color(235, 235, 235)

local function DrawVignette(w, h, a)
	local edge = h * 0.35
	surface.SetDrawColor(0, 0, 0, a)
	surface.SetMaterial(gradU)
	surface.DrawTexturedRect(0, 0, w, edge)
	surface.SetMaterial(gradD)
	surface.DrawTexturedRect(0, h - edge, w, edge)
	surface.SetMaterial(gradL)
	surface.DrawTexturedRect(0, 0, edge, h)
	surface.SetMaterial(gradR)
	surface.DrawTexturedRect(w - edge, 0, edge, h)
end

hook.Add("HUDPaint", "HMCD_Schizo", function()
	local w, h = ScrW(), ScrH()
	local now = CurTime()

	if level > 0.01 then
		local pulse = stage >= 3 and (0.5 + 0.5 * math.sin(now * (1.5 + stage))) or 0
		DrawVignette(w, h, math.min(level * 210 + pulse * 40 + glitch * 60, 255))
	end

	if #whispers == 0 then return end
	local maxAlpha = MAX_ALPHA[math.max(stage, 1)]
	local shake = stage >= 3 and ScreenScaleH(0.6) or 0

	for i = #whispers, 1, -1 do
		local wh = whispers[i]
		local t = now - wh.born
		if t > wh.life then
			table.remove(whispers, i)
		else
			local fade = math.min(t / 0.6, 1, (wh.life - t) / 1)
			local a = 255 * maxAlpha * math.Clamp(fade, 0, 1)
			local x = w * wh.x + math.sin(now * 0.7 + wh.phase) * ScreenScaleH(3) + math.Rand(-shake, shake)
			local y = h * wh.y + math.cos(now * 0.5 + wh.phase) * ScreenScaleH(2) + math.Rand(-shake, shake)

			ghostCol.a = a * 0.3
			draw.SimpleText(wh.text, wh.font, x + ScreenScaleH(2) * math.sin(now * 3 + wh.phase), y + ScreenScaleH(1), ghostCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			textCol.a = a
			draw.SimpleText(wh.text, wh.font, x, y, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end)
