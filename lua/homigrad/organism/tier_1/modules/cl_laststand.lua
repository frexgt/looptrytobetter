-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_laststand.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local lastStandStation
local lastStandLoading = false
local lastStandLerp = 0

local droneStation
local droneLoading = false
local droneFor = 0

local fadeTime = 5
local duckVolume = 0.3
local introTime = 18
local textDelay = 2.5
local typeSpeed = 14
local introColor = Color(200, 30, 30)
local introPhrases = {
	"No. Not now.",
	"Not yet. I'm not done yet.",
	"Not like this.",
	"Not today.",
	"Get up. Get up.",
	"Breathe. Just keep breathing.",
	"I don't get to stop here.",
	"One more minute. That's all I need.",
}
local introText
local introEnd = 0

local tab = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_brightness"] = 0,
	["$pp_colour_contrast"] = 1,
	["$pp_colour_colour"] = 1,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0
}

local function stopDrone()
	if IsValid(droneStation) then droneStation:Stop() end
	droneStation = nil
	droneLoading = false
	droneFor = 0
end

local function stopLastStand()
	if IsValid(lastStandStation) then lastStandStation:Stop() end
	lastStandStation = nil
	lastStandLoading = false
	lastStandLerp = 0
	stopDrone()
	hg.laststandDuck = 1
	hg.laststandIntroActive = false
end

local function introActive(org)
	return org.otrub and (org.laststandIntro or 0) > CurTime()
end

local function updateDrone(org, active)
	if active then
		if droneFor != org.laststandIntro and not droneLoading then
			droneFor = org.laststandIntro
			droneLoading = true
			if IsValid(droneStation) then droneStation:Stop() end
			sound.PlayFile("sound/organism/laststanddrone.ogg", "noblock noplay", function(station)
				droneLoading = false
				if not IsValid(station) then return end
				station:SetVolume(1)
				station:Play()
				droneStation = station
			end)
		end
	elseif IsValid(droneStation) then
		if droneStation:GetState() != GMOD_CHANNEL_PLAYING then
			stopDrone()
			return
		end

		droneStation:SetVolume(math.Approach(droneStation:GetVolume(), 0, FrameTime() * 0.5))
		if droneStation:GetVolume() <= 0.01 then stopDrone() end
	end
end

local function updateSound(active, volume)
	if active then
		if not lastStandLoading and (not IsValid(lastStandStation) or lastStandStation:GetState() != GMOD_CHANNEL_PLAYING) then
			lastStandLoading = true
			sound.PlayFile("sound/organism/laststand.mp3", "noblock noplay", function(station)
				lastStandLoading = false
				if IsValid(station) then
					station:SetVolume(0)
					station:Play()
					station:EnableLooping(true)
					lastStandStation = station
				end
			end)
		end

		if IsValid(lastStandStation) then
			lastStandStation:SetVolume(math.Approach(lastStandStation:GetVolume(), volume, FrameTime() * 0.8))
		end
	elseif IsValid(lastStandStation) then
		lastStandStation:SetVolume(math.Approach(lastStandStation:GetVolume(), 0, FrameTime() * 0.3))
		if lastStandStation:GetVolume() <= 0.01 then
			lastStandStation:Stop()
			lastStandStation = nil
		end
	end
end

hook.Add("Post Pre Post Processing", "organism-laststand", function()
	if not lply:Alive() then stopLastStand() return end

	local org = lply.new_organism or lply.organism
	if not org then return end

	local intro = introActive(org)
	hg.laststandIntroActive = intro
	updateDrone(org, intro)

	local active = org.laststand and not org.otrub
	local left = math.max((org.laststandEnd or 0) - CurTime(), 0)
	local fading = math.Clamp(left / fadeTime, 0, 1)

	updateSound(active, 0.8 * fading)

	lastStandLerp = LerpFT(0.04, lastStandLerp, active and 1 or 0)
	hg.laststandDuck = intro and 0 or Lerp(lastStandLerp * fading, 1, duckVolume)
	if lastStandLerp <= 0.01 then return end

	local k = lastStandLerp
	local beat = (math.sin(CurTime() * 4) + 1) * 0.5

	tab["$pp_colour_colour"] = 1 - 0.45 * k
	tab["$pp_colour_contrast"] = 1 + 0.2 * k
	tab["$pp_colour_addr"] = 0.03 * k * beat
	tab["$pp_colour_brightness"] = -0.15 * k * (1 - fading)
	DrawColorModify(tab)
end)

hook.Add("DrawOverlay", "organism-laststand", function()
	if not IsValid(lply) or not lply:Alive() then return end

	local org = lply.new_organism
	if not org or not introActive(org) then return end

	if introEnd != org.laststandIntro then
		introEnd = org.laststandIntro
		introText = introPhrases[math.random(#introPhrases)]
	end

	surface.SetDrawColor(0, 0, 0, 255)
	surface.DrawRect(0, 0, ScrW(), ScrH())

	local left = org.laststandIntro - CurTime()
	local passed = introTime - left - textDelay
	if passed <= 0 then return end

	local text = string.sub(introText, 1, math.floor(passed * typeSpeed))

	introColor.a = math.Clamp(math.min(passed / 0.5, left / 1.5), 0, 1) * 255
	draw.SimpleText(text, "HomigradFontLarge", ScrW() / 2, ScrH() / 2, introColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

hook.Add("Player_Death", "organism-laststand", function(ply)
	if ply == lply then stopLastStand() end
end)

hook.Add("Player Spawn", "organism-laststand", function(ply)
	if ply == lply then stopLastStand() end
end)
