-- "addons\\loop\\lua\\effects\\hg_impact.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local smokeMats = {"milsim_fx/smoke1", "milsim_fx/smoke2", "milsim_fx/smoke3", "milsim_fx/smoke4"}
local dustMats = {"milsim_fx/dust1", "milsim_fx/dust2"}

local glowMat = "sprites/light_glow02_add"

local DECAL_SIZE = 0.6
local DECAL_RANGE = 4000

local decalSets = {
	concrete = {"concrete1", "concrete2", "concrete3", "concrete4", "concrete5", "concrete6", "concrete7"},
	plaster = {"plaster_s01", "plaster_s02", "plaster_s03", "plaster_s04", "plaster_s05", "plaster_m01", "plaster_m02", "plaster_m03", "plaster_m04"},
	drywall = {"drywall_m01", "drywall_m02", "drywall_m03", "drywall_m04", "drywall_m05"},
	metal = {"metal1", "metal2", "metal3", "metal4"},
	metalthin = {"metalpen1", "metalpen2", "metalpen3", "metalpen4", "metalpen5"},
	wood = {"wood_m01", "wood_m02", "wood_m03", "woodexit_m01", "woodexit_m02", "woodexit_m03"},
	dirt = {"dirt1", "dirt2", "dirt3", "dirt2c", "dirt2d"},
	glass = {"glass01", "glass02", "glass03", "glassb"},
	snow = {"snow1"},
}

for name, list in pairs(decalSets) do
	for i, path in ipairs(list) do list[i] = Material("milsim_decals/" .. path) end
end

local thinMetal = {[MAT_GRATE] = true, [MAT_VENT] = true, [MAT_COMPUTER] = true}

local surfaceRules = {
	{"plaster", "plaster"}, {"ceiling_tile", "plaster"}, {"tile", "plaster"},
	{"sheetrock", "drywall"}, {"drywall", "drywall"},
	{"brick", "concrete"}, {"concrete", "concrete"}, {"rock", "concrete"}, {"stone", "concrete"},
	{"gravel", "dirt"}, {"mud", "dirt"}, {"sand", "dirt"}, {"dirt", "dirt"}, {"grass", "dirt"},
}

local surfaceCache = {}

local function SurfaceDecalSet(prop)
	if not prop or prop < 0 then return end
	local cached = surfaceCache[prop]
	if cached ~= nil then return cached or nil end
	local name = string.lower(util.GetSurfacePropName(prop) or "")
	for _, rule in ipairs(surfaceRules) do
		if string.find(name, rule[1], 1, true) then
			surfaceCache[prop] = rule[2]
			return rule[2]
		end
	end
	surfaceCache[prop] = false
end

local kindDecals = {stone = "concrete", metal = "metal", wood = "wood", dirt = "dirt", sand = "dirt", grass = "dirt", glass = "glass", snow = "snow"}

local kinds = {
	[MAT_CONCRETE] = "stone", [MAT_TILE] = "stone", [MAT_PLASTIC] = "stone", [MAT_DEFAULT] = "stone",
	[MAT_METAL] = "metal", [MAT_COMPUTER] = "metal", [MAT_VENT] = "metal", [MAT_GRATE] = "metal", [MAT_CLIP] = "metal",
	[MAT_WOOD] = "wood",
	[MAT_DIRT] = "dirt", [MAT_SAND] = "sand",
	[MAT_GRASS] = "grass", [MAT_FOLIAGE] = "grass",
	[MAT_GLASS] = "glass",
	[MAT_SNOW] = "snow",
	[MAT_SLOSH] = "dirt",
}

local looks = {
	stone = {dust = Color(170, 165, 155), chunk = "effects/fleck_cement", chunkCol = Color(200, 195, 185), chunks = 12, puffs = 6},
	metal = {dust = Color(120, 120, 120), puffs = 2, sparks = 14},
	wood = {dust = Color(150, 120, 80), chunk = "effects/fleck_wood", chunkCol = Color(190, 150, 100), chunks = 10, puffs = 4},
	dirt = {dust = Color(110, 85, 60), chunk = "effects/fleck_cement", chunkCol = Color(90, 70, 50), chunks = 12, puffs = 8, plume = true},
	sand = {dust = Color(200, 180, 140), chunk = "effects/fleck_cement", chunkCol = Color(190, 170, 130), chunks = 8, puffs = 9, plume = true},
	grass = {dust = Color(110, 95, 70), chunk = "effects/fleck_wood", chunkCol = Color(70, 110, 40), chunks = 10, puffs = 5, plume = true},
	glass = {dust = Color(220, 225, 230), chunk = "effects/fleck_glass", chunkCol = Color(230, 240, 255), chunks = 14, puffs = 2, shiny = true},
	snow = {dust = Color(245, 245, 250), puffs = 9, plume = true},
}

local function Smoke(em, pos, vel, col, size, life, alpha, dusty)
	local list = dusty and dustMats or smokeMats
	local p = em:Add(list[math.random(#list)], pos)
	if not p then return end
	p:SetVelocity(vel)
	p:SetDieTime(life)
	p:SetStartAlpha(alpha)
	p:SetEndAlpha(0)
	p:SetStartSize(size * 0.3)
	p:SetEndSize(size)
	p:SetRoll(math.Rand(0, 360))
	p:SetRollDelta(math.Rand(-1, 1))
	p:SetColor(col.r, col.g, col.b)
	p:SetAirResistance(180)
	p:SetGravity(Vector(0, 0, -40))
	p:SetLighting(true)
end

local function Chunk(em, mat, pos, vel, col, size, shiny)
	local p = em:Add(mat .. math.random(1, 2), pos)
	if not p then return end
	p:SetVelocity(vel)
	p:SetDieTime(math.Rand(0.8, 1.6))
	p:SetStartAlpha(255)
	p:SetEndAlpha(0)
	p:SetStartSize(size)
	p:SetEndSize(size)
	p:SetRoll(math.Rand(0, 360))
	p:SetRollDelta(math.Rand(-8, 8))
	p:SetColor(col.r, col.g, col.b)
	p:SetGravity(Vector(0, 0, -600))
	p:SetAirResistance(20)
	p:SetCollide(true)
	p:SetBounce(0.35)
	p:SetLighting(not shiny)
end

local function Spark(em, pos, vel)
	local p = em:Add(glowMat, pos)
	if not p then return end
	p:SetVelocity(vel)
	p:SetDieTime(math.Rand(0.2, 0.6))
	p:SetStartAlpha(255)
	p:SetEndAlpha(0)
	p:SetStartSize(math.Rand(1.5, 3))
	p:SetEndSize(0)
	p:SetStartLength(math.Rand(4, 10))
	p:SetEndLength(0)
	p:SetColor(255, math.random(170, 220), 110)
	p:SetGravity(Vector(0, 0, -500))
	p:SetAirResistance(40)
	p:SetCollide(true)
	p:SetBounce(0.5)
end

function EFFECT:Init(data)
	local pos = data:GetOrigin()
	local normal = data:GetNormal()
	local scale = math.Clamp(data:GetMagnitude(), 0.3, 3)
	local kind = kinds[data:GetFlags()] or "stone"
	local look = looks[kind]

	local inDir = pos - data:GetStart()
	inDir:Normalize()
	local bounce = inDir - normal * 2 * inDir:Dot(normal)

	local mat = data:GetFlags()
	local setName = SurfaceDecalSet(data:GetSurfaceProp()) or kindDecals[kind]
	if kind == "metal" and thinMetal[mat] then setName = "metalthin" end
	local set = decalSets[setName]
	if set and pos:DistToSqr(EyePos()) <= DECAL_RANGE * DECAL_RANGE then
		local decal = set[math.random(#set)]
		if not decal:IsError() then
			local size = DECAL_SIZE * math.Clamp(scale, 0.7, 1.3) * math.Rand(0.85, 1.15)
			util.DecalEx(decal, game.GetWorld(), pos, normal, color_white, size, size)
		end
	end

	local surface = util.GetSurfaceData(data:GetSurfaceProp())
	if surface and surface.bulletImpactSound and surface.bulletImpactSound ~= "" then
		sound.Play(surface.bulletImpactSound, pos, 75, math.random(95, 105))
	end

	if pos:DistToSqr(EyePos()) > 4000 * 4000 then return end

	local em = ParticleEmitter(pos)

	for i = 1, math.ceil(look.puffs * scale) do
		local vel = (normal * math.Rand(30, 140) + bounce * math.Rand(10, 60) + VectorRand() * 30) * scale
		if look.plume then vel:Add(Vector(0, 0, math.Rand(40, 120)) * scale) end
		Smoke(em, pos + normal * 2, vel, look.dust, math.Rand(10, 22) * scale, math.Rand(0.6, 1.4) * (look.plume and 1.6 or 1), math.Rand(60, 110), look.plume or kind == "stone")
	end

	if look.chunk then
		for i = 1, math.ceil(look.chunks * scale) do
			local vel = (normal * math.Rand(60, 220) + bounce * math.Rand(20, 120) + VectorRand() * 90) * scale
			Chunk(em, look.chunk, pos + normal * 3, vel, look.chunkCol, math.Rand(0.6, 2) * scale, look.shiny)
		end
	end

	if look.sparks then
		for i = 1, math.ceil(look.sparks * scale) do
			Spark(em, pos + normal, (bounce * math.Rand(120, 380) + normal * math.Rand(30, 120) + VectorRand() * 90) * scale)
		end

		local flash = em:Add(glowMat, pos + normal * 2)
		if flash then
			flash:SetDieTime(0.06)
			flash:SetStartAlpha(255)
			flash:SetEndAlpha(0)
			flash:SetStartSize(12 * scale)
			flash:SetEndSize(4)
			flash:SetColor(255, 210, 140)
		end
	end

	em:Finish()
end

function EFFECT:Think()
	return false
end

function EFFECT:Render()
end
