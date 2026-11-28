-- "addons\\loop\\gamemodes\\zcity\\entities\\entities\\ent_sc_case.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "SC Case"
ENT.Spawnable = false

if CLIENT then return end

local MODEL = "models/props_c17/SuitCase001a.mdl"

function ENT:Initialize()
	self:SetModel(MODEL)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetUseType(SIMPLE_USE)

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetMass(15)
		phys:Wake()
	end
end

function ENT:Use(activator)
	if not IsValid(activator) or not activator:IsPlayer() then return end
	if activator:Team() ~= 0 then return end
	if activator:GetNWBool("sc-havecase", false) then return end

	activator:SetNWBool("sc-havecase", true)
	activator:EmitSound("items/itempickup.wav")

	PrintMessage(HUD_PRINTTALK, activator:Name().." picked up the case.")

	self:Remove()
end
