-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\tdm_cstrike\\derma\\cl_intermission.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
net.Receive("CS_Intermission", function()
	local CS = zb.CS
	local isT = net.ReadBool()
	local round = net.ReadInt(6)
	CS.ct = net.ReadUInt(6)
	CS.t = net.ReadUInt(6)
	CS.maxRounds = net.ReadUInt(6)
	CS.round = round
	CS.matchOver = false
	if CS.ClearKillfeed then CS.ClearKillfeed() end

	local teamID = isT and 0 or 1
	if round == 0 then
		CS.IntroStart = CurTime()
		CS.IntroTeam = teamID
		return
	end

	CS.IntroStart = nil
	CS.ShowBanner("ROUND " .. (round + 1) .. " / " .. CS.maxRounds, "YOU ARE " .. CS.TeamNames[teamID] .. "   ·   BUY TIME", CS.TeamColor(teamID), 5, teamID)
end)
