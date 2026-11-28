-- "addons\\loop\\lua\\autorun\\sandevistan.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--[[
    SANDEVISTAN IMPLANT  -  Garry's Mod (GLua)
    Inspired by Cyberpunk: Edgerunners (credits to CD Projekt Red / Studio Trigger).
    Visual style, glitch effect and transition sounds are built from the BLACKWALL addon assets.

    HOW IT WORKS (time-stop version)
      * The user needs the "Sandevistan Implant" SWEP (weapon_sandevistan) in their inventory.
        They do NOT have to hold it. Bind a key:   bind v sandevistan_toggle
      * While active, the user moves normally and everybody else is frozen:
          - other players cannot move or aim, and their screens show a frozen glitch frame
          - NPCs, NextBots, physics props, vehicles and in-flight projectiles are frozen
          - props that appear (or get unfrozen) while time is stopped are frozen too
          - EVERY bullet (yours included) is held in mid-air and deals no damage; when the implant
            turns off they are all fired from the weapon as normal bullets
      * A frozen player who owns an implant can switch it on too: that frees them (and their screen)
        but it is NOT a second time-stop: it freezes nothing more. There is one time stop and it lasts
        as long as ANY user is left. Every user has their own time limit and cooldown and can switch
        THEIR implant off independently of the others (bind / fire the SWEP again); they are frozen
        like everybody else from then on. If the user who started it switches off first, the time
        stop is handed to one of the others. Time resumes when the last user is off.
      * Z-City: nobody EXCEPT the user(s) can stand up from "fake" while the implant is on; the user
        can enter and leave fake freely.
      * Flying NPCs (manhacks, scanners, helicopters, combine gunships / dropships, VJ / DrG flyers)
        are held in place and released with zero velocity; held hits give them no push (never flung)
      * AI is switched off per entity while it is on (NPCs, NextBots, mod / custom enemies: their engine
        AI is frozen and their think function is held) and put back afterwards. The global ai_disabled
        convar is NOT used any more - changing it printed a server message in everybody's chat.
      * Explosives (grenades, grenade-launcher rounds, anything with a fuse): their internal clock is
        stopped while time is stopped, so the fuse only starts running down after it turns off.
        Z-City grenades (RGD-5, F1, M67, Type 59, pipe bomb, flashbang, smoke, Combine frag...) keep
        the fuse as ent.timer (the time the spoon came off) - that stamp is held, and so is the
        SpoonTime of a grenade that is being cooked in somebody's hand.
      * REQUIRES the "Z-City Moodles" addon. Using the normal (non-admin) implant 3-4 times gives the
        "Cyberpsychosis" moodle, 5-6 times turns it into the full version (MAX) and gives the fury-13
        effect. It resets when the player dies.
      * MAX Cyberpsychosis: the player has NO cooldown on the implant (the time limit still applies)
        and has to KILL somebody (any player OR any NPC / NextBot) every 3 minutes
        (sandevistan_psy_kill_time) or they die. The countdown is on their HUD and restarts with
        every kill. It keeps running while time is stopped, but a death that falls due then waits
        until the implant turns off, so the hits they landed meanwhile (held) are counted first.
      * Running out of the kill clock is NOT instant death any more. The cyberpsycho collapses into
        Z-City's fake (ragdoll) body, loses control of it, and their hands are pulled up to their
        shoulders (Z-City's shadow control, with tremors and spasms that get worse) while glitch
        effects and glitch sounds (sound/sandevistan/psychoglitch.wav) take over their screen.
        sandevistan_psy_death_time (12) seconds later they die. A kill no longer saves them, the
        implant is dead, and they cannot get up. (cl_psyfx.lua draws the screen, the sounds are client side.)
      * MAX Cyberpsychosis + implant on: sound/sandevistan/runneredge.wav plays for that player. When the
        implant goes off it pauses and remembers the exact position; the next use carries on from
        there (client side, see sandevistan/cl_song.lua; you supply the file).
      * ANY kill counts for the clock - players, bots, NPCs, NextBots and custom enemies from any mod, by
        gun, melee, explosive, grenade or mine, with the implant on or off. The killer is traced through
        the weapon / projectile / mine to its owner; every non-prop entity the player hurts is watched
        (see S.killWatch), so enemies that die by their own code count too.
      * WEAK Cyberpsychosis: about once a minute a Z-City footstep is heard in ONE ear (left or right,
        random) - client side, cl_psyfx.lua.
      * Using the implant 3 times within 90 seconds (sandevistan_droplet_uses / sandevistan_droplet_window,
        sliding window, works with or without cyberpsychosis) makes the user vomit blood with Z-City's own
        vomit (hg.organism.Vomit). The count starts over after it. Console test: sandevistan_vomit.
      * A MAX cyberpsycho never stays out cold: the moment Z-City's organism puts them into
        unconsciousness their ORGANISM is reset with Z-City's own hg.organism.Clear (the cyberpsychosis,
        its kill clock and fury-13 are kept), and they come back with an electric zap sound and a
        second of screen bloom, and their implant switches itself on.
      * Standing up from Z-City's fake (ragdoll), also during a time stop, does not cure the
        cyberpsychosis (the "Fake Up" hook protects it).
      * Immunosuppressants (weapon_immunosuppressants, "ZCity Medicine"): cure the WEAK stage; a few
        seconds later the patient vomits blood (S.VomitBlood). No effect on MAX.
      * Z-City explosives - Improvised Explosive Device, breach charge, SLAM, Claymore - do not
        explode while the implant is on. Detonations asked for meanwhile (detonator, detonate key,
        damage, a chain reaction) are queued and fire when it turns off; the SLAM / Claymore
        proximity scan is ignored meanwhile and works again as soon as time resumes; the breach
        charge countdown is held.
      * Sounds made while it is on are held and play when it turns off.
      * weapon_sandevistan_admin (admins only): no cooldown, no time limit, stays on until the
        player presses the bind / fires the SWEP again.
      * Frozen players cannot turn, shoot, kick, use, switch weapons, spawn or do anything else, and
        get the engine freeze applied on top (the same freeze admins apply to a player). All of it
        is lifted the moment they switch their own implant on.
      * Hits (fists, kicks, melee, anything a player or NPC does to something) are held and deal no
        damage while the implant is on; they are applied when it turns off. Because of that, wounds,
        bleeding and dismemberment they cause only start then. Bleeding that already exists is paused
        and resumes when the implant turns off.
      * There is NO time dilation any more (game.SetTimeScale is never touched).

    Server ConVars:
      sandevistan_duration            (10)  seconds it stays on, 0 = until switched off manually
      sandevistan_cooldown            (15)  seconds before the same player can use it again
      sandevistan_adminonly           (0)   1 = only admins can use it
      sandevistan_freeze_world        (1)   0 = only freeze players (leave NPCs/props/projectiles alone)
      sandevistan_hold_hits           (1)   0 = let fists/kicks/melee deal damage normally
      sandevistan_disable_ai          (1)   0 = leave NPC AI alone
      sandevistan_hold_sounds         (1)   0 = sounds play normally while it is on
      sandevistan_freeze_clocks       (1)   0 = leave grenade fuses / entity timers running
      sandevistan_psychosis           (1)   0 = no Cyberpsychosis moodle / fury-13
      sandevistan_psy_kill_time       (180) MAX Cyberpsychosis: seconds to kill somebody (0 = no deadline)
      sandevistan_psy_death_time      (12)  seconds the collapse lasts before the cyberpsycho dies (0 = die at once)

    Client ConVars:
      sandevistan_volume (0.8)   sandevistan_fx (1)
      sandevistan_psy_glitch (1)   sandevistan_psy_glitch_volume (0.8)   (the dying screen / sounds)
]]

AddCSLuaFile()
AddCSLuaFile("sandevistan/cl_visuals.lua")
AddCSLuaFile("sandevistan/cl_moodle.lua")
AddCSLuaFile("sandevistan/cl_song.lua")
AddCSLuaFile("sandevistan/cl_psyfx.lua")

SANDEVISTAN = SANDEVISTAN or {}
local S = SANDEVISTAN

S.WEAPON = "weapon_sandevistan"
S.WEAPON_ADMIN = "weapon_sandevistan_admin"

local FLAGS = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY)
S.cvDuration   = CreateConVar("sandevistan_duration", "10", FLAGS, "Seconds the implant stays active (0 = until switched off)", 0, 300)
S.cvCooldown   = CreateConVar("sandevistan_cooldown", "0", FLAGS, "Cooldown in seconds", 0, 300)
S.cvAdminOnly  = CreateConVar("sandevistan_adminonly", "0", FLAGS, "Only admins may use it", 0, 1)
S.cvFreezeWorld = CreateConVar("sandevistan_freeze_world", "1", FLAGS, "Freeze NPCs, props and projectiles too", 0, 1)
S.cvDisableAI  = CreateConVar("sandevistan_disable_ai", "1", FLAGS, "Freeze NPC / NextBot / custom enemy AI while the implant is on", 0, 1)
S.cvFreezeClocks = CreateConVar("sandevistan_freeze_clocks", "1", FLAGS, "Stop grenade fuses and other entity timers while time is stopped", 0, 1)
S.cvPsychosis  = CreateConVar("sandevistan_psychosis", "0", FLAGS, "Repeated use of the implant gives the Cyberpsychosis moodle and fury-13", 0, 1)
S.cvHoldSounds = CreateConVar("sandevistan_hold_sounds", "1", FLAGS, "Hold sounds until the implant turns off", 0, 1)
S.cvHoldHits   = CreateConVar("sandevistan_hold_hits", "1", FLAGS, "Hold fist/kick/melee and other player-caused damage until the implant turns off", 0, 1)
S.cvDropUses   = CreateConVar("sandevistan_droplet_uses", "0", FLAGS, "Using the implant this many times within sandevistan_droplet_window seconds makes the user vomit blood with Z-City's vomit (0 = never)", 0, 50)
S.cvDropWindow = CreateConVar("sandevistan_droplet_window", "90", FLAGS, "Seconds in which the uses are counted for the blood vomit", 1, 3600)
S.cvKillTime   = CreateConVar("sandevistan_psy_kill_time", "180", FLAGS, "MAX Cyberpsychosis: seconds the player has to kill somebody before they die (0 = no deadline)", 0, 3600)
S.cvDeathTime  = CreateConVar("sandevistan_psy_death_time", "12", FLAGS, "MAX Cyberpsychosis: seconds the collapse (ragdoll, hands on shoulders, screen glitches) lasts before the player dies (0 = die at once)", 0, 120)

--------------------------------------------------------------------------------
-- SHARED HELPERS
--------------------------------------------------------------------------------
-- The main user is networked through a global entity so every realm agrees.
function S.GetUser()
    local u = GetGlobalEntity("sandevistan_user")
    if IsValid(u) and u:IsPlayer() then return u end
    return nil
end

function S.IsActive()
    return S.GetUser() ~= nil
end

-- A user is the main user or a "freed" player (a victim who switched their own implant on).
function S.IsUser(ply)
    if not IsValid(ply) or not ply:IsPlayer() or not S.IsActive() then return false end
    return ply == S.GetUser() or ply:GetNWBool("sandevistan_free", false)
end

-- Main user first, then every freed player.
function S.GetUsers()
    local out = {}
    local u = S.GetUser()
    if not u then return out end

    out[1] = u
    for _, p in ipairs(player.GetAll()) do
        if p ~= u and p:GetNWBool("sandevistan_free", false) then
            out[#out + 1] = p
        end
    end
    return out
end

-- The admin implant only counts for admins: no cooldown, no time limit.
function S.HasAdminImplant(ply)
    return IsValid(ply) and ply:IsPlayer() and ply:IsAdmin() and ply:HasWeapon(S.WEAPON_ADMIN)
end

-- The "Z-City Moodles" addon is required (the Cyberpsychosis moodle is drawn with its look).
-- Workshop id taken from the file name of the copy you sent (3683079310_zcitymoodles.zip).
S.MOODLES_WORKSHOP_ID = "3683079310"

-- Paste the Workshop ID of THIS addon here after publishing it (the number at the end of its Workshop
-- URL). Servers then make clients download it from the Workshop instead of sending the files one by one.
S.OWN_WORKSHOP_ID = ""

function S.MoodlesInstalled()
    if S._moodles == nil then
        S._moodles = file.Exists("lua/autorun/moodle.lua", "GAME")
    end
    return S._moodles
end

function S.HasImplant(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if ply:HasWeapon(S.WEAPON) or S.HasAdminImplant(ply) then return true end

    if ply.mtdmSand then return true end

    return istable(ply.armors) and ply.armors.implant == "sandevistan"
end

-- MAX Cyberpsychosis (stage 2): no cooldown on the implant.
function S.NoCooldown(ply)
    return IsValid(ply) and ply:IsPlayer() and ply:GetNWInt("sandevistan_psy", 0) >= 2
end

-- A "frozen player" is any living player who is not a user while it is active.
function S.IsFrozenPlayer(ply)
    return S.IsActive() and IsValid(ply) and ply:IsPlayer() and ply:Alive() and not S.IsUser(ply)
end

-- Z-City: the ragdoll a player controls while they are in "fake" (nil when they are not).
function S.GetFakeRagdoll(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end

    local rag = ply.FakeRagdoll
    if not IsValid(rag) then rag = ply:GetNWEntity("FakeRagdoll") end
    if not IsValid(rag) then rag = ply.fakeragdoll end
    if not IsValid(rag) and hg and isfunction(hg.GetCurrentCharacter) then
        local ok, c = pcall(hg.GetCurrentCharacter, ply)
        if ok and IsValid(c) and c ~= ply then rag = c end
    end

    if IsValid(rag) and rag:IsRagdoll() then return rag end
    return nil
end

function S.InFake(ply)
    return S.GetFakeRagdoll(ply) ~= nil
end

--------------------------------------------------------------------------------
-- SHARED: freeze player movement and animation (runs in prediction on clients too)
--------------------------------------------------------------------------------
local MOVE_KEYS = bit.bor(IN_JUMP, IN_FORWARD, IN_BACK, IN_MOVELEFT, IN_MOVERIGHT)

hook.Add("SetupMove", "Sandevistan_LockMove", function(ply, mv, cmd)
    if S.IsFrozenPlayer(ply) then
        if not ply.SandPos then
            ply.SandPos = mv:GetOrigin()
            ply.SandVel = mv:GetVelocity()
        end

        mv:SetVelocity(vector_origin)
        mv:SetMaxSpeed(0)
        mv:SetMaxClientSpeed(0)
        mv:SetForwardSpeed(0)
        mv:SetSideSpeed(0)
        mv:SetUpSpeed(0)

        local buttons = mv:GetButtons()
        local strip = MOVE_KEYS
        if ply:Crouching() then
            buttons = bit.bor(buttons, IN_DUCK) -- keep crouched players crouched
        else
            strip = bit.bor(strip, IN_DUCK)
        end
        mv:SetButtons(bit.band(buttons, bit.bnot(strip)))
    elseif ply.SandPos then
        -- Time resumes (or the player freed themselves): hand back the momentum they had.
        -- A player in Z-City fake is carried by their ragdoll; giving the hidden player entity
        -- the old momentum is what threw it away from the body, so it gets none.
        if ply.SandVel and not S.InFake(ply) then
            mv:SetVelocity(ply.SandVel)
        elseif S.InFake(ply) then
            mv:SetVelocity(vector_origin)
        end
        ply.SandPos, ply.SandVel = nil, nil
    end
end)

-- Gravity would otherwise drag a frozen player down a few units per second.
hook.Add("FinishMove", "Sandevistan_LockPos", function(ply, mv)
    if ply.SandPos and S.IsFrozenPlayer(ply) then
        mv:SetOrigin(ply.SandPos)
        mv:SetVelocity(vector_origin)
    end
end)

-- Frozen players cannot turn: view angles, mouse and turn keys are locked.
hook.Add("StartCommand", "Sandevistan_LockAim", function(ply, cmd)
    if S.IsFrozenPlayer(ply) then
        if not ply.SandAng then ply.SandAng = cmd:GetViewAngles() end
        cmd:SetViewAngles(ply.SandAng)
        cmd:SetMouseX(0)
        cmd:SetMouseY(0)
        cmd:ClearButtons()   -- no attack, kick, use, reload, turn keys...
        cmd:ClearMovement()
        cmd:SetImpulse(0)
    elseif ply.SandAng then
        ply.SandAng = nil
    end
end)

-- No footsteps while time is stopped (they are dropped, not replayed: a burst of them is just noise).
hook.Add("PlayerFootstep", "Sandevistan_NoSteps", function()
    if S.IsActive() then return true end
end)

-- Hold the pose mid-stride.
hook.Add("UpdateAnimation", "Sandevistan_FreezeAnim", function(ply)
    if S.IsFrozenPlayer(ply) then
        ply:SetPlaybackRate(0)
        return true
    end
end)

--------------------------------------------------------------------------------
-- SERVER
--------------------------------------------------------------------------------
if SERVER then
    util.AddNetworkString("Sandevistan_State")
    util.AddNetworkString("Sandevistan_Bullet")
    util.AddNetworkString("Sandevistan_Counter")
    util.AddNetworkString("Sandevistan_Sound")
    util.AddNetworkString("Sandevistan_Revive")

    if S.OWN_WORKSHOP_ID ~= "" then resource.AddWorkshop(S.OWN_WORKSHOP_ID) end

    resource.AddFile("materials/sandevistan/point.png")
    resource.AddFile("materials/sandevistan/haze.png")
    resource.AddFile("materials/sandevistan/square.png")
    resource.AddFile("sound/sandevistan/enter.wav")
    resource.AddFile("sound/sandevistan/exit.wav")
    resource.AddFile("sound/sandevistan/psychoglitch.wav")
    resource.AddFile("materials/sandevistan/cyberpsychosisweak.png")
    resource.AddFile("materials/sandevistan/cyberpsychosis.png")
    -- the song is supplied by the server owner (sound/sandevistan/runneredge.wav): sent to clients when present
    if file.Exists("sound/sandevistan/runneredge.wav", "GAME") then
        resource.AddFile("sound/sandevistan/runneredge.wav")
    else
        MsgC(Color(255, 150, 60), "[Sandevistan] sound/sandevistan/runneredge.wav is missing: the MAX Cyberpsychosis song will not play until you add it.\n")
    end

    -- Z-City Moodles is a required addon: make clients download it, and complain loudly if missing.
    resource.AddWorkshop(S.MOODLES_WORKSHOP_ID)
    if not S.MoodlesInstalled() then
        MsgC(Color(255, 90, 90), "[Sandevistan] REQUIRED addon 'Z-City Moodles' is not installed on this server: ",
            "the Cyberpsychosis moodle and fury-13 are disabled until it is.\n")
    end

    -- State lives on the global table so a lua refresh does not orphan frozen entities.
    S.frozen    = S.frozen    or {}   -- [entity] = restore info
    S.held      = S.held      or {}   -- suspended bullets
    S.cooldowns = S.cooldowns or {}   -- [key] = SysTime when usable again
    S.counters  = S.counters  or {}   -- [player] = true (every user except the main one)
    S.userEnd   = S.userEnd   or {}   -- [player] = SysTime their own implant runs out (none = no limit)
    S.fakeSeen  = S.fakeSeen  or {}   -- [player] = true (seen in Z-City fake while the implant is on)
    S.fakeGone  = S.fakeGone  or {}   -- [player] = SysTime they were first seen out of fake
    S.heldSounds = S.heldSounds or {}       -- sounds waiting for the implant to turn off
    S.heldSoundCount = S.heldSoundCount or {}
    S.sndSeen = S.sndSeen or { server = {}, client = {} } -- how many times each side heard a sound
    S.replayingSound = false
    S.frozenPlayers = S.frozenPlayers or {} -- [player] = true (players WE put the engine freeze on)
    S.bleedFields   = S.bleedFields   or {} -- { {table, key}, ... } numeric "bleed" fields of every organism
    S.heldDamage = S.heldDamage or {} -- hits waiting for the implant to turn off
    S.bleedSaved = S.bleedSaved or {} -- [table] = { key = paused bleeding value }
    S.grace      = S.grace      or {} -- [entity] = SysTime until which falls/crushes are ignored
    S.replayingDamage = false
    S.activeUser = S.activeUser
    S.replaying  = false

    local MAX_HELD  = 1000
    local MAX_RANGE = 56756

    local function cooldownKey(ply)
        return ply:SteamID64() or ("ent" .. ply:EntIndex())
    end

    -- Messages to a player go through Z-City's notification system (the typewriter text at the bottom
    -- middle of the screen), not the chat. A player at MAX Cyberpsychosis is in berserk, where Z-City
    -- hides normal notifications, so they get the berserk kind. Falls back to the chat only when
    -- Z-City's Notify is not there. The red colour matters: Z-City hides WHITE notifications while the
    -- player is in heavy pain. key + cooldown stop the same message from stacking up.
    local NOTE_COLOR = Color(255, 90, 90)

    function S.Notify(ply, msg, key, cooldown)
        return
    end

    -- Limits are per player: the admin implant has none, and a player at MAX Cyberpsychosis has no
    -- cooldown (the time limit still applies to them).
    local function userDuration(ply)
        if not IsValid(ply) then return 0 end
        return ply.mtdmSandDuration or 0
    end

    local function userCooldown(ply)
        return 0
    end

    local function startCooldown(ply)
    end

    local function broadcastState(ply, state)
        net.Start("Sandevistan_State")
            net.WriteEntity(ply)
            net.WriteBool(state)
            net.WriteFloat(userDuration(ply))
            net.WriteFloat(userCooldown(ply))
        net.Broadcast()
    end

    -- A player's own implant switches on (state = true) or off (state = false) while the time stop
    -- goes on. stopped = false means the whole time stop is over as well.
    local function broadcastCounter(ply, state, stopped)
        net.Start("Sandevistan_Counter")
            net.WriteEntity(ply)
            net.WriteBool(state)
            net.WriteBool(stopped and true or false)
            net.WriteFloat(userDuration(ply))
            net.WriteFloat(userCooldown(ply))
        net.Broadcast()
    end

    ----------------------------------------------------------------------------
    -- Z-City: nobody stands up from "fake" while the implant is on
    ----------------------------------------------------------------------------
    local function wrapFakeUp()
        if not (hg and isfunction(hg.FakeUp)) then return end
        if hg.FakeUp == S.fakeUpWrapper then return end

        local orig = hg.FakeUp
        S.fakeUpWrapper = function(ply, ...)
            if S.IsActive() and IsValid(ply) and ply:IsPlayer() and not S.IsUser(ply) and S.InFake(ply) then return end
            return orig(ply, ...)
        end
        hg.FakeUp = S.fakeUpWrapper
    end

    -- Safety net: if somebody still manages to get out of fake (another stand-up path),
    -- put them straight back into it.
    local FAKE_GRACE = 0.3
    local function fakeGuard()
        local now = SysTime()
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and p:Alive() and not S.IsUser(p) then
                if S.InFake(p) then
                    S.fakeSeen[p] = true
                    S.fakeGone[p] = nil
                elseif S.fakeSeen[p] then
                    S.fakeGone[p] = S.fakeGone[p] or now
                    if now - S.fakeGone[p] >= FAKE_GRACE then
                        S.fakeSeen[p], S.fakeGone[p] = nil, nil
                        if hg and isfunction(hg.Fake) then
                            local ok, err = pcall(hg.Fake, p)
                            if not ok then ErrorNoHalt("[Sandevistan] could not re-enter fake: " .. tostring(err) .. "\n") end
                        end
                    end
                end
            else
                S.fakeSeen[p], S.fakeGone[p] = nil, nil
            end
        end
    end

    ----------------------------------------------------------------------------
    -- Victims: engine freeze + nothing they try goes through
    ----------------------------------------------------------------------------
    -- Only players WE froze are ever unfrozen; somebody already frozen by an admin is left alone.
    local function freezePlayer(p)
        if S.frozenPlayers[p] then
            if not p:IsFlagSet(FL_FROZEN) then p:Freeze(true) end
        elseif not p:IsFlagSet(FL_FROZEN) then
            p:Freeze(true)
            S.frozenPlayers[p] = true
        end
    end

    local function unfreezePlayer(p)
        if not S.frozenPlayers[p] then return end
        S.frozenPlayers[p] = nil
        if IsValid(p) then p:Freeze(false) end
    end

    local function freezeVictims()
        for _, p in ipairs(player.GetAll()) do
            if S.IsFrozenPlayer(p) then
                freezePlayer(p)
            elseif S.frozenPlayers[p] then
                -- freed (own implant), dead or gone
                if not IsValid(p) or not p:Alive() or S.IsUser(p) then unfreezePlayer(p) end
            end
        end
    end

    local function victimBlock(ply)
        if S.IsFrozenPlayer(ply) then return false end
    end

    for _, name in ipairs({
        "PlayerUse", "PlayerCanPickupWeapon", "PlayerCanPickupItem", "AllowPlayerPickup",
        "PlayerSpawnObject", "PlayerSpawnSENT", "PlayerSpawnSWEP", "PlayerGiveSWEP",
        "PlayerSpawnNPC", "PlayerSpawnVehicle", "CanTool", "PhysgunPickup", "CanPlayerSuicide",
    }) do
        hook.Add(name, "Sandevistan_VictimBlock", victimBlock, HOOK_HIGH)
    end

    hook.Add("PlayerSwitchWeapon", "Sandevistan_VictimBlock", function(ply)
        if S.IsFrozenPlayer(ply) then return true end
    end, HOOK_HIGH)

    ----------------------------------------------------------------------------
    -- Explosives / fuses: while time is stopped the internal clock of scripted entities (grenades,
    -- grenade-launcher rounds, mines...) is stopped too, so a fuse only starts running down after
    -- the implant turns off.
    --   * clock fields: every numeric field of a scripted entity whose name looks like a timer
    --     ("ExplodeTime", "Fuse", "DetonateAt"...) and whose value looks like a CurTime() stamp is
    --     pushed forward by every tick that passes, so "time left" never shrinks.
    --   * timers (timer.Simple / timer.Create with a delay of 0.3 s or more) whose callback uses such
    --     an entity, or a weapon that is lying/flying around, are PAUSED while time is stopped and
    --     resumed when it ends. That covers fuses that were already running when the implant was
    --     switched on (the remaining time is kept) and fuses made while it is on (full time after).
    --   * engine grenades with a built-in fuse (npc_grenade_frag) get their fuse reset every sweep
    --     and a fresh one when time resumes.
    ----------------------------------------------------------------------------
    S.clocks = S.clocks or {}               -- [entity] = { [field] = value we last wrote }
    S.trackedTimers = S.trackedTimers or {} -- [timer id] = { ent = entity, paused = bool }
    S.fuseEnts = S.fuseEnts or {}           -- [entity] = true (engine grenades with their own fuse)
    S.timerSeq = S.timerSeq or 0
    S.scriptedCache = S.scriptedCache or {}
    S.rawTimerSimple = S.rawTimerSimple or timer.Simple
    S.rawTimerCreate = S.rawTimerCreate or timer.Create

    local CLOCK_KEYS = {
        "time", "fuse", "timer", "explod", "deton", "boom", "blast", "expire", "life",
        "armed", "arming", "cook", "delay", "remove", "kill", "die",
    }

    local function clockKey(k)
        if not isstring(k) then return false end
        k = string.lower(k)
        for _, part in ipairs(CLOCK_KEYS) do
            if string.find(k, part, 1, true) then return true end
        end
        return false
    end

    local function isScripted(ent)
        local class = ent:GetClass()
        local v = S.scriptedCache[class]
        if v == nil then
            v = scripted_ents.GetStored(class) ~= nil
            S.scriptedCache[class] = v
        end
        return v
    end

    local function scanClock(ent, c)
        -- Z-City grenades (RGD-5, F1, M67, Type 59, pipe bomb, flashbang, smoke, Combine frag...):
        -- the fuse is   ent.timer = CurTime() stamp of the moment the spoon came off,  boom when
        -- CurTime() - ent.timer > ent.timeToBoom.  SWEP:Throw sets that stamp AFTER the entity
        -- exists, and it is usually older than the entity (the spoon is pulled before the throw), so
        -- the "looks like a time stamp born after the entity" test below would throw it away.
        -- Known fuse layout: take it as it is.
        if c.timer == nil and isnumber(ent.timeToBoom) and isnumber(ent.timer) then
            c.timer = ent.timer
        end

        -- Z-City breach charge: it beeps when CurTime() passes ent.NextBeep and goes off on the 7th
        -- beep. Holding NextBeep back stops the countdown (the detonation guard further down is the
        -- safety net if it still gets there).
        if c.NextBeep == nil and isnumber(ent.NextBeep) and isnumber(ent.TickAmount) and ent.NextBeep > 0 then
            c.NextBeep = ent.NextBeep
        end

        local now, born = CurTime(), ent:GetCreationTime()
        if born < 20 then return end -- a fresh server: durations could pass for time stamps

        for k, v in pairs(ent:GetTable()) do
            if c[k] == nil and isnumber(v) and clockKey(k) and v >= born - 0.1 and v <= now + 120 then
                c[k] = v
            end
        end
    end

    local function registerClock(ent)
        if S.clocks[ent] or not S.cvFreezeClocks:GetBool() or not isScripted(ent) then return end
        local c = {}
        scanClock(ent, c)
        S.clocks[ent] = c
    end

    local lastClockT, nextClockScan = nil, 0
    local function tickClocks()
        local now = CurTime()
        local delta = now - (lastClockT or now)
        lastClockT = now

        local rescan = SysTime() >= nextClockScan
        if rescan then nextClockScan = SysTime() + 0.1 end

        -- A grenade that is being COOKED (spoon off, still in somebody's hand) keeps its fuse in the
        -- weapon: SWEP.SpoonTime, and it throws itself when SpoonTime + timeToBoom has passed.
        -- Push it forward too, so a cooked grenade does not go off in the hand while time is stopped.
        if delta > 0 and S.cvFreezeClocks:GetBool() then
            for _, p in ipairs(player.GetAll()) do
                for _, w in ipairs(p:GetWeapons()) do
                    local st = w.SpoonTime
                    if isnumber(st) and st > 0 then w.SpoonTime = st + delta end
                end
            end
        end

        for ent, c in pairs(S.clocks) do
            if not IsValid(ent) then
                S.clocks[ent] = nil
            else
                local t = ent:GetTable()
                if rescan then scanClock(ent, c) end -- picks up fuses armed after the freeze (a throw)

                if delta > 0 then
                    for k, last in pairs(c) do
                        local cur = t[k]
                        if isnumber(cur) then
                            if cur ~= last then last = cur end -- the entity set it again: new baseline
                            local v = last + delta
                            t[k] = v
                            c[k] = v
                        else
                            c[k] = nil
                        end
                    end
                end
            end
        end
    end

    local TIMER_MIN_DELAY = 0.3

    -- first entity a timer callback uses (through its upvalues)
    local function timerEntity(func)
        for i = 1, 40 do
            local name, val = debug.getupvalue(func, i)
            if not name then return nil end
            if isentity(val) and IsValid(val) and not val:IsPlayer() and not val:IsWorld() then return val end
        end
    end

    -- Whose timers must stand still: scripted entities and weapons that are lying/flying around.
    -- A weapon still in somebody's hands keeps its own timers (reloads, cooldowns...).
    local function shouldHold(ent)
        if not IsValid(ent) or ent:IsPlayer() or ent:IsWorld() then return false end
        if ent:IsWeapon() then return not IsValid(ent:GetOwner()) end
        if ent:IsRagdoll() or ent:IsNPC() or ent:IsNextBot() then return false end
        return isScripted(ent)
    end

    local function holdTimer(id, info)
        if not info.paused and timer.Exists(id) then
            timer.Pause(id)
            info.paused = true
        end
    end

    local function holdAllTimers()
        if not S.cvFreezeClocks:GetBool() then return end
        for id, info in pairs(S.trackedTimers) do
            if not timer.Exists(id) then
                S.trackedTimers[id] = nil
            elseif shouldHold(info.ent) then
                holdTimer(id, info)
            end
        end
    end

    local function trackTimer(ent, id)
        local info = { ent = ent }
        S.trackedTimers[id] = info
        if S.activeUser and S.cvFreezeClocks:GetBool() and shouldHold(ent) then holdTimer(id, info) end
    end

    local function interesting(ent)
        return IsValid(ent) and (ent:IsWeapon() or isScripted(ent))
    end

    -- Every timer that uses such an entity is made pausable (a named timer) and remembered.
    if timer.Simple ~= S.timerSimpleWrapper then
        S.timerSimpleWrapper = function(delay, func, ...)
            if S.cvFreezeClocks:GetBool() and (tonumber(delay) or 0) >= TIMER_MIN_DELAY and isfunction(func) then
                local ent = timerEntity(func)
                if interesting(ent) then
                    S.timerSeq = S.timerSeq + 1
                    local id = "SandevistanT" .. S.timerSeq
                    S.rawTimerCreate(id, delay, 1, function()
                        S.trackedTimers[id] = nil
                        func()
                    end)
                    trackTimer(ent, id)
                    return
                end
            end
            return S.rawTimerSimple(delay, func, ...)
        end
        timer.Simple = S.timerSimpleWrapper
    end

    if timer.Create ~= S.timerCreateWrapper then
        S.timerCreateWrapper = function(name, delay, reps, func, ...)
            local ret = S.rawTimerCreate(name, delay, reps, func, ...)
            if reps == 1 and S.cvFreezeClocks:GetBool() and (tonumber(delay) or 0) >= TIMER_MIN_DELAY and isfunction(func) then
                local ent = timerEntity(func)
                if interesting(ent) and not string.find(tostring(name), "^SandevistanT") then trackTimer(ent, name) end
            end
            return ret
        end
        timer.Create = S.timerCreateWrapper
    end

    -- time resumes: held timers carry on from where they were, engine grenades get a fresh fuse
    local function releaseTimers()
        for id, info in pairs(S.trackedTimers) do
            if info.paused then
                info.paused = nil
                if timer.Exists(id) then timer.UnPause(id) end
            end
        end

        for ent in pairs(S.fuseEnts) do
            if IsValid(ent) then ent:Fire("SetTimer", "3") end
        end

        S.fuseEnts = {}
        S.clocks = {}
        lastClockT = nil
    end

    -- sandevistan_zcity_clocks: lists what the clock freeze found (admins / console), to tune it.
    concommand.Add("sandevistan_zcity_clocks", function(ply)
        if IsValid(ply) and not ply:IsAdmin() then return end
        local function say(msg)
            if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else print(msg) end
        end
        local n = 0
        for ent, c in pairs(S.clocks) do
            if IsValid(ent) then
                n = n + 1
                local fields = {}
                for k, v in pairs(c) do fields[#fields + 1] = k end
                say(string.format("[Sandevistan] %s: %s", tostring(ent), #fields > 0 and table.concat(fields, ", ") or "(no clock fields)"))
            end
        end
        if n == 0 then say("[Sandevistan] no scripted entity is being clock-frozen right now (is the implant on?)") end

        local tracked, held = 0, 0
        for id, info in pairs(S.trackedTimers) do
            tracked = tracked + 1
            if info.paused then held = held + 1 end
        end
        say(string.format("[Sandevistan] timers using entities: %d tracked, %d paused", tracked, held))
    end)

    ----------------------------------------------------------------------------
    -- Detonations: nothing explodes while the implant is on. Z-City's IED, breach charge, SLAM and
    -- Claymore are wrapped at the function that makes them go off:
    --   * claymore / SLAM: when their own trigger (the Think scan for somebody walking in front of
    --     them) fires while time is stopped it is simply ignored - if the target is still there when
    --     time resumes the normal scan sets them off then. Every other way of setting them off (the
    --     detonate key on the Claymore SWEP, damage, a chain reaction) is queued.
    --   * breach charge: its countdown is held (see scanClock) and a detonation that still happens is
    --     queued.
    --   * IED: pressing the detonator while time is stopped is queued.
    -- Queued detonations are fired in the order they were asked for when the implant turns off.
    ----------------------------------------------------------------------------
    S.blastQueue   = S.blastQueue   or {}
    S.blastWrapped = S.blastWrapped or setmetatable({}, { __mode = "k" }) -- wrapper functions we made
    S.replayingBlast = false

    local MAX_QUEUED_BLASTS = 200

    local BLASTS = {
        ent_claymore        = { method = "ActivateExplosive", skipThink = true },
        ent_hg_slam         = { method = "ActivateExplosive", skipThink = true },
        ent_hg_breachcharge = { method = "Detonate" },
        weapon_traitor_ied  = {
            method = "AttackHuy", weapon = true,
            -- only the "set it off" half of the button counts; planting the bomb is allowed
            armed = function(w) return (w.Planted or w.HaveTheBomb or w.PlantedOnSelf) and not w.KABOOM end,
            -- the IED refuses a second press for 2 s after planting: do not let that eat the queued one
            prime = function(w) w.nextattackhuy = 0 end,
        },
    }

    -- Tells the explosive's own Think scan apart from every other caller of the detonation function.
    local function wrapThink(tbl)
        local orig = tbl.Think
        if not isfunction(orig) or S.blastWrapped[orig] then return end

        local fn = function(self, ...)
            self.SandInThink = true
            local ok, ret = pcall(orig, self, ...)
            self.SandInThink = nil
            if not ok then ErrorNoHalt("[Sandevistan] " .. tostring(ret) .. "\n") return end
            return ret
        end
        S.blastWrapped[fn] = true
        tbl.Think = fn
    end

    local function queueBlast(ent, def, orig, ...)
        if ent.SandBlastQueued or #S.blastQueue >= MAX_QUEUED_BLASTS then return end
        ent.SandBlastQueued = true
        S.blastQueue[#S.blastQueue + 1] = { ent = ent, def = def, fn = orig, args = { ... }, n = select("#", ...), t = SysTime() }
    end

    -- tbl is a class table (ENT / SWEP) or one entity; both work because an entity falls back to its class
    local function wrapBlast(tbl, def)
        local orig = tbl[def.method]
        if not isfunction(orig) or S.blastWrapped[orig] then return end

        local fn = function(self, ...)
            if S.activeUser and not S.replayingBlast and not self.Exploded and not self.Detonated
                and (not def.armed or def.armed(self)) then
                if def.skipThink and self.SandInThink then return end -- the proximity scan: ignored, not queued
                queueBlast(self, def, orig, ...)
                return
            end
            return orig(self, ...)
        end

        S.blastWrapped[fn] = true
        tbl[def.method] = fn
        if def.skipThink then wrapThink(tbl) end
    end

    local function wrapClassTables()
        for class, def in pairs(BLASTS) do
            local st = def.weapon and weapons.GetStored(class) or scripted_ents.GetStored(class)
            if st then wrapBlast(st.t or st, def) end
        end
    end

    local function wrapAllBlasts()
        wrapClassTables()
        for class, def in pairs(BLASTS) do
            for _, ent in ipairs(ents.FindByClass(class)) do wrapBlast(ent, def) end
        end
    end

    hook.Add("InitPostEntity", "Sandevistan_WrapBlasts", wrapClassTables)
    wrapClassTables() -- lua refresh

    hook.Add("OnEntityCreated", "Sandevistan_WrapBlasts", function(ent)
        local def = IsValid(ent) and BLASTS[ent:GetClass()]
        if not def then return end
        timer.Simple(0, function()
            if IsValid(ent) then wrapBlast(ent, def) end
        end)
    end)

    local function releaseBlasts()
        local q = S.blastQueue
        S.blastQueue = {}
        table.sort(q, function(a, b) return a.t < b.t end)

        for _, b in ipairs(q) do
            local ent = b.ent
            if IsValid(ent) then
                ent.SandBlastQueued = nil
                if b.def.prime then b.def.prime(ent) end

                S.replayingBlast = true
                local ok, err = pcall(b.fn, ent, unpack(b.args, 1, b.n))
                S.replayingBlast = false
                if not ok then ErrorNoHalt("[Sandevistan] released detonation failed: " .. tostring(err) .. "\n") end
            end
        end
    end

    ----------------------------------------------------------------------------
    -- Freezing non-player entities
    ----------------------------------------------------------------------------
    local SKIP_CLASSES = {
        gmod_hands = true,
        predicted_viewmodel = true,
        physgun_beam = true,
    }

    -- The fake body of a user must stay free, otherwise the user could not move it.
    local function isUserRagdoll(ent)
        if not ent:IsRagdoll() then return false end
        for _, u in ipairs(S.GetUsers()) do
            if S.GetFakeRagdoll(u) == ent then return true end
        end
        return false
    end

    -- AI off for one entity: engine NPCs get COND_NPC_FREEZE (re-asserted by the sweep) and every
    -- NPC / NextBot (VJ Base, DrGBase, SNPCs, custom enemies...) also has its think function held, so
    -- Lua-driven AI stops too. Only a flag WE set is taken off again.
    local function aiHold(ent, info)
        if not S.cvDisableAI:GetBool() or not EFL_NO_THINK_FUNCTION then return end
        if ent:IsEFlagSet(EFL_NO_THINK_FUNCTION) then return end
        -- engine NPCs (npc_combine_s, zombies...) are frozen properly by COND_NPC_FREEZE; locking their
        -- think as well made them catch up in a rush when time resumed. Only Lua AI needs the lock.
        if ent:IsNPC() and scripted_ents.GetStored(ent:GetClass()) == nil and not ent.IsVJBaseSNPC then return end
        ent:AddEFlags(EFL_NO_THINK_FUNCTION)
        info.noThink = true
    end

    ----------------------------------------------------------------------------
    -- Flying NPCs (manhacks, scanners, helicopters, combine gunships / dropships, VJ / DrG flyers...)
    -- COND_NPC_FREEZE alone leaves them drifting or falling, so they are held in place: physics
    -- motion off, move type NONE and velocity zeroed every tick. They are released with ZERO
    -- velocity (never their old one), and held hits lose their push force, so they never get flung.
    ----------------------------------------------------------------------------
    local FLYER_CLASSES = {
        npc_manhack = true, npc_cscanner = true, npc_clawscanner = true,
        npc_helicopter = true, npc_combinegunship = true, npc_combinedropship = true,
        npc_combine_camera = false,
    }
    local FLYER_PATTERNS = { "manhack", "scanner", "helicopter", "helicopt", "gunship", "dropship", "chopper", "heli_", "_heli", "drone", "hunter_chopper" }

    local function isFlyer(ent)
        if not ent:IsNPC() and not ent:IsNextBot() then return false end
        local class = ent:GetClass()
        if FLYER_CLASSES[class] ~= nil then return FLYER_CLASSES[class] end
        for _, p in ipairs(FLYER_PATTERNS) do
            if string.find(class, p, 1, true) then return true end
        end
        if ent:IsNPC() then
            if CAP_MOVE_FLY and ent.CapabilitiesGet and bit.band(ent:CapabilitiesGet(), CAP_MOVE_FLY) ~= 0 then return true end
            if NAV_FLY and ent.GetNavType and ent:GetNavType() == NAV_FLY then return true end
        end
        -- VJ Base / DrGBase flyers
        if VJ_MOVETYPE_AERIAL and ent.MovementType == VJ_MOVETYPE_AERIAL then return true end
        if ent.IsDrGNextbot and (ent.Flight or (ent.IsFlying and ent:IsFlying())) then return true end
        return false
    end
    S.IsFlyer = isFlyer

    local function holdFlyer(ent, info)
        for _, e in ipairs(info.list) do
            if IsValid(e.po) then
                if e.po:IsMotionEnabled() then e.po:EnableMotion(false) end
            end
        end
        if ent:GetMoveType() ~= MOVETYPE_NONE and ent:GetMoveType() ~= MOVETYPE_VPHYSICS then
            ent:SetMoveType(MOVETYPE_NONE)
        end
        ent:SetLocalVelocity(vector_origin)
        if ent.loco then
            ent.loco:SetDesiredSpeed(0)
            ent.loco:SetVelocity(vector_origin)
        end
        ent:SetPlaybackRate(0)
    end

    local function freezeFlyer(ent)
        local info = {
            kind = "flyer", rate = ent:GetPlaybackRate(), mt = ent:GetMoveType(),
            list = {}, npc = ent:IsNPC(),
        }
        if ent.loco then
            info.speed = ent.loco:GetDesiredSpeed()
            info.accel = ent.loco:GetAcceleration()
        end
        for i = 0, ent:GetPhysicsObjectCount() - 1 do
            local po = ent:GetPhysicsObjectNum(i)
            if IsValid(po) then
                info.list[#info.list + 1] = { po = po, was = po:IsMotionEnabled(), asleep = po:IsAsleep() }
            end
        end
        S.frozen[ent] = info
        if info.npc then ent:SetCondition(67) end -- COND_NPC_FREEZE
        aiHold(ent, info)
        holdFlyer(ent, info)
    end

    function S.FreezeEntity(ent, user)
        if not IsValid(ent) or S.frozen[ent] then return end
        if ent:IsPlayer() or ent:IsWorld() or ent == user then return end

        -- carried weapons stay with their owner; a weapon lying on the ground is just a prop
        if ent:IsWeapon() and (IsValid(ent:GetOwner()) or IsValid(ent:GetParent())) then return end

        local class = ent:GetClass()
        if SKIP_CLASSES[class] or string.sub(class, 1, 4) == "env_" then return end
        if isUserRagdoll(ent) then return end

        registerClock(ent) -- grenades etc.: their fuse stops with time
        if class == "npc_grenade_frag" then S.fuseEnts[ent] = true end

        if isFlyer(ent) then
            freezeFlyer(ent)
            return
        end

        if ent:IsNextBot() then
            local info = { kind = "nextbot", rate = ent:GetPlaybackRate() }
            if ent.loco then
                info.speed = ent.loco:GetDesiredSpeed()
                info.accel = ent.loco:GetAcceleration()
            end
            S.frozen[ent] = info
            ent:SetPlaybackRate(0)
            aiHold(ent, info)
            return
        end

        if ent:IsNPC() then
            local info = { kind = "npc", rate = ent:GetPlaybackRate() }
            S.frozen[ent] = info
            ent:SetCondition(67) -- COND_NPC_FREEZE
            ent:SetPlaybackRate(0)
            aiHold(ent, info)
            return
        end

        local mt = ent:GetMoveType()

        if mt == MOVETYPE_VPHYSICS then
            local list = {}
            for i = 0, ent:GetPhysicsObjectCount() - 1 do
                local po = ent:GetPhysicsObjectNum(i)
                -- Only physics objects that are still moving get frozen. Anything already
                -- frozen (physgun, map, other addons) is left alone and never recorded.
                if IsValid(po) and po:IsMotionEnabled() then
                    list[#list + 1] = {
                        po = po,
                        vel = po:GetVelocity(),
                        ang = po:GetAngleVelocity(),
                        asleep = po:IsAsleep(),
                    }
                    po:EnableMotion(false)
                end
            end
            if #list > 0 then
                S.frozen[ent] = { kind = "phys", list = list }
            end
        elseif mt == MOVETYPE_FLY or mt == MOVETYPE_FLYGRAVITY then
            -- rockets, crossbow bolts, grenades... frozen mid-flight
            S.frozen[ent] = { kind = "move", mt = mt, vel = ent:GetVelocity() }
            ent:SetMoveType(MOVETYPE_NONE)
        end
    end

    -- After time resumes an NPC can stay stuck in the freeze state (freeze + unfreeze conditions land
    -- close together) and with a stale enemy memory, so it ignores players until touched. Clear the
    -- freeze, drop the stuck schedule and re-seed the enemy memory from the players it can hate.
    S.calm = S.calm or {} -- [npc] = { untilT, rate }: speed governor right after time resumes
    local CALM_TIME, CALM_MAX_SPEED = 2, 380

    local function wakeNPC(ent, again)
        if not IsValid(ent) or not ent:IsNPC() then return end
        ent:ClearCondition(67) -- COND_NPC_FREEZE
        if not again then ent:SetCondition(68) end -- COND_NPC_UNFREEZE (once only)
        if ent.ClearSchedule then ent:ClearSchedule() end
        if ent.ClearGoal then ent:ClearGoal() end
        local st = ent:GetNPCState()
        if st == NPC_STATE_NONE or st == NPC_STATE_IDLE or st == NPC_STATE_ALERT then
            local near, nd
            for _, p in ipairs(player.GetAll()) do
                if p:Alive() and ent:Disposition(p) == D_HT then
                    local d = ent:GetPos():DistToSqr(p:GetPos())
                    if d < 4000 * 4000 and (not nd or d < nd) then near, nd = p, d end
                end
            end
            if near then
                ent:UpdateEnemyMemory(near, near:GetPos())
                if not IsValid(ent:GetEnemy()) then ent:SetEnemy(near) end
                ent:SetNPCState(NPC_STATE_COMBAT)
            end
        end
    end

    -- Speed governor: for a moment after time resumes an NPC may never move or animate faster than
    -- it normally does (no sprinting across the room, no sped-up animation).
    hook.Add("Think", "Sandevistan_WakeGuard", function()
        local now = SysTime()
        for ent, c in pairs(S.calm) do
            if not IsValid(ent) or now > c.untilT then
                S.calm[ent] = nil
            else
                if ent:GetPlaybackRate() > math.max(c.rate, 1) then ent:SetPlaybackRate(math.max(c.rate, 1)) end
                if not (S.IsFlyer and S.IsFlyer(ent)) then
                    local v = ent:GetVelocity()
                    local h = Vector(v.x, v.y, 0)
                    local len = h:Length()
                    if len > CALM_MAX_SPEED then
                        h = h * (CALM_MAX_SPEED / len)
                        ent:SetLocalVelocity(Vector(h.x, h.y, v.z))
                    end
                end
            end
        end
    end)

    local function restoreEntity(ent, info)
        if not IsValid(ent) then return end
        if info.noThink then ent:RemoveEFlags(EFL_NO_THINK_FUNCTION) end

        if info.kind == "flyer" then
            -- back to normal with NO momentum: nothing is thrown when time resumes
            if info.mt and ent:GetMoveType() ~= info.mt then ent:SetMoveType(info.mt) end
            for _, e in ipairs(info.list) do
                if IsValid(e.po) and e.was and not e.po:IsMotionEnabled() then
                    e.po:EnableMotion(true)
                    e.po:SetVelocity(vector_origin)
                    e.po:AddAngleVelocity(-e.po:GetAngleVelocity())
                    if e.asleep then e.po:Sleep() else e.po:Wake() end
                end
            end
            ent:SetLocalVelocity(vector_origin)
            if info.npc then ent:SetCondition(68) end -- COND_NPC_UNFREEZE
            ent:SetPlaybackRate(info.rate or 1)
            if ent.loco then
                if info.speed then ent.loco:SetDesiredSpeed(info.speed) end
                if info.accel then ent.loco:SetAcceleration(info.accel) end
            end
            S.grace[ent] = SysTime() + 1.5 -- no fall / crush damage from the restart
            if info.npc then
                S.calm[ent] = { untilT = SysTime() + CALM_TIME, rate = info.rate or 1 }
                wakeNPC(ent)
                timer.Simple(0.15, function() wakeNPC(ent, true) end)
            end
        elseif info.kind == "npc" then
            ent:SetCondition(68) -- COND_NPC_UNFREEZE
            ent:SetPlaybackRate(info.rate or 1)
            S.calm[ent] = { untilT = SysTime() + CALM_TIME, rate = info.rate or 1 }
            wakeNPC(ent)
            timer.Simple(0.15, function() wakeNPC(ent, true) end)
        elseif info.kind == "nextbot" then
            ent:SetPlaybackRate(info.rate or 1)
            if ent.loco then
                if info.speed then ent.loco:SetDesiredSpeed(info.speed) end
                if info.accel then ent.loco:SetAcceleration(info.accel) end
            end
        elseif info.kind == "phys" then
            for _, e in ipairs(info.list) do
                -- Only release what we froze and what is still frozen: if somebody
                -- unfroze it meanwhile it is theirs now and is left as it is.
                if IsValid(e.po) and not e.po:IsMotionEnabled() then
                    e.po:EnableMotion(true)
                    if e.asleep then
                        e.po:Sleep()   -- resting props stay at rest
                    else
                        e.po:Wake()
                        e.po:SetVelocity(e.vel)
                        e.po:AddAngleVelocity(e.ang - e.po:GetAngleVelocity())
                    end
                end
            end
        elseif info.kind == "move" then
            ent:SetMoveType(info.mt)
            ent:SetVelocity(info.vel)
            ent:SetLocalVelocity(info.vel)
        end
    end

    -- Let one frozen entity go early (used for a freed player's own fake body).
    function S.ReleaseEntity(ent)
        local info = S.frozen[ent]
        if not info then return end
        S.frozen[ent] = nil
        restoreEntity(ent, info)
    end

    local function freezeWorld(user)
        if not S.cvFreezeWorld:GetBool() then return end
        for _, ent in ipairs(ents.GetAll()) do
            S.FreezeEntity(ent, user)
        end
    end

    local function unfreezeWorld()
        for ent, info in pairs(S.frozen) do
            restoreEntity(ent, info)
        end
        S.frozen = {}
    end

    -- If the user physgun-freezes a prop while time is stopped, that prop is theirs:
    -- it must stay frozen when the implant turns off.
    hook.Add("OnPhysgunFreeze", "Sandevistan_UserFreeze", function(wep, po, ent)
        local info = S.frozen[ent]
        if not info or info.kind ~= "phys" then return end
        for i = #info.list, 1, -1 do
            if info.list[i].po == po then table.remove(info.list, i) end
        end
    end)

    -- Things spawned while time is stopped (rockets from a frozen player's launcher, etc.)
    hook.Add("OnEntityCreated", "Sandevistan_FreezeNew", function(ent)
        if not S.activeUser or not S.cvFreezeWorld:GetBool() then return end
        timer.Simple(0, function()
            if IsValid(ent) and S.activeUser then
                S.FreezeEntity(ent, S.activeUser)
            end
        end)
    end)

    -- Catch-all while time is stopped: props that appear late (physics created after spawn,
    -- duplicator pastes...) or that get unfrozen by somebody are frozen again.
    local function sweep()
        local user = S.activeUser
        if not user then return end

        if S.cvFreezeWorld:GetBool() then
            for _, ent in ipairs(ents.GetAll()) do
                if not S.frozen[ent] then
                    S.FreezeEntity(ent, user)
                end
            end

            for ent, info in pairs(S.frozen) do
                if info.kind == "phys" and IsValid(ent) then
                    for _, e in ipairs(info.list) do
                        if IsValid(e.po) and e.po:IsMotionEnabled() then
                            e.po:EnableMotion(false)
                        end
                    end
                end
            end
        end

        for ent in pairs(S.fuseEnts) do
            if IsValid(ent) then ent:Fire("SetTimer", "4") else S.fuseEnts[ent] = nil end
        end

        -- the engine drops the freeze condition now and then
        for ent, info in pairs(S.frozen) do
            if (info.kind == "npc" or (info.kind == "flyer" and info.npc)) and IsValid(ent) then ent:SetCondition(67) end
        end
        holdAllTimers()

        freezeVictims()
        wrapFakeUp()
        fakeGuard()
    end

    ----------------------------------------------------------------------------
    -- Suspended bullets
    ----------------------------------------------------------------------------
    hook.Add("EntityFireBullets", "Sandevistan_HoldBullets", function(ent, data)
        local user = S.activeUser
        if not user or S.replaying or not IsValid(ent) then return end
        if not isvector(data.Src) or not isvector(data.Dir) then return end

        local owner = ent
        if ent:IsWeapon() then owner = ent:GetOwner() end

        -- a frozen player cannot shoot at all: nothing is held, nothing is released later
        if S.IsFrozenPlayer(owner) or S.IsFrozenPlayer(ent) then return false end

        -- every other bullet is held, the users' own included
        local isUser = S.IsUser(ent) or S.IsUser(owner) or S.IsUser(data.Attacker)
        if #S.held >= MAX_HELD then return false end -- over the cap: discard, never let it deal damage

        local copy = {}
        for k, v in pairs(data) do copy[k] = v end
        copy.Src = Vector(data.Src.x, data.Src.y, data.Src.z)

        local baseDir = data.Dir:GetNormalized()
        local ang = baseDir:Angle()
        local spread = data.Spread
        local num = math.Clamp(math.floor(data.Num or 1), 1, 24)

        local filter = { ent }
        if IsValid(owner) and owner ~= ent then filter[2] = owner end

        -- Every pellet gets its own fixed direction now, so what hangs in the air
        -- is exactly what gets fired when time resumes.
        local hits = {}
        for _ = 1, num do
            local d = baseDir
            if isvector(spread) and (spread.x ~= 0 or spread.y ~= 0) then
                d = (baseDir + ang:Right() * math.Rand(-spread.x, spread.x) + ang:Up() * math.Rand(-spread.y, spread.y)):GetNormalized()
            end

            local tr = util.TraceLine({
                start = copy.Src,
                endpos = copy.Src + d * (data.Distance or MAX_RANGE),
                filter = filter,
                mask = MASK_SHOT,
            })

            S.held[#S.held + 1] = { ent = ent, data = copy, src = copy.Src, dir = d, t = SysTime() }
            hits[#hits + 1] = tr.HitPos
        end

        net.Start("Sandevistan_Bullet")
            net.WriteBool(isUser)
            net.WriteVector(copy.Src)
            net.WriteUInt(#hits, 6)
            for _, hp in ipairs(hits) do
                net.WriteVector(hp)
            end
        net.Broadcast()

        return false -- cancel the real bullet for now
    end)

    -- Held things all come back at once, in the order they were made, in the very tick time resumes.
    local function scheduleRelease(items, fire)
        table.sort(items, function(a, b) return a.t < b.t end)
        for _, it in ipairs(items) do fire(it) end
    end

    local function fireHeldBullet(b)
        local ent = b.ent
        if not IsValid(ent) then return end

        local d = {}
        for k, v in pairs(b.data) do d[k] = v end
        d.Num = 1
        d.Src = b.src
        d.Dir = b.dir
        d.Spread = Vector(0, 0, 0)
        if d.Attacker ~= nil and not IsValid(d.Attacker) then d.Attacker = nil end
        if d.Inflictor ~= nil and not IsValid(d.Inflictor) then d.Inflictor = nil end
        if d.IgnoreEntity ~= nil and not IsValid(d.IgnoreEntity) then d.IgnoreEntity = nil end

        -- The engine never lets a bullet hit the entity that fires it, so a user who walked into the
        -- path of their own suspended bullet would be passed through. If the shooter (or their fake
        -- body) is the first thing in the way, the bullet is fired from the world instead (attacker and
        -- inflictor stay the shooter / the weapon), starting a little ahead of the muzzle.
        local fireEnt = ent
        local owner = ent:IsWeapon() and ent:GetOwner() or ent
        if IsValid(owner) and owner:IsPlayer() and owner:Alive() then
            local rag = S.GetFakeRagdoll(owner)
            local skip = 40 -- the muzzle is inside the shooter's own hull
            local range = d.Distance or MAX_RANGE
            local from = b.src + b.dir * skip

            local filter = { ent }
            if owner ~= ent then filter[2] = owner end
            local normal = util.TraceLine({ start = b.src, endpos = b.src + b.dir * range, filter = filter, mask = MASK_SHOT })

            local mine = util.TraceLine({
                start = from, endpos = b.src + b.dir * range, mask = MASK_SHOT,
                filter = function(e) return e == owner or (IsValid(rag) and e == rag) end,
            })

            if mine.Hit and IsValid(mine.Entity) and (mine.Entity == owner or mine.Entity == rag)
                and (not normal.Hit or mine.Fraction * (range - skip) + skip < normal.Fraction * range) then
                fireEnt = game.GetWorld()
                d.Src = from
                d.Attacker = IsValid(d.Attacker) and d.Attacker or owner
                d.Inflictor = IsValid(d.Inflictor) and d.Inflictor or ent
            end
        end

        S.replaying = true
        local ok, err = pcall(fireEnt.FireBullets, fireEnt, d)
        S.replaying = false
        if not ok then ErrorNoHalt("[Sandevistan] released bullet failed: " .. tostring(err) .. "\n") end
    end

    local function releaseBullets()
        local held = S.held
        S.held = {}
        scheduleRelease(held, fireHeldBullet)
    end

    ----------------------------------------------------------------------------
    -- Held hits: fists, kicks, melee... deal nothing now and land when time resumes.
    -- Wounds, bleeding and dismemberment that come out of a hit therefore start then too.
    ----------------------------------------------------------------------------
    local MAX_HELD_DAMAGE = 600

    hook.Add("EntityTakeDamage", "Sandevistan_HoldDamage", function(target, dmg)
        if not S.activeUser or S.replayingDamage or not S.cvHoldHits:GetBool() then return end
        if not IsValid(target) or dmg:GetDamage() <= 0 then return end

        -- only deliberate hits; falls, fire and the like are not "somebody hit something"
        local atk = dmg:GetAttacker()
        if not (IsValid(atk) and (atk:IsPlayer() or atk:IsNPC() or atk:IsNextBot())) then return end

        -- a frozen player cannot hit anything: dropped, not held
        if S.IsFrozenPlayer(atk) then return true end

        if #S.heldDamage >= MAX_HELD_DAMAGE then return true end

        S.heldDamage[#S.heldDamage + 1] = {
            target = target,
            atk    = atk,
            infl   = dmg:GetInflictor(),
            dmg    = dmg:GetDamage(),
            type   = dmg:GetDamageType(),
            force  = Vector(dmg:GetDamageForce()),
            pos    = Vector(dmg:GetDamagePosition()),
            ammo   = dmg:GetAmmoType(),
            custom = dmg:GetDamageCustom(),
            t      = SysTime(),
        }
        return true -- no damage now
    end, HOOK_HIGH)

    local function fireHeldDamage(h)
        if not IsValid(h.target) then return end

        local d = DamageInfo()
        d:SetDamage(h.dmg)
        d:SetDamageType(h.type)
        d:SetAttacker(IsValid(h.atk) and h.atk or game.GetWorld())
        if IsValid(h.infl) then d:SetInflictor(h.infl) end
        -- flying NPCs take the damage but not the push, so they are never flung
        if IsValid(h.target) and S.IsFlyer and S.IsFlyer(h.target) then
            d:SetDamageForce(vector_origin)
        else
            d:SetDamageForce(h.force)
        end
        d:SetDamagePosition(h.pos)
        d:SetReportedPosition(h.pos)
        d:SetAmmoType(h.ammo or 0)
        d:SetDamageCustom(h.custom or 0)

        S.replayingDamage = true
        local ok, err = pcall(h.target.TakeDamageInfo, h.target, d)
        S.replayingDamage = false
        if not ok then ErrorNoHalt("[Sandevistan] released hit failed: " .. tostring(err) .. "\n") end
    end

    local function releaseDamage()
        local held = S.heldDamage
        S.heldDamage = {}
        scheduleRelease(held, fireHeldDamage)
    end

    -- Bodies that were frozen mid-air get a moment without fall/crush damage when time resumes,
    -- so getting their momentum back is never counted as an impact.
    hook.Add("EntityTakeDamage", "Sandevistan_ReleaseGrace", function(target, dmg)
        local untilT = S.grace[target]
        if not untilT then return end
        if SysTime() > untilT then S.grace[target] = nil return end
        if S.replayingDamage then return end
        if bit.band(dmg:GetDamageType(), bit.bor(DMG_FALL, DMG_CRUSH)) ~= 0 then return true end
    end, HOOK_HIGH)

    ----------------------------------------------------------------------------
    -- Bleeding (Z-City organism): paused while the implant is on, resumed when it turns off.
    -- Every numeric field whose name contains "bleed" is parked at 0 and given back later;
    -- bleeding that shows up meanwhile (any source) is parked too.
    ----------------------------------------------------------------------------
    local function scanBleed(tbl, depth, seen, out, inBleed)
        if depth > 4 or seen[tbl] then return end
        seen[tbl] = true

        for k, v in pairs(tbl) do
            local match = inBleed or (isstring(k) and string.find(string.lower(k), "bleed", 1, true) ~= nil)
            if isnumber(v) then
                if match then out[#out + 1] = { tbl, k } end
            elseif istable(v) then
                scanBleed(v, depth + 1, seen, out, match)
            end
        end
    end

    -- rescan = look for bleeding fields again (new organisms / wounds); every call zeroes the known
    -- fields, so an organism that recomputes its bleeding every tick cannot get any of it through.
    local function pauseBleeding(rescan)
        if rescan then
            local seen, fields = {}, {}
            for _, ent in ipairs(ents.GetAll()) do
                local org = ent.organism
                if istable(org) then scanBleed(org, 1, seen, fields, false) end
            end
            S.bleedFields = fields
        end

        for _, f in ipairs(S.bleedFields) do
            local tbl, k = f[1], f[2]
            local v = tbl[k]
            if isnumber(v) and v ~= 0 then
                local slot = S.bleedSaved[tbl]
                if not slot then slot = {}; S.bleedSaved[tbl] = slot end
                -- keep the biggest value seen (never a sum), so a recomputed field is not multiplied
                if slot[k] == nil or math.abs(v) > math.abs(slot[k]) then slot[k] = v end
                tbl[k] = 0
            end
        end
    end

    local function resumeBleeding()
        for tbl, slot in pairs(S.bleedSaved) do
            for k, v in pairs(slot) do
                local cur = tbl[k]
                if not isnumber(cur) or math.abs(cur) < math.abs(v) then tbl[k] = v end
            end
        end
        S.bleedSaved = {}
        S.bleedFields = {}
    end

    -- sandevistan_zcity_dump: lists the bleeding fields found on every organism (admins / console).
    concommand.Add("sandevistan_zcity_dump", function(ply)
        if IsValid(ply) and not ply:IsAdmin() then return end

        local function say(msg)
            if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else print(msg) end
        end

        local function walk(tbl, path, depth, seen, inBleed)
            if depth > 4 or seen[tbl] then return end
            seen[tbl] = true
            for k, v in pairs(tbl) do
                local match = inBleed or (isstring(k) and string.find(string.lower(k), "bleed", 1, true) ~= nil)
                if isnumber(v) and match then
                    say(string.format("  %s.%s = %s", path, tostring(k), tostring(v)))
                elseif istable(v) then
                    walk(v, path .. "." .. tostring(k), depth + 1, seen, match)
                end
            end
        end

        local any = false
        for _, ent in ipairs(ents.GetAll()) do
            if istable(ent.organism) then
                any = true
                say(string.format("[Sandevistan] %s:", tostring(ent)))
                walk(ent.organism, "organism", 1, {}, false)
            end
        end
        if not any then say("[Sandevistan] no entity has an .organism table (Z-City not loaded?)") end
    end)

    ----------------------------------------------------------------------------
    -- Sounds: anything made while time is stopped plays when it turns off
    ----------------------------------------------------------------------------
    local MAX_HELD_SOUNDS = 150
    local MAX_PER_SOUND   = 8
    local NOT_NEW = bit.bor(SND_STOP, SND_CHANGE_VOL, SND_CHANGE_PITCH)

    -- A weapon's sound belongs to its owner, so the sound the server makes and the sound the
    -- shooter's own (predicted) game makes for the same shot are recognised as one.
    local function soundOwner(ent)
        if not IsValid(ent) then return -1 end
        if ent:IsWeapon() and IsValid(ent:GetOwner()) then return ent:GetOwner():EntIndex() end
        return ent:EntIndex()
    end

    -- source = "server" (the server made it) or "client" (reported by the shooter's game).
    -- Each sound is held once, whichever side reports it first.
    local function holdSound(entry, source)
        local key = soundOwner(entry.ent) .. "|" .. entry.name
        local own   = S.sndSeen[source]
        local other = S.sndSeen[source == "server" and "client" or "server"]

        own[key] = (own[key] or 0) + 1
        if own[key] <= (other[key] or 0) then return end -- the other side already gave us this one

        local count = S.heldSoundCount[key] or 0
        if #S.heldSounds >= MAX_HELD_SOUNDS or count >= MAX_PER_SOUND then return end -- too many: dropped
        S.heldSoundCount[key] = count + 1
        S.heldSounds[#S.heldSounds + 1] = entry
    end

    hook.Add("EntityEmitSound", "Sandevistan_HoldSounds", function(t)
        if not S.activeUser or S.replayingSound or not S.cvHoldSounds:GetBool() then return end

        -- stopping / retuning a sound that is already playing is not a new sound
        local flags = t.Flags or 0
        if bit.band(flags, NOT_NEW) ~= 0 then return end

        local name = t.OriginalSoundName or t.SoundName
        if not isstring(name) or name == "" then return end

        holdSound({
            ent = t.Entity, name = name, pos = t.Pos,
            level = t.SoundLevel, pitch = t.Pitch, vol = t.Volume,
            chan = t.Channel, flags = flags, dsp = t.DSP,
        }, "server")
        return false
    end, HOOK_HIGH)

    -- Weapon sounds are usually made by the shooter's own game (prediction), which the server never
    -- hears: the client reports the ones it had to silence so they can be replayed too.
    net.Receive("Sandevistan_Sound", function(_, ply)
        if not S.activeUser or S.replayingSound or not S.cvHoldSounds:GetBool() then return end
        if not IsValid(ply) or not ply:Alive() then return end

        local ent   = net.ReadEntity()
        local name  = net.ReadString()
        local level = net.ReadUInt(9)
        local pitch = net.ReadUInt(9)
        local vol   = net.ReadFloat()
        local chan  = net.ReadInt(8)
        local flags = net.ReadUInt(16)
        local dsp   = net.ReadUInt(8)

        -- a player can only report their own sounds (or their weapon's)
        if not IsValid(ent) or (ent ~= ply and ent:GetOwner() ~= ply) then return end
        if #name == 0 or #name > 160 then return end

        holdSound({
            ent = ent, name = name,
            level = level, pitch = pitch, vol = math.Clamp(vol, 0, 1),
            chan = chan, flags = flags, dsp = dsp,
        }, "client")
    end)

    local function releaseSounds()
        local held = S.heldSounds
        S.heldSounds, S.heldSoundCount, S.sndSeen = {}, {}, { server = {}, client = {} }
        S.sndSeen = { server = {}, client = {} }

        S.replayingSound = true
        for _, h in ipairs(held) do
            local ok, err = pcall(function()
                if IsValid(h.ent) then
                    h.ent:EmitSound(h.name, h.level or 75, h.pitch or 100, h.vol or 1, h.chan or CHAN_AUTO, h.flags or 0, h.dsp or 0)
                elseif h.pos then
                    sound.Play(h.name, h.pos, h.level or 75, h.pitch or 100, h.vol or 1)
                end
            end)
            if not ok then ErrorNoHalt("[Sandevistan] released sound failed: " .. tostring(err) .. "\n") end
        end
        S.replayingSound = false
    end

    ----------------------------------------------------------------------------
    -- NPC AI: off while the implant is on, put back exactly as it was afterwards
    ----------------------------------------------------------------------------
    -- (only undoes an ai_disabled change made by an older version of this addon, if one is still pending)
    local function aiRestore()
        if S.aiWas == nil then return end
        local was = S.aiWas
        S.aiWas = nil

        local cv = GetConVar("ai_disabled")
        if cv and cv:GetInt() ~= was then RunConsoleCommand("ai_disabled", tostring(was)) end
    end

    ----------------------------------------------------------------------------
    -- Cyberpsychosis: using the normal implant over and over wears the user down.
    --   3-4 uses -> moodle "Cyberpsychosis" (weak icon, "It's fine.. or is it?")
    --   5-6 uses -> full icon, "KILL- EVERY-ONE", and the fury-13 effect
    -- The moodle is drawn client side with the look of the Z-City Moodles addon (required).
    -- Counts only the non-admin implant; resets when the player dies.
    ----------------------------------------------------------------------------
    local FURY_LEVEL = 3 -- Z-City berserk level the moodles show as "???" (max is 3)

    -- fury-13: Z-City's berserk state (org.berserk / org.berserkActive2), kept up while alive
    local function applyFury(ply)
        local org = ply.organism
        if not istable(org) then return end
        org.berserk = math.max(tonumber(org.berserk) or 0, FURY_LEVEL)
        org.berserkActive2 = true
    end

    ----------------------------------------------------------------------------
    -- MAX Cyberpsychosis: the player has to kill somebody every sandevistan_psy_kill_time seconds
    -- (3 minutes) or they die. The deadline is networked (sandevistan_killby, a CurTime() stamp) so
    -- the HUD can show it. It starts when stage 2 is reached and starts over with every kill.
    -- It keeps running while time is stopped, but a death that falls due while the implant is on
    -- waits until it turns off, so the hits the player has already landed (they are held) count first.
    ----------------------------------------------------------------------------
    local function armKillTimer(ply)
        local t = S.cvKillTime:GetFloat()
        if t <= 0 then
            ply.SandKillBy, ply.SandKillWarn = nil, nil
            ply:SetNWFloat("sandevistan_killby", 0)
            return
        end
        ply.SandKillBy = CurTime() + t
        ply.SandKillWarn = nil
        ply:SetNWFloat("sandevistan_killby", ply.SandKillBy)
    end

    ----------------------------------------------------------------------------
    -- The end of a MAX cyberpsycho (the kill clock ran out).
    -- Instead of dying on the spot the player is put into Z-City's fake (ragdoll) body, Z-City's own
    -- control of that body is switched off (CanControlFake) so it goes limp, and then every tick the
    -- hands are pulled to the shoulders with Z-City's shadow control (hg.ShadowControl) - the way
    -- somebody clutches themselves while their head is being torn apart. Tremors and spasms get worse
    -- until sandevistan_psy_death_time runs out, then they die. The screen / sounds are the client's
    -- job (cl_psyfx.lua) and follow the networked progress sandevistan_dying_k (0..1).
    -- The clock stands still while time is stopped, like the kill clock does.
    ----------------------------------------------------------------------------
    S.dying = S.dying or {} -- [player] = { t = seconds so far, dur = total, k = t / dur, ... }

    local HAND_DELAY = 0.45 -- seconds of plain falling before the hands go up
    local HAND_RAMP  = 0.6  -- seconds the arms take to get to full strength
    local FAKE_TRIES = 6    -- tries (every 0.5 s) to get the player into fake before giving up on the ragdoll

    -- the physics object of a Z-City "default bone" number (1 spine, 2 R arm, 3 L arm, 4 L forearm,
    -- 5 L hand, 6 R forearm, 7 R hand, 10 head...) on whatever model the ragdoll has
    local function dyingPhys(rag, n)
        local num = n
        if hg and isfunction(hg.realPhysNum) then
            local ok, r = pcall(hg.realPhysNum, rag, n)
            if ok and isnumber(r) then num = r end
        end
        local ph = rag:GetPhysicsObjectNum(num)
        if IsValid(ph) then return ph end
    end

    -- pull one body part to a position with Z-City's shadow control (own copy if it is missing)
    local function dyingPull(rag, n, pos, ss, speed, damp)
        if hg and isfunction(hg.ShadowControl) then
            hg.ShadowControl(rag, n, ss, angle_zero, 0, 0, pos, speed, damp)
            return
        end
        local ph = dyingPhys(rag, n)
        if not ph then return end
        ph:Wake()
        ph:ComputeShadowControl({
            secondstoarrive = ss, pos = pos, angle = angle_zero, maxangular = 0, maxangulardamp = 0,
            maxspeed = speed, maxspeeddamp = damp, dampfactor = 0.9, teleportdistance = 0,
        })
    end

    -- { upper arm, hand } of each side
    local ARMS = { { 3, 5 }, { 2, 7 } }

    local function dyingPose(rag, d)
        local head = dyingPhys(rag, 10)
        if not head then return end

        local handsT = d.t - HAND_DELAY
        if handsT < 0 then return end -- still falling
        local ramp = math.min(1, handsT / HAND_RAMP)

        rag.power = 1 -- Z-City scales the shadow control by this (it is stale while its own control is off)

        local now = CurTime()
        local headPos = head:GetPos()
        local shake = 0.5 + 2.5 * d.k -- tremor of the hands, in units

        for i, arm in ipairs(ARMS) do
            local upper = dyingPhys(rag, arm[1])
            if upper then
                local shoulder = upper:GetPos()
                -- the hand goes to its own shoulder, a little towards the neck
                local target = shoulder + (headPos - shoulder) * 0.22
                target = target + Vector(
                    math.sin(now * 37 + i * 1.7),
                    math.sin(now * 43 + i * 4.1),
                    math.sin(now * 31 + i * 2.3)
                ) * shake
                dyingPull(rag, arm[2], target, 0.04, 160 * ramp, 14)
            end
        end

        -- spasms: the longer it takes, the more often and the harder
        if d.t >= d.nextTwitch then
            d.nextTwitch = d.t + Lerp(d.k, 0.55, 0.12) * math.Rand(0.6, 1.4)

            local part = ({ 1, 1, 10, 0 })[math.random(4)]
            local ph = dyingPhys(rag, part)
            if ph then
                local v = VectorRand()
                v.z = v.z * 0.5
                ph:Wake()
                ph:ApplyForceCenter(v * ph:GetMass() * (50 + 150 * d.k) * (part == 10 and 0.6 or 1))
            end
        end
    end

    function S.EndPsychoDeath(ply)
        if not IsValid(ply) then return end
        S.dying[ply] = nil
        if ply:GetNWBool("sandevistan_dying", false) then ply:SetNWBool("sandevistan_dying", false) end
        if ply:GetNWFloat("sandevistan_dying_k", 0) ~= 0 then ply:SetNWFloat("sandevistan_dying_k", 0) end
    end

    function S.BeginPsychoDeath(ply)
        if not (IsValid(ply) and ply:Alive()) or S.dying[ply] then return end

        local dur = S.cvDeathTime:GetFloat()
        if dur <= 0 then ply:Kill() return end

        S.dying[ply] = { t = 0, dur = dur, k = 0, nextFake = 0, tries = 0, nextTwitch = HAND_DELAY + 0.4 }
        ply.SandKillBy, ply.SandKillWarn = nil, nil
        ply:SetNWFloat("sandevistan_killby", 0) -- the HUD clock goes away
        ply:SetNWFloat("sandevistan_dying_k", 0)
        ply:SetNWBool("sandevistan_dying", true)
        S.Debug("kill clock ran out, collapse starts:", ply)
    end

    hook.Add("Think", "Sandevistan_PsyDying", function()
        if not next(S.dying) then return end

        local dt = FrameTime()
        local finished
        for ply, d in pairs(S.dying) do
            if not (IsValid(ply) and ply:Alive()) then
                S.dying[ply] = nil
            else
                if not S.IsActive() then d.t = d.t + dt end
                d.k = math.Clamp(d.t / d.dur, 0, 1)
                ply:SetNWFloat("sandevistan_dying_k", d.k)

                local rag = S.GetFakeRagdoll(ply)
                if not rag and d.tries < FAKE_TRIES and CurTime() >= d.nextFake and hg and isfunction(hg.Fake) then
                    d.tries = d.tries + 1
                    d.nextFake = CurTime() + 0.5
                    local ok, err = pcall(hg.Fake, ply)
                    if not ok then ErrorNoHalt("[Sandevistan] could not drop the cyberpsycho into fake: " .. tostring(err) .. "\n") end
                end

                if rag then
                    local ok, err = pcall(dyingPose, rag, d)
                    if not ok and not d.poseErr then
                        d.poseErr = true
                        ErrorNoHalt("[Sandevistan] collapse pose failed: " .. tostring(err) .. "\n")
                    end
                end

                if d.t >= d.dur then
                    finished = finished or {}
                    finished[#finished + 1] = ply
                end
            end
        end

        if finished then
            for _, ply in ipairs(finished) do
                S.EndPsychoDeath(ply)
                if IsValid(ply) and ply:Alive() then ply:Kill() end
            end
        end
    end)

    -- Z-City must not steer the body (it goes limp) and must not stand it up
    hook.Add("CanControlFake", "Sandevistan_PsyDying", function(ply)
        if S.dying[ply] then return false end
    end)

    hook.Add("Should Fake Up", "Sandevistan_PsyDying", function(ply)
        if S.dying[ply] then return false end
    end)

    ----------------------------------------------------------------------------
    -- Blood vomit: Z-City's own basic vomit (hg.organism.Vomit): the cough / vomit sound, the blood
    -- squirting out of the mouth and 200 blood lost, plus a thick stream of dark red droplets (Z-City's bloodsquirt) thrown out of the mouth. No fall, no weakness. (S.NoseBleedCollapse is
    -- kept as an alias: weapon_immunosuppressants.lua calls it.)
    ----------------------------------------------------------------------------
    -- On top of the vomit: the long stream of dark red droplets (Z-City's "bloodsquirt", the stream
    -- you see flying out of a head wound), thrown out of the mouth and up. The client adds ONE droplet
    -- per tick per stream, so a thick stream = several streams at once (SQUIRT_STREAMS), each slightly
    -- spread. (Each stream's client timer is named after dir.x, so every stream needs its own dir.)
    local SQUIRT_STREAMS = 6
    local SQUIRT_SPEED = 2.4 -- length of the direction vector = how hard it is thrown
    local VOMIT_HEAD = "ValveBiped.Bip01_Head1"
    pcall(util.AddNetworkString, "bloodsquirt")

    function S.VomitBlood(ply)
        if not (IsValid(ply) and ply:IsPlayer() and ply:Alive()) then return end
        if S.dying and S.dying[ply] then return end
        if not (hg and hg.organism and isfunction(hg.organism.Vomit)) then return end
        local ok, err = pcall(hg.organism.Vomit, ply)
        if not ok then ErrorNoHalt("[Sandevistan] vomit failed: " .. tostring(err) .. "\n") end

        local ent = IsValid(ply.FakeRagdoll) and ply.FakeRagdoll or ply
        local bone = ent:LookupBone(VOMIT_HEAD)
        local mat = bone and ent:GetBoneMatrix(bone)
        if not mat then return end
        local ang = mat:GetAngles()
        local pos = mat:GetTranslation() + ang:Right() * 6 + ang:Forward() * 1
        local base = ang:Right() + Vector(0, 0, 0.45)

        for i = 1, SQUIRT_STREAMS do
            local dir = (base + VectorRand() * 0.12):GetNormalized() * SQUIRT_SPEED
            net.Start("bloodsquirt")
            net.WriteEntity(ent)
            net.WriteString(VOMIT_HEAD)
            net.WriteMatrix(mat)
            net.WriteVector(pos + VectorRand() * 0.4)
            net.WriteVector(dir)
            net.Broadcast()
        end
    end
    S.NoseBleedCollapse = S.VomitBlood

    -- test: sandevistan_vomit
    concommand.Add("sandevistan_vomit", function(ply)
        if not IsValid(ply) then return end
        if not (game.SinglePlayer() or ply:IsAdmin() or ply:IsSuperAdmin()) then return end
        S.VomitBlood(ply)
    end)

    -- the one place the stage changes: 0 = nothing, 1 = weak, 2 = MAX
    local function setStage(ply, stage)
        if not IsValid(ply) then return end

        local old = ply:GetNWInt("sandevistan_psy", 0)
        if old ~= stage then ply:SetNWInt("sandevistan_psy", stage) end

        if stage >= 2 then
            applyFury(ply)
            if old < 2 then
                S.cooldowns[cooldownKey(ply)] = nil -- no cooldown from now on, also not a running one
                armKillTimer(ply)
                S.Notify(ply, "Cyberpsychosis. Kill somebody every "
                    .. string.NiceTime(S.cvKillTime:GetFloat()) .. " or your body gives out.", "sand_psy_start", 5)
            end
        else
            ply.SandKillBy, ply.SandKillWarn = nil, nil
            if ply:GetNWFloat("sandevistan_killby", 0) ~= 0 then ply:SetNWFloat("sandevistan_killby", 0) end
            S.EndPsychoDeath(ply) -- cured / reset / died: the collapse (if any) is over
        end
    end

    local function psyReset(ply)
        if not IsValid(ply) then return end
        ply.SandUses, ply.SandWeakAt, ply.SandFullAt = nil, nil, nil
        ply.SandStreak, ply.SandStreakT = nil, nil
        ply.SandUseTimes = nil
        setStage(ply, 0) -- (SandLastHit is NOT cleared here: on death the kill credit still needs it)
    end

    -- Who gets the kill? Z-City kills players with a bare ply:Kill() once the organism is dead, so
    -- PlayerDeath usually has no attacker. Same trick as Z-City's own berserk: remember who hurt
    -- whom last (HomigradDamage is Z-City's damage hook, EntityTakeDamage is the plain one).
    S.VOMIT_RESET_LEFT = 169 -- 2 min 49 s
    local KILL_CREDIT_WINDOW = 60 -- a victim who dies up to a minute after the hit (bleeding out) still counts

    -- Who is behind an entity? A player is themselves; anything else (a bullet's weapon, a thrown
    -- grenade, a placed mine, a physics prop that was flung...) is followed to its owner. Z-City keeps
    -- the owner of its explosives in plain fields (ent.owner) and often passes the world as the
    -- damage attacker, so those fields are checked too.
    local OWNER_FIELDS = { "owner", "Owner", "attacker", "Attacker", "thrower", "Thrower", "bombowner", "fakeOwner" }

    local function asPlayer(e, depth)
        depth = depth or 0
        if not IsValid(e) or depth > 3 then return nil end
        if e:IsPlayer() then return e end

        local p = asPlayer(e:GetOwner(), depth + 1)
        if p then return p end

        for _, f in ipairs(OWNER_FIELDS) do
            local v = e[f]
            if v ~= nil and v ~= e then
                p = asPlayer(v, depth + 1)
                if p then return p end
            end
        end

        return asPlayer(e:GetPhysicsAttacker(), depth + 1)
    end

    -- the player responsible for a damage event: the attacker first, then the inflictor
    function S.ResolveKiller(attacker, inflictor)
        return asPlayer(attacker) or asPlayer(inflictor)
    end

    -- Anything a player can hurt counts as something they can kill: NPCs, NextBots, bots, custom
    -- enemies from any mod, scripted entities with their own health... Only plainly non-living map /
    -- item / prop classes are left out (a smashed crate is not a kill).
    local IGNORE_PREFIX = { "prop_", "func_", "item_", "weapon_", "gmod_", "env_", "trigger_", "info_",
        "phys_", "point_", "logic_", "path_", "keyframe_", "move_rope", "beam", "physics_", "worldspawn" }

    local function ignoredClass(ent)
        local class = ent:GetClass()
        for _, pre in ipairs(IGNORE_PREFIX) do
            if string.sub(class, 1, #pre) == pre then return true end
        end
        return false
    end

    local function trackable(victim)
        if not IsValid(victim) or victim:IsWorld() then return false end
        if victim:IsPlayer() or victim:IsNPC() or victim:IsNextBot() then return true end
        return not ignoredClass(victim) and not victim:IsWeapon() and not victim:IsVehicle()
    end

    -- Players who were hurt by another player and have not died yet. PlayerDeath does not fire for
    -- every way a Z-City player can die (KillSilent, a body swap...), so this list is polled too.
    S.playerWatch = S.playerWatch or {}

    local function noteHit(victim, atk, infl)
        if not trackable(victim) then return end
        local killer = S.ResolveKiller(atk, infl)
        if not killer or killer == victim then return end
        victim.SandLastHit = { atk = killer, t = CurTime() }
        if victim:IsPlayer() then S.playerWatch[victim] = { killer = killer, t = CurTime() } end
        return killer
    end

    -- Entities a player has hurt and that have not died yet. A kill is noticed three ways: the normal
    -- death hooks, the damage that took the last health, and this list, which is polled: it catches
    -- enemies that die by their own code (SetHealth(0) in Think, Remove() after a death animation...).
    -- [entity] = { killer = player, t = CurTime() of the last hit, selfHealth = true if Health() was 0 }
    S.killWatch = S.killWatch or {}
    local WATCH_WINDOW = 60  -- seconds after the last hit during which a death counts
    local WATCH_SELF   = 10  -- same for entities that do not use Health() (custom health systems)

    hook.Add("HomigradDamage", "Sandevistan_PsyKillCredit", function(ply, dmgInfo)
        if dmgInfo then noteHit(ply, dmgInfo:GetAttacker(), dmgInfo:GetInflictor()) end
    end)

    hook.Add("EntityTakeDamage", "Sandevistan_PsyKillCredit", function(target, dmg)
        if not trackable(target) then return end
        local killer = noteHit(target, dmg:GetAttacker(), dmg:GetInflictor())
        if killer and not target:IsPlayer() then -- players are settled by PlayerDeath
            if target:Health() > 0 then target.SandKillCredited = nil end -- alive again / new life
            S.killWatch[target] = { killer = killer, t = CurTime(), selfHealth = target:Health() <= 0 and not target:IsNPC() }
        end
    end, HOOK_MONITOR_LOW or HOOK_LOW)

    -- The killer: from the death event itself, otherwise whoever hurt the victim last (a victim who
    -- bleeds out, burns or is finished by a Z-City organism with a bare :Kill() has no attacker).
    local function killerOf(victim, attacker, inflictor)
        local killer = S.ResolveKiller(attacker, inflictor)
        local hit = victim.SandLastHit
        if not killer and hit and CurTime() - hit.t <= KILL_CREDIT_WINDOW then killer = hit.atk end
        victim.SandLastHit = nil
        if IsValid(killer) and killer ~= victim then return killer end
    end

    -- A kill by a player at MAX Cyberpsychosis (a person or an NPC, by any means, with the implant on
    -- or off) restarts their kill clock.
    function S.CreditKill(killer)
        if not (IsValid(killer) and killer:IsPlayer() and killer:Alive()) then return end
        if killer:GetNWInt("sandevistan_psy", 0) < 2 then return end
        if S.dying and S.dying[killer] then return end -- too late: a kill no longer buys time

        -- A kill while MORE than 2:49 (169 s) is still left on the clock (i.e. a kill within the
        -- first 11 s after the last one) wipes the vomit-blood stacks.
        local by = killer.SandKillBy
        if by and by - CurTime() > S.VOMIT_RESET_LEFT then
            killer.SandStreak, killer.SandStreakT = 0, nil
            killer.SandUseTimes = nil
        end

        armKillTimer(killer) -- the HUD clock jumping back up is the confirmation
    end

    -- One credit per death, however many of the paths below notice it.
    local function creditPlayerDeath(victim, attacker, inflictor)
        if not IsValid(victim) then return end
        if victim.SandCreditAt and CurTime() - victim.SandCreditAt < 3 then return end

        -- suicide / accident / nobody: no kill. Everybody else counts.
        local killer = killerOf(victim, attacker, inflictor)
        if not killer then
            local w = S.playerWatch[victim]
            if w and CurTime() - w.t <= KILL_CREDIT_WINDOW and IsValid(w.killer) and w.killer ~= victim then killer = w.killer end
        end
        S.playerWatch[victim] = nil
        if not killer then return end

        victim.SandCreditAt = CurTime()
        S.Debug("kill credit:", killer, "killed", victim)
        S.CreditKill(killer)
    end

    -- DoPlayerDeath runs first and always has the attacker; PlayerDeath and the poll are the backups.
    hook.Add("DoPlayerDeath", "Sandevistan_PsyKill", function(victim, attacker, dmg)
        creditPlayerDeath(victim, attacker, IsValid(attacker) and attacker or nil)
    end, HOOK_HIGH)

    hook.Add("PlayerDeath", "Sandevistan_PsyKill", function(victim, inflictor, attacker)
        creditPlayerDeath(victim, attacker, inflictor)
    end, HOOK_HIGH) -- before the death reset hook

    -- a hurt player who stopped being alive without any death hook telling us
    S.rawTimerCreate("Sandevistan_PlayerKillWatch", 0.2, 0, function()
        local now = CurTime()
        for victim, w in pairs(S.playerWatch) do
            if not IsValid(victim) or now - w.t > KILL_CREDIT_WINDOW then
                S.playerWatch[victim] = nil
            elseif not victim:Alive() then
                creditPlayerDeath(victim, w.killer, nil)
            end
        end
    end)

    -- Everything that is not a player. Each one is credited once.
    local function npcKilled(ent, attacker, inflictor)
        if not IsValid(ent) or ent.SandKillCredited or ent:IsPlayer() then return end

        local w = S.killWatch[ent]
        S.killWatch[ent] = nil

        local killer = killerOf(ent, attacker, inflictor) or (w and IsValid(w.killer) and w.killer or nil)
        if not killer or killer == ent then return end

        ent.SandKillCredited = true
        S.CreditKill(killer)
    end

    hook.Add("OnNPCKilled", "Sandevistan_PsyKillNPC", npcKilled)

    hook.Add("PostEntityTakeDamage", "Sandevistan_PsyKillNPC", function(ent, dmg)
        if not IsValid(ent) or ent:IsPlayer() or ent:Health() > 0 then return end
        if not (ent:IsNPC() or ent:IsNextBot() or S.killWatch[ent]) then return end
        npcKilled(ent, dmg:GetAttacker(), dmg:GetInflictor())
    end)

    local function pollKillWatch()
        local now = CurTime()
        for ent, w in pairs(S.killWatch) do
            local window = w.selfHealth and WATCH_SELF or WATCH_WINDOW
            if now - w.t > window then
                S.killWatch[ent] = nil
            elseif not IsValid(ent) then
                -- it is gone (removed after dying / dissolving / turning into a corpse)
                S.killWatch[ent] = nil
                S.CreditKill(w.killer)
            elseif not w.selfHealth and ent:Health() <= 0 then
                npcKilled(ent, nil, nil)
            end
        end
    end

    -- Immunosuppressants: cure the WEAK stage. MAX Cyberpsychosis is past saving.
    -- returns "cured", "none" (nothing to cure) or "max" (too far gone)
    function S.CurePsychosis(ply)
        if not IsValid(ply) then return "none" end
        local stage = ply:GetNWInt("sandevistan_psy", 0)
        if stage >= 2 then return "max" end
        if stage < 1 then return "none" end

        psyReset(ply) -- stage 0 and the use counter back to nothing, so the climb starts over
        return "cured"
    end

    -- Out of time = dead. Called every half second and whenever the implant turns off.
    function S.CheckPsychosisDeadlines()
        if S.IsActive() then return end -- time is stopped: it waits (see above)

        local now = CurTime()
        for _, p in ipairs(player.GetAll()) do
            local by = p.SandKillBy
            if by and p:Alive() and p:GetNWInt("sandevistan_psy", 0) >= 2 then
                local left = by - now
                if left <= 0 then
                    p.SandKillBy = nil
                    S.BeginPsychoDeath(p)
                end
            elseif by then
                p.SandKillBy = nil
            end
        end
    end

    -- 3 uses within 90 s (sliding window) -> the blood vomit. Independent of cyberpsychosis.
    -- SysTime on purpose: it keeps running while time is stopped.
    local function registerDropletUse(ply)
        local need, window = S.cvDropUses:GetInt(), S.cvDropWindow:GetFloat()
        if need <= 0 then ply.SandUseTimes = nil return end

        local now = SysTime()
        local times = ply.SandUseTimes or {}
        local kept = {}
        for _, t in ipairs(times) do
            if now - t <= window then kept[#kept + 1] = t end
        end
        kept[#kept + 1] = now

        if #kept >= need then
            ply.SandUseTimes = nil -- starts over after the vomit
            S.VomitBlood(ply)
        else
            ply.SandUseTimes = kept
        end
    end

    local function registerUse(ply)
        if not IsValid(ply) or S.HasAdminImplant(ply) then return end -- admin implant never counts

        registerDropletUse(ply)

        if not S.cvPsychosis:GetBool() or not S.MoodlesInstalled() then return end

        ply.SandUses   = (ply.SandUses or 0) + 1
        ply.SandWeakAt = ply.SandWeakAt or math.random(3, 4)
        ply.SandFullAt = ply.SandFullAt or math.random(5, 6)

        local stage = 0
        if ply.SandUses >= ply.SandFullAt then
            stage = 2
        elseif ply.SandUses >= ply.SandWeakAt then
            stage = 1
        end

        if stage ~= ply:GetNWInt("sandevistan_psy", 0) then
            setStage(ply, stage)
        end
    end

    ----------------------------------------------------------------------------
    -- A MAX cyberpsycho who wakes up from unconsciousness (Z-City: HG_OnWakeOtrub) comes back with a
    -- surge: the sound of electricity, a second of bloom on their screen (client, cl_psyfx.lua) and
    -- their implant switches itself on a moment later.
    ----------------------------------------------------------------------------
    S.cvDebug = S.cvDebug or CreateConVar("sandevistan_debug", "0", FCVAR_ARCHIVE,
        "Print cyberpsychosis wake-up / reset events to the server console")
    function S.Debug(...)
        if not S.cvDebug:GetBool() then return end
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        MsgC(Color(120, 255, 190), "[Sandevistan] ", color_white, string.format("%.2f ", CurTime()), table.concat(parts, " "), "\n")
    end

    local ZAPS = { 1, 2, 3, 5, 6, 7, 8, 9 } -- ambient/energy/zapN.wav that exist in the base game

    -- Z-City organism fields that make up brain damage / brain fog / being out cold. Whatever exists on
    -- the organism is put back to healthy; unknown fields are simply skipped.
    local BRAIN_ZERO = { "brain", "brainDamage", "disorientation", "disorient", "fog", "brainfog", "confusion", "concussion" }
    local BRAIN_FULL = { "consciousness" }

    function S.HealBrain(ply)
        local org = IsValid(ply) and ply.organism
        if not istable(org) then return end

        for _, k in ipairs(BRAIN_ZERO) do
            if isnumber(org[k]) then org[k] = 0 end
        end
        for _, k in ipairs(BRAIN_FULL) do
            if isnumber(org[k]) then org[k] = 1 end
        end
        if org.otrub then org.otrub = false end
        -- the brain may be a sub-table in some Z-City versions
        if istable(org.brain) then
            for k, v in pairs(org.brain) do
                if isnumber(v) and k ~= "max" then org.brain[k] = 0 end
            end
        end
        if isfunction(ply.SyncOrganism) then pcall(ply.SyncOrganism, ply) end
    end

    -- Broken and dislocated bones: every organism field (and one table level below, for per-limb
    -- tables) whose name says dislocation / fracture / broken is cleared. Amputations and
    -- ordinary limb damage are left alone.
    local BONE_WORDS = { "dislocat", "fractur", "broken", "broke" }

    local function isBoneKey(k)
        if not isstring(k) then return false end
        k = k:lower()
        for _, w in ipairs(BONE_WORDS) do
            if k:find(w, 1, true) then return true end
        end
        return false
    end

    local function clearBones(t, depth)
        for k, v in pairs(t) do
            if isBoneKey(k) then
                if isbool(v) then t[k] = false
                elseif isnumber(v) then t[k] = 0
                elseif istable(v) then
                    for kk, vv in pairs(v) do
                        if isbool(vv) then v[kk] = false elseif isnumber(vv) then v[kk] = 0 end
                    end
                end
            elseif istable(v) and depth < 2 and k ~= "owner" and k ~= "ply" then
                clearBones(v, depth + 1)
            end
        end
    end

    function S.HealBones(ply)
        local org = IsValid(ply) and ply.organism
        if not istable(org) then return end
        clearBones(org, 1)
        if isfunction(ply.SyncOrganism) then pcall(ply.SyncOrganism, ply) end
    end

    -- Going out cold wipes the cyberpsycho's ORGANISM with Z-City's own reset (hg.organism.Clear: the
    -- same one a fresh spawn gets - wounds, bleeding, pain, brain, bones, blood, unconsciousness...).
    -- The cyberpsychosis itself (stage, use counter, kill clock) is not part of the organism and is
    -- untouched; only Z-City's berserk (fury-13) lives in the organism, so it is put straight back.
    function S.ResetOrganism(ply)
        local org = IsValid(ply) and ply.organism
        if not istable(org) then return end

        local done = false
        if hg and hg.organism and isfunction(hg.organism.Clear) then
            local ok, err = pcall(hg.organism.Clear, org)
            done = ok
            if not ok then ErrorNoHalt("[Sandevistan] organism reset failed: " .. tostring(err) .. "\n") end
        end
        if not done then -- no Z-City reset to call: heal what we know about
            S.HealBrain(ply)
            S.HealBones(ply)
        end

        applyFury(ply)
        ply.fullsend = true -- Z-City sends the whole organism to the client on its next tick
    end

    function S.ReviveSurge(ply)
        if not (IsValid(ply) and ply:Alive()) then return end
        if S.dying and S.dying[ply] then return end -- the end has started: no more waking up
        -- the reset happens EVERY time it is called (Z-City may knock them out again at once);
        -- only the zap + bloom + implant switch-on are limited to one per wake-up
        S.ResetOrganism(ply)

        if ply.SandWakeT and CurTime() - ply.SandWakeT < 0.5 then return end
        ply.SandWakeT = CurTime()
        S.Debug("wake-up surge for", ply)

        ply:EmitSound("ambient/energy/zap" .. ZAPS[math.random(#ZAPS)] .. ".wav", 80, math.random(95, 110))
        net.Start("Sandevistan_Revive")
        net.Send(ply)

        timer.Simple(0.25, function()
            if not (IsValid(ply) and ply:Alive() and S.HasImplant(ply)) then return end
            if not S.activeUser then
                S.Activate(ply)
            elseif S.activeUser ~= ply and not S.counters[ply] then
                S.ActivateCounter(ply) -- somebody else's time stop is running: break out of it
            end
        end)
    end

    hook.Add("HG_OnWakeOtrub", "Sandevistan_PsyRevive", function(ply)
        if IsValid(ply) and ply:IsPlayer() and ply:GetNWInt("sandevistan_psy", 0) >= 2 then
            S.ReviveSurge(ply)
        end
    end)

    -- A MAX cyberpsycho never stays out cold: the moment Z-City puts them into unconsciousness
    -- they wake up, brain damage and fog gone, and the implant switches itself on.
    S.rawTimerCreate("Sandevistan_PsyNoOtrub", 0.05, 0, function()
        for _, p in ipairs(player.GetAll()) do
            if p:Alive() and p:GetNWInt("sandevistan_psy", 0) >= 2 then
                local org = p.organism
                if istable(org) and org.otrub then
                    p.SandOtrubT = CurTime() -- remembered so a respawn caused by waking up is not a new life
                    S.ReviveSurge(p)
                end
            end
        end
    end)

    -- Remember who is in Z-City fake right now (and who just left it), see the PlayerSpawn hook below.
    local FAKE_SPAWN_GRACE = 3
    S.rawTimerCreate("Sandevistan_PsyFakeWatch", 0.05, 0, function()
        for _, p in ipairs(player.GetAll()) do
            if p:Alive() and p:GetNWInt("sandevistan_psy", 0) >= 1 and S.InFake(p) then
                p.SandFakeT = CurTime()
            end
        end
    end)

    hook.Add("PlayerDeath", "Sandevistan_PsyReset", function(ply)
        if IsValid(ply) then ply.SandDied = true end
        S.Debug("death:", ply)
        psyReset(ply)
    end)

    hook.Add("PlayerSpawn", "Sandevistan_PsyReset", function(ply)
        if not IsValid(ply) then return end

        -- Z-City can respawn the body when someone wakes up from unconsciousness. That is NOT a new
        -- life: a MAX cyberpsycho who was out cold a moment ago (and did not die) keeps the disease.
        local stage = ply:GetNWInt("sandevistan_psy", 0)
        local sameLife = not ply.SandDied
            and stage >= 2
            and CurTime() - (ply.SandOtrubT or -99) < 8

        -- Standing up from Z-City's fake (ragdoll) can respawn the player too. That is not a new life
        -- either: whoever was in fake a moment ago and did not die keeps the disease (weak or MAX).
        if not sameLife and not ply.SandDied and stage >= 1
            and (S.InFake(ply) or CurTime() - (ply.SandFakeT or -99) < FAKE_SPAWN_GRACE
                or CurTime() - (ply.SandFakeUpT or -99) < 1) then -- (SandFakeUpT: see the "Fake Up" hook below)
            sameLife = true
        end
        ply.SandDied = nil
        S.Debug("spawn:", ply, sameLife and "(woke up / stood up, cyberpsychosis kept)" or "(new life, reset)")
        if sameLife then return end

        psyReset(ply)
        ply.SandLastHit = nil -- a new life: nobody hurt them yet
    end)

    -- Standing up from Z-City's fake (hg.FakeUp) respawns the player with ply:Spawn(). That is the
    -- same life, so the cyberpsychosis must survive it - also in the middle of a time stop. Z-City
    -- runs the "Fake Up" hook right before the respawn: the state is written down there, the spawn
    -- hook above is told it is a stand-up, and if anything still wiped the stage it is given back.
    local function restorePsy(ply, keep)
        if not (IsValid(ply) and ply:Alive()) or ply.SandKeep ~= keep or ply.SandDied then return end
        if ply:GetNWInt("sandevistan_psy", 0) >= keep.stage then return end -- nothing was lost

        S.Debug("stand-up wiped the cyberpsychosis, restoring stage", keep.stage, "for", ply)
        ply.SandUses, ply.SandWeakAt, ply.SandFullAt = keep.uses, keep.weakAt, keep.fullAt
        ply.SandStreak, ply.SandStreakT = keep.streak, keep.streakT
        ply:SetNWInt("sandevistan_psy", keep.stage)
        if keep.stage >= 2 then
            applyFury(ply)
            if keep.left then -- the kill clock carries on where it was (no new "Cyberpsychosis" notice)
                ply.SandKillBy = CurTime() + keep.left
                ply:SetNWFloat("sandevistan_killby", ply.SandKillBy)
            end
        end
    end

    hook.Add("Fake Up", "Sandevistan_PsyKeep", function(ply)
        if not (IsValid(ply) and ply:IsPlayer()) then return end
        local stage = ply:GetNWInt("sandevistan_psy", 0)
        if stage < 1 then return end

        local keep = {
            stage = stage, uses = ply.SandUses, weakAt = ply.SandWeakAt, fullAt = ply.SandFullAt,
            streak = ply.SandStreak, streakT = ply.SandStreakT,
            left = ply.SandKillBy and math.max(1, ply.SandKillBy - CurTime()) or nil,
        }
        ply.SandKeep = keep
        ply.SandFakeUpT = CurTime()

        for _, delay in ipairs({ 0, 0.1, 0.5, 1.5 }) do
            S.rawTimerSimple(delay, function() restorePsy(ply, keep) end)
        end
    end)

    S.rawTimerCreate("Sandevistan_Fury", 0.5, 0, function()
        for _, p in ipairs(player.GetAll()) do
            if p:Alive() and p:GetNWInt("sandevistan_psy", 0) >= 2 then applyFury(p) end
        end
        S.CheckPsychosisDeadlines()
    end)

    S.rawTimerCreate("Sandevistan_KillWatch", 0.2, 0, pollKillWatch)

    -- sandevistan_psychosis_set <0|1|2> [name]: admin test command
    concommand.Add("sandevistan_psychosis_set", function(ply, _, args)
        if IsValid(ply) and not ply:IsAdmin() then return end
        local stage = math.Clamp(tonumber(args[1]) or 0, 0, 2)

        local target = ply
        if args[2] then
            for _, p in ipairs(player.GetAll()) do
                if string.find(string.lower(p:Nick()), string.lower(args[2]), 1, true) then target = p break end
            end
        end
        if not IsValid(target) then return end

        setStage(target, stage)
    end)

    ----------------------------------------------------------------------------
    -- Activate / Deactivate
    ----------------------------------------------------------------------------
    -- Shared checks for the main user and for freed players.
    local function canUse(ply)
        -- a cyberpsycho who is already collapsing has nothing left to switch on
        if S.dying and S.dying[ply] then return false end

        -- the admin implant has no limits at all
        if S.HasAdminImplant(ply) then return true end

        if ply:HasWeapon(S.WEAPON_ADMIN) and not ply:HasWeapon(S.WEAPON) then
            S.Notify(ply, "The admin implant only works for admins.", "sand_adminimplant", 3)
            return false
        end

        if S.cvAdminOnly:GetBool() and not ply:IsAdmin() then
            S.Notify(ply, "Admins only.", "sand_adminsonly", 3)
            return false
        end

        if not S.HasImplant(ply) then
            return false
        end

        -- MAX Cyberpsychosis: no cooldown
        if S.NoCooldown(ply) then return true end

        local cd = S.cooldowns[cooldownKey(ply)]
        if cd and cd > SysTime() then
            S.Notify(ply, string.format("Recharging... %ds", math.ceil(cd - SysTime())), "sand_recharge", 1)
            return false
        end

        return true
    end

    -- Out cold (Z-City org.otrub) = no implant. (A MAX cyberpsycho never stays out cold, see
    -- S.ReviveSurge: they are woken first, then the implant is switched on.)
    function S.IsUnconscious(ply)
        local org = IsValid(ply) and ply.organism
        return istable(org) and org.otrub and true or false
    end

    local function blockedUnconscious(ply)
        if not S.IsUnconscious(ply) then return false end
        S.Notify(ply, "You can't use the implant while unconscious.", "sand_otrub", 1)
        return true
    end

    function S.Activate(ply)
        if S.activeUser or not IsValid(ply) or not ply:Alive() then return end
        if blockedUnconscious(ply) then return end
        if not canUse(ply) then return end

        S.activeUser = ply
        local dur = userDuration(ply)
        S.userEnd = { [ply] = dur > 0 and (SysTime() + dur) or nil }
        S.counters = {}
        S.fakeSeen, S.fakeGone = {}, {}
        S.heldDamage, S.bleedSaved, S.grace = {}, {}, {}
        S.heldSounds, S.heldSoundCount, S.sndSeen = {}, {}, { server = {}, client = {} }
        S.clocks, S.startCT = {}, CurTime()
        S.blastQueue = {}

        SetGlobalEntity("sandevistan_user", ply)
        wrapAllBlasts() -- every IED / claymore / SLAM / breach charge that exists is guarded before anything moves
        freezeWorld(ply)
        holdAllTimers() -- fuses that were already running stand still too
        pauseBleeding(true)
        freezeVictims()
        wrapFakeUp()
        fakeGuard() -- remember everybody who is in fake right now
        broadcastState(ply, true)
        registerUse(ply)
    end

    -- Another player switches their own implant on while the time stop is running: they (and their
    -- screen) are freed. This is NOT a second freeze of the world - there is one time stop, and it
    -- goes on for as long as ANY user is left. Every user has a time limit of their own and can
    -- switch theirs off whenever they like, independently of the others (S.EndUser); the moment they
    -- do they are frozen like everybody else again.
    function S.ActivateCounter(ply)
        if not S.activeUser or not IsValid(ply) or not ply:Alive() then return end
        if ply == S.activeUser or S.counters[ply] then return end
        if blockedUnconscious(ply) then return end
        if not canUse(ply) then return end

        S.counters[ply] = true
        local dur = userDuration(ply)
        S.userEnd[ply] = dur > 0 and (SysTime() + dur) or nil
        ply:SetNWBool("sandevistan_free", true)
        unfreezePlayer(ply) -- every debuff of the first implant is lifted

        -- their own fake body was frozen with everything else: give it back
        local rag = S.GetFakeRagdoll(ply)
        if IsValid(rag) then S.ReleaseEntity(rag) end

        broadcastCounter(ply, true, true)
        registerUse(ply)
    end

    -- ONE user's implant goes off (they pressed the bind, ran out of time, died, lost the implant...).
    -- The others carry on untouched. The time stop itself only ends when nobody is left; if the user
    -- who started it is the one leaving, it is handed over to one of the others.
    function S.EndUser(ply)
        local main = S.activeUser
        if not main then return end

        local isMain = (ply == main)
        if not isMain and not S.counters[ply] then return end

        if isMain then
            local heir
            for _, p in ipairs(player.GetAll()) do
                if S.counters[p] and p:Alive() and S.HasImplant(p) then heir = p break end
            end
            if not heir then S.Deactivate() return end -- the last one: time resumes

            S.counters[heir] = nil
            S.activeUser = heir
            SetGlobalEntity("sandevistan_user", heir)
            heir:SetNWBool("sandevistan_free", false)
        else
            S.counters[ply] = nil
        end

        S.userEnd[ply] = nil
        if IsValid(ply) then
            ply:SetNWBool("sandevistan_free", false)
            startCooldown(ply)
            broadcastCounter(ply, false, true)
        end

        -- an ordinary frozen player again (freeze, fake body, held in place)
        freezeVictims()
        sweep()
    end

    -- The whole time stop ends: everything is released, everybody who was still on recharges.
    function S.Deactivate()
        local ply = S.activeUser
        if not ply and not IsValid(GetGlobalEntity("sandevistan_user")) then return end

        S.activeUser = nil
        S.userEnd = {}
        SetGlobalEntity("sandevistan_user", NULL)

        for c in pairs(S.counters) do
            if IsValid(c) then
                startCooldown(c)
                broadcastCounter(c, false, false)
            end
        end
        S.counters = {}
        for _, p in ipairs(player.GetAll()) do
            if p:GetNWBool("sandevistan_free", false) then p:SetNWBool("sandevistan_free", false) end
        end
        S.fakeSeen, S.fakeGone = {}, {}

        -- bodies frozen mid-air: no fall/crush damage for a moment after they are let go
        local graceUntil = SysTime() + 0.75
        for _, p in ipairs(player.GetAll()) do
            if p ~= ply and p:Alive() then
                S.grace[p] = graceUntil
                local rag = S.GetFakeRagdoll(p)
                if rag then S.grace[rag] = graceUntil end
            end
        end

        for p in pairs(S.frozenPlayers) do unfreezePlayer(p) end
        unfreezeWorld()
        releaseTimers() -- held fuses carry on / start now; clock fields stop being held
        S.startCT = nil
        aiRestore()
        resumeBleeding()
        releaseBullets()
        releaseDamage()
        releaseBlasts() -- queued IED / claymore / SLAM / breach charge detonations
        releaseSounds()

        if IsValid(ply) then startCooldown(ply) end
        broadcastState(IsValid(ply) and ply or NULL, false)

        -- a MAX Cyberpsychosis deadline that fell due while time was stopped is settled now, after the
        -- held hits above have landed (and counted)
        S.CheckPsychosisDeadlines()
    end

    -- The bind: switches the user's OWN implant on or off.
    function S.Toggle(ply)
        if not IsValid(ply) then return end

        if S.activeUser then
            if S.activeUser == ply or S.counters[ply] then
                S.EndUser(ply)
            else
                S.ActivateCounter(ply)
            end
        else
            S.Activate(ply)
        end
    end

    concommand.Add("sandevistan_toggle", function(ply)
        S.Toggle(ply)
    end)

    local nextSweep, nextBleed = 0, 0

    hook.Add("Think", "Sandevistan_Think", function()
        if not S.activeUser then return end

        -- Every user on their own: dead, gone, lost the implant or out of time = THEIR implant goes off
        -- (the time stop only ends with the last one). Collected first, changed afterwards.
        local ending = {}
        local burnout = {}
        local now = SysTime()
        local main = S.activeUser
        if not IsValid(main) or not main:Alive() or not S.HasImplant(main) then
            ending[#ending + 1] = main
        end
        for c in pairs(S.counters) do
            if not IsValid(c) or not c:Alive() or not S.HasImplant(c) then
                ending[#ending + 1] = c
            end
        end
        for u, t in pairs(S.userEnd) do
            if now < t then continue end
            -- An MTDM implant that runs the whole timer out does not just switch off: the head
            -- burns out, the same way the total use limit below does it.
            if u.mtdmSand and IsValid(u) and u:Alive() then
                burnout[#burnout + 1] = u
            else
                ending[#ending + 1] = u
            end
        end

        for _, u in ipairs(ending) do
            if not S.activeUser then return end -- that was the last one
            S.EndUser(u)
        end

        for _, u in ipairs(burnout) do
            if not S.activeUser then break end
            if not IsValid(u) or not u:Alive() or not S.HasImplant(u) then continue end
            if S.activeUser ~= u and not S.counters[u] then continue end
            S.useTime = S.useTime or {}
            S.useTime[u] = nil
            u.mtdmSandVomit = nil
            S.EndUser(u)
            if IsValid(u) and hg and hg.ExplodeHead then hg.ExplodeHead(u) end
        end
        if not S.activeUser then return end

        -- Total implant time: the head burns out when the role's limit is reached. MTDM sets the
        -- limit for its own implants (15 s for the vagrant one, 30 s for the auditor scout); any
        -- other implant keeps the old 30 s. At 7 seconds of use the player vomits blood.
        S.useTime = S.useTime or {}
        local dt = FrameTime()
        local using = {}
        if IsValid(S.activeUser) then using[#using + 1] = S.activeUser end
        for c in pairs(S.counters) do using[#using + 1] = c end

        for _, u in ipairs(using) do
            if not IsValid(u) then continue end

            local used = (S.useTime[u] or 0) + dt
            S.useTime[u] = used

            if used >= 7 then
                if u.mtdmSand and not u.mtdmSandVomit then
                    u.mtdmSandVomit = true
                    S.VomitBlood(u)
                end
            else
                u.mtdmSandVomit = nil
            end

            local limit = u.mtdmSandDuration
            if not limit or limit <= 0 then limit = 30 end
            if used < limit then continue end

            S.useTime[u] = 0
            u.mtdmSandVomit = nil
            if S.activeUser then S.EndUser(u) end
            if IsValid(u) and hg and hg.ExplodeHead then hg.ExplodeHead(u) end
        end
        if not S.activeUser then return end

        -- Flying NPCs: held in place every tick (their own AI / physics keeps nudging them)
        for ent, info in pairs(S.frozen) do
            if info.kind == "flyer" and IsValid(ent) then holdFlyer(ent, info) end
        end

        -- NextBots keep re-setting their own speed, so hold them every tick.
        for ent, info in pairs(S.frozen) do
            if info.kind == "nextbot" and IsValid(ent) and ent.loco then
                ent.loco:SetDesiredSpeed(0)
                ent.loco:SetVelocity(vector_origin)
                ent:SetPlaybackRate(0)
            end
        end

        local rescan = false
        if SysTime() >= nextBleed then
            nextBleed = SysTime() + 0.25
            rescan = true
        end
        pauseBleeding(rescan)

        tickClocks()

        if SysTime() >= nextSweep then
            nextSweep = SysTime() + 0.25
            sweep()
        end
    end)

    hook.Add("PostCleanupMap", "Sandevistan_Cleanup", function()
        S.frozen = {}
        S.held = {}
        S.heldDamage, S.bleedSaved, S.bleedFields = {}, {}, {}
        S.heldSounds, S.heldSoundCount, S.sndSeen = {}, {}, { server = {}, client = {} }
        S.clocks = {}
        S.blastQueue = {} -- the map was wiped: those explosives no longer exist
        S.killWatch = {}  -- ...and nothing on it died to anybody
        if S.activeUser then S.Deactivate() end
    end)

    -- Make sure nothing stays frozen if this file is reloaded while active.
    if S.activeUser == nil then
        SetGlobalEntity("sandevistan_user", NULL)
    end
end

--------------------------------------------------------------------------------
-- CLIENT
--------------------------------------------------------------------------------
if CLIENT then
    include("sandevistan/cl_visuals.lua")
    include("sandevistan/cl_moodle.lua")
    include("sandevistan/cl_song.lua")
    include("sandevistan/cl_psyfx.lua")
end


-- the total implant time is per life (useTime only exists once someone has used the implant)
local function resetUseTime(ply)
    if SANDEVISTAN and SANDEVISTAN.useTime then SANDEVISTAN.useTime[ply] = nil end
end

hook.Add("PlayerDeath", "Sandevistan_UseTimerReset", resetUseTime)
hook.Add("PlayerSpawn", "Sandevistan_UseTimerReset", resetUseTime)
