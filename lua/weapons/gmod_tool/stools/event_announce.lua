-- "addons\\loop\\lua\\weapons\\gmod_tool\\stools\\event_announce.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
TOOL.Category = "Event"
TOOL.Name = "#tool.event_announce.name"

TOOL.ClientConVar["text"] = "The event is starting!"
TOOL.ClientConVar["duration"] = "6"
TOOL.ClientConVar["timer_text"] = "Survive"
TOOL.ClientConVar["timer_time"] = "60"
TOOL.ClientConVar["r"] = "255"
TOOL.ClientConVar["g"] = "255"
TOOL.ClientConVar["b"] = "255"

TOOL.Information = {
    { name = "left" },
    { name = "right" },
    { name = "reload" }
}

if CLIENT then
    language.Add("tool.event_announce.name", "Announcements")
    language.Add("tool.event_announce.desc", "On-screen text for all players and a shared timer")
    language.Add("tool.event_announce.left", "Show the announcement to everyone")
    language.Add("tool.event_announce.right", "Start the timer for everyone")
    language.Add("tool.event_announce.reload", "Stop the timer")
end

function TOOL:LeftClick()
    if CLIENT then return true end

    local text = string.sub(self:GetClientInfo("text"), 1, 128)
    if text == "" then return false end

    local duration = math.Clamp(self:GetClientNumber("duration"), 1, 30)
    local clr = Color(self:GetClientNumber("r"), self:GetClientNumber("g"), self:GetClientNumber("b"))

    EventTools.Announce(text, duration, clr)
    EventTools.Log(self:GetOwner(), "announced: " .. text)

    return true
end

function TOOL:RightClick()
    if CLIENT then return true end

    local text = string.sub(self:GetClientInfo("timer_text"), 1, 64)
    local time = math.Clamp(self:GetClientNumber("timer_time"), 1, 3600)

    hg.AdminTools:Timer(text, time)
    EventTools.Log(self:GetOwner(), "started timer '" .. text .. "' for " .. time .. "s")

    return true
end

function TOOL:Reload()
    if CLIENT then return true end

    EventTools.StopTimer()
    EventTools.Log(self:GetOwner(), "stopped timer")

    return true
end

if SERVER then return end

function TOOL.BuildCPanel(panel)
    panel:Help("Announcement (left click)")
    panel:TextEntry("Text:", "event_announce_text")
    panel:NumSlider("Duration (sec)", "event_announce_duration", 1, 30, 0)
    panel:ColorPicker("Color", "event_announce_r", "event_announce_g", "event_announce_b")

    panel:Help("Timer (right click: start, reload: stop)")
    panel:TextEntry("Label:", "event_announce_timer_text")
    panel:NumSlider("Time (sec)", "event_announce_timer_time", 1, 3600, 0)
end
