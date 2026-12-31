--!strict
-- A splash can be harmless when a pebble is in play. Mark only confirmed
-- attacks, and only turn the water red when the server reports contact.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Project = require(Shared:WaitForChild("Project"))

local ImpactZone = {}
local amber = Color3.fromRGB(255, 192, 74)
local coral = Color3.fromRGB(255, 69, 48)
local center = Vector2.new(0.5, 0.5)
local diameter = 2 * Project.captureRadius

type Strike = { landed: boolean, deadline: number, span: number }
type Zone = {
	channel: number,
	anchor: Part,
	disc: Frame,
	rim: UIStroke,
	ticks: Frame,
	strikes: { [number]: Strike },
}
local zones: { [Vector3]: Zone } = {}

local function make(parent: Folder, position: Vector3, channel: number): Zone
	local part = Instance.new("Part")
	part.Name = "ImpactZone"
	part.Size = Vector3.new(diameter, 0.02, diameter)
	part.Anchored, part.Transparency, part.CastShadow = true, 1, false
	part.CanTouch, part.CanCollide, part.CanQuery = false, false, false
	part.Position = position + Vector3.yAxis * 0.08
	part:SetAttribute("Active", false)
	local display = Instance.new("SurfaceGui")
	display.Face = Enum.NormalId.Top
	display.LightInfluence = 0
	display.CanvasSize = Vector2.new(200, 200)
	display.Parent = part

	local disc = Instance.new("Frame")
	disc.Name = "Radius"
	disc.AnchorPoint, disc.Position = center, UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(0.96, 0.96)
	disc.BackgroundColor3, disc.BackgroundTransparency = amber, 0.86
	disc.Parent = display
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = disc
	local rim = Instance.new("UIStroke")
	rim.Color, rim.Thickness = amber, 4
	rim.Parent = disc

	local ticks = Instance.new("Frame")
	ticks.Name = "Countdown"
	ticks.AnchorPoint, ticks.Position = center, disc.Position
	ticks.Size = UDim2.fromOffset(154, 154)
	ticks.BackgroundTransparency = 1
	ticks.Parent = display
	for _, sign in { -1, 1 } do
		for _, axis in { Vector2.xAxis, Vector2.yAxis } do
			local tickMark = Instance.new("Frame")
			tickMark.AnchorPoint = center
			local point = center + axis * (sign * 0.5)
			tickMark.Position = UDim2.fromScale(point.X, point.Y)
			tickMark.Size = UDim2.fromOffset(6 + axis.X * 16, 6 + axis.Y * 16)
			tickMark.BorderSizePixel = 0
			tickMark.BackgroundColor3 = Color3.fromRGB(255, 251, 222)
			tickMark.Parent = ticks
		end
	end
	part.Parent = parent
	return { channel = channel, anchor = part, disc = disc, rim = rim, ticks = ticks, strikes = {} }
end

-- Several hunters may converge on the same point at different times. Each
-- owns one clock, so the first arrival starts the hit and the last ends it.
function ImpactZone.mark(
	parent: Folder,
	point: Vector3,
	channel: number,
	slot: number,
	landed: boolean,
	stamp: number,
	span: number
)
	local key = Vector3.new(point.X, 0, point.Z)
	for at, zone in zones do
		if at ~= key and zone.channel == channel then
			zone.strikes[slot] = nil
		end
	end
	local zone = zones[key] or make(parent, point, channel)
	zones[key] = zone
	zone.strikes[slot] = { landed = landed, deadline = stamp + span, span = span }
end

function ImpactZone.clear(channel: number?)
	for key, zone in zones do
		if not channel or zone.channel == channel then
			zone.anchor:Destroy()
			zones[key] = nil
		end
	end
end

function ImpactZone.step(now: number, reduceMotion: boolean)
	if not next(zones) then
		return
	end
	local world = workspace:FindFirstChild("Observatory")
	local water = world and world:FindFirstChild("TideSurface")
	for key, zone in zones do
		local live, remaining = false, 1
		for slot, strike in zone.strikes do
			local left = strike.deadline - now
			-- Allow a short transit grace for Land, never predict contact.
			if left <= (if strike.landed then 0 else -0.55) then
				zone.strikes[slot] = nil
			elseif strike.landed then
				live = true
			else
				remaining = math.min(remaining, math.max(0, left / strike.span))
			end
		end
		if not next(zone.strikes) then
			zone.anchor:Destroy()
			zones[key] = nil
			continue
		end
		if water and water:IsA("BasePart") then
			local top = water.Position.Y + water.Size.Y / 2 + 0.08
			if math.abs(zone.anchor.Position.Y - top) > 0.005 then
				zone.anchor.Position = key + Vector3.yAxis * top
			end
		end
		if zone.anchor:GetAttribute("Active") ~= live then
			zone.rim.Color, zone.rim.Thickness =
				if live then coral else amber, if live then 8 else 4
			zone.disc.BackgroundColor3 = zone.rim.Color
			zone.disc.BackgroundTransparency = if live then 0.53 else 0.86
			zone.ticks.Visible = not live
			zone.anchor:SetAttribute("Active", live)
		end
		if not live then
			local gap = if reduceMotion then 154 else math.floor(42 + 112 * remaining)
			zone.ticks.Size = UDim2.fromOffset(gap, gap)
		end
	end
end

return ImpactZone
