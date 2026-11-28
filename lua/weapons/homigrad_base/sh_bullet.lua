-- "addons\\loop\\lua\\weapons\\homigrad_base\\sh_bullet.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
AddCSLuaFile()
--
local surface_hardness = {
	[MAT_METAL] = 1,
	[MAT_COMPUTER] = 0.9,
	[MAT_VENT] = 0.9,
	[MAT_GRATE] = 0.9,
	[MAT_FLESH] = 0.5,
	[MAT_ALIENFLESH] = 0.3,
	[MAT_SAND] = 0.1,
	[MAT_DIRT] = 0.9,
	[74] = 0.1,
	[85] = 0.2,
	[MAT_WOOD] = 0.5,
	[MAT_FOLIAGE] = 0.5,
	[MAT_CONCRETE] = 0.9,
	[MAT_TILE] = 0.8,
	[MAT_SLOSH] = 0.05,
	[MAT_PLASTIC] = 0.3,
	[MAT_GLASS] = 0.6,
}

if SERVER then
	hg.bulletholes = hg.bulletholes or {}

	hook.Add("PostCleanupMap", "cleanupholes", function()
		hg.bulletholes = {}

		SetNetVar("BulletHoles", hg.bulletholes)
	end)
end

local bulletHit
local timer, util, math, IsValid, WorldToLocal, Vector, sound, EffectData, game = timer, util, math, IsValid, WorldToLocal, Vector, sound, EffectData, game
local hg_bulletholes = CreateConVar("hg_bulletholes", "0", FCVAR_ARCHIVE + FCVAR_NOTIFY + FCVAR_REPLICATED, "Enable R6S bulletholes feature", 0, 1)

local function callbackBullet(self, tr, dmg, force, bullet, penetration)
	if CLIENT then return end
	if not bullet then return end
	bullet.limit_ricochet = bullet.limit_ricochet or 0
	bullet.penetrated = bullet.penetrated or 0
	if bullet.penetrated > 6 then return end
	if bullet.limit_ricochet > 6 then return end
	if tr.Entity.organism then return end

	local dir, hitNormal, hitPos = tr.Normal, tr.HitNormal, tr.HitPos
	local hardness = surface_hardness[tr.MatType] or 0.5
	local ApproachAngle = -math.deg(math.asin(hitNormal:DotProduct(dir)))
	local MaxRicAngle = 60 * hardness * (bullet.noricochet and 0 or 1)
	
	-- all the way through
	--print(ApproachAngle > MaxRicAngle * 0.7  )
	if ApproachAngle > MaxRicAngle * 1 or tr.Entity:IsVehicle() then
		local Pen = (bullet.Penetration or 5) * 3 or dmg
		local MaxDist, SearchPos, SearchDist, Penetrated = math.min(Pen / hardness * 0.4, 100), hitPos, 5, false
		
		local hit
		while SearchDist < MaxDist do
			SearchPos = hitPos + dir * SearchDist
			local PeneTrace = util.QuickTrace(SearchPos, -dir * SearchDist)
			if not PeneTrace.StartSolid then
				Penetrated = true
				hit = PeneTrace
				bullet.Penetration = bullet.Penetration - Pen * SearchDist / MaxDist / 3

				break
			else
				SearchDist = SearchDist + 5
			end
		end

		if tr.Entity:IsVehicle() then
			Penetrated = penetration
		end

		if CLIENT and Penetrated then
			hg.addBulletHoleEffect(hitPos)
			hg.addBulletHoleEffect(hit.HitPos)
		end

		if Penetrated then
			util.Decal("Impact.Concrete",SearchPos + dir*5, SearchPos - dir*15)
			timer.Simple(0.15,function()
				local effectdata2 = EffectData()
				effectdata2:SetOrigin(SearchPos)
				effectdata2:SetStart(hitPos)
				effectdata2:SetNormal(dir)
				effectdata2:SetFlags(tr.MatType % 256)
				effectdata2:SetSurfaceProp(tr.SurfaceProps)
				effectdata2:SetMagnitude(0.8)
				util.Effect("hg_impact", effectdata2)
			end)

			local filter = {}
			if tr.Entity:IsVehicle() then
				filter = {tr.Entity}

				if tr.Entity.seats then
					for i, seat in pairs(tr.Entity.seats) do
						table.insert(filter, seat)
					end
				end
			end

			local tBullet = {
				Attacker = IsValid(self) and IsValid(self:GetOwner()) and self:GetOwner() or self,
				Damage = dmg * 0.65,
				Force = force / 3,
				Num = 1,
				Tracer = 0,
				TracerName = "nil",
				Dir = dir,
				Spread = vector_origin,
				Src = tr.Entity:IsVehicle() and hitPos or (SearchPos + dir),
				Callback = bulletHit,
				DisableLagComp = true,
				Filter = filter,
				Penetration = bullet.Penetration,
				Diameter = bullet.Diameter,
				penetrated = bullet.penetrated + 1,
				dmgtype = bullet.dmgtype or DMG_BULLET,
				NpcShoot = bullet.NpcShoot,
				limit_ricochet = bullet.limit_ricochet + 1,
				noricochet = bullet.noricochet,
				AmmoType = bullet.AmmoType
			}

			self.bullet = tBullet
			
			self:FireLuaBullets( tBullet )

			if hg_bulletholes:GetBool() then
				local ent = IsValid(tr.Entity) and tr.Entity or Entity(0)
								
				local hitPos2, dir2 = WorldToLocal(hitPos, dir:Angle(), ent:GetPos(), ent:GetAngles())
				local _, hitNormal2 = WorldToLocal(hitPos, hitNormal:Angle(), ent:GetPos(), ent:GetAngles())
				
				local size = bullet.Diameter / 25.4 * math.Rand(2, 4) * math.Rand(1, (self.NumBullet or 1))
				local dontadd = false
				for i = 1, #hg.bulletholes do
					if hitPos2:IsEqualTol(hg.bulletholes[i][1], size * 1.414) then --sqrt of 2, cuz it's a square
						local lerp = size / (hg.bulletholes[i][5] + size)
						--hg.bulletholes[i][1] = LerpVector(lerp, hitPos2, hg.bulletholes[i][1])
						--hg.bulletholes[i][5] = math.min(3, (size + hg.bulletholes[i][5]) * 0.9)
						
						if hg.bulletholes[i + 1] then
							--hg.bulletholes[i + 1][5] = math.min(3, (size + hg.bulletholes[i + 1][5]) * 0.9)
						end

						dontadd = true
						break
					end
				end
				
				if !dontadd then
					local dist = hitPos:Distance(hit.HitPos)
					table.insert(hg.bulletholes, {hitPos2, dir2, dist, hitNormal2, size, ent})
					
					local hitPos2, dir2 = WorldToLocal(hit.HitPos, (-dir):Angle(), ent:GetPos(), ent:GetAngles())
					local _, hitNormal2 = WorldToLocal(hit.HitPos, hit.HitNormal:Angle(), ent:GetPos(), ent:GetAngles())
					table.insert(hg.bulletholes, {hitPos2, dir2, dist, hitNormal2, size, ent})

					if hgIsDoor(ent) then -- open the areaportal so it can be seen through
						for i, enta in ipairs(ents.FindByClass("func_areaportal")) do
							if enta:GetInternalVariable("target") == ent:GetName() then
								enta:SetKeyValue("target", "")
								enta:Fire("Open")
								-- that door is now always "open"
								-- fuck your optimisation mr mapping guy!!!
								break
							end
						end
					end

					if #hg.bulletholes > 160 then
						table.remove(hg.bulletholes, 1)
						table.remove(hg.bulletholes, 1)
					end
				end

				SetNetVar("BulletHoles", hg.bulletholes, nil, true)
			end

			local tr = util.TraceLine( {
				start = SearchPos + dir,
				endpos = SearchPos + dir * 10000,
				mask = MASK_SHOT
			} )

			timer.Simple(0.1,function()
				local effectdata1 = EffectData()
				effectdata1:SetOrigin(tr.HitPos)
				effectdata1:SetStart(hitPos + hitNormal)
				effectdata1:SetEntity(self)
				effectdata1:SetMagnitude(2)
				util.Effect("eff_tracer", effectdata1)
			end)
		end
	elseif ApproachAngle < MaxRicAngle * 0.7 then --previosly 0.2, made 1 for fun
		--if CLIENT then return end
		-- ping whiiiizzzz
		local rnd = math.random(12)
		if rnd == 8 then rnd = 9 end
		sound.Play("arc9_eft_shared/ricochet/ricochet" .. rnd .. ".ogg", hitPos, 75, math.random(90, 110))
		--sound.Play("snd_jack_hmcd_ricochet_" .. math.random(1, 2) .. ".wav", hitPos, 75, math.random(90, 110))
		--sound.Play("weapons/arccw/ricochet0" .. math.random(1, 5) .. "_quiet.wav", hitPos, 75, math.random(90, 110))
		util.Decal("ManhackCut", tr.HitPos + tr.HitNormal, tr.HitPos - tr.HitNormal)
		local NewVec = dir:Angle()
		NewVec:RotateAroundAxis(hitNormal, 180)
		NewVec = NewVec:Forward()
		local tBullet = {
			Attacker = IsValid(self) and IsValid(self:GetOwner()) and self:GetOwner() or self,
			Damage = (dmg or 1) * .85,
			Force = force / 3,
			Num = 1,
			Tracer = 0,
			TracerName = "nil",
			Dir = -NewVec,
			Spread = vector_origin,
			Src = hitPos + hitNormal,
			Callback = bulletHit,
			DisableLagComp = true,
			Filter = {},
			Penetration = bullet.Penetration,
			Diameter = bullet.Diameter,
			penetrated = bullet.penetrated + 1,
			dmgtype = bullet.dmgtype or DMG_BULLET,
			limit_ricochet = bullet.limit_ricochet + 1,
			noricochet = bullet.noricochet,
			AmmoType = bullet.AmmoType
		}
		
		self.bullet = tBullet

		self:FireLuaBullets( tBullet )
		
		local tr = util.TraceLine( {
			start = hitPos + hitNormal,
			endpos = hitPos + hitNormal + -NewVec * 10000,
			mask = MASK_SHOT
		} )
		timer.Simple(0,function()
			local effectdata1 = EffectData()
			effectdata1:SetOrigin(tr.HitPos)
			effectdata1:SetStart(hitPos + hitNormal)
			effectdata1:SetEntity(self)
			effectdata1:SetMagnitude(2)
			util.Effect("eff_tracer", effectdata1)
		end)
	elseif math.random(2) == 1 then
		if CLIENT then return end
		local effectdata1 = EffectData()
		effectdata1:SetOrigin(hitPos)
		effectdata1:SetNormal(tr.Normal)
		effectdata1:SetStart(tr.HitNormal)
		effectdata1:SetEntity(self)
		effectdata1:SetFlags(2)
		effectdata1:SetMagnitude(4)
		util.Effect("eff_bulletdrop", effectdata1)
	end
end

function SWEP:CallbackBullet(self, tr)
	return callbackBullet(self, tr)
end

local hg_potatopc

game.AddDecal("Impact.ShootPowderAdd", "decals/burn01a")

local ipairs, ents = ipairs, ents
local ents_FindInCone = ents.FindInCone
local vectorup = Vector(0, 0, 25)
local ang = math.cos( math.rad( 125 ) )
local function gasInertia(pos, force, dir, self, tr)
	--if force >= 150 then return end
	for _, ent in ipairs(ents_FindInCone(pos, dir, force, ang)) do
		--print(ent)
		if IsValid(ent) and not ent:IsNPC() and not ent:IsPlayer() then
			local phys = ent:GetPhysicsObject()

			if (ent:GetClass() == "func_breakable_surf") and !tr.HitPos then
				--ent:Fire("Shatter", "0.5 0.5 100", 0, self, self)
			end

			if IsValid(phys) then
				if phys:GetMass() > 5 then continue end
				local entpos = ent:GetPos()
				local dist = pos:Distance(entpos)
				local falloff = 1.5 - (dist / (force))

				phys:Wake()
				phys:ApplyForceCenter( ( ( (pos - entpos):GetNormalized() + dir) * 2 * ((-phys:GetMass() / 1.5) * (force / 5)) + vectorup ) * falloff)
			end
		end
	end
end

local allowedMats = {
	[MAT_CONCRETE] = true,
	[MAT_METAL] = true
}
bulletHit = function(ply, tr, dmgInfo, bullet, Weapon)
	if CLIENT then return end
	local inflictor = IsValid(ply) and not ply:IsNPC() and ply.GetActiveWeapon and ply:GetActiveWeapon() or dmgInfo:GetInflictor()
	local dmg, force = dmgInfo:GetDamage(), dmgInfo:GetDamage()--dmgInfo:GetDamageForce():Length()

	local trPos, trNormal, trStart = tr.HitPos, tr.HitNormal, tr.StartPos
	
	if tr.MatType == MAT_FLESH then
		util.Decal("Impact.Flesh", trPos + trNormal, trPos - trNormal)
	end

	local dist = trStart:DistToSqr(trPos)
	if dist <= 160000 and (math.random(3) == 2 or force >= 35) and tr.Entity:IsWorld() and allowedMats[tr.MatType] then
		util.ScreenShake(trPos, 3, 1, 1, 128)
	end
	
	-- if force >= 35 and dist <= 1400000 and (math.random(3) == 2 or force >= 45) and !tr.Entity:IsRagdoll() then
	-- 	util.Decal("Impact.ShootPowderAdd", trPos + trNormal, trPos - trNormal)
	-- 	util.ScreenShake(trPos, 3, 10, 1, 150)
	-- end

	-- gasInertia(trPos, force * 3, -tr.Normal, Weapon, tr)
	-- gasInertia(trStart, force * 3, tr.Normal, Weapon, tr)

	local penetration, dmgmul
	if tr.Entity:IsVehicle() then
		penetration, dmgmul = hg.VehiclePenetration(tr.Entity, tr, bullet)
		
		dmgInfo:SetDamage(dmgInfo:GetDamage() * dmgmul)
	end

	timer.Simple(0,function()
		if not bullet then return end
		callbackBullet(Weapon or inflictor, tr, dmg, force, bullet, penetration, penmul)
	end)
end

hg.bulletHit = bulletHit
hg.callbackBullet = callbackBullet

hook.Add("EntityFireBullets", "Thought_NearMiss", function(wep, tInfo)
	if CLIENT then return end
	if not tInfo then return end
	local att = tInfo.Attacker
	local src = tInfo.Src or (IsValid(att) and att:IsPlayer() and att:GetShootPos() or nil)
	if not src then return end
	local dir = tInfo.Dir and tInfo.Dir:GetNormal() or (IsValid(att) and att:IsPlayer() and att:GetAimVector() or nil)
	if not dir then return end
	local dest = src + dir * (tInfo.Distance or 56756)
	local seg = dest - src
	local len2 = seg:LengthSqr()
	if len2 <= 0 then return end
	local range = math.sqrt(len2)
	local filter = {}
	if IsValid(att) then filter[#filter + 1] = att end
	if IsValid(wep) then filter[#filter + 1] = wep end
	for _, ply in player.Iterator() do
		if IsValid(att) and ply == att then continue end
		if not ply:Alive() then continue end
		if ply.organism and ply.organism.otrub then continue end
		local chest = ply:EyePos()
		local t = math.Clamp((chest - src):Dot(seg) / len2, 0, 1)
		if t * range < 150 then continue end
		if (src + seg * t):DistToSqr(chest) >= 80 * 80 then continue end
		local htr = util.TraceLine({start = src, endpos = chest, mask = MASK_SHOT, filter = filter})
		if htr.Entity == ply then continue end
		ply:Notify("A bullet nearly hit you.", 8, "thought_nearmiss", 0, nil, color_white, true)
	end
end)

local bullet = {}
local empty = {}
local vecCone = Vector(0, 0, 0)
local cone, att, att2, owner, primary, ang
local math_Rand, math_random = math.Rand, math.random
local gun
function SWEP:GetWeaponEntity()
	return IsValid(self.worldModel) and IsValid(self:GetOwner()) and self.worldModel or self
end

SWEP.attPos = Vector(0, 0, 0)
SWEP.attAng = Angle(0, 0, 0)
local gun
local vecZero = Vector(0, 0, 0)
local angZero = Angle(0, 0, 0)
local attTbl = {
	Pos = vecZero,
	Ang = angZero
}

function SWEP:GetMuzzleAtt(ent, trueAtt, supressorAdd)
	local owner = IsValid(self) and self:GetOwner() or ent:GetOwner() or ent
	--do return {Pos=Vector(0,0,0),Ang=Angle(0,0,0)} end
	gun = ent or self:GetWeaponEntity()
	if not IsValid(gun) then return attTbl end

	if SERVER then 
		if owner:IsNPC() then 
			attTbl.Pos = owner:EyePos()
			attTbl.Ang = owner:GetAimVector():Angle()
			
			return attTbl 
		end
	end

	--if true then return {Pos = self.desiredPos or vector_origin,Ang = self.desiredAng or angle_zero} end

	local att = gun:GetAttachment(gun:LookupAttachment( self:ShouldUseFakeModel() and self.FakeAttachment or "muzzle"))
	local att = att ~= nil and att or gun:GetAttachment(gun:LookupAttachment("muzzle_flash"))
	--local att = gun:GetAttachment(gun:LookupAttachment("muzzle"))
	--local att = att!=nil and att or gun:GetAttachment(gun:LookupAttachment("muzzle_flash"))
	local attPos = self.attPos
	local attAng = self.attAng

	if not att then
		local angHuy = gun:GetAngles()
		local posHuy = gun:GetPos()
		
		angHuy:RotateAroundAxis(angHuy:Forward(), 90)
		local _,angHuy = LocalToWorld(vecZero,attAng,vecZero,angHuy)
		
		posHuy:Add(angHuy:Up() * attPos[1] + angHuy:Right() * attPos[2] + angHuy:Forward() * attPos[3])
		if supressorAdd and self:HasAttachment("barrel", "supressor") then posHuy:Add(angHuy:Forward() * 10) end

		if self:ShouldUseFakeModel() then posHuy, angHuy = LocalToWorld(self.AttachmentPos, self.AttachmentAng, posHuy, angHuy) end

		attTbl.Pos = posHuy
		attTbl.Ang = angHuy

		return attTbl
	end
	
	if trueAtt then
		local pos, ang = att.Pos, att.Ang
		
		local pos, ang = LocalToWorld(attPos, attAng, pos, ang)
		

		att.Pos = pos
		att.Ang = ang
		ang:RotateAroundAxis(ang:Forward(),self.rotatehuy or 0)
		
		if self:ShouldUseFakeModel() then pos, ang = LocalToWorld(self.AttachmentPos, self.AttachmentAng, pos, ang) end

		--ang:Add(attAng)
		if supressorAdd and self:HasAttachment("barrel", "supressor") then pos:Add(ang:Forward() * 10) end
		--pos:Add(ang:Up() * attPos[1] + ang:Right() * attPos[2] + ang:Forward() * attPos[3])
	end

	if self:ShouldUseFakeModel() then att.Pos, att.Ang = LocalToWorld(self.AttachmentPos, self.AttachmentAng, att.Pos, att.Ang) end

	return att
end

local tr = {}
local att
local util_TraceLine = util.TraceLine

function SWEP:GetTrace(bCacheTrace, desiredPos, desiredAng, NoTrace, closeanim)
	local owner = self:GetOwner()
	
	if IsValid(owner) and owner:IsNPC() then local att = self:GetMuzzleAtt() return nil,SERVER and owner:GetShootPos() or att.Pos,SERVER and owner:GetAimVector():Angle() or att.Ang end
	
	local gun = self:GetWeaponEntity()
	if !IsValid(gun) then return end

	local gunpos, gunang

	if CLIENT and !closeanim then
		gunpos, gunang = self.aimDesiredPos or self.desiredPos, self.aimDesiredAng or self.desiredAng
	else
		gunpos, gunang = self:WorldModel_Transform(true)
	end
	
	gunpos = gunpos or gun:GetPos()
	gunang = gunang or gun:GetAngles()
	--debugoverlay.Line(gunpos, gunpos + gunang:Forward() * 20,0.5,color_white)

	if CLIENT and self:ShouldUseFakeModel() then
		local mat = Matrix()
		mat:SetTranslation(self.FakePos)
		mat:SetAngles(self.FakeAng)
		mat = mat:GetInverse()
		gunpos, gunang = LocalToWorld(mat:GetTranslation(), mat:GetAngles(), gunpos, gunang)
	end

	local pos, ang = LocalToWorld(self.LocalMuzzlePos, self.LocalMuzzleAng, gunpos, gunang)
	
	if NoTrace then self.cache_trace = self.cache_trace or {} self.cache_trace[2] = pos self.cache_trace[3] = ang
		if !bCacheTrace then
			return {}, pos, ang
		else
			return pos, ang
		end
	end

	local dir = ang:Forward()

	local fake = IsValid(owner.FakeRagdoll) and owner.FakeRagdoll or nil
	tr.start = pos
	tr.endpos = pos + dir * 8000
	tr.filter = {self, gun, not owner.suiciding and owner or NULL, not owner.suiciding and fake}

	local trace = util_TraceLine(tr)
	if bCacheTrace then
		self.cache_trace = self.cache_trace or {}
		self.cache_trace[1] = trace
		self.cache_trace[2] = pos
		self.cache_trace[3] = ang
	end

	if IsValid(owner) and owner.IsSuperAdmin and owner:IsSuperAdmin() then
		-- debugoverlay.Line(pos, pos + ang:Forward() * 1000, 0.1, SERVER and Color(255, 0, 0) or Color(0, 0, 255))
		-- debugoverlay.Sphere(trace.HitPos, 1, SERVER and 5 or 0.1, SERVER and Color(255, 0, 0) or Color(0, 255, 0))
	end

	return trace, pos, ang
end

SWEP.ShellEject = "EjectBrass_556"
SWEP.MuzzleEffectType = 1


local images_muzzle = {
	[2] = {"effects/muzzleflash1", "effects/muzzleflash2", "effects/muzzleflash3", "effects/muzzleflash4"},
	[3] = {"effects/gunshipmuzzle","effects/combinemuzzle2"}
}
local vecZero = Vector(0, 0, 0)
local image_distort = "sprites/heatwave"

SWEP.PPSMuzzleEffect = "pcf_jack_mf_mpistol" -- shared in sh_effects.lua

function SWEP:GetLocalHuynyis()
	local gun = self:GetWeaponEntity()
	local owner = self:GetOwner()

	local atth = gun:GetAttachment(gun:LookupAttachment("muzzle"))
	local atth = atth ~= nil and atth or gun:GetAttachment(gun:LookupAttachment("muzzle_flash"))
	
	local att2 = self:GetMuzzleAtt(gun,false)
	local muzzle_local_pos,muzzle_local_ang = WorldToLocal(att2.Pos,att2.Ang,gun:GetPos(),gun:GetAngles())
	if atth then
		muzzle_local_pos,muzzle_local_ang = LocalToWorld(self.attPos,self.attAng,muzzle_local_pos,muzzle_local_ang)
	end
	if not IsValid(owner.FakeRagdoll) then
		muzzle_local_ang:RotateAroundAxis(muzzle_local_ang:Up(),-(self.rotatehuy or 0))
	end

	return muzzle_local_pos,muzzle_local_ang
end

function SWEP:GetRealDebilAttachment(muzzle_local_pos,muzzle_local_ang)
	if not IsValid(owner) then return end
	local gun = self:GetWeaponEntity()
	local owner = self:GetOwner()
	local eyeang = owner:GetAimVector():Angle()
	eyeang[3] = eyeang[3] + (owner:EyeAngles()[3])
	local eyeang = eyeang + (self.weaponAngLerp or angZero)
	local _,ang2 = LocalToWorld(vector_origin,muzzle_local_ang,vector_origin,eyeang)
	local pos,ang = LocalToWorld(muzzle_local_pos,muzzle_local_ang,gun:GetPos(),gun:GetAngles())
	local angh = (owner.suiciding or IsValid(owner.FakeRagdoll)) and ang or ang2

	return pos,angh
end

/*for i, ent in pairs(ents.FindByClass("weapon_akm")) do
	if !IsValid(ent) then continue end
	ent:PrimaryAttack()
end*/

local BARREL_HEAT_MAX = 30
local BARREL_COOL = 1.5
local BARREL_WISP_HEAT = 16
local WIND = Vector(10, 6, 0)
local smokeEmitter

local function SmokeEmitter()
	if not smokeEmitter or not smokeEmitter:IsValid() then smokeEmitter = ParticleEmitter(vector_origin) end
	return smokeEmitter
end

local smokeTex = {"milsim_fx/smoke1", "milsim_fx/smoke2", "milsim_fx/smoke3", "milsim_fx/smoke4"}

local function MuzzleSmoke(pos, fwd, heat, suppressed)
	local em = SmokeEmitter()
	local count = 1
	local thick = math.Clamp(heat / 10, 0.2, 1)

	for i = 1, count do
		local p = em:Add(smokeTex[math_random(#smokeTex)], pos + fwd * math_Rand(2, 6))
		if not p then return end
		p:SetVelocity(fwd * math_Rand(40, 110) + VectorRand() * 10 + Vector(0, 0, 15))
		p:SetGravity(WIND + Vector(0, 0, 18))
		p:SetAirResistance(140)
		p:SetDieTime(math_Rand(0.35, 0.7) * (0.6 + thick))
		p:SetStartAlpha((suppressed and 6 or 10) * (0.5 + thick))
		p:SetEndAlpha(0)
		p:SetStartSize(math_Rand(2, 4))
		p:SetEndSize(math_Rand(4, 8) * (0.6 + thick))
		p:SetRoll(math_Rand(0, 360))
		p:SetRollDelta(math_Rand(-1, 1))
		p:SetColor(180, 180, 180)
		p:SetLighting(true)
	end
end

local FLASH_FP_MUL = 0.55
local flashes = {}

local function MuzzleFlash(pos, dir, size)
	flashes[#flashes + 1] = {
		pos = pos, dir = dir, size = size * math_Rand(0.85, 1.2),
		t = RealTime(), dur = math_Rand(0.04, 0.06), front = math_random(2), rot = math_Rand(0, 360), len = math_Rand(0.8, 1.25),
	}
end

if CLIENT then
	local flashFront = {(Material("milsim_fx/flash_front1")), (Material("milsim_fx/flash_front2"))}
	local flashSide = Material("milsim_fx/flash_side")
	local flashGlow = Material("sprites/light_glow02_add")
	local cFlash, cGlow = Color(255, 255, 255), Color(255, 190, 110)

	hook.Add("PostDrawTranslucentRenderables", "hg_muzzleflash", function(depth, sky)
		if sky or #flashes == 0 then return end
		local now, eye = RealTime(), EyePos()
		local kept = 0

		for i = 1, #flashes do
			local f = flashes[i]
			local age = now - f.t
			if age >= f.dur then continue end
			kept = kept + 1
			flashes[kept] = f

			local k = 1 - age / f.dur
			local s, dir = f.size, f.dir
			cFlash.r, cFlash.g, cFlash.b = 255 * k, 255 * k, 255 * k

			render.SetMaterial(flashSide)
			render.DrawBeam(f.pos - dir, f.pos + dir * 30 * s * f.len, 13 * s, 0, 1, cFlash)

			local fs = 17 * s * (0.8 + 0.4 * k)
			render.SetMaterial(flashFront[f.front])
			render.DrawQuadEasy(f.pos + dir * 3 * s, (eye - f.pos):GetNormalized(), fs, fs, cFlash, f.rot)

			cGlow.r, cGlow.g, cGlow.b = 255 * k, 190 * k, 110 * k
			render.SetMaterial(flashGlow)
			render.DrawSprite(f.pos + dir * 4 * s, 22 * s, 22 * s, cGlow)
		end

		for i = kept + 1, #flashes do flashes[i] = nil end
	end)

	local nextWisp = 0
	hook.Add("Think", "hg_barrel_smoke", function()
		local now = CurTime()
		if nextWisp > now then return end
		local dt = now - (nextWisp - 0.15)
		nextWisp = now + 0.15

		local em
		for _, wep in ipairs(hg.weapons or {}) do
			if not IsValid(wep) or not wep.barrelHeat or wep.barrelHeat <= 0 then continue end
			wep.barrelHeat = math.max(wep.barrelHeat - BARREL_COOL * dt, 0)
			if wep.barrelHeat < BARREL_WISP_HEAT or wep:IsDormant() then continue end

			local att = wep.GetMuzzleAtt and wep:GetMuzzleAtt(nil, true)
			if not att or not att.Pos or att.Pos:DistToSqr(EyePos()) > 1500 * 1500 then continue end

			em = em or SmokeEmitter()
			local strength = math.Clamp((wep.barrelHeat - BARREL_WISP_HEAT) / 12, 0.1, 1)
			local p = em:Add("milsim_fx/wisp", att.Pos)
			if not p then continue end
			p:SetVelocity(VectorRand() * 3 + Vector(0, 0, 12))
			p:SetGravity(WIND * 0.6 + Vector(0, 0, 10 + 10 * strength))
			p:SetAirResistance(60)
			p:SetDieTime(math_Rand(1.2, 2.2))
			p:SetStartAlpha(8 * strength)
			p:SetEndAlpha(0)
			p:SetStartSize(1)
			p:SetEndSize(math_Rand(5, 9))
			p:SetRoll(math_Rand(0, 360))
			p:SetRollDelta(math_Rand(-0.6, 0.6))
			p:SetColor(200, 200, 200)
			p:SetLighting(true)
		end
	end)
end

function SWEP:FireBullet()
	if CLIENT and self.shouldTransmit == false and not self:IsClient() then return end

    local gun = self:GetWeaponEntity()
    local owner = self:GetOwner()
	local isply = IsValid(owner) and owner:IsPlayer()
	local isnpc = IsValid(owner) and owner:IsNPC()
	local ent = owner

	if self:ShouldUseFakeModel() and not self.NoIdleLoop and isply then
		self:PlayAnim("idle", 1)
	end

	if isply then
    	ent = hg.GetCurrentCharacter(owner)
	end

    local ammotype = hg.ammotypeshuy[self.Primary.Ammo].BulletSettings
    
	if SERVER and !timer.Exists("ShootWeaponAfterDeath"..self:EntIndex()) then
		timer.Create("ShootWeaponAfterDeath"..self:EntIndex(), 0.1, 1, function()
			if (!IsValid(owner) or !owner:Alive()) and self.Primary and self.Primary.Automatic then
				self:PrimaryAttack()
			end
		end)
	end

    local att = self:GetMuzzleAtt(gun, true)
    if not att then return end
    local pos, ang = att.Pos, att.Ang
    //if not isply and not owner:IsNPC() then return end
    local fakeGun = self:GetNWEntity("fakeGun")

    local primary = self.Primary

	if isply then
		owner:LagCompensation(true)
	end

	self:WorldModel_Transform()
	local tr, pos, ang = self:GetTrace(true)

	if isply then
		owner:LagCompensation(false)
	end

	local trace
	local dir = ang:Forward()
	if isply then
		//print(gun:GetAngles(), dir, owner.offsetView)
		local dist, point = util.DistanceToLine(pos, pos - dir * 50, owner:EyePos())
		local tr = {}
		tr.start = point
		tr.endpos = pos
		tr.filter = {owner, ent, SERVER and hg.ragdollFake[owner]}
		trace = util.TraceLine(tr)
	end

    local numbullet = ammotype.NumBullet or 1

	if not IsValid(owner) then
		local phys = self:GetPhysicsObject()

		if IsValid(phys) then
			phys:ApplyForceOffset(-dir * self.Primary.Force * 5, pos)
		end
	else
		local char = hg.GetCurrentCharacter(owner)
		local phys = char:GetPhysicsObjectNum(0)
		
		if IsValid(phys) then
			phys:ApplyForceCenter(-dir * math.min(self.Primary.Force, 70) * 40 * (self.NumBullet or 1))
		end
	end

	--[[local enta = ents.Create("prop_physics")
	enta:SetModel("models/props_c17/lampShade001a.mdl")
	enta:SetPos(head:GetTranslation() + head:GetAngles():Forward() * 15)
	enta:Spawn()
	enta:SetSolidFlags(FSOLID_NOT_SOLID)
	enta:GetPhysicsObject():EnableMotion(false)--]]

	local headpos, headang

	if CLIENT then
		if IsValid(ent) then
			local head = ent:GetBoneMatrix(ent:LookupBone("ValveBiped.Bip01_Head1"))

			if head then
				headpos, headang = head:GetTranslation(), head:GetAngles()
			else
				headpos, headang = ent:GetPos(), ent:GetAngles()
			end
		end
	else
		--[[if IsValid(ent) then
			headpos, headang = ent:GetBonePosition(ent:LookupBone("ValveBiped.Bip01_Head1"))
			headpos = headpos + headang:Forward() * 3-- - dir * 10
		end]]
		if IsValid(ent) then
			local head = ent:GetBoneMatrix(ent:LookupBone("ValveBiped.Bip01_Head1"))

			if head then
				headpos, headang = head:GetTranslation(), head:GetAngles()
			else
				headpos, headang = ent:GetPos(), ent:GetAngles()
			end
		end
	end
	

	local willsuicide = IsValid(owner) and owner:GetNWFloat("willsuicide", 0) != 0 and owner:GetNWFloat("willsuicide", 0) or ((owner.startsuicide or CurTime()) + 1) or CurTime() + 1
	local suiciding = owner.suiciding
	local willsuicidereal = (suiciding and (willsuicide == 0 or willsuicide < CurTime()))
	if isnpc then
		suiciding, willsuicidereal = false, false
	end

	local bullet = {}
	bullet.Src = willsuicidereal and headpos or pos
	bullet.Dir = dir
	bullet.Attacker = owner
	bullet.DisableLagComp = isply and owner:IsBot() or nil
	
	if IsValid(owner) and owner.IsSuperAdmin and owner:IsSuperAdmin() then
    	--debugoverlay.Line(bullet.Src, bullet.Src + bullet.Dir * 1000, 5, SERVER and Color(255, 0, 0) or Color(0, 0, 255))
    	--debugoverlay.Sphere(bullet.Src, 10, 5, SERVER and Color(255, 0, 0) or Color(0, 0, 255))
    	--debugoverlay.Sphere(headpos, 10, 5, SERVER and Color(255, 0, 0) or Color(0, 0, 255))
	end

	if isnpc and CLIENT then
		local npcYawOffset = math.Remap( owner:GetPoseParameter("aim_yaw"),0,1,-60,60 )
		local npcPitchOffset = math.Remap( owner:GetPoseParameter("aim_pitch"),0,1,-88,50 )
		bullet.Dir = (owner:GetAngles()+AngleRand(-4,4)+Angle(npcPitchOffset,npcYawOffset,0)):Forward()
	end

	bullet.Force = ammotype.Force and ammotype.Force / 1.5 or primary.Force
    bullet.Damage = ammotype.Damage or primary.Damage or 25
	bullet.Damage = bullet.Damage * (self.Supressor and 0.9 or 1) * (self.DamageMultiplier or 1)

	bullet.Spread = (ammotype.Spread or self.Primary.Spread or 0) * 3
	bullet.Num = 1
	
	bullet.AmmoType = primary.Ammo
	bullet.TracerName = self.Tracer or "nil"
    bullet.IgnoreEntity = nil
    bullet.Callback = bulletHit

	local filter = {self, self.worldModel}
	if IsValid(owner) and owner.InVehicle and owner:InVehicle() then
		local veh = owner:GetVehicle()
		
		table.insert(filter, veh)
		table.insert(filter, veh:GetParent())

		if veh.seats then
			for i, seat in pairs(veh.seats) do
				table.insert(filter, seat)
			end
		end
	end

    bullet.Speed = ammotype.Speed
	bullet.Distance = ammotype.Distance or 56756
	bullet.Filter = filter

	bullet.noricochet = ammotype.noricochet
	
	local f1 = not owner.suiciding and owner or nil
	local f2 = owner:IsPlayer() and owner:InVehicle() and owner:GetVehicle() or nil
	local f3 = owner:IsPlayer() and owner.GetSimfphys and IsValid(owner:GetSimfphys()) and owner:GetSimfphys() or nil
	local f4 = owner:IsPlayer() and owner:InVehicle() and owner.FakeRagdoll
	local f5 = IsValid(owner.OldRagdoll) and owner.OldRagdoll or nil
	
	if IsValid(f1) then table.insert(bullet.Filter, 1, f1) end
	if IsValid(f2) then table.insert(bullet.Filter, 1, f2) end
	if IsValid(f3) then table.insert(bullet.Filter, 1, f3) end
	if IsValid(f4) then table.insert(bullet.Filter, 1, f4) end
	if IsValid(f5) then table.insert(bullet.Filter, 1, f5) end

	bullet.Inflictor = self
	bullet.DontUsePhysBullets = self.DontUsePhysBullets
	if isnpc then
		--[[self.DontUsePhysBullets = true
		bullet.DontUsePhysBullets = true]]
		bullet.IgnoreEntity = owner
	end
	
    for i = 1, numbullet do
		local bullet = table.Copy(bullet)
		bullet.penetrated = 0
		bullet.MaxPenLen = 100
		bullet.Penetration = (ammotype.Penetration or (-(-self.Penetration))) * (self.PenetrationMultiplier or 1)
		bullet.Diameter = ammotype.Diameter or 1

		if SERVER and owner.suiciding and willsuicidereal then
			local dmginfo = DamageInfo()
			dmginfo:SetDamage(bullet.Damage)
			dmginfo:SetInflictor(self)
			dmginfo:SetAttacker(owner)
			dmginfo:SetDamageType(DMG_BULLET)
			dmginfo:SetDamageForce(dir * bullet.Force)
			dmginfo:SetDamagePosition(headpos)
			ent:TakeDamageInfo(dmginfo)
		end

		if(hg.PhysBullet and self.UsePhysBullets)then
			if(SERVER)then
				hg.PhysBullet.CreateBullet(bullet)
			end
		else
			--if owner.suiciding then bullet.DisableLagComp = true end
			self:FireLuaBullets(bullet)

			if CLIENT and !GetGlobalBool("PhysBullets_ReplaceDefault") then
				if tr and i <= 2 then
					local effectdata1 = EffectData()
					if tr.HitPos then effectdata1:SetOrigin(tr.HitPos) end
					if tr.StartPos then effectdata1:SetStart(pos) end
					effectdata1:SetEntity(self)
					effectdata1:SetMagnitude(1)
					util.Effect("eff_tracer", effectdata1)
				end
			end
		end
    end

	if CLIENT then
		local att = self:GetMuzzleAtt(gun, true)
		if not att then return end
		local pos, ang = att.Pos, att.Ang

		local mul = self.MuzzleMul or 1
		local barrel = self.attachments and self.attachments.barrel and self.attachments.barrel[1]
		local barrelInfo = barrel and hg.attachments.barrel[barrel]
		local noFlash = self.Supressor or (barrelInfo and barrelInfo.reducedMuzzleEffect)

		if mul > 0 then
			local remote = !self:IsLocal()
			local hidden = remote and ent.NotSeen

			if not hidden then
				if not noFlash then
					local size = math.Clamp((primary.Force or 25) / 35, 0.6, 1.4) * (numbullet > 1 and 1.3 or 1) * (self:IsLocal() and FLASH_FP_MUL or 1)
					MuzzleFlash(pos, ang:Forward(), size)
				end

				self.barrelHeat = math.min((self.barrelHeat or 0) + (self.Supressor and 0.6 or 1) * numbullet ^ 0.5, BARREL_HEAT_MAX)
				if hg.ShotFXAllowed("muzzlesmoke", 0.12) then
					MuzzleSmoke(pos, ang:Forward(), self.barrelHeat, self.Supressor)
				end
			end

			hg_potatopc = hg_potatopc or hg.ConVars.potatopc
			if not noFlash and not hg_potatopc:GetBool() and (not remote or (not hidden and (ent.lodDistSqr or 0) < 1200 * 1200 and hg.ShotFXAllowed("dlight", 0.1))) then
				local dlight = DynamicLight(self:EntIndex())
				dlight.pos = pos
				dlight.r = math_random(245, 255)
				dlight.g = math_random(245, 255)
				dlight.b = math_random(150, 200)
				dlight.brightness = math_Rand(7, 8)
				dlight.Decay = 4000
				dlight.Size = math_Rand(60, 75) * mul
				dlight.DieTime = CurTime() + 1 / 60
			end
		end
	end

	self:PostFireBullet(bullet)
end

function SWEP:PostFireBullet()
end

if CLIENT then
	net.Receive("reject shell",function()
		local ent = net.ReadEntity()
		if ent and ent.RejectShell then
			ent:RejectShell(net.ReadString())
		end
	end)

	local shellDistSqr = 768 * 768

	function SWEP:RejectShell(shell)
		if not shell then return end
		if LocalPlayer():EyePos():DistToSqr(self:GetPos()) > shellDistSqr then return end
		if not self:IsLocal() and not hg.ShotFXAllowed("shell", 0.08) then return end
		local gun = self:GetWM()
		if not IsValid(gun) then return end
		local attmuzle = self:GetMuzzleAtt(gun, true)
		local att = gun:GetAttachment(gun:LookupAttachment(self.FakeEjectBrassATT or "ejectbrass")) or gun:GetAttachment(gun:LookupAttachment("shell"))
		local pos, ang
		if not att then
			pos, ang = gun:GetPos(), gun:GetAngles()
		else
			pos, ang = att.Pos, att.Ang
		end

		local _
		if self.EjectPos then pos = gun:GetPos() + ang:Right() * self.EjectPos.x + ang:Up() * self.EjectPos.z + ang:Forward() * self.EjectPos.y end
		if self.EjectAng then _,ang = LocalToWorld(vecZero,self.EjectAng,vecZero,ang) end

		local ammotype = hg.ammotypeshuy[self.Primary.Ammo].BulletSettings
		local ejectAng = attmuzle.Ang
		if self.EjectAddAng then
			_,ejectAng = LocalToWorld(vecZero,self.EjectAddAng,vecZero,attmuzle.Ang) 
		end
		if self.CustomSecShell then self:MakeShell(self.CustomSecShell, pos, ejectAng, ang:Forward() * 75) end
		if ammotype.Shell or self.CustomShell then self:MakeShell(ammotype.Shell or self.CustomShell, pos, ejectAng, ang:Forward() * 105) return end
		local effectdata = EffectData()
		effectdata:SetOrigin(pos)
		effectdata:SetAngles(ang)
		effectdata:SetFlags(25)
		util.Effect(shell, effectdata)
	end
else
	util.AddNetworkString("reject shell")
	function SWEP:RejectShell(shell)
		net.Start("reject shell")
			net.WriteEntity(self)
			net.WriteString(shell)
		net.SendPVS(self:GetPos())
	end
end
