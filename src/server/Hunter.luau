--!strict
-- 해무 관측소의 수중 탐사기. 좌표를 전달받을 뿐 캐릭터를 직접 추적하지 않는다.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Hunter = {}
Hunter.__index = Hunter

local SEA = -2.6
local LOCK = 3.2
local STEEL = Color3.fromRGB(38, 71, 89)
local ABYSS = Color3.fromRGB(11, 23, 39)
local CYAN = Color3.fromRGB(60, 231, 243)
local RED = Color3.fromRGB(255, 55, 44)
local GOLD = Color3.fromRGB(255, 185, 48)
local ORIGIN = CFrame.new()
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	pose: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	lit: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = pose
	p.Shape = shape or Enum.PartType.Block
	p.Material = if lit then Enum.Material.Neon else Enum.Material.Metal
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function sound(parent: BasePart, file: string, pitch: number, volume: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/" .. file
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 86
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.Parent = parent
	return s
end

local function ripple(parent: Instance, pos: Vector3, decoy: boolean)
	local marker = part(parent, "Echo", v(1, 0.05, 1), cf(pos.X, SEA + 0.17, pos.Z), CYAN)
	marker.Transparency = 1
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Top
	face.CanvasSize = Vector2.new(256, 256)
	face.LightInfluence = 0
	face.Parent = marker
	local disc = Instance.new("Frame")
	disc.BackgroundTransparency = 1
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(0.94, 0.94)
	disc.Parent = face
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = disc
	local edge = Instance.new("UIStroke")
	edge.Thickness = 5
	edge.Color = if decoy then GOLD else RED
	edge.Parent = disc
	local info =
		TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, if decoy then 2 else 0)
	TweenService:Create(marker, info, { Size = v(18, 0.05, 18) }):Play()
	TweenService:Create(edge, info, { Transparency = 1 }):Play()
	sound(marker, "impact_water.mp3", if decoy then 1.7 else 0.95, 0.45):Play()
	Debris:AddItem(marker, 3.1)
end

local function wake(hull: BasePart, side: number)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position = v(side * 1.1, -0.65, 1.4)
	b.Position = v(side * 1.6, -0.6, 1.7)
	a.Parent, b.Parent = hull, hull
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.66
	trail.Color = ColorSequence.new(CYAN, Color3.fromRGB(187, 245, 255))
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.LightEmission = 0.7
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = hull
end

-- Build each articulated assembly in its own local space.
local function createRay(parent: Instance, index: number, point: Vector3)
	local model = Instance.new("Model")
	model.Name = "SonarRay" .. index
	local hull = part(model, "Hull", v(3.9, 2, 5), ORIGIN, ABYSS, Enum.PartType.Ball)
	model.PrimaryPart = hull
	part(model, "Carapace", v(3.2, 1.2, 3.8), cf(0, 0.6, 0.1), STEEL, Enum.PartType.Ball)
	part(model, "Keel", v(0.45, 0.55, 4.8), cf(0, 0.15, 3.7) * rot(0.08, 0, 0), ABYSS)
	part(
		model,
		"TailLight",
		v(0.18, 0.22, 2.3),
		cf(0, 0.23, 4.9) * rot(0.08, 0, 0),
		CYAN,
		nil,
		true
	)
	part(
		model,
		"Socket",
		v(0.9, 1.8, 1.8),
		cf(0, 0.25, -2.1) * rot(0, math.pi / 2, 0),
		STEEL,
		Enum.PartType.Cylinder
	)
	local lens = part(
		model,
		"Sonar",
		v(1.34, 1.34, 0.72),
		cf(0, 0.25, -2.51),
		CYAN,
		Enum.PartType.Ball,
		true
	)
	part(model, "Iris", v(0.18, 0.85, 0.16), cf(0, 0.25, -2.85), ABYSS)
	local lamp = Instance.new("PointLight")
	lamp.Range = 14
	lamp.Color = CYAN
	lamp.Brightness = 1.25
	lamp.Parent = lens

	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(Color3.fromRGB(191, 251, 255))
	bubbles.Rate = 10
	bubbles.Speed = NumberRange.new(1.5, 3)
	bubbles.Lifetime = NumberRange.new(0.35, 1)
	bubbles.Size = NumberSequence.new(0.32, 0)
	bubbles.LightEmission = 0.7
	bubbles.Parent = hull

	local fins: { Model } = {}
	local lights = { lens }
	for _, side in { -1, 1 } do
		local wing = Instance.new("Model")
		wing.Name = "Hydrofoil"
		local blade = part(
			wing,
			"Blade",
			v(0.48, 4.5, 4.4),
			cf(side * 2.25, 0, 0.4) * rot(0, 0, -side * math.pi / 2),
			STEEL,
			Enum.PartType.Wedge
		)
		blade.PivotOffset = blade.CFrame:Inverse()
		wing.PrimaryPart = blade
		local sweep = cf(side * 2.25, 0, 0.36) * rot(0, -side * 0.775, 0)
		part(wing, "Edge", v(6.15, 0.54, 0.38), sweep, ABYSS)
		table.insert(
			lights,
			part(wing, "Conductor", v(4.4, 0.11, 0.15), sweep * cf(0, 0.26, 0), CYAN, nil, true)
		)
		wing.Parent = model
		table.insert(fins, wing)
		wake(hull, side)
		for j = 0, 2 do
			part(
				model,
				"Vent",
				v(0.15, 0.19, 0.83),
				cf(side * (0.79 + j * 0.28), 1.1 - j * 0.12, 0.04) * rot(0, side * 0.4, 0),
				CYAN,
				nil,
				true
			)
		end
	end

	local antenna = Instance.new("Model")
	antenna.Name = "Lure"
	local stem = part(antenna, "Mast", v(0.13, 1.8, 0.13), cf(0, 0.9, 0), STEEL)
	stem.PivotOffset = stem.CFrame:Inverse()
	antenna.PrimaryPart = stem
	part(antenna, "Arc", v(0.13, 1.4, 0.13), cf(0, 2.08, -0.62) * rot(-1.14, 0, 0), STEEL)
	table.insert(
		lights,
		part(
			antenna,
			"Lamp",
			v(0.65, 0.65, 0.65),
			cf(0, 2.36, -1.28),
			CYAN,
			Enum.PartType.Ball,
			true
		)
	)
	antenna.Parent = model
	local rush = sound(hull, "action_swim.mp3", 0.5, 0.3)
	model:PivotTo(cf(point))
	model.Parent = parent
	return {
		body = model,
		wings = fins,
		antenna = antenna,
		lamp = lamp,
		lights = lights,
		rush = rush,
		pos = point,
		target = point,
		angle = math.pi,
		phase = index * 2.1,
		mode = "idle",
		untilTime = 0.9 * index,
		second = point.Z < -90,
	}
end

type Ray = typeof(createRay(Instance.new("Folder"), 1, Vector3.zero))
type State = { root: Folder, rays: { Ray }, speed: number, time: number }
export type Pack = typeof(setmetatable({} :: State, Hunter))

function Hunter.new(parent: Instance, count: number, speed: number): Pack
	local root = Instance.new("Folder")
	root.Name = "EchoHunters"
	root.Parent = parent
	local rays: { Ray } = {}
	for index, point in { v(-14, 0, -54), v(14, 0, -118), v(19, 0, -71) } do
		if index <= count then
			table.insert(rays, createRay(root, index, point))
		end
	end
	return setmetatable({ root = root, rays = rays, speed = speed, time = 0 }, Hunter)
end

local function mode(ray: Ray, nextMode: string)
	if ray.mode == nextMode then
		return
	end
	ray.mode = nextMode
	local color = if nextMode == "lure" then GOLD elseif nextMode == "hunt" then RED else CYAN
	ray.lamp.Color = color
	for _, light in ray.lights do
		light.Color = color
	end
	if nextMode == "hunt" or nextMode == "lure" then
		ray.rush:Play()
	end
end

local function flat(point: Vector3): Vector3
	return v(point.X, 0, point.Z)
end

function Hunter.distance(self: Pack, point: Vector3): number
	local best = math.huge
	for _, ray in self.rays do
		best = math.min(best, (ray.pos - flat(point)).Magnitude)
	end
	return best
end

function Hunter.noise(self: Pack, point: Vector3, decoy: boolean)
	local target = v(math.clamp(point.X, -30, 30), 0, math.clamp(point.Z, -153, -32))
	ripple(self.root, target, decoy)
	local nearest = self:distance(target)
	for _, ray in self.rays do
		local d = (ray.pos - target).Magnitude
		-- Always notify the closest ray, including across channels in solo mode.
		if d > (if decoy then 62 else 46) and d > nearest then
			continue
		end
		if not decoy and ray.mode == "lure" and self.time < ray.untilTime then
			continue
		end
		ray.target = target
		ray.untilTime = self.time + (if decoy then LOCK else 1.7 + d / self.speed)
		mode(ray, if decoy then "lure" else "hunt")
	end
end

local function steer(ray: Ray, now: number, dt: number, speed: number)
	if now >= ray.untilTime then
		if ray.mode == "idle" then
			local z = if ray.second then math.random(-146, -105) else math.random(-76, -39)
			ray.target = v(math.random(-24, 24), 0, z)
			ray.untilTime = now + 6
			mode(ray, "patrol")
		else
			ray.second = ray.pos.Z < -90
			ray.untilTime = now + 0.8
			mode(ray, "idle")
		end
	end
	local delta = ray.target - ray.pos
	local listening = ray.mode == "idle"
	local moving = not listening and delta.Magnitude > 0.2
	local active = ray.mode == "hunt" or ray.mode == "lure"
	if moving then
		local heading = math.atan2(-delta.X, -delta.Z)
		local turn = (heading - ray.angle + math.pi) % (2 * math.pi) - math.pi
		ray.angle += math.clamp(turn, -dt * 7, dt * 7)
		local stride = dt * speed * (if active then 1 else 0.36)
		ray.pos += delta.Unit * math.min(delta.Magnitude, stride)
	elseif ray.mode == "patrol" then
		ray.untilTime = now
	end

	local wave = now * (if active then 6.4 else 3.4) + ray.phase
	local dive = math.clamp((13 - math.abs(ray.pos.Z + 90)) / 6, 0, 1)
	local y = -0.87 + math.sin(now * 2.4 + ray.phase) * 0.28 - dive * 4.5
	local base = cf(ray.pos + v(0, y, 0)) * rot(0, ray.angle, 0) * rot(0.05 * math.cos(wave), 0, 0)
	ray.body:PivotTo(base)
	for i, wing in ray.wings do
		local side = if i == 1 then -1 else 1
		wing:PivotTo(
			base * cf(side * 1.34, 0, 0) * rot(0, 0, side * (0.06 + 0.31 * math.sin(wave)))
		)
	end
	ray.antenna:PivotTo(
		base
			* cf(0, 0.8, -1)
			* rot(if active then -0.31 else -0.07, 0, math.cos(wave * 0.55) * 0.18)
	)
end

function Hunter.step(self: Pack, dt: number)
	self.time += dt
	for _, ray in self.rays do
		steer(ray, self.time, dt, self.speed)
	end
end

function Hunter.destroy(self: Pack)
	table.clear(self.rays)
	self.root:Destroy()
end

return Hunter
