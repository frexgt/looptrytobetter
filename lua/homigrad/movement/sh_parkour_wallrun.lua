-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_wallrun.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
function LoopWallrunVertical(ply, mv, ang)
    if LoopGet(ply, "LoopWallrun") ~= 0 then return false end
    if LoopGet(ply, "LoopWallrunCD") > CurTime() then return false end
    if not mv:KeyDown(IN_JUMP) then return false end
    if mv:GetVelocity().z <= -200 then return false end
    local epos = ply:EyePos()
    local t1 = util.TraceLine({
        start = epos - Vector(0, 0, 15),
        endpos = epos - Vector(0, 0, 15) + ang:Forward() * 25,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if not t1.Hit then return false end
    if math.abs(t1.HitNormal.z) > 0.3 then return false end
    if not LoopParkourSurfaceOK(ply, t1.Entity) then return false end
    local t2 = util.TraceLine({
        start = epos - Vector(0, 0, 5),
        endpos = epos - Vector(0, 0, 5) + ang:Forward() * 40,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if not t2.Hit then return false end
    LoopSet(ply, "LoopWallrun", 1)
    LoopSet(ply, "LoopWallrunTime", CurTime() + 1.2)
    LoopSet(ply, "LoopWallrunDir", t1.HitNormal)
    LoopSet(ply, "LoopWallrunMat", t1.MatType or 0)
    LoopSet(ply, "LoopWallrunT", CurTime())
    ply.LoopWallrunStepT = 0
    LoopParkourEvent("wallrunv", ply)
    LoopStepSoundMat(ply, t1.MatType)
    LoopClothSound(ply, "MovementRun")
    if IsFirstTimePredicted() then
        ply:ViewPunch(Angle(-5, 0, 0))
    end
    return true
end

local function LoopWallrunSide(ply, mv, epos, ang, side)
    local tr = util.TraceLine({
        start = epos,
        endpos = epos + ang:Right() * 25 * side,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if not tr.Hit then return nil end
    if math.abs(tr.HitNormal.z) > 0.3 then return nil end
    if not LoopParkourSurfaceOK(ply, tr.Entity) then return nil end
    local hv = mv:GetVelocity()
    hv.z = 0
    hv:Normalize()
    if math.abs(hv:Dot(tr.HitNormal)) > 0.6 then return nil end
    if ang:Forward():Dot(tr.HitNormal) > 0.1 then return nil end
    return tr
end

function LoopWallrunHorizontal(ply, mv, ang)
    if not mv:KeyDown(IN_FORWARD) then return false end
    local epos = ply:EyePos()
    local dir = 0
    local mat = 0
    local normal = vector_origin
    local r = LoopWallrunSide(ply, mv, epos, ang, 1)
    if r then
        dir = 1
        mat = r.MatType or 0
        normal = r.HitNormal
    else
        local l = LoopWallrunSide(ply, mv, epos, ang, -1)
        if l then
            dir = -1
            mat = l.MatType or 0
            normal = l.HitNormal
        end
    end
    if dir == 0 then return false end
    local ovel = mv:GetVelocity() * 0.85
    ovel.z = 0
    LoopSet(ply, "LoopWallrun", dir == 1 and 2 or 3)
    LoopSet(ply, "LoopWallrunTime", CurTime() + 1.5)
    LoopSet(ply, "LoopWallrunDir", normal)
    LoopSet(ply, "LoopWallrunVel", ovel)
    LoopSet(ply, "LoopWallrunMat", mat)
    LoopSet(ply, "LoopWallrunT", CurTime())
    ply.LoopWallrunStepT = 0
    LoopParkourEvent("wallrunh", ply)
    LoopStepSoundMat(ply, mat)
    LoopClothSound(ply, "MovementRun")
    if IsFirstTimePredicted() then
        ply:ViewPunch(Angle(0, dir, 0))
    end
    return true
end

function LoopWallrunTry(ply, mv, ang)
    if LoopGet(ply, "LoopWallrun") ~= 0 then return false end
    if LoopGet(ply, "LoopWallrunCD") > CurTime() then return false end
    if mv:GetVelocity():Length2D() < 250 then return false end
    if LoopWallrunVertical(ply, mv, ang) then return true end
    if LoopWallrunHorizontal(ply, mv, ang) then return true end
    return false
end

LoopParkourModules = LoopParkourModules or {}

local function LoopWallrunCheck(ply, mv, cmd)
    if LoopGet(ply, "LoopWallrun") ~= 0 then return true end
    if ply:GetMoveType() == MOVETYPE_NOCLIP then return false end
    if ply:GetMoveType() == MOVETYPE_LADDER then return false end
    if ply:OnGround() then return false end
    if LoopGet(ply, "LoopMantle") ~= 0 then return false end
    if LoopGet(ply, "LoopClimb") ~= 0 then return false end
    local ang = mv:GetAngles()
    ang.x = 0
    ang.z = 0
    if LoopWallrunTry(ply, mv, ang) then
        return true
    end
    return false
end

local function LoopWallrunThink(ply, mv, cmd)
    if LoopGet(ply, "LoopWallrun") == 0 then return false end
    if ply:GetMoveType() ~= MOVETYPE_WALK then
        LoopSet(ply, "LoopWallrun", 0)
        return false
    end
    if LoopGet(ply, "LoopMantle") ~= 0 then
        LoopSet(ply, "LoopWallrun", 0)
        return false
    end
    if LoopGet(ply, "LoopClimb") ~= 0 then
        LoopSet(ply, "LoopWallrun", 0)
        return false
    end
    if mv:KeyDown(IN_FORWARD) then
        local wang = mv:GetAngles()
        wang.x = 0
        wang.z = 0
        if LoopClimbGrab(ply, mv, wang) then
            LoopSet(ply, "LoopWallrun", 0)
            if LoopGet(ply, "LoopClimb") ~= 0 then
                return "climb"
            end
            return "vault"
        end
    end
    local wr = LoopGet(ply, "LoopWallrun")
    if wr == 2 or wr == 3 then
        local side = wr == 2 and 1 or -1
        local ang = mv:GetAngles()
        ang.x = 0
        ang.z = 0
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        local ovel = LoopGet(ply, "LoopWallrunVel")
        local spd = math.max(ovel:Length() + 50, 75)
        if ovel:Length() > 400 then
            ovel:Mul(0.975)
            LoopSet(ply, "LoopWallrunVel", ovel)
        end
        local wdir = LoopGet(ply, "LoopWallrunDir")
        local vecvel = wdir:Angle():Right() * side * spd
        local hmins, hmaxs = ply:GetHull()
        hmins = Vector(hmins.x, hmins.y, -32)
        local under = util.TraceHull({
            start = mv:GetOrigin(),
            endpos = mv:GetOrigin(),
            mins = hmins,
            maxs = hmaxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        local remain = LoopGet(ply, "LoopWallrunTime") - CurTime()
        if under.Hit then
            vecvel.z = 100
        else
            vecvel.z = math.Clamp(-(CurTime() - LoopGet(ply, "LoopWallrunTime") + 1.025) * 250, -400, 25)
        end
        mv:SetVelocity(vecvel)
        local epos = ply:EyePos()
        local follow = util.TraceHull({
            start = epos,
            endpos = epos + ang:Right() * 45 * side,
            mins = Vector(-16, -16, 0),
            maxs = Vector(16, 16, 16),
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if follow.Hit and not LoopParkourSurfaceOK(ply, follow.Entity) then
            LoopSet(ply, "LoopWallrun", 0)
            LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
            return false
        end
        if not follow.Hit and remain < 1.5 * 0.7 then
            local back = util.TraceLine({
                start = epos,
                endpos = epos - ang:Forward() * 60,
                filter = ply,
                mask = MASK_PLAYERSOLID,
                collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
            })
            if not back.Hit or not LoopParkourSurfaceOK(ply, back.Entity) then
                LoopSet(ply, "LoopWallrun", 0)
                LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
                return false
            end
            LoopSet(ply, "LoopWallrunDir", back.HitNormal)
        end
        if CurTime() - LoopGet(ply, "LoopWallrunT") > 0.2 and mv:KeyPressed(IN_JUMP) then
            LoopSet(ply, "LoopWallrun", 0)
            LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
            local la = mv:GetAngles()
            la.x = math.min(la.x, 0)
            mv:SetVelocity(la:Forward() * math.max(150, vecvel:Length() - 25) + Vector(0, 0, 250))
            LoopParkourEvent("jumpwallrun", ply)
            LoopStepSoundMat(ply, LoopGet(ply, "LoopWallrunMat"))
            LoopClothSound(ply, "VaultSwish")
            return false
        end
        if (ply.LoopWallrunStepT or 0) < CurTime() then
            ply.LoopWallrunStepT = CurTime() + 0.3
            LoopStepSoundMat(ply, LoopGet(ply, "LoopWallrunMat"))
        end
        if remain <= 0 or mv:GetVelocity():Length() < 75 then
            LoopSet(ply, "LoopWallrun", 0)
            LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
            return false
        end
        return true
    end
    local remain = LoopGet(ply, "LoopWallrunTime") - CurTime()
    local dir = LoopGet(ply, "LoopWallrunDir")
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetVelocity(Vector(-dir.x * 50, -dir.y * 50, math.Clamp(remain / 1.2, 0.1, 1) * 200))
    local epos = ply:EyePos()
    local wallcheck = util.TraceLine({
        start = epos - Vector(0, 0, 5),
        endpos = epos - Vector(0, 0, 5) + mv:GetAngles():Forward() * 40,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if not wallcheck.Hit or not LoopParkourSurfaceOK(ply, wallcheck.Entity) then
        LoopSet(ply, "LoopWallrun", 0)
        LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
        return false
    end
    if CurTime() - LoopGet(ply, "LoopWallrunT") > 0.2 and mv:KeyPressed(IN_JUMP) then
        LoopSet(ply, "LoopWallrun", 0)
        LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
        local la = mv:GetAngles()
        la.x = math.min(la.x, 0)
        if mv:KeyDown(IN_MOVELEFT) or mv:KeyDown(IN_MOVERIGHT) then
            local side = mv:KeyDown(IN_MOVERIGHT) and 1 or -1
            local lv = mv:GetVelocity()
            lv.z = 250
            mv:SetVelocity(lv + la:Right() * 150 * side)
        else
            mv:SetVelocity(la:Forward() * 300 + Vector(0, 0, 250))
        end
        LoopParkourEvent("jumpwallrun", ply)
        LoopStepSoundMat(ply, LoopGet(ply, "LoopWallrunMat"))
        LoopClothSound(ply, "VaultSwish")
        return false
    end
    if (ply.LoopWallrunStepT or 0) < CurTime() then
        ply.LoopWallrunStepT = CurTime() + 0.3
        LoopStepSoundMat(ply, LoopGet(ply, "LoopWallrunMat"))
    end
    if remain <= 0 then
        LoopSet(ply, "LoopWallrun", 0)
        LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
        return false
    end
    return true
end

local function LoopWallrunEnd(ply)
    LoopSet(ply, "LoopWallrun", 0)
    LoopSet(ply, "LoopWallrunCD", CurTime() + 0.6)
end

table.insert(LoopParkourModules, {Name = "wallrun", Priority = 40, Check = LoopWallrunCheck, Think = LoopWallrunThink, End = LoopWallrunEnd})
