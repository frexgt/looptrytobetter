-- "addons\\loop\\lua\\homigrad\\new_appearance\\sh_gloves.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Gloves = hg.Gloves or {}
local Gloves = hg.Gloves

local DIR = "models/zcity_csgo_gloves/"
local HIDE = "zcity_csgo_gloves/invisible"
local FINGERS = "zcity_csgo_gloves/skin/fingers"
local GROUP_GLOVES, GROUP_SLEEVES = 0, 1
local BARE_HANDS = ""

--so miguels if you want to add a new glove "family"
--[[
Gloves.Families[#Gloves.Families + 1] = {
	id = "newfamily", title = "New Family", model = "v_glove_new	model",
	skins = {"Skin 1", "Skin 2", "Skin 3"},
	--OPTIONAL override for materials
	mats = {
		[1] = {
			[1] = "models/weapons/v_models/arms/glove_new/glove_new_right_1",
			[2] = "models/weapons/v_models/arms/glove_new/glove_new_left_1"
		},
		[2] = {
			[1] = "models/weapons/v_models/arms/glove_new/glove_new_right_2",
			[2] = "models/weapons/v_models/arms/glove_new/glove_new_left_2"
		},
		[3] = {
			[1] = "models/weapons/v_models/arms/glove_new/glove_new_right_3",
			[2] = "models/weapons/v_models/arms/glove_new/glove_new_left_3"
		}
	}
}
]]
Gloves.Families = {
	{
		id = "handwrap", title = "Hand Wraps", model = "v_glove_handwrap_leathery", fingerless = true,
		skins = {"Leather", "Overprint", "Constrictor", "Slaughter", "Badlands", "Duct Tape", "CAUTION!", "Desert Shamagh", "Arboreal", "Spruce DDPAT", "Giraffe", "Cobalt Skulls"}
	},
	{
		id = "moto", title = "Moto", model = "v_glove_motorcycle",
		skins = {"Eclipse", "Spearmint", "Smoke Out", "Blood Pressure", "Finish Line", "Boom!", "3rd Commando", "Cool Mint", "Transport", "POW!", "Polygon", "Turtle", "Sand"}
	},
	{
		id = "driver", title = "Driver", model = "v_glove_slick",
		skins = {"Tan leather", "Lunar Weave", "Crimson Weave", "Black Tie", "King Snake", "Racing Green", "Queen Jaguar", "Diamondback", "Imperial Plaid", "Rezan the Red", "Convoy", "Overtake", "Snow Leopard"}
	},
	{
		id = "specialist", title = "Specialist", model = "v_glove_ct_specialist",
		skins = {"Tiger Strike", "Buckshot", "Forest DDPAT", "Mogul", "Foundation", "Crimson Web", "Emerald Web", "Lt. Commander", "Field Agent", "Marble Fade", "Crimson Kimono"},
		mats = {
			[5] = {
				[9] = "models/weapons/v_models/arms/glove_specialist/glove_specialist_right_5",
				[10] = "models/weapons/v_models/arms/glove_specialist/glove_specialist_left_5"
			}
		}
	},
	{
		id = "sport", title = "Sport", model = "v_glove_sporty",
		skins = {"Orange", "Amphibious", "Superconductor", "Hedge Maze", "Vice", "Omega", "Scarlet Shamagh", "Big Game", "Bronze Morph", "Pandora's Box", "Arid", "Nocts", "Slingshot"}
	},
}

Gloves.Variants = {}
Gloves.ByID = {}
Gloves.ByName = {}

for _, fam in ipairs(Gloves.Families) do
	fam.variants = {}
	for i, label in ipairs(fam.skins) do
		local v = {
			id = fam.id .. "_" .. i,
			name = string.format("CS:GO %s %02d", fam.title, i),
			label = label,
			index = i,
			body = i - 1,
			family = fam,
			model = DIR .. fam.model .. ".mdl",
			fingerless = fam.fingerless,
			mats = fam.mats and fam.mats[i]
		}
		fam.variants[i] = v
		Gloves.Variants[#Gloves.Variants + 1] = v
		Gloves.ByID[v.id] = v
		Gloves.ByName[v.name] = v
	end
end

function Gloves.Register(bodygroups)
	for sex = 1, 2 do
		local list = bodygroups.HANDS[sex]
		for _, v in ipairs(Gloves.Variants) do
			list[v.name] = {BARE_HANDS, false, ID = "glove_" .. v.id, Glove = v.id}
		end
	end
end

if SERVER then
	function Gloves.Apply(ent, tbl, mdl)
		local name = istable(tbl) and istable(tbl.ABodygroups) and tbl.ABodygroups.HANDS
		local v = name and Gloves.ByName[name]
		ent:SetNWString("hg_glove", v and v.id or "")
		ent:SetNWString("hg_glove_mdl", v and string.lower(mdl or ent:GetModel() or "") or "")
	end

	function Gloves.Copy(from, to)
		to:SetNWString("hg_glove", from:GetNWString("hg_glove", ""))
		to:SetNWString("hg_glove_mdl", from:GetNWString("hg_glove_mdl", ""))
	end

	for _, fam in ipairs(Gloves.Families) do
		local path = DIR .. fam.model .. ".mdl"
		if file.Exists(path, "GAME") then util.PrecacheModel(path) end
	end

	return
end

local skeletons = {}
local maps = {}

function Gloves.Dress(cs, v)
	cs:SetBodygroup(GROUP_SLEEVES, 0)
	cs:SetBodygroup(GROUP_GLOVES, v.body)
	cs:SetSubMaterial()
	for index, mat in pairs(v.mats or {}) do cs:SetSubMaterial(index, mat) end
	cs:SetSubMaterial(0, v.fingerless and FINGERS or HIDE)
end

local function Skeleton(cs)
	local path = cs:GetModel()
	if skeletons[path] then return skeletons[path] end

	cs:SetupBones()
	local count = cs:GetBoneCount() or 0
	if count <= 0 then return end

	local sk = {count = count, names = {}, parents = {}, bind = {}, wrist = {}}
	local world = {}
	for i = 0, count - 1 do
		local m = cs:GetBoneMatrix(i)
		if not m then return end
		world[i] = m
		sk.names[i] = cs:GetBoneName(i)
		sk.parents[i] = cs:GetBoneParent(i)
		local name = sk.names[i]
		local side = string.find(name, "_L_", 1, true) and "L" or "R"
		if name == "ValveBiped.Bip01_" .. side .. "_Wrist" then
			sk.wrist[i] = {hand = "ValveBiped.Bip01_" .. side .. "_Hand", forearm = cs:LookupBone("ValveBiped.Bip01_" .. side .. "_Forearm")}
		end
	end
	for i = 0, count - 1 do
		local parent = world[sk.parents[i]]
		if parent then sk.bind[i] = parent:GetInverseTR() * world[i] end
	end

	skeletons[path] = sk
	return sk
end

local function BoneMap(ent, sk, path)
	local key = path .. "|" .. string.lower(ent:GetModel() or "")
	if maps[key] then return maps[key] end

	local map = {}
	for i = 0, sk.count - 1 do
		map[i] = ent:LookupBone(sk.names[i]) or false
	end
	maps[key] = map
	return map
end

local LIGHT_OFFSET = Vector(0, 0, 31)

local function Bone(ent, bone)
	local saved = ent.hg_glove_saved
	if saved and saved[bone] then return saved[bone] * Matrix() end
	return ent:GetBoneMatrix(bone)
end

local function Compute(ent, cs)
	local sk = Skeleton(cs)
	if not sk then return end
	local map = BoneMap(ent, sk, cs:GetModel())

	local chest = ent:LookupBone("ValveBiped.Bip01_Spine4")
	local origin = chest and ent:GetBoneMatrix(chest)
	local placed = {}
	local pose = {count = sk.count, origin = origin and origin:GetTranslation() - LIGHT_OFFSET or ent:GetPos(), bones = placed}

	for i = 0, sk.count - 1 do
		local source = map[i]
		local m = source and Bone(ent, source)
		if not m then
			local parent = placed[sk.parents[i]]
			local wrist = sk.wrist[i]
			if wrist then
				local hand = ent:LookupBone(wrist.hand)
				local hm = hand and Bone(ent, hand)
				local forearm = wrist.forearm and placed[wrist.forearm] or hm
				if forearm and hm then
					m = forearm * Matrix()
					m:SetTranslation(hm:GetTranslation())
				end
			elseif parent and sk.bind[i] then
				m = parent * sk.bind[i]
			end
		end
		placed[i] = m or false
	end
	return pose
end

local function Apply(cs, pose)
	cs:SetPos(pose.origin)
	cs:SetAngles(angle_zero)
	cs:SetupBones()
	if cs:GetBoneCount() ~= pose.count then return false end
	for i = 0, pose.count - 1 do
		local m = pose.bones[i]
		if m then cs:SetBoneMatrix(i, m) end
	end
	return true
end

local function Model(ent, v)
	local cs = ent.hg_glove_cs
	if IsValid(cs) and cs.Variant == v then return cs end
	if not file.Exists(v.model, "GAME") then return end
	if IsValid(cs) then cs:Remove() end

	cs = ClientsideModel(v.model, RENDERGROUP_OPAQUE)
	if not IsValid(cs) then return end
	cs:SetNoDraw(true)
	cs:DrawShadow(false)
	Gloves.Dress(cs, v)
	cs.Variant = v
	ent.hg_glove_cs = cs
	ent:CallOnRemove("hg_glove_cs", function(e)
		if IsValid(e.hg_glove_cs) then e.hg_glove_cs:Remove() end
	end)
	return cs
end

local handGroups = {}

local function HideHands(ent)
	local model = string.lower(ent:GetModel() or "")
	local known = handGroups[model]
	if known == nil then
		known = false
		for _, group in ipairs(ent:GetBodyGroups() or {}) do
			if string.lower(group.name or "") == "hands" then
				for i = 0, (group.num or 1) - 1 do
					local name = group.submodels and group.submodels[i]
					if not name or name == "" then
						known = {id = group.id, empty = i}
						break
					end
				end
				break
			end
		end
		handGroups[model] = known
	end
	if known and ent:GetBodygroup(known.id) ~= known.empty then ent:SetBodygroup(known.id, known.empty) end
end

function Gloves.Draw(ent, v, pose)
	if not v then
		if IsValid(ent.hg_glove_cs) then ent.hg_glove_cs:Remove() end
		return
	end

	local cs = Model(ent, v)
	if not cs then return end
	pose = pose or Compute(ent, cs)
	if not pose or not Apply(cs, pose) then return end

	local r, g, b = render.GetColorModulation()
	render.SetColorModulation(1, 1, 1)
	cs:DrawModel()
	render.SetColorModulation(r, g, b)
end

function Gloves.Of(ent, owner)
	local src = IsValid(owner) and owner or ent
	local id = src:GetNWString("hg_glove", "")
	if id == "" and src ~= ent then
		src = ent
		id = ent:GetNWString("hg_glove", "")
	end
	local v = Gloves.ByID[id]
	if not v then return end
	if string.lower(ent:GetModel() or "") ~= src:GetNWString("hg_glove_mdl", "") then return end
	return v
end

local handTrees = {}
local GONE = Vector(0.01, 0.01, 0.01)

local function HandTree(ent)
	local model = string.lower(ent:GetModel() or "")
	local tree = handTrees[model]
	if tree then return tree end

	local count = ent:GetBoneCount() or 0
	if count <= 0 then return end
	tree = {}
	for _, name in ipairs({"ValveBiped.Bip01_L_Hand", "ValveBiped.Bip01_R_Hand"}) do
		local hand = ent:LookupBone(name)
		if hand then
			local below = {[hand] = true}
			tree[#tree + 1] = {bone = hand, hand = hand}
			for bone = hand + 1, count - 1 do
				if below[ent:GetBoneParent(bone)] then
					below[bone] = true
					tree[#tree + 1] = {bone = bone, hand = hand}
				end
			end
		end
	end
	handTrees[model] = tree
	return tree
end

local function Same(a, b)
	return a:GetTranslation():DistToSqr(b:GetTranslation()) < 0.0001 and math.abs(a:GetScale().x - b:GetScale().x) < 0.0001
end

function Gloves.Shrink(ent)
	local tree = HandTree(ent)
	if not tree then return end
	local saved = ent.hg_glove_saved or {}
	local set = ent.hg_glove_set or {}
	for _, item in ipairs(tree) do
		local m = ent:GetBoneMatrix(item.bone)
		local hand = saved[item.hand] or ent:GetBoneMatrix(item.hand)
		if m and hand and not (set[item.bone] and saved[item.bone] and Same(m, set[item.bone])) then
			saved[item.bone] = m
			local gone = m * Matrix()
			gone:SetScale(GONE)
			gone:SetTranslation(hand:GetTranslation())
			ent:SetBoneMatrix(item.bone, gone)
			set[item.bone] = gone
		end
	end
	ent.hg_glove_saved = saved
	ent.hg_glove_set = set
end

function Gloves.Restore(ent)
	local saved = ent.hg_glove_saved
	if saved then
		for bone, m in pairs(saved) do ent:SetBoneMatrix(bone, m) end
	end
	ent.hg_glove_saved = nil
	ent.hg_glove_set = nil
end

local function Fresh(ent)
	local tree = HandTree(ent)
	local set = ent.hg_glove_set
	if not tree or not tree[1] or not set or not set[tree[1].bone] then return true end
	local m = ent:GetBoneMatrix(tree[1].bone)
	return not (m and Same(m, set[tree[1].bone]))
end

function Gloves.Prepare(ent, owner)
	local v = Gloves.Of(ent, owner)
	ent.hg_glove_v = v
	ent.hg_glove_frame = FrameNumber()
	if not v then
		ent.hg_glove_pose = nil
		return
	end
	if not Fresh(ent) then return end

	ent.hg_glove_saved = nil
	ent.hg_glove_set = nil
	local cs = Model(ent, v)
	ent.hg_glove_pose = cs and Compute(ent, cs)
	if not ent.hg_glove_pose then return end
	HideHands(ent)
	Gloves.Shrink(ent)
end

function Gloves.Finish(ent, owner)
	if ent.hg_glove_frame ~= FrameNumber() then
		Gloves.Draw(ent, Gloves.Of(ent, owner))
		return
	end
	Gloves.Draw(ent, ent.hg_glove_v, ent.hg_glove_pose)
	Gloves.Restore(ent)
end

