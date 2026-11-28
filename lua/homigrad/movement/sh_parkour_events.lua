-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_events.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
function LoopParkourEvent(event, ply)
    if IsFirstTimePredicted() then
        hook.Run("LoopParkour", event, ply)
    end
end

function LoopGroundMat(ply)
    local tr = util.TraceLine({
        start = ply:GetPos() + Vector(0, 0, 8),
        endpos = ply:GetPos() - Vector(0, 0, 32),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    return tr.MatType or 0
end

function LoopStepSound(ply)
    if not SERVER then return end
    if not IsValid(ply) then return end
    ply:EmitSound("Footsteps." .. (LOOP_FEET[LoopGroundMat(ply)] or "Concrete"))
end

function LoopLandSound(ply)
    if not SERVER then return end
    if not IsValid(ply) then return end
    ply:EmitSound("Land." .. (LOOP_FEET[LoopGroundMat(ply)] or "Concrete"))
end

function LoopHandSound(ply, mat, hard)
    if not SERVER then return end
    if not IsValid(ply) then return end
    if hard then
        ply:EmitSound("Handsteps." .. (LOOP_HAND_HARD[mat] or "ConcreteHard"))
    else
        ply:EmitSound("Handsteps." .. (LOOP_HAND_SOFT[mat] or "ConcreteSoft"))
    end
end

function LoopClothSound(ply, name)
    if not SERVER then return end
    if not IsValid(ply) then return end
    ply:EmitSound("Cloth." .. name)
end

function LoopVaultSound(ply)
    if not SERVER then return end
    if not IsValid(ply) then return end
    ply:EmitSound("Vault")
end

function LoopStepSoundMat(ply, mat)
    if not SERVER then return end
    if not IsValid(ply) then return end
    ply:EmitSound("Footsteps." .. (LOOP_FEET[mat] or "Concrete"))
end

hook.Add("SetupMove", "LoopParkourStamina", function(ply, mv, cmd)
    if not SERVER then return end
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    local org = ply.organism
    if not org or not org.stamina then return end
    if LoopGet(ply, "LoopMantle") == 0 and not LoopGet(ply, "LoopCoil") and LoopGet(ply, "LoopClimb") == 0 and LoopGet(ply, "LoopWallrun") == 0 and LoopGet(ply, "LoopSlide") == 0 and CurTime() >= LoopGet(ply, "LoopRollTime") then return end
    local st = org.stamina
    local pool = st.loopspent or 0
    if pool <= 0 then return end
    local amt = math.min(8 * FrameTime(), pool, math.max(st.max - st[1], 0))
    if amt > 0 then
        st[1] = st[1] + amt
        st.loopspent = pool - amt
    end
end)

hook.Add("SetupMove", "LoopJumpDetect", function(ply, mv, cmd)
    if not IsValid(ply) then return end
    if not ply:Alive() then
        LoopSet(ply, "LoopWasOnGround", true)
        return
    end
    local ground = ply:OnGround()
    local was = LoopGet(ply, "LoopWasOnGround")
    if was == nil then was = ground end
    LoopSet(ply, "LoopWasOnGround", ground)
    if ground and mv:KeyPressed(IN_JUMP) then
        LoopSet(ply, "LoopJumped", true)
    end
    if ground then
        ply.LoopPeakVZ = -9999
        return
    end
    local vznow = mv:GetVelocity().z
    if (ply.LoopPeakVZ or -9999) < vznow then
        ply.LoopPeakVZ = vznow
    end
    if not was then return end
    if IsValid(ply.FakeRagdoll) then return end
    if ply:InVehicle() then return end
    if LoopGet(ply, "LoopClimb") ~= 0 then return end
    if LoopGet(ply, "LoopWallrun") ~= 0 then return end
    if LoopGet(ply, "LoopMantle") ~= 0 then return end
    if LoopGet(ply, "LoopCoil") then return end
    local ismoving = mv:GetVelocity():Length() > 100 and not mv:KeyDown(IN_BACK)
    if ismoving and mv:GetVelocity().z > 50 then
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(-2, 0, 0))
        end
        LoopSet(ply, "LoopJumped", true)
        if mv:KeyDown(IN_DUCK) or ply:Crouching() then
            LoopSet(ply, "LoopJumpAnim", "jumpair")
        else
            LoopSet(ply, "LoopJumpAnim", "jumpfast")
        end
        if CurTime() < LoopGet(ply, "LoopNoJumpCapUntil") then return end
        LoopParkourEvent("jump", ply)
        LoopStepSound(ply)
        LoopClothSound(ply, "MovementRun")
        if mv:KeyDown(IN_DUCK) or ply:Crouching() then
            local bv = mv:GetVelocity()
            mv:SetVelocity(bv + Vector(bv.x, bv.y, 0) * 0.15 + Vector(0, 0, 40))
        end
        local cap = 380
        if CurTime() - LoopGet(ply, "LoopSlideJumpT") >= LOOP_SLIDE_CFG.chainCapWindow then
            cap = math.max(cap, LoopParkourMomentum(ply) or 0)
        end
        local jv = mv:GetVelocity()
        local hlen = Vector(jv.x, jv.y, 0):Length()
        if hlen > cap then
            local k = cap / hlen
            mv:SetVelocity(Vector(jv.x * k, jv.y * k, jv.z))
        end
    else
        LoopSet(ply, "LoopJumpAnim", "jumpair")
        LoopSet(ply, "LoopJumped", false)
        LoopParkourEvent("fall", ply)
    end
end)

hook.Add("OnPlayerHitGround", "LoopLandDetect", function(ply, inWater, onFloater, fallSpeed)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    if inWater then return end
    if IsValid(ply.FakeRagdoll) then return end
    if ply:InVehicle() then return end
    if LoopGet(ply, "LoopCoil") then return end
    if LoopGet(ply, "LoopClimb") ~= 0 then return end
    if LoopGet(ply, "LoopWallrun") ~= 0 then return end
    if LoopGet(ply, "LoopMantle") ~= 0 then return end
    if LoopSlideWillLand(ply) then return end
    local primed = LoopRollPrimed(ply)
    if primed and fallSpeed >= 250 and fallSpeed < 800 then return end
    local jumped = LoopGet(ply, "LoopJumped") or (ply.LoopPeakVZ or 0) > 120
    if jumped and fallSpeed < 400 then return end
    if not jumped and fallSpeed < 100 then return end
    ply:SetNW2Float("LoopLandTime", CurTime() + 0.4)
    if jumped then
        LoopSet(ply, "LoopLandAnim", "jumpcoilend")
    else
        LoopSet(ply, "LoopLandAnim", "runland")
    end
    LoopParkourEvent("land", ply)
    LoopLandSound(ply)
    LoopClothSound(ply, "MovementRun")
end)

hook.Add("SetupMove", "LoopViewSmooth", function(ply, mv, cmd)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    local want = nil
    if LoopGet(ply, "LoopCoil") then
        want = Vector(0, 0, 28)
    end
    if LoopGet(ply, "LoopSlide") ~= 0 then
        local ea = mv:GetAngles()
        ea.x = 0
        ea.z = 0
        want = Vector(0, 0, 28) + ea:Forward() * -25
    end
    if want then
        ply.LoopViewManaged = true
        local cur = ply:GetViewOffsetDucked()
        ply:SetViewOffsetDucked(cur + (want - cur) * math.min(1, FrameTime() * 10))
    elseif ply.LoopViewManaged then
        if ply:Crouching() then
            ply.LoopViewManaged = false
        else
            local back = Vector(0, 0, 32)
            local cur = ply:GetViewOffsetDucked()
            local nxt = cur + (back - cur) * math.min(1, FrameTime() * 10)
            ply:SetViewOffsetDucked(nxt)
            if nxt:Distance(back) < 0.5 then
                ply:SetViewOffsetDucked(back)
                ply.LoopViewManaged = false
            end
        end
    end
end)
