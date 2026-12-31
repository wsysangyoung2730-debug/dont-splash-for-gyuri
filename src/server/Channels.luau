--!strict
-- Depth is positive along the course. Roblox world Z runs in the opposite direction.
local Channels = {}
Channels.halfWidth = 64
Channels.bounds = {
	{ near = 31, far = 82 },
	{ near = 98, far = 154 },
	{ near = 170, far = 226 },
	{ near = 242, far = 298 },
	{ near = 314, far = 472 },
	{ near = 488, far = 668 },
}
Channels.archive = Channels.bounds[#Channels.bounds].far
Channels.low = -2.6
Channels.high = -0.16

function Channels.at(z: number): number?
	for i, channel in Channels.bounds do
		if -z >= channel.near and -z <= channel.far then
			return i
		end
	end
	return nil
end

function Channels.stage(z: number): number
	for i, channel in Channels.bounds do
		if -z < channel.far then
			return i
		end
	end
	return #Channels.bounds + 1
end

-- On a service pier, throw back into the previous channel when facing upstream.
function Channels.aim(z: number, direction: number): number
	local stage = Channels.stage(z)
	if stage > #Channels.bounds then
		return #Channels.bounds
	end
	if stage > 1 and -z < Channels.bounds[stage].near and direction > 0 then
		return stage - 1
	end
	return stage
end

-- One shared server clock drives both the visual surface and contact checks.
function Channels.tide(elapsed: number): (string, number, number)
	local t = elapsed % 21
	if t < 8 then
		return "Low", 8 - t, Channels.low
	elseif t >= 12 and t < 17 then
		return "High", 17 - t, Channels.high
	end
	local rising = t < 12
	local remaining = if rising then 12 - t else 21 - t
	local fraction = if rising then 1 - remaining / 4 else remaining / 4
	local smooth = 0.5 - 0.5 * math.cos(math.pi * fraction)
	return if rising then "Rising" else "Falling",
		remaining,
		Channels.low + (Channels.high - Channels.low) * smooth
end

return Channels
