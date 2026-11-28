-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_climb.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local function LoopSurfPick(a, b)
    if IsValid(a) and not a:IsWorld() then return a end
    if IsValid(b) and not b:IsWorld() then return b end
    return nil
end

function LoopClimbGrab(ply, mv, ang)
    if LoopGet(ply, "LoopMantle") ~= 0 then return false end
    if mv:GetVelocity().z > 0 and LoopGet(ply, "LoopClimbDelay") > CurTime() then return false end
    if not mv:KeyDown(IN_FORWARD) and mv:GetVelocity().z >= -50 then return false end
    local mins, maxs = ply:GetHull()
    mins = Vector(mins.x, mins.y, 45)
    local wall = util.TraceHull({
        start = mv:GetOrigin(),
        endpos = mv:GetOrigin() + ang:Forward() * 50,
        mins = mins,
        maxs = maxs,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if not wall.Hit then return false end
    if math.abs(wall.HitNormal.z) > 0.1 then return false end
    if not LoopParkourSurfaceOK(ply, wall.Entity) then return false end
    local wallang = wall.HitNormal:Angle()
    wallang.y = wallang.y - 180
    wallang.x = 0
    wallang.z = 0
    if math.abs(math.AngleDifference(wallang.y, ang.y)) > 50 then return false end
    local wallFwd = wallang:Forward()
    local edgeStart = mv:GetOrigin() + wallFwd * 45 + Vector(0, 0, 80)
    local edge = util.TraceLine({
        start = edgeStart,
        endpos = edgeStart - Vector(0, 0, 110),
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    local detectionlen = 60
    if edge.Fraction <= 0 or edge.Fraction >= 0.5 then
        edgeStart = mv:GetOrigin() + wallFwd * 20 + Vector(0, 0, 80)
        edge = util.TraceLine({
            start = edgeStart,
            endpos = edgeStart - Vector(0, 0, 110),
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if edge.Fraction <= 0 or edge.Fraction >= 0.5 then
            if not mv:KeyDown(IN_FORWARD) then return false end
            local toWall = wall.HitPos - mv:GetOrigin()
            toWall.z = 0
            local faceDist = toWall:Length()
            local pmins, pmaxs = ply:GetHull()
            pmaxs = Vector(pmaxs.x, pmaxs.y, pmaxs.z * 0.5)
            local topH = nil
            for h = 30, 150, 10 do
                local probe = util.TraceHull({
                    start = mv:GetOrigin() + wallFwd * (faceDist + 8) + Vector(0, 0, h),
                    endpos = mv:GetOrigin() + wallFwd * (faceDist + 8) + Vector(0, 0, h),
                    mins = pmins,
                    maxs = pmaxs,
                    filter = ply,
                    mask = MASK_PLAYERSOLID,
                    collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
                })
                if not probe.Hit then
                    topH = h
                    break
                end
            end
            if not topH then return false end
            if mv:GetVelocity():Length2D() >= 280 then return false end
            if LoopGet(ply, "LoopWallrun") ~= 0 and topH > 100 then return false end
            if topH >= 25 and topH <= 140 and mv:GetVelocity().z > 20 then
                local lip = mv:GetOrigin() + wallFwd * faceDist + Vector(0, 0, topH)
                if LoopClimbDoHang(ply, mv, lip, wallFwd, wall.MatType, 60, wall.Entity) then return true end
            end
            local thick = util.TraceHull({
                start = mv:GetOrigin() + wallFwd * (faceDist + 5),
                endpos = mv:GetOrigin() + wallFwd * (faceDist + 5) + wallFwd * 120,
                mins = Vector(-6, -6, -6),
                maxs = Vector(6, 6, 6),
                filter = ply,
                mask = MASK_PLAYERSOLID,
                collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
            })
            if not thick.Hit then return false end
            if (thick.HitPos - thick.StartPos):Length() > 60 then return false end
            local highpos = mv:GetOrigin() + wallFwd * (faceDist + 45) + Vector(0, 0, topH)
            local fmins, fmaxs = ply:GetHull()
            local landing = util.TraceHull({
                start = highpos,
                endpos = highpos,
                mins = fmins,
                maxs = fmaxs,
                filter = ply,
                mask = MASK_PLAYERSOLID,
                collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
            })
            if landing.Hit then return false end
            LoopSurfSet(ply, wall.Entity)
            LoopSurfSetV(ply, "LoopMantleStart", mv:GetOrigin())
            LoopSurfSetV(ply, "LoopMantleEnd", highpos)
            LoopSet(ply, "LoopMantleLerp", 0)
            LoopSet(ply, "LoopMantle", 4)
            local hv = mv:GetVelocity()
            hv.z = 0
            LoopSet(ply, "LoopMantleInitVel", hv)
            if IsFirstTimePredicted() then
                ply:ViewPunch(Angle(2.5, 0, 0))
            end
            LoopParkourEvent("vaulthigh", ply)
            LoopHandSound(ply, wall.MatType, true)
            LoopHandSound(ply, wall.MatType, false)
            LoopClothSound(ply, "VaultSwish")
            LoopSet(ply, "LoopVaultAnim", "vaultoverhigh")
            return true
        end
        detectionlen = 25
    end
    if not LoopParkourSurfaceOK(ply, edge.Entity) then return false end
    local edgeH = edge.HitPos.z - mv:GetOrigin().z
    if edgeH < 100 and mv:GetVelocity():Length2D() >= 280 then return false end
    if LoopClimbDoHang(ply, mv, edge.HitPos, wallFwd, wall.MatType, detectionlen, LoopSurfPick(edge.Entity, wall.Entity)) then return true end
    return false
end

local CLIMB_HANG = 77
local CLIMB_BACK = 18
local CLIMB_SHIMMY_STEP = 30
local CLIMB_SHIMMY_RATE = 30 / 35
local CLIMB_CORNER_RATE = 30 / 35
local CLIMB_HEAVE_RATE = 1.25
local CLIMB_FOLDED_HEAVE_RATE = 2
local CLIMB_JUMP_UP = 300
local CLIMB_JUMP_SIDE_UP = 250
local CLIMB_JUMP_SIDE = 250
local CLIMB_DIRECT_MANTLE_H = 64

local function LoopClimbTrace(ply, a, b)
    return util.TraceLine({
        start = a,
        endpos = b,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
end

local function LoopClimbHullFree(ply, pos, lowCut)
    local mins, maxs = ply:GetHull()
    if lowCut then
        mins = Vector(mins.x, mins.y, maxs.z * 0.25)
    end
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

local function LoopClimbSnapEdge(ply, mv, edgePos, wallFwd)
    local o = mv:GetOrigin()
    local fstart = Vector(o.x, o.y, edgePos.z - 12) - wallFwd * 20
    local face = LoopClimbTrace(ply, fstart, fstart + wallFwd * 90)
    if not face.Hit or face.StartSolid or math.abs(face.HitNormal.z) > 0.3 then return nil end
    local fp = face.HitPos
    local down = LoopClimbTrace(ply, Vector(fp.x, fp.y, edgePos.z + 14) + wallFwd * 4, Vector(fp.x, fp.y, edgePos.z - 12) + wallFwd * 4)
    if not down.Hit or down.StartSolid then return nil end
    return Vector(fp.x, fp.y, down.HitPos.z + 1)
end

local function LoopClimbTopFor(hangpos, fwd)
    return hangpos + Vector(0, 0, CLIMB_HANG) + fwd * CLIMB_BACK
end

local function LoopClimbDirectMantle(ply, mv, edgePos, wallFwd, mat, ent)
    local mend = edgePos + wallFwd * 16 + Vector(0, 0, 16)
    if not LoopClimbHullFree(ply, mend) then
        mend = edgePos + wallFwd * 8 + Vector(0, 0, 16)
        if not LoopClimbHullFree(ply, mend) then return false end
    end
    LoopSurfSet(ply, ent)
    LoopSurfSetV(ply, "LoopMantleStart", mv:GetOrigin())
    LoopSurfSetDir(ply, "LoopClimbFwd", wallFwd)
    LoopSurfSetV(ply, "LoopMantleEnd", mend)
    LoopSet(ply, "LoopMantleLerp", 0)
    LoopSet(ply, "LoopMantle", 5)
    LoopSet(ply, "LoopMantleInitVel", vector_origin)
    LoopSet(ply, "LoopVaultAnim", "vaultontohigh")
    LoopSet(ply, "LoopWallrun", 0)
    mv:SetVelocity(vector_origin)
    if IsFirstTimePredicted() then
        ply:ViewPunch(Angle(0, 0, -0.5))
    end
    LoopParkourDebug(ply, "grab -> mantle straight onto the ledge")
    LoopParkourEvent("vaultontohigh", ply)
    LoopHandSound(ply, mat, true)
    LoopHandSound(ply, mat, false)
    LoopClothSound(ply, "MovementRun")
    return true
end

function LoopClimbDoHang(ply, mv, edgePos, wallFwd, mat, detectionlen, ent)
    local snapped = LoopClimbSnapEdge(ply, mv, edgePos, wallFwd)
    if snapped then
        edgePos = snapped
    else
        LoopParkourDebug(ply, "hang: no wall face under ledge, using raw edge")
    end
    local hangpos = Vector(edgePos.x, edgePos.y, edgePos.z - CLIMB_HANG) - wallFwd * CLIMB_BACK
    if LoopClimbTrace(ply, edgePos, edgePos - wallFwd * detectionlen).Hit then
        LoopParkourDebug(ply, "hang rejected: something behind the ledge")
        return false
    end
    if LoopClimbTrace(ply, mv:GetOrigin(), mv:GetOrigin() + Vector(0, 0, 75)).Hit then
        LoopParkourDebug(ply, "hang rejected: no headroom")
        return false
    end
    if not LoopClimbHullFree(ply, hangpos) then
        LoopParkourDebug(ply, "hang rejected: hang spot blocked")
        return false
    end
    local _, hmaxs = ply:GetHull()
    if not LoopClimbHullFree(ply, hangpos + wallFwd * 20 + Vector(0, 0, hmaxs.z + 5)) then
        LoopParkourDebug(ply, "hang rejected: no room above ledge")
        return false
    end
    local vel = mv:GetVelocity()
    local fromWallrun = LoopGet(ply, "LoopWallrun") == 1
    if mv:KeyDown(IN_FORWARD) and vel.z >= -100 and edgePos.z - mv:GetOrigin().z <= CLIMB_DIRECT_MANTLE_H then
        if LoopClimbDirectMantle(ply, mv, edgePos, wallFwd, mat, ent) then return true end
    end
    local folded = vel.z < -400
    LoopSurfSet(ply, ent)
    LoopSurfSetV(ply, "LoopClimbStart", hangpos)
    LoopSurfSetV(ply, "LoopClimbEnd", hangpos)
    LoopSurfSetV(ply, "LoopClimbTop", edgePos)
    LoopSurfSetDir(ply, "LoopClimbFwd", wallFwd)
    LoopSet(ply, "LoopClimbLerp", 0)
    LoopSet(ply, "LoopClimbStrafe", 0)
    LoopSet(ply, "LoopClimbDelay", CurTime() + (folded and 0.8 or 0.75))
    ply:SetNW2Float("LoopClimbGrabT", CurTime())
    LoopSet(ply, "LoopClimbMat", mat or 0)
    LoopSet(ply, "LoopClimb", folded and 5 or 1)
    LoopSet(ply, "LoopWallrun", 0)
    mv:SetOrigin(hangpos)
    mv:SetVelocity(vector_origin)
    ply:SetMoveType(MOVETYPE_NOCLIP)
    if IsFirstTimePredicted() then
        ply:ViewPunch(folded and Angle(8, 0, 1) or Angle(5, 0, 0.5))
    end
    if folded then
        LoopSet(ply, "LoopClimbAnim", "hangfoldedstart")
        LoopParkourEvent("hangfoldedstart", ply)
    elseif fromWallrun then
        LoopSet(ply, "LoopClimbAnim", "hanghardstartvertical")
        LoopParkourEvent("climb", ply)
    elseif vel.z < -200 then
        LoopSet(ply, "LoopClimbAnim", "hanghardstart")
        LoopParkourEvent("climbhard2", ply)
    else
        LoopSet(ply, "LoopClimbAnim", "hanghardstart")
        LoopParkourEvent("climbhard", ply)
    end
    LoopHandSound(ply, mat, true)
    return true
end

function LoopClimbWallYaw(ply)
    return LoopSurfGetDir(ply, "LoopClimbFwd"):Angle().y
end

local function LoopClimbRelease(ply, mv, pos, fwd)
    mv:SetOrigin(LoopParkourFreePos(ply, pos, fwd) or pos)
    LoopSet(ply, "LoopClimb", 0)
    LoopSet(ply, "LoopClimbStrafe", 0)
    LoopSet(ply, "LoopClimbLerp", 0)
    LoopSurfClear(ply)
    ply:SetMoveType(MOVETYPE_WALK)
end

local function LoopClimbDrop(ply, mv, pos, fwd, why)
    LoopParkourDebug(ply, "hang dropped: " .. (why or "?"))
    LoopClimbRelease(ply, mv, pos, fwd)
    mv:SetVelocity(vector_origin)
    mv:SetButtons(0)
    LoopParkourEvent("hangend", ply)
    LoopSet(ply, "LoopJumpAnim", "")
    LoopSet(ply, "LoopJumped", false)
    LoopHandSound(ply, LoopGet(ply, "LoopClimbMat"), false)
end

local function LoopClimbLedgeOK(ply, cur, top, fwd)
    local face = LoopClimbTrace(ply, Vector(cur.x, cur.y, top.z - 14), Vector(cur.x, cur.y, top.z - 14) + fwd * 64)
    if face.Hit and LoopParkourSurfaceOK(ply, face.Entity) then return true end
    local ledge = LoopClimbTrace(ply, top + fwd * 4 + Vector(0, 0, 12), top + fwd * 4 - Vector(0, 0, 16))
    return ledge.Hit and LoopParkourSurfaceOK(ply, ledge.Entity)
end

local function LoopClimbStartHeave(ply, cur, fwd, state)
    local hend = cur + fwd * 20 + Vector(0, 0, CLIMB_HANG)
    if not LoopClimbHullFree(ply, hend, true) then return false end
    if not LoopClimbHullFree(ply, hend - fwd * 20, true) then return false end
    LoopSurfSetV(ply, "LoopClimbStart", cur)
    LoopSurfSetV(ply, "LoopClimbEnd", hend)
    LoopSet(ply, "LoopClimbLerp", 0)
    LoopSet(ply, "LoopClimbStrafe", 0)
    LoopSet(ply, "LoopClimb", state)
    LoopParkourDebug(ply, state == 6 and "folded hang -> heave" or "hang -> heave")
    LoopParkourEvent(state == 6 and "hangfoldedheaveup" or "climbheave", ply)
    LoopHandSound(ply, LoopGet(ply, "LoopClimbMat"), false)
    LoopClothSound(ply, "MovementWalk")
    return true
end

local function LoopClimbCorner(ply, cur, top, fwd, side)
    local sideV = fwd:Angle():Right() * side
    local facePos = Vector(cur.x, cur.y, top.z - 4)
    local face = LoopClimbTrace(ply, facePos, facePos + fwd * 40)
    if not face.Hit or face.StartSolid then return false end
    local depth = (face.HitPos - cur):Dot(fwd)
    local probe = face.HitPos + fwd * 16 + sideV * 64
    local sideface = LoopClimbTrace(ply, probe, probe - sideV * 64)
    if not sideface.Hit or sideface.StartSolid or sideface.HitNormal:Dot(sideV) < 0.7 then return false end
    if not LoopParkourSurfaceOK(ply, sideface.Entity) then return false end
    local newfwd = -sideface.HitNormal
    newfwd.z = 0
    newfwd:Normalize()
    local ledge = LoopClimbTrace(ply, sideface.HitPos + newfwd * 4 + Vector(0, 0, 20), sideface.HitPos + newfwd * 4 - Vector(0, 0, 16))
    if not ledge.Hit or ledge.StartSolid or ledge.HitNormal.z < 0.7 or math.abs(ledge.HitPos.z + 1 - top.z) > 8 then return false end
    local neworigin = sideface.HitPos - newfwd * depth
    neworigin.z = ledge.HitPos.z + 1 - CLIMB_HANG
    if not LoopClimbHullFree(ply, neworigin, true) then return false end
    LoopSurfSetV(ply, "LoopClimbStart", cur)
    LoopSurfSetV(ply, "LoopClimbEnd", neworigin)
    LoopSurfSetDir(ply, "LoopClimbFwd", newfwd)
    LoopSet(ply, "LoopClimbLerp", 0)
    LoopSet(ply, "LoopClimbStrafe", side)
    LoopSet(ply, "LoopClimb", 7)
    LoopParkourDebug(ply, "hang -> around the corner")
    LoopParkourEvent(side == 1 and "hangstraferight" or "hangstrafeleft", ply)
    LoopHandSound(ply, LoopGet(ply, "LoopClimbMat"), false)
    return true
end

local function LoopClimbShimmy(ply, cur, top, fwd, side)
    local dir = fwd:Angle():Right() * CLIMB_SHIMMY_STEP * side
    local probeStart = cur + fwd * (CLIMB_BACK + 6) + Vector(0, 0, 120) + dir
    local probe = LoopClimbTrace(ply, probeStart, probeStart - Vector(0, 0, 80))
    if probe.Fraction < 0.25 or probe.Fraction > 0.75 or probe.StartSolid or not LoopParkourSurfaceOK(ply, probe.Entity) then
        return LoopClimbCorner(ply, cur, top, fwd, side)
    end
    dir.z = probe.HitPos.z + 1 - top.z
    local target = cur + dir
    if not LoopClimbHullFree(ply, target, true) then return false end
    LoopSurfSetV(ply, "LoopClimbStart", cur)
    LoopSurfSetV(ply, "LoopClimbEnd", target)
    LoopSet(ply, "LoopClimbLerp", 0)
    LoopSet(ply, "LoopClimbStrafe", side)
    LoopSet(ply, "LoopClimb", side == 1 and 4 or 3)
    LoopSet(ply, "LoopClimbDelay", CurTime() + 0.9)
    LoopParkourEvent(side == 1 and "hangstraferight" or "hangstrafeleft", ply)
    LoopHandSound(ply, LoopGet(ply, "LoopClimbMat"), false)
    return true
end

local function LoopClimbStripKeys(mv)
    mv:SetButtons(bit.band(mv:GetButtons(), bit.bnot(bit.bor(IN_DUCK, IN_JUMP))))
end

local function LoopClimbThinkBody(ply, mv, cmd, climb)
    mv:SetMaxClientSpeed(0)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
    cmd:ClearMovement()
    mv:SetVelocity(vector_origin)
    ply:SetMoveType(MOVETYPE_NOCLIP)
    if not LoopSurfOK(ply) then
        local a = mv:GetAngles()
        a.x = 0
        a.z = 0
        LoopClimbDrop(ply, mv, mv:GetOrigin() - a:Forward() * 5, a:Forward(), "surface moved, vanished or was picked up")
        return
    end
    local CT = CurTime()
    local FT = FrameTime()
    local fwd = LoopSurfGetDir(ply, "LoopClimbFwd")
    local start = LoopSurfGetV(ply, "LoopClimbStart")

    if climb == 2 or climb == 6 then
        local lerp = LoopGet(ply, "LoopClimbLerp")
        local rate = climb == 6 and CLIMB_FOLDED_HEAVE_RATE or CLIMB_HEAVE_RATE
        if lerp > 0.5 then rate = rate * 0.75 end
        local hend = LoopSurfGetV(ply, "LoopClimbEnd")
        mv:SetOrigin(LerpVector(math.min(lerp, 1), start, hend))
        lerp = lerp + FT * rate
        LoopSet(ply, "LoopClimbLerp", lerp)
        if lerp >= 1 then
            LoopClimbRelease(ply, mv, hend, fwd)
        else
            mv:SetButtons(0)
        end
        return
    end

    if climb == 3 or climb == 4 or climb == 7 then
        local t = LoopGet(ply, "LoopClimbLerp")
        local send = LoopSurfGetV(ply, "LoopClimbEnd")
        local k = math.min(t, 1)
        if climb == 7 then
            k = k * k * (3 - 2 * k)
        end
        mv:SetOrigin(LerpVector(k, start, send))
        t = t + FT * (climb == 7 and CLIMB_CORNER_RATE or CLIMB_SHIMMY_RATE)
        LoopSet(ply, "LoopClimbLerp", t)
        if t >= 1 then
            mv:SetOrigin(send)
            LoopSurfSetV(ply, "LoopClimbStart", send)
            LoopSurfSetV(ply, "LoopClimbEnd", send)
            LoopSurfSetV(ply, "LoopClimbTop", LoopClimbTopFor(send, fwd))
            LoopSet(ply, "LoopClimbLerp", 0)
            LoopSet(ply, "LoopClimbStrafe", 0)
            LoopSet(ply, "LoopClimb", 1)
            if climb == 7 then
                LoopSet(ply, "LoopClimbDelay", CT + 0.1)
            end
        end
        LoopClimbStripKeys(mv)
        return
    end

    local cur = start
    local top = LoopSurfGetV(ply, "LoopClimbTop")
    mv:SetOrigin(cur)
    if not LoopClimbLedgeOK(ply, cur, top, fwd) then
        LoopClimbDrop(ply, mv, cur - fwd * 5, fwd, "ledge no longer found")
        return
    end

    local wyaw = fwd:Angle().y
    local inputang = mv:GetAngles()
    local diff = math.Clamp(math.AngleDifference(inputang.y, wyaw), -LOOP_HANG_YAW, LOOP_HANG_YAW)
    inputang.y = wyaw + diff
    local away = math.abs(diff)
    local hangang = mv:GetAngles()
    hangang.y = wyaw
    hangang.z = 0
    hangang.x = math.Clamp(hangang.x, -75, 75)
    mv:SetAngles(hangang)

    local delay = LoopGet(ply, "LoopClimbDelay")

    if climb == 5 then
        if (mv:KeyPressed(IN_FORWARD) and delay < CT + 0.65) or (mv:KeyDown(IN_FORWARD) and delay < CT) then
            if LoopClimbStartHeave(ply, cur, fwd, 6) then
                LoopClimbStripKeys(mv)
                return
            end
        end
        if delay < CT then
            local endSeq = ply:LookupSequence("hangfoldedendhang")
            local endDur = endSeq ~= -1 and ply:SequenceDuration(endSeq) or 0
            LoopSet(ply, "LoopClimb", 1)
            LoopSet(ply, "LoopClimbDelay", CT + (endDur > 0 and endDur or 1.35))
            LoopSet(ply, "LoopClimbAnim", "hangfoldedendhang")
            ply:SetNW2Float("LoopClimbGrabT", CT)
            LoopHandSound(ply, LoopGet(ply, "LoopClimbMat"), true)
        end
        LoopClimbStripKeys(mv)
        return
    end

    if delay > CT then
        LoopClimbStripKeys(mv)
        return
    end

    if SERVER and ply.organism and ply.organism.stamina and not GetConVar("hg_infstamina"):GetBool() then
        ply.organism.stamina.loopadd = (ply.organism.stamina.loopadd or 0) + 0.3 * FT
        if ply.organism.stamina[1] <= 0 then
            LoopClimbDrop(ply, mv, cur - fwd * 5, fwd, "out of stamina")
            return
        end
    end

    if mv:KeyDown(IN_DUCK) then
        LoopClimbDrop(ply, mv, cur - fwd * 5, fwd, "crouch pressed")
        return
    end

    if mv:KeyDown(IN_JUMP) and away > 42 then
        LoopClimbRelease(ply, mv, cur - fwd * 0.6, fwd)
        mv:SetButtons(0)
        LoopParkourDebug(ply, "hang -> jump off (looked away " .. math.Round(away) .. " deg)")
        LoopParkourEvent("hangjump", ply)
        LoopSet(ply, "LoopJumpAnim", "jumpfast")
        LoopSet(ply, "LoopJumped", true)
        LoopClothSound(ply, "VaultSwish")
        local la = Angle(math.min(inputang.x, 0), inputang.y, 0)
        local lv = la:Forward() * 350
        lv.z = 250
        mv:SetVelocity(lv)
        return
    end

    if mv:KeyPressed(IN_JUMP) then
        local side = (mv:KeyDown(IN_MOVERIGHT) and 1 or 0) - (mv:KeyDown(IN_MOVELEFT) and 1 or 0)
        LoopClimbRelease(ply, mv, cur - fwd * 0.6, fwd)
        mv:SetButtons(0)
        LoopSet(ply, "LoopClimbDelay", CT + 0.3)
        local lv = fwd:Angle():Right() * side * CLIMB_JUMP_SIDE
        lv.z = side == 0 and CLIMB_JUMP_UP or CLIMB_JUMP_SIDE_UP
        mv:SetVelocity(lv)
        LoopParkourDebug(ply, side == 0 and "hang -> jump up" or "hang -> jump sideways")
        LoopParkourEvent("hangjumpup", ply)
        LoopSet(ply, "LoopJumpAnim", "jumpfast")
        LoopSet(ply, "LoopJumped", true)
        LoopClothSound(ply, "VaultSwish")
        return
    end

    if away <= 42 and (mv:KeyPressed(IN_FORWARD) or (mv:KeyDown(IN_FORWARD) and CT > delay + 0.35)) then
        if LoopClimbStartHeave(ply, cur, fwd, 2) then
            LoopClimbStripKeys(mv)
            return
        end
    end

    local side = (mv:KeyDown(IN_MOVERIGHT) and 1 or 0) - (mv:KeyDown(IN_MOVELEFT) and 1 or 0)
    if side ~= 0 then
        LoopClimbShimmy(ply, cur, top, fwd, side)
    end
    LoopClimbStripKeys(mv)
end

LoopParkourModules = LoopParkourModules or {}

local function LoopClimbCheck(ply, mv, cmd)
    if LoopGet(ply, "LoopClimb") ~= 0 then return true end
    if ply:GetMoveType() == MOVETYPE_NOCLIP then return false end
    if ply:GetMoveType() == MOVETYPE_LADDER then return false end
    if ply:OnGround() then return false end
    local ang = mv:GetAngles()
    ang.x = 0
    ang.z = 0
    if LoopClimbGrab(ply, mv, ang) then
        if LoopGet(ply, "LoopClimb") ~= 0 then
            return true
        end
        return "vault"
    end
    return false
end

local function LoopClimbThink(ply, mv, cmd)
    local climb = LoopGet(ply, "LoopClimb")
    if climb == 0 then return false end
    if ply:GetMoveType() == MOVETYPE_LADDER then
        LoopSet(ply, "LoopClimb", 0)
        LoopSet(ply, "LoopClimbStrafe", 0)
        LoopSurfClear(ply)
        return false
    end
    LoopClimbThinkBody(ply, mv, cmd, climb)
    if LoopGet(ply, "LoopMantle") ~= 0 then
        return "vault"
    end
    return LoopGet(ply, "LoopClimb") ~= 0
end

local function LoopClimbEnd(ply, mv)
    LoopSet(ply, "LoopClimb", 0)
    LoopSet(ply, "LoopClimbStrafe", 0)
    LoopSet(ply, "LoopClimbLerp", 0)
    if LoopGet(ply, "LoopMantle") == 0 then
        LoopSurfClear(ply)
    end
    if ply:GetMoveType() == MOVETYPE_NOCLIP and not ply:InVehicle() then
        if mv then
            local p = mv:GetOrigin()
            mv:SetOrigin(LoopParkourFreePos(ply, p) or p)
        end
        ply:SetMoveType(MOVETYPE_WALK)
    end
end

table.insert(LoopParkourModules, {Name = "climb", Priority = 20, Check = LoopClimbCheck, Think = LoopClimbThink, End = LoopClimbEnd})

local LoopClimbHangStates = {[1] = true, [3] = true, [4] = true, [5] = true, [7] = true}

if CLIENT then
    hook.Add("CreateMove", "LoopClimbView", function(cmd)
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end
        local climb = LoopGet(ply, "LoopClimb")
        local lim
        if LoopClimbHangStates[climb] then
            lim = LOOP_HANG_YAW
        elseif climb == 2 or climb == 6 or LoopGet(ply, "LoopMantle") == 5 then
            lim = 60
        else
            return
        end
        local va = cmd:GetViewAngles()
        local wyaw = LoopClimbWallYaw(ply)
        local d = math.AngleDifference(va.y, wyaw)
        if math.abs(d) > lim then
            va.y = wyaw + math.Clamp(d, -lim, lim)
            cmd:SetViewAngles(va)
        end
    end)
end
