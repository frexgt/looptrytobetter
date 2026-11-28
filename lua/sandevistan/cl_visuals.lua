-- "addons\\loop\\lua\\sandevistan\\cl_visuals.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--[[
    SANDEVISTAN - client visuals / audio
    Credits: Cyberpunk: Edgerunners (CD Projekt Red / Studio Trigger).
    Palette, glitch-slice technique and the enter/exit transition sounds come from the
    BLACKWALL addon (materials/sandevistan/*.png and sound/sandevistan/*.wav are copies).

    Roles while the implant is on:
      * the USER      - (the main user, or a frozen player who switched their own implant on) light green grade, bloom, chromatic aberration, speed lines, vignette,
                        FOV kick, ghost afterimages, sparks, dynamic light, halos on frozen targets
      * everyone else - their screen is replaced by a frozen, glitching capture of the last frame
]]

if SERVER then return end

local S = SANDEVISTAN
if not S then return end

--------------------------------------------------------------------------------
-- Palette (BLACKWALL "Matrix green" colourway)
--------------------------------------------------------------------------------
local CYAN  = Color(48, 212, 62)     -- main green (name kept so the rest of the file still reads the same)
local GLOW  = Color(162, 255, 170)
local PALE  = Color(226, 255, 226)
local PINK  = Color(224, 255, 228)   -- accent / warning: bright pale green instead of red
local ABYSS = Color(8, 72, 8)

-- Tuning
local GHOST_INTERVAL = 0.12          -- seconds between afterimages (was 0.035)
local GHOST_LIFE     = 5             -- seconds a multicolour afterimage stays in the world
local CLASSIC_LIFE   = 0.6           -- classic afterimage life
local GHOST_HOLD     = 0.6           -- fraction of the life at full opacity before it fades out
local COLOR_CYCLE    = 3             -- seconds for the afterimage colour to run the whole palette

-- Afterimage palette while NOT in MAX cyberpsychosis (each ghost keeps the colour it was born with)
local GHOST_PALETTE = {
    Color(40, 170, 70),     -- green
    Color(85, 165, 205),    -- light blue
    Color(35, 60, 170),     -- dark blue
    Color(125, 60, 175),    -- purple
    Color(200, 85, 150),    -- pink
    Color(180, 35, 45),     -- red
    Color(205, 180, 50),    -- yellow
}

-- Afterimage palette at MAX cyberpsychosis
local GHOST_PALETTE_MAX = {
    Color(85, 165, 205),    -- light blue
    Color(35, 60, 170),     -- dark blue
    Color(200, 85, 150),    -- pink
    Color(210, 120, 40),    -- orange
    Color(180, 35, 45),     -- red
    Color(120, 205, 120),   -- light green
}

local cvVolume = CreateClientConVar("sandevistan_volume", "0.8", true, false, "Sandevistan sound volume", 0, 1)
local cvFx     = CreateClientConVar("sandevistan_fx", "1", true, false, "Enable Sandevistan screen effects", 0, 1)
-- 0 = classic afterimages (short, light green - the default), 1 = long-lasting multicolour afterimages
local cvGhostLong = CreateClientConVar("sandevistan_ghost_long", "0", true, false, "Afterimages last 5 seconds and cycle through colours", 0, 1)
-- Level of detail of the afterimage models: -1 = automatic (engine decides), 0 = best ... 8 = lowest polygon count
local cvGhostLod = CreateClientConVar("sandevistan_ghost_lod", "-1", true, false, "Afterimage model LOD (-1 = auto, 0 = highest quality, 8 = lowest)", -1, 8)

--------------------------------------------------------------------------------
-- Fonts / small helpers
--------------------------------------------------------------------------------
local function MakeFonts()
    local h = ScrH()
    surface.CreateFont("Sandevistan_Huge",  { font = "Bahnschrift", size = math.floor(h * 0.11),  weight = 800, extended = true })
    surface.CreateFont("Sandevistan_Big",   { font = "Bahnschrift", size = math.floor(h * 0.035), weight = 700, extended = true })
    surface.CreateFont("Sandevistan_Mid",   { font = "Bahnschrift", size = math.floor(h * 0.022), weight = 600, extended = true })
    surface.CreateFont("Sandevistan_Small", { font = "Bahnschrift", size = math.floor(h * 0.016), weight = 600, extended = true })
end
MakeFonts()
hook.Add("OnScreenSizeChanged", "Sandevistan_Fonts", MakeFonts)

-- Deterministic noise; never touches Lua's global random state.
local function noise(seed)
    local v = math.sin(seed * 12.9898 + 78.233) * 43758.5453
    return v - math.floor(v)
end

local mDot    = Material("sandevistan/point.png",  "smooth nocull ignorez")
local mHaze   = Material("sandevistan/haze.png",   "smooth nocull ignorez")
local mSquare = Material("sandevistan/square.png", "smooth nocull ignorez")
local mGlow   = Material("sprites/light_glow02_add")

local mBeam = CreateMaterial("sandevistan_beam_v1", "UnlitGeneric", {
    ["$basetexture"] = "color/white", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1",
    ["$additive"] = "1", ["$nocull"] = "1",
})

local function GlitchText(text, font, x, y, align, energy, alpha, seed)
    local off = 1 + 5 * energy * noise(seed)
    surface.SetFont(font)
    draw.SimpleText(text, font, x - off, y, Color(PINK.r, PINK.g, PINK.b, math.floor(alpha * 0.8)), align, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, x + off, y, Color(CYAN.r, CYAN.g, CYAN.b, math.floor(alpha * 0.8)), align, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, x, y, Color(226, 255, 226, math.floor(alpha)), align, TEXT_ALIGN_CENTER)
end

local function Poly(x, y, w, h, skew, c, a)
    draw.NoTexture()
    surface.SetDrawColor(c.r, c.g, c.b, math.floor(a))
    surface.DrawPoly({
        { x = x + skew, y = y },
        { x = x + w + skew, y = y },
        { x = x + w, y = y + h },
        { x = x, y = y + h },
    })
end

--------------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------------
local startT       = 0     -- SysTime the implant started
local duration     = 10
local cooldownDur  = 15
local cdStart      = 0     -- SysTime the local player's recharge started

local fade   = 0           -- 0..1, effect strength while LOCAL player is the user
local flash  = 0           -- activation / release flash
local punch  = 0           -- FOV kick

local bullets = {}         -- suspended bullets (visual)
local rings   = {}         -- shockwave rings
local ghosts  = {}         -- afterimages
local localCounter = false  -- the local player is a freed victim (second implant)

local frozenInfo = { ready = false, start = 0, released = false, relT = 0 }
local capturePending = false
local freezeWanted = false   -- time is stopped and the local player is a victim: the screen stays frozen

local lockAng = nil        -- aim lock for frozen local player

local subjectCount = 0
local haloPlayers, haloNPCs = {}, {}
local nextScan = 0

--------------------------------------------------------------------------------
-- Audio (BLACKWALL transition WAVs through BASS, like the original addon does)
--------------------------------------------------------------------------------
local currentChannel

local function PlayStinger(kind, volume)
    local path = "sound/sandevistan/" .. kind .. ".wav"
    volume = volume * cvVolume:GetFloat()

    if IsValid(currentChannel) then currentChannel:Stop() end
    currentChannel = nil

    if not file.Exists(path, "GAME") then
        surface.PlaySound(kind == "enter" and "ambient/energy/whiteflash.wav" or "ambient/energy/zap9.wav")
        return
    end

    sound.PlayFile(path, "noblock", function(channel)
        if not IsValid(channel) then return end
        channel:SetVolume(volume)
        channel:Play()
        currentChannel = channel
    end)
end

--------------------------------------------------------------------------------
-- Particles
--------------------------------------------------------------------------------
local emitter

local function Emitter()
    if not emitter then emitter = ParticleEmitter(vector_origin, false) end
    return emitter
end

local function Burst(pos, c, count, speed)
    local em = Emitter()
    for _ = 1, count do
        local p = em:Add("sprites/light_glow02_add", pos)
        if p then
            p:SetVelocity(VectorRand():GetNormalized() * math.Rand(speed * 0.35, speed))
            p:SetDieTime(math.Rand(0.4, 1.0))
            p:SetStartAlpha(255)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(4, 10))
            p:SetEndSize(0)
            p:SetColor(c.r, c.g, c.b)
            p:SetAirResistance(140)
            p:SetGravity(Vector(0, 0, -25))
        end
    end
end

local function AddRing(pos, c, life, maxRadius)
    rings[#rings + 1] = { pos = pos, born = RealTime(), life = life or 0.9, max = maxRadius or 1400, col = c }
end

--------------------------------------------------------------------------------
-- Ghost afterimages of the user
--------------------------------------------------------------------------------
-- Colour of a new afterimage: runs green > light blue > dark blue > purple > pink > red > yellow
-- from the moment the implant was switched on (loops). MAX cyberpsychosis has its own palette.
local function GhostColor(ply, fallback)
    if not IsValid(ply) then return fallback end

    local pal = ply:GetNWInt("sandevistan_psy", 0) >= 2 and GHOST_PALETTE_MAX or GHOST_PALETTE
    local n = #pal
    local pos = (((RealTime() - (ply.SandColorStart or 0)) / COLOR_CYCLE) % 1) * (n - 1)
    local i = math.floor(pos)
    local f = pos - i
    local a, b = pal[i + 1], pal[math.min(i + 2, n)]
    return Color(Lerp(f, a.r, b.r), Lerp(f, a.g, b.g), Lerp(f, a.b, b.b))
end

local function SpawnGhost(ply, c)
    local long = cvGhostLong:GetBool()
    if long then c = GhostColor(ply, c) end

    local g = ClientsideModel(ply:GetModel(), RENDERGROUP_TRANSLUCENT)
    if not IsValid(g) then return end

    g:SetPos(ply:GetPos())
    g:SetAngles(Angle(0, ply:EyeAngles().y, 0))
    g:SetModelScale(ply:GetModelScale() or 1, 0)
    g:SetSequence(ply:GetSequence())
    g:SetCycle(ply:GetCycle())

    -- drawn by hand (see Sandevistan_CL_Ghosts): soft body + hologram lines + glow
    g:SetNoDraw(true)

    for i = 0, ply:GetNumPoseParameters() - 1 do
        local name = ply:GetPoseParameterName(i)
        local mn, mx = ply:GetPoseParameterRange(i)
        g:SetPoseParameter(name, Lerp(ply:GetPoseParameter(name), mn, mx))
    end
    g:InvalidateBoneCache()
    g:SetLOD(math.Clamp(math.floor(cvGhostLod:GetInt()), -1, 8))

    ghosts[#ghosts + 1] = {
        ent = g, born = RealTime(), col = c, owner = ply,
        life = long and GHOST_LIFE or CLASSIC_LIFE, hold = long and GHOST_HOLD or 0, k = 1,
        center = ply:GetPos() + Vector(0, 0, 38 * (ply:GetModelScale() or 1)),
    }
end

--------------------------------------------------------------------------------
-- Network events
--------------------------------------------------------------------------------
local function OnActivate(ply)
    local lp = LocalPlayer()
    if ply == lp then startT = SysTime() end -- the bar shows THIS player's own implant
    flash, punch = 1, 1
    bullets = {}

    if IsValid(ply) then ply.SandColorStart = RealTime() end

    if IsValid(ply) then
        AddRing(ply:GetPos() + Vector(0, 0, 8), CYAN, 1.0, 1600)
        Burst(ply:GetPos() + Vector(0, 0, 40), CYAN, 36, 420)
    end

    if ply == lp then
        PlayStinger("enter", 0.55)
        for i = 1, 2 do SpawnGhost(lp, i % 2 == 0 and CYAN or PINK) end
    else
        PlayStinger("enter", 1.0)
        if IsValid(lp) and not localCounter then
            freezeWanted = true -- (the Think hook below captures it as soon as the player is alive)
            if lp:Alive() then
                capturePending = true
                frozenInfo.ready = false
                frozenInfo.released = false
                lockAng = nil
            end
        end
    end
end

local function OnRelease(ply)
    local lp = LocalPlayer()
    local mine = (ply == lp) or localCounter
    localCounter = false
    freezeWanted = false
    flash, punch = 0.7, -1
    bullets = {}

    if IsValid(ply) then
        AddRing(ply:GetPos() + Vector(0, 0, 8), PINK, 0.8, 1100)
        Burst(ply:GetPos() + Vector(0, 0, 40), PINK, 28, 360)
    end
    if mine then cdStart = SysTime() end

    -- the implant is off: every afterimage of that user goes at once
    for i = #ghosts, 1, -1 do
        if ghosts[i].owner == ply then
            if IsValid(ghosts[i].ent) then ghosts[i].ent:Remove() end
            table.remove(ghosts, i)
        end
    end

    PlayStinger("exit", mine and 0.55 or 1.0)

    capturePending = false
    if frozenInfo.ready then
        frozenInfo.released = true
        frozenInfo.relT = RealTime()
    end
    lockAng = nil
end

net.Receive("Sandevistan_State", function()
    local ply   = net.ReadEntity()
    local state = net.ReadBool()
    local dur   = net.ReadFloat()
    local cd    = net.ReadFloat()

    if ply == LocalPlayer() then duration, cooldownDur = dur, cd end

    if state then OnActivate(ply) else OnRelease(ply) end
end)

-- A player's own implant switched on or off while the time stop goes on (state), or it ended
-- together with the time stop (stopped = false).
net.Receive("Sandevistan_Counter", function()
    local ply     = net.ReadEntity()
    local state   = net.ReadBool()
    local stopped = net.ReadBool()   -- time is still stopped after this
    local dur     = net.ReadFloat()
    local cd      = net.ReadFloat()
    local lp      = LocalPlayer()

    if IsValid(ply) then
        if state then
            AddRing(ply:GetPos() + Vector(0, 0, 8), CYAN, 0.8, 900)
            Burst(ply:GetPos() + Vector(0, 0, 40), CYAN, 24, 320)
        else
            Burst(ply:GetPos() + Vector(0, 0, 40), PINK, 18, 280)
        end
    end

    if ply ~= lp then return end

    duration, cooldownDur = dur, cd

    if state then
        localCounter = true
        freezeWanted = false
        lp.SandColorStart = RealTime()
        startT = SysTime()
        flash, punch = 1, 1
        PlayStinger("enter", 0.55)
        for i = 1, 2 do SpawnGhost(lp, i % 2 == 0 and CYAN or PINK) end

        -- the frozen screen lets go (it fades out and shows LINK RESTORED)
        capturePending = false
        if frozenInfo.ready and not frozenInfo.released then
            frozenInfo.released = true
            frozenInfo.relT = RealTime()
        end
        lockAng = nil
    else
        localCounter = false
        cdStart = SysTime()
        freezeWanted = stopped

        if stopped then
            -- switched their own implant off while time is still stopped: frozen again
            flash, punch = 0.7, -1
            PlayStinger("exit", 0.55)
            capturePending = true
            frozenInfo.ready = false
            frozenInfo.released = false
            lockAng = nil
        end
    end
end)

net.Receive("Sandevistan_Bullet", function()
    local isUser = net.ReadBool()
    local src    = net.ReadVector()
    local n      = net.ReadUInt(6)

    for _ = 1, n do
        local hit = net.ReadVector()
        local dir = hit - src
        local dist = dir:Length()
        if dist < 1 then
            dir, dist = Vector(1, 0, 0), 1
        else
            dir = dir / dist
        end

        local off = math.min(dist, 60 + math.Rand(0, 220))
        bullets[#bullets + 1] = {
            src = src, dir = dir, hit = hit, pos = src + dir * off,
            user = isUser, born = RealTime(), seed = math.Rand(0, 100),
        }
        Burst(src + dir * 20, isUser and CYAN or PINK, 1, 60)
    end

    while #bullets > 300 do table.remove(bullets, 1) end
end)

--------------------------------------------------------------------------------
-- Think: fades, ghosts, sparks, light, target scan
--------------------------------------------------------------------------------
hook.Add("Think", "Sandevistan_CL_Think", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local lpIsUser = S.IsUser(lp)
    local dt = RealFrameTime()
    local now = RealTime()

    fade  = math.Approach(fade, lpIsUser and 1 or 0, dt * (lpIsUser and 5 or 3))
    flash = math.max(0, flash - dt * 2.2)
    punch = math.Approach(punch, 0, dt * 3)

    -- effects around every user (the main one and any freed victim)
    for _, user in ipairs(S.GetUsers()) do
    if IsValid(user) and user:Alive() then
        local speed = user:GetVelocity():Length()

        -- afterimages (alternating green / pale green)
        if now > (user.SandNextGhost or 0) and speed > 40 then
            SpawnGhost(user, (math.floor(now * 12) % 2 == 0) and CYAN or PINK)
            user.SandNextGhost = now + GHOST_INTERVAL
        end

        -- sparks around the body
        if now > (user.SandNextSpark or 0) then
            user.SandNextSpark = now + 0.03
            local em = Emitter()
            for _ = 1, 2 do
                local p = em:Add("sprites/light_glow02_add", user:GetPos() + Vector(math.Rand(-14, 14), math.Rand(-14, 14), math.Rand(4, 70)))
                if p then
                    p:SetVelocity(VectorRand() * 30 + Vector(0, 0, 25))
                    p:SetDieTime(math.Rand(0.35, 0.7))
                    p:SetStartAlpha(220)
                    p:SetEndAlpha(0)
                    p:SetStartSize(math.Rand(2, 5))
                    p:SetEndSize(0)
                    local c = math.random() > 0.25 and CYAN or PINK
                    p:SetColor(c.r, c.g, c.b)
                end
            end
        end

        -- glow around the user, visible to everybody
        local dl = DynamicLight(user:EntIndex() + 4096)
        if dl then
            dl.pos = user:GetPos() + Vector(0, 0, 40)
            dl.r, dl.g, dl.b = CYAN.r, CYAN.g, CYAN.b
            dl.brightness = 3
            dl.decay = 1000
            dl.size = 320
            dl.dietime = CurTime() + 0.1
        end
    end
    end

    -- fade ghosts out (all of them vanish as soon as nobody is using the implant)
    local anyActive = S.IsActive()
    for i = #ghosts, 1, -1 do
        local g = ghosts[i]
        local t = (now - g.born) / g.life
        if t >= 1 or not IsValid(g.ent) or not anyActive then
            if IsValid(g.ent) then g.ent:Remove() end
            table.remove(ghosts, i)
        else
            -- hold at full strength (long ones only), then fade out
            g.k = t <= g.hold and 1 or (1 - (t - g.hold) / (1 - g.hold))
        end
    end

    -- scan frozen subjects (halos + HUD counter) a couple of times per second
    if S.IsActive() and now > nextScan then
        nextScan = now + 0.4
        haloPlayers, haloNPCs = {}, {}
        local origin = lp:GetPos()
        for _, e in ipairs(ents.GetAll()) do
            if IsValid(e) and not S.IsUser(e) and origin:DistToSqr(e:GetPos()) < 4000 * 4000 then
                if e:IsPlayer() and e:Alive() then
                    haloPlayers[#haloPlayers + 1] = e
                elseif e:IsNPC() or (e.IsNextBot and e:IsNextBot()) then
                    haloNPCs[#haloNPCs + 1] = e
                end
            end
        end
        subjectCount = #haloPlayers + #haloNPCs
    end
end)

--------------------------------------------------------------------------------
-- Predicted bullets: the server holds every shot while the implant is on, so the client must not
-- play its own copy either (that copy is what made water ripple, tracers and impacts appear
-- at once). Once the implant is off the released bullets create their effects normally.
--------------------------------------------------------------------------------
hook.Add("EntityFireBullets", "Sandevistan_CL_HoldPredicted", function(ent, data)
    if S.IsActive() then return false end
end)

-- Same for sounds: the server holds every sound and replays it when the implant turns off, so the
-- client must not play its own (predicted) copy now. The implant's own stingers are not entity
-- sounds (sound.PlayFile / surface.PlaySound), so they are not affected.
hook.Add("EntityEmitSound", "Sandevistan_CL_HoldSounds", function(t)
    if not S.IsActive() then return end
    if IsFirstTimePredicted() == false then return false end

    -- The shooter's own weapon sounds are made here, not by the server (prediction): silence them
    -- and tell the server, which replays them once the implant turns off.
    local lp, ent = LocalPlayer(), t.Entity
    local name = t.OriginalSoundName or t.SoundName
    local flags = t.Flags or 0

    if IsValid(lp) and IsValid(ent) and (ent == lp or ent:GetOwner() == lp)
        and isstring(name) and name ~= "" and #name <= 160
        and bit.band(flags, bit.bor(SND_STOP, SND_CHANGE_VOL, SND_CHANGE_PITCH)) == 0 then

        net.Start("Sandevistan_Sound")
            net.WriteEntity(ent)
            net.WriteString(name)
            net.WriteUInt(math.Clamp(math.floor(t.SoundLevel or 75), 0, 511), 9)
            net.WriteUInt(math.Clamp(math.floor(t.Pitch or 100), 0, 255), 9)
            net.WriteFloat(t.Volume or 1)
            net.WriteInt(math.Clamp(math.floor(t.Channel or 0), -128, 127), 8)
            net.WriteUInt(math.Clamp(math.floor(flags), 0, 65535), 16)
            net.WriteUInt(math.Clamp(math.floor(t.DSP or 0), 0, 255), 8)
        net.SendToServer()
    end

    return false
end, HOOK_HIGH)

--------------------------------------------------------------------------------
-- Frozen player: aim lock + screen capture + glitch overlay
--------------------------------------------------------------------------------
hook.Add("CreateMove", "Sandevistan_CL_Lock", function(cmd)
    local lp = LocalPlayer()
    if not IsValid(lp) or not S.IsFrozenPlayer(lp) then
        lockAng = nil
        return
    end

    if not lockAng then lockAng = cmd:GetViewAngles() end

    cmd:SetViewAngles(lockAng)
    cmd:SetMouseX(0)
    cmd:SetMouseY(0)
    cmd:SetForwardMove(0)
    cmd:SetSideMove(0)
    cmd:SetUpMove(0)
    cmd:RemoveKey(IN_JUMP)
end)

local frozenMats = {}

local function GetFrozenRT()
    local w, h = ScrW(), ScrH()
    local name = "sandevistan_freeze_" .. w .. "x" .. h
    local rt = GetRenderTarget(name, w, h)
    if not frozenMats[name] then
        frozenMats[name] = CreateMaterial(name .. "_mat", "UnlitGeneric", {
            ["$basetexture"] = rt:GetName(), ["$translucent"] = "1",
            ["$vertexalpha"] = "1", ["$vertexcolor"] = "1", ["$ignorez"] = "1", ["$nolod"] = "1",
        })
    end
    return rt, frozenMats[name]
end

-- The victim's screen stays frozen for the whole time stop: if the capture was missed (dead or
-- spawning when it started) or dropped (died and respawned), it is taken again.
hook.Add("Think", "Sandevistan_CL_FreezeKeep", function()
    if not freezeWanted then return end
    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() or localCounter then return end
    if not frozenInfo.ready and not capturePending then
        capturePending = true
        frozenInfo.released = false
    end
end)

hook.Add("PostRender", "Sandevistan_CL_Capture", function()
    if not capturePending then return end
    capturePending = false

    local rt = GetFrozenRT()
    render.CopyRenderTargetToTexture(rt)

    frozenInfo.ready = true
    frozenInfo.released = false
    frozenInfo.start = RealTime()
end)

local function DrawFrozen()
    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() then
        frozenInfo.ready = false
        return
    end

    local now = RealTime()
    local w, h = ScrW(), ScrH()
    local _, mat = GetFrozenRT()
    local age = now - frozenInfo.start

    local alpha, energy
    if frozenInfo.released then
        local r = (now - frozenInfo.relT) / 0.55
        if r >= 1 then
            frozenInfo.ready = false
            return
        end
        alpha, energy = 1 - r, 0.6 + 0.4 * (1 - r)
    else
        alpha = 1
        energy = math.max(0.2, 1 - age / 0.8) -- violent at first, then a low ambient glitch
    end

    local frame = math.floor(now * 24)

    -- the captured frame itself
    surface.SetMaterial(mat)
    surface.SetDrawColor(255, 255, 255, math.floor(255 * alpha))
    surface.DrawTexturedRect(0, 0, w, h)

    -- cold abyss tint
    surface.SetDrawColor(ABYSS.r, ABYSS.g, ABYSS.b, math.floor(35 * alpha))
    surface.DrawRect(0, 0, w, h)

    -- RGB split
    local k = 2 + 6 * energy
    surface.SetMaterial(mat)
    surface.SetDrawColor(150, 255, 160, math.floor(40 * alpha))
    surface.DrawTexturedRect(-k, 0, w, h)
    surface.SetDrawColor(30, 200, 50, math.floor(40 * alpha))
    surface.DrawTexturedRect(k, 0, w, h)

    -- shifted horizontal slices (BLACKWALL transition technique)
    for i = 1, math.floor(5 + 14 * energy) do
        local seed = frame * 51.73 + i * 31.47
        local y = math.floor(noise(seed) * h)
        local size = math.floor((2 + noise(seed + 9) * 40) * (0.35 + energy))
        local shift = (noise(seed + 4) - 0.5) * w * 0.18 * energy
        render.SetScissorRect(0, y, w, math.min(h, y + size), true)
        surface.SetDrawColor(255, 255, 255, math.floor((0.35 + noise(seed + 6) * 0.6) * 255 * alpha))
        surface.DrawTexturedRect(shift, 0, w, h)
    end
    render.SetScissorRect(0, 0, 0, 0, false)

    -- fault bars
    for i = 1, 30 do
        local seed = frame * 73.89 + i * 13.711
        local x = math.floor(noise(seed + 5) * w)
        local y = math.floor(noise(seed + 17) * h)
        local bw = math.floor(w * (0.04 + noise(seed + 3) * 0.45) * (0.4 + energy * 0.6))
        local bh = math.max(1, math.floor(1 + noise(seed + 27) * (3 + 22 * energy)))
        local op = (20 + 100 * noise(seed + 39)) * energy * alpha
        if noise(seed + 2) > 0.85 then
            surface.SetDrawColor(PINK.r, PINK.g, PINK.b, math.floor(op * 0.6))
        elseif noise(seed + 8) > 0.43 then
            surface.SetDrawColor(CYAN.r, CYAN.g, CYAN.b, math.floor(op))
        else
            surface.SetDrawColor(4, 28, 6, math.floor(op))
        end
        surface.DrawRect(x, y, bw, bh)
    end

    -- scanlines
    surface.SetDrawColor(0, 18, 2, math.floor(45 * alpha))
    for y = (frame % 3), h, 3 do
        surface.DrawRect(0, y, w, 1)
    end

    -- vignette
    local step = math.max(2, math.floor(h * 0.012))
    for i = 0, 13 do
        local a = 110 * ((1 - i / 14) ^ 2) * alpha
        surface.SetDrawColor(2, 16, 3, math.floor(a))
        surface.DrawOutlinedRect(i * step, i * step, w - 2 * i * step, h - 2 * i * step, step)
    end

    -- corner brackets
    local m, L = math.floor(h * 0.04), math.floor(h * 0.05)
    surface.SetDrawColor(CYAN.r, CYAN.g, CYAN.b, math.floor(210 * alpha))
    for _, c in ipairs({ { m, m, 1, 1 }, { w - m, m, -1, 1 }, { m, h - m, 1, -1 }, { w - m, h - m, -1, -1 } }) do
        surface.DrawRect(c[3] > 0 and c[1] or c[1] - L, c[2] - (c[4] < 0 and 2 or 0), L, 2)
        surface.DrawRect(c[1] - (c[3] < 0 and 2 or 0), c[4] > 0 and c[2] or c[2] - L, 2, L)
    end

end

hook.Add("DrawOverlay", "Sandevistan_CL_Frozen", function()
    if frozenInfo.ready then DrawFrozen() end
end)

--------------------------------------------------------------------------------
-- User: world-space effects (rings, suspended bullets), halos, FOV
--------------------------------------------------------------------------------
local function Circle(center, u, v, r, c, ignoreZ)
    local prev = center + u * r
    for i = 1, 40 do
        local t = i / 40 * math.pi * 2
        local p = center + u * (math.cos(t) * r) + v * (math.sin(t) * r)
        render.DrawLine(prev, p, c, ignoreZ)
        prev = p
    end
end

--------------------------------------------------------------------------------
-- Afterimages (short green and long multicolour): soft translucent body, hologram scan lines on top, a glow behind
--------------------------------------------------------------------------------
local mWhite = Material("models/debug/debugwhite")
local mWire  = Material("models/wireframe")
local wireOk = mWire and not mWire:IsError()

hook.Add("PostDrawTranslucentRenderables", "Sandevistan_CL_Ghosts", function(depth, skybox, skybox3d)
    if skybox or skybox3d or #ghosts == 0 then return end

    local lod = math.Clamp(math.floor(cvGhostLod:GetInt()), -1, 8) -- read live, so the slider applies to existing ghosts

    for _, g in ipairs(ghosts) do
        local e = g.ent
        if IsValid(e) and g.k > 0.01 then
            e:SetLOD(lod)
            local c, k = g.col, g.k * g.k
            local r, gr, b = c.r / 255, c.g / 255, c.b / 255

            render.SuppressEngineLighting(true)

            -- body: dim, see-through
            render.MaterialOverride(mWhite)
            render.SetColorModulation(r * 0.8, gr * 0.8, b * 0.8)
            render.SetBlend(0.20 * k)
            e:DrawModel()

            -- lines: brighter tint of the same colour, so the shape reads as a hologram
            if wireOk then
                render.MaterialOverride(mWire)
                render.SetColorModulation(math.min(1, r * 1.3 + 0.1), math.min(1, gr * 1.3 + 0.1), math.min(1, b * 1.3 + 0.1))
                render.SetBlend(0.55 * k)
                e:DrawModel()
            end

            render.MaterialOverride(nil)
            render.SetColorModulation(1, 1, 1)
            render.SetBlend(1)
            render.SuppressEngineLighting(false)

            -- soft glow (the bloom look)
            render.SetMaterial(mGlow)
            render.DrawSprite(g.center, 110, 150, Color(c.r, c.g, c.b, math.floor(55 * k)))
        end
    end
end)

hook.Add("PostDrawTranslucentRenderables", "Sandevistan_CL_World", function(depth, skybox, skybox3d)
    if skybox or skybox3d then return end

    local now = RealTime()

    -- shockwave rings
    for i = #rings, 1, -1 do
        local r = rings[i]
        local t = (now - r.born) / r.life
        if t >= 1 then
            table.remove(rings, i)
        else
            local radius = r.max * (1 - (1 - t) ^ 3)
            local a = math.floor(200 * (1 - t))
            local c = Color(r.col.r, r.col.g, r.col.b, a)
            Circle(r.pos, Vector(1, 0, 0), Vector(0, 1, 0), radius, c, true)
            Circle(r.pos, Vector(1, 0, 0), Vector(0, 1, 0), radius * 0.92, Color(PALE.r, PALE.g, PALE.b, math.floor(a * 0.6)), true)
            Circle(r.pos, Vector(1, 0, 0), Vector(0, 0, 1), radius * 0.8, c, true)
            Circle(r.pos, Vector(0, 1, 0), Vector(0, 0, 1), radius * 0.8, c, true)
        end
    end

    -- suspended bullets
    if #bullets > 0 then
        local eye = EyePos()
        for _, b in ipairs(bullets) do
            local c = b.user and CYAN or PINK
            local pulse = 0.5 + 0.5 * math.sin(now * 9 + b.seed)

            -- predicted path (faint) and impact marker
            render.SetMaterial(mBeam)
            render.DrawBeam(b.pos, b.hit, 0.35, 0, 1, Color(c.r, c.g, c.b, 40))

            -- the bullet itself: hot streak
            render.DrawBeam(b.pos - b.dir * 38, b.pos + b.dir * 5, 1.8, 0, 1, Color(c.r, c.g, c.b, 255))
            render.DrawBeam(b.pos - b.dir * 16, b.pos + b.dir * 4, 0.8, 0, 1, Color(255, 255, 255, 255))

            render.SetMaterial(mGlow)
            local gs = 14 + pulse * 8
            render.DrawSprite(b.pos, gs, gs, Color(c.r, c.g, c.b, 255))
            render.SetMaterial(mDot)
            render.DrawSprite(b.pos, 6, 6, Color(255, 255, 255, 255))

            local toEye = eye - b.hit
            if toEye:LengthSqr() > 1 then
                toEye:Normalize()
                render.SetMaterial(mSquare)
                render.DrawQuadEasy(b.hit, toEye, 7 + pulse * 3, 7 + pulse * 3, Color(c.r, c.g, c.b, 220), (now * 90) % 360)
            end
        end
    end
end)


hook.Add("CalcView", "Sandevistan_CL_FOV", function(ply, origin, angles, fov)
    if ply ~= LocalPlayer() or not cvFx:GetBool() then return end
    if fade <= 0.001 and math.abs(punch) <= 0.001 then return end

    return { origin = origin, angles = angles, fov = fov + 14 * fade + 20 * punch }
end)

--------------------------------------------------------------------------------
-- User: screen-space effects
--------------------------------------------------------------------------------
local caR, caB

local function ChromaticAberration(amount, alpha)
    if not caR then
        local name = render.GetScreenEffectTexture():GetName()
        caR = CreateMaterial("sandevistan_ca_r_v2", "UnlitGeneric", {
            ["$basetexture"] = name, ["$additive"] = "1", ["$color2"] = "[0.55 1 0.6]", ["$ignorez"] = "1", ["$nolod"] = "1",
        })
        caB = CreateMaterial("sandevistan_ca_b_v2", "UnlitGeneric", {
            ["$basetexture"] = name, ["$additive"] = "1", ["$color2"] = "[0.1 0.8 0.2]", ["$ignorez"] = "1", ["$nolod"] = "1",
        })
    end

    render.UpdateScreenEffectTexture()
    caR:SetFloat("$alpha", alpha)
    caB:SetFloat("$alpha", alpha)

    render.SetMaterial(caR)
    render.DrawScreenQuadEx(-amount, 0, ScrW(), ScrH())
    render.SetMaterial(caB)
    render.DrawScreenQuadEx(amount, 0, ScrW(), ScrH())
end

local function Remaining()
    if duration <= 0 then return math.huge end
    return math.max(0, duration - (SysTime() - startT))
end

-- FIX (permanent green tint): DrawColorModify writes its values into the ONE shared "pp/colour"
-- material and never puts them back. Whatever we left in there (green add, desaturation...) was
-- inherited by every other effect that sets only some of the keys (Z-City pain / consciousness
-- effects do), so the screen stayed slightly green after a single use. We now put the material
-- back to neutral right after each of our own DrawColorModify calls.
local matColour
local NEUTRAL_COLOUR = {
    ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
    ["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1,
    ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
}

function S.ResetColourModify()
    matColour = matColour or Material("pp/colour")
    for k, v in pairs(NEUTRAL_COLOUR) do matColour:SetFloat(k, v) end
end

hook.Add("RenderScreenspaceEffects", "Sandevistan_CL_Screen", function()
    if not cvFx:GetBool() then return end

    local lp = LocalPlayer()
    if not S.IsUser(lp) or fade <= 0.01 then return end

    local a = fade
    local warn = Remaining() < 3

    DrawColorModify({
        ["$pp_colour_addr"]       = -0.005 * a,
        ["$pp_colour_addg"]       = 0.025 * a,
        ["$pp_colour_addb"]       = -0.005 * a,
        ["$pp_colour_brightness"] = -0.015 * a,
        ["$pp_colour_contrast"]   = 1 + 0.12 * a,
        ["$pp_colour_colour"]     = 1 - 0.20 * a,
        ["$pp_colour_mulr"]       = 0,
        ["$pp_colour_mulg"]       = 0,
        ["$pp_colour_mulb"]       = 0,
    })
    S.ResetColourModify()

    DrawBloom(0.45, 1.2 * a, 7, 7, 2, 1, 0.55, 0.9, 1)
    DrawMotionBlur(0.35, 0.22 * a, 0.012)
    ChromaticAberration(1.5 + 3 * math.abs(punch) + (warn and 2 or 0), 0.18 * a)

    -- last seconds: the cyberpsychosis bleed
    if warn then
        local pulse = (math.sin(SysTime() * 12) + 1) * 0.5
        DrawSharpen(0.8 * a, 0.8)
        DrawColorModify({
            ["$pp_colour_addr"]       = 0,
            ["$pp_colour_addg"]       = 0.08 * pulse,
            ["$pp_colour_addb"]       = 0,
            ["$pp_colour_brightness"] = 0,
            ["$pp_colour_contrast"]   = 1,
            ["$pp_colour_colour"]     = 1,
            ["$pp_colour_mulr"]       = 0,
            ["$pp_colour_mulg"]       = 0,
            ["$pp_colour_mulb"]       = 0,
        })
        S.ResetColourModify()
    end
end)

--------------------------------------------------------------------------------
-- User: HUD
--------------------------------------------------------------------------------
local function DrawSpeedLines(a, warn)
    local w, h = ScrW(), ScrH()
    local cx, cy = w / 2, h / 2
    local frame = math.floor(RealTime() * 30)
    local c = warn and PINK or GLOW

    for i = 1, 48 do
        local seed = frame * 3.17 + i * 17.3
        local ang = noise(seed) * math.pi * 2
        local r1 = h * (0.38 + noise(seed + 2) * 0.25)
        local r2 = r1 + h * (0.10 + noise(seed + 5) * 0.35)
        local ca, sa = math.cos(ang), math.sin(ang)
        surface.SetDrawColor(c.r, c.g, c.b, math.floor((20 + noise(seed + 7) * 70) * a))
        surface.DrawLine(cx + ca * r1 * 1.5, cy + sa * r1, cx + ca * r2 * 1.5, cy + sa * r2)
    end
end

local function DrawVignette(a, warn)
    local w, h = ScrW(), ScrH()
    local c = warn and PINK or ABYSS
    local step = math.max(2, math.floor(h * 0.014))
    local base = warn and (40 + 40 * (0.5 + 0.5 * math.sin(SysTime() * 12))) or 70

    for i = 0, 13 do
        surface.SetDrawColor(c.r, c.g, c.b, math.floor(base * ((1 - i / 14) ^ 2) * a))
        surface.DrawOutlinedRect(i * step, i * step, w - 2 * i * step, h - 2 * i * step, step)
    end
end

local function DrawBar(label, frac, c, rightText, subText)
    local w, h = ScrW(), ScrH()
    local bw, bh = w * 0.30, h * 0.018
    local x, y = w / 2 - bw / 2, h * 0.885
    local skew = bh * 1.2
    frac = math.Clamp(frac, 0, 1)

    Poly(x - 4, y - 4, bw + 8, bh + 8, skew, Color(0, 0, 0), 170)
    Poly(x - 4, y - 4, bw + 8, 2, skew, c, 255)
    Poly(x, y, bw, bh, skew, Color(c.r * 0.15, c.g * 0.15, c.b * 0.15), 255)
    if frac > 0.002 then Poly(x, y, bw * frac, bh, skew, c, 255) end

    -- notches
    surface.SetDrawColor(0, 0, 0, 160)
    for i = 1, 19 do
        surface.DrawRect(x + bw * i / 20 + skew * 0.5, y, 1, bh)
    end

    draw.SimpleText(label, "Sandevistan_Mid", x, y - 6, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    draw.SimpleText(rightText, "Sandevistan_Mid", x + bw + skew, y - 6, PALE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
    if subText then
        draw.SimpleText(subText, "Sandevistan_Small", w / 2, y + bh + 12, Color(PALE.r, PALE.g, PALE.b, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end
end

hook.Add("HUDPaint", "Sandevistan_CL_HUD", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local isUser = S.IsUser(lp)
    local w, h = ScrW(), ScrH()

    if cvFx:GetBool() and flash > 0.01 and (isUser or not frozenInfo.ready) then
        surface.SetDrawColor(PALE.r, PALE.g, PALE.b, math.floor(110 * flash))
        surface.DrawRect(0, 0, w, h)
    end

    if isUser and fade > 0.01 then
        local remaining = Remaining()
        local warn = remaining < 3

        if cvFx:GetBool() then
            DrawVignette(fade, warn)
            DrawSpeedLines(fade, warn)
        end

    end
end)

--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- Spawn menu > Utilities > Sandevistan
--------------------------------------------------------------------------------
