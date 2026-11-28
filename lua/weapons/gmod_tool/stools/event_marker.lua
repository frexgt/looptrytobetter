-- "addons\\loop\\lua\\weapons\\gmod_tool\\stools\\event_marker.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
TOOL.Category = "Event"
TOOL.Name = "#tool.event_marker.name"

TOOL.ClientConVar["text"] = "Objective"
TOOL.ClientConVar["r"] = "255"
TOOL.ClientConVar["g"] = "200"
TOOL.ClientConVar["b"] = "40"

TOOL.Information = {
    { name = "left" },
    { name = "right" },
    { name = "reload" }
}

local MAX_MARKERS = 32

if CLIENT then
    language.Add("tool.event_marker.name", "Markers")
    language.Add("tool.event_marker.desc", "World markers visible to every player")
    language.Add("tool.event_marker.left", "Place a marker")
    language.Add("tool.event_marker.right", "Remove the nearest marker")
    language.Add("tool.event_marker.reload", "Remove all markers")
end

function TOOL:LeftClick(trace)
    if CLIENT then return true end

    local markers = EventTools.Markers
    if #markers >= MAX_MARKERS then
        self:GetOwner():ChatPrint("Too many markers (max " .. MAX_MARKERS .. ")")
        return false
    end

    local text = string.sub(self:GetClientInfo("text"), 1, 64)
    local clr = Color(self:GetClientNumber("r"), self:GetClientNumber("g"), self:GetClientNumber("b"))

    markers[#markers + 1] = {
        pos = trace.HitPos + trace.HitNormal * 8,
        text = text,
        color = clr
    }

    EventTools.SyncMarkers()
    EventTools.Log(self:GetOwner(), "placed marker '" .. text .. "'")

    return true
end

function TOOL:RightClick(trace)
    if CLIENT then return true end

    local markers = EventTools.Markers
    local nearest, nearestDist

    for i, marker in ipairs(markers) do
        local dist = marker.pos:DistToSqr(trace.HitPos)
        if not nearestDist or dist < nearestDist then
            nearest, nearestDist = i, dist
        end
    end

    if not nearest then return false end

    table.remove(markers, nearest)
    EventTools.SyncMarkers()

    return true
end

function TOOL:Reload()
    if CLIENT then return true end

    EventTools.Markers = {}
    EventTools.SyncMarkers()
    EventTools.Log(self:GetOwner(), "cleared all markers")

    return true
end

if SERVER then return end

function TOOL.BuildCPanel(panel)
    panel:Help("Markers are visible to everyone with distance in meters. Cleared on map cleanup.")
    panel:TextEntry("Text:", "event_marker_text")
    panel:ColorPicker("Color", "event_marker_r", "event_marker_g", "event_marker_b")
end
