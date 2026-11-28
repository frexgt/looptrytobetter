-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_coil.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
LoopParkourModules = LoopParkourModules or {}

local function LoopCoilCheck(ply, mv, cmd)
    if LoopGet(ply, "LoopCoil") then return true end
    if CurTime() < LoopGet(ply, "LoopRollPrime") then return false end
    if LoopGet(ply, "LoopMantle") ~= 0 then return false end
    if LoopGet(ply, "LoopClimb") ~= 0 then return false end
    if LoopGet(ply, "LoopWallrun") ~= 0 then return false end
    if ply:GetMoveType() == MOVETYPE_NOCLIP then return false end
    if ply:GetMoveType() == MOVETYPE_LADDER then return false end
    if ply:OnGround() then return false end
    if mv:GetVelocity().z < -350 then return false end
    if LoopGet(ply, "LoopCoilTime") > CurTime() then return false end
    if not mv:KeyPressed(IN_DUCK) then return false end
    if CLIENT then
        local ang = ply:EyeAngles()
        ang.x = 0
        ang.z = 0
        ply.LoopOrigEyeAng = ang
    end
    LoopParkourEvent("coil", ply)
    LoopSet(ply, "LoopCoilJumped", false)
    LoopSet(ply, "LoopJumpAnim", "")
    LoopClothSound(ply, "VaultSwish")
    LoopSet(ply, "LoopCoil", true)
    LoopSet(ply, "LoopCoilTime", CurTime() + 1)
    if IsFirstTimePredicted() then
        ply:ViewPunch(Angle(0.5, 0, 0))
    end
    return true
end

local function LoopCoilThink(ply, mv, cmd)
    if not LoopGet(ply, "LoopCoil") then return false end
    if ply:GetMoveType() ~= MOVETYPE_WALK then
        LoopSet(ply, "LoopCoil", false)
        return false
    end
    if LoopGet(ply, "LoopMantle") ~= 0 then
        LoopSet(ply, "LoopCoil", false)
        return false
    end
    local coyote = not LoopGet(ply, "LoopJumped") and CurTime() - LoopGet(ply, "LoopAirSince") < 0.3
    if not LoopGet(ply, "LoopCoilJumped") and coyote and mv:KeyPressed(IN_JUMP) then
        LoopSet(ply, "LoopCoilJumped", true)
        LoopSet(ply, "LoopJumped", true)
        local vel = mv:GetVelocity()
        vel.z = ply:GetJumpPower()
        mv:SetVelocity(vel)
        LoopParkourEvent("coiljump", ply)
        LoopClothSound(ply, "VaultSwish")
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(-1.5, 0, 0))
        end
    end
    if ply:OnGround() or LoopGet(ply, "LoopCoilTime") < CurTime() or not ply:Alive() then
        LoopSet(ply, "LoopCoil", false)
        LoopSet(ply, "LoopCoilTime", 0)
        if ply:OnGround() and ply:Alive() and not LoopSlideWillLand(ply) then
            if IsFirstTimePredicted() then
                ply:ViewPunch(Angle(6, 0, 0.5))
            end
            LoopParkourEvent("landcoil", ply)
            LoopLandSound(ply)
            LoopClothSound(ply, "MovementRun")
        end
        LoopSet(ply, "LoopCoilJumped", false)
        return false
    end
    return true
end

local function LoopCoilEnd(ply)
    LoopSet(ply, "LoopCoil", false)
    LoopSet(ply, "LoopCoilTime", 0)
end

table.insert(LoopParkourModules, {Name = "coil", Priority = 10, Check = LoopCoilCheck, Think = LoopCoilThink, End = LoopCoilEnd})

hook.Add("CreateMove", "LoopCoilDuck", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if LoopGet(ply, "LoopCoil") and ply:GetMoveType() == MOVETYPE_WALK and not ply:OnGround() then
        cmd:SetButtons(bit.bor(cmd:GetButtons(), IN_DUCK))
    end
end)

hook.Add("StartCommand", "LoopCoilKeys", function(ply, cmd)
    if LoopGet(ply, "LoopCoil") and LoopGet(ply, "LoopCoilJumped") then
        cmd:RemoveKey(IN_JUMP)
    end
end)
