-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_vault.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local eyevec = Vector(0, 0, 64)
local chestvec = Vector(0, 0, 32)
local mantlevec = Vector(0, 0, 16)
local neckvec = Vector(0, 0, 54)
local thoraxvec = Vector(0, 0, 48)
local aircheck = Vector(0, 0, 600)

local function LoopVaultProbe(ply, mv, ang, dist, past)
    local s = mv:GetOrigin() + chestvec
    local tr = util.TraceLine({
        start = s,
        endpos = s + ang:Forward() * dist,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if tr.Hit and not tr.StartSolid then
        return math.min(dist, tr.Fraction * dist + past)
    end
    return dist
end

local function LoopVault1(ply, mv, ang)
    local mins, maxs = ply:GetHull()
    local start = mv:GetOrigin() + eyevec + ang:Forward() * LoopVaultProbe(ply, mv, ang, 25, 1)
    local tr = util.TraceLine({
        start = start,
        endpos = start - neckvec,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if tr.Hit and tr.Fraction > 0.3 then
        if not LoopParkourSurfaceOK(ply, tr.Entity) then return false end
        if ply:OnGround() and tr.HitPos.z - mv:GetOrigin().z < 20 then return false end
        local stepup = tr.Fraction > 0.65
        local vaultend = tr.HitPos + mantlevec
        if not stepup then
            vaultend = vaultend + ang:Forward() * 50
        end
        local back = util.TraceLine({
            start = start - ang:Forward() * 50,
            endpos = start,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if back.Hit then return false end
        local onTop = util.TraceHull({
            start = tr.HitPos,
            endpos = tr.HitPos,
            mins = mins,
            maxs = maxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if onTop.Hit then return false end
        local hull = util.TraceHull({
            start = vaultend,
            endpos = vaultend,
            mins = mins,
            maxs = maxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if hull.Hit then
            stepup = not stepup
            vaultend = tr.HitPos + mantlevec
            if not stepup then
                vaultend = vaultend + ang:Forward() * 50
            end
            hull = util.TraceHull({
                start = vaultend,
                endpos = vaultend,
                mins = mins,
                maxs = maxs,
                filter = ply,
                mask = MASK_PLAYERSOLID,
                collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
            })
        end
        if hull.Hit then return false end
        local top = Vector(vaultend.x, vaultend.y, vaultend.z + 64)
        local over = util.TraceLine({
            start = mv:GetOrigin() + eyevec,
            endpos = top,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if over.Hit then return false end
        LoopSurfSet(ply, tr.Entity)
        LoopSurfSetV(ply, "LoopMantleStart", mv:GetOrigin())
        LoopSurfSetV(ply, "LoopMantleEnd", vaultend)
        LoopSet(ply, "LoopMantleLerp", 0)
        LoopSet(ply, "LoopMantle", 1)
        LoopSet(ply, "LoopMantleInitVel", mv:GetVelocity())
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(0, 0, -0.5))
        end
        if stepup then
            LoopParkourEvent("stepup", ply)
            LoopLandSound(ply)
            LoopClothSound(ply, "MovementWalk")
            LoopSet(ply, "LoopVaultAnim", "stepuprightleg")
        else
            LoopParkourEvent("vaultonto", ply)
            LoopHandSound(ply, tr.MatType, false)
            LoopClothSound(ply, "VaultSwish")
            LoopLandSound(ply)
            LoopSet(ply, "LoopVaultAnim", "vaultonto")
        end
        return true
    end
    return false
end

local function LoopVault2(ply, mv, ang)
    local mins, maxs = ply:GetHull()
    maxs = Vector(maxs.x, maxs.y, maxs.z * 0.5)
    local start = mv:GetOrigin() + chestvec + ang:Forward() * LoopVaultProbe(ply, mv, ang, 35, 8)
    local tr = util.TraceHull({
        start = start,
        endpos = start,
        mins = mins,
        maxs = maxs,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if tr.Hit then
        if not LoopParkourSurfaceOK(ply, tr.Entity) then return false end
        local fmins, fmaxs = ply:GetHull()
        local fwd = util.TraceLine({
            start = mv:GetOrigin() + eyevec,
            endpos = mv:GetOrigin() + eyevec + ang:Forward() * 100,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if fwd.Hit then return false end
        local above = util.TraceLine({
            start = mv:GetOrigin() + eyevec + ang:Forward() * 100,
            endpos = mv:GetOrigin() + eyevec + ang:Forward() * 100 - thoraxvec,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if above.Hit then return false end
        local vaultpos = start + ang:Forward() * 35
        local mid = util.TraceHull({
            start = start + chestvec,
            endpos = start + chestvec,
            mins = mins,
            maxs = maxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if mid.Hit then return false end
        local land = util.TraceHull({
            start = vaultpos,
            endpos = vaultpos,
            mins = fmins,
            maxs = fmaxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if land.Hit then return false end
        LoopSurfSet(ply, tr.Entity)
        LoopSurfSetV(ply, "LoopMantleStart", mv:GetOrigin())
        LoopSurfSetV(ply, "LoopMantleEnd", vaultpos)
        LoopSet(ply, "LoopMantleLerp", 0)
        LoopSet(ply, "LoopMantle", 2)
        local initvel = mv:GetVelocity()
        initvel.z = 0
        LoopSet(ply, "LoopMantleInitVel", initvel)
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(0, 0, -2.5))
        end
        LoopParkourEvent("vault", ply)
        LoopHandSound(ply, tr.MatType, true)
        LoopVaultSound(ply)
        LoopClothSound(ply, "VaultSwish")
        LoopSet(ply, "LoopVaultAnim", mv:GetVelocity():Length2D() > 350 and "vaultkong" or "vaultover")
        return true
    end
    return false
end

local function LoopVault3(ply, mv, ang)
    local mins, maxs = ply:GetHull()
    maxs = Vector(maxs.x, maxs.y, maxs.z * 0.5)
    local start = mv:GetOrigin() + chestvec + ang:Forward() * LoopVaultProbe(ply, mv, ang, 35, 8)
    local tr = util.TraceHull({
        start = start,
        endpos = start,
        mins = mins,
        maxs = maxs,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    if tr.Hit then
        if not LoopParkourSurfaceOK(ply, tr.Entity) then return false end
        local eyestart = mv:GetOrigin() + eyevec
        local far = eyestart + ang:Forward() * 150
        local safety = util.TraceLine({
            start = eyestart,
            endpos = far,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if safety.Hit then return false end
        local head = util.TraceLine({
            start = far,
            endpos = far - thoraxvec,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if head.Hit then return false end
        local drop = util.TraceLine({
            start = far,
            endpos = far - aircheck,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if not drop.Hit then return false end
        local vaultpos = start + ang:Forward() * 60
        local mid = util.TraceHull({
            start = start + chestvec,
            endpos = start + chestvec,
            mins = mins,
            maxs = maxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if mid.Hit then return false end
        local fmins, fmaxs = ply:GetHull()
        local land = util.TraceHull({
            start = vaultpos,
            endpos = vaultpos,
            mins = fmins,
            maxs = fmaxs,
            filter = ply,
            mask = MASK_PLAYERSOLID,
            collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
        })
        if land.Hit then return false end
        LoopSurfSet(ply, tr.Entity)
        LoopSurfSetV(ply, "LoopMantleStart", mv:GetOrigin())
        LoopSurfSetV(ply, "LoopMantleEnd", vaultpos)
        LoopSet(ply, "LoopMantleLerp", 0)
        LoopSet(ply, "LoopMantle", 3)
        local initvel = mv:GetVelocity()
        initvel.z = 0
        LoopSet(ply, "LoopMantleInitVel", initvel)
        if IsFirstTimePredicted() then
            ply:ViewPunch(Angle(1, 0, 0))
        end
        LoopParkourEvent("vaultkong", ply)
        LoopHandSound(ply, tr.MatType, true)
        LoopHandSound(ply, tr.MatType, false)
        LoopClothSound(ply, "VaultSwish")
        LoopSet(ply, "LoopVaultAnim", "vaultkong")
        return true
    end
    return false
end

LoopParkourModules = LoopParkourModules or {}

local function LoopVaultCheck(ply, mv, cmd)
    if LoopGet(ply, "LoopMantle") ~= 0 then return true end
    if ply:GetMoveType() == MOVETYPE_NOCLIP then return false end
    if ply:GetMoveType() == MOVETYPE_LADDER then return false end
    local grounded = ply:OnGround()
    if grounded and not mv:KeyPressed(IN_JUMP) then return false end
    if LoopGet(ply, "LoopClimb") ~= 0 then return false end
    if LoopGet(ply, "LoopWallrun") ~= 0 then return false end
    if LoopGet(ply, "LoopSlide") ~= 0 then return false end
    local ang = mv:GetAngles()
    ang.x = 0
    ang.z = 0
    if mv:KeyDown(IN_FORWARD) and not mv:KeyDown(IN_DUCK) and not ply:Crouching() and mv:GetVelocity().z >= -350 then
        if LoopVault2(ply, mv, ang) or LoopVault3(ply, mv, ang) or LoopVault1(ply, mv, ang) then
            if grounded then
                mv:SetButtons(bit.band(mv:GetButtons(), bit.bnot(IN_JUMP)))
            end
            LoopSet(ply, "LoopJumpHeld", true)
            LoopSet(ply, "LoopJumpPressT", 0)
            return true
        end
    end
    return false
end

local function LoopVaultThink(ply, mv, cmd)
    local mantle = LoopGet(ply, "LoopMantle")
    if mantle == 0 then return false end
    if ply:GetMoveType() == MOVETYPE_LADDER then
        LoopSet(ply, "LoopMantle", 0)
        return false
    end
    mv:SetMaxClientSpeed(0)
    mv:SetForwardSpeed(0)
    mv:SetSideSpeed(0)
    mv:SetUpSpeed(0)
    cmd:ClearMovement()
    mv:SetVelocity(vector_origin)
    ply:SetMoveType(MOVETYPE_NOCLIP)
    if not LoopSurfOK(ply) then
        LoopParkourDebug(ply, "mantle aborted: surface moved, vanished or was picked up")
        local p = mv:GetOrigin()
        mv:SetOrigin(LoopParkourFreePos(ply, p) or p)
        LoopSet(ply, "LoopMantle", 0)
        LoopSet(ply, "LoopMantleLerp", 0)
        LoopSurfClear(ply)
        ply:SetMoveType(MOVETYPE_WALK)
        return false
    end
    local mlerp = LoopGet(ply, "LoopMantleLerp")
    local mstart = LoopSurfGetV(ply, "LoopMantleStart")
    local mend = LoopSurfGetV(ply, "LoopMantleEnd")
    local rate = 0.06
    if mantle == 1 then
        rate = 0.075
    end
    local FT = FrameTime()
    if FT > 0 then
        rate = rate / (1 / FT / 66.66)
    end
    local mvec = LerpVector(mlerp, mstart, mend)
    mv:SetOrigin(mvec)
    local jd = bit.band(cmd:GetButtons(), IN_JUMP) ~= 0
    if jd and not LoopGet(ply, "LoopJumpHeld") then
        LoopSet(ply, "LoopJumpPressT", CurTime())
    end
    LoopSet(ply, "LoopJumpHeld", jd)
    if mantle == 4 then
        local FT45 = FrameTime()
        local tick45 = 1
        if FT45 > 0 then tick45 = 1 / FT45 / 66.66 end
        local r45 = 0.03 / tick45
        if mlerp < 0.0575 then
            r45 = r45 * 0.1
        elseif mlerp > 0.3 then
            r45 = r45 * 1.5
        end
        mlerp = math.Approach(mlerp, 1, r45)
    elseif mantle == 5 then
        local FT45 = FrameTime()
        local tick45 = 1
        if FT45 > 0 then tick45 = 1 / FT45 / 66.66 end
        local r45 = 0.03 / tick45
        if mlerp < 0.0575 then
            r45 = r45 * 0.1
        elseif mlerp < 0.7 then
            r45 = r45 * 0.8
        else
            r45 = r45 * 0.6
        end
        mlerp = math.Approach(mlerp, 1, r45)
    elseif mantle == 2 then
        local r2 = rate * 0.75
        if mlerp < 0.25 then
            if mlerp > 0.1 then
                r2 = r2 * math.max(0.5, 0.5 + LoopGet(ply, "LoopMantleInitVel"):Length() / 375 * 0.3 - 0.2)
            end
            if IsFirstTimePredicted() then
                ply:ViewPunch(Angle(0.25 * mlerp / 0.2, -0.05, -0.15))
            end
        elseif mlerp > 0.45 and mlerp < 0.7 and IsFirstTimePredicted() then
            ply:ViewPunch(Angle(-0.15, 0.1, 0.15))
        end
        mlerp = math.Approach(mlerp, 1, r2)
    elseif mantle == 3 then
        if IsFirstTimePredicted() then
            if mlerp < 0.45 then
                ply:ViewPunch(Angle(0.15, 0, 0))
            elseif mlerp < 0.8 then
                ply:ViewPunch(Angle(-0.05, 0, 0))
            end
        end
        local r3 = rate * 0.75 * math.max(0.75, 0.75 + LoopGet(ply, "LoopMantleInitVel"):Length() / 350 * 0.3 - 0.2)
        mlerp = math.Approach(mlerp, 1, r3)
    else
        local r1 = rate
        if LoopGet(ply, "LoopVaultAnim") ~= "stepuprightleg" and mlerp > 0.01 and mlerp < 0.65 then
            r1 = r1 * mlerp / 0.5
            if IsFirstTimePredicted() then
                ply:ViewPunch(Angle(math.min(0.05 / (mlerp / 0.25), 0.6), 0, 0.03))
            end
        end
        mlerp = mlerp + (1 - mlerp) * r1
    end
    LoopSet(ply, "LoopMantleLerp", mlerp)
    local hmins, hmaxs = ply:GetHull()
    local hulltr = util.TraceHull({
        start = mvec,
        endpos = mvec,
        mins = hmins,
        maxs = hmaxs,
        filter = ply,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })
    local finish = false
    if mlerp >= 1 then
        finish = true
    end
    if mantle == 1 and mlerp >= 0.8 then
        finish = true
    end
    if not hulltr.Hit and mantle == 1 and mlerp > 0.4 then
        finish = true
    end
    if not hulltr.Hit and mantle == 2 and mlerp > 0.5 then
        finish = true
    end
    if not hulltr.Hit and mantle == 3 and mlerp > 0.5 then
        finish = true
    end
    if finish then
        local ang = mv:GetAngles()
        ang.x = 0
        ang.z = 0
        if hulltr.Hit then
            mv:SetOrigin(LoopParkourFreePos(ply, mend, ang:Forward()) or mend)
        end
        local initvel = LoopGet(ply, "LoopMantleInitVel")
        if mantle == 4 then
            mv:SetVelocity(ang:Forward() * 150)
        elseif mantle == 5 then
            mv:SetVelocity(vector_origin)
        else
            mv:SetVelocity(ang:Forward() * math.Clamp(initvel:Length(), 200, 600))
        end
        LoopLandSound(ply)
        LoopSet(ply, "LoopMantle", 0)
        LoopSet(ply, "LoopMantleLerp", 0)
        LoopSurfClear(ply)
        ply:SetMoveType(MOVETYPE_WALK)
        if not ply:OnGround() and mv:KeyDown(IN_FORWARD) then
            LoopClimbGrab(ply, mv, ang)
        end
        if mantle < 4 and CurTime() - LoopGet(ply, "LoopJumpPressT") < 0.25 and LoopGet(ply, "LoopClimb") == 0 and LoopGet(ply, "LoopMantle") == 0 then
            if IsFirstTimePredicted() then
                ply:ViewPunch(Angle(-2.5, 0, 0))
            end
            LoopParkourEvent("springboard", ply)
            LoopSet(ply, "LoopJumpAnim", "jumpfast")
            LoopSet(ply, "LoopJumped", true)
            LoopClothSound(ply, "VaultSwish")
            LoopStepSound(ply)
            LoopLandSound(ply)
            LoopClothSound(ply, "MovementRun")
            local springvel = ang:Forward() * math.Clamp(initvel:Length() * 0.75, 200, 300) + Vector(0, 0, 350)
            mv:SetVelocity(springvel)
        end
        if LoopGet(ply, "LoopClimb") ~= 0 then
            return "climb"
        end
        return LoopGet(ply, "LoopMantle") ~= 0
    else
        mv:SetButtons(0)
    end
    return true
end

local function LoopVaultEnd(ply, mv)
    LoopSet(ply, "LoopMantle", 0)
    LoopSet(ply, "LoopMantleLerp", 0)
    if LoopGet(ply, "LoopClimb") == 0 then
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

table.insert(LoopParkourModules, {Name = "vault", Priority = 30, AnyWeapon = true, Check = LoopVaultCheck, Think = LoopVaultThink, End = LoopVaultEnd})
