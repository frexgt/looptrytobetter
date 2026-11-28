-- "addons\\loop\\lua\\homigrad\\playerclass\\classes\\sh_trauma.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MEDIC = player.RegClass("trauma_medic")
local PILOT = player.RegClass("trauma_pilot")

local function ApplyLook(ply, model)
	if CLIENT then return end

	ply:SetModel(model)
	ply:SetSubMaterial()

	for _, group in ipairs(ply:GetBodyGroups() or {}) do
		if not group.name then continue end
		if not string.find(string.lower(group.name), "vest") then continue end

		ply:SetBodygroup(group.id, math.min(1, math.max((group.num or 1) - 1, 0)))
	end
end

function MEDIC.Off(self)
	if CLIENT then return end
end

function MEDIC.On(self)
	if CLIENT then return end

	ApplyLook(self, "models/cheddar/cyberpunk/trauma_team/tt_medic.mdl")
end

function PILOT.Off(self)
	if CLIENT then return end
end

function PILOT.On(self)
	if CLIENT then return end

	ApplyLook(self, "models/cheddar/cyberpunk/trauma_team/tt_pilot.mdl")
end
