-- "addons\\loop\\lua\\entities\\ent_hg_spoon.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Spoon"
ENT.Spawnable = false
ENT.Model = ""

ENT.PhysicsSounds = true

function ENT:Initialize()
	self:PhysicsInit(SOLID_VPHYSICS)

	if not IsValid(self:GetPhysicsObject()) then
		local mins, maxs = self:GetModelBounds()
		if not mins or (maxs - mins):LengthSqr() < 1 then
			mins, maxs = Vector(-0.4, -1, -2), Vector(0.4, 1, 2)
		end

		self:PhysicsInitBox(mins, maxs)
		self:SetCollisionBounds(mins, maxs)
	end

	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	self:DrawShadow(true)

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetMass(1)
		phys:Wake()
		phys:EnableMotion(true)
		phys:SetMaterial("metal")
        phys:AddAngleVelocity(VectorRand(-50,50))
	end

	if SERVER then
		SafeRemoveEntityDelayed(self, 60)
	end
end

function ENT:OnRemove()

end

function ENT:Draw()
    self:DrawModel()
end
