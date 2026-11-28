-- "addons\\loop\\lua\\homigrad\\organism\\tier_1\\modules\\particles\\cl_blood.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
﻿hg.bloodparticles1 = hg.bloodparticles1 or {}
bloodparticles_hook = bloodparticles_hook or {}

local tr = {
	//filter = function(ent) return not ent:IsPlayer() and not ent:IsRagdoll() end
}

local col_red_darker = Color(122,0,0)
local col_red = Color(200,0,0)
local vecDown = Vector(0, 0, -40)
local vecZero = Vector(0, 0, 0)
local LerpVector = LerpVector
local math_random = math.random
local table_remove = table.remove
local util_Decal = util.Decal
local util_TraceLine = util.TraceLine
local render_SetMaterial = render.SetMaterial
local render_DrawSprite = render.DrawSprite
local render_DrawBeam = render.DrawBeam
local render_GetLightColor = render.GetLightColor

local hg_blood_draw_distance = ConVarExists("hg_blood_draw_distance") and GetConVar("hg_blood_draw_distance") or CreateClientConVar("hg_blood_draw_distance", 1024, true, nil, "distance to draw blood", 0, 4096)
local hg_blood_sprites = ConVarExists("hg_blood_sprites") and GetConVar("hg_blood_sprites") or CreateClientConVar("hg_blood_sprites", 1, true, nil, "blood is sprites or trails", 0, 1)

hook.Add("PostCleanupMap","removeblooddroplets",function()
	hg.bloodparticles1 = {}
	hg.bloodpositions = {}
	hg.bloodcount = 0
end)

local mat_huy = Material("effects/blood_core")
local lightcolor = Color(0, 0, 0, 255)
local streamColor = Color(0, 0, 0, 255)
local glossColor = Color(0, 0, 0, 255)
local arterialTint = {175, 12, 8}
local venousTint = {95, 5, 4}
local glossTint = {255, 150, 140}
local glossAlpha = 120
local streamWidth = {arterial = 1.7, venous = 1}
local streamMinLength = 0.6
local streamLink = 9
local streamLookback = 4
local runWidth = 0.7

local function tint(col, rgb, light, alpha)
	col.r = math.min(rgb[1] * light[1], 255)
	col.g = math.min(rgb[2] * light[2], 255)
	col.b = math.min(rgb[3] * light[3], 255)
	col.a = alpha or 255
	return col
end

bloodparticles_hook[1] = function(anim_pos, mul)
	local int = hg_blood_draw_distance:GetInt()
	local dstsqr = int * int
	local eye = EyePos()
	local fwd = EyeAngles():Forward()
	local recent = {}
	local linkSqr = streamLink * streamLink

	for i = 1, #hg.bloodparticles1 do
		local part = hg.bloodparticles1[i]
		if not part then continue end

		local pos = LerpVector(anim_pos, part[2], part[1])
		local toPart = pos - eye
		if toPart:Dot(fwd) < -16 or toPart:LengthSqr() > dstsqr then continue end

		local light = (render.GetLightColor(pos) + render.ComputeLighting(pos, vector_up) + render.ComputeDynamicLighting(pos, vector_up))

		if part.kishki then
			render_SetMaterial(part[4])
			lightcolor.r = math.min((part.artery and 45 or 10) * light[1] * 3, 255)
			render_DrawSprite(pos, part[5], part[6], lightcolor)
			continue
		end

		local col = tint(streamColor, part.artery and arterialTint or venousTint, light)
		local gloss = tint(glossColor, glossTint, light, glossAlpha)
		local width = (part.artery and streamWidth.arterial or streamWidth.venous) * math.Clamp((part[5] or 2) / 2, 0.6, 1.5)
		if part.run then width = width * runWidth end

		local streak = (part[2] - part[1]) * 0.5
		if streak:LengthSqr() < streamMinLength * streamMinLength then
			streak = streak:LengthSqr() > 0 and streak:GetNormalized() * streamMinLength or vector_up * streamMinLength
		end
		local tail, head = pos - streak, pos + streak

		render_SetMaterial(mat_huy)
		render_DrawBeam(tail, head, width, 0, 1, col)

		if not part.run then
			local owner = part.owner or part
			local chain = recent[owner]
			if not chain then
				chain = {}
				recent[owner] = chain
			end

			local best, bestDist
			for n = #chain, math.max(#chain - streamLookback + 1, 1), -1 do
				local other = chain[n]
				if other.artery == part.artery then
					local dist = other.pos:DistToSqr(pos)
					if dist < linkSqr and (not bestDist or dist < bestDist) then best, bestDist = other, dist end
				end
			end

			if best then
				render_DrawBeam(best.pos, pos, (best.width + width) * 0.45, 0, 1, col)
				render_DrawBeam(best.pos, pos, (best.width + width) * 0.12, 0, 1, gloss)
			end

			chain[#chain + 1] = {pos = pos, width = width, artery = part.artery}
		end

		render_DrawBeam(tail, head, width * 0.3, 0, 1, gloss)
	end
end

local hg_old_blood = ConVarExists("hg_old_blood") and GetConVar("hg_old_blood") or CreateClientConVar("hg_old_blood", 0, true, false, "new decals, or old", 0, 1)

hg.bloodpositions = hg.bloodpositions or {}
hg.bloodcount = hg.bloodcount or 0
local landings = {}
local landFloorZ = 0.7
local function decalBlood(pos, normal, tr, artery, owner, quiet)
	if IsValid(owner) and normal.z > landFloorZ then landings[owner] = {pos = Vector(pos), time = CurTime()} end
	if quiet then
		local name = hg_old_blood:GetBool() and (artery and "Arterial.Blood1" or "Normal.Blood1") or (artery and "Arterial.Blood21" or "Normal.Blood21")
		util.Decal(name, pos + normal, pos - normal, owner)
		return
	end
	local vec = tostring(math.Round(pos[1]))..tostring(math.Round(pos[2]))..tostring(math.Round(pos[3]))

	hg.bloodcount = hg.bloodcount + 1
	
	if hg.bloodcount > 10000 then
		hg.bloodpositions = {}
		hg.bloodcount = 0
	end

	-- я не знаю насколько большой можно делать такие таблицы... надеюсь, что это не так страшно выйдет

	if artery then
		if !hg_old_blood:GetBool() then
			local howmuch = 1
			
			//timer.Simple(0.1, function()
				hg.bloodpositions[vec] = (hg.bloodpositions[vec] or 0) + 1
				if hg.bloodpositions[vec] < 6 then
					util.Decal("Arterial.Blood2"..math.Clamp(hg.bloodpositions[vec], 1, 5), pos + normal, pos - normal, owner)
				end
				sound.Play("homigrad/blooddrip" .. math_random(1, 4) .. ".wav", pos, math.random(10, 60), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
				if tr.MatType == MAT_METAL then
					sound.Play("zbattle/blood_drop_metal.mp3", pos, math.random(10, 40), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
				end
			//end)
		else
			util.Decal("Arterial.Blood1", pos + normal, pos - normal, owner)
			sound.Play("homigrad/blooddrip" .. math_random(1, 4) .. ".wav", pos, math.random(10, 60), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
			if tr.MatType == MAT_METAL then
				sound.Play("zbattle/blood_drop_metal.mp3", pos, math.random(10, 40), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
			end
		end
	else
		if !hg_old_blood:GetBool() then
			local howmuch = 1
			
			//timer.Simple(0.1, function()
				hg.bloodpositions[vec] = (hg.bloodpositions[vec] or 0) + 1
				
				sound.Play("homigrad/blooddrip" .. math_random(1, 4) .. ".wav", pos, math.random(10, 60), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
				if tr.MatType == MAT_METAL then
					sound.Play("zbattle/blood_drop_metal.mp3", pos, math.random(10, 40), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
				end

				if hg.bloodpositions[vec] < 6 then
					util.Decal("Normal.Blood2"..math.Clamp((hg.bloodpositions[vec] or 0) + math.random(0, 2), 1, 5), pos + normal, pos - normal, owner)
				end

				if hg.bloodpositions[vec] == 50 then
					util.Decal("Blood", pos + normal, pos - normal, owner)
				end

			//end)
		else
			util.Decal("Normal.Blood1", pos + normal, pos - normal, owner)
			sound.Play("homigrad/blooddrip" .. math_random(1, 4) .. ".wav", pos, math.random(10, 60), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
			if tr.MatType == MAT_METAL then
				sound.Play("zbattle/blood_drop_metal.mp3", pos, math.random(10, 40), tr.MatType == MAT_METAL and math.random(100, 120) or math.random(80, 120))
			end
		end
	end
end
--дурак, просто смотри сколько ентити стоит в одном месте
local tr2 = { collisiongroup = COLLISION_GROUP_WORLD, output = {} }

function util.IsInWorld( pos )
	tr2.start = pos
	tr2.endpos = pos

	return not util.TraceLine( tr2 ).HitWorld
end

local gravity = GetConVar("sv_gravity")

local radius = 20000
local radiusSqr = radius * radius

hook.Add("InitPostEntity", "sizeget", function()
	radius = hg.GetWorldSize()
    radiusSqr = radius * radius
end)

local dropDrag = 0.003
local floorZ = 0.7
local ceilingZ = -0.3
local splashSpeed = 220
local splashCount = 3
local splashSpread = 0.3
local runSpeed = 12
local runLength = {12, 40}
local runTrailStep = 4
local bodyGrip = 0.3
local bodyRest = 2
local dropLife = 30

local function splash(part, pos, normal, speed)
	if part.kishki or part.satellite or speed < splashSpeed then return end
	if #hg.bloodparticles1 + splashCount > 200 then return end

	for i = 1, math_random(1, splashCount) do
		local side = VectorRand()
		side:Sub(normal * side:Dot(normal))
		side:Normalize()

		local vel = side * speed * math.Rand(0.1, splashSpread) + normal * speed * math.Rand(0.05, 0.15)
		hg.addBloodPart(pos + normal, vel, part[4], part[5] * 0.5, part[6] * 0.5, part.artery, nil, part.owner)

		local child = hg.bloodparticles1[#hg.bloodparticles1]
		if child then
			child.satellite = true
			child.launched = true
		end
	end
end

local function startRun(part, pos, normal)
	part.run = {normal = normal, left = math.Rand(runLength[1], runLength[2]), trail = 0}
	part[3] = Vector()
	part[1]:Set(pos)
	part[2]:Set(pos + normal * 0.5)
end

local function stepRun(part, mul)
	local run = part.run
	local normal = run.normal
	local down = -vector_up - normal * -normal.z
	if down:LengthSqr() < 0.01 then return false end
	down:Normalize()

	local posSet = part[2]
	local step = down * runSpeed * mul * math.Rand(0.5, 1.2)

	tr.start = posSet
	tr.endpos = posSet + step
	tr.filter = nil
	tr.collisiongroup = COLLISION_GROUP_WORLD
	local ahead = util_TraceLine(tr)
	if ahead.Hit and ahead.HitNormal.z >= floorZ then
		decalBlood(ahead.HitPos, ahead.HitNormal, ahead, part.artery, part.owner)
		return false
	end

	local nextPos = ahead.HitPos
	tr.start = nextPos + normal * 2
	tr.endpos = nextPos - normal * 4
	local wall = util_TraceLine(tr)

	part[1]:Set(posSet)
	if not wall.Hit then
		part.run = nil
		part[3] = down * runSpeed - normal * runSpeed * 0.5
		posSet:Set(nextPos)
		return true
	end

	run.normal = wall.HitNormal
	posSet:Set(wall.HitPos + wall.HitNormal * 0.5)

	local moved = step:Length()
	run.left = run.left - moved
	run.trail = run.trail + moved
	if run.trail >= runTrailStep then
		run.trail = 0
		decalBlood(wall.HitPos, wall.HitNormal, wall, part.artery, part.owner, true)
	end

	return run.left > 0
end

bloodparticles_hook[2] = function(mul)
	local grav = math.max(gravity:GetFloat(), 0)
	local time = CurTime()

	for i = #hg.bloodparticles1, 1, -1 do
		local part = hg.bloodparticles1[i]
		if not part or time - part[7] >= dropLife then table_remove(hg.bloodparticles1, i) continue end

		if not part.launched then
			part.launched = true
			part[3] = part[3] + (part.start_velocity or vector_origin)
		end

		if part.run then
			if not stepRun(part, mul) then table_remove(hg.bloodparticles1, i) end
			continue
		end

		local vel = part[3]
		vel.z = vel.z - grav * mul
		local speed = vel:Length()
		vel:Mul(1 - math.min(dropDrag * speed * mul, 0.9))

		local pos, posSet = part[1], part[2]
		tr.start = posSet
		tr.endpos = posSet + vel * mul
		tr.filter = part.ignore
		tr.collisiongroup = part.kishki and COLLISION_GROUP_WORLD or COLLISION_GROUP_NONE
		local result = util_TraceLine(tr)
		local hitPos = result.HitPos

		if radiusSqr < hitPos:LengthSqr() then table_remove(hg.bloodparticles1, i) continue end

		if bit.band(util.PointContents(hitPos), CONTENTS_WATER) == CONTENTS_WATER then
			hg.addBloodPart2(hitPos, vel / 20 + VectorRand(-1, 1), nil, nil, nil, nil, true)
			table_remove(hg.bloodparticles1, i)
			continue
		end

		local ent = result.Entity
		local shouldhit = result.Hit
		if shouldhit and IsValid(ent) then
			local ph = ent:TranslatePhysBoneToBone(result.PhysicsBone)
			ph = ph != -1 and ph or 0
			local nam = ent:GetBoneName(ph)
			shouldhit = not (ent.organism and hg.amputatedlimbs2[nam] and ent.organism[hg.amputatedlimbs2[nam] .. "amputated"])

			if result.StartSolid or ent:IsVehicle() then
				part.ignore = ent
				shouldhit = false
			end
		end

		pos:Set(posSet)

		if not shouldhit then
			posSet:Set(tr.endpos)
			continue
		end

		local normal = result.HitNormal
		if result.HitWorld or not IsValid(ent) or not (ent:IsRagdoll() or ent:IsPlayer() or ent:IsNPC()) then
			splash(part, hitPos, normal, speed)

			if normal.z >= floorZ or normal.z <= ceilingZ or part.kishki then
				decalBlood(hitPos, normal, result, part.artery, part.owner)
				table_remove(hg.bloodparticles1, i)
			else
				decalBlood(hitPos, normal, result, part.artery, part.owner)
				startRun(part, hitPos, normal)
			end

			continue
		end

		if (part.nextput or 0) < time then
			part.nextput = time + 1
			decalBlood(hitPos, normal, result, part.artery, part.owner)
		end

		vel:Sub(normal * vel:Dot(normal))
		vel:Mul(bodyGrip)
		if vel:LengthSqr() < bodyRest * bodyRest then
			decalBlood(hitPos, normal, result, part.artery, part.owner)
			table_remove(hg.bloodparticles1, i)
			continue
		end
		vel:Add(ent:GetVelocity())
		posSet:Set(hitPos + normal * 0.5)
	end
end

local poolShapes = 6
local poolBaseMat = "decals/bpool/blood"
local poolWetMat = "decals/bpuddle/puddle_human"
local poolMinSize, poolMaxSize = 5, 40
local poolSizePerMl = 0.6
local poolSpreadRate, poolSpreadShare = 25, 0.5
local poolStillSpeed, poolStillTime = 5, 3
local poolMoveBreak = 64
local poolDieScale = 100
local poolAlpha, poolWetAlpha = 255, 225
local poolLife, poolFade = 300, 10
local poolCap = 40
local poolFallbackBone = "ValveBiped.Bip01_Spine"
local arterialWeight = 3
local landMemory = 4
local landFallback = 5
local poolJoinDist = 16

hg.bloodpools = hg.bloodpools or {}
local tracking = {}

local function isSolid(pos)
	return bit.band(util.PointContents(pos), CONTENTS_SOLID) == CONTENTS_SOLID
end

local function maxPoolSize(pos, limit)
	for size = 1, limit do
		for x = -1, 1 do
			for y = -1, 1 do
				if x != 0 or y != 0 then
					local spot = pos + Vector(x * size, y * size, 0)
					local start = spot + vector_up
					if not isSolid(start) and not util_TraceLine({start = start, endpos = spot - vector_up * 4, mask = MASK_DEADSOLID}).Hit then
						return size - 1
					end
				end
			end
		end
	end

	return limit
end

local function woundPos(ent, wound)
	local bone = wound[4] and ent:LookupBone(wound[4])
	local mat = bone and ent:GetBoneMatrix(bone)
	if not mat or not wound[2] or not wound[3] then return end

	return (LocalToWorld(wound[2], wound[3], mat:GetTranslation(), mat:GetAngles()))
end

local function bleedingPos(ent, wounds, arterial)
	local best, bestFlow

	for _, wound in pairs(wounds or {}) do
		local flow = wound[1] or 0
		if flow > 0 and (not bestFlow or flow > bestFlow) then best, bestFlow = wound, flow end
	end
	for _, wound in pairs(arterial or {}) do
		local flow = (wound[1] or 0) * arterialWeight
		if flow > 0 and (not bestFlow or flow > bestFlow) then best, bestFlow = wound, flow end
	end

	local pos = best and woundPos(ent, best)
	if pos then return pos end

	local bone = ent:LookupBone(poolFallbackBone)
	return bone and ent:GetBonePosition(bone) or ent:GetPos()
end

local function removePool(pool)
	for _, particle in ipairs(pool.particles) do
		particle:SetLifeTime(0)
		particle:SetDieTime(0.05)
		particle:SetStartSize(0)
		particle:SetEndSize(0)
	end
	pool.dead = true
end

local function addLayer(emitter, mat, pos, ang, size, alpha, lit)
	local particle = emitter:Add(mat, pos)
	particle:SetStartSize(0)
	particle:SetEndSize(size)
	particle:SetDieTime(poolDieScale)
	particle:SetLifeTime(0)
	particle:SetStartAlpha(alpha)
	particle:SetEndAlpha(alpha)
	particle:SetAngles(ang)
	if lit then particle:SetLighting(true) end
	return particle
end

local function poolRadius(pool)
	return math.min(math.sqrt(pool.shown) * poolSizePerMl, pool.size)
end

local function poolAt(pos)
	for _, pool in ipairs(hg.bloodpools) do
		if not pool.dead then
			local reach = poolRadius(pool) + poolJoinDist
			if pos:DistToSqr(pool.pos) < reach * reach then return pool end
		end
	end
end

local function startPool(ent, from)
	local trace = util_TraceLine({start = from + vector_up * 16, endpos = from - vector_up * 128, mask = MASK_DEADSOLID, filter = ent})
	if not trace.Hit then return end

	local size = maxPoolSize(trace.HitPos, poolMaxSize)
	if size < poolMinSize then return end

	local ang = trace.HitNormal:Angle()
	ang.roll = math.random(0, 360)

	local emitter = ParticleEmitter(trace.HitPos, true)
	local shape = math.random(poolShapes)
	local base = addLayer(emitter, poolBaseMat .. shape, trace.HitPos + trace.HitNormal * 0.1, ang, size, poolAlpha, true)
	local wet = addLayer(emitter, poolWetMat .. shape, trace.HitPos + trace.HitNormal * 0.2, ang, size, poolWetAlpha)
	emitter:Finish()

	if #hg.bloodpools >= poolCap then removePool(table_remove(hg.bloodpools, 1)) end

	local pool = {particles = {base, wet}, pos = trace.HitPos, size = size, volume = 0, shown = 0, grown = CurTime()}
	hg.bloodpools[#hg.bloodpools + 1] = pool
	return pool
end

local function recentLanding(ent, owner)
	local best
	for _, key in ipairs({ent, owner}) do
		local land = landings[key]
		if land and CurTime() - land.time < landMemory and (not best or land.time > best.time) then best = land end
	end

	if best and best.pos:DistToSqr(ent:GetPos()) < poolMoveBreak * poolMoveBreak then return best.pos end
end

local function feedPool(ent, org, wounds, arterial, dt, owner)
	local state = tracking[ent]
	if not state then
		state = {}
		tracking[ent] = state
	end

	if ent:GetVelocity():Length() > poolStillSpeed then
		state.stillSince = nil
		return
	end

	local bleed = org.bleed or 0
	state.stillSince = state.stillSince or CurTime()
	if bleed <= 0 or CurTime() - state.stillSince < poolStillTime then return end

	local landed = recentLanding(ent, owner)
	local pool = state.pool
	while pool and pool.mergedInto do pool = pool.mergedInto end
	if pool and (pool.dead or ent:GetPos():DistToSqr(pool.pos) > poolMoveBreak * poolMoveBreak) then pool = nil end
	if pool and landed then
		local reach = poolRadius(pool) + poolJoinDist
		if landed:DistToSqr(pool.pos) > reach * reach then pool = nil end
	end
	if not pool then
		local from = landed or CurTime() - state.stillSince > poolStillTime + landFallback and bleedingPos(ent, wounds, arterial)
		if not from then return end
		pool = poolAt(from) or startPool(ent, from)
		state.pool = pool
		if not pool then return end
	end

	pool.volume = pool.volume + bleed * dt
	pool.grown = CurTime()
end

local function mergePools()
	for i = #hg.bloodpools, 1, -1 do
		local small = hg.bloodpools[i]
		if not small.dead then
			for _, big in ipairs(hg.bloodpools) do
				if big != small and not big.dead then
					local reach = math.max(poolRadius(big), poolRadius(small))
					if big.shown >= small.shown and small.pos:DistToSqr(big.pos) < reach * reach then
						big.volume = big.volume + small.volume
						big.shown = big.shown + small.shown
						big.grown = math.max(big.grown, small.grown)
						small.mergedInto = big
						removePool(small)
						break
					end
				end
			end
		end
	end
end

local function holdPools(dt)
	local time = CurTime()
	mergePools()

	for i = #hg.bloodpools, 1, -1 do
		local pool = hg.bloodpools[i]
		local age = time - pool.grown

		if pool.dead or age > poolLife + poolFade then
			if not pool.dead then removePool(pool) end
			table_remove(hg.bloodpools, i)
		else
			pool.shown = math.Approach(pool.shown, pool.volume, math.max(poolSpreadRate, (pool.volume - pool.shown) * poolSpreadShare) * dt)
			local frac = math.min(math.sqrt(pool.shown) * poolSizePerMl / pool.size, 0.999)
			local fade = age > poolLife and 1 - (age - poolLife) / poolFade or 1

			for n, particle in ipairs(pool.particles) do
				particle:SetLifeTime(frac * poolDieScale)
				if fade < 1 then
					local alpha = (n == 1 and poolAlpha or poolWetAlpha) * fade
					particle:SetStartAlpha(alpha)
					particle:SetEndAlpha(alpha)
				end
			end
		end
	end
end

local lastPoolThink = CurTime()

hook.Add("Think", "hg_bloodpools", function()
	local time = CurTime()
	local dt = time - lastPoolThink
	lastPoolThink = time

	for _, ply in ipairs(player.GetAll()) do
		local org = ply.new_organism
		if org and ply:Alive() then
			local ent = IsValid(ply.FakeRagdoll) and ply.FakeRagdoll or ply
			feedPool(ent, org, ent.wounds or ply.wounds, ent.arterialwounds or ply.arterialwounds, dt, ply)
		end
	end

	for _, rag in ipairs(ents.FindByClass("prop_ragdoll")) do
		local org = rag.new_organism
		if org then feedPool(rag, org, rag.wounds, rag.arterialwounds, dt) end
	end

	for ent in pairs(tracking) do
		if not IsValid(ent) then tracking[ent] = nil end
	end

	for ent, land in pairs(landings) do
		if not IsValid(ent) or time - land.time > landMemory then landings[ent] = nil end
	end

	holdPools(dt)
end)

hook.Add("PostCleanupMap", "hg_bloodpools", function()
	for _, pool in ipairs(hg.bloodpools) do removePool(pool) end
	hg.bloodpools = {}
	tracking = {}
	landings = {}
end)

game.AddDecal("BloodPrintLeft", "bloody_footprints/left")
game.AddDecal("BloodPrintRight", "bloody_footprints/right")

local printMats = {[0] = Material("bloody_footprints/left"), [1] = Material("bloody_footprints/right")}
local printSize = {[0] = {12, 28}, [1] = {9.5, 28}}
local printColor = Color(110, 8, 6)
local printSteps = 12
local printLife, printFade = 60, 5
local printStance = 6
local printPoolReach = 0.8
local printCap = 300

local floorPrints = {}

local function inPool(pos)
	for _, pool in ipairs(hg.bloodpools) do
		if not pool.dead then
			local radius = poolRadius(pool) * printPoolReach
			if radius > 0 and pos:DistToSqr(pool.pos) < radius * radius then return true end
		end
	end
	return false
end

local function stepYaw(ply)
	local eyeYaw = ply:EyeAngles().y
	local vel = ply:GetVelocity()
	if vel:Length2D() <= 10 then return eyeYaw end

	local diff = math.NormalizeAngle(vel:Angle().y - eyeYaw)
	if diff > 90 then diff = 180 - diff elseif diff < -90 then diff = -180 - diff end

	return eyeYaw + diff / 2
end

hook.Add("HG_PlayerFootstep_Notify", "hg_bloodyprints", function(ply, pos, foot)
	if not IsValid(ply) then return end

	if inPool(pos) then ply.hgBloodySteps = printSteps end

	local steps = ply.hgBloodySteps or 0
	if steps <= 0 then return end
	ply.hgBloodySteps = steps - 1

	local yaw = stepYaw(ply)
	local right = Angle(0, yaw, 0):Right()
	local footPos = pos + (foot == 0 and -right or right) * printStance
	local start, finish = footPos + vector_up * 10, footPos - vector_up * 50
	local trace = util_TraceLine({start = start, endpos = finish, filter = ply})
	if not trace.Hit then return end

	if not trace.Entity:IsWorld() then
		util_Decal(foot == 0 and "BloodPrintLeft" or "BloodPrintRight", start, finish, ply)
		return
	end

	if #floorPrints >= printCap then table_remove(floorPrints, 1) end
	floorPrints[#floorPrints + 1] = {
		pos = trace.HitPos + trace.HitNormal * 0.1,
		normal = trace.HitNormal,
		yaw = yaw,
		foot = foot == 0 and 0 or 1,
		strength = steps / printSteps,
		die = CurTime() + printLife,
	}
end)

local printDrawColor = Color(0, 0, 0)

hook.Add("PostDrawTranslucentRenderables", "hg_bloodyprints", function(depth, skybox)
	if skybox then return end

	local time = CurTime()

	for i = #floorPrints, 1, -1 do
		local step = floorPrints[i]
		local left = step.die - time

		if left <= 0 then
			table_remove(floorPrints, i)
		else
			local light = render_GetLightColor(step.pos)
			local bright = math.Clamp((light.x + light.y + light.z) / 3 * 2, 0.15, 1)

			printDrawColor.r = printColor.r * bright
			printDrawColor.g = printColor.g * bright
			printDrawColor.b = printColor.b * bright
			printDrawColor.a = 255 * step.strength * math.min(left / printFade, 1)

			local size = printSize[step.foot]
			render_SetMaterial(printMats[step.foot])
			render.DrawQuadEasy(step.pos, step.normal, size[1], size[2], printDrawColor, step.yaw)
		end
	end
end)

hook.Add("PostCleanupMap", "hg_bloodyprints", function()
	floorPrints = {}
end)
