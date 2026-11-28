-- "addons\\loop\\lua\\homigrad\\explosives\\cl_explosives.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--
local ExplosiveSound = {
    Fire = {
        Near = {"ied/ied_detonate_01.wav","ied/ied_detonate_02.wav","ied/ied_detonate_03.wav"},
        Far = {"ied/ied_detonate_dist_01.wav","ied/ied_detonate_dist_02.wav","ied/ied_detonate_dist_03.wav"},
        Effect = "pcf_jack_incendiary_ground_sm2"
    },
    Sharpnel = {
        Near = {"ied/ied_detonate_01.wav","ied/ied_detonate_02.wav","ied/ied_detonate_03.wav"},
        Far = {"ied/ied_detonate_dist_01.wav","ied/ied_detonate_dist_02.wav","ied/ied_detonate_dist_03.wav"},
        Effect = "pcf_jack_groundsplode_medium"
    },
    Normal = {
        Near = {"ied/ied_detonate_01.wav","ied/ied_detonate_02.wav","ied/ied_detonate_03.wav"},
        Far = {"ied/ied_detonate_dist_01.wav","ied/ied_detonate_dist_02.wav","ied/ied_detonate_dist_03.wav"},
        Effect = "pcf_jack_groundsplode_small"
    }
}

local function PlaySndDist(snd,snd2,pos,isOnWater,watersnd)
    if SERVER then return end
    local view = render.GetViewSetup(true)
    local dist = pos:Distance(view.origin)
    local time = dist / 17836
    --print(time)
    timer.Simple(time, function()
        local owner = Entity(0)
        if not isOnWater then
            EmitSound(snd2, pos, 0, CHAN_WEAPON, 1, 140, 0, 100, 0, nil)
            EmitSound(snd, pos, 0, CHAN_AUTO, 1, time > 0.6 and 150 or 140, 0, 100, 0, nil)
            EmitSound(snd, pos, 0, CHAN_STATIC, 1, 150, 0, 92, 0, nil)

            local vol = math.Clamp(1 - dist / 7000, 0, 1) ^ 1.5
            if vol > 0.05 then
                sound.PlayFile("sound/" .. (dist < 2500 and snd or snd2), "noplay", function(station)
                    if not IsValid(station) then return end
                    station:SetVolume(vol)
                    station:Play()
                end)
            end
        else
            EmitSound(watersnd, pos, 0, CHAN_WEAPON, 1, 100, 0, 85, 0, nil)
        end
    end)
end
local effectPerMSec = 0
local effectCDCurTime = 0
net.Receive("hg_booom",function()
    local pos = net.ReadVector()
    local type = net.ReadString()
    if effectCDCurTime < CurTime() then
        effectPerMSec = 0
    end
    if effectPerMSec < 10 then
        effectPerMSec = effectPerMSec + 1
        effectCDCurTime = CurTime() + 0.2
    end
    local preset = ExplosiveSound[type] or ExplosiveSound.Normal
    PlaySndDist(table.Random(preset.Near),table.Random(preset.Far),pos,false,"huy")
end)

net.Receive("hg_reverb_boom", function()
    local pos = net.ReadVector()
    if hg.PlayExplosionReverb then hg.PlayExplosionReverb(pos) end
end)
