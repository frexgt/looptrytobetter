-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_cotard.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local cotardStation
local cotardRequest
local cotardLerp = 0

local volume = 0.6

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

local function stopCotard()
	if IsValid(cotardStation) then cotardStation:Stop() end
	cotardStation = nil
	cotardRequest = nil
	cotardLerp = 0
end

local function updateSound(active)
	if active then
		if not cotardRequest and (not IsValid(cotardStation) or cotardStation:GetState() != GMOD_CHANNEL_PLAYING) then
			local request = {}
			cotardRequest = request
			sound.PlayFile("sound/organism/smth.MP3", "noblock noplay", function(station)
				if cotardRequest ~= request then
					if IsValid(station) then station:Stop() end
					return
				end
				cotardRequest = nil
				if IsValid(station) then
					station:SetVolume(0)
					station:Play()
					station:EnableLooping(true)
					cotardStation = station
				end
			end)
		end

		if IsValid(cotardStation) then
			cotardStation:SetVolume(math.Approach(cotardStation:GetVolume(), volume * (hg.laststandDuck or 1) * (hg.incapDuck or 1), FrameTime() * 0.4))
		end
	else
		cotardRequest = nil
		if IsValid(cotardStation) then
			cotardStation:SetVolume(math.Approach(cotardStation:GetVolume(), 0, FrameTime() * 0.3))
			if cotardStation:GetVolume() <= 0.01 then
				cotardStation:Stop()
				cotardStation = nil
			end
		end
	end
end

hook.Add("Post Post Processing", "organism-cotard", function()
	if not IsValid(lply) or not lply:Alive() then stopCotard() return end

	local org = lply.new_organism or lply.organism
	if not istable(org) then stopCotard() return end

	local active = (org.cotard or 0) > 0
	updateSound(active)

	cotardLerp = LerpFT(0.01, cotardLerp, active and 1 or 0)
	if cotardLerp <= 0.01 then return end

	local k = cotardLerp

	tab["$pp_colour_colour"] = 1 - 0.55 * k
	tab["$pp_colour_contrast"] = 1 - 0.1 * k
	tab["$pp_colour_brightness"] = -0.04 * k
	tab["$pp_colour_addg"] = 0.015 * k
	DrawColorModify(tab)
end)

hook.Add("Player_Death", "organism-cotard", function(ply)
	if ply == lply then stopCotard() end
end)

hook.Add("Player Spawn", "organism-cotard", function(ply)
	if ply == lply then stopCotard() end
end)
