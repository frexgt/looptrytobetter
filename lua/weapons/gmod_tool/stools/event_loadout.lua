-- "addons\\loop\\lua\\weapons\\gmod_tool\\stools\\event_loadout.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
TOOL.Category = "Event"
TOOL.Name = "#tool.event_loadout.name"

TOOL.ClientConVar["items"] = "weapon_glock17 ent_ammo_9x19mmparabellum weapon_bandage_sh"
TOOL.ClientConVar["strip"] = "1"
TOOL.ClientConVar["skipadmins"] = "1"

TOOL.Information = {
    { name = "left" },
    { name = "right" },
    { name = "reload" }
}

if CLIENT then
    language.Add("tool.event_loadout.name", "Loadout")
    language.Add("tool.event_loadout.desc", "Give a set of items to players")
    language.Add("tool.event_loadout.left", "Give loadout to the player")
    language.Add("tool.event_loadout.right", "Strip the player (keep hands)")
    language.Add("tool.event_loadout.reload", "Give loadout to all players")
end

function TOOL:GetLoadout()
    return EventTools.ParseClasses(self:GetClientInfo("items")), self:GetClientNumber("strip") == 1
end

function TOOL:LeftClick(trace)
    local target = EventTools.GetPlayer(trace.Entity)
    if not IsValid(target) then return false end
    if CLIENT then return true end

    local classes, strip = self:GetLoadout()
    EventTools.GiveLoadout(target, classes, strip)
    EventTools.Log(self:GetOwner(), "gave loadout to " .. target:Nick() .. ": " .. table.concat(classes, ", "))

    return true
end

function TOOL:RightClick(trace)
    local target = EventTools.GetPlayer(trace.Entity)
    if not IsValid(target) then return false end
    if CLIENT then return true end

    target:StripWeapons()
    target:Give("weapon_hands_sh")
    EventTools.Log(self:GetOwner(), "stripped " .. target:Nick())

    return true
end

function TOOL:Reload()
    if CLIENT then return true end

    local owner = self:GetOwner()
    local classes, strip = self:GetLoadout()
    local targets = EventTools.GetTargets(owner, self:GetClientNumber("skipadmins") == 1)

    for _, ply in ipairs(targets) do
        EventTools.GiveLoadout(ply, classes, strip)
    end

    owner:ChatPrint("Loadout given to players: " .. #targets)
    EventTools.Log(owner, "gave loadout to " .. #targets .. " players: " .. table.concat(classes, ", "))

    return true
end

if SERVER then return end

function TOOL.BuildCPanel(panel)
    panel:Help("Weapon and entity classes separated by spaces. Entities (armor, ammo, attachments) are spawned and picked up instantly.")
    panel:TextEntry("Items:", "event_loadout_items")
    panel:CheckBox("Strip before giving", "event_loadout_strip")
    panel:CheckBox("Skip admins (reload)", "event_loadout_skipadmins")
end
