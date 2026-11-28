-- "addons\\loop\\lua\\weapons\\gmod_tool\\stools\\event_teleport.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
TOOL.Category = "Event"
TOOL.Name = "#tool.event_teleport.name"

TOOL.ClientConVar["skipadmins"] = "1"

TOOL.Information = {
    { name = "left" },
    { name = "right" },
    { name = "reload" }
}

if CLIENT then
    language.Add("tool.event_teleport.name", "Teleport")
    language.Add("tool.event_teleport.desc", "Move players to a chosen point")
    language.Add("tool.event_teleport.left", "Teleport the player you are looking at")
    language.Add("tool.event_teleport.right", "Set destination point")
    language.Add("tool.event_teleport.reload", "Teleport all players to the point")
end

function TOOL:GetDestination()
    local pos = self:GetOwner():GetNW2Vector("EventTP_Pos", vector_origin)
    if pos == vector_origin then return end

    return pos, self:GetOwner():GetNW2Angle("EventTP_Ang", angle_zero)
end

function TOOL:LeftClick(trace)
    local target = EventTools.GetPlayer(trace.Entity)
    if not IsValid(target) then return false end
    if CLIENT then return true end

    local owner = self:GetOwner()
    local pos, ang = self:GetDestination()
    if not pos then
        owner:ChatPrint("Set a destination point first (right click)")
        return false
    end

    EventTools.Teleport(target, EventTools.SpreadPositions(pos, 1)[1], ang)
    EventTools.Log(owner, "teleported " .. target:Nick())

    return true
end

function TOOL:RightClick(trace)
    if CLIENT then return true end

    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    ang.p, ang.r = 0, 0

    owner:SetNW2Vector("EventTP_Pos", trace.HitPos)
    owner:SetNW2Angle("EventTP_Ang", ang)

    return true
end

function TOOL:Reload()
    if CLIENT then return true end

    local owner = self:GetOwner()
    local pos, ang = self:GetDestination()
    if not pos then
        owner:ChatPrint("Set a destination point first (right click)")
        return false
    end

    local targets = EventTools.GetTargets(owner, self:GetClientNumber("skipadmins") == 1)
    local positions = EventTools.SpreadPositions(pos, #targets)

    for i, ply in ipairs(targets) do
        EventTools.Teleport(ply, positions[i], ang)
    end

    owner:ChatPrint("Teleported players: " .. #targets)
    EventTools.Log(owner, "teleported " .. #targets .. " players")

    return true
end

if SERVER then return end

local color_dest = Color(50, 200, 50)

function TOOL:DrawHUD()
    local pos, ang = self:GetDestination()
    if not pos then return end

    cam.Start3D()
        render.DrawWireframeBox(pos, Angle(0, ang.y, 0), Vector(-16, -16, 0), Vector(16, 16, 72), color_dest, false)
        render.DrawLine(pos + Vector(0, 0, 36), pos + Vector(0, 0, 36) + ang:Forward() * 32, color_dest, false)
    cam.End3D()

    local scr = (pos + Vector(0, 0, 80)):ToScreen()
    if scr.visible then
        draw.SimpleTextOutlined("Teleport point", "DermaDefaultBold", scr.x, scr.y, color_dest, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
    end
end

function TOOL.BuildCPanel(panel)
    panel:Help("Right click sets the point. Left click teleports one player. Reload teleports all alive players around the point.")
    panel:CheckBox("Skip admins", "event_teleport_skipadmins")
end
