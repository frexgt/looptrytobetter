-- "addons\\loop\\lua\\initpost\\menu-n-derma\\derma\\cl_menumusic.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MG = {}
MG.Layers = {}
MG.Active = false
MG.Target = nil
MG.NextTry = 0

local FADE_TIME = 0.5
local VOL_MENU = 0.5

function MG:AddLayer(name, file)
	if MG.Layers[name] then return end

	MG.Layers[name] = {file = file, station = nil, vol = 0}
end

function MG:Play(name)
	local layer = MG.Layers[name]
	if not layer or IsValid(layer.station) then return end

	sound.PlayFile("sound/" .. layer.file, "noblock noplay", function(station)
		if not IsValid(station) then return end

		station:EnableLooping(true)
		station:SetVolume(0)
		station:SetTime(0)
		station:Play()

		layer.station = station
	end)
end

function MG:Open()
    if MG.Active then return end

    MG.Active = true
    MG.Target = "esc"
    MG.NextTry = 0

    for name in pairs(MG.Layers) do
        MG:Play(name)
    end
end

function MG:Close()
	if not MG.Active then return end

	MG.Active = false
	MG.Target = nil
end

function MG:SetTarget(name)
	if not MG.Active then return end

	MG.Target = name
end

MG:AddLayer("esc", "other/escmenu.MP3")

hg.MenuMusic = MG

hook.Add("Think", "MenuMusicESC", function()
	local menuOpen = IsValid(MainMenu) and MainMenu:IsVisible()

	if menuOpen then
		if not MG.Active then MG:Open() end
	else
		MG:Close()
	end
end)

hook.Add("Think", "MenuMusicFade", function()
	local targetName = MG.Active and MG.Target or nil

	for name, layer in pairs(MG.Layers) do
		if IsValid(layer.station) then
			local want = (name == targetName) and VOL_MENU or 0
			layer.vol = Lerp(FrameTime() * (1 / FADE_TIME), layer.vol, want)

			if layer.vol < 0.01 and not MG.Active then
				layer.station:Stop()
				layer.station = nil
			else
				layer.station:SetVolume(layer.vol)
			end
		elseif MG.Active and CurTime() >= MG.NextTry then
			MG.NextTry = CurTime() + 1
			MG:Play(name)
		end
	end
end)