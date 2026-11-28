-- "addons\\loop\\lua\\entities\\ent_hg_grenade_m67.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
﻿if SERVER then AddCSLuaFile() end
ENT.Base = "ent_hg_grenade"
ENT.Spawnable = false
ENT.Model = "models/weapons/tfa_ins2/w_m67.mdl"
ENT.spoon = "models/weapons/arc9/darsu_eft/skobas/m67_skoba.mdl"
ENT.timeToBoom = 5
ENT.Fragmentation = 1000
ENT.BlastDis = 5 --meters
ENT.Penetration = 7
