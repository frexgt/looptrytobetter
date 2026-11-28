-- "addons\\loop\\lua\\homigrad\\sh_perfprobe.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.PerfProbe = hg.PerfProbe or {}
local Probe = hg.PerfProbe

local SysTime = SysTime

local clientEvents = {
	"Think", "Tick", "Player Think", "Player-Ragdoll think", "Bones", "HUDPaint", "CalcView",
	"PostDrawTranslucentRenderables", "PostDrawOpaqueRenderables", "PreDrawOpaqueRenderables",
	"PreDrawEffects", "PostDrawEffects", "RenderScreenspaceEffects", "SetupMove", "CreateMove",
}

local serverEvents = {
	"Think", "Tick", "PlayerTick", "Player Think", "Org Think", "Bones", "SetupMove", "Move",
	"FinishMove", "StartCommand", "EntityTakeDamage", "EntityFireBullets", "PostEntityFireBullets",
}

local clientFuncs = {
	"DoTPIK", "MainTPIKFunction", "SmoothTPIKTargets", "DoZManip", "RenderWeapons", "GoreCalc",
	"RenderBandages", "RenderTourniquets", "ProjectilesDraw", "bone_apply_matrix", "hullCheck",
	"eye", "renderOverride", "get_children", "FlashlightPos", "addBloodPart",
}

local serverFuncs = {
	"hullCheck", "eye", "send_organism", "send_bareinfo", "CalculateWeight",
}

local globalFuncs = {
	"DrawPlayerRagdoll", "RenderArmors", "DrawAppearance", "RenderAccessoriesCool", "EmitSound", "ParticleEffect", "ClientsideModel",
}

local utilFuncs = {"TraceLine", "TraceHull", "QuickTrace", "Effect", "Decal"}

local swepFuncs = {
	"Step", "CoreStep", "ChangeGunPos", "GetAdditionalValues", "CloseAnim", "WorldModel_Transform",
	"WorldModel_Transform_Holstered", "ConstrainWorldModel", "PosAngChanges", "SetHandPos",
	"DrawAttachments", "Animation", "EmitShoot", "FireBullet", "RejectShell", "MakeShell",
	"PlaySnd", "PlaySndDist", "GetTrace", "Shoot", "MuzzleEffect",
}

local function finish(entry, start, ...)
	entry.time = entry.time + SysTime() - start
	entry.calls = entry.calls + 1
	return ...
end

local function wrapped(entry, func)
	return function(...)
		return finish(entry, SysTime(), func(...))
	end
end

local function entryFor(label)
	local entry = Probe.entries[label]

	if not entry then
		entry = {label = label, time = 0, calls = 0}
		Probe.entries[label] = entry
	end

	return entry
end

local function wrapField(tbl, key, label)
	local func = tbl and tbl[key]
	if not isfunction(func) then return end

	tbl[key] = wrapped(entryFor(label), func)
	Probe.restore[#Probe.restore + 1] = function() tbl[key] = func end
end

local function wrapHooks(event)
	local list = hook.GetTable()[event]
	if not list then return end

	local names = {}
	for name, func in pairs(list) do
		if isstring(name) and isfunction(func) then names[name] = func end
	end

	for name, func in pairs(names) do
		local wrapper = wrapped(entryFor("hook " .. event .. " / " .. name), func)

		hook.Add(event, name, wrapper)
		Probe.restore[#Probe.restore + 1] = function()
			local current = hook.GetTable()[event]
			if current and current[name] == wrapper then hook.Add(event, name, func) end
		end
	end
end

local function report()
	local elapsed = SysTime() - Probe.started
	local frames = math.max(Probe.frames, 1)
	local realm = CLIENT and "client" or "server"
	local lines = {}

	lines[#lines + 1] = string.format("=== hg_perf %s: %.1fs, %d frames, %.1f per second, %.2f ms per frame, players %d, lua memory %+d KB",
		realm, elapsed, Probe.frames, Probe.frames / elapsed, elapsed * 1000 / frames, player.GetCount(), math.floor(collectgarbage("count") - Probe.memory))
	lines[#lines + 1] = "ms/frame   calls/frame   name (nested entries also count inside their parents)"

	local sorted = {}
	for _, entry in pairs(Probe.entries) do
		if entry.calls > 0 then sorted[#sorted + 1] = entry end
	end

	table.sort(sorted, function(a, b) return a.time > b.time end)

	for i = 1, math.min(#sorted, 60) do
		local entry = sorted[i]
		lines[#lines + 1] = string.format("%8.3f   %11.2f   %s", entry.time * 1000 / frames, entry.calls / frames, entry.label)
	end

	if next(Probe.passes) then
		lines[#lines + 1] = "render passes, calls/frame:"

		local passes = {}
		for label, count in pairs(Probe.passes) do
			passes[#passes + 1] = {label = label, count = count}
		end

		table.sort(passes, function(a, b) return a.count > b.count end)

		for i = 1, math.min(#passes, 20) do
			lines[#lines + 1] = string.format("%11.2f   %s", passes[i].count / frames, passes[i].label)
		end
	end

	local text = table.concat(lines, "\n")

	for i = 1, #lines do
		print(lines[i])
	end

	file.Write("hg_perf_" .. realm .. ".txt", text)
	print("saved to garrysmod/data/hg_perf_" .. realm .. ".txt")
end

local function countPass(label)
	local rt = render.GetRenderTarget()
	label = label .. " rt=" .. (rt and rt:GetName() or "screen")
	Probe.passes[label] = (Probe.passes[label] or 0) + 1
end

local function stop()
	for i = #Probe.restore, 1, -1 do
		Probe.restore[i]()
	end

	hook.Remove("Think", "hg_perf_frames")
	hook.Remove("PostDrawOpaqueRenderables", "hg_perf_passes")
	Probe.running = false
	report()
end

local function start(seconds)
	if Probe.running then
		print("hg_perf already running")
		return
	end

	Probe.running = true
	Probe.entries = {}
	Probe.restore = {}
	Probe.frames = 0
	Probe.passes = {}

	if CLIENT then
		local renderOverride = hg.renderOverride

		hg.renderOverride = function(self, ent, flags)
			countPass("player flags=" .. tostring(flags))
			return renderOverride(self, ent, flags)
		end

		Probe.restore[#Probe.restore + 1] = function() hg.renderOverride = renderOverride end

		hook.Add("PostDrawOpaqueRenderables", "hg_perf_passes", function(depth, skybox)
			countPass("scene depth=" .. tostring(depth) .. " skybox=" .. tostring(skybox))
		end)
	end

	for _, event in ipairs(CLIENT and clientEvents or serverEvents) do
		wrapHooks(event)
	end

	for _, name in ipairs(CLIENT and clientFuncs or serverFuncs) do
		wrapField(hg, name, "hg." .. name)
	end

	for _, name in ipairs(globalFuncs) do
		wrapField(_G, name, name)
	end

	for _, name in ipairs(utilFuncs) do
		wrapField(util, name, "util." .. name)
	end

	wrapField(FindMetaTable("Entity"), "FireLuaBullets", "Entity:FireLuaBullets")

	for _, info in ipairs(weapons.GetList()) do
		local class = info.ClassName
		local stored = weapons.GetStored(class)

		if stored and (class == "homigrad_base" or weapons.IsBasedOn(class, "homigrad_base")) then
			for _, name in ipairs(swepFuncs) do
				if rawget(stored, name) then wrapField(stored, name, "SWEP:" .. name) end
			end
		end
	end

	hook.Add("Think", "hg_perf_frames", function()
		Probe.frames = Probe.frames + 1
	end)

	Probe.memory = collectgarbage("count")
	Probe.started = SysTime()
	timer.Simple(seconds, stop)
	print("hg_perf measuring for " .. seconds .. " seconds")
end

concommand.Add(CLIENT and "hg_perf_cl" or "hg_perf_sv", function(ply, cmd, args)
	if SERVER and IsValid(ply) and !ply:IsSuperAdmin() then return end

	start(math.Clamp(tonumber(args[1]) or 10, 1, 60))
end)
