-- "addons\\loop\\lua\\weapons\\homigrad_base\\sh_holster_deploy.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
AddCSLuaFile()
--
SWEP.CooldownHolster = 0.75
SWEP.HolsterSnd = {"homigrad/weapons/holster_rifle.mp3", 55, 100, 110}
SWEP.CooldownDeploy = 1
SWEP.DeploySnd = {"homigrad/weapons/draw_rifle.mp3", 65, 100, 110}

--!! fix ts shit
function SWEP:Step_HolsterDeploy(time)
	self.deploy = self:GetDeploy() != 0 and self:GetDeploy() or nil
	--self.holster = self:GetHolster() != 0 and self:GetHolster() or nil

	if self.deploy and self.deploy < time then if self.Deploy_End then self:Deploy_End() end end
	--if self.holster and self.holster < time then if self.Holster_End then self:Holster_End() end end
end

function SWEP:WeaponDeployPost()
end

SWEP.DeployShiftMul = 0.55
SWEP.DeployAltMul = 1.6

function SWEP:GetDrawStyle()
	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() or IsValid(owner.FakeRagdoll) then return end
	if owner:KeyDown(IN_WALK) then return "alt" end
	if owner:KeyDown(IN_SPEED) then return "shift" end
end

function SWEP:StartDeploy()
	local style = self:GetDrawStyle()
	local mul = style == "shift" and self.DeployShiftMul or style == "alt" and self.DeployAltMul or 1

	self.deployDuration = self.CooldownDeploy / self.Ergonomics * mul
	self.deploy = CurTime() + self.deployDuration
	self:SetDeploy(self.deploy)

	if SERVER then self:ApplyDrawPosture(style) end

	return style
end

if SERVER then return end

--SWEP.endedholster = false
function SWEP:Holster(wep)
	--[[if self.endedholster == true then
		input.SelectWeapon(wep)
		return true
	end]]

	--self.endedholster = false

	--if self.holster ~= nil then return false end

	if not IsFirstTimePredicted() then return end

	if self.CleanupARC9ClientModels then
		self:CleanupARC9ClientModels()
	end

	if self.deploy then
		self:SetDeploy(0)
		self.deploy = nil
	end
	self.reload = nil

	if self.WorldModelFake then self:PlayAnim("idle", 1, not self.NoIdleLoop) end

	do return true end --!!

	self:AttachAnim()

	local time = CurTime()
	if self.holster and self.holster - CurTime() < 0 then self:Holster_End() end

	wep = IsValid(wep) and wep or self:GetOwner():GetWeapon("weapon_hands_sh")
	self:SetHolsterWep(wep)

	self.holster = time + self.CooldownHolster / self.Ergonomics
	self:SetHolster(self.holster)

	--self.endedholster = true

	return true
end

function SWEP:Holster_End()
	if IsValid(self:GetHolsterWep()) then
		input.SelectWeapon(self:GetHolsterWep())
	end

	if not IsValid(self:GetOwner()) or self:GetOwner():GetActiveWeapon() ~= self then
		self:SetHolsterWep(NULL)
		self.holster = nil
		self:SetHolster(0)
	end

	--self.endedholster = false
end

function SWEP:Deploy()
	--if not IsFirstTimePredicted() then return end

	if self.MagIndex and IsValid(self:GetWM()) then
		self:GetWM():ManipulateBoneScale(self.MagIndex, vector_origin)
	end

	if self.WorldModelFake then self:PlayAnim("idle", 1, not self.NoIdleLoop) end

	--[[self.holster = nil
	self:SetHolster(0)]]

	self:StartDeploy()

	return true
end

function SWEP:Deploy_End()
	self.deploy = nil
	self:SetDeploy(0)
end
