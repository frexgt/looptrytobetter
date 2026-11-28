-- "addons\\loop\\lua\\homigrad\\organism\\cl_headcrab.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local glimpseMax = 0.7
local headShake = 22
local viewShake = 0.12
local viewYank = 4
local yankDecay = 6
local helpReach = 80
local hintColor = Color(220, 30, 30)
local barBack = Color(20, 0, 0, 200)

local function yank(ply)
	return math.exp(-(CurTime() - ply:GetNW2Float("CrabStruggleTime", 0)) * yankDecay)
end

local function crabSide(ply)
	local key = ply:GetNW2Int("CrabStruggleKey", 0)
	return key == 1 and -1 or key == 2 and 1 or 0
end

local function struggling(ply)
	return ply:GetNetVar("headcrab") and ply:GetNW2Bool("CrabStruggle", false)
end

hook.Add("RenderScreenspaceEffects","hg-headcrab",function()
    if lply:GetNetVar("headcrab") and lply == GetViewEntity() and lply.PlayerClassName ~= "headcrabzombie" then
        local glimpse = struggling(lply) and math.min(lply:GetNW2Float("CrabStruggleProgress", 0) * 0.5 + yank(lply) * 0.3, glimpseMax) or 0
        cam.Start2D()
            surface.SetDrawColor(0, 0, 0, 255 * (1 - glimpse))
            surface.DrawRect(0, 0, ScrW(), ScrH())
        cam.End2D()
    end
end)

hook.Add("StartCommand", "hg-headcrab-struggle", function(ply, cmd)
    if ply != lply or not struggling(ply) then return end

    cmd:RemoveKey(IN_ATTACK)
    cmd:RemoveKey(IN_ATTACK2)
    cmd:SetSideMove(0)
end)

local function drawBar(text, frac, y)
    local w, h = ScrW() * 0.25, 10
    local x = (ScrW() - w) * 0.5
    draw.SimpleText(text, "DermaLarge", ScrW() * 0.5, y - 30, hintColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    surface.SetDrawColor(barBack)
    surface.DrawRect(x, y, w, h)
    surface.SetDrawColor(hintColor)
    surface.DrawRect(x, y, w * frac, h)
end

hook.Add("HUDPaint", "hg-headcrab-struggle", function()
    if not IsValid(lply) or not lply:Alive() then return end

    if struggling(lply) then return end

    local tr = lply:GetEyeTrace()
    local target = tr.Entity
    if IsValid(target) and not target:IsPlayer() then target = hg.RagdollOwner(target) end
    if not IsValid(target) or not target:IsPlayer() or target == lply or not target:GetNetVar("headcrab") then return end
    if tr.HitPos:DistToSqr(lply:EyePos()) > helpReach * helpReach then return end

    drawBar("E: PULL THE HEADCRAB OFF", target:GetNW2Float("CrabStruggleProgress", 0), ScrH() * 0.65)
end)

hook.Add("Bones", "hg-headcrab-struggle", function(ply, dtime)
    if not struggling(ply) then return end

    local t = CurTime()
    local pull = yank(ply)
    local side = crabSide(ply)
    local shake = math.sin(t * 17) * 0.6 + math.sin(t * 29 + 1) * 0.4
    local nod = math.sin(t * 13 + 2) * 0.6 + math.sin(t * 23) * 0.4

    hg.bone.Set(ply, "head", vector_origin, Angle(shake * headShake, 10 + pull * 12 + nod * headShake * 0.6, shake * headShake + side * pull * 15), "headcrab", 1, dtime)
    hg.bone.Set(ply, "spine1", vector_origin, Angle(0, 8 + pull * 10, math.sin(t * 2.6) * 6 + side * pull * 10), "headcrab", 0.5, dtime)
    hg.bone.Set(ply, "spine", vector_origin, Angle(0, 0, math.sin(t * 2.6 + 0.6) * 4), "headcrab", 0.3, dtime)
end)

hook.Add("Player Spawn", "removecrab", function(ply)
    if IsValid(ply.headcrabmodel) then
        ply.headcrabmodel:Remove()
        ply.headcrabmodel = nil
    end
end)

local offsetVec = Vector(-1,0,0)
local offsetAng = Angle(-90,-90,-20)
--hook.Add("PostDrawPlayerRagdoll","hg-drawplayer",function(ent,ply)
function hg.RenderHeadcrab(ent, ply)
    if not IsValid(ply.headcrabmodel) then
        ply.headcrabmodel = ClientsideModel(ply:GetNetVar("headcrab"))
        
        local model = ply.headcrabmodel
        model:SetNoDraw(true)
        
        ent:CallOnRemove("removefunc",function()
            if IsValid(model) then
                model:Remove()
                model = nil
            end
        end)
    end
    local model = ply.headcrabmodel

    local head = ent:GetBoneMatrix(ent:LookupBone("ValveBiped.Bip01_Head1"))
    if not head then
        if IsValid(model) then
            model:Remove()
            model = nil
        end
        return
    end
    local pos,ang = LocalToWorld(offsetVec,offsetAng,head:GetTranslation(),head:GetAngles())
    local pull = yank(ply)
    if pull > 0.01 then
        ang:RotateAroundAxis(ang:Forward(), crabSide(ply) * pull * 20)
        ang:RotateAroundAxis(ang:Right(), pull * 12)
    end
    
    if not IsValid(model) then return end
    model:SetRenderOrigin(pos)
    model:SetRenderAngles(ang)
    model:DrawModel()
end
--end)
hook.Add("Think", "hg-headcrab-viewshake", function()
    if not IsValid(lply) or not lply:Alive() or not struggling(lply) then return end

    local t = CurTime()
    local pull = yank(lply)
    ViewPunch(Angle(math.sin(t * 17) + math.sin(t * 29 + 1) * 0.6, math.cos(t * 13) + math.sin(t * 23) * 0.6, 0) * viewShake + Angle(-pull, crabSide(lply) * pull, 0) * viewYank * FrameTime())
end)
