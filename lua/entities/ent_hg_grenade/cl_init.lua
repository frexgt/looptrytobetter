-- "addons\\loop\\lua\\entities\\ent_hg_grenade\\cl_init.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:Initialize()
	self.HudHintMarkup = markup.Parse("<font=ZCity_Tiny>Grenade\n<colour=200,0,0>RUN IDIOT!</colour></font>",450)
end

local WIRE_SEG_LEN = 8
local WIRE_SPAN_MAX_SEGS = 40
local WIRE_SLACK = 1.015
local WIRE_ITER = 10
local WIRE_GRAVITY = Vector(0, 0, -400)
local WIRE_DAMP = 0.985
local WIRE_WIDTH = 0.5
local WIRE_LOOSE_TIME = 6
local WIRE_BODY_RADIUS = 14
local WIRE_SCAN = 0.1
local WIRE_HOLD_SEGS = 28
local WIRE_HOLD_SLACK = 1.08
local WIRE_HOLD_MAX = 700

local wireMat = Material("cable/cable2")
local wireColor = Color(120, 120, 110)
local wires = {}
local nextScan = 0

local function holderHandPos(ply)
	if ply == LocalPlayer() and not ply:ShouldDrawLocalPlayer() then
		return hg.TripwireHandPos(ply)
	end

	local char = hg.GetCurrentCharacter and hg.GetCurrentCharacter(ply) or ply
	if not IsValid(char) then char = ply end
	char:SetupBones()
	local bone = char:LookupBone("ValveBiped.Bip01_R_Hand")
	if bone then
		local m = char:GetBoneMatrix(bone)
		if m then
			local p = m:GetTranslation()
			if p:DistToSqr(ply:GetPos()) < 10000 then return p end
		end
	end
	return hg.TripwireHandPos(ply)
end

local function holdingTrap(grenade)
	local ply = grenade:GetNW2Entity("TripHolder")
	if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return end
	if ply:GetPos():Distance(grenade:GetPos()) > WIRE_HOLD_MAX then return end
	return ply
end

local function readWraps(grenade)
	local out = {}
	for i = 1, grenade:GetNW2Int("TripWraps", 0) do
		out[i] = grenade:GetNW2Vector("TripWrap" .. i)
	end
	return out
end

local function wrapSignature(grenade)
	local n = grenade:GetNW2Int("TripWraps", 0)
	if n == 0 then return "0" end
	return n .. ":" .. tostring(grenade:GetNW2Vector("TripWrap" .. n))
end

local function buildWire(grenade, endPos, holder)
	local nodes = {grenade:GetPos()}
	for _, p in ipairs(readWraps(grenade)) do nodes[#nodes + 1] = p end
	nodes[#nodes + 1] = endPos

	local pts, old, rest, pins = {}, {}, {}, {}
	pts[1] = Vector(nodes[1])
	old[1] = Vector(nodes[1])
	pins[1] = 1

	local lastSpanStart = 1
	for k = 1, #nodes - 1 do
		local a, b = nodes[k], nodes[k + 1]
		local len = a:Distance(b)
		local isHand = holder and k == #nodes - 1
		local segs = isHand and WIRE_HOLD_SEGS or math.Clamp(math.ceil(len / WIRE_SEG_LEN), 2, WIRE_SPAN_MAX_SEGS)
		if isHand then lastSpanStart = #pts end

		for s = 1, segs do
			local p = LerpVector(s / segs, a, b)
			pts[#pts + 1] = p
			old[#old + 1] = Vector(p)
			rest[#pts - 1] = len * WIRE_SLACK / segs
		end
		pins[#pts] = k + 1
	end

	local endEnt = not holder and grenade:GetNW2Entity("TripEnt") or NULL

	return {
		grenade = grenade,
		holder = holder,
		nodes = nodes,
		pts = pts,
		old = old,
		rest = rest,
		pins = pins,
		lastSpanStart = lastSpanStart,
		sig = wrapSignature(grenade),
		endEnt = IsValid(endEnt) and endEnt or nil,
		endLocal = IsValid(endEnt) and endEnt:WorldToLocal(endPos) or nil,
		endPos = endPos,
		loose = nil
	}
end

local function collectBodies(mins, maxs)
	local out = {}
	for _, ent in ipairs(ents.FindInBox(mins, maxs)) do
		if ent:IsPlayer() and ent:Alive() or ent:IsNPC() or ent:IsNextBot() or ent:IsRagdoll() or ent:GetClass() == "prop_physics" then
			out[#out + 1] = ent
		end
	end
	return out
end

local function pushOut(p, ent)
	if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
		local base = ent:GetPos()
		local top = base.z + ent:OBBMaxs().z
		if p.z < base.z or p.z > top then return end
		local dx, dy = p.x - base.x, p.y - base.y
		local d = math.sqrt(dx * dx + dy * dy)
		if d >= WIRE_BODY_RADIUS then return end
		if d < 0.01 then dx, dy, d = 1, 0, 1 end
		local k = WIRE_BODY_RADIUS / d
		p.x = base.x + dx * k
		p.y = base.y + dy * k
		return
	end

	local lp = ent:WorldToLocal(p)
	local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
	if lp.x <= mins.x or lp.x >= maxs.x or lp.y <= mins.y or lp.y >= maxs.y or lp.z <= mins.z or lp.z >= maxs.z then return end

	local best, axis, val = math.huge
	for _, a in ipairs({"x", "y", "z"}) do
		local dmin, dmax = lp[a] - mins[a], maxs[a] - lp[a]
		if dmin < best then best, axis, val = dmin, a, mins[a] end
		if dmax < best then best, axis, val = dmax, a, maxs[a] end
	end
	lp[axis] = val
	p:Set(ent:LocalToWorld(lp))
end

local function pinPositions(w)
	local nodes = w.nodes
	local n = #nodes
	local pos = {}

	if IsValid(w.grenade) then
		pos[1] = w.grenade:GetPos()
	elseif not w.loose then
		pos[1] = nodes[1]
	end

	if not w.loose then
		for k = 2, n - 1 do pos[k] = nodes[k] end
		if w.holder then
			pos[n] = holderHandPos(w.holder)
		else
			pos[n] = IsValid(w.endEnt) and w.endEnt:LocalToWorld(w.endLocal) or w.endPos
		end
	end

	return pos
end

local function simulate(w, dt)
	local pts, old, rest, pins = w.pts, w.old, w.rest, w.pins
	local n = #pts
	local grav = WIRE_GRAVITY * dt * dt
	local pinPos = pinPositions(w)

	if w.holder and pinPos[#w.nodes] then
		local segs = n - w.lastSpanStart
		local len = math.max(w.nodes[#w.nodes - 1]:Distance(pinPos[#w.nodes]), 16)
		local r = len * WIRE_HOLD_SLACK / segs
		for i = w.lastSpanStart, n - 1 do rest[i] = r end
	end

	local mins, maxs = Vector(pts[1]), Vector(pts[1])
	for i = 1, n do
		local p = pts[i]
		mins.x, mins.y, mins.z = math.min(mins.x, p.x), math.min(mins.y, p.y), math.min(mins.z, p.z)
		maxs.x, maxs.y, maxs.z = math.max(maxs.x, p.x), math.max(maxs.y, p.y), math.max(maxs.z, p.z)
	end
	local bodies = collectBodies(mins - Vector(32, 32, 72), maxs + Vector(32, 32, 32))

	for i = 1, n do
		if not (pins[i] and pinPos[pins[i]]) then
			local p = pts[i]
			local prev = Vector(p)
			local vel = (p - old[i]) * WIRE_DAMP
			local target = p + vel + grav
			local tr = util.TraceLine({start = p, endpos = target, mask = MASK_SOLID_BRUSHONLY})
			if tr.Hit then
				target = tr.HitPos + tr.HitNormal * 0.5
				prev = target - vel * 0.2
			end
			old[i] = prev
			p:Set(target)
		end
	end

	for _ = 1, WIRE_ITER do
		for i, k in pairs(pins) do
			if pinPos[k] then pts[i]:Set(pinPos[k]) end
		end

		for i = 1, n - 1 do
			local p1, p2 = pts[i], pts[i + 1]
			local delta = p2 - p1
			local len = delta:Length()
			if len > 0.0001 then
				local diff = (len - rest[i]) / len
				local fixed1 = pins[i] and pinPos[pins[i]]
				local fixed2 = pins[i + 1] and pinPos[pins[i + 1]]
				if fixed1 and not fixed2 then
					p2:Sub(delta * diff)
				elseif fixed2 and not fixed1 then
					p1:Add(delta * diff)
				elseif not fixed1 then
					local off = delta * diff * 0.5
					p1:Add(off)
					p2:Sub(off)
				end
			end
		end

		for i = 1, n do
			if not (pins[i] and pinPos[pins[i]]) then
				for _, ent in ipairs(bodies) do
					if IsValid(ent) then pushOut(pts[i], ent) end
				end
			end
		end
	end

	for i, k in pairs(pins) do
		if pinPos[k] then pts[i]:Set(pinPos[k]) end
	end
end

local function scanWires()
	for _, ent in ipairs(ents.FindByClass("ent_hg_grenade*")) do
		local w = wires[ent]
		if ent:GetNW2Bool("TripWire", false) then
			if not w or w.holder or w.sig ~= wrapSignature(ent) then
				wires[ent] = buildWire(ent, ent:GetNW2Vector("TripEnd", ent:GetPos()))
			end
		else
			local holder = holdingTrap(ent)
			if holder and (not w or w.loose or w.sig ~= wrapSignature(ent)) then
				wires[ent] = buildWire(ent, holderHandPos(holder), holder)
			end
		end
	end
end

hook.Add("Think", "hg_tripwire_sim", function()
	local now = CurTime()
	if now > nextScan then
		nextScan = now + WIRE_SCAN
		scanWires()
	end

	local dt = math.Clamp(FrameTime(), 0.001, 1 / 30)
	for ent, w in pairs(wires) do
		if w.holder then
			if IsValid(ent) and ent:GetNW2Bool("TripWire", false) then
				w = buildWire(ent, ent:GetNW2Vector("TripEnd", ent:GetPos()))
				wires[ent] = w
			elseif not IsValid(ent) or not holdingTrap(ent) then
				w.holder = nil
				w.loose = now
			elseif w.sig ~= wrapSignature(ent) then
				w = buildWire(ent, holderHandPos(w.holder), w.holder)
				wires[ent] = w
			end
		elseif not w.loose and (not IsValid(ent) or not ent:GetNW2Bool("TripWire", false)) then
			w.loose = now
		end

		if w.loose and now - w.loose > WIRE_LOOSE_TIME then
			wires[ent] = nil
		else
			simulate(w, dt)
		end
	end
end)

hook.Add("PostDrawOpaqueRenderables", "hg_tripwire_draw", function(depth, sky)
	if depth or sky or not next(wires) then return end

	render.SetMaterial(wireMat)
	for _, w in pairs(wires) do
		local pts = w.pts
		local n = #pts
		render.StartBeam(n)
		local t = 0
		for i = 1, n do
			if i > 1 then t = t + pts[i]:Distance(pts[i - 1]) / 16 end
			render.AddBeam(pts[i], WIRE_WIDTH, t, wireColor)
		end
		render.EndBeam()
	end
end)
