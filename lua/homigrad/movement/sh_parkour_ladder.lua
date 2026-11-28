-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_ladder.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
LoopParkourModules = LoopParkourModules or {}

LOOP_LADDER_CFG = {
    reach = 40,
    viewCone = 0.82,
    standOff = 17,
    step = 15.75,
    stepDelay = 0.35,
    stepRate = 4,
    enterRate = 2,
    enterRateHard = 5,
    slideSpeed = 320,
    exitHold = 0.3,
    exitRate = 1.5,
    jumpOut = 220,
    jumpUp = 220,
    regrabDelay = 0.6,
    topReach = 72,
    topCone = 0.5,
    topRate = 1.6,
    exitReach = 60,
}
local CFG = LOOP_LADDER_CFG

local up = Vector(0, 0, 1)

local function LoopLadderTrace(ply, from, dir, dist)
    return util.TraceLine({
        start = from,
        endpos = from + dir * dist,
        filter = ply,
        mask = CONTENTS_LADDER
    })
end

local function LoopLadderSolid(ply, from, to)
    return util.TraceLine({
        start = from,
        endpos = to,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
end

local function LoopLadderHullFree(ply, pos)
    local mins, maxs = ply:GetHull()
    return not util.TraceHull({
        start = pos,
        endpos = pos,
        mins = mins,
        maxs = maxs,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    }).Hit
end

local function LoopLadderAt(ply, pos, n, height)
    return LoopLadderTrace(ply, pos + up * height + n * 8, -n, 28).Hit
end

local exitDists = {20, 28, 36, 44, 52, 64}

local function LoopLadderPathFree(ply, cur, pos)
    local mins, maxs = ply:GetHull()

    if pos.z > cur.z then
        local trUp = util.TraceHull({
            start = cur,
            endpos = Vector(cur.x, cur.y, pos.z + 2),
            mins = mins,
            maxs = maxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if trUp.Hit or trUp.StartSolid then return false end
    end

    local hmins = Vector(mins.x, mins.y, 0)
    local hmaxs = Vector(maxs.x, maxs.y, 18)
    local z0 = math.min(cur.z, pos.z) + 2
    local z1 = math.max(cur.z, pos.z) + 72
    for h = z0, z1, 8 do
        local trSide = util.TraceHull({
            start = Vector(cur.x, cur.y, h),
            endpos = Vector(pos.x, pos.y, h),
            mins = hmins,
            maxs = hmaxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if not trSide.Hit and not trSide.StartSolid then return true end
    end
    return false
end

local function LoopLadderFindExit(ply, cur, into)
    local mins, maxs = ply:GetHull()
    local pmins, pmaxs = Vector(mins.x, mins.y, 0), Vector(maxs.x, maxs.y, 18)
    local best
    for _, d in ipairs(exitDists) do
        local base = cur + into * d
        local tr = util.TraceHull({
            start = base + up * 96,
            endpos = base - up * 56,
            mins = pmins,
            maxs = pmaxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if tr.Hit and not tr.StartSolid and tr.HitNormal.z > 0.7 then
            local pos = tr.HitPos + up
            if LoopLadderHullFree(ply, pos) and LoopLadderPathFree(ply, cur, pos) and (not best or pos.z < best.z - 2) then
                best = pos
            end
        end
    end
    return best
end

local function LoopLadderRelease(ply, mv, pos, n, why)
    LoopParkourDebug(ply, "ladder released: " .. why)
    mv:SetOrigin(LoopParkourFreePos(ply, pos, n) or pos)
    LoopSet(ply, "LoopLadder", 0)
    LoopSet(ply, "LoopLadderCD", CurTime() + CFG.regrabDelay)
    ply:SetMoveType(MOVETYPE_WALK)
end

local function LoopLadderEdge(ply, inside, dir)
    local tr = util.TraceLine({
        start = inside + dir * 48,
        endpos = inside,
        filter = ply,
        mask = CONTENTS_LADDER
    })
    if not tr.Hit or tr.StartSolid then return end
    return 48 * (1 - tr.Fraction)
end

local function LoopLadderCenter(ply, hit, n)
    local r = n:Cross(up)
    local inside = hit - n * 0.5
    local a = LoopLadderEdge(ply, inside, r)
    local b = LoopLadderEdge(ply, inside, -r)
    if not a or not b then return hit end
    return hit + r * ((a - b) * 0.5)
end

local function LoopLadderBegin(ply, mv, n, target, hard, top)
    LoopSet(ply, "LoopLadderNormal", n)
    LoopSet(ply, "LoopLadderStart", mv:GetOrigin())
    LoopSet(ply, "LoopLadderEnd", target)
    LoopSet(ply, "LoopClimbLerp", 0)
    LoopSet(ply, "LoopLadderHand", not hard)
    LoopSet(ply, "LoopLadderHard", hard)
    LoopSet(ply, "LoopLadderTop", top)
    LoopSet(ply, "LoopClimbDelay", CurTime() + (hard and 0.75 or 0.25))
    LoopSet(ply, "LoopLadder", 1)
    LoopSet(ply, "LoopWallrun", 0)
    ply:SetMoveType(MOVETYPE_NOCLIP)
    mv:SetVelocity(vector_origin)
    if hard and IsFirstTimePredicted() then
        ply:ViewPunch(Angle(8, 3, -8))
    end
    if top and IsFirstTimePredicted() then
        ply:ViewPunch(Angle(6, 0, 0))
    end
    LoopParkourDebug(ply, top and "ladder entered from the top" or hard and "ladder grabbed in the air" or "ladder entered")
    LoopParkourEvent(hard and "ladderenterhang" or "ladderenter", ply)
    LoopHandSound(ply, MAT_METAL, hard or top)
    return true
end

local topHeights = {-60, -48, -72, -36}

local function LoopLadderTopCheck(ply, mv, fwd)
    local o = mv:GetOrigin()
    for _, h in ipairs({-30, -50}) do
        local from = o + fwd * CFG.topReach + up * h
        local tr = LoopLadderTrace(ply, from, -fwd, CFG.topReach)
        if tr.Hit and not tr.StartSolid then
            local n = Vector(tr.HitNormal.x, tr.HitNormal.y, 0)
            if n:LengthSqr() > 0.5 then
                n:Normalize()
                if fwd:Dot(n) >= CFG.topCone then
                    local wall = LoopLadderSolid(ply, o + up * 40, tr.HitPos)
                    if wall.Hit and wall.Fraction < 0.98 then return false end
                    local hp = LoopLadderCenter(ply, tr.HitPos, n)
                    for _, th in ipairs(topHeights) do
                        local target = Vector(hp.x, hp.y, o.z + th) + n * CFG.standOff
                        if LoopLadderAt(ply, target, n, 40) and LoopLadderHullFree(ply, target) then
                            return LoopLadderBegin(ply, mv, n, target, false, true)
                        end
                    end
                end
            end
        end
    end
    return false
end

local function LoopLadderCheck(ply, mv, cmd)
    if LoopGet(ply, "LoopLadder") ~= 0 then return true end
    if ply:Crouching() or mv:KeyDown(IN_DUCK) then return false end
    local mt = ply:GetMoveType()
    if mt ~= MOVETYPE_WALK and mt ~= MOVETYPE_LADDER then return false end
    if LoopGet(ply, "LoopLadderCD") > CurTime() then return false end
    local ang = mv:GetAngles()
    ang.x = 0
    ang.z = 0
    local fwd = ang:Forward()
    if mt == MOVETYPE_WALK and ply:OnGround() and mv:KeyPressed(IN_USE) and LoopLadderTopCheck(ply, mv, fwd) then
        return true
    end
    if mt ~= MOVETYPE_LADDER and not mv:KeyDown(IN_FORWARD) then return false end
    local chest = mv:GetOrigin() + Vector(0, 0, 40)
    local tr = LoopLadderTrace(ply, chest, fwd, CFG.reach)
    if tr.StartSolid then
        tr = LoopLadderTrace(ply, chest - fwd * 24, fwd, CFG.reach + 24)
    end
    if not tr.Hit or tr.StartSolid then return false end
    local n = Vector(tr.HitNormal.x, tr.HitNormal.y, 0)
    if n:LengthSqr() < 0.5 then return false end
    n:Normalize()
    if fwd:Dot(-n) < CFG.viewCone then return false end
    local wall = LoopLadderSolid(ply, chest, tr.HitPos)
    if wall.Hit and wall.Fraction < 0.98 then return false end
    local hp = LoopLadderCenter(ply, tr.HitPos, n)
    local target = Vector(hp.x, hp.y, mv:GetOrigin().z) + n * CFG.standOff
    if not LoopLadderHullFree(ply, target) then
        target = target + up * 4
        if not LoopLadderHullFree(ply, target) then
            target = Vector(tr.HitPos.x, tr.HitPos.y, mv:GetOrigin().z) + n * CFG.standOff
            if not LoopLadderHullFree(ply, target) then return false end
        end
    end
    return LoopLadderBegin(ply, mv, n, target, not ply:OnGround(), false)
end

local function LoopLadderStrip(mv)
    mv:SetButtons(bit.band(mv:GetButtons(), bit.bnot(bit.bor(IN_DUCK, IN_JUMP))))
end

local function LoopLadderThink(ply, mv, cmd)
    local state = LoopGet(ply, "LoopLadder")
    if state == 0 then return false end
    mv:SetMaxClientSpeed(0)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
    cmd:ClearMovement()
    mv:SetVelocity(vector_origin)
    ply:SetMoveType(MOVETYPE_NOCLIP)
    local CT = CurTime()
    local FT = FrameTime()
    local n = LoopGet(ply, "LoopLadderNormal")
    local into = -n
    local s = LoopGet(ply, "LoopLadderStart")
    local e = LoopGet(ply, "LoopLadderEnd")
    local lerp = LoopGet(ply, "LoopClimbLerp")
    local delay = LoopGet(ply, "LoopClimbDelay")

    if state == 1 then
        local top = LoopGet(ply, "LoopLadderTop")
        lerp = math.min(lerp + FT * (top and CFG.topRate or LoopGet(ply, "LoopLadderHard") and CFG.enterRateHard or CFG.enterRate), 1)
        if top then
            local h = math.min(lerp * 2, 1)
            mv:SetOrigin(Vector(Lerp(h, s.x, e.x), Lerp(h, s.y, e.y), Lerp(lerp * lerp, s.z, e.z)))
        else
            mv:SetOrigin(LerpVector(lerp, s, e))
        end
        LoopSet(ply, "LoopClimbLerp", lerp)
        if lerp >= 1 then
            LoopSet(ply, "LoopLadderStart", e)
            LoopSet(ply, "LoopLadderTop", false)
            LoopSet(ply, "LoopLadder", 2)
        end
        LoopLadderStrip(mv)
        return true
    end

    if state == 4 then
        local rate = CFG.exitRate
        if CT < delay then
            rate = 0.01
        else
            rate = math.Clamp(rate * lerp * 10, 0.45, 2)
            if lerp < 0.5 and IsFirstTimePredicted() then
                ply:ViewPunch(Angle(0.3, 0, 0))
            end
        end
        lerp = math.min(lerp + FT * rate, 1)
        mv:SetOrigin(LerpVector(lerp, s, e))
        LoopSet(ply, "LoopClimbLerp", lerp)
        if lerp >= 1 then
            LoopLadderRelease(ply, mv, e, into, "reached the top")
            mv:SetVelocity(into * 60)
            LoopStepSound(ply)
            return false
        end
        LoopLadderStrip(mv)
        return true
    end

    if lerp < 1 then
        lerp = math.min(lerp + FT * CFG.stepRate, 1)
        LoopSet(ply, "LoopClimbLerp", lerp)
    end
    local cur = LerpVector(lerp, s, e)
    mv:SetOrigin(cur)

    if not LoopLadderAt(ply, cur, n, 40) and not LoopLadderAt(ply, cur, n, 64) and not LoopLadderAt(ply, cur, n, 8) then
        LoopLadderRelease(ply, mv, cur + n * 4, n, "ladder no longer found")
        return false
    end

    if mv:KeyPressed(IN_JUMP) and CT > delay then
        LoopLadderRelease(ply, mv, cur + n * 4, n, "jumped off")
        mv:SetVelocity(n * CFG.jumpOut + up * CFG.jumpUp)
        LoopSet(ply, "LoopJumpAnim", "jumpfast")
        LoopSet(ply, "LoopJumped", true)
        LoopParkourEvent("jump", ply)
        LoopClothSound(ply, "VaultSwish")
        return false
    end

    if mv:KeyDown(IN_DUCK) then
        LoopLadderRelease(ply, mv, cur + n * 20, n, "let go")
        LoopSet(ply, "LoopJumpAnim", "")
        LoopSet(ply, "LoopJumped", false)
        return false
    end

    local canUp = LoopLadderAt(ply, cur, n, 64) and LoopLadderHullFree(ply, cur + up * CFG.step)
    local exit = not canUp and lerp >= 1 and mv:KeyDown(IN_FORWARD) and LoopLadderFindExit(ply, cur, into)
    if not exit and canUp and lerp >= 1 and mv:KeyDown(IN_FORWARD) then
        local ahead = LoopLadderFindExit(ply, cur, into)
        if ahead and ahead.z >= cur.z - 48 and ahead.z <= cur.z + CFG.exitReach then
            exit = ahead
        end
    end
    if exit then
        LoopSet(ply, "LoopLadderStart", cur)
        LoopSet(ply, "LoopLadderEnd", exit)
        LoopSet(ply, "LoopClimbLerp", 0)
        LoopSet(ply, "LoopClimbDelay", CT + CFG.exitHold)
        LoopSet(ply, "LoopLadder", 4)
        LoopParkourEvent(LoopGet(ply, "LoopLadderHand") and "ladderexittoplefthand" or "ladderexittoprighthand", ply)
        LoopHandSound(ply, MAT_METAL, true)
        LoopLadderStrip(mv)
        return true
    end

    if state == 3 then
        if not mv:KeyDown(IN_BACK) then
            LoopSet(ply, "LoopLadder", 2)
            LoopSet(ply, "LoopLadderStart", cur)
            LoopSet(ply, "LoopLadderEnd", cur)
            LoopSet(ply, "LoopClimbLerp", 1)
            LoopSet(ply, "LoopLadderHand", false)
            LoopSet(ply, "LoopClimbDelay", CT + 0.2)
            if IsFirstTimePredicted() then
                ply:ViewPunch(Angle(3, 0, 0))
            end
            LoopStepSoundMat(ply, MAT_METAL)
            LoopLadderStrip(mv)
            return true
        end
        local dz = CFG.slideSpeed * FT
        local mins, maxs = ply:GetHull()
        local ground = util.TraceHull({
            start = cur,
            endpos = cur - up * (dz + 2),
            mins = mins,
            maxs = maxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if ground.Hit then
            LoopLadderRelease(ply, mv, ground.HitPos, n, "slid down to the ground")
            LoopLandSound(ply)
            return false
        end
        local nextPos = cur - up * dz
        if not LoopLadderAt(ply, nextPos, n, 8) and not LoopLadderAt(ply, nextPos, n, 40) then
            LoopLadderRelease(ply, mv, nextPos + n * 4, n, "slid off the bottom")
            return false
        end
        mv:SetOrigin(nextPos)
        LoopSet(ply, "LoopLadderStart", nextPos)
        LoopSet(ply, "LoopLadderEnd", nextPos)
        LoopSet(ply, "LoopClimbLerp", 1)
        LoopLadderStrip(mv)
        return true
    end

    if lerp >= 1 and CT > delay then
        if mv:KeyDown(IN_FORWARD) and canUp then
            local nextPos = cur + up * CFG.step
            if LoopLadderHullFree(ply, nextPos) then
                local hand = not LoopGet(ply, "LoopLadderHand")
                LoopSet(ply, "LoopLadderStart", cur)
                LoopSet(ply, "LoopLadderEnd", nextPos)
                LoopSet(ply, "LoopClimbLerp", 0)
                LoopSet(ply, "LoopClimbDelay", CT + CFG.stepDelay)
                LoopSet(ply, "LoopLadderHand", hand)
                if IsFirstTimePredicted() then
                    ply:ViewPunch(Angle(0, 0, hand and -1.5 or 1.5))
                end
                LoopParkourEvent(hand and "ladderclimbleft" or "ladderclimbright", ply)
                LoopHandSound(ply, MAT_METAL, false)
            end
        elseif mv:KeyDown(IN_BACK) then
            local mins, maxs = ply:GetHull()
            local ground = util.TraceHull({
                start = cur,
                endpos = cur - up * 4,
                mins = mins,
                maxs = maxs,
                filter = ply,
                mask = MASK_PLAYERSOLID,
                collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
            })
            if ground.Hit then
                LoopLadderRelease(ply, mv, cur + n * 8, n, "stepped off at the bottom")
                return false
            end
            LoopSet(ply, "LoopLadder", 3)
            LoopParkourEvent("ladderclimbdownfast", ply)
            LoopHandSound(ply, MAT_METAL, false)
            LoopClothSound(ply, "VaultSwish")
        end
    end

    LoopLadderStrip(mv)
    return true
end

local function LoopLadderEnd(ply, mv)
    if LoopGet(ply, "LoopLadder") == 0 then return end
    LoopSet(ply, "LoopLadder", 0)
    LoopSet(ply, "LoopLadderCD", CurTime() + CFG.regrabDelay)
    if ply:GetMoveType() == MOVETYPE_NOCLIP and not ply:InVehicle() then
        if mv then
            local p = mv:GetOrigin()
            mv:SetOrigin(LoopParkourFreePos(ply, p, LoopGet(ply, "LoopLadderNormal")) or p)
        end
        ply:SetMoveType(MOVETYPE_WALK)
    end
end

table.insert(LoopParkourModules, {Name = "ladder", Priority = 15, AnyWeapon = true, Check = LoopLadderCheck, Think = LoopLadderThink, End = LoopLadderEnd})

if CLIENT then
    hook.Add("CreateMove", "LoopLadderView", function(cmd)
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end
        if LoopGet(ply, "LoopLadder") == 0 then return end
        local va = cmd:GetViewAngles()
        local lyaw = (-LoopGet(ply, "LoopLadderNormal")):Angle().y
        if LoopGet(ply, "LoopLadder") == 1 and LoopGet(ply, "LoopLadderTop") then
            va.y = math.ApproachAngle(va.y, lyaw, FrameTime() * 540)
            va.x = math.Approach(va.x, 10, FrameTime() * 120)
            cmd:SetViewAngles(va)
            return
        end
        local d = math.AngleDifference(va.y, lyaw)
        if math.abs(d) > LOOP_HANG_YAW then
            va.y = lyaw + math.Clamp(d, -LOOP_HANG_YAW, LOOP_HANG_YAW)
            cmd:SetViewAngles(va)
        end
    end)
end
