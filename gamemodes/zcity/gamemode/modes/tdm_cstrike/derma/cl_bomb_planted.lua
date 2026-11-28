-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike\\derma\\cl_bomb_planted.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
net.Receive("bomb_planted", function()
	local CS = zb.CS
	CS.ShowBanner("THE BOMB HAS BEEN PLANTED", nil, Color(235, 80, 70), 4, 0)
	surface.PlaySound("buttons/blip1.wav")
end)
