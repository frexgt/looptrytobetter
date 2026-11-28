-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_anims.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local loopedAnims = {
    jumpcoil = true,
    jumpfast = true,
    jumpair = true,
    jumpidle = true,
    jumpcoilend = true,
    runland = true,
    fallinguncontrolled = true,
    hang = true,
    meroll = true,
    meslideloop = true,
    evaderoll = true,
    meroll = true,
    wallrunvertical = true,
    wallrunright = true,
    wallrunleft = true,
    ladderclimbdownfast = true,
    ladderclimbuplefthandstill = true,
    ladderclimbuprighthandstill = true
}
--запомните модули захватят мир
local function LoopAnimSpeed(anim)
    if anim == "vaultover" or anim == "vaultonto" or anim == "vaultkong" or anim == "stepuprightleg" or anim == "springboardleftleg" then
        return 0.85
    end
    return 1
end

hook.Add("LoopParkour", "LoopParkourAnimEvents", function(event, ply)
    if not IsValid(ply) then return end
    if not ply:IsPlayer() then return end
    if event == "springboard" then
        ply.LoopSpringUntil = CurTime() + 0.5
    end
    if event == "landcoil" then
        ply.LoopLandUntil = CurTime() + 0.6
    end
    if event == "springboard" or event == "coiljump" or event == "coil" or event == "vault" or event == "vaultonto" or event == "vaultkong" or event == "stepup" then
        ply.LoopAirJumped = true
    end
end)

local groundMins, groundMaxs = Vector(-12, -12, 0), Vector(12, 12, 8)

local function LoopAnimGrounded(ply)
    if ply:OnGround() then return true end
    if ply:GetMoveType() ~= MOVETYPE_WALK then return false end
    local pos = ply:GetPos()
    return util.TraceHull({
        start = pos + Vector(0, 0, 2),
        endpos = pos - Vector(0, 0, 4),
        mins = groundMins,
        maxs = groundMaxs,
        filter = ply,
        mask = MASK_PLAYERSOLID
    }).Hit
end

local function LoopAnimReset(ply)
    ply.LoopAnim = nil
    ply.LoopCycle = 0
    ply.LoopCycleSynced = false
    ply.LoopAirJumped = false
    ply.LoopVaultHold = false
    ply.LoopVaultHoldUntil = nil
    ply.LoopLandUntil = nil
    ply.LoopSpringUntil = nil
    ply.LoopPrevCoil = false
end

hook.Add("CalcMainActivity", "LoopParkourAnims", function(ply, vel)
    if not IsValid(ply) then return end
    local CT = CurTime()
    if not ply:Alive() or ply:InVehicle() or IsValid(ply.FakeRagdoll) then
        LoopAnimReset(ply)
        ply.LoopAnimSeenT = nil
        return
    end
    if CT - (ply.LoopAnimSeenT or 0) > 0.5 then
        LoopAnimReset(ply)
    end
    ply.LoopAnimSeenT = CT
    local grounded = LoopAnimGrounded(ply)
    local mantle = LoopGet(ply, "LoopMantle")
    local coil = LoopGet(ply, "LoopCoil")
    local climb = LoopGet(ply, "LoopClimb")
    local wallrun = LoopGet(ply, "LoopWallrun")
    local ladder = LoopGet(ply, "LoopLadder")
    local moveType = ply:GetMoveType()
    if moveType ~= MOVETYPE_NOCLIP then
        mantle = 0
        climb = 0
        ladder = 0
    end
    if grounded then
        coil = false
        if vel:Length2D() < 60 then
            wallrun = 0
        end
    end
    local sliding = LoopGet(ply, "LoopSlide") ~= 0 and moveType == MOVETYPE_WALK and vel:Length2D() > 40
    local anim = nil
    if ply:WaterLevel() >= 2 and ply:GetMoveType() == MOVETYPE_WALK then
        return ACT_MP_SWIM, -1
    end
    if mantle == 1 or mantle == 2 or mantle == 3 or mantle == 4 or mantle == 5 then
        local defanim = "vaultonto"
        if mantle == 2 then
            defanim = "vaultover"
        end
        if mantle == 3 then
            defanim = "vaultkong"
        end
        if mantle == 4 then
            defanim = "vaultoverhigh"
        end
        if mantle == 5 then
            defanim = "vaultontohigh"
        end
        anim = LoopGet(ply, "LoopVaultAnim")
        if anim == "" then
            anim = defanim
        end
        if ply:LookupSequence(anim) == -1 then
            anim = defanim
        end
        local ml = LoopGet(ply, "LoopMantleLerp")
        if mantle < 4 then
            if mantle == 1 then
                ml = ml / 0.8
            end
            ply.LoopAnim = anim
            ply.LoopCycle = math.Clamp(ml, 0, 1)
            ply.LoopCycleSynced = true
        end
        ply.LoopVaultHold = true
        ply.LoopVaultHoldUntil = CT + 0.75
    end
    if climb == 1 or climb == 3 or climb == 4 or climb == 5 or climb == 7 then
        local strafe = LoopGet(ply, "LoopClimbStrafe")
        if strafe ~= 0 then
            anim = strafe == 1 and "hangstraferight" or "hangstrafeleft"
            if ply:LookupSequence(anim) == -1 then
                anim = "hang"
            end
        else
            local grab = LoopGet(ply, "LoopClimbAnim")
            if grab == "" then
                grab = "hanghardstart"
            end
            if ply:LookupSequence(grab) == -1 then
                grab = "hanghardstart"
            end
            local gd = ply:SequenceDuration(ply:LookupSequence(grab))
            if gd > 0 and CurTime() - ply:GetNW2Float("LoopClimbGrabT", 0) < gd then
                anim = grab
            else
                anim = "hang"
            end
        end
    end
    if climb == 2 or climb == 6 then
        anim = climb == 6 and "hangfoldedheaveup" or "hangheaveup"
        if ply:LookupSequence(anim) == -1 then
            anim = "hang"
        end
    end
    if ladder ~= 0 then
        local hand = LoopGet(ply, "LoopLadderHand")
        if ladder == 1 then
            anim = LoopGet(ply, "LoopLadderHard") and "ladderclimbhangstart" or "ladderenterbottom"
        elseif ladder == 3 then
            anim = "ladderclimbdownfast"
        elseif ladder == 4 then
            anim = hand and "ladderexittoplefthand" or "ladderexittoprighthand"
            ply.LoopAnim = anim
            ply.LoopCycle = math.Clamp(LoopGet(ply, "LoopClimbLerp"), 0, 0.999)
            ply.LoopCycleSynced = true
        else
            local stepLeft = LoopGet(ply, "LoopClimbDelay") - CT
            if stepLeft > 0 and LoopGet(ply, "LoopLadderStart").z ~= LoopGet(ply, "LoopLadderEnd").z then
                anim = hand and "ladderclimbuplefthand" or "ladderclimbuprighthand"
                ply.LoopAnim = anim
                ply.LoopCycle = math.Clamp(1 - stepLeft / LOOP_LADDER_CFG.stepDelay, 0, 0.999)
                ply.LoopCycleSynced = true
            else
                anim = hand and "ladderclimbuplefthandstill" or "ladderclimbuprighthandstill"
            end
        end
    end
    if wallrun == 1 or wallrun == 2 or wallrun == 3 then
        local wstart = "wallrunverticalstart"
        local whold = "wallrunvertical"
        if wallrun == 2 then
            wstart = "wallrunrightstart"
            whold = "wallrunright"
        end
        if wallrun == 3 then
            wstart = "wallrunleftstart"
            whold = "wallrunleft"
        end
        if ply:LookupSequence(wstart) == -1 then
            wstart = whold
        end
        local sd = ply:SequenceDuration(ply:LookupSequence(wstart))
        if sd > 0 and CurTime() - LoopGet(ply, "LoopWallrunT") < sd then
            anim = wstart
        else
            anim = whold
        end
    end
    if coil then
        anim = "jumpcoil"
    end
    if anim == nil and not grounded and LoopGet(ply, "LoopSpin") ~= 0 then
        anim = "jumpcoil"
    end
    if ply.LoopPrevCoil == nil then
        ply.LoopPrevCoil = false
    end
    if ply.LoopPrevCoil and not coil and grounded then
        ply.LoopLandUntil = CurTime() + 0.6
    end
    ply.LoopPrevCoil = coil
    if anim == nil and ply.LoopSpringUntil and CurTime() < ply.LoopSpringUntil then
        anim = "springboardleftleg"
    end
    if anim == nil and CurTime() < LoopGet(ply, "LoopRollTime") then
        anim = "meroll"
        if ply:LookupSequence(anim) == -1 then
            anim = "jumpcoilend"
        end
    end
    if anim == nil and sliding then
        local sd = ply:SequenceDuration(ply:LookupSequence("meslidestart"))
        if sd <= 0 then sd = 0.35 end
        local slideT = LoopGet(ply, "LoopSlideT")
        local introDone = LoopGet(ply, "LoopSlideNoIntro") or (ply.LoopSlideIntroFor and math.abs(ply.LoopSlideIntroFor - slideT) < 0.5)
        local kickLeft = ply:GetNW2Float("LoopSlideKickEnd", 0) - CurTime()
        if kickLeft > 0 and ply:LookupSequence("meleeslide") ~= -1 then
            anim = "meleeslide"
            ply.LoopSlideIntroFor = slideT
            ply.LoopAnim = anim
            ply.LoopCycle = math.Clamp(1 - kickLeft / math.max(ply:GetNW2Float("LoopSlideKickDur", 0.7), 0.05), 0, 0.999)
            ply.LoopCycleSynced = true
        elseif not introDone and CurTime() - slideT < sd then
            anim = "meslidestart"
        else
            ply.LoopSlideIntroFor = slideT
            anim = "meslideloop"
        end
        if ply:LookupSequence(anim) == -1 then
            anim = "meslideloop"
            if ply:LookupSequence(anim) == -1 then
                anim = nil
            end
        end
    end
    if anim == nil and grounded and CurTime() < LoopGet(ply, "LoopSlideEndT") then
        anim = LoopGet(ply, "LoopSlideEndA")
        if anim == "" then
            anim = "meslideend"
        end
        if ply:LookupSequence(anim) == -1 then
            anim = nil
        end
    end
    local slideLand = grounded and LoopGet(ply, "LoopSlide") == 0 and ply:Crouching() and vel:Length2D() >= LOOP_SLIDE_CFG.landMinSpeed
    local landing = ply.LoopLandUntil and CurTime() < ply.LoopLandUntil or CurTime() < ply:GetNW2Float("LoopLandTime", 0)
    if anim == nil and grounded and slideLand and landing and ply:LookupSequence("meslidestart") ~= -1 then
        anim = "meslidestart"
    end
    if anim == nil and ply.LoopLandUntil and CurTime() < ply.LoopLandUntil and grounded then
        anim = "jumpcoilend"
    end
    if anim == nil and grounded and CurTime() < ply:GetNW2Float("LoopLandTime", 0) then
        anim = LoopGet(ply, "LoopLandAnim")
        if anim == "" then
            anim = "runland"
        end
        if ply:LookupSequence(anim) == -1 then
            anim = "jumpcoilend"
        end
    end
    if anim == nil and ply.LoopVaultHold then
        local pick = LoopGet(ply, "LoopVaultAnim")
        if pick ~= "" and ply.LoopAnim == pick and CT < (ply.LoopVaultHoldUntil or 0) then
            anim = pick
        else
            ply.LoopVaultHold = false
        end
    end
    if anim == nil and not grounded and ply:GetMoveType() == MOVETYPE_WALK then
        if vel.z > 50 then
            anim = "jumpfast"
        elseif vel.z < -200 then
            if vel.z <= -800 then
                anim = "fallinguncontrolled"
                if ply:LookupSequence(anim) == -1 then
                    anim = "jumpair"
                end
            else
                anim = "jumpair"
            end
        elseif ply.LoopAnim == "jumpfast" or ply.LoopAnim == "jumpair" or ply.LoopAnim == "fallinguncontrolled" then
            anim = ply.LoopAnim
        end
    end
    if anim == nil then
        ply.LoopAnim = nil
        ply.LoopCycle = 0
        ply.LoopAirJumped = false
        ply.LoopVaultHold = false
        return
    end
    local seq = ply:LookupSequence(anim)
    if seq == -1 then return end
    local duration = ply:SequenceDuration(seq)
    if duration <= 0 then return end
    if ply.LoopAnim ~= anim then
        ply.LoopAnim = anim
        ply.LoopCycle = 0
    end
    if ply.LoopCycleSynced then
        ply.LoopCycleSynced = false
    else
        ply.LoopCycle = (ply.LoopCycle or 0) + FrameTime() / duration * LoopAnimSpeed(anim)
    end
    if loopedAnims[anim] then
        ply.LoopCycle = ply.LoopCycle % 1
    end
    if ply.LoopCycle >= 1 and not loopedAnims[anim] then
        if ply.LoopVaultHold and mantle ~= 0 then
            ply.LoopCycle = 1
        elseif climb == 1 or climb == 3 or climb == 4 or climb == 5 or climb == 7 then
            anim = "hang"
            ply.LoopAnim = "hang"
            ply.LoopCycle = 0
        elseif climb == 2 or climb == 6 then
            ply.LoopCycle = 0.999
        elseif ladder ~= 0 then
            if ladder == 4 then
                ply.LoopCycle = 0.999
            else
                anim = LoopGet(ply, "LoopLadderHand") and "ladderclimbuplefthandstill" or "ladderclimbuprighthandstill"
                ply.LoopAnim = anim
                ply.LoopCycle = 0
            end
        elseif not grounded then
            anim = "jumpidle"
            seq = ply:LookupSequence(anim)
            if seq == -1 then return end
            ply.LoopAnim = anim
            ply.LoopCycle = 0
            ply.LoopAirJumped = true
            ply.LoopVaultHold = false
        else
            if wallrun ~= 0 then
                local wh = "wallrunvertical"
                if wallrun == 2 then
                    wh = "wallrunright"
                end
                if wallrun == 3 then
                    wh = "wallrunleft"
                end
                anim = wh
                ply.LoopAnim = wh
                ply.LoopCycle = 0
            elseif sliding then
                ply.LoopSlideIntroFor = LoopGet(ply, "LoopSlideT")
                anim = "meslideloop"
                ply.LoopAnim = "meslideloop"
                ply.LoopCycle = 0
            else
                ply.LoopAnim = nil
                ply.LoopCycle = 0
                ply.LoopAirJumped = false
                ply.LoopVaultHold = false
                return
            end
        end
    end
    local finalSeq = ply:LookupSequence(ply.LoopAnim or anim)
    if finalSeq ~= -1 then seq = finalSeq end
    ply:SetCycle(ply.LoopCycle)
    return ACT_MP_RUN, seq
end)

if CLIENT then
    local FLIP_BONE_SIGN = 1

    local function LoopFlipThirdPerson()
        local tp = ConVarExists("hg_thirdperson") and GetConVar("hg_thirdperson")
        return tp and tp:GetBool()
    end

    local function LoopFlipDeg(ply)
        local target = math.NormalizeAngle(LoopGet(ply, "LoopSpin"))
        local cur = ply.LoopFlipDeg or 0
        cur = math.NormalizeAngle(cur + math.AngleDifference(target, cur) * math.min(1, FrameTime() * 25))
        if target == 0 and math.abs(cur) < 0.1 then
            cur = 0
        end
        ply.LoopFlipDeg = cur ~= 0 and cur or nil
        return cur
    end

    hook.Add("Bones", "LoopFlipBones", function(ply)
        if not IsValid(ply) or IsValid(ply.FakeRagdoll) then return end
        local deg = LoopFlipDeg(ply)
        if deg == 0 and not ply.LoopFlipBoneSet then return end
        local bone = ply:LookupBone("ValveBiped.Bip01_Pelvis")
        if not bone then return end
        local ang = Angle(0, 0, 0)
        if deg ~= 0 then
            local m = ply:GetBoneMatrix(bone)
            if not m then return end
            local ba = m:GetAngles()
            local left = -Angle(0, ply:GetRenderAngles().y, 0):Right()
            local dl = -left:Dot(ba:Right())
            local du = left:Dot(ba:Up())
            local df = left:Dot(ba:Forward())
            local th = deg * FLIP_BONE_SIGN
            if math.abs(dl) >= math.abs(du) and math.abs(dl) >= math.abs(df) then
                ang.p = th * (dl < 0 and -1 or 1)
            elseif math.abs(du) >= math.abs(df) then
                ang.y = th * (du < 0 and -1 or 1)
            else
                ang.r = th * (df < 0 and -1 or 1)
            end
        end
        hg.bone.Set(ply, bone, vector_origin, ang, "loopflip")
        ply.LoopFlipBoneSet = deg ~= 0 or nil
    end)

    hook.Add("ShouldDrawLocalPlayer", "LoopRollBody", function(ply)
        if ply ~= LocalPlayer() then return end
        if not ply:Alive() then return end
        if CurTime() >= LoopGet(ply, "LoopRollTime") and not ply.LoopFlipDeg then return end
        return true
    end)

    hook.Add("HG_CalcView", "LoopRollCam", function(ply, origin, angles, fova)
        if ply ~= LocalPlayer() then return end
        if not ply:Alive() then return end
        local headBone = ply:LookupBone("ValveBiped.Bip01_Head1")
        local rolling = CurTime() < LoopGet(ply, "LoopRollTime")
        local flipping = ply.LoopFlipDeg ~= nil and not LoopFlipThirdPerson()
        if headBone then
            ply:ManipulateBoneScale(headBone, (rolling or flipping) and Vector(0.001, 0.001, 0.001) or Vector(1, 1, 1))
        end
        if not rolling then
            local deg = LoopFlipDeg(ply)
            if deg ~= 0 and not LoopFlipThirdPerson() then
                angles:RotateAroundAxis(angles:Right(), -deg)
            end
            return
        end
        if LoopFlipThirdPerson() then return end
        local start = ply:GetNW2Float("LoopRollStart", 0)
        local untilT = LoopGet(ply, "LoopRollTime")
        local dur = math.max(untilT - start, 0.05)
        local p = math.Clamp((CurTime() - start) / dur, 0, 1)
        local ease = p * p * (3 - 2 * p)
        angles:RotateAroundAxis(angles:Right(), -ease * 360)
    end)
end
