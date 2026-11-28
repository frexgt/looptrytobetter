-- "addons\\loop\\lua\\entities\\ent_hg_grenade\\shared.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "ent_hg_smokenade"
ENT.Spawnable = false
ENT.Model = "models/props_junk/jlare.mdl"

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Grenade"
ENT.Spawnable = false
ENT.Model = "models/pwb/weapons/w_f1_thrown.mdl"
ENT.timeToBoom = 3
ENT.Fragmentation = 1200
ENT.BlastDis = 8 --meters
ENT.Penetration = 8
ENT.ishggrenade = true
ENT.TripwireMaxLen = 350
ENT.spoon = "models/weapons/arc9/darsu_eft/skobas/rgd5_skoba.mdl"
ENT.Sound = {"m67/m67_detonate_01.wav", "m67/m67_detonate_02.wav", "m67/m67_detonate_03.wav"}
ENT.SoundFar = {"m67/m67_detonate_far_dist_01.wav", "m67/m67_detonate_far_dist_02.wav", "m67/m67_detonate_far_dist_03.wav"}
ENT.SoundWater = "m67/water/m67_water_detonate_01.wav"
ENT.SoundBass = {
    "snd_jack_fragsplodeclose.wav", --;; Мне насрать если чет не нравится можете изменить!!!
    "m67/m67_detonate_02.wav",
    "snd_jack_bigsplodeclose.wav"
}
ENT.DebrisSounds = {
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave01.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave010.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave02.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave03.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave04.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave05.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave06.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave07.wav",
    "explosion_debris/interior/explosion_debris_sprinkle_interior_wave09.wav"
}

local TRIP_LEASH_OFFSET = Vector(0, 0, 40)
local TRIP_LEASH_PULL = 8
local TRIP_LEASH_MAX_PULL = 220

hg = hg or {}

function hg.TripwireHandPos(ply)
	local ang = ply:EyeAngles()
	return ply:EyePos() + ang:Forward() * 14 + ang:Right() * 7 - ang:Up() * 9
end

hook.Add("Move", "hg_tripwire_leash", function(ply, mv)
	local trap = ply:GetNW2Entity("TripHolding")
	if not IsValid(trap) or trap:GetNW2Entity("TripHolder") ~= ply then return end

	local n = trap:GetNW2Int("TripWraps", 0)
	local last = n > 0 and trap:GetNW2Vector("TripWrap" .. n) or trap:GetPos()
	local pos = mv:GetOrigin() + TRIP_LEASH_OFFSET
	local over = trap:GetNW2Float("TripFixedLen", 0) + pos:Distance(last) - (trap.TripwireMaxLen or 350)
	if over <= 0 then return end

	local dir = last - pos
	dir.z = 0
	if dir:LengthSqr() < 1 then return end
	dir:Normalize()

	local vel = mv:GetVelocity()
	local away = -vel:Dot(dir)
	if away > 0 then vel = vel + dir * away end
	vel = vel + dir * math.min(over * TRIP_LEASH_PULL, TRIP_LEASH_MAX_PULL)
	mv:SetVelocity(vel)
end)
