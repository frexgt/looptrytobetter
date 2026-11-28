-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\dangerzone\\cl_dangerzone.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local zoneMat = Material("hmcd_dmzone")
local drops = {}
local wonply

local function CreateFonts()
	surface.CreateFont("ZB_DZTitle", {font = "ITC Garamond Book", size = ScreenScaleH(38), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_DZLine", {font = "ITC Garamond Book", size = ScreenScaleH(13), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_DZHud", {font = "Manrope", size = ScreenScaleH(8), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_DZTag", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
end

CreateFonts()
hook.Add("OnScreenSizeChanged", "ZB_DZFonts", CreateFonts)

net.Receive("dz_start", function()
	zb.CloseEndScreen()
	zb.ResetRoundEnd()
	zb.RemoveFade()

	MODE.ZoneCenter = net.ReadVector()
	MODE.ZoneRadius = net.ReadFloat()
	drops = {}
	wonply = nil

	surface.PlaySound("other/dangerzone.mp3")
end)

net.Receive("dz_drop", function()
	drops[#drops + 1] = {pos = net.ReadVector(), time = CurTime() + 35}
	surface.PlaySound("dz_ents/info_tips_01.wav")
end)

net.Receive("dz_end", function()
	local ent = net.ReadEntity()
	wonply = IsValid(ent) and ent or nil

	local name = wonply and wonply:GetPlayerName() or ""
	if name == "" then name = wonply and wonply:Nick() or "Nobody" end

	zb.OpenEndScreen({title = name .. " won!"})
end)

function MODE:PostDrawTranslucentRenderables(bDepth, bSkybox, isDraw3DSkybox)
	if bSkybox or isDraw3DSkybox or not MODE.ZoneCenter then return end

	render.SetMaterial(zoneMat)
	render.DrawSphere(MODE.ZoneCenter, -MODE.GetZoneRadius(), 60, 60, color_white)
end

function MODE:RenderScreenspaceEffects()
	local t = CurTime() - zb.ROUND_START
	if t > 8.5 then return end
	zb.Intro.Screen(t)
end

local function DrawDrops()
	for i = #drops, 1, -1 do
		local drop = drops[i]
		if drop.time < CurTime() then
			table.remove(drops, i)
		else
			local screen = (drop.pos + Vector(0, 0, 48)):ToScreen()
			if screen.visible then
				local dist = math.Round(lply:GetPos():Distance(drop.pos) * 0.019)
				local size = ScreenScaleH(4)
				surface.SetDrawColor(255, 255, 255, 230)
				surface.DrawOutlinedRect(screen.x - size, screen.y - size, size * 2, size * 2, 1)
				draw.SimpleText("SUPPLY DROP", "ZB_DZTag", screen.x, screen.y + size * 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
				draw.SimpleText(dist .. " M", "ZB_DZTag", screen.x, screen.y + size * 4.5, Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			end
		end
	end
end

local function DrawZoneHud()
	local start = zb.ROUND_START + MODE.ZoneDelay
	local text, value

	if CurTime() < start then
		text, value = "ZONE MOVES IN", math.ceil(start - CurTime())
	else
		text, value = "ZONE CLOSES IN", math.max(math.ceil(start + MODE.ZoneTime - CurTime()), 0)
	end

	local y = ScreenScaleH(10)
	draw.SimpleText(text, "ZB_DZTag", sw * 0.5, y, Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(string.FormattedTime(value, "%02i:%02i"), "ZB_DZHud", sw * 0.5, y + ScreenScaleH(9), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	local chipStart = lply:GetNWFloat("dzChipStart", 0)
	if lply:Alive() and chipStart > 0 then
		local left = math.max(chipStart + MODE.ChipTime - CurTime(), 0)
		local blink = math.floor(CurTime() * 8) % 2 == 0
		draw.SimpleText("HEAD CHIP ARMED  ·  RETURN TO THE ZONE", "ZB_DZHud", sw * 0.5, y + ScreenScaleH(22), Color(255, 255, 255, blink and 255 or 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		draw.SimpleText(string.format("%.1f", left), "ZB_DZHud", sw * 0.5, y + ScreenScaleH(34), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	elseif MODE.ZoneCenter and lply:Alive() and lply:GetPos():Distance(MODE.ZoneCenter) > MODE.GetZoneRadius() then
		draw.SimpleText("YOU ARE OUTSIDE THE ZONE", "ZB_DZHud", sw * 0.5, y + ScreenScaleH(22), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end
end

function MODE:HUDPaint()
	if lply:Team() == TEAM_SPECTATOR then return end

	local t = CurTime() - zb.ROUND_START

	if t > 8.5 then
		DrawZoneHud()
		DrawDrops()
		return
	end

	zb.RemoveFade()
	zb.Intro.Draw(t, {
		label = "Survival",
		title = "Danger Zone",
		line = "Be the last one standing.",
		rules = "Stay inside the zone   ·   Leave it and your head chip goes off",
	})
end

function MODE:RoundStart()
	zb.CloseEndScreen()
end
