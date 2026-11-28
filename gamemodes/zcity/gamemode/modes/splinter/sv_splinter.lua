if CLIENT then return end

local MODE = MODE

function MODE:Intermission()
	game.CleanUpMap()
end

function MODE:GiveEquipment()
	for _, ply in ipairs(zb:CheckPlaying()) do ply:Give("weapon_hands_sh") end
end

MODE.name = "sc"
MODE.OverrideSpawn = true
MODE.GuiltDisabled = true

for _, name in ipairs({"sc_start", "sc_roundend", "sc_openmenu_request", "sc_open_classmenu", "sc_buyitem"}) do
	util.AddNetworkString(name)
end

function MODE:CanLaunch()
	return #player.GetAll() >= 2 and #zb.GetMapPoints("SC_GUARD") > 0
		and #zb.GetMapPoints("SC_INTRUDER") > 0 and #zb.GetMapPoints("SC_CASE") > 0
		and #zb.GetMapPoints("SC_ESCAPE") > 0
end

function MODE:RoundStart()
	local players = zb:CheckPlaying()
	local intruder = table.Random(players)
	local guards, intruders = zb.GetMapPoints("SC_GUARD"), zb.GetMapPoints("SC_INTRUDER")
	self.Cases = {}
	self.EscapePoints = zb.GetMapPoints("SC_ESCAPE")
	self.BuyUntil = CurTime() + self.BuyTime
	self.Result = nil
	for i, ply in ipairs(players) do
		local infiltrator = ply == intruder
		local points = infiltrator and intruders or guards
		ply:SetTeam(infiltrator and 0 or 1)
		ply:SetNWBool("sc-havecase", false)
		ply:SetNWBool("sc-canselect", not infiltrator)
		if #points > 0 then ply:SetPos(points[(i - 1) % #points + 1].pos) end
		ply:Give("weapon_hands_sh")
		ply:Give(infiltrator and "weapon_usp" or "weapon_glock18c")
	end
	for _, point in ipairs(zb.GetMapPoints("SC_CASE")) do
		local case = ents.Create("ent_sc_case")
		if IsValid(case) then
			case:SetPos(point.pos)
			case:Spawn()
			table.insert(self.Cases, case)
		end
	end
	net.Start("sc_start")
	net.WriteString("infiltration")
	net.Broadcast()
end

local function CanBuy(ply)
	return CurrentRound() == MODE and zb.ROUND_STATE == 1 and MODE.BuyUntil and CurTime() < MODE.BuyUntil
		and ply:Alive() and ply:Team() == 1 and ply:GetNWBool("sc-canselect", false)
end

net.Receive("sc_openmenu_request", function(_, ply)
	if not CanBuy(ply) then return end
	if (ply.SCNextMenu or 0) > CurTime() then return end
	ply.SCNextMenu = CurTime() + 0.5
	net.Start("sc_open_classmenu")
	net.Send(ply)
end)

net.Receive("sc_buyitem", function(_, ply)
	if not CanBuy(ply) then return end
	local items, armor = net.ReadTable(), net.ReadTable()
	for _, set in pairs(MODE.BuySets) do
		if not table.IsEqual(items, set.ItemTable) or not table.IsEqual(armor, set.ArmorTable) then continue end
		ply:SetNWBool("sc-canselect", false)
		for _, class in ipairs(set.ItemTable) do
			local wep = ply:Give(class)
			if IsValid(wep) and wep:GetMaxClip1() > 0 then
				ply:GiveAmmo(wep:GetMaxClip1() * set.AmmoAmt, wep:GetPrimaryAmmoType(), true)
			end
		end
		hg.AddArmor(ply, set.ArmorTable)
		return
	end
end)

function MODE:ShouldRoundEnd()
	local teams = zb:CheckAliveTeams()
	local intruders = teams[0] or {}
	if #intruders == 0 or CurTime() >= zb.ROUND_START + self.ROUND_TIME then
		self.Result = "The guards win."
	elseif #(teams[1] or {}) == 0 then
		self.Result = "The infiltrator wins."
	else
		for _, ply in ipairs(intruders) do
			if not ply:GetNWBool("sc-havecase", false) then continue end
			for _, point in ipairs(self.EscapePoints or {}) do
				if ply:GetPos():DistToSqr(point.pos) <= 128 * 128 then self.Result = "The infiltrator escaped." break end
			end
		end
	end
	return self.Result ~= nil
end

function MODE:EndRound()
	for _, case in ipairs(self.Cases or {}) do if IsValid(case) then case:Remove() end end
	for _, ply in player.Iterator() do
		ply:SetNWBool("sc-havecase", false)
		ply:SetNWBool("sc-canselect", false)
	end
	net.Start("sc_roundend")
	net.WriteString(self.Result or "")
	net.Broadcast()
end
