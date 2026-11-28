-- "addons\\loop\\lua\\sandevistan\\cl_psyfx.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--[[
    SANDEVISTAN - Cyberpsychosis client effects

    WEAK Cyberpsychosis (stage 1): about once a minute you hear a single Z-City footstep in ONE ear -
    the left or the right at random - with nobody there. The first one comes 15-60 s after the stage
    starts, then every 45-75 s. The step matches the surface you are standing on and uses Z-City's own
    footstep sounds (zcitysnd/player/footsteps/...), falling back to the base-game ones.

    Revive surge: when the server says a MAX cyberpsycho just woke up (Sandevistan_Revive) the screen
    gets a slight bloom that fades over one second. (The electric sound is played by the server.)

    Dying glitch: when the kill clock of a MAX cyberpsycho runs out the server drops them into a
    collapse (sandevistan_dying) and this file takes over their screen: constant glitch - shifted
    slices, displaced blocks, RGB split, bars, scanlines, signal-drop flickers - together with
    glitch sounds (sound/sandevistan/psychoglitch.wav, random pitch and ear). Both get heavier
    the closer the end is (sandevistan_dying_k, 0..1) and the screen fades out in the last moment.

    Client ConVars:  sandevistan_footsteps (1) on/off      sandevistan_footsteps_volume (0.6)
                     sandevistan_revive_bloom (1) on/off
                     sandevistan_psy_glitch (1) on/off     sandevistan_psy_glitch_volume (0.8)
]]

local S = SANDEVISTAN
if not S then return end

local cvSteps  = CreateClientConVar("sandevistan_footsteps", "1", true, false, "Phantom footsteps in one ear during weak Cyberpsychosis", 0, 1)
local cvStepV  = CreateClientConVar("sandevistan_footsteps_volume", "0.6", true, false, "Volume of the phantom footsteps", 0, 1)
local cvBloom  = CreateClientConVar("sandevistan_revive_bloom", "1", true, false, "Screen bloom when a cyberpsycho wakes up", 0, 1)

--------------------------------------------------------------------------------
-- Phantom footsteps
--------------------------------------------------------------------------------
-- surface -> { name, how many numbered variants the base game has }
local SURFACES = {
    concrete = 4, dirt = 4, grass = 4, gravel = 4, tile = 5, wood = 4, metal = 4, snow = 6, sand = 4, mud = 4,
}

local MAT_TO_SURFACE = {}
local function mapMat(name, surface)
    local m = _G[name]
    if m then MAT_TO_SURFACE[m] = surface end
end
mapMat("MAT_CONCRETE", "concrete"); mapMat("MAT_DIRT", "dirt");   mapMat("MAT_GRASS", "grass")
mapMat("MAT_TILE", "tile");         mapMat("MAT_WOOD", "wood");   mapMat("MAT_METAL", "metal")
mapMat("MAT_SAND", "sand");         mapMat("MAT_SNOW", "snow");   mapMat("MAT_SLOSH", "mud")
mapMat("MAT_GRATE", "metal");       mapMat("MAT_VENT", "metal");  mapMat("MAT_COMPUTER", "metal")

local function surfaceUnderfoot(lp)
    local pos = lp:GetPos()
    local tr = util.TraceLine({ start = pos + Vector(0, 0, 8), endpos = pos - Vector(0, 0, 32), filter = lp, mask = MASK_SOLID })
    return MAT_TO_SURFACE[tr.MatType] or "concrete"
end

-- Z-City's own footstep first, the base-game one if that file is not installed
local function pickStepFile(surface)
    local n = math.random(SURFACES[surface] or 4)
    local candidates = {
        "sound/zcitysnd/player/footsteps/" .. surface .. n .. ".wav",
        "sound/player/footsteps/" .. surface .. n .. ".wav",
        "sound/player/footsteps/concrete" .. math.random(4) .. ".wav",
    }
    for _, path in ipairs(candidates) do
        if file.Exists(path, "GAME") then return path end
    end
end

local function playPhantomStep()
    local lp = LocalPlayer()
    local path = pickStepFile(surfaceUnderfoot(lp))
    if not path then return end

    local pan = math.random(2) == 1 and -1 or 1 -- left ear or right ear, never both
    -- a plain 2D channel (no "3d"), so the pan is honoured
    sound.PlayFile(path, "noplay", function(ch)
        if not IsValid(ch) then return end
        ch:SetPan(pan)
        ch:SetVolume(cvStepV:GetFloat())
        ch:Play()
    end)
end

local weakActive, nextStep = false, 0

local function planNext(first)
    nextStep = CurTime() + (first and math.Rand(15, 60) or math.Rand(45, 75))
end

hook.Add("Think", "Sandevistan_PhantomSteps", function()
    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() or not cvSteps:GetBool() or lp:GetNWInt("sandevistan_psy", 0) ~= 1 then
        weakActive = false
        return
    end

    if not weakActive then
        weakActive = true
        planNext(true)
        return
    end

    if CurTime() >= nextStep then
        planNext(false)
        playPhantomStep()
    end
end)

--------------------------------------------------------------------------------
-- Revive bloom
--------------------------------------------------------------------------------
local BLOOM_TIME = 1
local reviveT

net.Receive("Sandevistan_Revive", function()
    reviveT = CurTime()
end)

hook.Add("RenderScreenspaceEffects", "Sandevistan_ReviveBloom", function()
    if not reviveT or not cvBloom:GetBool() then return end

    local f = 1 - (CurTime() - reviveT) / BLOOM_TIME -- 1 -> 0 over a second
    if f <= 0 then reviveT = nil return end

    -- slight: it peaks at once and fades out, cool white-blue like the sparks
    DrawBloom(0.4, 2.2 * f * f, 7, 7, 2, 1, 0.75, 0.9, 1)
end)

--------------------------------------------------------------------------------
-- Dying glitch (screen + sounds)
--------------------------------------------------------------------------------
local cvGlitch  = CreateClientConVar("sandevistan_psy_glitch", "1", true, false, "Screen glitches and glitch sounds while a cyberpsycho is dying", 0, 1)
local cvGlitchV = CreateClientConVar("sandevistan_psy_glitch_volume", "0.8", true, false, "Volume of the dying glitch sounds", 0, 1)

local GLITCH_SOUND = "sound/sandevistan/psychoglitch.wav"
local MAX_CHANNELS = 6

local dyK        = 0      -- smoothed progress of the collapse, 0..1
local dySpike    = 0      -- 0..1, jumps with every glitch sound and fades
local dyActive   = false
local dyNext     = 0      -- RealTime of the next glitch sound
local dyChannels = {}
local warnedFile = false

-- deterministic noise, never touches Lua's random state
local function noise(seed)
    local v = math.sin(seed * 12.9898 + 78.233) * 43758.5453
    return v - math.floor(v)
end

local function isDying()
    local lp = LocalPlayer()
    return IsValid(lp) and lp:Alive() and lp:GetNWBool("sandevistan_dying", false)
end

local function stopGlitchSounds()
    for _, ch in ipairs(dyChannels) do
        if IsValid(ch) then ch:Stop() end
    end
    dyChannels = {}
end

local function playGlitchSound(k)
    if not file.Exists(GLITCH_SOUND, "GAME") then
        if not warnedFile then
            warnedFile = true
            MsgC(Color(255, 150, 60), "[Sandevistan] " .. GLITCH_SOUND .. " is missing: the dying glitch has no sound.\n")
        end
        return
    end

    -- forget the ones that finished, keep the number of overlapping sounds in check
    for i = #dyChannels, 1, -1 do
        local ch = dyChannels[i]
        if not IsValid(ch) or ch:GetState() == GMOD_CHANNEL_STOPPED then table.remove(dyChannels, i) end
    end
    if #dyChannels >= MAX_CHANNELS then return end

    local vol  = cvGlitchV:GetFloat() * (0.45 + 0.55 * k)
    local rate = math.Rand(0.75, 1.35)
    local pan  = math.Rand(-0.8, 0.8)

    -- a plain 2D channel (no "3d"), so the pan is honoured
    sound.PlayFile(GLITCH_SOUND, "noplay", function(ch)
        if not IsValid(ch) then return end
        if not dyActive then ch:Stop() return end -- the collapse ended while the file was loading
        ch:SetPan(pan)
        ch:SetVolume(vol)
        ch:SetPlaybackRate(rate)
        ch:Play()
        dyChannels[#dyChannels + 1] = ch
    end)
end

hook.Add("Think", "Sandevistan_DyingGlitch", function()
    if not cvGlitch:GetBool() or not isDying() then
        if dyActive then
            dyActive = false
            dyK, dySpike = 0, 0
            stopGlitchSounds()
        end
        return
    end

    local now = RealTime()
    local target = LocalPlayer():GetNWFloat("sandevistan_dying_k", 0)

    if not dyActive then
        dyActive = true
        dyK = 0
        dyNext = now + 0.1 -- the first glitch comes right away
    end

    dyK = math.max(dyK, math.Approach(dyK, target, FrameTime() * 2)) -- never goes backwards
    dySpike = math.max(0, dySpike - FrameTime() * 3.5)

    if now >= dyNext then
        dySpike = math.Rand(0.6, 1)
        playGlitchSound(dyK)
        -- slow and rare at first, then nearly constant
        dyNext = now + Lerp(dyK, 1.1, 0.16) * math.Rand(0.5, 1.3)
    end
end)

local fbMat, caR, caB

local function makeMats()
    if fbMat then return end
    local name = render.GetScreenEffectTexture():GetName()
    fbMat = CreateMaterial("sandevistan_psy_fb_v1", "UnlitGeneric", {
        ["$basetexture"] = name, ["$ignorez"] = "1", ["$nolod"] = "1",
    })
    caR = CreateMaterial("sandevistan_psy_ca_r_v1", "UnlitGeneric", {
        ["$basetexture"] = name, ["$additive"] = "1", ["$color2"] = "[1 0.15 0.35]", ["$ignorez"] = "1", ["$nolod"] = "1",
    })
    caB = CreateMaterial("sandevistan_psy_ca_b_v1", "UnlitGeneric", {
        ["$basetexture"] = name, ["$additive"] = "1", ["$color2"] = "[0.1 0.9 0.5]", ["$ignorez"] = "1", ["$nolod"] = "1",
    })
end

hook.Add("RenderScreenspaceEffects", "Sandevistan_DyingGlitch", function()
    if not dyActive or not cvGlitch:GetBool() then return end

    makeMats()

    local w, h = ScrW(), ScrH()
    local k = dyK
    local e = math.Clamp(0.18 + 0.82 * k + 0.6 * dySpike, 0, 1.4) -- glitch energy
    local frame = math.floor(RealTime() * 30)

    -- the picture drains and goes cold, and flashes on every glitch
    DrawColorModify({
        ["$pp_colour_addr"]       = -0.02 * k,
        ["$pp_colour_addg"]       = 0.02 * k + 0.05 * dySpike,
        ["$pp_colour_addb"]       = 0.02 * dySpike,
        ["$pp_colour_brightness"] = -0.05 * k + 0.05 * dySpike,
        ["$pp_colour_contrast"]   = 1 + 0.25 * k + 0.4 * dySpike,
        ["$pp_colour_colour"]     = 1 - 0.7 * k,
        ["$pp_colour_mulr"]       = 0,
        ["$pp_colour_mulg"]       = 0,
        ["$pp_colour_mulb"]       = 0,
    })
    -- put the shared pp/colour material back to neutral (see S.ResetColourModify in cl_visuals.lua)
    if SANDEVISTAN and SANDEVISTAN.ResetColourModify then SANDEVISTAN.ResetColourModify() end

    render.UpdateScreenEffectTexture()

    -- RGB split
    local split = (2 + 18 * e) * (0.5 + noise(frame * 3.1))
    caR:SetFloat("$alpha", 0.35 + 0.3 * e)
    caB:SetFloat("$alpha", 0.35 + 0.3 * e)
    render.SetMaterial(caR)
    render.DrawScreenQuadEx(-split, 0, w, h)
    render.SetMaterial(caB)
    render.DrawScreenQuadEx(split, 0, w, h)

    -- shifted slices of the real picture
    surface.SetMaterial(fbMat)
    for i = 1, math.floor(2 + 16 * e) do
        local seed = frame * 51.73 + i * 31.47
        local y = math.floor(noise(seed) * h)
        local size = math.floor((2 + noise(seed + 9) * 46) * (0.3 + e))
        local shift = (noise(seed + 4) - 0.5) * w * 0.3 * e
        render.SetScissorRect(0, y, w, math.min(h, y + size), true)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(shift, 0, w, h)
    end
    render.SetScissorRect(0, 0, 0, 0, false)

    -- displaced blocks (the picture "tears" into squares)
    for i = 1, math.floor(e * 9) do
        local seed = frame * 17.19 + i * 7.77
        local bw = math.floor(w * (0.05 + noise(seed + 1) * 0.25))
        local bh = math.floor(h * (0.02 + noise(seed + 2) * 0.12))
        local x = math.floor(noise(seed + 3) * (w - bw))
        local y = math.floor(noise(seed + 4) * (h - bh))
        local du = (noise(seed + 5) - 0.5) * 0.25
        local dv = (noise(seed + 6) - 0.5) * 0.1
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRectUV(x, y, bw, bh, du, dv, 1 + du, 1 + dv)
    end

    -- fault bars, in the green of the rest of the addon with the odd white / hot one
    for i = 1, math.floor(8 + 34 * e) do
        local seed = frame * 73.89 + i * 13.711
        local x = math.floor(noise(seed + 5) * w)
        local y = math.floor(noise(seed + 17) * h)
        local bw = math.floor(w * (0.03 + noise(seed + 3) * 0.4) * (0.4 + e * 0.6))
        local bh = math.max(1, math.floor(1 + noise(seed + 27) * (3 + 20 * e)))
        local op = (30 + 140 * noise(seed + 39)) * math.min(e, 1)
        local c = noise(seed + 2)
        if c > 0.9 then
            surface.SetDrawColor(255, 255, 255, math.floor(op))
        elseif c > 0.8 then
            surface.SetDrawColor(255, 40, 90, math.floor(op * 0.7))
        elseif noise(seed + 8) > 0.45 then
            surface.SetDrawColor(48, 212, 62, math.floor(op))
        else
            surface.SetDrawColor(2, 20, 4, math.floor(op))
        end
        surface.DrawRect(x, y, bw, bh)
    end

    -- scanlines
    surface.SetDrawColor(0, 14, 2, math.floor(40 + 50 * k))
    for y = frame % 3, h, 3 do
        surface.DrawRect(0, y, w, 1)
    end

    -- signal drops: whole frames of black or static, rarer at first, frequent near the end
    local drop = noise(frame * 5.37)
    if drop > 1 - (0.02 + 0.16 * k + 0.12 * dySpike) then
        if noise(frame * 2.9) > 0.5 then
            surface.SetDrawColor(0, 0, 0, 215)
            surface.DrawRect(0, 0, w, h)
        else
            for i = 1, 60 do
                local seed = frame * 11.3 + i * 3.7
                local sh = math.max(2, math.floor(h * 0.01 + noise(seed + 3) * h * 0.05))
                local v = math.floor(noise(seed) * 255)
                surface.SetDrawColor(v, 255, v, 120)
                surface.DrawRect(0, math.floor(noise(seed + 1) * h), w, sh)
            end
        end
    end

    -- the end: the screen goes out
    if k > 0.9 then
        local f = ((k - 0.9) / 0.1) ^ 2
        surface.SetDrawColor(0, 0, 0, math.floor(235 * f))
        surface.DrawRect(0, 0, w, h)
    end
end)
