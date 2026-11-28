-- "addons\\loop\\lua\\entities\\bomb\\shared.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Bomb"
ENT.Category = "ZCity Other"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.Model = "models/weapons/csgo/w_ied.mdl"
ENT.IconOverride = "vgui/wep_jack_hmcd_c4_charge"
ENT.ExplodeTime = 90
ENT.HoldTime = 8

BOMB_WIRES = {
	{name = "RED", color = Color(210, 55, 45)},
	{name = "BLUE", color = Color(60, 115, 225)},
	{name = "YELLOW", color = Color(235, 205, 60)},
	{name = "GREEN", color = Color(70, 185, 85)},
	{name = "WHITE", color = Color(235, 235, 235)},
}
