-- "addons\\loop\\lua\\effects\\eff_tracer.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local U = 52.49
local SPEED_SCALE = 0.4
local STREAK_TIME = 0.014
local STREAK_MIN, STREAK_MAX = 40, 420
local IGNITE_DIST = 4 * U
local MUZZLE_GAP = 5
local MAX_LIFE = 3
local EMBER_STEP = 0.025
local EMBER_RANGE = 2500
local FAR_SCALE = 1500

local matGlow = Material("sprites/light_glow02_add")
local matBeam = Material("effects/laser_tracer")
local matCapsule = Material("milsim_fx/tracer_capsule")
local emberMat = "sprites/light_glow02_add"

local profiles = {
	pistol = {vel = 370, drag = 550, size = 0.7, burn = 400},
	magnum = {vel = 440, drag = 450, size = 0.85, burn = 400},
	pdw = {vel = 720, drag = 600, size = 0.8, burn = 500},
	intermediate = {vel = 900, drag = 850, size = 1, burn = 850},
	short = {vel = 715, drag = 750, size = 1.05, burn = 800},
	full = {vel = 830, drag = 1400, size = 1.15, burn = 950},
	magnum_rifle = {vel = 900, drag = 2200, size = 1.3, burn = 1300},
	buckshot = {vel = 400, drag = 110, size = 0.55, burn = 150},
}

local calibers = {
	{"gauge", "buckshot"}, {"12/70", "buckshot"}, {"buck", "buckshot"},
	{".338", "magnum_rifle"}, {"12.7", "magnum_rifle"}, {".50 bmg", "magnum_rifle"}, {"lapua", "magnum_rifle"}, {"14.5", "magnum_rifle"},
	{"7.62x51", "full"}, {".308", "full"}, {"7.62x54", "full"}, {"8x57", "full"}, {".30-06", "full"},
	{"7.62x39", "short"}, {".366", "short"}, {"9x39", "short"},
	{"5.56", "intermediate"}, {"5.45", "intermediate"}, {".223", "intermediate"},
	{"5.7x28", "pdw"}, {"4.6x30", "pdw"},
	{".357", "magnum"}, {".44", "magnum"}, {".500", "magnum"}, {".50 action", "magnum"}, {"magnum", "magnum"},
}

local profileCache = {}

local function ProfileFor(gun)
	local ammo = string.lower(IsValid(gun) and gun.Primary and gun.Primary.Ammo or "")
	if profileCache[ammo] then return profileCache[ammo] end

	local found = profiles.pistol
	for _, rule in ipairs(calibers) do
		if string.find(ammo, rule[1], 1, true) then
			found = profiles[rule[2]]
			break
		end
	end

	if found == profiles.pistol and IsValid(gun) and gun.IsPistolHoldType and not gun:IsPistolHoldType() and (gun.Primary.Force or 0) >= 30 then
		found = profiles.intermediate
	end

	profileCache[ammo] = found
	return found
end

local warm = {core = Color(255, 236, 190), glow = Color(255, 140, 35), tail = Color(255, 60, 5)}
local spark = {core = Color(255, 250, 230), glow = Color(255, 190, 90), tail = Color(255, 110, 30)}

local emitter

local function Emitter()
	if not emitter or not emitter:IsValid() then emitter = ParticleEmitter(vector_origin) end
	return emitter
end

local function Ember(pos, vel, col, size)
	local em = Emitter()
	local p = em:Add(emberMat, pos)
	if not p then return end
	p:SetVelocity(vel + VectorRand() * 25)
	p:SetDieTime(math.Rand(0.15, 0.4))
	p:SetStartAlpha(255)
	p:SetEndAlpha(0)
	p:SetStartSize(math.Rand(0.8, 1.6) * size)
	p:SetEndSize(0)
	p:SetColor(col.r, col.g, col.b)
	p:SetGravity(Vector(0, 0, -350))
	p:SetAirResistance(60)
	p:SetCollide(true)
	p:SetBounce(0.3)
end

function EFFECT:Init(data)
	local gun = data:GetEntity()
	self.gun = gun
	self.EndPos = data:GetOrigin()
	self.FromMuzzle = IsValid(gun) and math.Round(data:GetMagnitude()) == 1
	self.Ricochet = math.Round(data:GetMagnitude()) == 2

	local start = data:GetStart()
	if self.FromMuzzle and gun.GetTrace then
		start = gun:GetTrace(true, nil, nil, true) or start
	end
	if not start or start:DistToSqr(self.EndPos) <= MUZZLE_GAP * MUZZLE_GAP then
		self.Dead = true
		return
	end

	local profile = ProfileFor(gun)
	self.Profile = profile
	self.Palette = self.Ricochet and spark or (IsValid(gun) and gun.TracerPalette) or warm
	self.Size = profile.size * (self.Ricochet and 0.7 or 1)

	self.Start = start + (self.EndPos - start):GetNormalized() * MUZZLE_GAP
	self.Dir = (self.EndPos - self.Start):GetNormalized()
	self.Length = self.Start:Distance(self.EndPos)
	self.Speed = profile.vel * U * SPEED_SCALE * (self.Ricochet and 0.6 or 1)
	self.Drag = profile.drag * U
	self.Burn = profile.burn * U * (self.Ricochet and 0.3 or 1)
	self.Travel = 0
	self.Born = CurTime()
	self.NextEmber = 0

	self:SetRenderBoundsWS(self.Start, self.EndPos, Vector(64, 64, 64))

	if self.Ricochet then
		for i = 1, 6 do
			Ember(self.Start, self.Dir * math.Rand(80, 260) + VectorRand() * 120, self.Palette.glow, 2)
		end
	end
end

function EFFECT:Think()
	if self.Dead then return false end

	local now = CurTime()
	local dt = FrameTime()
	local v = self.Speed * math.exp(-self.Travel / self.Drag)
	self.Travel = self.Travel + v * dt
	self.Velocity = v

	if self.FromMuzzle and now - self.Born < 0.05 and self.gun.GetTrace then
		local start = select(2, self.gun:GetTrace(nil, nil, nil, true))
		if start then self.Start = start + self.Dir * MUZZLE_GAP end
	end

	local streak = math.Clamp(v * STREAK_TIME, STREAK_MIN, STREAK_MAX)
	if self.Travel - streak > self.Length or self.Travel > self.Burn * 1.3 or now - self.Born > MAX_LIFE then
		return false
	end

	local head = self.Start + self.Dir * math.min(self.Travel, self.Length)
	if now >= self.NextEmber and self.Travel < self.Length and head:DistToSqr(EyePos()) < EMBER_RANGE * EMBER_RANGE and hg.ShotFXAllowed("ember", 0.02) then
		self.NextEmber = now + EMBER_STEP
		Ember(head, self.Dir * v * 0.02, self.Palette.glow, self.Size)
	end

	return true
end

function EFFECT:Render()
	if self.Dead or not self.Velocity then return end

	local streak = math.Clamp(self.Velocity * STREAK_TIME, STREAK_MIN, STREAK_MAX)
	local headDist = math.min(self.Travel, self.Length)
	local tailDist = math.Clamp(self.Travel - streak, 0, self.Length)
	if headDist - tailDist < 1 then return end

	local head = self.Start + self.Dir * headDist
	local tail = self.Start + self.Dir * tailDist

	local ignite = math.Clamp(self.Travel / IGNITE_DIST, 0.15, 1)
	local burnout = 1 - math.Clamp((self.Travel - self.Burn) / (self.Burn * 0.3), 0, 1)
	local bright = ignite * burnout
	if bright <= 0 then return end

	local far = 1 + math.Clamp(head:Distance(EyePos()) / FAR_SCALE, 0, 3) * 0.5
	local width = 1.6 * self.Size * far
	local pal = self.Palette
	local mid = LerpVector(0.35, tail, head)

	render.SetMaterial(matBeam)
	render.DrawBeam(tail, head, width * 2.4, 0, 1, Color(pal.tail.r, pal.tail.g, pal.tail.b, 160 * bright))
	render.SetMaterial(matCapsule)
	render.DrawBeam(mid, head, width * 1.6, 0, 1, Color(pal.glow.r, pal.glow.g, pal.glow.b, 230 * bright))
	render.DrawBeam(mid, head, width * 0.7, 0, 1, Color(pal.core.r, pal.core.g, pal.core.b, 255 * bright))

	render.SetMaterial(matGlow)
	local glow = 7 * self.Size * far
	render.DrawSprite(head, glow, glow, Color(pal.glow.r, pal.glow.g, pal.glow.b, 200 * bright))
	render.DrawSprite(head, glow * 0.35, glow * 0.35, Color(pal.core.r, pal.core.g, pal.core.b, 255 * bright))

	if self.Travel < self.Length and hg.ShotFXAllowed("dlight", 0.05) then
		local dlight = DynamicLight(self:EntIndex())
		if dlight then
			dlight.pos = head
			dlight.r, dlight.g, dlight.b = pal.glow.r, pal.glow.g, pal.glow.b
			dlight.brightness = 0.6 * bright
			dlight.Decay = 2000
			dlight.Size = 60 * self.Size
			dlight.DieTime = CurTime() + 0.05
		end
	end
end
