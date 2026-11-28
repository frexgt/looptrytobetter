-- "addons\\loop\\lua\\sandevistan\\cl_song.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
--[[
    SANDEVISTAN - "runneredge" song (client)

    While the local player has MAX Cyberpsychosis AND their implant is on, the song plays for them
    (ConVar sandevistan_song_always 1 = also without cyberpsychosis, any time the implant is on).
    When the implant goes off (they switch it off, run out of time, die, ...) the song PAUSES and the
    exact position is remembered; the next time they use the implant at MAX Cyberpsychosis it carries
    on from that very moment. The song loops when it reaches its end.

    The position is kept for the whole session (it is not reset by death or by the stage dropping).
    Only the player themselves hears it.

    WHAT PLAYS
      * default: sound/sandevistan/runneredge.wav (NOT part of the addon: put it at
        garrysmod/sound/sandevistan/runneredge.wav, or inside this addon). Until it exists nothing
        plays and the console says so once.
      * CUSTOM SONG: paste a link in  Spawn menu > Utilities > Sandevistan > Song  (or set the ConVar
        sandevistan_song_url). It replaces runneredge.wav for that player only.
          - a YouTube link (youtube.com/watch?v=, youtu.be/, /shorts/, /embed/, /live/, music.youtube.com):
            played by a hidden browser that opens the Media Player Redux hosted YouTube player page
            (needs internet and the Chromium-based GMod; videos that forbid playback there fall back
            to the default song, and the console says so).
          - a direct link to an audio file (.mp3 / .ogg / .wav ...): played as a stream.
        Clear the box to go back to runneredge.wav. Changing the link starts the new song from 0.

    Client ConVars:  sandevistan_song (1) on/off    sandevistan_song_volume (0.7)    sandevistan_song_url ("")
    Console:         sandevistan_song_restart       start from the beginning next time
                     sandevistan_song_preview       play / stop the song right now to test it
                     sandevistan_song_status        what the song system is doing
]]

local S = SANDEVISTAN
if not S then return end

local SONG_LENGTH = 4 * 60 + 22 -- 4:22 (runneredge.wav only: the engine's GetLength() is not trusted for it)

local cvOn  = CreateClientConVar("sandevistan_song", "1", true, false, "Play the runneredge song during MAX Cyberpsychosis + Sandevistan", 0, 1)
local cvVol = CreateClientConVar("sandevistan_song_volume", "0.7", true, false, "Volume of the runneredge song", 0, 1)
local cvUrl = CreateClientConVar("sandevistan_song_url", "", true, false, "Custom song: a YouTube link or a direct audio link (empty = runneredge.wav)")
local cvAlways = CreateClientConVar("sandevistan_song_always", "0", true, false, "Also play the song while the implant is on WITHOUT MAX Cyberpsychosis", 0, 1)

local channel          -- IGModAudioChannel (file / url modes; kept for the whole session, paused in between)
local loading = false  -- a PlayFile / PlayURL request is in flight
local savedTime = 0    -- where the song was when it was last stopped (seconds)
local playing = false  -- we want it running right now
local warned = false
local preview = false  -- sandevistan_song_preview: play it now, outside the implant
local previewSaved = 0
local holdSaved = nil -- position to put back after a test (a test must not move the real position)
local statusStr = "idle"

--------------------------------------------------------------------------------
-- Which source?  file (runneredge.wav) | url (direct audio link) | yt (YouTube link)
--------------------------------------------------------------------------------
local function ytId(u)
    local low = string.lower(u)
    if not (string.find(low, "youtu%.be/") or string.find(low, "youtube%.com") or string.find(low, "youtube%-nocookie%.com")) then return end

    local id = u:match("youtu%.be/([%w_%-]+)")
        or u:match("[?&]v=([%w_%-]+)")
        or u:match("/embed/([%w_%-]+)")
        or u:match("/shorts/([%w_%-]+)")
        or u:match("/live/([%w_%-]+)")
        or u:match("/v/([%w_%-]+)")
    if id and #id >= 11 then return string.sub(id, 1, 11) end
end

local webFailed = false -- the custom link did not work: runneredge.wav is used instead

local function source()
    local u = string.Trim(cvUrl:GetString() or "")
    if u == "" then return "file" end

    if webFailed then return "file" end -- this link did not work: the default song is used

    local id = ytId(u)
    if id then return "yt", id end

    if string.match(u, "^https?://") then return "url", u end
    return "file"
end

local function wanted()
    if preview then return true end
    if not cvOn:GetBool() then return false end

    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() then return false end
    -- MAX cyberpsychosis is required, unless "play without cyberpsychosis" is on
    if not cvAlways:GetBool() and lp:GetNWInt("sandevistan_psy", 0) < 2 then return false end

    return S.IsUser(lp)
end

local function report(msg)
    statusStr = msg
    if not warned then
        warned = true
        MsgC(Color(255, 90, 90), "[Sandevistan] song: ", msg, "\n")
    end
end

--------------------------------------------------------------------------------
-- YouTube backend - the playing system of Media Player Redux.
-- A hidden browser opens its hosted player page (a real website, so YouTube accepts the player:
-- plain YouTube pages / embeds from a game browser fail with "player configuration error").
-- The page takes   #v=<video id>&t=<start second>   and exposes  window.MediaPlayer
-- (play(), pause(), volume, currentTime ...). Lua polls the position through console messages.
--------------------------------------------------------------------------------
local PLAYER_URL = "https://gm-mediaplayer.purrcoding.com/youtube.html"

local web, webReady, webBorn = nil, false, 0
local webT, webDur, webEnded = 0, 0, false
local webId
local lastVolSent = -1
local lastLoopAt = 0

-- injected into the player page once it has loaded: reports the position 4 times a second
local MONITOR_JS = [[
(function(){
    if (window.__sandMon) return;
    window.__sandMon = true;
    setInterval(function(){
        var m = window.MediaPlayer;
        if (!m) return;
        var t = Number(m.currentTime) || 0, d = Number(m.duration) || 0;
        console.log("SANDPOS:" + t + ":" + (isFinite(d) ? d : 0) + ":" + (m.ended ? 1 : 0));
    }, 250);
})();
]]

local function killWeb()
    if IsValid(web) then web:Remove() end
    web, webReady, webId = nil, false, nil
    webT, webDur, webEnded = 0, 0, false
    lastVolSent = -1
end

local function webRun(js)
    if IsValid(web) then web:RunJavascript(js) end
end

local function volJS()
    return "if(window.MediaPlayer){MediaPlayer.volume=" .. string.format("%.3f", cvVol:GetFloat()) .. ";}"
end

local function webFail(msg)
    webFailed = true
    killWeb()
    playing = false -- the Think hook starts runneredge.wav instead
    savedTime = 0
    report(msg .. " Playing runneredge.wav instead.")
end

-- Lines the page / our monitor print to the console
local function onWebMessage(msg)
    if not isstring(msg) then return end

    if msg:sub(1, 8) == "SANDPOS:" then
        local t, d, e = msg:sub(9):match("^([%d%.%-eE+]+):([%d%.%-eE+]+):(%d)$")
        if t then
            webT, webDur, webEnded = tonumber(t) or webT, tonumber(d) or webDur, e == "1"
            webReady = true
        end
    elseif msg:sub(1, 9) == "SANDSTOP:" then
        local t = tonumber(msg:sub(10))
        if t and t >= 0 and not playing then savedTime = holdSaved or t end
    elseif msg:sub(1, 6) == "ERROR:" then
        webFail("YouTube: " .. string.Trim(msg:sub(7)) .. ".")
    elseif msg:sub(1, 13) == "CHROME_ERROR:" then
        webFail("the YouTube player page could not be loaded (" .. string.Trim(msg:sub(14)) .. ").")
    end
end

local function ensureWeb(id, startAt)
    if IsValid(web) and webId == id then return end
    killWeb()

    web = vgui.Create("DHTML")
    if not IsValid(web) then webFail("could not create the browser panel.") return end

    web:SetSize(640, 360)
    web:SetPos(0, 0)
    web:SetPaintedManually(true) -- never drawn: it is only here for the sound
    web:SetMouseInputEnabled(false)
    web:SetKeyboardInputEnabled(false)
    webId, webBorn = id, CurTime()

    web.ConsoleMessage = function(self, msg) onWebMessage(msg) end

    web.OnDocumentReady = function(self, url)
        if self ~= web then return end

        if isstring(url) and url:sub(1, 12) == "chrome-error" then
            webFail("the YouTube player page could not be loaded (no internet, or the player site is blocked).")
            return
        end

        -- older browsers do not forward console.log by themselves
        for _, f in ipairs({ "log", "error", "debug", "warn", "info" }) do
            self:AddFunction("console", f, function(m) onWebMessage(m) end)
        end

        self:QueueJavascript(MONITOR_JS)
        self:QueueJavascript(volJS())
    end

    -- the page starts the video by itself at the second given in the link
    web:OpenURL(PLAYER_URL .. "#v=" .. id .. "&t=" .. math.floor(startAt or 0))
end

-- start / resume: the exact second it stopped at
local function webResume(id)
    if not (IsValid(web) and webId == id) then
        ensureWeb(id, savedTime) -- new page: it starts at savedTime by itself
        lastVolSent = cvVol:GetFloat()
        return
    end

    if webDur > 1 and savedTime >= webDur - 1 then savedTime = 0 end
    webRun(string.format("if(window.MediaPlayer){MediaPlayer.currentTime=%f;MediaPlayer.volume=%.3f;MediaPlayer.play();}",
        savedTime, cvVol:GetFloat()))
    webEnded = false
    lastVolSent = cvVol:GetFloat()
end

local function webPause()
    webRun('(function(){var m=window.MediaPlayer;if(m){m.pause();console.log("SANDSTOP:"+m.currentTime);}})();')
end

--------------------------------------------------------------------------------
-- File / direct-link backend (IGModAudioChannel)
--------------------------------------------------------------------------------
local PATHS = {
    "sound/sandevistan/runneredge.wav",
    "sound/sandevistan/runneredge.WAV",
    "sound/runneredge.wav",
    "data/sandevistan/runneredge.wav",
}
local FLAG_TRIES = { "noplay noblock", "noplay" } -- some wav encodings only open without "noblock"

local nextTry = 0
local channelFor        -- which source the open channel belongs to ("file" or the url)
local lastT, lastAdvance = 0, 0
local playClock          -- SysTime when the current play run started
local playBase = 0       -- song position at that moment

local function findFile()
    for _, p in ipairs(PATHS) do
        if file.Exists(p, "GAME") then return p end
    end
end

local function songLength(mode)
    if mode == "file" then return SONG_LENGTH end
    if IsValid(channel) then
        local l = channel:GetLength() or 0
        if l > 1 then return l end
    end
    return nil -- unknown (live stream): the channel state tells when it ended
end

local function onChannelOpened(ch, label, mode)
    loading = false
    warned = false
    statusStr = "ok (" .. label .. ", " .. string.format("%.1f", ch:GetLength() or 0) .. " s)"

    channel = ch
    channelFor = (mode == "file") and "file" or label
    ch:EnableLooping(true)
    ch:SetVolume(cvVol:GetFloat())

    local len = songLength(mode) or 0
    if savedTime >= len - 1 and len > 0 then savedTime = 0 end -- was at the very end: start over
    if savedTime > 0 then ch:SetTime(savedTime, true) end

    -- the player may have switched the implant off again while it was loading
    playClock = nil
    lastAdvance = SysTime()
    if playing and wanted() then ch:Play() end
end

local function openFile(path, tryIdx)
    loading = true
    sound.PlayFile(path, FLAG_TRIES[tryIdx], function(ch, errCode, errStr)
        if not IsValid(ch) then
            if FLAG_TRIES[tryIdx + 1] then
                openFile(path, tryIdx + 1) -- retry with other flags
                return
            end
            loading = false
            report("could not open " .. path .. " (" .. tostring(errCode) .. ": " .. tostring(errStr)
                .. "). Re-save it as a plain 16-bit PCM .wav (44.1 kHz) and check the file is not empty.")
            return
        end
        onChannelOpened(ch, path, "file")
    end)
end

local function openUrl(url)
    loading = true
    sound.PlayURL(url, "noplay", function(ch, errCode, errStr)
        if not IsValid(ch) then
            loading = false
            report("could not open the link (" .. tostring(errCode) .. ": " .. tostring(errStr)
                .. "). It must be a direct link to an audio file (.mp3 / .ogg / .wav). Playing runneredge.wav instead.")
            webFailed = true -- falls back to the default song until the link is changed
            return
        end
        onChannelOpened(ch, url, "url")
    end)
end

local function startChannel(mode, ref)
    if IsValid(channel) or loading then return end
    if CurTime() < nextTry then return end -- never hammer the disk / network if opening keeps failing
    nextTry = CurTime() + 3

    if mode == "url" then openUrl(ref) return end

    local path = findFile()
    if not path then
        report("sound/sandevistan/runneredge.wav not found on this client. Put it in garrysmod/sound/sandevistan/ "
            .. "(or inside the addon) on the server AND restart it so clients download it.")
        return
    end

    openFile(path, 1)
end

-- Hard restart: throw the channel away and open a fresh one from 0 (always works, unlike
-- seeking/looping a stream that already ran to its end).
local function restartSong(mode, ref)
    savedTime = 0
    playClock, playBase = nil, 0
    lastT, lastAdvance = 0, SysTime()
    if IsValid(channel) then channel:Stop() end
    channel = nil
    loading = false
    nextTry = 0
    startChannel(mode, ref)
end

local function keepLooping(mode, ref)
    if not (playing and IsValid(channel)) then return end

    local now = SysTime()
    local t = channel:GetTime() or 0
    local state = channel:GetState()
    local len = songLength(mode)

    -- wall-clock position: where the song must be by now if it kept playing
    if not playClock then playClock, playBase = now, t end
    local expected = playBase + (now - playClock)

    -- stall detection (runneredge.wav only: a remote stream may legitimately buffer)
    if math.abs(t - lastT) > 0.001 then lastT, lastAdvance = t, now end
    local stalled = mode == "file" and state ~= GMOD_CHANNEL_PAUSED and (now - lastAdvance) > 1.5

    local atEnd = len and (t >= len - 0.25 or expected >= len + 1)
    if state == GMOD_CHANNEL_STOPPED or atEnd or stalled then
        restartSong(mode, ref)
    end
end

local function remember()
    if holdSaved then savedTime = holdSaved return end

    local mode = source()
    if mode == "yt" then
        if webT and webT >= 0 then
            savedTime = (webDur > 1 and webT >= webDur - 1) and 0 or webT
        end
    elseif IsValid(channel) then
        local t = channel:GetTime()
        if t and t >= 0 then
            local len = songLength(mode)
            savedTime = (len and t >= len - 1) and 0 or t
        end
    end
end

local function dropChannel()
    if IsValid(channel) then channel:Stop() end
    channel, channelFor, loading = nil, nil, false
    nextTry = 0
    playClock = nil
end

--------------------------------------------------------------------------------
-- Main loop
--------------------------------------------------------------------------------
local lastSig            -- "mode|ref" the song system is currently set up for

local function applySourceChange(sig)
    if lastSig ~= nil then
        -- the link was changed: the new song starts from the beginning
        savedTime = 0
        preview, holdSaved = false, nil
    end
    lastSig = sig
    warned = false
    dropChannel()
    killWeb()
    playing = false
end

cvars.AddChangeCallback("sandevistan_song_url", function()
    webFailed = false -- a new link deserves a new chance
end, "Sandevistan_SongUrl")

hook.Add("Think", "Sandevistan_Song", function()
    local mode, ref = source()
    local sig = mode .. "|" .. tostring(ref)
    if sig ~= lastSig then applySourceChange(sig) end

    local want = wanted()

    if want and not playing then
        if holdSaved then savedTime, holdSaved = holdSaved, nil end
        playing = true
        playClock = nil
        lastAdvance = SysTime()

        if mode == "yt" then
            webResume(ref) -- the exact moment it stopped
            statusStr = "YouTube " .. ref .. (webReady and " (playing)" or " (loading)")
        elseif IsValid(channel) then
            channel:SetVolume(cvVol:GetFloat())
            local len = songLength(mode) or 0
            if len > 0 and savedTime >= len then savedTime = 0 end
            channel:SetTime(savedTime, true) -- the exact moment it stopped
            channel:Play()
        else
            startChannel(mode, ref)
        end
    elseif not want and playing then
        playing = false
        if mode == "yt" then
            remember() -- last reported position, replaced by the exact one when the player answers
            webPause()
        else
            remember()
            if IsValid(channel) then channel:Pause() end
        end
    end

    if playing then
        if mode == "yt" then
            if IsValid(web) then
                local v = cvVol:GetFloat()
                if math.abs(v - lastVolSent) > 0.005 then
                    lastVolSent = v
                    webRun(volJS())
                end

                -- loop: back to 0 just before the end (or when the page says it ended)
                if webReady and (webEnded or (webDur > 1 and webT >= webDur - 0.4)) and CurTime() - lastLoopAt > 1.5 then
                    lastLoopAt = CurTime()
                    webT, webEnded = 0, false
                    webRun("if(window.MediaPlayer){MediaPlayer.currentTime=0;MediaPlayer.play();}")
                end

                if webReady then statusStr = string.format("YouTube %s playing at %.1f / %.1f s", ref, webT, webDur) end
                if not webReady and CurTime() - webBorn > 25 then
                    webFail("the YouTube player did not start (needs internet; the video may be restricted).")
                end
            else
                webResume(ref) -- the panel was lost: bring it back, it starts at savedTime
            end
        elseif IsValid(channel) then
            keepLooping(mode, ref)
            if IsValid(channel) then
                channel:SetVolume(cvVol:GetFloat())
                -- keep the saved spot fresh, in case the game closes the channel (map change, sound reset)
                remember()
            end
        else
            startChannel(mode, ref) -- the channel was closed under us: reopen it, it seeks to savedTime itself
        end
    end
end)

-- the channel dies on disconnect / sound reset: forget the handle, keep the position
hook.Add("ShutDown", "Sandevistan_Song", function()
    remember()
    if IsValid(channel) then channel:Stop() end
    killWeb()
end)

--------------------------------------------------------------------------------
-- Commands
--------------------------------------------------------------------------------
concommand.Add("sandevistan_song_restart", function()
    savedTime = 0
    if IsValid(channel) then channel:SetTime(0, true) end
    if playing and IsValid(web) then webRun("if(window.MediaPlayer){MediaPlayer.currentTime=0;MediaPlayer.play();}") end
end)

concommand.Add("sandevistan_song_preview", function()
    if preview then
        preview = false
        holdSaved = previewSaved or savedTime -- the real position is put back
    else
        previewSaved = holdSaved or savedTime
        holdSaved = nil
        savedTime = 0
        preview = true
    end
end)

concommand.Add("sandevistan_song_status", function()
    local lp = LocalPlayer()
    local mode, ref = source()
    MsgC(Color(120, 255, 190), "[Sandevistan] song status\n")
    print("  enabled:", cvOn:GetBool(), " volume:", cvVol:GetFloat())
    print("  source:", mode, ref or "", webFailed and "(YouTube failed, using the default song)" or "")
    print("  file found:", findFile() or "NO")
    print("  psy stage:", IsValid(lp) and lp:GetNWInt("sandevistan_psy", 0) or "?", " (needs 2" .. (cvAlways:GetBool() and ", but 'play without cyberpsychosis' is ON" or "") .. ")")
    print("  implant on (user):", IsValid(lp) and S.IsUser(lp) or false)
    print("  wanted:", wanted(), " playing flag:", playing, " channel:", IsValid(channel) and channel:GetState() or "none")
    print("  saved position:", string.format("%.1f s", savedTime))
    print("  last result:", statusStr)
end)

--------------------------------------------------------------------------------
-- Spawn menu > Utilities > Sandevistan > Song
--------------------------------------------------------------------------------
