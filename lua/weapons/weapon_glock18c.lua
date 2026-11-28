-- "addons\\loop\\lua\\weapons\\weapon_glock18c.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
SWEP.Base = "weapon_glock17"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.PrintName = "Glock 18C"
SWEP.Author = "Glock GmbH"
SWEP.Instructions = "Glock is a brand of polymer-framed, short recoil-operated, striker-fired, locked-breech semi-automatic pistols designed and produced by Austrian manufacturer Glock Ges.m.b.H. Thats version of Glock is 18 chambered in 9x19 ammo, has full-auto mode."
SWEP.Category = "Weapons - Pistols"
SWEP.WorldModel = "models/weapons/w_pist_deagle.mdl"
SWEP.Slot = 2
SWEP.SlotPos = 10

SWEP.FakeBodyGroups = "1150000000"

SWEP.WepSelectIcon2 = Material("entities/arc9_eft_glock18c.png")
SWEP.IconOverride = "entities/arc9_eft_glock18c.png"

SWEP.Primary.Automatic = true
SWEP.Primary.Wait = 0.04545
SWEP.AnimShootHandMul = 0.01

SWEP.punchmul = 0.5
SWEP.punchspeed = 3

SWEP.podkid = 0.5

function SWEP:PrimaryShootPost()
	if not CLIENT then return end
	if self.reload then return end
	if not self:ShouldUseFakeModel() then return end

	local worldModel = self:GetWM()
	if not IsValid(worldModel) then return end

	local sequenceID = worldModel:LookupSequence("fire")
	if sequenceID == nil or sequenceID < 0 then return end

	self.AnimList.fire = "fire"
	self:PlayAnim("fire", worldModel:SequenceDuration(sequenceID) > 0 and worldModel:SequenceDuration(sequenceID) or 0.4, false, function()
		if not IsValid(self) then return end
		local wm = self:GetWM()
		if self:Clip1() <= 0 and IsValid(wm) then
			local emptySeq = wm:LookupSequence("idle_empty")
			if emptySeq ~= nil and emptySeq >= 0 then
				self:PlayAnim("idle_empty", 1, not self.NoIdleLoop)
				return
			end
		end
		self:PlayAnim("idle", 1, not self.NoIdleLoop)
	end)
end
