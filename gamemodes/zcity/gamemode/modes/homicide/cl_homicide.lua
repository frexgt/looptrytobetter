-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\homicide\\cl_homicide.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE
MODE.name = "hmcd"

--\\Local Functions
local function screen_scale_2(num)
	return ScreenScale(num) / (ScrW() / ScrH())
end
--//

MODE.TypeSounds = {
	["standard"] = {"other/homicide.MP3"},
	["soe"] = "snd_jack_hmcd_disaster.mp3",
	["gunfreezone"] = "snd_jack_hmcd_panic.mp3" ,
	["suicidelunatic"] = "zbattle/jihadmode.mp3",
	["wildwest"] = "snd_jack_hmcd_wildwest.mp3",
	["supermario"] = "snd_jack_hmcd_psycho.mp3"
}
net.Receive("HMCD_RoundStart",function()
	zb.CloseEndScreen()
	zb.ResetRoundEnd()
	if MODE.ClearIntroMates then MODE.ClearIntroMates() end

	for i, ply in player.Iterator() do
		ply.isTraitor = false
		ply.isGunner = false
	end

	--\\
	lply.isTraitor = net.ReadBool()
	lply.isGunner = net.ReadBool()
	MODE.Type = net.ReadString()
	local screen_time_is_default = net.ReadBool()
	lply.SubRole = net.ReadString()
	lply.MainTraitor = net.ReadBool()
	MODE.TraitorWord = net.ReadString()
	MODE.TraitorWordSecond = net.ReadString()
	MODE.TraitorExpectedAmt = net.ReadUInt(MODE.TraitorExpectedAmtBits)
	StartTime = CurTime()
	MODE.TraitorsLocal = {}

	if(lply.isTraitor and screen_time_is_default)then
		if(MODE.TraitorExpectedAmt == 1)then
			chat.AddText("You are alone on your mission.")
		else
			if(MODE.TraitorExpectedAmt == 2)then
				chat.AddText("You have 1 accomplice")
			else
				chat.AddText("There are(is) " .. MODE.TraitorExpectedAmt - 1 .. " traitor(s) besides you")
			end

			chat.AddText("Traitor secret words are: \"" .. MODE.TraitorWord .. "\" and \"" .. MODE.TraitorWordSecond .. "\".")
		end

		if(lply.MainTraitor)then
			if(MODE.TraitorExpectedAmt > 1)then
				chat.AddText("Traitor names (only you, as a main traitor can see them):")
			end

			for key = 1, MODE.TraitorExpectedAmt do
				local traitor_info = {net.ReadColor(false), net.ReadString()}

				if(MODE.TraitorExpectedAmt > 1)then
					MODE.TraitorsLocal[#MODE.TraitorsLocal + 1] = traitor_info

					chat.AddText(traitor_info[1], "\t" .. traitor_info[2])
				end
			end
		end
	end

	lply.Profession = net.ReadString()
	--//

	if(MODE.RoleChooseRoundTypes[MODE.Type] and !screen_time_is_default)then
		MODE.DynamicFadeScreenEndTime = CurTime() + MODE.RoleChooseRoundStartTime
	else
		MODE.DynamicFadeScreenEndTime = CurTime() + MODE.DefaultRoundStartTime
	end

	MODE.RoleEndedChosingState = screen_time_is_default

	if(screen_time_is_default)then
		if istable(MODE.TypeSounds[MODE.Type]) then
			surface.PlaySound(table.Random(MODE.TypeSounds[MODE.Type]))
		else
			surface.PlaySound(MODE.TypeSounds[MODE.Type])
		end
	end

	MODE.IntroRevealed = false
end)

MODE.TypeNames = {
	["standard"] = "Standard",
	["soe"] = "State of Emergency",
	["gunfreezone"] = "Gun Free Zone",
	["suicidelunatic"] = "Suicide Lunatic",
	["wildwest"] = "Wild west",
	["supermario"] = "Super Mario"
}

--local hg_coolvetica = ConVarExists("hg_coolvetica") and GetConVar("hg_coolvetica") or CreateClientConVar("hg_coolvetica", "0", true, false, "changes every text to coolvetica because its good", 0, 1)
local font = function()
    return "Manrope"
end

surface.CreateFont("ZB_HomicideSmall", {
	font = font(),
	size = ScreenScale(15),
	weight = 400,
	antialias = true
})

surface.CreateFont("ZB_HomicideMedium", {
	font = font(),
	size = ScreenScale(15),
	weight = 400,
	antialias = true
})

surface.CreateFont("ZB_HomicideMediumLarge", {
	font = font(),
	size = ScreenScale(25),
	weight = 400,
	antialias = true
})

surface.CreateFont("ZB_HomicideLarge", {
	font = font(),
	size = ScreenScale(30),
	weight = 400,
	antialias = true
})

surface.CreateFont("ZB_HomicideHumongous", {
	font = font(),
	size = 255,
	weight = 400,
	antialias = true
})

MODE.TypeObjectives = {}
MODE.TypeObjectives.soe = {
	traitor = {
		objective = "You're geared up with items, poisons, explosives and weapons hidden in your pockets. Murder everyone here.",
		name = "a Traitor",
		color1 = Color(190,0,0),
		color2 = Color(190,0,0)
	},

	gunner = {
		objective = "You are an innocent with a hunting weapon. Find and neutralize the traitor before it's too late.",
		name = "an Innocent",
		color1 = Color(0,120,190),
		color2 = Color(158,0,190)
	},

	innocent = {
		objective = "You are an innocent, rely only on yourself, but stick around with crowds to make traitor's job harder.",
		name = "an Innocent",
		color1 = Color(0,120,190)
	},
}

MODE.TypeObjectives.standard = {
	traitor = {
		objective = "You're geared up with items, poisons, explosives and weapons hidden in your pockets. Murder everyone here.",
		name = "a Murderer",
		color1 = Color(190,0,0),
		color2 = Color(190,0,0)
	},

	gunner = {
		objective = "You are a bystander with a concealed firearm. You've tasked yourself to help police find the criminal faster.",
		name = "a Bystander",
		color1 = Color(0,120,190),
		color2 = Color(158,0,190)
	},

	innocent = {
		objective = "You are a bystander of a murder scene, although it didn't happen to you, you better be cautious.",
		name = "a Bystander",
		color1 = Color(0,120,190)
	},
}

MODE.TypeObjectives.wildwest = {
	traitor = {
		objective = "This town ain't that big for all of us.",
		name = "The Killer",
		color1 = Color(190,0,0),
		color2 = Color(190,0,0)
	},

	gunner = {
		objective = "You're the sheriff of this town. You gotta find and kill the lawless bastard.",
		name = "The Sheriff",
		color1 = Color(0,120,190),
		color2 = Color(158,0,190)
	},

	innocent = {
		objective = "We gotta get justice served over here, there's a lawless prick murdering men.",
		name = "a Fellow Cowboy",
		color1 = Color(0,120,190),
		color2 = Color(158,0,190)
	},
}

MODE.TypeObjectives.gunfreezone = {
	traitor = {
		objective = "You're geared up with items, poisons, explosives and weapons hidden in your pockets. Murder everyone here.",
		name = "a Murderer",
		color1 = Color(190,0,0),
		color2 = Color(190,0,0)
	},

	gunner = {
		objective = "You are a bystander of a murder scene, although it didn't happen to you, you better be cautious.",
		name = "a Bystander",
		color1 = Color(0,120,190)
	},

	innocent = {
		objective = "You are a bystander of a murder scene, although it didn't happen to you, you better be cautious.",
		name = "a Bystander",
		color1 = Color(0,120,190)
	},
}

MODE.TypeObjectives.suicidelunatic = {
	traitor = {
		objective = "My brother insha'Allah, don't let him down.",
		name = "a Shahid",
		color1 = Color(190,0,0),
		color2 = Color(190,0,0)
	},

	gunner = {
		objective = "Sheep fucker's gone crazy, now you need to survive.",
		name = "an Innocent",
		color1 = Color(0,120,190)
	},

	innocent = {
		objective = "Sheep fucker's gone crazy, now you need to survive.",
		name = "an Innocent",
		color1 = Color(0,120,190)
	},
}


MODE.TypeObjectives.supermario = {
	traitor = {
		objective = "You're the evil Mario! Jump around and take down everyone.",
		name = "Traitor Mario",
		color1 = Color(190,0,0),
		color2 = Color(190,0,0)
	},

	gunner = {
		objective = "You're the hero Mario! Use your jumping ability to stop the traitor.",
		name = "Hero Mario",
		color1 = Color(158,0,190),
		color2 = Color(158,0,190)
	},

	innocent = {
		objective = "You're a bystander Mario, survive and avoid the traitor's traps!",
		name = "Innocent Mario",
		color1 = Color(0,120,190)
	},
}

function MODE:RenderScreenspaceEffects()
	-- MODE.DynamicFadeScreenEndTime = MODE.DynamicFadeScreenEndTime or 0
	fade_end_time = MODE.DynamicFadeScreenEndTime or 0
	local time_diff = fade_end_time - CurTime()

	if(time_diff > 0)then
		zb.RemoveFade()

		local fade = math.min(time_diff / MODE.FadeScreenTime, 1)

		surface.SetDrawColor(0, 0, 0, 255 * fade)
		surface.DrawRect(-2, -2, ScrW() + 4, ScrH() + 4)
	end
end

local handicap = {
	[1] = "You are handicapped: your right leg is broken.",
	[2] = "You are handicapped: you are suffering from severe obesity.",
	[3] = "You are handicapped: you are suffering from hemophilia.",
	[4] = "You are handicapped: you are physically incapacitated."
}

local INTRO_END = 12
local NAME_AT = 0.7
local COVER_AT = 1.5
local TREMBLE_AT = 2.5
local REVEAL_AT = 3.1
local DETAILS_AT = 3.7
local BARS_AT = 7

local function CreateIntroFonts()
	surface.CreateFont("ZB_HmcdIntroRole", {font = "ITC Garamond Book", size = ScreenScaleH(38), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_HmcdIntroName", {font = "ITC Garamond Book", size = ScreenScaleH(20), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_HmcdIntroLine", {font = "ITC Garamond Book", size = ScreenScaleH(13), weight = 500, extended = true, antialias = true})
	surface.CreateFont("ZB_HmcdIntroHead", {font = "Manrope", size = ScreenScaleH(8), weight = 800, extended = true, antialias = true})
	surface.CreateFont("ZB_HmcdIntroTag", {font = "Manrope", size = ScreenScaleH(6.5), weight = 600, extended = true, antialias = true})
end

CreateIntroFonts()
hook.Add("OnScreenSizeChanged", "ZB_HmcdIntroFonts", CreateIntroFonts)

local function Stage(t, start, length)
	return math.ease.OutCubic(math.Clamp((t - start) / length, 0, 1))
end

local function Wrap(text, font, maxW)
	surface.SetFont(font)
	local lines, line = {}, ""
	for word in string.gmatch(text, "%S+") do
		local test = line == "" and word or line .. " " .. word
		if line ~= "" and surface.GetTextSize(test) > maxW then
			lines[#lines + 1] = line
			line = word
		else
			line = test
		end
	end
	if line ~= "" then lines[#lines + 1] = line end
	return lines
end

local function DrawTracked(text, font, cx, y, spacing, col, progress)
	surface.SetFont(font)
	local total = 0
	local widths = {}
	for i = 1, #text do
		widths[i] = surface.GetTextSize(text:sub(i, i))
		total = total + widths[i] + spacing
	end

	local x = cx - (total - spacing) / 2
	local shown = math.ceil(#text * progress)
	for i = 1, shown do
		draw.SimpleText(text:sub(i, i), font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		x = x + widths[i] + spacing
	end
end

local function DrawWobble(text, font, x, y, col, seed)
	local t = CurTime()
	local s = 1 + math.sin(t * 1.1 + seed) * 0.01

	local m = Matrix()
	m:Translate(Vector(x + math.sin(t * 0.9 + seed), y + math.cos(t * 0.7 + seed), 0))
	m:Rotate(Angle(0, math.sin(t * 0.6 + seed) * 0.4, 0))
	m:Scale(Vector(s, s, 1))
	m:Translate(Vector(-x, -y, 0))

	cam.PushModelMatrix(m, true)
		draw.SimpleText(text, font, x + 2, y + 2, Color(0, 0, 0, col.a * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(text, font, x, y, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.PopModelMatrix()
end

local function GetRoleData()
	local data = MODE.TypeObjectives[MODE.Type]
	return (lply.isTraitor and data.traitor) or (lply.isGunner and data.gunner) or data.innocent, data.innocent
end

local function GetObjective(role)
	local objective = role.objective
	local subRole = lply.SubRole and lply.SubRole ~= "" and MODE.SubRoles[lply.SubRole]

	if subRole and subRole.Objective then objective = subRole.Objective end
	if not lply.MainTraitor and lply.isTraitor then objective = "You are equipped with nothing. Help other traitors win." end
	if not MODE.RoleEndedChosingState then objective = "Round is starting..." end

	return objective
end

local function GetDetails()
	local details = {}
	local function add(tag, text, col)
		details[#details + 1] = {tag = tag, text = text, col = col}
	end

	if lply.SubRole and lply.SubRole ~= "" then
		local subRole = MODE.SubRoles[lply.SubRole]
		add("ROLE", subRole and subRole.Name or lply.SubRole)
	end

	if lply.isTraitor then
		if not lply.MainTraitor then add("RANK", "Assistant") end

		if lply.MainTraitor then
			for _, traitor in ipairs(MODE.TraitorsLocal or {}) do
				if #MODE.TraitorsLocal > 1 then add("TRAITOR", traitor[2], traitor[1]) end
			end
		elseif MODE.TraitorWord and MODE.TraitorWord ~= "" then
			add("SECRET WORDS", "\"" .. MODE.TraitorWord .. "\"  ·  \"" .. MODE.TraitorWordSecond .. "\"")
		end
	end

	if lply.Profession and lply.Profession ~= "" then
		local profession = MODE.Professions[lply.Profession]
		add("OCCUPATION", profession and profession.Name or lply.Profession)
	end

	local sickness = handicap[lply:GetLocalVar("karma_sickness", 0)]
	if sickness then add("CONDITION", sickness) end

	return details
end

local function DrawDetails(details, y, alpha)
	local rowH = ScreenScaleH(13)
	local tagX = sw * 0.5 - ScreenScaleH(6)
	local textX = sw * 0.5 + ScreenScaleH(6)

	for i, detail in ipairs(details) do
		local a = alpha * math.Clamp(alpha * #details * 1.5 - (i - 1), 0, 1)
		local col = detail.col and Color(detail.col.r, detail.col.g, detail.col.b, 255 * a) or Color(255, 255, 255, 255 * a)
		draw.SimpleText(detail.tag, "ZB_HmcdIntroTag", tagX, y, Color(255, 255, 255, 150 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(detail.text, "ZB_HmcdIntroTag", textX, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		y = y + rowH
	end
end

local SHATTER_W, SHATTER_H = 2048, 512
local shatterRT, shatterMat
local shards, cracks = {}, {}
local shardPoly = {{}, {}, {}}

local function BakeCover(text)
	if not shatterRT then
		shatterRT = GetRenderTargetEx("hg_hmcd_shatter", SHATTER_W, SHATTER_H, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8, 256), 0, IMAGE_FORMAT_RGB888)
		shatterMat = CreateMaterial("hg_hmcd_shatter_mat", "UnlitGeneric", {
			["$basetexture"] = shatterRT:GetName(),
			["$additive"] = "1",
			["$vertexcolor"] = "1",
			["$vertexalpha"] = "1",
			["$ignorez"] = "1",
		})
		shatterMat:SetTexture("$basetexture", shatterRT)
	end

	render.PushRenderTarget(shatterRT)
	render.Clear(0, 0, 0, 255, true, true)
	cam.Start2D()
		draw.SimpleText(text, "ZB_HmcdIntroRole", SHATTER_W / 2, SHATTER_H / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.End2D()
	render.PopRenderTarget()
end

local function AddShard(cx, cy, a, b, c)
	local mx = (a[1] + b[1] + c[1]) / 3
	local my = (a[2] + b[2] + c[2]) / 3
	local len = math.max(math.sqrt(mx * mx + my * my), 1)
	local speed = math.Rand(0.6, 1.6) * ScreenScaleH(240)

	local verts = {}
	for i, p in ipairs({a, b, c}) do
		verts[i] = {p[1] - mx, p[2] - my, (SHATTER_W / 2 + p[1]) / SHATTER_W, (SHATTER_H / 2 + p[2]) / SHATTER_H}
	end

	shards[#shards + 1] = {
		x = cx + mx,
		y = cy + my,
		vx = mx / len * speed,
		vy = my / len * speed - ScreenScaleH(40),
		spin = math.Rand(-7, 7),
		verts = verts,
	}
end

local function BuildShards(cx, cy, tw, th)
	shards = {}

	local cols, rows = 11, 3
	local points = {}
	for i = 0, cols do
		points[i] = {}
		for j = 0, rows do
			local x = -tw / 2 + i / cols * tw
			local y = -th / 2 + j / rows * th
			if i > 0 and i < cols then x = x + math.Rand(-0.35, 0.35) * tw / cols end
			if j > 0 and j < rows then y = y + math.Rand(-0.3, 0.3) * th / rows end
			points[i][j] = {x, y}
		end
	end

	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			local tl, tr = points[i][j], points[i + 1][j]
			local bl, br = points[i][j + 1], points[i + 1][j + 1]
			AddShard(cx, cy, tl, tr, br)
			AddShard(cx, cy, tl, br, bl)
		end
	end
end

local function BuildCracks(cx, cy)
	cracks = {}

	local rays = 18
	local reach = math.max(sw, sh) * 0.75
	for i = 1, rays do
		local angle = i / rays * math.pi * 2 + math.Rand(-0.12, 0.12)
		local step = reach * math.Rand(0.45, 1) / 6
		local x, y = cx, cy
		local ray = {{x, y}}
		for s = 1, 6 do
			local a = angle + math.Rand(-0.22, 0.22)
			x = x + math.cos(a) * step
			y = y + math.sin(a) * step
			ray[#ray + 1] = {x, y}
		end
		cracks[i] = ray
	end
end

local function DrawCracks(age)
	local fade = 1 - math.Clamp((age - 0.2) / 0.8, 0, 1)
	if fade <= 0 then return end

	local grow = Stage(age, 0, 0.14)
	surface.SetDrawColor(255, 255, 255, 200 * fade)
	for _, ray in ipairs(cracks) do
		for s = 1, math.floor((#ray - 1) * grow) do
			local a, b = ray[s], ray[s + 1]
			surface.DrawLine(a[1], a[2], b[1], b[2])
			surface.DrawLine(a[1] + 1, a[2], b[1] + 1, b[2])
		end
	end
end

local function DrawShards(age)
	local fade = 1 - math.Clamp(age / 1.1, 0, 1)
	if fade <= 0 or not shatterMat then return end

	local shade = 255 * fade
	local gravity = ScreenScaleH(500)
	surface.SetMaterial(shatterMat)
	surface.SetDrawColor(shade, shade, shade, 255)

	for _, shard in ipairs(shards) do
		local x = shard.x + shard.vx * age
		local y = shard.y + shard.vy * age + 0.5 * gravity * age * age
		local cs, sn = math.cos(shard.spin * age), math.sin(shard.spin * age)

		for i = 1, 3 do
			local v = shard.verts[i]
			local p = shardPoly[i]
			p.x = x + v[1] * cs - v[2] * sn
			p.y = y + v[1] * sn + v[2] * cs
			p.u = v[3]
			p.v = v[4]
		end
		surface.DrawPoly(shardPoly)
	end
end

local mates = {}

local function CopyLook(panel, source)
	panel:SetModel(source:GetModel())
	local ent = panel:GetEntity()
	if not IsValid(ent) then return end

	ent:SetSkin(source:GetSkin())
	for i = 0, source:GetNumBodyGroups() - 1 do
		ent:SetBodygroup(i, source:GetBodygroup(i))
	end
	for i = 0, #source:GetMaterials() - 1 do
		local material = source:GetSubMaterial(i)
		if material ~= "" then ent:SetSubMaterial(i, material) end
	end

	local color = source:GetPlayerColor()
	function ent:GetPlayerColor() return color end
	hg.CopyAccessoryColor(source, ent)

	local accessories = source:GetNetVar("Accessories")
	if isstring(accessories) then accessories = accessories ~= "" and {accessories} or {} end
	if not istable(accessories) then accessories = {} end

	function panel:PostDrawModel(drawn)
		if not DrawAccesories then return end
		for _, name in ipairs(accessories) do
			local data = hg.Accessories and hg.Accessories[name]
			if data then DrawAccesories(drawn, drawn, name, data, false, true) end
		end
		drawn:SetupBones()
	end

	local sequence = ent:LookupSequence("idle_all_01")
	if sequence and sequence >= 0 then ent:ResetSequence(sequence) end

	panel:SetFOV(26)
	panel:SetCamPos(Vector(240, 0, 40))
	panel:SetLookAt(Vector(0, 0, 36))
end

local function ClearMates()
	for _, panel in ipairs(mates) do
		if IsValid(panel) then panel:Remove() end
	end
	mates = {}
	MODE.MatesBuilt = false
	MODE.MatesBuiltAt = nil
end

MODE.ClearIntroMates = ClearMates

local function FindMate(info)
	local steamID = info[3]
	if isstring(steamID) and steamID ~= "" then
		local ply = player.GetBySteamID(steamID)
		if IsValid(ply) then return ply end
	end

	for _, ply in player.Iterator() do
		if ply:GetPlayerName() == info[2] then return ply end
	end
end

local function BuildMates()
	local list = {}
	for _, info in ipairs(MODE.TraitorsLocal or {}) do
		local ply = FindMate(info)
		if IsValid(ply) and ply ~= lply then
			list[#list + 1] = {ply = ply, name = info[2], color = info[1]}
		end
	end
	if #list == 0 then return false end

	local perSide = math.ceil(#list / 2)
	local pw = sw * 0.15
	local ph = math.min(sh * 0.5, sh * 0.72 / perSide)

	for i, mate in ipairs(list) do
		local left = i % 2 == 1
		local slot = math.ceil(i / 2) - 1
		local x = left and sw * 0.05 or sw * 0.95 - pw
		local y = sh * 0.5 - perSide * ph / 2 + slot * ph

		local panel = vgui.Create("DModelPanel")
		panel:SetPos(left and -pw or sw, y)
		panel:SetSize(pw, ph)
		panel:SetMouseInputEnabled(false)
		panel:SetAlpha(0)
		panel.HomeX = x
		panel.HomeY = y
		panel.Dir = left and -1 or 1
		panel.Order = i
		panel.Sweep = 1
		CopyLook(panel, mate.ply)

		local yaw = left and 28 or -28
		function panel:LayoutEntity(ent)
			ent:SetAngles(Angle(0, yaw + math.sin(RealTime() * 0.7 + i) * 4, 0))
			self:RunAnimation()
		end

		local nick = mate.ply:Nick()
		local color = IsColor(mate.color) and mate.color or color_white
		function panel:PaintOver(w, h)
			if self.Sweep < 1 then
				local band = h * 0.18
				local by = -band + (h + band) * self.Sweep
				surface.SetDrawColor(255, 255, 255, 110 * (1 - self.Sweep))
				surface.DrawRect(0, by, w, band)
				surface.SetDrawColor(255, 255, 255, 220 * (1 - self.Sweep))
				surface.DrawRect(0, by + band - 2, w, 2)
			end

			local textY = h - ScreenScaleH(26)
			surface.SetFont("ZB_HmcdIntroLine")
			local nameW = surface.GetTextSize(mate.name)
			draw.SimpleText(mate.name, "ZB_HmcdIntroLine", w / 2 + 1, textY + 1, Color(0, 0, 0, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			draw.SimpleText(mate.name, "ZB_HmcdIntroLine", w / 2, textY, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			surface.SetDrawColor(color.r, color.g, color.b, 255)
			surface.DrawRect(w / 2 - nameW / 2, textY + ScreenScaleH(14), nameW, ScreenScaleH(1))
			draw.SimpleText(string.upper(nick), "ZB_HmcdIntroTag", w / 2, textY + ScreenScaleH(17), Color(255, 255, 255, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			draw.SimpleText("PARTNER", "ZB_HmcdIntroTag", w / 2, ScreenScaleH(4), Color(255, 255, 255, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end

		mates[#mates + 1] = panel
	end

	return true
end

local function UpdateMates(t)
	if not (lply.isTraitor and lply.MainTraitor and MODE.RoleEndedChosingState) then return end

	if not MODE.MatesBuilt and t > REVEAL_AT and t < INTRO_END - 2 then
		MODE.MatesBuilt = BuildMates()
		if MODE.MatesBuilt then MODE.MatesBuiltAt = t end
	end

	local base = math.max(REVEAL_AT + 0.3, MODE.MatesBuiltAt or 0)
	local out = 1 - Stage(t, INTRO_END - 1.5, 1.5)

	for _, panel in ipairs(mates) do
		if not IsValid(panel) then continue end

		local start = base + (panel.Order - 1) * 0.35
		local p = Stage(t, start, 0.7)

		if p > 0 and not panel.Arrived then
			panel.Arrived = true
			surface.PlaySound("shitty/tap-resonant.wav")
		end

		panel:SetPos(panel.HomeX + (1 - p) * panel.Dir * panel:GetWide() * 1.1, panel.HomeY)
		panel:SetAlpha(255 * math.min(p * 1.6, 1) * out)
		panel.Sweep = math.Clamp((t - start - 0.15) / 0.6, 0, 1)
	end
end

local function DrawIntro(t)
	local role, cover = GetRoleData()
	local out = 1 - Stage(t, INTRO_END - 1.5, 1.5)
	local bars = 1 - Stage(t, BARS_AT, 2.5)

	surface.SetDrawColor(0, 0, 0, 150 * out)
	surface.DrawRect(0, 0, sw, sh)

	local barH = math.ceil(sh * 0.11 * bars)
	if barH > 0 then
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(-2, -2, sw + 4, barH + 2)
		surface.DrawRect(-2, sh - barH, sw + 4, barH + 4)
	end

	local full = MODE.RoleEndedChosingState
	local twist = full and role.name ~= cover.name

	local function ink(alpha)
		return Color(255, 255, 255, 255 * alpha * out)
	end

	local typeName = string.upper(MODE.TypeNames[MODE.Type] or "Unknown")
	zb.Intro.Header(t, typeName .. "  ·  " .. game.GetMap() .. "  ·  " .. os.date("%H:%M"), "Homicide", sw * 0.5, sh * 0.13, 0.1, out, true)

	local nameAlpha = Stage(t, NAME_AT, 0.7)
	local charName = lply:GetPlayerName()
	if charName == "" then charName = lply:Nick() end

	local nameY = sh * 0.33
	DrawWobble(charName, "ZB_HmcdIntroName", sw * 0.5, nameY, ink(nameAlpha), 1.3)

	surface.SetFont("ZB_HmcdIntroName")
	local nameW = surface.GetTextSize(charName)
	local swatch = lply:GetPlayerColor():ToColor()
	surface.SetDrawColor(swatch.r, swatch.g, swatch.b, 255 * nameAlpha * out)
	surface.DrawRect(sw * 0.5 - nameW / 2, nameY + ScreenScaleH(12), nameW, ScreenScaleH(1))

	local roleY = sh * 0.45
	local roleAlpha = full and Stage(t, COVER_AT, 0.7) or nameAlpha

	if twist and t < REVEAL_AT then
		local shake = math.Clamp((t - TREMBLE_AT) / (REVEAL_AT - TREMBLE_AT), 0, 1) * ScreenScaleH(2)
		DrawWobble(cover.name, "ZB_HmcdIntroRole", sw * 0.5 + math.Rand(-shake, shake), roleY + math.Rand(-shake, shake), ink(roleAlpha), 2.1)
	elseif twist then
		local age = t - REVEAL_AT

		if not MODE.IntroRevealed then
			MODE.IntroRevealed = true
			surface.SetFont("ZB_HmcdIntroRole")
			local coverW, coverH = surface.GetTextSize(cover.name)
			BakeCover(cover.name)
			BuildShards(sw * 0.5, roleY, coverW + ScreenScaleH(6), coverH)
			BuildCracks(sw * 0.5, roleY)
			surface.PlaySound("other/shatter.mp3")
		end

		local flash = 1 - math.Clamp(age / 0.18, 0, 1)
		if flash > 0 then
			surface.SetDrawColor(255, 255, 255, 170 * flash)
			surface.DrawRect(0, 0, sw, sh)
		end

		DrawCracks(age)

		local rise = Stage(t, REVEAL_AT + 0.15, 0.6)
		DrawWobble(role.name, "ZB_HmcdIntroRole", sw * 0.5, roleY + (1 - rise) * ScreenScaleH(8), ink(rise), 2.1)
		DrawShards(age)
	else
		DrawWobble(role.name, "ZB_HmcdIntroRole", sw * 0.5, roleY, ink(roleAlpha), 2.1)
	end

	local detailAlpha = full and Stage(t, DETAILS_AT, 0.8) or nameAlpha
	if detailAlpha <= 0 then return end

	local y = sh * 0.56
	local armed = full and lply.isGunner and not twist and role.objective ~= cover.objective
	if armed then
		draw.SimpleText("...and you are armed.", "ZB_HmcdIntroLine", sw * 0.5, y, ink(detailAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		y = y + ScreenScaleH(15)
	end

	for _, line in ipairs(Wrap(GetObjective(role), "ZB_HmcdIntroLine", sw * 0.52)) do
		draw.SimpleText(line, "ZB_HmcdIntroLine", sw * 0.5 + 1, y + 1, Color(0, 0, 0, 200 * detailAlpha * out), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(line, "ZB_HmcdIntroLine", sw * 0.5, y, ink(detailAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		y = y + ScreenScaleH(14)
	end

	DrawDetails(GetDetails(), y + ScreenScaleH(8), detailAlpha * out)

	if hg.PluvTown.Active then
		surface.SetMaterial(hg.PluvTown.PluvMadness)
		surface.SetDrawColor(255, 255, 255, math.random(175, 255) * out / 2)
		surface.DrawTexturedRect(sw * 0.25, sh * 0.24 - ScreenScale(15), sw / 2, ScreenScale(30))

		draw.SimpleText("SOMEWHERE IN PLUVTOWN", "ZB_ScrappersLarge", sw / 2, sh * 0.24 - ScreenScale(2), Color(0, 0, 0, 255 * out), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

function MODE:HUDPaint()
	if not MODE.Type or not MODE.TypeObjectives[MODE.Type] then return end
	if lply:Team() == TEAM_SPECTATOR or StartTime + INTRO_END < CurTime() then
		if #mates > 0 then ClearMates() end
		return
	end

	local t = CurTime() - StartTime
	UpdateMates(t)
	DrawIntro(t)
end

local CreateEndMenu

net.Receive("hmcd_roundend", function()
	local traitors, gunners = {}, {}

	for key = 1, net.ReadUInt(MODE.TraitorExpectedAmtBits) do
		local traitor = net.ReadEntity()
		traitors[key] = traitor
		traitor.isTraitor = true
	end

	for key = 1, net.ReadUInt(MODE.TraitorExpectedAmtBits) do
		local gunner = net.ReadEntity()
		gunners[key] = gunner
		gunner.isGunner = true
	end

	timer.Simple(2.5, function()


		lply.isPolice = false
		lply.isTraitor = false
		lply.isGunner = false
		lply.MainTraitor = false
		lply.SubRole = nil
		lply.Profession = nil
	end)

	traitor = traitors[1] or Entity(0)

	CreateEndMenu(traitor)
end)

net.Receive("hmcd_announce_traitor_lose", function()
	local traitor = net.ReadEntity()
	local traitor_alive = net.ReadBool()

	if(IsValid(traitor))then
		chat.AddText(color_white, (traitor_alive and "" or "Traitor "), traitor:GetPlayerColor():ToColor(), traitor:GetPlayerName() .. ", " .. traitor:Nick(), color_white, " was " .. (traitor_alive and "a Traitor." or "killed."))
	end
end)


local col = Color(255,255,255,255)




BlurBackground = BlurBackground or hg.DrawBlur

if IsValid(hmcdEndMenu) then
	hmcdEndMenu:Remove()
	hmcdEndMenu = nil
end

CreateEndMenu = function(traitor)
	local rows = zb.EndScreenRows()

	for _, info in ipairs(rows) do
		local ply = info.ply
		info.tag = (ply.isTraitor and "TRAITOR") or (ply.isGunner and "ARMED") or nil
		info.status = (not ply:Alive() and "DIED") or (ply.organism and ply.organism.otrub and "INCAPACITATED") or nil
	end

	table.sort(rows, function(a, b)
		if tobool(a.ply.isTraitor) ~= tobool(b.ply.isTraitor) then return tobool(a.ply.isTraitor) end
		return a.frags > b.frags
	end)

	if MODE.StrangeReveal and CurTime() - MODE.StrangeReveal < 20 then
		MODE.StrangeReveal = nil
		local survivors = MODE.StrangeSurvivors or 0
		zb.OpenEndScreen({
			title = "There was no murderer",
			subtitle = "Everyone was innocent  ·  " .. (survivors == 1 and "1 survivor" or (survivors .. " survivors")),
			rows = rows,
		})
		return
	end

	local found = IsValid(traitor) and traitor:IsPlayer()
	local traitorNick = found and traitor:Nick() or "unknown"
	local traitorName = found and traitor:GetPlayerName() or ""
	if traitorName == "" then traitorName = found and traitorNick or "Nobody" end

	zb.OpenEndScreen({
		title = traitorName .. " was the traitor",
		subtitle = traitorNick,
		rows = rows,
	})
end

surface.CreateFont("HMCD_StrangeTitle", {font = "ITC Garamond Book", size = ScreenScaleH(40), weight = 500, extended = true, antialias = true})
surface.CreateFont("HMCD_StrangeSub", {font = "Manrope", size = ScreenScaleH(8), weight = 700, extended = true, antialias = true})

net.Receive("hmcd_strange_reveal", function()
	MODE.StrangeReveal = CurTime()
	MODE.StrangeRevealShow = CurTime()
	MODE.StrangeSurvivors = net.ReadUInt(8)
	surface.PlaySound("other/shatter.mp3")
end)

hook.Add("HUDPaint", "HMCD_StrangeReveal", function()
	local start = MODE.StrangeRevealShow
	if not start then return end
	local t = CurTime() - start
	if t > 6 then
		MODE.StrangeRevealShow = nil
		return
	end

	local a = math.Clamp(t / 0.6, 0, 1) * math.Clamp((6 - t) / 0.8, 0, 1)
	local w, h = ScrW(), ScrH()
	surface.SetDrawColor(0, 0, 0, 170 * a)
	surface.DrawRect(0, 0, w, h)

	local rise = (1 - math.ease.OutCubic(math.Clamp(t / 0.8, 0, 1))) * ScreenScaleH(8)
	draw.SimpleText("THERE WAS NO MURDERER", "HMCD_StrangeSub", w / 2, h * 0.42 + rise, Color(255, 255, 255, 170 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	draw.SimpleText("Everyone was innocent", "HMCD_StrangeTitle", w / 2, h * 0.43 + rise, Color(255, 255, 255, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	local lineW = ScreenScaleH(140) * math.ease.OutCubic(math.Clamp((t - 0.3) / 0.8, 0, 1))
	surface.SetDrawColor(255, 255, 255, 110 * a)
	surface.DrawRect(w / 2 - lineW / 2, h * 0.43 + ScreenScaleH(50) + rise, lineW, 1)
end)

function MODE:RoundStart()
	-- if IsValid(hmcdEndMenu) then
	-- 	hmcdEndMenu:Remove()
	-- 	hmcdEndMenu = nil
	-- end
end

--\\
net.Receive("HMCD(StartPlayersRoleSelection)", function()
	local role = net.ReadString()

	hg.SelectPlayerRole(role)
end)

function hg.SelectPlayerRole(role, mode)
	role = role or "Traitor"
	mode = mode or "soe"

	if(IsValid(VGUI_HMCD_RolePanelList))then
		VGUI_HMCD_RolePanelList:Remove()
	end

	if(MODE.RoleChooseRoundTypes[mode])then
		//VGUI_HMCD_RolePanelList = vgui.Create("ZB_TraitorSelectionMenu")
		//VGUI_HMCD_RolePanelList:Center()
		VGUI_HMCD_RolePanelList = vgui.Create("HMCD_RolePanelList")
		VGUI_HMCD_RolePanelList.RolesIDsList = MODE.RoleChooseRoundTypes[mode][role]	--; WARNING TCP Reroute
		VGUI_HMCD_RolePanelList.Mode = mode
		-- VGUI_HMCD_RolePanelList:SetSize(ScreenScale(600), ScreenScale(300))
		VGUI_HMCD_RolePanelList:SetSize(screen_scale_2(700), screen_scale_2(300))
		VGUI_HMCD_RolePanelList:Center()
		VGUI_HMCD_RolePanelList:InvalidateParent(false)
		VGUI_HMCD_RolePanelList:Construct()
		VGUI_HMCD_RolePanelList:MakePopup()
	end
end

net.Receive("HMCD(EndPlayersRoleSelection)", function()
	if(IsValid(VGUI_HMCD_RolePanelList))then
		VGUI_HMCD_RolePanelList:Remove()
	end
end)

net.Receive("HMCD(SetSubRole)", function(len, ply)
	lply.SubRole = net.ReadString()
end)
--//

--CreateEndMenu()
