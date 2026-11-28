-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_roll.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
function LoopRollPrimed(ply)
    if CurTime() < LoopGet(ply, "LoopRollPrime") then return true end
    return ply:KeyDown(IN_DUCK) and LoopParkourHasHands(ply)
end

hook.Add("SetupMove", "LoopRoll", function(ply, mv, cmd)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    if IsValid(ply.FakeRagdoll) or IsValid(ply:GetNWEntity("FakeRagdollOld")) or ply:InVehicle() then return end
    local rollT = LoopGet(ply, "LoopRollTime")
    if rollT > 0 and CurTime() < rollT + 0.6 then
        if not ply.LoopRollFastUnduck then
            ply.LoopOldDuckSpeed = ply.LoopOldDuckSpeed or ply:GetDuckSpeed()
            ply.LoopOldUnDuckSpeed = ply.LoopOldUnDuckSpeed or ply:GetUnDuckSpeed()
            ply.LoopRollFastUnduck = true
        end
        ply:SetUnDuckSpeed(0.05)
    elseif ply.LoopRollFastUnduck then
        ply.LoopRollFastUnduck = nil
        if LoopGet(ply, "LoopSlide") == 0 and ply.LoopOldUnDuckSpeed then
            ply:SetUnDuckSpeed(ply.LoopOldUnDuckSpeed)
        end
    end
    if LoopGet(ply, "LoopMantle") ~= 0 then return end
    if LoopGet(ply, "LoopClimb") ~= 0 then return end
    if LoopGet(ply, "LoopWallrun") ~= 0 then return end
    if CurTime() < LoopGet(ply, "LoopRollTime") then
        local dir = LoopGet(ply, "LoopRollDir")
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:AddKey(IN_DUCK)
        local vel = mv:GetVelocity()
        local spd = math.max(250, LoopGet(ply, "LoopRollSpeed"))
        mv:SetVelocity(Vector(dir.x * spd, dir.y * spd, vel.z))
        return
    end
    if not LoopParkourHasHands(ply) then return end
    if mv:GetVelocity().z <= -300 and not ply:OnGround() and not LoopGet(ply, "LoopWasOnGround") then
        if (mv:KeyPressed(IN_DUCK) or mv:KeyPressed(IN_SPEED)) and CurTime() >= LoopGet(ply, "LoopRollPrime") then
            LoopParkourEvent("rollprime", ply)
            LoopSet(ply, "LoopRollPrime", CurTime() + 0.5)
            LoopSet(ply, "LoopCoil", false)
            LoopSet(ply, "LoopCoilTime", 0)
        end
    end
end)

hook.Add("OnPlayerHitGround", "LoopRollLand", function(ply, inWater, onFloater, fallSpeed)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    if inWater then return end
    if IsValid(ply.FakeRagdoll) then return end
    if ply:InVehicle() then return end
    if LoopGet(ply, "LoopClimb") ~= 0 then return end
    if LoopGet(ply, "LoopWallrun") ~= 0 then return end
    if LoopGet(ply, "LoopMantle") ~= 0 then return end
    if not LoopParkourHasHands(ply) then return end
    if not LoopRollPrimed(ply) then return end
    if fallSpeed < 400 or fallSpeed >= 1100 then return end
    LoopSet(ply, "LoopCoil", false)
    LoopSet(ply, "LoopCoilTime", 0)
    local lv = ply:GetVelocity()
    lv.z = 0
    local speed = math.min(lv:Length(), 600)
    local dir = lv:GetNormalized()
    if speed < 1 then
        local la = ply:EyeAngles()
        la.x = 0
        la.z = 0
        dir = la:Forward()
    end
    LoopSet(ply, "LoopRollDir", dir)
    LoopSet(ply, "LoopRollSpeed", speed)
    ply:SetNW2Float("LoopRollStart", CurTime())
    LoopSet(ply, "LoopRollTime", CurTime() + 1)
    LoopParkourEvent("roll", ply)
    if SERVER then
        ply:EmitSound("Cloth.RollLand")
        ply:EmitSound("Cloth.BodyRoll")
        ply:EmitSound("Cloth.RollCloth")
        ply:EmitSound("Cloth.BodyRollSwish")
    end
end)

if SERVER then
    -- Rolled landing converts the fall into a roll: heavily reduced damage that
    -- still grows with speed, so extreme heights still hurt. Gated on the prime
    -- (set while falling, before landing) so it doesn't depend on hook order.
    hook.Add("GetFallDamage", "LoopRollMitigate", function(ply, speed)
        if not IsValid(ply) or not ply:Alive() then return end
        if IsValid(ply.FakeRagdoll) then return end
        if not LoopParkourHasHands(ply) then return end
        if ply:WaterLevel() >= 2 then return end
        if ply.GetPlayerClass and ply:GetPlayerClass() and ply:GetPlayerClass().FallDmgFunc then return end
        local primed = LoopRollPrimed(ply)
        local rolling = CurTime() < LoopGet(ply, "LoopRollTime")
        if not primed and not rolling then return end
        if speed < 400 then return 0 end
        return math.max(0, speed - 650) * 0.08
    end)
end

local SPIN_MOUSE = 0.15
local SPIN_PITCH = 88
local SPIN_RESOLVE = 540
local SPIN_SAFE = 45
local SPIN_FALL = 110

function LoopSpinCan(ply, duck)
    if not duck then return false end
    if ply:OnGround() or ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() >= 2 then return false end
    if LoopGet(ply, "LoopMantle") ~= 0 or LoopGet(ply, "LoopClimb") ~= 0 or LoopGet(ply, "LoopWallrun") ~= 0 then return false end
    if LoopGet(ply, "LoopLadder") ~= 0 or LoopGet(ply, "LoopSlide") ~= 0 then return false end
    if CurTime() < LoopGet(ply, "LoopRollTime") then return false end
    return LoopParkourHasHands(ply)
end

local function LoopSpinLand(ply, mv, off)
    LoopParkourDebug(ply, "spin landed " .. math.Round(off) .. " deg off")
    if off > SPIN_FALL then
        LoopParkourEvent("spinfall", ply)
        if SERVER and hg and hg.Fake then
            timer.Simple(0, function()
                if IsValid(ply) and ply:Alive() and not IsValid(ply.FakeRagdoll) then
                    hg.Fake(ply)
                end
            end)
        end
        return
    end
    if off > SPIN_SAFE then
        local v = mv:GetVelocity()
        mv:SetVelocity(Vector(v.x * 0.4, v.y * 0.4, v.z))
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(12, 0, math.random(-6, 6)))
        end
        LoopParkourEvent("spinbad", ply)
        LoopClothSound(ply, "RollLand")
    end
end

hook.Add("SetupMove", "LoopSpin", function(ply, mv, cmd)
    if not IsValid(ply) then return end
    local spin = LoopGet(ply, "LoopSpin")
    if not ply:Alive() or IsValid(ply.FakeRagdoll) or ply:InVehicle() then
        if spin ~= 0 then
            LoopSet(ply, "LoopSpin", 0)
        end
        return
    end
    if LoopSpinCan(ply, mv:KeyDown(IN_DUCK)) then
        local d = cmd:GetMouseY() * SPIN_MOUSE
        if d == 0 then return end
        if spin == 0 then
            local pitch = mv:GetAngles().x
            if pitch >= SPIN_PITCH and d > 0 or pitch <= -SPIN_PITCH and d < 0 then
                LoopSet(ply, "LoopSpin", d)
                LoopParkourEvent("spin", ply)
                LoopClothSound(ply, "VaultSwish")
            end
            return
        end
        local nspin = spin + d
        if spin > 0 and nspin <= 0 or spin < 0 and nspin >= 0 then
            nspin = 0
        end
        LoopSet(ply, "LoopSpin", nspin)
        return
    end
    if spin == 0 then return end
    if ply:OnGround() then
        LoopSet(ply, "LoopSpin", 0)
        if ply:GetMoveType() == MOVETYPE_WALK then
            local off = math.abs(math.NormalizeAngle(spin))
            if SERVER and hg.StyleFlip then hg.StyleFlip(ply, spin, off) end
            LoopSpinLand(ply, mv, off)
        end
        return
    end
    local off = math.NormalizeAngle(spin)
    local step = SPIN_RESOLVE * FrameTime()
    if math.abs(off) <= step then
        if SERVER and hg.StyleFlip then hg.StyleFlip(ply, spin, 0) end
        LoopSet(ply, "LoopSpin", 0)
    else
        LoopSet(ply, "LoopSpin", spin - (off > 0 and step or -step))
    end
end)

if CLIENT then
    hook.Add("CreateMove", "LoopSpinPitch", function(cmd)
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end
        local spin = LoopGet(ply, "LoopSpin")
        if spin == 0 or not LoopSpinCan(ply, cmd:KeyDown(IN_DUCK)) then return end
        local va = cmd:GetViewAngles()
        va.x = spin > 0 and 89 or -89
        cmd:SetViewAngles(va)
    end)
end
