-- "addons\\loop\\lua\\homigrad\\new_appearance\\derma\\cl_menumusic_appearance.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hook.Add("Think", "MenuMusicAppearance", function()
	if not hg.MenuMusic then return end

	if not hg.MenuMusic.Layers.appearance then
		hg.MenuMusic:AddLayer("appearance", "other/appearancemenu.MP3")
	end

	hg.MenuMusic:SetTarget(IsValid(zpan) and zpan:IsVisible() and "appearance" or "esc")
end)