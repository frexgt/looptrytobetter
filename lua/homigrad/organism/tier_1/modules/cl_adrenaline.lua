-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\cl_adrenaline.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local station
local targetVolume = 0
local targetRate = 1
local loading = false

local function stopStation()
	if IsValid(station) then
		station:Stop()
	end

	station = nil
	loading = false
end

local function startStation()
	if IsValid(station) or loading then return end

	loading = true
	sound.PlayFile("sound/organism/adrenalineloop.MP3", "noblock noplay", function(channel)
		loading = false

		if not IsValid(channel) then return end
		if targetVolume <= 0 then
			channel:Stop()
			return
		end

		station = channel
		channel:EnableLooping(true)
		channel:SetVolume(0)
		channel:SetPlaybackRate(targetRate)
		channel:Play()
	end)
end

hook.Add("Think", "hg.AdrenalineAmbient", function()
	if not IsValid(lply) then return end

	local org = lply:Alive() and lply.organism
	if org and org.otrub then
		targetVolume = 0
		stopStation()
		return
	end

	local laststand = lply.new_organism and lply.new_organism.laststand
	local adrenaline = org and not org.otrub and math.Clamp(org.adrenaline or 0, 0, 5) or 0
	local intensity = adrenaline / 5

	targetVolume = (adrenaline > 0.01 and Lerp(intensity, 0.20, 0.70) or 0) * (laststand and 0.3 or 1)
	targetRate = Lerp(intensity, 0.80, 1.25)

	if targetVolume > 0 then
		startStation()
	end

	if not IsValid(station) then return end

	local volume = Lerp(math.Clamp(FrameTime() * 5, 0, 1), station:GetVolume(), targetVolume)
	station:SetVolume(volume)
	station:SetPlaybackRate(Lerp(math.Clamp(FrameTime() * 5, 0, 1), station:GetPlaybackRate(), targetRate))

	if targetVolume <= 0 and volume <= 0.01 then
		stopStation()
	end
end)

local radialMat = Material("effects/shaders/loop_radialblur")
local radialMax = 0.25
local radialK = 0

hook.Add("Post Post Processing", "hg.AdrenalineBlur", function()
	if not IsValid(lply) then return end

	local org = lply:Alive() and lply.organism
	local adrenaline = org and org.brain and not org.otrub and math.Clamp(org.adrenaline or 0, 0, 5) or 0
	radialK = LerpFT(0.03, radialK, adrenaline / 5 * radialMax)
	if radialK < 0.02 then return end

	local beat = (1 - (CurTime() * math.Clamp(org and org.heartbeat or 90, 40, 220) / 60) % 1) ^ 3
	radialMat:SetFloat("$c0_x", radialK)
	radialMat:SetFloat("$c0_y", 0.5)
	radialMat:SetFloat("$c0_z", 0.5)
	radialMat:SetFloat("$c0_w", beat)
	render.UpdateScreenEffectTexture()
	render.SetMaterial(radialMat)
	render.DrawScreenQuad()
end)
