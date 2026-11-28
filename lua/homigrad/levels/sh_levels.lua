-- "addons\\loop\\lua\\homigrad\\levels\\sh_levels.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
hg.Levels = hg.Levels or {}
local LV = hg.Levels

LV.MaxLevel = 100
LV.BaseXP = 100
LV.StepXP = 50

function LV.XPToNext(level)
	return LV.BaseXP + (level - 1) * LV.StepXP
end

function LV.FromXP(xp)
	xp = math.max(math.floor(xp or 0), 0)
	local level = 1
	while level < LV.MaxLevel do
		local need = LV.XPToNext(level)
		if xp < need then break end
		xp = xp - need
		level = level + 1
	end
	return level, xp, LV.XPToNext(level)
end

local plyMeta = FindMetaTable("Player")

function plyMeta:HG_GetXP()
	return self:GetNWInt("hg_level_xp", 0)
end

function plyMeta:HG_GetLevel()
	return (LV.FromXP(self:HG_GetXP()))
end

function plyMeta:HG_GetLevelProgress()
	return LV.FromXP(self:HG_GetXP())
end
