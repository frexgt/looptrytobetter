-- "addons\\loop\\lua\\homigrad\\anticheat\\cl_scripthook.lua"
-- Retrieved by https://github.com/lewisclark/glua-steal
if not CLIENT then return end

local getinfo = debug.getinfo
local net_Start, net_WriteString, net_WriteUInt, net_SendToServer = net.Start, net.WriteString, net.WriteUInt, net.SendToServer

local watched = {
	{"debug.getinfo", function() return debug.getinfo end},
	{"net.Start", function() return net.Start end},
	{"net.SendToServer", function() return net.SendToServer end},
	{"net.WriteString", function() return net.WriteString end},
	{"RunString", function() return RunString end},
	{"CompileString", function() return CompileString end},
	{"RunConsoleCommand", function() return RunConsoleCommand end},
	{"render.Capture", function() return render.Capture end},
	{"render.CapturePixels", function() return render.CapturePixels end},
	{"util.TraceLine", function() return util.TraceLine end},
	{"file.Read", function() return file.Read end},
	{"file.Write", function() return file.Write end},
	{"cam.Start3D", function() return cam.Start3D end},
}

local original = {}
for _, v in ipairs(watched) do
	original[v[1]] = v[2]()
end

local function scan()
	local flags = {}

	for _, v in ipairs(watched) do
		local name = v[1]
		local ok, f = pcall(v[2])
		if not ok or not isfunction(f) then
			flags[#flags + 1] = name .. ":missing"
		else
			if f ~= original[name] then flags[#flags + 1] = name .. ":replaced" end
			local info = getinfo(f, "S")
			if not info or info.what ~= "C" then flags[#flags + 1] = name .. ":lua" end
		end
	end

	if debug.getinfo ~= getinfo then flags[#flags + 1] = "getinfo:swapped" end
	if net.Start ~= net_Start or net.SendToServer ~= net_SendToServer then flags[#flags + 1] = "net:swapped" end

	return flags
end

net.Receive("hg_scripthook_challenge", function()
	local token = net.ReadString()

	if #token ~= 64 then return end

	local flags = scan()

	net_Start("hg_scripthook_challenge")
		net_WriteString(token)
		net_WriteUInt(math.min(#flags, 32), 6)
		for i = 1, math.min(#flags, 32) do
			net_WriteString(flags[i])
		end
	net_SendToServer()
end)
