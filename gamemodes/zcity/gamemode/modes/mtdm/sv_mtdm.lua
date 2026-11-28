if CLIENT then return end

local MODE = MODE

function MODE:Intermission()
	game.CleanUpMap()
end

function MODE:GiveEquipment()
	for _, ply in ipairs(zb:CheckPlaying()) do ply:Give("weapon_hands_sh") end
end

for _, name in ipairs({"mtdm_start", "mtdm_points", "mtdm_spawn", "mtdm_votes", "mtdm_begin", "mtdm_spawned", "mtdm_trauma", "mtdm_end"}) do
	util.AddNetworkString(name)
end

function MODE:RoundStart()
	self.SpawnPoints = {}
	self.Votes = {}
	for group = 1, 4 do
		for _, point in ipairs(zb.GetMapPoints("MTDM_AudSpawn" .. group)) do
			if #self.SpawnPoints >= 255 then break end
			table.insert(self.SpawnPoints, {pos = point.pos, group = group})
		end
	end
	local players = zb:CheckPlaying()
	if #self.SpawnPoints == 0 and IsValid(players[1]) then
		self.SpawnPoints[1] = {pos = players[1]:GetPos(), group = 1}
	end
	local vagrantSpawns = zb.GetMapPoints("MTDM_VagSpawn")
	for i, ply in ipairs(players) do
		local auditor = i % 2 == 1
		ply:SetTeam(auditor and self.TEAM_AUD or self.TEAM_VAG)
		ply:Give("weapon_hands_sh")
		if auditor then
			ply:Freeze(true)
		else
			if #vagrantSpawns > 0 then ply:SetPos(vagrantSpawns[(i - 1) % #vagrantSpawns + 1].pos) end
			local pistol = ply:Give("weapon_usp")
			if IsValid(pistol) then ply:GiveAmmo(pistol:GetMaxClip1() * 4, pistol:GetPrimaryAmmoType(), true) end
		end
	end
	self.DeployAt = CurTime() + self.PrepTime
	self.Deployed = false
	net.Start("mtdm_start")
	net.Broadcast()
	net.Start("mtdm_points")
	net.WriteUInt(#self.SpawnPoints, 8)
	for _, point in ipairs(self.SpawnPoints) do
		net.WriteVector(point.pos)
		net.WriteUInt(point.group, 4)
	end
	net.WriteBool(false)
	net.Broadcast()
	net.Start("mtdm_begin")
	net.WriteFloat(self.PrepTime)
	net.Broadcast()
end

net.Receive("mtdm_spawn", function(_, ply)
	if CurrentRound() ~= MODE or zb.ROUND_STATE ~= 1 or MODE.Deployed or not MODE.SpawnPoints then return end
	if not MODE.DeployAt or CurTime() >= MODE.DeployAt then return end
	if not ply:Alive() or ply:Team() ~= MODE.TEAM_AUD then return end
	local index = net.ReadUInt(8)
	if index ~= 0 and not MODE.SpawnPoints[index] then return end
	if (ply.MTDMNextVote or 0) > CurTime() then return end
	ply.MTDMNextVote = CurTime() + 0.25
	MODE.Votes[ply] = index ~= 0 and index or nil
	local counts = {}
	for voter, vote in pairs(MODE.Votes) do
		if IsValid(voter) and voter:Alive() and voter:Team() == MODE.TEAM_AUD then
			counts[vote] = (counts[vote] or 0) + 1
		end
	end
	net.Start("mtdm_votes")
	net.WriteUInt(#MODE.SpawnPoints, 8)
	for i = 1, #MODE.SpawnPoints do net.WriteUInt(math.min(counts[i] or 0, 255), 8) end
	net.Broadcast()
end)

function MODE:Think()
	if zb.ROUND_STATE ~= 1 or self.Deployed or not self.DeployAt or CurTime() < self.DeployAt then return end
	self.Deployed = true
	local offset = 0
	for _, ply in ipairs(zb:CheckPlaying()) do
		if ply:Team() ~= self.TEAM_AUD then continue end
		local point = self.SpawnPoints[self.Votes[ply]] or self.SpawnPoints[1]
		if point then
			local pos = point.pos + Vector((offset % 4) * 40, math.floor(offset / 4) * 40, 0)
			local trace = util.TraceHull({start = pos, endpos = pos, mins = ply:OBBMins(), maxs = ply:OBBMaxs(), filter = ply, mask = MASK_PLAYERSOLID})
			if not trace.Hit then ply:SetPos(pos) end
		end
		offset = offset + 1
		ply:Freeze(false)
		local rifle = ply:Give("weapon_m4a1")
		if IsValid(rifle) then ply:GiveAmmo(rifle:GetMaxClip1() * 3, rifle:GetPrimaryAmmoType(), true) end
	end
	net.Start("mtdm_spawned")
	net.Broadcast()
end

function MODE:ShouldRoundEnd()
	if not self.Deployed then return false end
	local teams = zb:CheckAliveTeams()
	return #(teams[self.TEAM_AUD] or {}) == 0 or #(teams[self.TEAM_VAG] or {}) == 0
		or CurTime() >= zb.ROUND_START + self.ROUND_TIME
end

function MODE:EndRound()
	local teams = zb:CheckAliveTeams()
	local auditors, vagrants = #(teams[self.TEAM_AUD] or {}), #(teams[self.TEAM_VAG] or {})
	local winner = vagrants > 0 and self.TEAM_VAG or (auditors > 0 and self.TEAM_AUD or 2)
	for _, ply in player.Iterator() do ply:Freeze(false) end
	net.Start("mtdm_end")
	net.WriteUInt(winner, 4)
	net.Broadcast()
	self.DeployAt = nil
end
