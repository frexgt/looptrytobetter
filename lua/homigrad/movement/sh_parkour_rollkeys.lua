-- "addons\\loop\\lua\\homigrad\\movement\\sh_parkour_rollkeys.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hook.Add("StartCommand", "LoopRollKeys", function(ply, cmd)
    if CurTime() < LoopGet(ply, "LoopRollTime") then
        cmd:RemoveKey(IN_JUMP)
    end
end)
