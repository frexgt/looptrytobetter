-- "addons\\loop\\lua\\homigrad\\explosives\\cl_explosion_fx.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local particles = {
	"particles/explosion_fx_ins.pcf",
	"particles/explosion_fx_ins_b.pcf",
	"particles/zcity_exp_flipbook.pcf",
	"particles/hl2mmod_explosions.pcf",
	"particles/zcity_exp_flipbook_big.pcf",
	"particles/hl2mmod_explosions_big.pcf"
}

for _, path in ipairs(particles) do
	game.AddParticles(path)
end

local small = {
	"zcity_airsplode_small3",
	"hl2mmod_explosion_grenade_Glow_Fast",
	"hl2mmod_explosion_grenade_Distortion",
	"hl2mmod_explosion_grenade_SparkShower",
	"hl2mmod_explosion_grenade_EmbersOrSomeShitIdk",
	"hl2mmod_explosion_grenade_FlameTrailsNew",
	"hl2mmod_explosion_grenade_Shit"
}

local pipebomb = {
	"zcity_exp_flipbook_main",
	"jpcf_impact_dirt_debris_s3",
	"jpcf_impact_shockwave_s3",
	"hl2mmod_explosion_grenade_Glow_Fast",
	"hl2mmod_explosion_grenade_Distortion",
	"hl2mmod_explosion_grenade_SparkShower",
	"hl2mmod_explosion_grenade_EmbersOrSomeShitIdk"
}

local large = {
	"zcity_airsplode_small3",
	"hl2mmod_explosion_rpg",
	"hl2mmod_explosion_grenade_Glow_Fast",
	"hl2mmod_explosion_grenade_Distortion",
	"hl2mmod_explosion_grenade_SparkShower",
	"hl2mmod_explosion_grenade_EmbersOrSomeShitIdk",
	"hl2mmod_explosion_grenade_FlameTrailsNew",
	"hl2mmod_explosion_grenade_Shit"
}

local huge = {
	"zcity_airsplode_small3_big",
	"hl2mmod_explosion_rpg_big",
	"hl2mmod_explosion_grenade_Glow_Fast_big",
	"hl2mmod_explosion_grenade_Distortion_big",
	"hl2mmod_explosion_grenade_SparkShower_big",
	"hl2mmod_explosion_grenade_EmbersOrSomeShitIdk_big",
	"hl2mmod_explosion_grenade_FlameTrailsNew_big",
	"hl2mmod_explosion_grenade_Shit_big"
}

for _, name in ipairs(small) do
	PrecacheParticleSystem(name)
end

for _, name in ipairs(huge) do
	PrecacheParticleSystem(name)
end

for _, name in ipairs(pipebomb) do
	PrecacheParticleSystem(name)
end

for _, name in ipairs(large) do
	PrecacheParticleSystem(name)
end

local function waterBlast(pos, scale)
	local surface = util.TraceLine({
		start = pos + vector_up * 2000,
		endpos = pos,
		mask = MASK_WATER
	})

	local fx = EffectData()
	fx:SetOrigin(surface.Hit and surface.HitPos or pos)
	fx:SetNormal(vector_up)
	fx:SetScale(math.Clamp(scale * 80, 40, 250))
	fx:SetRadius(math.Clamp(scale * 80, 40, 250))
	fx:SetFlags(0)
	util.Effect("WaterSurfaceExplosion", fx, true, true)
end

local function play(list, pos, ang, scale)
	for _, name in ipairs(list) do
		local effect = CreateParticleSystemNoEntity(name, pos, ang)
		if IsValid(effect) and scale then
			effect:SetControlPoint(1, Vector(scale, scale, scale))
		end
	end
end

net.Receive("hg_explosion_fx", function()
	local pos = net.ReadVector()
	local dis = net.ReadFloat()
	local dmg = net.ReadFloat()
	local scale = net.ReadFloat()
	local kind = net.ReadString()
	local underwater = net.ReadBool()
	local effectScale = kind == "pipebomb" and 0.7 or kind == "ied" and 1.5 or scale

	if underwater then
		waterBlast(pos, effectScale)
	else
		local list = kind == "pipebomb" and pipebomb or (kind == "barrel" or kind == "bomb") and huge or (dmg >= 100 or scale >= 2 or kind == "ied") and large or small
		play(list, pos, vector_up:Angle(), effectScale)
	end

	local ply = LocalPlayer()
	local distance = ply:GetShootPos():Distance(pos)
	local power = math.Clamp(dmg / 35, 0.5, 3)
	local reach = math.max(dis, 300) * 3
	local k = math.Clamp(1 - distance / reach, 0, 1) ^ 1.5
	if k <= 0 then return end

	local shake = 30 * k * power
	timer.Simple(distance / 17836, function()
		if not IsValid(ply) then return end

		util.ScreenShake(ply:GetPos(), shake, 35, 0.6 + 1.2 * k, 256)

		if ViewPunch then
			ViewPunch(Angle(-math.Rand(4, 8), math.Rand(-4, 4), math.Rand(-6, 6)) * k * power)
		end
	end)
end)
