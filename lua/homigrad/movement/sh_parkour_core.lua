-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_core.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
LoopParkourModules = LoopParkourModules or {}
LoopParkourByName = LoopParkourByName or {}
LoopParkourSorted = false

LOOP_HANG_YAW = 30

local LOOP_MODULE_IDS = {coil = 1, climb = 2, vault = 3, wallrun = 4, slide = 5, ladder = 6}
local LoopParkourById = {}

local LOOP_ANIMS = {
    "stepuprightleg", "vaultonto", "vaultover", "vaultkong", "vaultoverhigh", "vaultontohigh",
    "hangfoldedstart", "hanghardstart", "hanghardstartvertical", "hangfoldedendhang", "hangfoldedheaveup",
    "jumpfast", "jumpair",
    "jumpcoilend", "runland",
    "meslideend", "meslideendcrouch"
}
local LOOP_ANIM_ID = {}
for i, name in ipairs(LOOP_ANIMS) do
    LOOP_ANIM_ID[name] = i
end

local LOOP_DT = {}

local function LoopDTRegister(kind, first, keys)
    for i, key in ipairs(keys) do
        LOOP_DT[key] = {kind, first + i - 1}
    end
end

LoopDTRegister("Int", 16, {
    "LoopActive", "LoopMantle", "LoopClimb", "LoopClimbStrafe", "LoopClimbMat",
    "LoopWallrun", "LoopWallrunMat", "LoopSlide", "LoopRoll", "LoopLadder"
})
LoopDTRegister("Anim", 26, {
    "LoopVaultAnim", "LoopClimbAnim", "LoopJumpAnim", "LoopLandAnim", "LoopSlideEndA"
})
LoopDTRegister("Float", 1, {
    "LoopClimbDelay", "LoopClimbLerp", "LoopCoilTime", "LoopMantleLerp",
    "LoopRollPrime", "LoopRollSpeed", "LoopRollTime",
    "LoopSlideCarrySpd", "LoopSlideCarryUntil", "LoopSlideDelay", "LoopSlideEndT", "LoopSlideExitSpd",
    "LoopSlideJumpT", "LoopSlideMinT", "LoopSlideT", "LoopSlideTime", "LoopSlideVel", "LoopSlideAirSince",
    "LoopWallrunT", "LoopWallrunTime", "LoopWallrunCD",
    "LoopAirT", "LoopAirSince", "LoopAirVZ",
    "LoopKeepSpeed", "LoopKeepUntil", "LoopNoJumpCapUntil", "LoopJumpPressT", "LoopLadderCD", "LoopSpin"
})
LoopDTRegister("Bool", 20, {
    "LoopCoil", "LoopCoilJumped", "LoopJumped", "LoopWasOnGround", "LoopAirborne",
    "LoopSlideNoIntro", "LoopSlideNoJump", "LoopSurfOn", "LoopJumpHeld", "LoopLadderHand", "LoopLadderHard", "LoopLadderTop"
})
LoopDTRegister("Vector", 20, {
    "LoopMantleStart", "LoopMantleEnd", "LoopMantleInitVel",
    "LoopClimbStart", "LoopClimbEnd", "LoopClimbTop", "LoopWallrunVel", "LoopLadderStart", "LoopLadderEnd"
})
LoopDTRegister("Dir", 20, {
    "LoopRollDir", "LoopSlideAng", "LoopSurfUp", "LoopWallrunDir", "LoopClimbFwd", "LoopLadderNormal"
})
LoopDTRegister("Entity", 20, {"LoopSurf"})

local LoopDTGet = {
    Int = function(ply, slot) return ply:GetDTInt(slot) end,
    Anim = function(ply, slot) return LOOP_ANIMS[ply:GetDTInt(slot)] or "" end,
    Float = function(ply, slot) return ply:GetDTFloat(slot) end,
    Bool = function(ply, slot) return ply:GetDTBool(slot) end,
    Vector = function(ply, slot) return ply:GetDTVector(slot) end,
    Dir = function(ply, slot) return ply:GetDTAngle(slot):Forward() end,
    Entity = function(ply, slot) return ply:GetDTEntity(slot) end,
}

local LoopDTSet = {
    Int = function(ply, slot, v) ply:SetDTInt(slot, v) end,
    Anim = function(ply, slot, v) ply:SetDTInt(slot, LOOP_ANIM_ID[v] or 0) end,
    Float = function(ply, slot, v) ply:SetDTFloat(slot, v) end,
    Bool = function(ply, slot, v) ply:SetDTBool(slot, v) end,
    Vector = function(ply, slot, v) ply:SetDTVector(slot, v) end,
    Dir = function(ply, slot, v) ply:SetDTAngle(slot, v:Angle()) end,
    Entity = function(ply, slot, v) ply:SetDTEntity(slot, v or NULL) end,
}

local LoopDTZero = {
    Int = 0,
    Anim = "",
    Float = 0,
    Bool = false,
    Vector = vector_origin,
    Dir = Vector(1, 0, 0),
    Entity = NULL,
}

function LoopGet(ply, key)
    local spec = LOOP_DT[key]
    if not spec then error("unknown parkour state " .. tostring(key), 2) end
    if not IsValid(ply) or not ply:IsPlayer() then return LoopDTZero[spec[1]] end
    return LoopDTGet[spec[1]](ply, spec[2])
end

function LoopSet(ply, key, v)
    local spec = LOOP_DT[key]
    if not spec then error("unknown parkour state " .. tostring(key), 2) end
    LoopDTSet[spec[1]](ply, spec[2], v)
end

local loop_parkour_debug = CreateConVar("loop_parkour_debug", "0", {FCVAR_REPLICATED}, "Print why parkour moves fail or end", 0, 1)

function LoopParkourDebug(ply, msg)
    if not loop_parkour_debug:GetBool() then return end
    if not IsFirstTimePredicted() then return end
    print(string.format("[LoopParkour %s] %s: %s", SERVER and "SV" or "CL", IsValid(ply) and ply:Nick() or "?", msg))
end

local LoopHandWeapons = {
    weapon_hands_sh = true
}
--FUCK COOL HANDS
function LoopParkourHasHands(ply)
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return true end
    return LoopHandWeapons[wep:GetClass()] == true
end

function LoopParkourActive(ply)
    if LoopGet(ply, "LoopMantle") ~= 0 then return true end
    if LoopGet(ply, "LoopCoil") then return true end
    if LoopGet(ply, "LoopClimb") ~= 0 then return true end
    if LoopGet(ply, "LoopWallrun") ~= 0 then return true end
    if LoopGet(ply, "LoopSlide") ~= 0 then return true end
    if LoopGet(ply, "LoopLadder") ~= 0 then return true end
    if CurTime() < LoopGet(ply, "LoopRollTime") then return true end
    return false
end

function LoopParkourSurfaceOK(ply, ent)
    if not IsValid(ent) or ent:IsWorld() then return true end
    if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then return false end
    if ent == ply:GetNetVar("carryent") or ent == ply:GetNetVar("carryent2") then return false end
    if ent.IsPlayerHolding and ent:IsPlayerHolding() then return false end
    if ent:GetMoveType() == MOVETYPE_VPHYSICS then
        local phys = ent:GetPhysicsObject()
        if IsValid(phys) and phys:IsMoveable() then
            if phys:GetMass() < 150 then return false end
            if phys:GetVelocity():LengthSqr() > 50 * 50 then return false end
        end
    end
    return true
end

function LoopSurfSet(ply, ent)
    if IsValid(ent) and not ent:IsWorld() then
        LoopSet(ply, "LoopSurf", ent)
        LoopSet(ply, "LoopSurfOn", true)
        LoopSet(ply, "LoopSurfUp", ent:GetUp())
    else
        LoopSet(ply, "LoopSurf", NULL)
        LoopSet(ply, "LoopSurfOn", false)
    end
end

function LoopSurfClear(ply)
    LoopSurfSet(ply, nil)
end

local function LoopSurfEnt(ply)
    if not LoopGet(ply, "LoopSurfOn") then return nil end
    local ent = LoopGet(ply, "LoopSurf")
    if IsValid(ent) then return ent end
    return nil
end

function LoopSurfGetV(ply, key)
    local v = LoopGet(ply, key)
    local ent = LoopSurfEnt(ply)
    if ent then return ent:LocalToWorld(v) end
    return v
end

function LoopSurfSetV(ply, key, v)
    local ent = LoopSurfEnt(ply)
    if ent then v = ent:WorldToLocal(v) end
    LoopSet(ply, key, v)
end

function LoopSurfGetDir(ply, key)
    local v = LoopGet(ply, key)
    local ent = LoopSurfEnt(ply)
    if ent then return ent:LocalToWorld(v) - ent:GetPos() end
    return v
end

function LoopSurfSetDir(ply, key, v)
    local ent = LoopSurfEnt(ply)
    if ent then v = ent:WorldToLocal(ent:GetPos() + v) end
    LoopSet(ply, key, v)
end

function LoopSurfOK(ply)
    if not LoopGet(ply, "LoopSurfOn") then return true end
    local ent = LoopGet(ply, "LoopSurf")
    if not IsValid(ent) then return false end
    if not LoopParkourSurfaceOK(ply, ent) then return false end
    if ent:GetUp():Dot(LoopGet(ply, "LoopSurfUp")) < 0.97 then return false end
    if ent:GetVelocity():LengthSqr() > 350 * 350 then return false end
    return true
end

local function LoopHullFree(ply, pos, mins, maxs)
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

local LoopFreeUp = {0, 4, 8, 16, 24, 36}
local LoopFreeSide = {0, -8, 8, -16, 16, -24, 24}

function LoopParkourFreePos(ply, pos, dir)
    local mins, maxs = ply:GetHull()
    dir = dir and Vector(dir.x, dir.y, 0) or vector_origin
    if dir:LengthSqr() > 0 then dir:Normalize() end
    for _, z in ipairs(LoopFreeUp) do
        for _, h in ipairs(LoopFreeSide) do
            if h == 0 or dir:LengthSqr() > 0 then
                local p = pos + dir * h + Vector(0, 0, z)
                if LoopHullFree(ply, p, mins, maxs) then return p end
            end
        end
    end
    local dmins, dmaxs = ply:GetHullDuck()
    if LoopHullFree(ply, pos, dmins, dmaxs) then return pos end
    return nil
end

LOOP_MOMENTUM_CFG = {
    landKeep = 0.95,
    landTime = 0.35,
    landMin = 260,
    rollTime = 0.6,
    rollMax = 600,
    maxSpeed = 900,
}
local MCFG = LOOP_MOMENTUM_CFG

function LoopParkourKeep(ply, speed, dur)
    local CT = CurTime()
    if CT < LoopGet(ply, "LoopKeepUntil") and LoopGet(ply, "LoopKeepSpeed") > speed then return end
    LoopSet(ply, "LoopKeepSpeed", math.min(speed, MCFG.maxSpeed))
    LoopSet(ply, "LoopKeepUntil", CT + dur)
end

function LoopParkourMomentum(ply)
    local CT = CurTime()
    local best = nil
    local rollT = LoopGet(ply, "LoopRollTime")
    if rollT > 0 and CT >= rollT and CT < rollT + MCFG.rollTime then
        best = math.Clamp(LoopGet(ply, "LoopRollSpeed"), 250, MCFG.rollMax)
    end
    if CT < LoopGet(ply, "LoopSlideEndT") and LoopGet(ply, "LoopSlideEndA") == "meslideend" then
        local spd = LoopGet(ply, "LoopSlideExitSpd")
        if spd > 0 then best = math.max(best or 0, math.min(spd, MCFG.maxSpeed)) end
    end
    if CT < LoopGet(ply, "LoopKeepUntil") then
        best = math.max(best or 0, LoopGet(ply, "LoopKeepSpeed"))
    end
    return best
end

local function LoopParkourEnsureSorted()
    if LoopParkourSorted then return end
    table.sort(LoopParkourModules, function(a, b) return a.Priority < b.Priority end)
    for _, mod in ipairs(LoopParkourModules) do
        LoopParkourByName[mod.Name] = mod
        LoopParkourById[LOOP_MODULE_IDS[mod.Name]] = mod
    end
    LoopParkourSorted = true
end

local function LoopGetActive(ply)
    return LoopParkourById[LoopGet(ply, "LoopActive")]
end

local function LoopSetActive(ply, mod)
    LoopSet(ply, "LoopActive", mod and LOOP_MODULE_IDS[mod.Name] or 0)
end

local function LoopParkourEnd(ply, mv)
    local active = LoopGetActive(ply)
    if active then
        LoopSetActive(ply, nil)
        if active.End then
            active.End(ply, mv)
        end
    end
end

function LoopParkourReset(ply, mv)
    if not IsValid(ply) then return end
    LoopParkourEnsureSorted()
    local parkourNoclip = LoopGet(ply, "LoopMantle") ~= 0 or LoopGet(ply, "LoopClimb") ~= 0 or LoopGet(ply, "LoopLadder") ~= 0
    LoopParkourEnd(ply, mv)
    for key, spec in pairs(LOOP_DT) do
        LoopSet(ply, key, LoopDTZero[spec[1]])
    end
    if parkourNoclip and ply:GetMoveType() == MOVETYPE_NOCLIP and not ply:InVehicle() then
        ply:SetMoveType(MOVETYPE_WALK)
    end
    if ply.LoopSlideFric and ply.SetFriction then
        ply:SetFriction(1)
        ply.LoopSlideFric = nil
    end
    if ply.LoopOldDuckSpeed then
        ply:SetDuckSpeed(ply.LoopOldDuckSpeed)
        ply:SetUnDuckSpeed(ply.LoopOldUnDuckSpeed)
    end
    if SERVER and ply.LoopSlideLoopSound then
        ply.LoopSlideLoopSound:Stop()
        ply.LoopSlideLoopSound = nil
        ply.LoopSlideLoopName = nil
    end
end

local function LoopParkourNeedsReset(ply)
    return LoopGet(ply, "LoopActive") ~= 0 or LoopParkourActive(ply)
end

if SERVER then
    hook.Add("PlayerSpawn", "LoopParkourReset", function(ply)
        LoopParkourReset(ply)
    end)

    hook.Add("PostPlayerDeath", "LoopParkourReset", function(ply)
        LoopParkourReset(ply)
    end)

    hook.Add("PlayerEnteredVehicle", "LoopParkourReset", function(ply)
        LoopParkourReset(ply)
    end)
end

hook.Add("SetupMove", "LoopParkour", function(ply, mv, cmd)
    if not IsValid(ply) then return end
    LoopParkourEnsureSorted()
    if not ply:Alive() or IsValid(ply.FakeRagdoll) or IsValid(ply:GetNWEntity("FakeRagdollOld")) or ply:InVehicle() then
        if LoopParkourNeedsReset(ply) then
            LoopParkourReset(ply, mv)
        end
        return
    end
    local CT = CurTime()
    if ply:GetMoveType() == MOVETYPE_LADDER and LoopGet(ply, "LoopLadder") == 0 then
        ply:SetMoveType(MOVETYPE_WALK)
    end
    if not ply:OnGround() then
        if CT - LoopGet(ply, "LoopAirT") > 0.1 then
            LoopSet(ply, "LoopAirSince", CT)
        end
        LoopSet(ply, "LoopAirT", CT)
        LoopSet(ply, "LoopAirVZ", mv:GetVelocity().z)
        LoopSet(ply, "LoopAirborne", true)
    elseif LoopGet(ply, "LoopAirborne") then
        LoopSet(ply, "LoopAirborne", false)
        local hs = mv:GetVelocity():Length2D()
        if CT - LoopGet(ply, "LoopAirT") < 0.1 and hs > MCFG.landMin and ply:GetMoveType() == MOVETYPE_WALK then
            LoopParkourKeep(ply, hs * MCFG.landKeep, MCFG.landTime)
        end
    end
    local active = LoopGetActive(ply)
    local hands = LoopParkourHasHands(ply)
    if active and not active.AnyWeapon and not hands then
        LoopParkourEnd(ply, mv)
        return
    end
    if active then
        if active.Think then
            local r = active.Think(ply, mv, cmd)
            if r == true then
                return
            end
            if type(r) == "string" then
                local target = LoopParkourByName[r]
                if target and (target.AnyWeapon or hands) then
                    LoopSetActive(ply, target)
                else
                    LoopParkourEnd(ply, mv)
                end
                return
            end
        end
        LoopParkourEnd(ply, mv)
    end
    for _, mod in ipairs(LoopParkourModules) do
        if mod.Check and (mod.AnyWeapon or hands) then
            local started = mod.Check(ply, mv, cmd)
            if started == true then
                LoopSetActive(ply, mod)
                if mod.Start then
                    mod.Start(ply, mv, cmd)
                end
                return
            end
            if type(started) == "string" then
                local target = LoopParkourByName[started]
                if target and (target.AnyWeapon or hands) then
                    LoopSetActive(ply, target)
                    if target.Start then
                        target.Start(ply, mv, cmd)
                    end
                end
                return
            end
        end
    end
end)
