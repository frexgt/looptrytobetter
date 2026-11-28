-- "addons\\loop\\lua\\weapons\\weapon_immuno_blocker.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if SERVER then AddCSLuaFile() end

SWEP.Base = "weapon_painkillers"
SWEP.PrintName = "Immuno Blocker"
SWEP.Instructions = "Pushes the sandevistan burnout timer back by 10 seconds. RMB to use on someone else."
SWEP.Category = "ZCity Medicine"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.modeNames = {
	[1] = "immuno blocker"
}

if SERVER then
	function SWEP:Heal(ent, mode)
		if not IsValid(ent) or not ent:IsPlayer() then return end

		if SANDEVISTAN then
			if SANDEVISTAN.useTime then
				SANDEVISTAN.useTime[ent] = math.max((SANDEVISTAN.useTime[ent] or 0) - 10, 0)
			end

			-- Already under the implant: the burnout timer itself gets 10 more seconds.
			if ent == SANDEVISTAN.activeUser or (SANDEVISTAN.counters and SANDEVISTAN.counters[ent]) then
				local userEnd = SANDEVISTAN.userEnd and SANDEVISTAN.userEnd[ent]
				if userEnd then SANDEVISTAN.userEnd[ent] = userEnd + 10 end
			end
		end

		local owner = self:GetOwner()
		if IsValid(owner) then
			local entOwner = IsValid(owner.FakeRagdoll) and owner.FakeRagdoll or owner
			entOwner:EmitSound("snd_jack_hmcd_pillsuse.wav", 60, math.random(95, 105))
		end

		if self.modeValues then self.modeValues[1] = 0 end
		if IsValid(owner) then owner:SelectWeapon("weapon_hands_sh") end
		self:SpawnGarbage(nil, nil, "snd_jack_hmcd_foodbounce.wav")
		self:Remove()

		return true
	end
end
