-- "addons\\loop\\gamemodes\\zcity\\entities\\entities\\func_bomb_target.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if (SERVER) then AddCSLuaFile() end

ENT.Type = "brush"
ENT.PrintName = "bomb_target"
ENT.Category = "cstrike"
ENT.Spawnable = false
ENT.AdminOnly = true

function ENT:Initialize()

    --self:DrawShadow( false )
	--self:SetSolid( SOLID_BBOX )
	--self:SetCollisionGroup( COLLISION_GROUP_WORLD )
	--self:SetMoveType( 0 )
	--self:UseTriggerBounds(true)
	--self:SetTrigger( true )

end