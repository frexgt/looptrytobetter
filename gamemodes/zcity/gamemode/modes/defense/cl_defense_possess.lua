-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\defense\\cl_defense_possess.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hook.Add("SetupOutlines", "DefensePossessedPlayers", function(outline_Add)
    local lply = LocalPlayer()
    if not IsValid(lply) or not lply:Alive() then return end

    for _, ply in player.Iterator() do
        if ply == lply then continue end
        if not ply:GetNWBool("DefensePossessed", false) then continue end

        local ragdoll = hg.GetCurrentCharacter and hg.GetCurrentCharacter(ply)
        if IsValid(ragdoll) and ragdoll ~= ply then
            outline_Add(ragdoll, Color(255, 50, 50), OUTLINE_MODE_BOTH)
        end

        if ply:Alive() then
            outline_Add(ply, Color(255, 50, 50), OUTLINE_MODE_BOTH)
        end
    end
end)

local POSSESS_CLASSES = {
    ["npc_combine_s"] = true,
    ["npc_metropolice"] = true,
    ["npc_citizen"] = true,
    ["npc_zombie"] = true,
    ["npc_fastzombie"] = true,
    ["npc_poisonzombie"] = true,
    ["npc_zombine"] = true,
}

local TRACE_RANGE = 4000
local FALLBACK_RADIUS = 400
local FALLBACK_FORWARD = 300

local nextRequest = 0

local function GetSpectateEntity()
    local lply = LocalPlayer()
    local spect = lply:GetNWEntity("spect")
    if not IsValid(spect) then return nil end

    if hg and hg.GetCurrentCharacter then
        local ent = hg.GetCurrentCharacter(spect)
        if IsValid(ent) then return ent end
    end

    return spect
end

local function GetCamera()
    local lply = LocalPlayer()
    local viewmode = lply:GetNWInt("viewmode", 1)

    local origin = lply:EyePos()

    if viewmode == 1 then
        local spect = GetSpectateEntity()
        if IsValid(spect) then
            origin = spect:EyePos() or spect:GetPos()
        end
    end

    return origin, lply:EyeAngles():Forward()
end

local function IsPossessableNPC(ent)
    if not IsValid(ent) or not ent:IsNPC() then return false end
    if not POSSESS_CLASSES[ent:GetClass()] then return false end
    if ent.DefenseNPCCountedAsDead then return false end
    if ent:Health() <= 0 then return false end

    return true
end

local function FindTarget()
    local lply = LocalPlayer()
    local origin, dir = GetCamera()

    local filter = { lply }
    local spect = GetSpectateEntity()
    if IsValid(spect) and spect ~= lply then filter[#filter + 1] = spect end

    local tr = util.TraceLine({
        start = origin,
        endpos = origin + dir * TRACE_RANGE,
        filter = filter,
        mask = MASK_SHOT,
    })

    if IsPossessableNPC(tr.Entity) then
        return tr.Entity
    end

    local best, bestDistSqr
    local center = origin + dir * FALLBACK_FORWARD

    for _, ent in ipairs(ents.FindInSphere(center, FALLBACK_RADIUS)) do
        if not IsPossessableNPC(ent) then continue end

        local distSqr = ent:GetPos():DistToSqr(origin)
        if not bestDistSqr or distSqr < bestDistSqr then
            best = ent
            bestDistSqr = distSqr
        end
    end

    return best
end

hook.Add("PlayerBindPress", "DefenseNPCPossess", function(ply, bind, pressed)
    if bind ~= "+use" then return end
    if not pressed then return end

    local lply = LocalPlayer()
    if not IsValid(lply) or lply:Alive() then return end
    if CurTime() < nextRequest then return end

    nextRequest = CurTime() + 0.5

    local npc = FindTarget()
    if not IsValid(npc) then return end

    net.Start("defense_possess")
    net.WriteEntity(npc)
    net.SendToServer()
end)
