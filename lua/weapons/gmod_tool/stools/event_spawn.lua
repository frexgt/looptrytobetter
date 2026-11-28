-- "addons\\loop\\lua\\weapons\\gmod_tool\\stools\\event_spawn.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
TOOL.Category = "Event"
TOOL.Name = "#tool.event_spawn.name"

TOOL.ClientConVar["group"] = "red"
TOOL.ClientConVar["split"] = "red blue"

TOOL.Information = {
    { name = "left" },
    { name = "right" },
    { name = "reload" }
}

local MAX_POINTS = 64

if CLIENT then
    language.Add("tool.event_spawn.name", "Spawn Points")
    language.Add("tool.event_spawn.desc", "Spawn points per group, players are assigned to groups")
    language.Add("tool.event_spawn.left", "World: add spawn point for the group / Player: assign to the group")
    language.Add("tool.event_spawn.right", "World: remove nearest spawn point / Player: remove from group")
    language.Add("tool.event_spawn.reload", "Send everyone to their group spawns")
end

function TOOL:GetGroup()
    local group = EventTools.SanitizeGroup(self:GetClientInfo("group"))
    return group ~= "" and group or "default"
end

function TOOL:LeftClick(trace)
    local target = EventTools.GetPlayer(trace.Entity)
    if CLIENT then return true end

    local owner = self:GetOwner()
    local group = self:GetGroup()

    if IsValid(target) then
        target:SetNW2String("EventSpawnGroup", group)
        owner:ChatPrint(target:Nick() .. " -> " .. group)
        EventTools.Log(owner, "assigned " .. target:Nick() .. " to group " .. group)
        return true
    end

    local points = EventTools.Spawns[group] or {}
    if #points >= MAX_POINTS then
        owner:ChatPrint("Too many points in group " .. group .. " (max " .. MAX_POINTS .. ")")
        return false
    end

    local ang = owner:EyeAngles()
    points[#points + 1] = { pos = trace.HitPos, ang = Angle(0, ang.y, 0) }
    EventTools.Spawns[group] = points
    EventTools.SpawnsChanged()

    return true
end

function TOOL:RightClick(trace)
    local target = EventTools.GetPlayer(trace.Entity)
    if CLIENT then return true end

    if IsValid(target) then
        target:SetNW2String("EventSpawnGroup", "")
        self:GetOwner():ChatPrint(target:Nick() .. " removed from group")
        return true
    end

    local nearestGroup, nearestIndex, nearestDist
    for group, points in pairs(EventTools.Spawns) do
        for i, point in ipairs(points) do
            local dist = point.pos:DistToSqr(trace.HitPos)
            if dist < 128 * 128 and (not nearestDist or dist < nearestDist) then
                nearestGroup, nearestIndex, nearestDist = group, i, dist
            end
        end
    end

    if not nearestGroup then return false end

    table.remove(EventTools.Spawns[nearestGroup], nearestIndex)
    EventTools.SpawnsChanged()

    return true
end

function TOOL:Reload()
    if CLIENT then return true end

    local owner = self:GetOwner()
    local targets = EventTools.GetTargets(owner, false)
    local count = EventTools.SendToSpawns(targets)

    owner:ChatPrint("Sent to spawns: " .. count)
    EventTools.Log(owner, "sent " .. count .. " players to their spawns")

    return true
end

if SERVER then return end

local hullMins, hullMaxs = Vector(-16, -16, 0), Vector(16, 16, 72)

function TOOL:DrawHUD()
    local current = self:GetGroup()

    cam.Start3D()
        for group, points in pairs(EventTools.Spawns) do
            local clr = EventTools.GroupColor(group)
            for _, point in ipairs(points) do
                render.DrawWireframeBox(point.pos, point.ang, hullMins, hullMaxs, clr, group == current)
                render.DrawLine(point.pos + Vector(0, 0, 36), point.pos + Vector(0, 0, 36) + point.ang:Forward() * 32, clr, false)
            end
        end
    cam.End3D()

    for group, points in pairs(EventTools.Spawns) do
        local clr = EventTools.GroupColor(group)
        for _, point in ipairs(points) do
            local scr = (point.pos + Vector(0, 0, 80)):ToScreen()
            if scr.visible then
                draw.SimpleTextOutlined(group, "DermaDefaultBold", scr.x, scr.y, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
            end
        end
    end

    for _, ply in player.Iterator() do
        local group = EventTools.GetGroup(ply)
        if not group or ply == LocalPlayer() then continue end

        local scr = (ply:GetPos() + Vector(0, 0, 85)):ToScreen()
        if scr.visible then
            draw.SimpleTextOutlined("[" .. group .. "]", "DermaDefaultBold", scr.x, scr.y, EventTools.GroupColor(group), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
        end
    end

    draw.SimpleTextOutlined("Group: " .. current, "DermaLarge", ScrW() * 0.5, ScrH() * 0.85, EventTools.GroupColor(current), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
end

function TOOL.BuildCPanel(panel)
    panel:Help("Each group has its own spawn points. Players without a group use the 'default' group. Points are saved per map.")
    panel:TextEntry("Group:", "event_spawn_group")

    local auto = panel:CheckBox("Teleport to group spawn on respawn")
    auto:SetChecked(GetGlobalBool("EventSpawnAuto"))
    auto.OnChange = function(_, val)
        RunConsoleCommand("event_spawn_cmd", "auto", val and "1" or "0")
    end

    panel:Button("Assign players without group to this group").DoClick = function()
        RunConsoleCommand("event_spawn_cmd", "assign_rest", GetConVar("event_spawn_group"):GetString())
    end

    panel:Help("Randomly split all non-admin players between groups:")
    panel:TextEntry("Groups:", "event_spawn_split")
    panel:Button("Split players").DoClick = function()
        RunConsoleCommand("event_spawn_cmd", "assign_split", unpack(string.Explode(" ", GetConVar("event_spawn_split"):GetString())))
    end

    panel:Button("Clear all player groups").DoClick = function()
        RunConsoleCommand("event_spawn_cmd", "unassign_all")
    end

    panel:Button("Delete spawn points of this group").DoClick = function()
        Derma_Query("Delete all spawn points of this group?", "Are you sure?", "Yes", function()
            RunConsoleCommand("event_spawn_cmd", "clear_group", GetConVar("event_spawn_group"):GetString())
        end, "No")
    end
end
