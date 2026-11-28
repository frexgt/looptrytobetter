-- "addons\\loop\\lua\\autorun\\footstep_landingsounds.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local sounds = {
	default = {"footsteps/landing/light/stone-01.ogg", "footsteps/landing/light/stone-02.ogg", "footsteps/landing/light/stone-03.ogg"},
	metal = {"footsteps/landing/light/metal-01.ogg", "footsteps/landing/light/metal-02.ogg", "footsteps/landing/light/metal-03.ogg"},
	vent = {"footsteps/landing/light/metallight-01.ogg", "footsteps/landing/light/metallight-02.ogg", "footsteps/landing/light/metallight-03.ogg"},
	dirt = {"footsteps/landing/light/dirt-01.ogg", "footsteps/landing/light/dirt-02.ogg", "footsteps/landing/light/dirt-03.ogg"},
	sand = {"footsteps/landing/light/sand-01.ogg", "footsteps/landing/light/sand-02.ogg", "footsteps/landing/light/sand-03.ogg"},
	grass = {"footsteps/landing/light/grass-01.ogg", "footsteps/landing/light/grass-02.ogg", "footsteps/landing/light/grass-03.ogg", "footsteps/landing/light/grass-04.ogg"},
	gravel = {"footsteps/landing/light/gravel-01.ogg", "footsteps/landing/light/gravel-02.ogg", "footsteps/landing/light/gravel-03.ogg", "footsteps/landing/light/gravel-04.ogg"},
	glass = {"physics/glass/glass_sheet_impact_soft1.wav", "physics/glass/glass_sheet_impact_soft2.wav", "physics/glass/glass_sheet_impact_soft3.wav"},
	snow = {"footsteps/landing/light/snow-01.ogg", "footsteps/landing/light/snow-02.ogg", "footsteps/landing/light/snow-03.ogg", "footsteps/landing/light/snow-04.ogg"},
	wood = {"footsteps/landing/light/wood-01.ogg", "footsteps/landing/light/wood-02.ogg", "footsteps/landing/light/wood-03.ogg"},
	tile = {"footsteps/landing/light/tile-01.ogg", "footsteps/landing/light/tile-02.ogg", "footsteps/landing/light/tile-03.ogg"},
	mud = {"footsteps/landing/light/mud-01.ogg", "footsteps/landing/light/mud-02.ogg", "footsteps/landing/light/mud-03.ogg"},
	water = {"footsteps/landing/light/water-new-01.ogg", "footsteps/landing/light/water-new-02.ogg", "footsteps/landing/light/water-new-03.ogg"}
}

local materials = {
	[MAT_METAL] = "metal",
	[MAT_GRATE] = "vent",
	[MAT_DIRT] = "dirt",
	[MAT_SAND] = "sand",
	[MAT_WOOD] = "wood",
	[MAT_SLOSH] = "mud",
	[MAT_GLASS] = "glass",
	[MAT_GRASS] = "grass",
	[MAT_TILE] = "tile"
}

if MAT_GRAVEL then materials[MAT_GRAVEL] = "gravel" end
if MAT_SNOW then materials[MAT_SNOW] = "snow" end

hook.Add("OnPlayerHitGround", "LoopLandingSounds", function(ply, inWater, onFloater, speed)
	if onFloater or not ply:IsOnGround() or speed < 200 then return end

	local time = CurTime()
	if (ply.nextLandingSound or 0) > time then return end
	ply.nextLandingSound = time + 0.15

	local material = "default"
	if inWater then
		material = "water"
	else
		local tr = util.TraceLine({
			start = ply:GetPos() + Vector(0, 0, 10),
			endpos = ply:GetPos() - Vector(0, 0, 20),
			filter = ply
		})
		material = materials[tr.MatType] or material
	end

	local list = sounds[material] or sounds.default
	sound.Play(list[math.random(#list)], ply:GetPos(), 75, 100, 1)
end)
