if CLIENT then return end

local MODE = MODE

function MODE:Intermission()
	game.CleanUpMap()
end

function MODE:GiveEquipment()
	for _, ply in ipairs(zb:CheckPlaying()) do ply:Give("weapon_hands_sh") end
end

MODE.randomSpawns = true
MODE.Chance = 0.02
MODE.ROUND_TIME = MODE.ZoneDelay + MODE.ZoneTime + 30
MODE.GuiltDisabled = true
MODE.LootSpawn = true

for _, name in ipairs({"dz_start", "dz_drop", "dz_end"}) do util.AddNetworkString(name) end

function MODE:CanLaunch()
	return #player.GetAll() >= 2 and #zb.GetMapPoints("RandomSpawns") >= 2
end

function MODE:RoundStart()
	local alive = zb:CheckAlive()
	self.ZoneCenter = Vector()
	self.ZoneRadius = 512
	for _, ply in ipairs(alive) do
		self.ZoneCenter:Add(ply:GetPos())
		ply:SetNWFloat("dzChipStart", 0)
	end
	if #alive > 0 then self.ZoneCenter:Div(#alive) end
	for _, ply in ipairs(alive) do
		self.ZoneRadius = math.max(self.ZoneRadius, ply:GetPos():Distance(self.ZoneCenter) + 256)
	end
	self.NextZoneTick = 0
	self.NextDrop = CurTime() + self.ZoneDelay
	for i, point in ipairs(zb.GetMapPoints("RandomSpawns")) do
		if i > 32 then break end
		local crate = ents.Create("zb_dz_case")
		if IsValid(crate) then
			crate:SetTier(i % 4 == 0 and "light_weapon" or "pistol")
			crate:SetPos(point.pos + Vector(0, 0, 12))
			crate:Spawn()
		end
	end
	net.Start("dz_start")
	net.WriteVector(self.ZoneCenter)
	net.WriteFloat(self.ZoneRadius)
	net.Broadcast()
end

function MODE:Think()
	if zb.ROUND_STATE ~= 1 or not self.ZoneCenter or CurTime() < self.NextZoneTick then return end
	self.NextZoneTick = CurTime() + 1
	local radius = self.GetZoneRadius()
	if CurTime() >= self.NextDrop then
		self.NextDrop = CurTime() + 60
		local points = {}
		for _, point in ipairs(zb.GetMapPoints("RandomSpawns")) do
			if point.pos:DistToSqr(self.ZoneCenter) <= radius * radius then table.insert(points, point) end
		end
		local point = table.Random(points)
		if point then
			local crate = ents.Create("zb_dz_case")
			if IsValid(crate) then
				local trace = util.TraceLine({start = point.pos + Vector(0, 0, 32), endpos = point.pos + Vector(0, 0, 900), mask = MASK_SOLID_BRUSHONLY})
				crate:SetTier("paradrop")
				crate:SetPos(trace.HitPos - Vector(0, 0, 24))
				crate:Spawn()
				crate:StartParadrop()
				net.Start("dz_drop")
				net.WriteVector(point.pos)
				net.Broadcast()
			end
		end
	end
	for _, ply in ipairs(zb:CheckAlive()) do
		if ply:GetPos():DistToSqr(self.ZoneCenter) > radius * radius then
			local started = ply:GetNWFloat("dzChipStart", 0)
			if started == 0 then
				ply:SetNWFloat("dzChipStart", CurTime())
			elseif CurTime() >= started + self.ChipTime then
				ply:TakeDamage(10, game.GetWorld(), game.GetWorld())
			end
		elseif ply:GetNWFloat("dzChipStart", 0) ~= 0 then
			ply:SetNWFloat("dzChipStart", 0)
		end
	end
end

function MODE:ShouldRoundEnd()
	return #zb:CheckAlive() <= 1 or CurTime() >= zb.ROUND_START + self.ROUND_TIME
end

function MODE:EndRound()
	local alive = zb:CheckAlive()
	net.Start("dz_end")
	net.WriteEntity(#alive == 1 and alive[1] or NULL)
	net.Broadcast()
	self.ZoneCenter, self.ZoneRadius = nil, nil
	for _, ply in player.Iterator() do ply:SetNWFloat("dzChipStart", 0) end
end
