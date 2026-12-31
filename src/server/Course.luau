--!strict
local TweenService = game:GetService("TweenService")
local Hunter = require(script.Parent.Hunter)
local world = require(script.Parent.Observatory).build()
local Course = { map = world }

local waterY = world.water.Position.Y + world.water.Size.Y / 2
local closed = world.gate.CFrame
local gateTween: Tween? = nil
local pack: Hunter.Pack? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { world.model }
params.RespectCanCollide = true

type Plate = { home: CFrame, color: Color3, sinkAt: number? }
type Stone = { start: Vector3, finish: Vector3, elapsed: number }
local plates: { [BasePart]: Plate } = {}
local stones: { [Part]: Stone } = {}
local colors: { Color3 } = {}
for _, tile in world.fragile do
	plates[tile] = { home = tile.CFrame, color = tile.Color, sinkAt = nil }
end
for i, lens in world.cameras do
	colors[i] = lens.Color
end

function Course.prompt(
	part: BasePart,
	name: string,
	action: string,
	radius: number,
	hold: number
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = name
	prompt.ActionText = action
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = radius
	prompt.HoldDuration = hold
	prompt.Parent = part
	return prompt
end

local function restore(tile: BasePart, plate: Plate)
	tile.CFrame = plate.home
	tile.Color = plate.color
	tile.CanCollide = true
	plate.sinkAt = nil
end

function Course.stop(won: boolean)
	if pack then
		pack:destroy()
		pack = nil
	end
	for stone in stones do
		stone:Destroy()
	end
	table.clear(stones)
	for tile, plate in plates do
		restore(tile, plate)
	end
	if gateTween then
		gateTween:Cancel()
		gateTween = nil
	end
	if won then
		local lift = TweenService:Create(world.gate, TweenInfo.new(1.4), {
			CFrame = closed + Vector3.new(0, world.gate.Size.Y, 0),
		})
		gateTween = lift
		lift:Play()
	else
		world.gate.CFrame = closed
		for index, lens in world.cameras do
			lens.Color = colors[index]
		end
	end
end

function Course.begin(count: number, speed: number)
	Course.stop(false)
	pack = Hunter.new(world.model, count, speed)
end

function Course.develop(index: number)
	world.cameras[index].Color = Color3.fromRGB(82, 255, 191)
end

function Course.step(dt: number, now: number)
	local active = pack
	if not active then
		return
	end
	active:step(dt)
	for tile, plate in plates do
		local at = plate.sinkAt
		if at and now >= at then
			local elapsed = now - at
			if elapsed >= 3 then
				restore(tile, plate)
			elseif elapsed <= 0.4 or tile.CanCollide then
				tile.CanCollide = false
				local fraction = math.min(1, elapsed / 0.35)
				tile.CFrame = plate.home - Vector3.new(0, 5 * fraction, 0)
			end
		end
	end

	-- Advancing the flight here ensures stop() can cancel every pending impact.
	for stone, flight in stones do
		flight.elapsed += dt
		local t = math.min(1, flight.elapsed / 0.45)
		stone.Position = flight.start:Lerp(flight.finish, t) + Vector3.new(0, 24 * t * (1 - t), 0)
		if t >= 1 then
			stones[stone] = nil
			stone:Destroy()
			active:noise(flight.finish, true)
		end
	end
end

function Course.sense(
	root: BasePart,
	humanoid: Humanoid,
	now: number,
	delayTime: number
): (boolean, number)
	local active = pack
	if not active then
		return false, math.huge
	end
	local pos = root.Position
	local distance = active:distance(pos)
	if humanoid.FloorMaterial == Enum.Material.Air then
		return false, distance
	end
	local hit = workspace:Raycast(pos, Vector3.new(0, -9, 0), params)
	if not hit then
		return false, distance
	end
	if hit.Instance == world.water then
		-- Root height varies between R6, R15 and scaled avatars. Avoid counting a
		-- player standing on the edge of a float with their center over water.
		local hip = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight
		local footY = pos.Y - root.Size.Y / 2 - hip
		return footY <= waterY + 0.85, distance
	end
	local plate = plates[hit.Instance]
	if plate and not plate.sinkAt then
		plate.sinkAt = now + delayTime
		hit.Instance.Color = Color3.fromRGB(255, 68, 38)
	end
	return false, distance
end

function Course.splash(point: Vector3)
	if pack then
		pack:noise(point, false)
	end
end

local function landing(from: Vector3, heading: Vector3): Vector3?
	local aim = from + heading * 26
	-- On the shared pier either channel is reachable. Aim toward the one ahead.
	local onPier = from.Z <= -82 and from.Z >= -98
	local second = if onPier
		then heading.Z < 0 or (heading.Z == 0 and from.Z < -90)
		else from.Z < -90
	local low, high = if second then -153 else -81, if second then -99 else -32
	local side = Vector3.new(-heading.Z, 0, heading.X)
	for _, offset in { 0, 5, -5, 10, -10, 15, -15 } do
		local test = aim + side * offset
		local above = Vector3.new(math.clamp(test.X, -30, 30), 5, math.clamp(test.Z, low, high))
		local hit = workspace:Raycast(above, Vector3.new(0, -10, 0), params)
		if hit and hit.Instance == world.water then
			return hit.Position
		end
	end
	return nil
end

function Course.throw(from: Vector3, direction: Vector3): boolean
	if not pack or typeof(direction) ~= "Vector3" then
		return false
	end
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if
		not (
			direction.Magnitude < math.huge
			and flat.Magnitude > 0.001
			and from.Magnitude < math.huge
		)
	then
		return false
	end
	local target = landing(from, flat.Unit)
	if not target then
		return false
	end
	local stone = Instance.new("Part")
	stone.Name = "Decoy"
	stone.Shape = Enum.PartType.Ball
	stone.Material = Enum.Material.Neon
	stone.Color = Color3.fromRGB(255, 186, 56)
	stone.Size = Vector3.new(0.68, 0.68, 0.68)
	stone.Anchored = true
	stone.CanCollide = false
	stone.CanTouch = false
	stone.CanQuery = false
	stone.Position = from
	stone.Parent = world.model
	stones[stone] = { start = from, finish = target, elapsed = 0 }
	return true
end

return Course
