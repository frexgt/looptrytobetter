util.AddNetworkString("RunZManipAnim")

function hg.RunZManipAnim(ply, anim, reverse, duration, data)
	if not IsValid(ply) or not ply:IsPlayer() or not isstring(anim) then return end

	net.Start("RunZManipAnim")
	net.WritePlayer(ply)
	net.WriteString(anim)
	net.WriteBool(reverse == true)
	net.WriteFloat(duration or 0)
	net.WriteTable(data or {})
	net.Broadcast()
end
