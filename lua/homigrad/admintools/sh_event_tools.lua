-- "addons\\loop\\lua\\homigrad\\admintools\\sh_event_tools.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
EventTools = EventTools or {}
EventTools.Markers = EventTools.Markers or {}
EventTools.Spawns = EventTools.Spawns or {}

local function HasAccess(ply)
    if not IsValid(ply) then return false end
    if ply.ZCTools_GetAccess then return ply:ZCTools_GetAccess() end

    return ply:IsAdmin()
end

EventTools.HasAccess = HasAccess

hook.Add("CanTool", "EventTools_Access", function(ply, tr, toolname)
    if string.StartWith(toolname, "event_") and not HasAccess(ply) then return false end
end)

function EventTools.GetPlayer(ent)
    if not IsValid(ent) then return end
    if ent:IsPlayer() then return ent end

    local owner = hg and hg.RagdollOwner and hg.RagdollOwner(ent)
    if IsValid(owner) and owner:IsPlayer() then return owner end
end

function EventTools.IsTargetable(ply, owner, skipAdmins)
    if not IsValid(ply) or not ply:Alive() then return false end
    if ply == owner then return false end
    if TEAM_SPECTATOR and ply:Team() == TEAM_SPECTATOR then return false end
    if skipAdmins and ply:IsAdmin() then return false end

    return true
end

function EventTools.GetTargets(owner, skipAdmins, pos, radius)
    local targets = {}
    local radSqr = radius and radius * radius

    for _, ply in player.Iterator() do
        if not EventTools.IsTargetable(ply, owner, skipAdmins) then continue end

        if pos then
            local plyPos = IsValid(ply.FakeRagdoll) and ply.FakeRagdoll:GetPos() or ply:GetPos()
            if plyPos:DistToSqr(pos) > radSqr then continue end
        end

        targets[#targets + 1] = ply
    end

    return targets
end

function EventTools.GetGroup(ply)
    local group = ply:GetNW2String("EventSpawnGroup", "")
    return group ~= "" and group or nil
end

function EventTools.GroupColor(group)
    if group == "default" then return Color(255, 255, 255) end

    return HSVToColor(tonumber(util.CRC(group)) % 360, 0.7, 1)
end

function EventTools.SanitizeGroup(group)
    group = string.lower(string.Trim(group or ""))
    group = string.gsub(group, "[^%w_%-]", "")

    return string.sub(group, 1, 32)
end

if CLIENT then
    surface.CreateFont("EventTools_Announce", {
        font = "Faustina",
        size = 64,
        extended = true,
        weight = 650,
        antialias = true,
        italic = true
    })

    surface.CreateFont("EventTools_Marker", {
        font = "Roboto",
        size = 20,
        extended = true,
        weight = 600,
        antialias = true
    })

    local color_shadow = Color(0, 0, 0, 200)

    net.Receive("EventTools_Announce", function()
        local text = net.ReadString()
        local duration = net.ReadFloat()
        local clr = net.ReadColor(false)
        local start = CurTime()

        chat.AddText(clr, "[Event] ", color_white, text)
        surface.PlaySound("buttons/blip1.wav")

        hook.Add("HUDPaint", "EventTools_Announce", function()
            local t = CurTime() - start
            if t > duration then hook.Remove("HUDPaint", "EventTools_Announce") return end

            local alpha = math.min(t * 2, 1, (duration - t) * 2) * 255
            local x, y = ScrW() * 0.5, ScrH() * 0.25

            draw.SimpleText(text, "EventTools_Announce", x + 3, y + 3, ColorAlpha(color_shadow, alpha * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(text, "EventTools_Announce", x, y, ColorAlpha(clr, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end)
    end)

    net.Receive("EventTools_TimerStop", function()
        hook.Remove("HUDPaint", "HG_AT_Timer")
    end)

    net.Receive("EventTools_Markers", function()
        local markers = {}
        for i = 1, net.ReadUInt(8) do
            markers[i] = {
                pos = net.ReadVector(),
                text = net.ReadString(),
                color = net.ReadColor(false)
            }
        end
        EventTools.Markers = markers
    end)

    net.Receive("EventTools_Spawns", function()
        local spawns = {}
        for _ = 1, net.ReadUInt(8) do
            local group = net.ReadString()
            local points = {}
            for i = 1, net.ReadUInt(8) do
                points[i] = { pos = net.ReadVector(), ang = net.ReadAngle() }
            end
            spawns[group] = points
        end
        EventTools.Spawns = spawns
    end)

    hook.Add("HUDPaint", "EventTools_Markers", function()
        local markers = EventTools.Markers
        if #markers == 0 then return end

        local eyePos = EyePos()
        local sw, sh = ScrW(), ScrH()

        for _, marker in ipairs(markers) do
            local scr = marker.pos:ToScreen()
            if not scr.visible then continue end

            local x, y = math.Clamp(scr.x, 40, sw - 40), math.Clamp(scr.y, 40, sh - 40)
            local dist = math.Round(eyePos:Distance(marker.pos) * 0.01905) .. " m"

            draw.RoundedBox(4, x - 6, y - 6, 12, 12, marker.color)
            draw.SimpleText(marker.text, "EventTools_Marker", x + 1, y - 9, color_shadow, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(marker.text, "EventTools_Marker", x, y - 10, marker.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
            draw.SimpleText(dist, "EventTools_Marker", x + 1, y + 11, color_shadow, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            draw.SimpleText(dist, "EventTools_Marker", x, y + 10, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    end)

    return
end

util.AddNetworkString("EventTools_Announce")
util.AddNetworkString("EventTools_TimerStop")
util.AddNetworkString("EventTools_Markers")
util.AddNetworkString("EventTools_Spawns")

function EventTools.Log(ply, str)
    print("[Event] " .. tostring(IsValid(ply) and ply:Nick() or ply) .. " " .. str)
end

function EventTools.Announce(text, duration, clr)
    net.Start("EventTools_Announce")
        net.WriteString(text)
        net.WriteFloat(duration)
        net.WriteColor(clr or color_white, false)
    net.Broadcast()
end

function EventTools.StopTimer()
    net.Start("EventTools_TimerStop")
    net.Broadcast()
end

function EventTools.SyncMarkers(target)
    net.Start("EventTools_Markers")
        net.WriteUInt(#EventTools.Markers, 8)
        for _, marker in ipairs(EventTools.Markers) do
            net.WriteVector(marker.pos)
            net.WriteString(marker.text)
            net.WriteColor(marker.color, false)
        end
    if IsValid(target) then
        net.Send(target)
    else
        net.Broadcast()
    end
end

local function GetAdmins()
    local admins = {}
    for _, ply in player.Iterator() do
        if HasAccess(ply) then admins[#admins + 1] = ply end
    end

    return admins
end

function EventTools.SyncSpawns(target)
    net.Start("EventTools_Spawns")
        net.WriteUInt(table.Count(EventTools.Spawns), 8)
        for group, points in pairs(EventTools.Spawns) do
            net.WriteString(group)
            net.WriteUInt(#points, 8)
            for _, point in ipairs(points) do
                net.WriteVector(point.pos)
                net.WriteAngle(point.ang)
            end
        end
    net.Send(IsValid(target) and target or GetAdmins())
end

local function SpawnsFile()
    return "event_tools/spawns_" .. game.GetMap() .. ".json"
end

function EventTools.SaveSpawns()
    file.CreateDir("event_tools")

    local data = {}
    for group, points in pairs(EventTools.Spawns) do
        data[group] = {}
        for i, point in ipairs(points) do
            data[group][i] = { point.pos.x, point.pos.y, point.pos.z, point.ang.y }
        end
    end

    file.Write(SpawnsFile(), util.TableToJSON(data))
end

function EventTools.LoadSpawns()
    EventTools.Spawns = {}

    local data = file.Exists(SpawnsFile(), "DATA") and util.JSONToTable(file.Read(SpawnsFile(), "DATA") or "")
    if not data then return end

    for group, points in pairs(data) do
        local loaded = {}
        for i, point in ipairs(points) do
            loaded[i] = { pos = Vector(point[1], point[2], point[3]), ang = Angle(0, point[4], 0) }
        end
        EventTools.Spawns[group] = loaded
    end
end

function EventTools.SpawnsChanged()
    for group, points in pairs(EventTools.Spawns) do
        if #points == 0 then EventTools.Spawns[group] = nil end
    end

    EventTools.SaveSpawns()
    EventTools.SyncSpawns()
end

hook.Add("InitPostEntity", "EventTools_Spawns", EventTools.LoadSpawns)

hook.Add("PlayerInitialSpawn", "EventTools_Sync", function(ply)
    timer.Simple(5, function()
        if not IsValid(ply) then return end

        EventTools.SyncMarkers(ply)
        if HasAccess(ply) then EventTools.SyncSpawns(ply) end
    end)
end)

hook.Add("PostCleanupMap", "EventTools_Markers", function()
    EventTools.Markers = {}
    EventTools.SyncMarkers()
end)

function EventTools.Teleport(ply, pos, ang)
    if ply:InVehicle() then ply:ExitVehicle() end

    if IsValid(ply.FakeRagdoll) and hg and hg.FakeUp then
        hg.FakeUp(ply, true, true)
    end

    local rag = ply.FakeRagdoll
    if IsValid(rag) then
        local offset = pos + Vector(0, 0, 16) - rag:GetPos()
        for i = 0, rag:GetPhysicsObjectCount() - 1 do
            local phys = rag:GetPhysicsObjectNum(i)
            if IsValid(phys) then
                phys:SetPos(phys:GetPos() + offset)
                phys:SetVelocity(vector_origin)
            end
        end
    end

    ply:SetPos(pos)
    ply:SetLocalVelocity(vector_origin)
    if ang then ply:SetEyeAngles(Angle(0, ang.y, 0)) end
end

local hullMins, hullMaxs = Vector(-16, -16, 0), Vector(16, 16, 72)

function EventTools.SpreadPositions(center, count)
    local positions = {}
    local ring, step = 0, 0

    while #positions < count and ring < 12 do
        local perRing = ring == 0 and 1 or ring * 6
        local radius = ring * 48
        local ang = (step / perRing) * math.pi * 2
        local pos = center + Vector(math.cos(ang) * radius, math.sin(ang) * radius, 0)

        local wallTr = util.TraceLine({
            start = center + Vector(0, 0, 32),
            endpos = pos + Vector(0, 0, 32),
            mask = MASK_PLAYERSOLID_BRUSHONLY
        })

        local tr = not wallTr.Hit and util.TraceHull({
            start = pos + Vector(0, 0, 24),
            endpos = pos - Vector(0, 0, 64),
            mins = hullMins,
            maxs = hullMaxs,
            mask = MASK_PLAYERSOLID
        })

        if tr and not tr.StartSolid and tr.Hit then
            positions[#positions + 1] = tr.HitPos
        end

        step = step + 1
        if step >= perRing then
            step = 0
            ring = ring + 1
        end
    end

    for i = #positions + 1, count do
        positions[i] = center
    end

    return positions
end

function EventTools.GetSpawnGroup(ply)
    local group = EventTools.GetGroup(ply) or "default"
    if EventTools.Spawns[group] then return group end
end

function EventTools.SendToSpawns(players)
    local perPoint = {}

    for _, ply in ipairs(players) do
        local group = EventTools.GetSpawnGroup(ply)
        if not group then continue end

        local points = EventTools.Spawns[group]
        local point = points[math.random(#points)]
        perPoint[point] = perPoint[point] or {}
        table.insert(perPoint[point], ply)
    end

    local count = 0
    for point, plys in pairs(perPoint) do
        local positions = EventTools.SpreadPositions(point.pos, #plys)
        for i, ply in ipairs(plys) do
            EventTools.Teleport(ply, positions[i], point.ang)
            count = count + 1
        end
    end

    return count
end

SetGlobalBool("EventSpawnAuto", false)

hook.Add("PlayerSpawn", "EventTools_Spawns", function(ply)
    if not GetGlobalBool("EventSpawnAuto") then return end

    timer.Simple(0.2, function()
        if IsValid(ply) and ply:Alive() then EventTools.SendToSpawns({ ply }) end
    end)
end)

local function GiveItem(ply, class)
    if weapons.GetStored(class) then
        local wep = ply:Give(class)
        return IsValid(wep) or ply:HasWeapon(class)
    end

    if not scripted_ents.GetStored(class) then return false end

    local ent = ents.Create(class)
    if not IsValid(ent) then return false end

    ent:SetPos(ply:GetPos() + Vector(0, 0, 40))
    ent:Spawn()
    ent:Use(ply, ply)

    return true
end

function EventTools.GiveLoadout(ply, classes, strip)
    if strip then
        ply:StripWeapons()
        ply:Give("weapon_hands_sh")
    end

    ply:SetSuppressPickupNotices(true)
    for _, class in ipairs(classes) do
        GiveItem(ply, class)
    end
    ply:SetSuppressPickupNotices(false)
end

function EventTools.ParseClasses(str)
    local classes = {}
    for class in string.gmatch(str or "", "[%w_%.%-/]+") do
        classes[#classes + 1] = class
    end

    return classes
end

concommand.Add("event_spawn_cmd", function(ply, _, args)
    if IsValid(ply) and not HasAccess(ply) then return end

    local action = args[1]
    local group = EventTools.SanitizeGroup(args[2])

    if action == "auto" then
        SetGlobalBool("EventSpawnAuto", tobool(args[2]))
        EventTools.Log(ply, "set auto spawn teleport to " .. tostring(GetGlobalBool("EventSpawnAuto")))
    elseif action == "assign_rest" and group ~= "" then
        local count = 0
        for _, target in player.Iterator() do
            if EventTools.GetGroup(target) or target:IsAdmin() then continue end
            target:SetNW2String("EventSpawnGroup", group)
            count = count + 1
        end
        EventTools.Log(ply, "assigned " .. count .. " players to group " .. group)
    elseif action == "assign_split" then
        local groups = {}
        for i = 2, #args do
            local g = EventTools.SanitizeGroup(args[i])
            if g ~= "" then groups[#groups + 1] = g end
        end
        if #groups == 0 then return end

        local targets = {}
        for _, target in player.Iterator() do
            if not target:IsAdmin() then targets[#targets + 1] = target end
        end
        table.Shuffle(targets)

        for i, target in ipairs(targets) do
            target:SetNW2String("EventSpawnGroup", groups[(i - 1) % #groups + 1])
        end
        EventTools.Log(ply, "split " .. #targets .. " players into " .. table.concat(groups, ", "))
    elseif action == "unassign_all" then
        for _, target in player.Iterator() do
            target:SetNW2String("EventSpawnGroup", "")
        end
        EventTools.Log(ply, "cleared all spawn groups")
    elseif action == "clear_group" and group ~= "" then
        EventTools.Spawns[group] = nil
        EventTools.SpawnsChanged()
        EventTools.Log(ply, "cleared spawn points of group " .. group)
    end
end)
