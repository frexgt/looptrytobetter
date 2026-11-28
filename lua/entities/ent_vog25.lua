-- "addons\\loop\\lua\\entities\\ent_vog25.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
ENT.Base        = "projectile_base"
ENT.Author      = "Lazzy"
ENT.Category    = "ZCity Other"
ENT.PrintName   = "VOG25"
ENT.Spawnable   = false
ENT.AdminOnly   = true

ENT.Model       = "models/weapons/40x46_m381.mdl"
ENT.Sound       = "ex2.wav"
ENT.SoundFar    = "m67/m67_detonate_far_dist_01.wav"
ENT.SoundWater  = "m67/water/m67_water_detonate_01.wav"

ENT.Speed        = 76
ENT.TruhstTime   = 0
ENT.BlastDamage  = 199
ENT.BlastDis     = 7
ENT.Fragmentation = 10
ENT.SafetyDistance = 7

if SERVER then

    util.PrecacheSound(ENT.Sound)
    util.PrecacheSound(ENT.SoundFar)
    util.PrecacheSound(ENT.SoundWater)

    function ENT:Initialize()
        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        self:DrawShadow(true)
        self:SetUseType(SIMPLE_USE)
        self:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:SetMass(0.45)
            phys:EnableGravity(true)
            phys:SetDamping(0, 0)
            phys:Wake()
        end

        self.StartPos    = self:GetPos()
        self.SafetyArmed = false
    end

    function ENT:CheckSafetyDistance()
        if not self.StartPos then
            self.StartPos = self:GetPos()
            return false
        end

        local dist = self:GetPos():Distance(self.StartPos)

        if dist >= (self.SafetyDistance / 0.01905) and not self.SafetyArmed then
            self.SafetyArmed = true
            self:EmitSound("buttons/button16.wav", 50, 150, 0.3)
        end

        return self.SafetyArmed
    end

    local function IsSoftSurface(trace)
        local surfName = util.GetSurfacePropName(trace.SurfaceProps or 0):lower()
        return surfName:find("dirt")   or
               surfName:find("mud")    or
               surfName:find("grass")  or
               surfName:find("sand")   or
               surfName:find("gravel") or
               surfName:find("snow")   or
               surfName:find("flesh")  or
               surfName:find("foliage")
    end

    function ENT:AboutToHit2(trace)
        return true
    end

    function ENT:PhysicsCollide2(data, physobj)
        if self.Exploded then return true end

        local hitPos    = data.HitPos
        local hitNormal = data.HitNormal
        local hitEntity = data.HitEntity

        local tr = util.TraceHull({
            start  = self:GetPos(),
            endpos = hitPos,
            mins   = Vector(-2, -2, -2),
            maxs   = Vector(2, 2, 2),
            filter = self
        })

        local trace = {
            Hit          = tr.Hit,
            HitPos       = tr.HitPos     or hitPos,
            HitNormal    = tr.HitNormal  or hitNormal,
            Entity       = tr.Entity     or hitEntity,
            MatType      = tr.MatType    or 0,
            HitTexture   = tr.HitTexture or "unknown",
            SurfaceProps = tr.SurfaceProps or 0
        }

        local armed = self:CheckSafetyDistance()

        if IsSoftSurface(trace) then
            if IsValid(physobj) then
                physobj:EnableMotion(false)
                physobj:Sleep()
                physobj:SetVelocity(Vector(0, 0, 0))
                physobj:SetAngleVelocity(Vector(0, 0, 0))
            end
            self:SetMoveType(MOVETYPE_NONE)

            if armed then
                timer.Simple(0.08, function()
                    if IsValid(self) and not self.Exploded then
                        self:Detonate()
                    end
                end)
            end
        else
            if armed then
                self:Detonate()
            end
        end

        return true
    end

    function ENT:Think()
        if self.Removed then return end

        if not self.SafetyArmed then
            self:CheckSafetyDistance()
        end

        if self.DetonateTime and CurTime() >= self.DetonateTime then
            if not self.Exploded then
                self:Detonate()
            end
            return
        end

        self:NextThink(CurTime())
        return true
    end

end
