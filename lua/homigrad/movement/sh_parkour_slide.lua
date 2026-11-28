-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_slide.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
LoopParkourModules = LoopParkourModules or {}

LOOP_SLIDE_CFG = {
    maxSpeed = 900,
    startBoost = 70,
    landBoostMul = 0.3,
    landBoostMax = 160,
    landMinSpeed = 220,
    minSpeed = 140,
    friction = 70,
    frictionMul = 0.28,
    groundFriction = 0.2,
    steer = 100,
    minTime = 0.35,
    maxTime = 10,
    blockedFrac = 0.4,
    jumpAfter = 0.15,
    jumpSpeedMax = 750,
    reslideDelay = 0.35,
    endDelay = 0.6,
    carryTime = 1.5,
    carryKeep = 0.97,
    chainWindow = 1.5,
    chainCapWindow = 2,
}
local CFG = LOOP_SLIDE_CFG

function LoopSlideWillLand(ply)
    if not ply:KeyDown(IN_DUCK) then return false end
    if CurTime() < LoopGet(ply, "LoopSlideDelay") or CurTime() < LoopGet(ply, "LoopRollTime") then return false end
    local v = ply:GetVelocity()
    return Vector(v.x, v.y, 0):Length() >= CFG.landMinSpeed
end

local function LoopSlideSetFriction(ply, on)
    if not ply.SetFriction then return end
    if on then
        ply:SetFriction(CFG.groundFriction)
        ply.LoopSlideFric = true
    elseif ply.LoopSlideFric then
        ply:SetFriction(1)
        ply.LoopSlideFric = nil
    end
end

local function LoopSlideStopSound(ply)
    if SERVER and ply.LoopSlideLoopSound then
        ply.LoopSlideLoopSound:FadeOut(0.15)
        ply.LoopSlideLoopSound = nil
        ply.LoopSlideLoopName = nil
    end
end

local function LoopSlideFinish(ply, mv, endA, delay, why)
    local CT = CurTime()
    LoopParkourDebug(ply, "slide ended: " .. why)
    LoopSet(ply, "LoopSlide", 0)
    LoopSet(ply, "LoopSlideTime", 0)
    LoopSet(ply, "LoopSlideDelay", CT + delay)
    LoopSet(ply, "LoopSlideEndA", endA)
    if endA ~= "" then
        local endD = ply:SequenceDuration(ply:LookupSequence(endA))
        LoopSet(ply, "LoopSlideEndT", CT + (endD > 0 and endD or 0.5))
    else
        LoopSet(ply, "LoopSlideEndT", 0)
    end
    LoopSet(ply, "LoopSlideExitSpd", mv:GetVelocity():Length2D())
    LoopSlideStopSound(ply)
    LoopSlideSetFriction(ply, false)
    ply:SetDuckSpeed(ply.LoopOldDuckSpeed)
    ply:SetUnDuckSpeed(ply.LoopOldUnDuckSpeed)
end

local function LoopSlideCheck(ply, mv, cmd)
    if LoopGet(ply, "LoopSlide") ~= 0 then return true end
    if CurTime() < LoopGet(ply, "LoopRollTime") then return false end
    if ply:GetMoveType() ~= MOVETYPE_WALK then return false end
    if not ply:OnGround() then return false end
    if not ply.LoopOldDuckSpeed then
        ply.LoopOldDuckSpeed = ply:GetDuckSpeed()
        ply.LoopOldUnDuckSpeed = ply:GetUnDuckSpeed()
    end
    local veldir = mv:GetVelocity()
    veldir = Vector(veldir.x, veldir.y, 0)
    local speed = veldir:Length()
    local CT = CurTime()
    local runspeed = math.max(ply:GetRunSpeed(), ply.move or 0)
    local fwd = mv:GetAngles():Forward()
    fwd.z = 0
    local forwardmove = 0
    if speed > 0 and fwd:LengthSqr() > 0 then
        forwardmove = veldir:GetNormalized():Dot(fwd:GetNormalized())
    end
    local pressed = mv:KeyPressed(IN_DUCK) and speed > runspeed * 0.95
    local airFor = LoopGet(ply, "LoopAirT") - LoopGet(ply, "LoopAirSince")
    local landed = CT - LoopGet(ply, "LoopAirT") < 0.2 and airFor > 0.15 and mv:KeyDown(IN_DUCK) and speed >= CFG.landMinSpeed
    local carried = CT < LoopGet(ply, "LoopSlideCarryUntil") and mv:KeyDown(IN_DUCK) and speed >= CFG.minSpeed
    if not carried and LoopGet(ply, "LoopSlideCarryUntil") ~= 0 then
        LoopSet(ply, "LoopSlideCarryUntil", 0)
    end
    if (carried or ((pressed or landed) and forwardmove > 0)) and LoopGet(ply, "LoopSlideDelay") < CT then
        local vel = speed
        if carried then
            vel = math.max(speed, LoopGet(ply, "LoopSlideCarrySpd") * CFG.carryKeep)
        end
        if pressed and not carried then
            vel = vel + CFG.startBoost
        else
            vel = vel + math.min(math.max(-LoopGet(ply, "LoopAirVZ"), 0) * CFG.landBoostMul, CFG.landBoostMax)
        end
        LoopSet(ply, "LoopSlideCarryUntil", 0)
        LoopSet(ply, "LoopSlideNoIntro", carried)
        LoopSet(ply, "LoopSlideNoJump", CT - LoopGet(ply, "LoopSlideJumpT") < CFG.chainWindow)
        vel = math.min(vel, CFG.maxSpeed)
        LoopParkourEvent("slide", ply)
        if not ply:Crouching() and IsFirstTimePredicted() then
            ply:ViewPunch(Angle(2.5, 0, -0.5))
        end
        ply:SetDuckSpeed(0.1)
        ply:SetUnDuckSpeed(0.05)
        LoopSlideSetFriction(ply, true)
        LoopSet(ply, "LoopSlide", 1)
        LoopSet(ply, "LoopSlideDelay", CT + 1)
        LoopSet(ply, "LoopSlideTime", CT + CFG.maxTime)
        LoopSet(ply, "LoopSlideMinT", CT + CFG.minTime)
        LoopSet(ply, "LoopSlideVel", vel)
        LoopSet(ply, "LoopSlideAng", veldir:GetNormalized())
        LoopSet(ply, "LoopSlideT", CT)
        LoopSet(ply, "LoopSlideAirSince", 0)
        LoopParkourDebug(ply, "slide started (" .. (carried and "continued after a gap" or pressed and "from sprint" or "from landing") .. ", " .. math.Round(vel) .. " u/s)")
        if SERVER then
            local tr = util.TraceLine({
                start = mv:GetOrigin(),
                endpos = mv:GetOrigin() - Vector(0, 0, 32),
                filter = ply,
                mask = MASK_PLAYERSOLID
            })
            local set = LOOP_SLIDE[tr.MatType] or "Concrete"
            ply:EmitSound("Cloth.FallShortMedium")
            ply:EmitSound("Handsteps." .. (LOOP_HAND_SOFT[tr.MatType] or "ConcreteSoft"))
            ply:EmitSound("Slide." .. set, 75, 100 + math.random(-20, -15), 0.5)
            if ply.LoopSlideLoopSound then
                ply.LoopSlideLoopSound:FadeOut(0.15)
            end
            ply.LoopSlideLoopName = LOOP_SLIDE_LOOP[tr.MatType] or "Slide.ConcreteLoop"
            ply.LoopSlideLoopSound = CreateSound(ply, ply.LoopSlideLoopName)
            ply.LoopSlideLoopSound:PlayEx(0.25, 100)
        end
        return true
    end
    return false
end

local function LoopSlideThink(ply, mv, cmd)
    if LoopGet(ply, "LoopSlide") == 0 then return false end
    if ply:GetMoveType() ~= MOVETYPE_WALK then
        LoopSet(ply, "LoopSlide", 0)
        return false
    end
    local CT = CurTime()
    local ducking = mv:KeyDown(IN_DUCK)
    local onground = ply:OnGround()
    local slideT = LoopGet(ply, "LoopSlideT")
    if onground then
        LoopSet(ply, "LoopSlideAirSince", 0)
    else
        if LoopGet(ply, "LoopSlideAirSince") == 0 then
            LoopSet(ply, "LoopSlideAirSince", CT)
        end
    end
    local airSince = LoopGet(ply, "LoopSlideAirSince")
    local airborne = airSince > 0 and CT - airSince > 0.25
    if airborne then
        if ducking then
            LoopSet(ply, "LoopSlideCarryUntil", CT + CFG.carryTime)
            LoopSet(ply, "LoopSlideCarrySpd", LoopGet(ply, "LoopSlideVel"))
            LoopSlideFinish(ply, mv, "", 0, "airborne, carried")
        else
            LoopSlideFinish(ply, mv, "meslideend", CFG.endDelay, "airborne")
        end
        return false
    end
    if not ducking and CT > LoopGet(ply, "LoopSlideMinT") then
        local mins, maxs = ply:GetHull()
        local blocked = util.TraceHull({
            start = mv:GetOrigin(),
            endpos = mv:GetOrigin(),
            mins = mins,
            maxs = maxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        }).Hit
        LoopSlideFinish(ply, mv, blocked and "meslideendcrouch" or "meslideend", CFG.endDelay, "crouch released")
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(0.85, 0.35, 0))
        end
        return false
    end

    local dir = LoopGet(ply, "LoopSlideAng")
    local sdir = Vector(dir.x, dir.y, 0)
    if sdir:LengthSqr() == 0 then
        sdir = mv:GetAngles():Forward()
        sdir.z = 0
    end
    sdir:Normalize()
    local spd = LoopGet(ply, "LoopSlideVel")
    local actual = mv:GetVelocity():Length2D()

    if mv:KeyPressed(IN_JUMP) and onground and not LoopGet(ply, "LoopSlideNoJump") and CT - slideT > CFG.jumpAfter and CT >= ply:GetNW2Float("LoopSlideKickEnd", 0) then
        local hs = math.min(math.max(spd, actual), CFG.jumpSpeedMax)
        LoopSlideFinish(ply, mv, "", CFG.reslideDelay, "slide jump")
        LoopSet(ply, "LoopSlideJumpT", CT)
        mv:SetVelocity(sdir * hs + Vector(0, 0, ply:GetJumpPower()))
        mv:SetButtons(bit.band(mv:GetButtons(), bit.bnot(IN_JUMP)))
        if ply.SetGroundEntity then
            ply:SetGroundEntity(NULL)
        end
        LoopSet(ply, "LoopNoJumpCapUntil", CT + 0.5)
        LoopSet(ply, "LoopJumpAnim", "jumpfast")
        LoopSet(ply, "LoopJumped", true)
        LoopParkourEvent("jump", ply)
        LoopStepSound(ply)
        LoopClothSound(ply, "VaultSwish")
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(-2.5, 0, 0))
        end
        return false
    end

    local dt = FrameTime()
    local pos = mv:GetOrigin()
    local ground = util.TraceLine({
        start = pos + Vector(0, 0, 4),
        endpos = pos - Vector(0, 0, 40),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    local slopeAcc = 0
    if ground.Hit then
        local n = ground.HitNormal
        local gravity = GetConVarNumber("sv_gravity")
        slopeAcc = gravity * n.z * (n.x * sdir.x + n.y * sdir.y)
    end
    spd = spd + (slopeAcc - (CFG.friction + spd * CFG.frictionMul)) * dt
    spd = math.Clamp(spd, 0, CFG.maxSpeed)
    LoopSet(ply, "LoopSlideVel", spd)
    mv:SetVelocity(sdir * spd + Vector(0, 0, mv:GetVelocity().z))

    if SERVER then
        ply.LoopSlideMatT = ply.LoopSlideMatT or 0
        if CT >= ply.LoopSlideMatT then
            ply.LoopSlideMatT = CT + 0.1
            local want = LOOP_SLIDE_LOOP[ground.MatType] or "Slide.ConcreteLoop"
            if ply.LoopSlideLoopName ~= want then
                ply.LoopSlideLoopName = want
                if ply.LoopSlideLoopSound then
                    ply.LoopSlideLoopSound:FadeOut(0.15)
                end
                ply.LoopSlideLoopSound = CreateSound(ply, want)
                ply.LoopSlideLoopSound:PlayEx(0.25, 100)
            end
            if ply.LoopSlideLoopSound then
                ply.LoopSlideLoopSound:ChangePitch(math.Clamp(85 + spd / 20, 85, 130), 0.1)
                ply.LoopSlideLoopSound:ChangeVolume(math.Clamp(spd / 800, 0.15, 0.5), 0.1)
            end
        end
    end

    local steer = 0
    if mv:KeyDown(IN_MOVELEFT) then steer = 1 end
    if mv:KeyDown(IN_MOVERIGHT) then steer = steer - 1 end
    if steer ~= 0 then
        local sang = sdir:Angle()
        sang.y = sang.y + steer * CFG.steer * dt
        sang.x = 0
        sang.z = 0
        LoopSet(ply, "LoopSlideAng", sang:Forward())
    end

    local reason
    if CT - slideT > 0.2 and actual < spd * CFG.blockedFrac then
        reason = "blocked"
    elseif spd < CFG.minSpeed then
        reason = "too slow"
    elseif LoopGet(ply, "LoopSlideTime") < CT then
        reason = "time limit"
    end
    if reason then
        LoopSlideFinish(ply, mv, ducking and "meslideendcrouch" or "meslideend", CFG.endDelay, reason)
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(0.85, 0, 0.15))
        end
        return false
    end
    return true
end

local function LoopSlideEnd(ply)
    LoopSet(ply, "LoopSlide", 0)
    if LoopGet(ply, "LoopSlideDelay") < CurTime() then
        LoopSet(ply, "LoopSlideDelay", CurTime() + CFG.endDelay)
    end
    LoopSlideStopSound(ply)
    LoopSlideSetFriction(ply, false)
    if ply.LoopOldDuckSpeed then
        ply:SetDuckSpeed(ply.LoopOldDuckSpeed)
        ply:SetUnDuckSpeed(ply.LoopOldUnDuckSpeed)
    end
end

table.insert(LoopParkourModules, {Name = "slide", Priority = 50, AnyWeapon = true, Check = LoopSlideCheck, Think = LoopSlideThink, End = LoopSlideEnd})

hook.Add("SetupMove", "LoopSlideFrictionGuard", function(ply)
    if ply.LoopSlideFric and LoopGet(ply, "LoopSlide") == 0 then
        LoopSlideSetFriction(ply, false)
    end
end)

hook.Add("PlayerFootstep", "LoopSlideStep", function(ply)
    if LoopGet(ply, "LoopSlide") ~= 0 then return true end
end)

hook.Add("StartCommand", "LoopSlideKeys", function(ply, cmd)
    if LoopGet(ply, "LoopSlide") == 0 then return end
    cmd:RemoveKey(IN_SPEED)
    cmd:ClearMovement()
    local CT = CurTime()
    if LoopGet(ply, "LoopSlideNoJump") or CT - LoopGet(ply, "LoopSlideT") <= CFG.jumpAfter or CT < ply:GetNW2Float("LoopSlideKickEnd", 0) then
        cmd:RemoveKey(IN_JUMP)
    end
    if LoopGet(ply, "LoopSlideT") > CT - 0.25 then
        cmd:SetButtons(bit.bor(cmd:GetButtons(), IN_DUCK))
    end
end)
