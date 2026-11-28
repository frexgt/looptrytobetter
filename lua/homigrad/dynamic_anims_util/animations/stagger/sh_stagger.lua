-- "addons\\loop\\lua\\homigrad\\dynamic_anims_util\\animations\\stagger\\sh_stagger.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hook.Add("HG_MovementCalc_2", "HG-StaggerAnim", function(mul, ply, cmd, mv)
    local endTime = ply:GetNWFloat("hg_StaggerEnd", 0)
    if endTime <= CurTime() then return end

    local keys = {IN_FORWARD, IN_BACK, IN_MOVELEFT, IN_MOVERIGHT, IN_JUMP, IN_DUCK, IN_SPEED, IN_ATTACK, IN_ATTACK2}
    for i = 1, #keys do
        cmd:RemoveKey(keys[i])
        if mv then mv:RemoveKey(keys[i]) end
    end

    mul[1] = 0.001
end)

hook.Add("hg_AdjustMouseSensitivity", "HG-StaggerAnim", function(ply)
    local endTime = ply:GetNWFloat("hg_StaggerEnd", 0)
    if endTime > CurTime() then
        return 0.15
    end
end)
