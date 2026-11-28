-- "addons\\loop\\lua\\weapons\\gmod_tool\\stools\\event_crowd.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
TOOL.Category = "Event"
TOOL.Name = "#tool.event_crowd.name"

TOOL.ClientConVar["action"] = "freeze"
TOOL.ClientConVar["radius"] = "256"
TOOL.ClientConVar["skipadmins"] = "1"

TOOL.Information = {
    { name = "left" },
    { name = "right" },
    { name = "reload" }
}

local Actions = {
    freeze = {
        name = "Freeze",
        func = function(ply) ply:Freeze(true) end
    },
    unfreeze = {
        name = "Unfreeze",
        func = function(ply) ply:Freeze(false) end
    },
    heal = {
        name = "Heal (reset organism)",
        func = function(ply)
            if ply.organism then hg.organism.Clear(ply.organism) end
        end
    },
    stun = {
        name = "Stun (5 sec)",
        func = function(ply) hg.LightStunPlayer(ply, 5) end
    },
    getup = {
        name = "Get up",
        func = function(ply) hg.FakeUp(ply, true) end
    },
    strip = {
        name = "Strip weapons",
        func = function(ply)
            ply:StripWeapons()
            ply:Give("weapon_hands_sh")
        end
    },
    kill = {
        name = "Kill",
        func = function(ply) ply:Kill() end
    }
}

if CLIENT then
    language.Add("tool.event_crowd.name", "Crowd")
    language.Add("tool.event_crowd.desc", "Apply an action to all players in a radius")
    language.Add("tool.event_crowd.left", "Apply to players in the radius")
    language.Add("tool.event_crowd.right", "Apply to the player you are looking at")
    language.Add("tool.event_crowd.reload", "Apply to every player on the server")
end

function TOOL:Apply(targets)
    local owner = self:GetOwner()
    local actionId = self:GetClientInfo("action")
    local action = Actions[actionId]
    if not action then return false end

    for _, ply in ipairs(targets) do
        action.func(ply)
    end

    owner:ChatPrint(action.name .. ": " .. #targets)
    EventTools.Log(owner, "applied '" .. actionId .. "' to " .. #targets .. " players")

    return true
end

function TOOL:GetRadius()
    return math.Clamp(self:GetClientNumber("radius"), 16, 4096)
end

function TOOL:LeftClick(trace)
    if CLIENT then return true end

    local targets = EventTools.GetTargets(self:GetOwner(), self:GetClientNumber("skipadmins") == 1, trace.HitPos, self:GetRadius())

    return self:Apply(targets)
end

function TOOL:RightClick(trace)
    local target = EventTools.GetPlayer(trace.Entity)
    if not IsValid(target) then return false end
    if CLIENT then return true end

    return self:Apply({ target })
end

function TOOL:Reload()
    if CLIENT then return true end

    return self:Apply(EventTools.GetTargets(self:GetOwner(), self:GetClientNumber("skipadmins") == 1))
end

if SERVER then return end

local color_radius = Color(255, 150, 40)

function TOOL:DrawHUD()
    local tr = self:GetOwner():GetEyeTrace()

    cam.Start3D()
        render.DrawWireframeSphere(tr.HitPos, self:GetRadius(), 16, 16, color_radius, true)
    cam.End3D()
end

function TOOL.BuildCPanel(panel)
    panel:Help("The sphere shows the radius. Left click: players inside, right click: one player, reload: whole server.")

    local current = GetConVar("event_crowd_action"):GetString()
    local combo = panel:ComboBox("Action")
    for id, action in SortedPairsByMemberValue(Actions, "name") do
        combo:AddChoice(action.name, id, id == current)
    end
    combo.OnSelect = function(_, _, _, id)
        RunConsoleCommand("event_crowd_action", id)
    end

    panel:NumSlider("Radius", "event_crowd_radius", 16, 4096, 0)
    panel:CheckBox("Skip admins", "event_crowd_skipadmins")
end
