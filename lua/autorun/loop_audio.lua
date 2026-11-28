-- "addons\\loop\\lua\\autorun\\loop_audio.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg = hg or {}

local dens = {
    [MAT_CONCRETE] = 2.4,
    [MAT_METAL] = 2,
    [MAT_TILE] = 1.6,
    [MAT_DIRT] = 1.2,
    [MAT_GLASS] = 0.9,
    [MAT_WOOD] = 0.7,
    [MAT_PLASTIC] = 0.6,
    [MAT_FLESH] = 0.3,
    [MAT_VENT] = 0.1,
    [MAT_GRATE] = 0.05,
    [MAT_SLOSH] = 0.1,
    [MAT_FOLIAGE] = 0.05
}

local rules = {
    quiet = {block = 35, fall = 0.06},
    mid = {block = 90, fall = 0.035},
    loud = {block = math.huge, fall = 0.02}
}

local quietDirs = {
    "vo/",
    "mercenary/",
    "specops/",
    "national_guard/",
    "n51/",
    "zbattle/laugh",
    "zcitysnd/",
    "radio/voip",
    "snds_jack_hmcd_breathing/",
    "arc9_eft_shared/weapon_generic",
    "bones/",
    "breathing/",
    "physics/flesh",
    "physics/body",
    "homigrad/",
    "organism/",
    "other/vomit",
    "neck_snap",
    "zbattle/blood"
}

local function classify(data)
    local s = data.SoundName:lower()
    if s:find("footstep") then return "quiet" end
    if data.Channel == CHAN_VOICE then return "quiet" end
    for _, dir in ipairs(quietDirs) do
        if s:sub(1, #dir) == dir then return "quiet" end
    end
    local lvl = data.SoundLevel or 75
    if s:find("explo") or s:find("grenade") then return "loud" end
    if lvl >= 100 then return "loud" end
    if data.Channel == CHAN_WEAPON and lvl >= 75 then return "loud" end
    if lvl <= 70 then return "quiet" end
    return "mid"
end

local function wallFilter(srcEnt)
    return function(e)
        return not e:IsPlayer() and not e:IsRagdoll() and e ~= srcEnt
    end
end

function hg.wallMass(src, dst, filter)
    filter = filter or wallFilter()
    local dir = dst - src
    if dir:LengthSqr() < 1 then return 0 end
    dir:Normalize()
    local pos = src
    local mass = 0
    for i = 1, 6 do
        local tr = util.TraceLine({start = pos, endpos = dst, filter = filter, mask = MASK_SOLID})
        if not tr.Hit then break end
        local entry = tr.HitPos
        local back = util.TraceLine({start = entry + dir * 200, endpos = entry, filter = filter, mask = MASK_SOLID})
        local thick = 200
        if back.Hit then
            thick = math.max(1, entry:Distance(back.HitPos))
        end
        mass = mass + (dens[tr.MatType] or 0.7) * thick
        pos = entry + dir * (thick + 1)
    end
    return mass
end

local function findPortalRaw(src, dst, filter)
    local tr = util.TraceLine({start = src, endpos = dst, filter = filter, mask = MASK_SOLID})
    if not tr.Hit then return end
    local hit, norm = tr.HitPos, tr.HitNormal
    local perp = norm:Cross(vector_up)
    if perp:LengthSqr() < 0.01 then
        perp = Vector(1, 0, 0)
    else
        perp:Normalize()
    end
    for side = -1, 1, 2 do
        for k = 1, 8 do
            local p = hit + perp * (side * k * 60) + norm * 4
            if not util.TraceLine({start = src, endpos = p, filter = filter, mask = MASK_SOLID}).Hit
            and not util.TraceLine({start = p, endpos = dst, filter = filter, mask = MASK_SOLID}).Hit then
                return p
            end
        end
    end
end

local portalCache = {}

function hg.findPortal(src, dst, filter)
    local key = math.floor(src.x / 128) .. "." .. math.floor(src.y / 128) .. "." .. math.floor(src.z / 128) .. ">" .. math.floor(dst.x / 128) .. "." .. math.floor(dst.y / 128) .. "." .. math.floor(dst.z / 128)
    local now = CurTime()
    local c = portalCache[key]
    if c and now < c.t then return c.p or nil end
    local p = findPortalRaw(src, dst, filter or wallFilter())
    portalCache[key] = {t = now + 0.35, p = p or false}
    return p
end

local function muffle(mass, rule, vol, pitch, dsp)
    local v = vol / (1 + mass * rule.fall)
    local p = pitch * (1 - math.min(0.2, mass * 0.003))
    local d = mass > 8 and 14 or (dsp or 0)
    return v, p, d
end

if SERVER then
    local function emitOcc(name, pos, ent, chan, vol, lvl, flags, pitch, dsp, rule)
        local radius = lvl * 20
        local filter = wallFilter(ent)
        local entIndex = IsValid(ent) and ent:EntIndex() or 0
        for _, ply in player.Iterator() do
            local ear = ply:EyePos()
            if ear:DistToSqr(pos) <= radius * radius then
                local mass = hg.wallMass(pos, ear, filter)
                local rf
                if mass < rule.block then
                    local v, p, d = muffle(mass, rule, vol, pitch, dsp)
                    rf = RecipientFilter()
                    rf:AddPlayer(ply)
                    EmitSound(name, pos, entIndex, chan, v, lvl, flags, p, d, rf)
                else
                    local portal = hg.findPortal(pos, ear, filter)
                    if portal then
                        local pathLen = pos:Distance(portal) + portal:Distance(ear)
                        local v = vol * 0.8 * math.min(1, pos:Distance(ear) / math.max(pathLen, 1))
                        rf = RecipientFilter()
                        rf:AddPlayer(ply)
                        EmitSound(name, portal, 0, chan, v, lvl, flags, pitch * 0.95, 14, rf)
                    end
                end
            end
        end
    end

    local replaying = false

    hook.Add("EntityEmitSound", "loop_pba", function(data)
        if replaying then return end
        local kind = classify(data)
        if kind == "loud" then return end
        local ent = data.Entity
        local pos = data.Pos or (IsValid(ent) and ent:GetPos())
        if not pos then return end
        replaying = true
        emitOcc(data.OriginalSoundName, pos, ent, data.Channel or CHAN_AUTO, data.Volume or 1, data.SoundLevel or 75, data.Flags or 0, data.Pitch or 100, data.DSP or 0, rules[kind])
        replaying = false
        return false
    end)

    hook.Add("HG_PlayerFootstep", "loop_pba", function(ply, pos, foot, sound, volume, rf)
        if ply:IsWalking() or ply:Crouching() then return end
        if hg.GetCurrentCharacter(ply) ~= ply then return end
        local snd = ply.PlayerClassName == "furry" and ("zbattle/footstep/hardbarefoot" .. math.random(1, 5) .. ".ogg") or ("zcitysnd/" .. sound)
        if SoundDuration(snd) <= 0 or ply.PlayerClassName == "Gordon" then snd = sound end
        local pitch = changePitch and changePitch(math.random(95, 105)) or math.random(95, 105)
        emitOcc(snd, pos, ply, CHAN_AUTO, volume, 75, nil, pitch, 0, rules.quiet)
        return true
    end)

    local function initVoiceFx()
        if not (eightbit and eightbit.EnableEffect) then return end
        if hg.pbaVoiceFx then return end
        hg.pbaVoiceFx = true
        hg.voiceOcc = {}

        local origEnable = eightbit.EnableEffect
        local baseEff = {}
        local occOn = {}
        local mask = eightbit.EFF_MASKVOICE

        eightbit.EnableEffect = function(uid, eff)
            baseEff[uid] = eff or 0
            origEnable(uid, occOn[uid] and mask or baseEff[uid])
        end

        timer.Create("loop_pba_voice", 0.4, 0, function()
            for _, spk in player.Iterator() do
                local uid = spk:UserID()
                if not spk:IsSpeaking() then
                    hg.voiceOcc[uid] = 0
                    if occOn[uid] then
                        occOn[uid] = nil
                        origEnable(uid, baseEff[uid] or 0)
                    end
                    continue
                end
                local blocked, total = 0, 0
                local spos = spk:EyePos()
                for _, lis in player.Iterator() do
                    if lis ~= spk and lis:Alive() and lis:GetPos():DistToSqr(spk:GetPos()) < 9000000 then
                        total = total + 1
                        local lpos = lis:EyePos()
                        if hg.wallMass(spos, lpos) > 35 and not hg.findPortal(spos, lpos) then blocked = blocked + 1 end
                    end
                end
                local frac = total > 0 and blocked / total or 0
                hg.voiceOcc[uid] = frac
                local want = frac > 0.5
                if (occOn[uid] or false) ~= want then
                    occOn[uid] = want or nil
                    origEnable(uid, want and mask or (baseEff[uid] or 0))
                end
            end
        end)
    end

    hook.Add("InitPostEntity", "loop_pba_voicefx", initVoiceFx)
end

if CLIENT then
    local origPlay = sound.Play

    function sound.Play(name, pos, lvl, pitch, vol)
        local ply = LocalPlayer()
        if IsValid(ply) and isvector(pos) then
            lvl = lvl or 75
            local ear = ply:EyePos()
            if ear:DistToSqr(pos) <= (lvl * 20) ^ 2 then
                local kind = classify({SoundName = name, SoundLevel = lvl, Channel = CHAN_AUTO})
                if kind ~= "loud" then
                    local rule = rules[kind]
                    local mass = hg.wallMass(pos, ear, wallFilter())
                    if mass >= rule.block then
                        local portal = hg.findPortal(pos, ear, wallFilter())
                        if not portal then return end
                        return origPlay(name, portal, lvl, (pitch or 100) * 0.95, (vol or 1) * 0.6)
                    elseif mass >= 0.5 then
                        local v, p = muffle(mass, rule, vol or 1, pitch or 100, 0)
                        return origPlay(name, pos, lvl, p, v)
                    end
                end
            end
        end
        return origPlay(name, pos, lvl, pitch, vol)
    end

    hook.Add("EntityEmitSound", "loop_pba", function(data)
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local pos = data.Pos
        if not pos then return end
        local ent = data.Entity
        if IsValid(ent) and ent == ply then return end
        local lvl = data.SoundLevel or 75
        local ear = ply:EyePos()
        if ear:DistToSqr(pos) > (lvl * 20) ^ 2 then return end
        local kind = classify(data)
        if kind == "loud" then return end
        local rule = rules[kind]
        local mass = hg.wallMass(pos, ear, wallFilter(ent))
        if mass >= rule.block then
            local portal = hg.findPortal(pos, ear, wallFilter(ent))
            if not portal then return false end
            data.Pos = portal
            data.DSP = 14
            data.Volume = (data.Volume or 1) * 0.6
            return data
        end
        if mass < 0.5 then return end
        data.Volume, data.Pitch, data.DSP = muffle(mass, rule, data.Volume or 1, data.Pitch or 100, data.DSP)
        return data
    end)
end
