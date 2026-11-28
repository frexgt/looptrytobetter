-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_painsounds.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local sounds = {
	pain = {path = "sound/organism/pain.MP3", randomStart = 139},
	agony = {path = "sound/organism/agony.MP3"},
	otrub = {path = "sound/organism/painotrub.MP3"},
}

local painLerp = 0
local agonyLerp = 0
local painPitch = 1

local function ensure(snd)
	if snd.loading or (IsValid(snd.station) and snd.station:GetState() == GMOD_CHANNEL_PLAYING) then return end

	snd.loading = true
	sound.PlayFile(snd.path, "noblock noplay", function(station)
		snd.loading = false
		if not IsValid(station) then return end

		station:SetVolume(0)
		station:Play()
		station:EnableLooping(true)
		if snd.randomStart then station:SetTime(math.min(math.Rand(0, station:GetLength()), snd.randomStart)) end
		snd.station = station
	end)
end

local function setVolume(snd, volume)
	if volume > 0.01 then ensure(snd) end
	if IsValid(snd.station) then snd.station:SetVolume(volume) end
end

local function stopAll()
	for _, snd in pairs(sounds) do
		if IsValid(snd.station) then snd.station:Stop() end
		snd.station = nil
		snd.loading = false
	end

	painLerp = 0
	agonyLerp = 0
	painPitch = 1
end

hook.Add("Think", "organism-painsounds", function()
	if not IsValid(lply) or not lply:Alive() then stopAll() return end

	local org = lply.organism
	if not org or not org.brain then stopAll() return end

	local rawPain = (org.laststand and org.laststandPain or org.pain) or 0
	local otrub = org.otrub
	local duck = (hg.laststandDuck or 1) * (hg.incapDuck or 1)
	local critDuck = (otrub and org.critical) and 0.25 or 1

	painLerp = LerpFT(0.05, painLerp, math.max(rawPain - 15, 0) * (otrub and 0.2 or 1))
	agonyLerp = LerpFT(0.02, agonyLerp, rawPain >= 70 and 1 or 0)

	local agonyAmp = 1 + agonyLerp
	local pain = painLerp + math.ease.InOutSine(math.abs(math.cos(CurTime() * 2))) * painLerp / 2 * agonyAmp
	local loud = otrub and 0 or math.Clamp(math.Remap(pain, 0, 120, 0, 2), 0, 2)

	setVolume(sounds.pain, loud * (1 - agonyLerp) * critDuck)
	setVolume(sounds.agony, loud * 1.5 * agonyLerp * critDuck)
	setVolume(sounds.otrub, (otrub and math.Clamp(math.Remap(rawPain, 0, 120, 0, 2), 0, 2) or 0) * critDuck * duck)

	if IsValid(sounds.pain.station) then
		painPitch = LerpFT(0.05, painPitch, math.Clamp(math.Remap(pain, 40, 120, 1, 1.2), 1, 1.2))
		sounds.pain.station:SetPlaybackRate(painPitch)
	end
end)

hook.Add("Player_Death", "organism-painsounds", function(ply)
	if ply == lply then stopAll() end
end)

hook.Add("Player Spawn", "organism-painsounds", function(ply)
	if ply == lply then stopAll() end
end)
