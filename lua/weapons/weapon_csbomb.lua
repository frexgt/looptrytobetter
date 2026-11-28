-- "addons\\loop\\lua\\weapons\\weapon_csbomb.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end
SWEP.Base = "weapon_base"
SWEP.PrintName = "C4 Bomb"
SWEP.Instructions = "Carried on the back.\nLMB to drop it, then use it in the bombsite to plant."
SWEP.Category = "Weapons - Explosive"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.HoldType = "slam"
SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/csgo/w_ied.mdl"
if CLIENT then
	SWEP.WepSelectIcon = Material("vgui/wep_jack_hmcd_c4_charge")
	SWEP.IconOverride = "vgui/wep_jack_hmcd_c4_charge.png"
	SWEP.BounceWeaponIcon = false
end
SWEP.Weight = 0
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false
SWEP.Slot = 4
SWEP.SlotPos = 1
SWEP.WorkWithFake = true

SWEP.offsetVec = Vector(4, -3, -1)
SWEP.offsetAng = Angle(90, -55, 90)

SWEP.holsteredBone = "ValveBiped.Bip01_Spine1"
SWEP.holsteredPos = Vector(4, -3.5, 0)
SWEP.holsteredAng = Angle(0, 0, 90)

function SWEP:SetHold(value)
	self:SetWeaponHoldType(value)
	self:SetHoldType(value)
	self.holdtype = value
end

function SWEP:Initialize()
	self:SetHold(self.HoldType)
end

function SWEP:Deploy()
	return true
end

function SWEP:Holster(wep)
	return true
end

function SWEP:PrimaryAttack()
	if CLIENT then return end
	self:SetNextPrimaryFire(CurTime() + 1)

	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	local ent = ents.Create("bomb")
	ent:SetPos(owner:EyePos() + owner:GetAimVector() * 30)
	ent:SetAngles(Angle(0, owner:EyeAngles()[2], 0))
	ent:Spawn()
	ent.tbl = self.tbl

	if zb then zb.bomb = ent end

	owner:SelectWeapon("weapon_hands_sh")
	owner:StripWeapon("weapon_csbomb")

	local inv = owner.inventory
	if istable(inv) and istable(inv.Weapons) and inv.Weapons["weapon_csbomb"] then
		inv.Weapons["weapon_csbomb"] = nil
		owner:SetNetVar("Inventory", inv)
	end
end

function SWEP:SecondaryAttack()
end

function SWEP:Reload()
end

if SERVER then
	local function DropBomb(ply)
		if not IsValid(ply) then return end
		local wep = ply:GetWeapon("weapon_csbomb")
		local inv = ply.inventory
		local listed = istable(inv) and istable(inv.Weapons) and inv.Weapons["weapon_csbomb"]
		if not IsValid(wep) or wep:GetOwner() ~= ply or wep.bombDropped then
			if listed then
				inv.Weapons["weapon_csbomb"] = nil
				ply:SetNetVar("Inventory", inv)
			end
			return
		end

		wep.bombDropped = true
		wep.NoDrop = true

		local body = hg.GetCurrentCharacter and hg.GetCurrentCharacter(ply) or ply
		local pos = (IsValid(body) and body or ply):GetPos() + vector_up * 20
		local tr = util.TraceLine({start = ply:GetPos() + vector_up * 40, endpos = pos, filter = {ply, body}, mask = MASK_SOLID_BRUSHONLY})

		local ent = ents.Create("bomb")
		ent:SetPos(tr.HitPos)
		ent:SetAngles(Angle(0, ply:EyeAngles().y, 0))
		ent:Spawn()
		ent.tbl = IsValid(wep) and wep.tbl or (zb and CurrentRound and CurrentRound())

		local phys = ent:GetPhysicsObject()
		if IsValid(phys) then phys:SetVelocity(ply:GetVelocity() * 0.5 + VectorRand() * 30) end

		if zb then zb.bomb = ent end

		if listed then
			inv.Weapons["weapon_csbomb"] = nil
			ply:SetNetVar("Inventory", inv)
		end
		if IsValid(wep) then
			if ply:GetActiveWeapon() == wep then ply:SetActiveWeapon(NULL) end
			wep:Remove()
		end
	end

	hook.Add("PlayerCanPickupWeapon", "weapon_csbomb_team", function(ply, wep)
		if wep:GetClass() ~= "weapon_csbomb" or engine.ActiveGamemode() == "sandbox" then return end
		if ply:Team() ~= 0 then return false end
	end)

	hook.Add("DoPlayerDeath", "weapon_csbomb_death", DropBomb)
	hook.Add("Player_Death", "weapon_csbomb_death", DropBomb)
	hook.Add("PlayerDisconnected", "weapon_csbomb_death", DropBomb)
	hook.Add("ItemsTransfered", "weapon_csbomb_death", function(ply, ragdoll)
		local inv = IsValid(ragdoll) and ragdoll.inventory
		if not istable(inv) or not istable(inv.Weapons) or not inv.Weapons["weapon_csbomb"] then return end
		inv.Weapons["weapon_csbomb"] = nil
		ragdoll:SetNetVar("Inventory", inv)
	end)
else
	local handMdl, backMdl

local function getMdl(old)
	if not IsValid(old) then
		old = ClientsideModel("models/weapons/csgo/w_ied.mdl")
		old:SetNoDraw(true)
	end
	return old
end

function SWEP:DrawWorldModel()
	if not IsValid(self:GetOwner()) then
		self:DrawWorldModel2()
	end
end

function SWEP:DrawWorldModel2(nodraw)
	handMdl = getMdl(handMdl)

	local owner = hg.GetCurrentCharacter(self:GetOwner())
	if not IsValid(owner) then
		handMdl:SetPos(self:GetPos())
		handMdl:SetAngles(self:GetAngles())
	else
		local boneid = owner:LookupBone("ValveBiped.Bip01_R_Hand")
		if not boneid then return end
		local matrix = owner:GetBoneMatrix(boneid)
		if not matrix then return end
		local newPos, newAng = LocalToWorld(self.offsetVec, self.offsetAng, matrix:GetTranslation(), matrix:GetAngles())
		handMdl:SetPos(newPos)
		handMdl:SetAngles(newAng)
	end

	handMdl:SetupBones()
	if not nodraw then handMdl:DrawModel() end
end

hook.Add("CoolPostDrawAppearance", "weapon_csbomb_back", function(ent, ply)
	if not ply.GetWeapon then return end
	local wep = ply:GetWeapon("weapon_csbomb")
	if not IsValid(wep) or ply:GetActiveWeapon() == wep then return end

	local boneid = ent:LookupBone(wep.holsteredBone)
	if not boneid then return end
	local matrix = ent:GetBoneMatrix(boneid)
	if not matrix then return end

	backMdl = getMdl(backMdl)
	local pos, ang = LocalToWorld(wep.holsteredPos, wep.holsteredAng, matrix:GetTranslation(), matrix:GetAngles())
	backMdl:SetPos(pos)
	backMdl:SetAngles(ang)
	backMdl:SetupBones()
	backMdl:DrawModel()
end)
end
