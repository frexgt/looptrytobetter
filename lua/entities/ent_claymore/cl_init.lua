-- "addons\\loop\\lua\\entities\\ent_claymore\\cl_init.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
include("shared.lua")
function ENT:Initialize()
	self.HudHintMarkup = markup.Parse("<font=ZCity_Tiny>Claymore\n<colour=150,150,150>E - Enable motion trigger</colour></font>",450)
end

function ENT:Draw()
	self:DrawModel()
end