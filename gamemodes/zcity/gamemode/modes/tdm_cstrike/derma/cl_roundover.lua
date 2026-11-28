-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike\\derma\\cl_roundover.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
net.Receive("CS_Roundover", function()
	local CS = zb.CS
	local winner = net.ReadUInt(2)
	local reason = net.ReadString()
	CS.ct = net.ReadUInt(6)
	CS.t = net.ReadUInt(6)
	CS.matchOver = net.ReadBool()

	local title = winner == 3 and "ROUND DRAW" or (CS.TeamNames[winner] .. " WIN")
	CS.ShowBanner(title, reason ~= "" and reason or nil, CS.TeamColor(winner), 6, winner ~= 3 and winner or nil)

	if lply and lply:Team() == winner then
		surface.PlaySound("buttons/bell1.wav")
	end

	if CS.matchOver and zb.StartRoundEndEffect then
		zb.StartRoundEndEffect(true)
	end
end)
