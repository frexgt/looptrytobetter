-- "addons\\loop\\gamemodes\\zcity\\gamemode\\modes\\homicide\\sh_loadouts.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
local MODE = MODE

local function Exclusive(config, ids)
	for _, id in ipairs(ids) do
		config.exclusions[id] = config.exclusions[id] or {}
		for _, other in ipairs(ids) do
			if other ~= id then config.exclusions[id][other] = true end
		end
	end
end

MODE.LoadoutConfigs = {
	traitor = {
		title = "TRAITOR",
		maxPoints = 30,
		skillsets = {
			none = {cost = 0, name = "None", desc = "You spent your time collecting supplies instead of building a specialty."},
			infiltrator = {cost = 15, name = "Infiltrator", desc = "Break necks and disguise as your victims.", role = "traitor_infiltrator", roleSOE = "traitor_infiltrator_soe"},
			assassin = {cost = 15, name = "Assassin", desc = "Disarm people quickly from any angle.", role = "traitor_assasin", roleSOE = "traitor_assasin_soe"},
			chemist = {cost = 10, name = "Chemist", desc = "Detect chemicals in the air.", role = "traitor_chemist", roleSOE = "traitor_chemist"},
			hitman = {cost = 30, name = "Hitman", desc = "Disguise as your victims. Comes with a throwable briefcase, a fiber wire, a silenced P22 with an extra mag and an epipen. Requires the \"Agent 47's son\" achievement.", role = "traitor_hitman", roleSOE = "traitor_hitman", kit = true},
		},
		items = {
			weapon_p22 = {cost = 6, name = "Walther P22"},
			weapon_taser = {cost = 6, name = "Taser"},
			weapon_welrod = {cost = 10, name = "Welrod Mk II"},
			weapon_buck200knife = {cost = 2, name = "Buck 200 Knife"},
			weapon_sogknife = {cost = 2, name = "SOG Knife"},
			weapon_fiberwire = {cost = 3, name = "Fiber Wire"},
			weapon_hg_rgd_tpik = {cost = 4, name = "RGD-5 Grenade"},
			weapon_adrenaline = {cost = 3, name = "Epipen"},
			weapon_hg_shuriken = {cost = 1, name = "Shuriken"},
			weapon_hg_smokenade_tpik = {cost = 2, name = "Smoke Grenade"},
			weapon_traitor_ied = {cost = 5, name = "IED"},
			weapon_traitor_poison1 = {cost = 2, name = "Tetrodotoxin Syringe"},
			weapon_traitor_poison2 = {cost = 2, name = "VX Vial"},
			weapon_traitor_poison3 = {cost = 4, name = "Cyanide Canister"},
			weapon_traitor_poison4 = {cost = 2, name = "Curare Vial"},
			weapon_traitor_poison_consumable = {cost = 3, name = "Potassium Cyanide Powder"},
			weapon_traitor_suit = {cost = 1, name = "Traitor Suit"},
			weapon_hg_jam = {cost = 1, name = "Door Jam"},
			weapon_walkie_talkie = {cost = 1, name = "Walkie-Talkie"},
		},
		addons = {
			p22_silencer = {cost = 2, name = "P22 Suppressor", parent = "weapon_p22", attachment = "supressor1"},
			p22_ammo = {cost = 2, name = "P22 Extra Ammo", parent = "weapon_p22", mags = 1, desc = "Start with an extra magazine."},
			welrod_ammo = {cost = 2, name = "Welrod Extra Ammo", parent = "weapon_welrod", mags = 1, desc = "Start with an extra magazine."},
		},
		exclusions = {},
		presets = {
			{name = "Legacy", skillset = "none", items = {"weapon_p22", "p22_silencer", "weapon_buck200knife", "weapon_hg_rgd_tpik", "weapon_adrenaline", "weapon_hg_shuriken", "weapon_hg_smokenade_tpik", "weapon_traitor_ied", "weapon_traitor_poison1", "weapon_traitor_suit", "weapon_hg_jam"}},
			{name = "Infiltrator", skillset = "infiltrator", items = {"weapon_sogknife", "weapon_adrenaline", "weapon_hg_smokenade_tpik"}},
			{name = "Assassin", skillset = "assassin", items = {"weapon_p22", "p22_silencer", "weapon_sogknife", "weapon_adrenaline"}},
			{name = "Chemist", skillset = "chemist", items = {"weapon_sogknife", "weapon_adrenaline", "weapon_traitor_poison1", "weapon_traitor_poison2", "weapon_traitor_poison3", "weapon_traitor_poison4", "weapon_traitor_poison_consumable"}},
		},
	},
	gunman = {
		title = "GUNMAN",
		maxPoints = 16,
		items = {
			weapon_px4beretta = {cost = 4, name = "Beretta PX4", desc = "Reliable sidearm with room for ammo or a suppressor."},
			weapon_glock17 = {cost = 5, name = "Glock 17", desc = "Flexible pistol with strong attachment options."},
			weapon_usp = {cost = 5, name = "HK USP", desc = "Steady pistol with suppressor support."},
			weapon_remington870 = {cost = 8, name = "Remington 870", desc = "Close range stopper with extra shell support."},
			weapon_kar98 = {cost = 8, name = "Karabiner 98k", desc = "Heavy marksman pick that can take a scope."},
			weapon_mosin = {cost = 8, name = "Mosin-Nagant", desc = "Bolt-action rifle chambered in 7.62x54mm."},
			weapon_vpo209 = {cost = 12, name = "VPO-209", desc = "Semi-auto carbine chambered in .366 TKM."},
			weapon_vpo136 = {cost = 12, name = "VPO-136", desc = "Semi-auto carbine chambered in 7.62x39mm."},
			weapon_revolverm500 = {cost = 12, name = "M500 Revolver", desc = "Five-shot revolver chambered in .500 S&W Magnum."},
			weapon_walkie_talkie = {cost = 1, name = "Walkie-Talkie", desc = "Coordinate with the rest of the round."},
			armor_vest3 = {cost = 4, name = "Kevlar IIIA Vest", armor = "vest3", desc = "Body armor that soaks torso hits."},
			armor_helmet1 = {cost = 2, name = "ACH Helmet III", armor = "helmet1", desc = "Ballistic helmet that protects the head."},
			armor_helmet7 = {cost = 2, name = "SSh-68 Helmet", armor = "helmet7", desc = "Steel helmet that protects the head."},
			armor_mask1 = {cost = 2, name = "Ballistic Mask", armor = "mask1", desc = "Face armor that shields against hits."},
			armor_mask2 = {cost = 2, name = "M40 Gas Mask", armor = "mask2", desc = "Face mask offering light protection."},
			armor_mask3 = {cost = 2, name = "Welding Mask", armor = "mask3", desc = "Face mask that soaks some hits."},
		},
		addons = {
			px4_silencer = {cost = 2, name = "PX4 Suppressor", parent = "weapon_px4beretta", attachment = "supressor4"},
			px4_ammo = {cost = 2, name = "PX4 Extra Ammo", parent = "weapon_px4beretta", mags = 1},
			glock_silencer = {cost = 2, name = "Glock Suppressor", parent = "weapon_glock17", attachment = "supressor1"},
			glock_rmr = {cost = 2, name = "Glock RMR", parent = "weapon_glock17", attachment = "holo16"},
			glock_laser = {cost = 1, name = "Glock Laser", parent = "weapon_glock17", attachment = "laser3"},
			glock_ammo = {cost = 2, name = "Glock Extra Ammo", parent = "weapon_glock17", mags = 1},
			usp_silencer = {cost = 2, name = "USP Suppressor", parent = "weapon_usp", attachment = "supressor1"},
			usp_ammo = {cost = 2, name = "USP Extra Ammo", parent = "weapon_usp", mags = 1},
			remington_ammo = {cost = 2, name = "870 Extra Shells", parent = "weapon_remington870", mags = 1},
			kar98_scope = {cost = 2, name = "Kar98 Scope", parent = "weapon_kar98", attachment = "optic12"},
			kar98_ammo = {cost = 2, name = "Kar98 Extra Ammo", parent = "weapon_kar98", mags = 1},
			mosin_silencer = {cost = 2, name = "Mosin Suppressor", parent = "weapon_mosin", attachment = "supressor1"},
			mosin_ammo = {cost = 2, name = "Mosin Extra Ammo", parent = "weapon_mosin", mags = 1},
			vpo209_silencer = {cost = 2, name = "VPO-209 Suppressor", parent = "weapon_vpo209", attachment = "supressor3"},
			vpo209_ammo = {cost = 2, name = "VPO-209 Extra Ammo", parent = "weapon_vpo209", mags = 1},
			vpo136_silencer = {cost = 2, name = "VPO-136 Suppressor", parent = "weapon_vpo136", attachment = "supressor7"},
			vpo136_ammo = {cost = 2, name = "VPO-136 Extra Ammo", parent = "weapon_vpo136", mags = 1},
			m500_ammo = {cost = 4, name = "M500 Extra Ammo", parent = "weapon_revolverm500", mags = 1},
		},
		exclusions = {},
		presets = {
			{name = "Street Cop", items = {"weapon_glock17", "glock_rmr", "glock_laser", "glock_ammo"}},
			{name = "Shotgunner", items = {"weapon_remington870", "remington_ammo", "weapon_walkie_talkie"}},
			{name = "Hunter", items = {"weapon_kar98", "kar98_scope", "kar98_ammo"}},
		},
	},
	shooter = {
		title = "SHOOTER",
		maxPoints = 40,
		items = {
			weapon_akm = {cost = 16, name = "AKM", mags = 4, primary = true, desc = "7.62x39mm rifle. Hits hard, kicks hard."},
			weapon_m4a1 = {cost = 16, name = "M4A1", mags = 4, primary = true, desc = "5.56mm carbine, easy to control."},
			weapon_hk416 = {cost = 18, name = "HK416", mags = 4, primary = true, desc = "5.56mm rifle with a steady recoil pattern."},
			weapon_asval = {cost = 18, name = "AS VAL", mags = 4, primary = true, desc = "Built-in suppressor. Nobody hears where it came from."},
			weapon_svd = {cost = 16, name = "SVD", mags = 3, primary = true, desc = "Semi-auto marksman rifle for long hallways and open streets."},
			weapon_sr25 = {cost = 17, name = "SR-25", mags = 3, primary = true, desc = "7.62mm marksman rifle with fast follow-up shots."},
			weapon_mosin = {cost = 8, name = "Mosin-Nagant", mags = 4, primary = true, desc = "Cheap bolt-action. Leaves points for everything else."},
			weapon_remington870 = {cost = 10, name = "Remington 870", mags = 5, primary = true, desc = "Pump shotgun for rooms and doorways."},
			weapon_spas12 = {cost = 13, name = "SPAS-12", mags = 4, primary = true, desc = "Heavy combat shotgun."},
			weapon_saiga12 = {cost = 16, name = "Saiga-12", mags = 3, primary = true, desc = "Magazine-fed semi-auto shotgun."},
			weapon_p90 = {cost = 14, name = "FN P90", mags = 2, primary = true, desc = "50-round magazine, light on your feet."},
			weapon_mp5 = {cost = 11, name = "MP5", mags = 4, primary = true, desc = "9mm SMG, accurate up close."},
			weapon_ak74u = {cost = 13, name = "AKS-74U", mags = 3, primary = true, desc = "Short rifle that handles like an SMG."},
			weapon_uzi = {cost = 7, name = "Uzi", mags = 4, primary = true, desc = "Cheap spray-and-pray."},
			weapon_glock17 = {cost = 4, name = "Glock 17", mags = 2, desc = "Reliable 9mm sidearm."},
			weapon_usp = {cost = 4, name = "HK USP", mags = 2, desc = "Sidearm that takes a suppressor."},
			weapon_m1911 = {cost = 4, name = "M1911", mags = 2, desc = ".45 ACP sidearm."},
			weapon_revolver2 = {cost = 3, name = ".38 Revolver", mags = 2, desc = "Six shots, never jams."},
			weapon_deagle = {cost = 6, name = "Desert Eagle", mags = 2, desc = ".50 AE hand cannon."},
			weapon_glock18c = {cost = 7, name = "Glock 18C", mags = 2, desc = "Full-auto pistol. Empties fast."},
			weapon_hg_molotov_tpik = {cost = 3, name = "Molotov", desc = "Blocks a hallway or smokes people out."},
			weapon_hg_pipebomb_tpik = {cost = 4, name = "Pipe Bomb"},
			weapon_hg_f1_tpik = {cost = 4, name = "F-1 Grenade"},
			weapon_hg_flashbang_tpik = {cost = 3, name = "Flashbang"},
			weapon_hg_smokenade_tpik = {cost = 2, name = "Smoke Grenade"},
			weapon_medkit_sh = {cost = 3, name = "Medkit"},
			weapon_tourniquet = {cost = 1, name = "Tourniquet"},
			weapon_adrenaline = {cost = 2, name = "Epipen"},
			armor_vest4 = {cost = 5, name = "Kevlar III Vest", armor = "vest4", desc = "Stops pistol rounds and most buckshot."},
			armor_helmet1 = {cost = 3, name = "ACH Helmet III", armor = "helmet1"},
			armor_mask1 = {cost = 2, name = "Ballistic Mask", armor = "mask1"},
		},
		addons = {
			akm_ammo = {cost = 2, name = "AKM Extra Mags", parent = "weapon_akm", mags = 2},
			m4a1_ammo = {cost = 2, name = "M4A1 Extra Mags", parent = "weapon_m4a1", mags = 2},
			hk416_ammo = {cost = 2, name = "HK416 Extra Mags", parent = "weapon_hk416", mags = 2},
			asval_ammo = {cost = 2, name = "AS VAL Extra Mags", parent = "weapon_asval", mags = 2},
			svd_ammo = {cost = 2, name = "SVD Extra Mags", parent = "weapon_svd", mags = 2},
			sr25_ammo = {cost = 2, name = "SR-25 Extra Mags", parent = "weapon_sr25", mags = 2},
			mosin_ammo = {cost = 1, name = "Mosin Extra Ammo", parent = "weapon_mosin", mags = 2},
			remington_ammo = {cost = 2, name = "870 Extra Shells", parent = "weapon_remington870", mags = 2},
			spas12_ammo = {cost = 2, name = "SPAS-12 Extra Shells", parent = "weapon_spas12", mags = 2},
			saiga12_ammo = {cost = 2, name = "Saiga Extra Mags", parent = "weapon_saiga12", mags = 2},
			p90_ammo = {cost = 2, name = "P90 Extra Mags", parent = "weapon_p90", mags = 1},
			mp5_ammo = {cost = 2, name = "MP5 Extra Mags", parent = "weapon_mp5", mags = 2},
			ak74u_ammo = {cost = 2, name = "AKS-74U Extra Mags", parent = "weapon_ak74u", mags = 2},
			uzi_ammo = {cost = 1, name = "Uzi Extra Mags", parent = "weapon_uzi", mags = 2},
			usp_silencer = {cost = 2, name = "USP Suppressor", parent = "weapon_usp", attachment = "supressor1"},
			glock17_ammo = {cost = 1, name = "Glock 17 Extra Mag", parent = "weapon_glock17", mags = 1},
			usp_ammo = {cost = 1, name = "USP Extra Mag", parent = "weapon_usp", mags = 1},
			m1911_ammo = {cost = 1, name = "M1911 Extra Mag", parent = "weapon_m1911", mags = 1},
			deagle_ammo = {cost = 1, name = "Deagle Extra Mag", parent = "weapon_deagle", mags = 1},
			glock18c_ammo = {cost = 1, name = "Glock 18C Extra Mag", parent = "weapon_glock18c", mags = 1},
		},
		exclusions = {},
		presets = {
			{name = "Assault Rifleman", items = {"weapon_akm", "akm_ammo", "weapon_deagle", "armor_vest4", "armor_helmet1", "weapon_hg_molotov_tpik"}},
			{name = "Silent Killer", items = {"weapon_asval", "asval_ammo", "weapon_usp", "usp_silencer", "armor_vest4", "armor_helmet1", "weapon_hg_pipebomb_tpik"}},
			{name = "Breacher", items = {"weapon_remington870", "remington_ammo", "weapon_glock18c", "armor_vest4", "armor_helmet1", "weapon_hg_flashbang_tpik"}},
			{name = "Marksman", items = {"weapon_svd", "svd_ammo", "weapon_usp", "armor_vest4", "armor_helmet1", "weapon_hg_pipebomb_tpik"}},
			{name = "Sprinter", items = {"weapon_p90", "p90_ammo", "weapon_glock18c", "armor_helmet1", "weapon_hg_molotov_tpik", "weapon_adrenaline"}},
		},
	},
}

Exclusive(MODE.LoadoutConfigs.traitor, {"weapon_buck200knife", "weapon_sogknife", "weapon_fiberwire"})
Exclusive(MODE.LoadoutConfigs.gunman, {"weapon_px4beretta", "weapon_glock17", "weapon_usp", "weapon_remington870", "weapon_kar98", "weapon_mosin", "weapon_vpo209", "weapon_vpo136", "weapon_revolverm500"})
Exclusive(MODE.LoadoutConfigs.gunman, {"armor_helmet1", "armor_helmet7"})
Exclusive(MODE.LoadoutConfigs.gunman, {"armor_mask1", "armor_mask2", "armor_mask3"})

local shooter = MODE.LoadoutConfigs.shooter
local shooterPrimaries, shooterPistols = {}, {}
for id, info in pairs(shooter.items) do
	if info.primary then
		shooterPrimaries[#shooterPrimaries + 1] = id
	elseif info.mags then
		shooterPistols[#shooterPistols + 1] = id
	end
end
Exclusive(shooter, shooterPrimaries)
Exclusive(shooter, shooterPistols)

MODE.LoadoutCategories = {
	{title = "PISTOLS", items = {"weapon_p22", "weapon_taser", "weapon_welrod","weapon_px4beretta", "weapon_glock17", "weapon_usp", "weapon_revolverm500", "weapon_m1911", "weapon_revolver2", "weapon_deagle", "weapon_glock18c"}},
	{title = "RIFLES", items = {"weapon_akm", "weapon_m4a1", "weapon_hk416", "weapon_asval", "weapon_svd", "weapon_sr25"}},
	{title = "SMGS", items = {"weapon_p90", "weapon_mp5", "weapon_ak74u", "weapon_uzi"}},
	{title = "SHOTGUNS", items = {"weapon_remington870", "weapon_spas12", "weapon_saiga12"}},
	{title = "LONG GUNS", items = {"weapon_kar98", "weapon_mosin", "weapon_vpo209", "weapon_vpo136"}},
	{title = "MELEE", items = {"weapon_buck200knife", "weapon_sogknife", "weapon_hg_shuriken", "weapon_fiberwire"}},
	{title = "EXPLOSIVES", items = {"weapon_hg_rgd_tpik", "weapon_hg_smokenade_tpik", "weapon_traitor_ied", "weapon_hg_molotov_tpik", "weapon_hg_pipebomb_tpik", "weapon_hg_f1_tpik", "weapon_hg_flashbang_tpik"}},
	{title = "POISONS", items = {"weapon_traitor_poison1", "weapon_traitor_poison2", "weapon_traitor_poison3", "weapon_traitor_poison4", "weapon_traitor_poison_consumable"}},
	{title = "MEDICINE", items = {"weapon_adrenaline", "weapon_medkit_sh", "weapon_tourniquet"}},
	{title = "UTILITY", items = {"weapon_traitor_suit", "weapon_hg_jam", "weapon_walkie_talkie"}},
	{title = "BODY ARMOR", items = {"armor_vest3", "armor_vest4"}},
	{title = "HELMETS", items = {"armor_helmet1", "armor_helmet7"}},
	{title = "MASKS", items = {"armor_mask1", "armor_mask2", "armor_mask3"}},
}

function MODE.LoadoutConflict(config, chosen, id)
	local exclusions = config.exclusions[id]
	if not exclusions then return false end

	for _, other in ipairs(chosen) do
		if other ~= id and exclusions[other] then return true end
	end
	return false
end

function MODE.LoadoutPoints(config, loadout)
	local points = 0
	local skillset = config.skillsets and config.skillsets[loadout.skillset]
	if skillset then points = skillset.cost end

	for _, id in ipairs(loadout.items or {}) do
		local info = config.items[id] or config.addons[id]
		if info then points = points + info.cost end
	end
	return points
end

function MODE.SanitizeLoadout(kind, data)
	local config = MODE.LoadoutConfigs[kind]
	local clean = {items = {}}
	if not istable(data) then data = {} end

	if config.skillsets then
		clean.skillset = isstring(data.skillset) and config.skillsets[data.skillset] and data.skillset or "none"
	end

	local points = MODE.LoadoutPoints(config, clean)
	local raw = istable(data.items) and data.items or {}
	local used = {}

	for _, id in ipairs(raw) do
		local info = isstring(id) and config.items[id]
		if info and not used[id] and not MODE.LoadoutConflict(config, clean.items, id) and points + info.cost <= config.maxPoints then
			used[id] = true
			clean.items[#clean.items + 1] = id
			points = points + info.cost
		end
	end

	for _, id in ipairs(raw) do
		local info = isstring(id) and config.addons[id]
		if info and not used[id] and used[info.parent] and points + info.cost <= config.maxPoints then
			used[id] = true
			clean.items[#clean.items + 1] = id
			points = points + info.cost
		end
	end

	return clean
end

function MODE.IsSkillsetUnlocked(ply, kind, id)
	local config = MODE.LoadoutConfigs[kind]
	local skillset = config and config.skillsets and config.skillsets[id]
	if not skillset or not skillset.role or not MODE.IsSubRoleUnlocked then return true end
	return MODE.IsSubRoleUnlocked(ply, skillset.role)
end

function MODE.IsLoadoutEmpty(loadout)
	return #loadout.items == 0 and (loadout.skillset == nil or loadout.skillset == "none")
end

if CLIENT then return end

util.AddNetworkString("hmcd_loadout")

net.Receive("hmcd_loadout", function(len, ply)
	if (ply.hmcdLoadoutNext or 0) > CurTime() then return end
	ply.hmcdLoadoutNext = CurTime() + 0.5

	local json = net.ReadString()
	if #json > 4096 then return end

	local data = util.JSONToTable(json)
	if not istable(data) then return end

	ply.hmcdLoadouts = {
		traitor = MODE.SanitizeLoadout("traitor", data.traitor),
		gunman = MODE.SanitizeLoadout("gunman", data.gunman),
		shooter = MODE.SanitizeLoadout("shooter", data.shooter),
	}

	local traitor = ply.hmcdLoadouts.traitor
	if not MODE.IsSkillsetUnlocked(ply, "traitor", traitor.skillset) then
		traitor.skillset = "none"
	end
end)

function MODE.HasLoadout(ply, kind)
	local loadout = ply.hmcdLoadouts and ply.hmcdLoadouts[kind]
	return loadout ~= nil and not MODE.IsLoadoutEmpty(loadout)
end

function MODE.ApplyLoadout(ply, kind, loadout)
	if not loadout and not MODE.HasLoadout(ply, kind) then return false end

	local config = MODE.LoadoutConfigs[kind]
	loadout = loadout or ply.hmcdLoadouts[kind]
	local given = {}
	local armor = {}

	for _, id in ipairs(loadout.items) do
		local info = config.items[id]
		if info and info.armor then
			armor[#armor + 1] = info.armor
		elseif info then
			given[id] = ply:Give(id)
			local wep = given[id]
			if info.mags and IsValid(wep) and wep:GetMaxClip1() > 0 then
				ply:GiveAmmo(wep:GetMaxClip1() * info.mags, wep:GetPrimaryAmmoType(), true)
			end
		end
	end

	for _, id in ipairs(loadout.items) do
		local info = config.addons[id]
		local wep = info and given[info.parent]
		if IsValid(wep) then
			if info.attachment then hg.AddAttachmentForce(ply, wep, info.attachment) end
			if info.mags and wep:GetMaxClip1() > 0 then
				ply:GiveAmmo(wep:GetMaxClip1() * info.mags, wep:GetPrimaryAmmoType(), true)
			end
		end
	end

	if #armor > 0 then hg.AddArmor(ply, armor) end

	ply.organism.recoilmul = 1

	local inv = ply:GetNetVar("Inventory", {})
	inv["Weapons"] = inv["Weapons"] or {}
	inv["Weapons"]["hg_flashlight"] = true

	if kind == "traitor" then
		ply.organism.stamina.max = 220
		local skillset = config.skillsets[loadout.skillset]
		if skillset and not MODE.IsSkillsetUnlocked(ply, kind, loadout.skillset) then skillset = nil end
		local role = skillset and (MODE.Type == "soe" and skillset.roleSOE or skillset.role)
		ply.SubRole = role or nil

		local role_info = role and skillset.kit and MODE.SubRoles[role]
		if role_info and role_info.SpawnFunction then
			ply:SetNetVar("Inventory", inv)
			role_info.SpawnFunction(ply)
			inv = ply:GetNetVar("Inventory", inv)
		end
	else
		inv["Weapons"]["hg_sling"] = true
	end

	ply:SetNetVar("Inventory", inv)
	return true, given
end
