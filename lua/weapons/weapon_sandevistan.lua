-- "addons\\loop\\lua\\weapons\\weapon_sandevistan.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--[[
    SANDEVISTAN IMPLANT (SWEP)
    Inspired by Cyberpunk: Edgerunners (credits to CD Projekt Red / Studio Trigger).

    This weapon is only the "implant item". The player just has to HAVE it in their
    inventory - it does not need to be held. The actual activation logic lives in
    lua/autorun/sandevistan.lua (console command: sandevistan_toggle).
    While it IS held, left/right click toggles the implant too.
]]

AddCSLuaFile()

SWEP.PrintName      = "Experimental Apogee Sandevistan"
SWEP.Author         = "Militech"
SWEP.Category       = "Cyberpunk"
SWEP.Instructions   = "Keep it in your inventory (no need to hold it). Press M to switch it on or off."
SWEP.Purpose        = "Freeze time for everyone but yourself."

SWEP.Spawnable      = false
SWEP.AdminOnly      = true

SWEP.Slot           = 5
SWEP.SlotPos        = 3
SWEP.Weight         = 1
SWEP.AutoSwitchTo   = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo       = false
SWEP.DrawCrosshair  = false
SWEP.UseHands       = false

SWEP.ViewModel      = "models/weapons/c_medkit.mdl" -- hidden, see PreDrawViewModel
SWEP.WorldModel     = "models/items/battery.mdl"
SWEP.HoldType       = "normal"

SWEP.Primary.ClipSize      = -1
SWEP.Primary.DefaultClip   = -1
SWEP.Primary.Automatic     = false
SWEP.Primary.Ammo          = "none"
SWEP.Secondary.ClipSize    = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic   = false
SWEP.Secondary.Ammo        = "none"

function SWEP:Initialize()
    self:SetHoldType("normal")
end

function SWEP:Deploy()
    return true
end

function SWEP:Holster()
    return true
end

function SWEP:Reload() end

function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime() + 0.6)
    self:SetNextSecondaryFire(CurTime() + 0.6)

    if SERVER and SANDEVISTAN then
        SANDEVISTAN.Toggle(self:GetOwner())
    end
end

SWEP.SecondaryAttack = SWEP.PrimaryAttack

-- Nothing visible in the hands: the implant is internal.
function SWEP:PreDrawViewModel()
    return true
end

-- Only draw the world model when it is lying on the ground.
function SWEP:DrawWorldModel()
    if IsValid(self:GetOwner()) then return end
    self:DrawModel()
end

if CLIENT then
    local CYAN = Color(48, 212, 62)
    local PALE = Color(226, 255, 226)

    function SWEP:DrawHUD()
        return
    end

    function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
        draw.SimpleText("SANDEVISTAN", "DermaDefaultBold", x + wide / 2, y + tall * 0.4,
            Color(CYAN.r, CYAN.g, CYAN.b, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("IMPLANT", "DermaDefault", x + wide / 2, y + tall * 0.6,
            Color(PALE.r, PALE.g, PALE.b, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

if CLIENT then
    hook.Add("PlayerButtonDown", "Sandevistan_DefaultKey", function(ply, button)
        if button ~= KEY_M or ply ~= LocalPlayer() or not IsFirstTimePredicted() then return end
        local bound = input.LookupKeyBinding(KEY_M)
        if bound and bound ~= "" then return end
        RunConsoleCommand("sandevistan_toggle")
    end)
end
