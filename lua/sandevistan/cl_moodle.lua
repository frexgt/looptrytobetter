-- "addons\\loop\\lua\\sandevistan\\cl_moodle.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--[[
    SANDEVISTAN - "Cyberpsychosis" moodle (client)

    Drawn with the look of the Z-City Moodles addon, which is REQUIRED: its status-icon backgrounds
    are reused, and the icon is put in the next free slot of its status column (the number of
    icons it is drawing is read from the addon itself; if that is not possible the moodle is shown in
    a second column instead).

    stage 1 (3-4 uses)  icon cyberpsychosisweak   "Cyberpsychosis"   "It's fine.. or is it?"
    stage 2 (5-6 uses)  icon cyberpsychosis       "Cyberpsychosis"   "KILL- EVERY-ONE"   (+ fury-13)

    Hover the icon with the cursor visible (C menu) to read its text, like the other moodles.

    stage 2 also shows a countdown at the top of the screen: the player has to kill somebody before
    it runs out (sandevistan_psy_kill_time, 3 minutes), otherwise they die. Every kill restarts it.
]]

local S = SANDEVISTAN
if not S then return end

local STAGES = {
    [1] = { icon = "sandevistan/cyberpsychosisweak.png", level = 2,
            title = "Cyberpsychosis", desc = "It's fine.. or is it?" },
    [2] = { icon = "sandevistan/cyberpsychosis.png",     level = 4,
            title = "Cyberpsychosis", desc = "KILL- EVERY-ONE" },
}

local mats = {}
local function mat(path)
    local m = mats[path]
    if m == nil then
        m = Material(path, "smooth")
        if not m or m:IsError() then m = false end
        mats[path] = m
    end
    return m or nil
end

local function cvarBool(name, default)
    local cv = GetConVar(name)
    if not cv then return default end
    return cv:GetBool()
end

-- How many status icons the Z-City Moodles addon is drawing right now (its local list is read
-- through the upvalues of its HUD function).
local hudFn, hudFnT = nil, 0
local function slotsUsed()
    if not hudFn or CurTime() > hudFnT then
        hudFnT = CurTime() + 2
        local t = hook.GetTable().HUDPaint
        hudFn = t and t["ZB_Health_StatusEffects"] or nil
    end
    if not isfunction(hudFn) or not debug or not debug.getupvalue then return nil end

    for i = 1, 120 do
        local name, val = debug.getupvalue(hudFn, i)
        if not name then break end
        if name == "statusEffectPositions" and istable(val) then return #val end
    end
    return nil
end

local lastStage, appearT = 0, 0

hook.Add("HUDPaint", "Sandevistan_Moodle", function()
    -- when the moodle is built into the Z-City Moodles file itself (see MOODLE_PATCH.txt) that file
    -- draws it; this separate drawing is only the fallback for an unpatched / other copy
    if SANDEVISTAN_MOODLE_PATCHED then return end

    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() then lastStage = 0 return end

    local stage = lp:GetNWInt("sandevistan_psy", 0)
    local def = STAGES[stage]
    if not def or not S.MoodlesInstalled() then lastStage = 0 return end

    -- follow the Z-City Moodles switches
    if not cvarBool("mzb_MoodleHud_enabled", true) or not cvarBool("mzb_Disable_moodle", true) then return end

    local now = CurTime()
    if stage ~= lastStage then
        lastStage = stage
        appearT = now
        surface.PlaySound("speechbad.wav") -- the same blip the other moodles make when they appear
    end

    local res     = math.Clamp(ScrH() / 1080, 0.65, 1.6)
    local size    = math.floor(58 * res)
    local spacing = math.floor(55 * res)
    local baseY   = math.floor(220 * res)
    local baseX   = ScrW() - 10 - size

    local used = slotsUsed()
    local x, y
    if used then
        x, y = baseX, baseY + used * spacing
    else
        x, y = baseX - spacing, baseY -- fallback: second column
    end

    -- arrival shake, like the other moodles
    local age = now - appearT
    if age < 1.5 then
        x = x + math.sin(age * 18) * ((1 - age) ^ 3) * 30
    end

    -- stage 2 breathes
    local pulse = stage == 2 and (1 + 0.07 * math.sin(now * 6)) or 1
    local ds = size * pulse
    local dx, dy = x - (ds - size) / 2, y - (ds - size) / 2

    local alt = cvarBool("mzb_nopixelicons", false)
    local bg = mat("vgui/hud/status_level" .. def.level .. "_bg" .. (alt and "alt" or "") .. ".png")
    if bg then
        surface.SetDrawColor(255, 255, 255, 220)
        surface.SetMaterial(bg)
        surface.DrawTexturedRect(dx, dy, ds, ds)
    else
        surface.SetDrawColor(stage == 2 and 180 or 255, stage == 2 and 30 or 140, stage == 2 and 30 or 40, 220)
        surface.DrawRect(dx, dy, ds, ds)
    end

    local icon = mat(def.icon)
    if icon then
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(icon)
        surface.DrawTexturedRect(dx + 2, dy + 2, ds - 4, ds - 4)
    end

    -- tooltip (cursor visible, e.g. C menu), same style as the Z-City Moodles tooltips
    local mx, my = gui.MouseX(), gui.MouseY()
    if (mx ~= 0 or my ~= 0) and mx >= x and mx <= x + size and my >= y and my <= y + size then
        local titleFont, descFont = "DermaDefaultBold", "DermaDefault"

        surface.SetFont(titleFont)
        local tw, th = surface.GetTextSize(def.title)
        surface.SetFont(descFont)
        local dw, dh = surface.GetTextSize(def.desc)

        local pad, gap = 10, 4
        local w = math.max(tw, dw) + pad * 2
        local h = th + dh + gap + pad * 2
        local bx = math.max(10, x - w - 10)
        local by = math.Clamp(y + (size - h) / 2, 10, ScrH() - h - 10)

        surface.SetDrawColor(25, 25, 35, 240)
        surface.DrawRect(bx, by, w, h)
        surface.SetDrawColor(255, 50, 50, 255)
        surface.DrawOutlinedRect(bx, by, w, h)

        draw.SimpleText(def.title, titleFont, bx + pad, by + pad, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(def.desc, descFont, bx + pad, by + pad + th + gap, Color(200, 200, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end)

-- MAX Cyberpsychosis: the player has to kill somebody before this runs out, or they die.
-- The server sends the deadline as a CurTime() stamp (sandevistan_killby); it restarts on every kill.
-- Independent of the Z-City Moodles patch, so it is drawn in both cases.
hook.Add("HUDPaint", "Sandevistan_KillTimer", function()
    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() then return end
    if lp:GetNWInt("sandevistan_psy", 0) < 2 then return end

    local by = lp:GetNWFloat("sandevistan_killby", 0)
    if by <= 0 then return end

    local left = math.max(0, by - CurTime())
    local urgent = left <= 30
    local pulse = urgent and (0.55 + 0.45 * math.sin(RealTime() * 10)) or 1

    local w, h = ScrW(), ScrH()
    local x = w / 2
    local y = math.floor(h * 0.07)
    local col = urgent and Color(255, 50, 50, 255 * pulse) or Color(255, 120, 120, 235)

    draw.SimpleTextOutlined("KILL SOMEBODY", "Sandevistan_Small", x, y, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, Color(0, 0, 0, 200))
    draw.SimpleTextOutlined(string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60)), "Sandevistan_Big", x, y, col,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 200))
end)

if not S.MoodlesInstalled() then
    timer.Simple(5, function()
        MsgC(Color(255, 90, 90), "[Sandevistan] REQUIRED addon 'Z-City Moodles' is not installed: the Cyberpsychosis moodle will not show.\n")
    end)
end
