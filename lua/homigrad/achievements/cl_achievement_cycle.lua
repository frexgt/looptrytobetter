-- "addons\\loop\\lua\\homigrad\\achievements\\cl_achievement_cycle.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
-- The cycle note delivered to the player's data folder.
local CYCLE = "cycle/cycle.txt"
local SEEN = "cycle_seen.txt"

local function report()
    if not file.Exists(SEEN, "DATA") then return end

    file.Delete(SEEN)

    net.Start("hg_cycle_deleted")
    net.SendToServer()
end

local function check()
    if file.Exists(CYCLE, "DATA") then return false end

    report()
    return true
end

local function watch()
    if check() then return end

    timer.Create("hg_cycle_watch", 1, 0, function()
        if not check() then return end
        timer.Remove("hg_cycle_watch")
    end)
end

net.Receive("hg_cycle_file", function()
    file.CreateDir("cycle")
    file.Write(CYCLE, "You won't be able to get out.")
    file.Write(SEEN, "1")

    watch()
end)

hook.Add("InitPostEntity", "hg_cycle_watch_resume", function()
    if not file.Exists(SEEN, "DATA") then return end

    watch()
end)
