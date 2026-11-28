ZCBlood = ZCBlood or {}

local dropShapes = {1, 2, 3, 4, 6, 7, 8, 9, 10, 11}
local arterialShapes = {1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13}

ZCBlood.DecalMap = {}

for tier = 1, 5 do
	local normal, arterial = {}, {}
	for _, shape in ipairs(dropShapes) do
		local path = "zcblood/drops/drop" .. shape .. "_" .. tier
		if not Material(path):IsError() then normal[#normal + 1] = path end
	end
	for _, shape in ipairs(arterialShapes) do
		local path = "zcblood/drops/adrop" .. shape .. "_" .. tier
		if not Material(path):IsError() then arterial[#arterial + 1] = path end
	end

	if #normal > 0 then
		game.AddDecal("ZCBlood.Normal" .. tier, normal)
		ZCBlood.DecalMap["Normal.Blood2" .. tier] = "ZCBlood.Normal" .. tier
	end
	if #arterial > 0 then
		game.AddDecal("ZCBlood.Arterial" .. tier, arterial)
		ZCBlood.DecalMap["Arterial.Blood2" .. tier] = "ZCBlood.Arterial" .. tier
	end
end

game.AddDecal("ZCBlood.PrintLeft", "zcblood/footprints/left")
game.AddDecal("ZCBlood.PrintRight", "zcblood/footprints/right")
