--!strict
-- 해무 관측소의 수중 탐사기. 좌표를 전달받을 뿐 캐릭터를 직접 추적하지 않는다.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Hunter = {}
Hunter.__index = Hunter

local Channels = require(script.Parent.Channels)
local CueBus = require(script.Parent.CueBus)
local DEEP = -4.6
local EMERGE = 0.15
local Project = require(game:GetService("ReplicatedStorage").Shared.Project)
local REACH = Project.captureWindow
local DIVE = 0.63
local EDGE = Channels.halfWidth - 1
local SEA = Channels.low
local LOCK = 3.2
local CHANNELS = Channels.bounds
local channelAt = Channels.at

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

local function ripple(parent: Instance, pos: Vector3, decoy: boolean, waterY: number): Part
	local marker = part(parent, "Echo", v(1, 0.05, 1), cf(pos.X, waterY + 0.17, pos.Z), CYAN)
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
	CueBus.emit(if decoy then "Stone" else "Splash", v(pos.X, waterY, pos.Z), 0, nil)
	Debris:AddItem(marker, 3.1)
	return marker
end

local function wake(hull: BasePart, side: number)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position = v(side * 1.1, -0.65, 1.4)
	b.Position = v(side * 1.6, -0.6, 1.7)
	a.Parent, b.Parent = hull, hull
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.28
	trail.Enabled = false
	trail.Color = ColorSequence.new(CYAN, Color3.fromRGB(187, 245, 255))
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.LightEmission = 0.7
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = hull
	return trail
end

-- Keep the emitter at sea level while the fins clear the surface. Both bursts use
-- particles simulated on each client, never replicated physics parts.
local function foam(model: Instance, point: Vector3)
	local anchor = part(model, "FoamLine", v(3, 0.08, 3), cf(point), CYAN)
	anchor.Transparency = 1
	local drops = Instance.new("ParticleEmitter")
	drops.Name = "Spindrift"
	drops.Texture = "rbxasset://textures/particles/SquareParticle.png"
	drops.Color = ColorSequence.new(Color3.fromRGB(213, 255, 255), Color3.fromRGB(94, 219, 255))
	drops.LightEmission = 0.38
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.Squash = NumberSequence.new(1.3, 0.4)
	drops.Transparency = NumberSequence.new(0.03, 0.87)
	drops.Lifetime = NumberRange.new(0.37, 0.69)
	drops.Size = NumberSequence.new(0.38, 0.1)
	drops.Speed = NumberRange.new(19, 35)
	drops.SpreadAngle = Vector2.new(56, 56)
	drops.Acceleration = v(0, -99, 0)
	drops.Rate = 0
	drops.Parent = anchor

	local froth = Instance.new("ParticleEmitter")
	froth.Name = "SeaFoam"
	froth.Texture = "rbxasset://textures/particles/smoke_main.dds"
	froth.Color = ColorSequence.new(Color3.fromRGB(216, 252, 255), Color3.fromRGB(115, 222, 245))
	froth.Speed = NumberRange.new(7, 14)
	froth.SpreadAngle = Vector2.new(78, 78)
	froth.Lifetime = NumberRange.new(0.32, 0.58)
	froth.Size = NumberSequence.new(1.25, 4.1)
	froth.Acceleration = v(0, -37, 0)
	froth.Transparency = NumberSequence.new(0.17, 1)
	froth.Rotation = NumberRange.new(-180, 180)
	froth.RotSpeed = NumberRange.new(-110, 110)
	froth.LightEmission = 0.35
	froth.Rate = 0
	froth.Parent = anchor

	-- Quiet, tapering twin wakes are the only sign of a submerged patrol.
	local ripples: { Trail } = {}
	for _, side in { -1, 1 } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = v(side * 0.7, 0, 0), v(side * 1.04, 0, 0.6)
		a.Parent, b.Parent = anchor, anchor
		local mark = Instance.new("Trail")
		mark.Attachment0, mark.Attachment1 = a, b
		mark.Lifetime = 0.55
		mark.Color = ColorSequence.new(Color3.fromRGB(182, 245, 255))
		mark.WidthScale = NumberSequence.new(0.25, 1.5)
		mark.Transparency = NumberSequence.new(0.56, 1)
		mark.Parent = anchor
		table.insert(ripples, mark)
	end
	return { anchor = anchor, drops = drops, froth = froth, ripples = ripples }
end

-- Build each articulated assembly in its own local space.
local function createRay(
	parent: Instance,
	index: number,
	point: Vector3,
	channel: number,
	slot: number
)
	local model = Instance.new("Model")
	model.Name = "SonarRay" .. index
	local hull = part(model, "Hull", v(3.9, 2, 5), ORIGIN, ABYSS, Enum.PartType.Ball)
	model.PrimaryPart = hull
	part(model, "Carapace", v(3.2, 1.2, 3.8), cf(0, 0.6, 0.1), STEEL, Enum.PartType.Ball)
	local tail = Instance.new("Model")
	tail.Name = "Sting"
	local keel = part(tail, "Keel", v(0.45, 0.55, 4.8), cf(0, 0, 2.4), ABYSS)
	keel.PivotOffset = keel.CFrame:Inverse()
	tail.PrimaryPart = keel
	tail.Parent = model
	part(tail, "TailLight", v(0.18, 0.22, 2.3), cf(0, 0.28, 3.6), CYAN, nil, true)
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
		v(1.55, 1.55, 0.72),
		cf(0, 0.25, -2.51),
		CYAN,
		Enum.PartType.Ball,
		true
	)
	local iris = part(model, "Iris", v(0.18, 0.9, 0.16), cf(0, 0.25, -2.85), ABYSS)
	local lamp = Instance.new("PointLight")
	lamp.Range = 14
	lamp.Color = CYAN
	lamp.Brightness = 0
	lamp.Parent = lens

	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(Color3.fromRGB(191, 251, 255))
	bubbles.Rate = 0
	bubbles.Speed = NumberRange.new(1.5, 3)
	bubbles.Lifetime = NumberRange.new(0.35, 1)
	bubbles.Size = NumberSequence.new(0.32, 0)
	bubbles.LightEmission = 0.7
	bubbles.Parent = hull

	local fins: { Model } = {}
	local lights = { lens }
	local wakes: { Trail } = {}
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
		table.insert(wakes, wake(hull, side))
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

	local armor: { Part } = {}
	for _, node in model:GetDescendants() do
		if node:IsA("Part") then
			if node.Name == "Carapace" or node.Name == "Blade" then
				table.insert(armor, node :: Part)
			elseif node.Name == "Vent" or node.Name == "TailLight" then
				table.insert(lights, node :: Part)
			end
		end
	end
	model:PivotTo(cf(point + v(0, SEA + DEEP, 0)))
	local spray = foam(parent, point + v(0, SEA + 0.1, 0))
	model.Parent = parent
	return {
		body = model,
		wings = fins,
		antenna = antenna,
		lamp = lamp,
		lights = lights,
		iris = iris,
		tail = tail,
		spray = spray,
		breached = false,
		landed = false,
		slot = slot,
		pos = point,
		target = point,
		angle = math.pi,
		phase = index * 2.1,
		mode = "idle",
		untilTime = 0.6 + (index % 3) * 0.4,
		channel = channel,
		armor = armor,
		wakes = wakes,
		mist = bubbles,
		parked = true,
		nextPose = 0,
		launch = point,
		began = 0,
		travel = 1,
	}
end

type Ray = typeof(createRay(Instance.new("Folder"), 1, Vector3.zero, 1, 1))
type State = {
	root: Folder,
	rays: { Ray },
	speed: number,
	time: number,
	waterY: number,
	rings: { Part },
	params: RaycastParams,
}
export type Pack = typeof(setmetatable({} :: State, Hunter))

function Hunter.new(parent: Instance, count: number, speed: number): Pack
	local root = Instance.new("Folder")
	root.Name = "EchoHunters"
	root.Parent = parent
	local rays: { Ray } = {}
	for i, channel in CHANNELS do
		local side = if i % 2 == 1 then 1 else -1
		local points = {
			v(-14 * side, 0, -channel.near - 23),
			v(17 * side, 0, -channel.far + 12),
			v(11 * side, 0, -channel.near - 10),
		}
		for slot = 1, math.clamp(count, 1, 3) do
			table.insert(rays, createRay(root, #rays + 1, points[slot], i, slot))
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { parent }
	params.RespectCanCollide = true
	local state: State = {
		root = root,
		rays = rays,
		speed = speed,
		time = 0,
		waterY = SEA,
		rings = {},
		params = params,
	}
	return setmetatable(state, Hunter)
end

local function mode(ray: Ray, nextMode: string)
	if ray.mode == nextMode then
		return
	end
	local wasActive = ray.mode == "hunt" or ray.mode == "lure"
	local active = nextMode == "hunt" or nextMode == "lure"
	ray.mode = nextMode
	if not active and not wasActive then
		return
	end
	local color = if nextMode == "lure" then GOLD elseif nextMode == "hunt" then RED else CYAN
	ray.lamp.Color = color
	ray.lamp.Range = if active then 12 else 8
	ray.lamp.Brightness = if active then 1.35 else 0
	for _, light in ray.lights do
		light.Color = color
	end
	for _, shell in ray.armor do
		shell.Color = if active then ABYSS:Lerp(color, 0.68) else STEEL
	end
	for _, trail in ray.wakes do
		trail.Color = ColorSequence.new(color, Color3.fromRGB(187, 245, 255))
		trail.WidthScale = NumberSequence.new(if active then 3.5 else 1, 0)
	end
	ray.mist.Color = ColorSequence.new(color, Color3.fromRGB(191, 251, 255))
	ray.iris.Size = if active then v(0.42, 1.14, 0.18) else v(0.18, 0.9, 0.16)
end

local function flat(point: Vector3): Vector3
	return v(point.X, 0, point.Z)
end

function Hunter.distance(self: Pack, point: Vector3): number
	local channel = channelAt(point.Z)
	local pos = flat(point)
	local best = math.huge
	for _, ray in self.rays do
		if
			ray.channel == channel
			and ray.mode == "hunt"
			and ray.breached
			and self.time < ray.untilTime - DIVE
		then
			-- A flyover warns the HUD, but must never count as a hit.
			local d = (ray.pos - pos).Magnitude
			best = math.min(best, if ray.landed then d else math.max(Project.captureRadius, d))
		end
	end
	return best
end

-- Select an open patch ahead of the splash. The ray can reposition only
-- underwater. It must swim the last stretch in view, even on a direct hit
-- above its resting spot. The side slots fan out on multi-ray charges.
local function surfacePoint(ray: Ray, target: Vector3, params: RaycastParams): Vector3
	local bounds = CHANNELS[ray.channel]
	local margin = EDGE - 5
	local offset = if ray.slot == 1 then 0 elseif ray.slot == 2 then -13 else 13
	local fallback = ray.pos
	local best = math.huge
	for _, shift in { 0, -8, 8, -16, 16, -24, 24, -34, 34 } do
		local dx = offset + shift
		local x = math.clamp(target.X + dx, -margin, margin)
		local z = math.max(target.Z - math.max(9, 23 - math.abs(dx) * 0.48), 5 - bounds.far)
		local candidate = v(x, 0, z)
		local distance = (candidate - target).Magnitude
		if distance < 14 or distance > 30 then
			continue
		end
		local hit = workspace:Raycast(candidate + v(0, 6, 0), v(0, -12, 0), params)
		if not hit or hit.Instance.Name == "Flood" then
			return candidate
		end
		if math.abs(distance - 22) < best then
			best = math.abs(distance - 22)
			fallback = candidate
		end
	end
	return fallback
end

local function sprayState(ray: Ray, wet: boolean, charging: boolean)
	for _, trail in ray.spray.ripples do
		trail.Enabled = wet
	end
	for _, trail in ray.wakes do
		trail.Enabled = charging
	end
	ray.spray.froth.Rate = if charging then 58 else 0
	ray.spray.drops.Rate = if charging then 62 else 0
	ray.mist.Rate = if charging then 27 else 0
end

-- Other footsteps may redirect a returning ray, never an attack in progress.
local function listening(ray: Ray, now: number): boolean
	return ray.mode ~= "lure" and (ray.mode ~= "hunt" or now >= ray.untilTime - DIVE)
end

function Hunter.noise(self: Pack, point: Vector3, decoy: boolean): boolean
	local channel = channelAt(point.Z)
	if not channel or #self.rays == 0 then
		return false
	end
	local target = v(math.clamp(point.X, -EDGE, EDGE), 0, point.Z)
	table.insert(self.rings, ripple(self.root, target, decoy, self.waterY))
	local nearest = math.huge
	-- Detection is independent of the contact distance. A subdued or airborne
	-- hunter is not a hazard, but the nearest free patrol can still hear you.
	for _, ray in self.rays do
		if ray.channel == channel and listening(ray, self.time) then
			nearest = math.min(nearest, (ray.pos - target).Magnitude)
		end
	end
	local reacted = false
	for _, ray in self.rays do
		if ray.channel ~= channel then
			continue
		end
		local d = (ray.pos - target).Magnitude
		if not decoy then
			if not listening(ray, self.time) then
				continue
			end
			if d > 34 and d > nearest then
				continue
			end
		end
		reacted = true
		local surfaced = ray.mode == "lure" or ray.mode == "hunt"
		ray.launch = if surfaced then ray.pos else surfacePoint(ray, target, self.params)
		ray.began = self.time
		ray.target = target
		ray.travel = math.clamp(1.1 + (d - 28) * 0.004 - (self.speed - 14) * 0.035, 0.74, 1.25)
		ray.untilTime = self.time + (if decoy then LOCK else ray.travel + REACH + DIVE)
		ray.breached, ray.landed = false, false
		ray.nextPose = 0
		ray.parked = false
		sprayState(ray, false, false)
		ray.spray.anchor.Position = ray.launch + v(0, self.waterY + 0.14, 0)
		mode(ray, if decoy then "lure" else "hunt")
	end
	return reacted
end

local function burst(ray: Ray, launch: boolean, waterY: number, now: number)
	local point = (if launch then ray.launch else ray.target) + v(0, waterY, 0)
	local spray = ray.spray
	spray.anchor.Position = point + v(0, 0.14, 0)
	spray.drops:Emit(if launch then 52 else 37)
	spray.froth:Emit(if launch then 23 else 15)
	sprayState(ray, true, launch)
	if ray.mode == "hunt" then
		CueBus.emit(
			if launch then "Breach" else "Land",
			point,
			math.max(0, (if launch then ray.began + ray.travel else ray.untilTime - DIVE) - now),
			ray.target + v(0, waterY, 0),
			ray.slot
		)
	end
end

-- A steep launch, a ballistic arc that levels into a sprint and a short
-- surface hold. Both the visuals and damage use the server's phase clock.
local function pose(ray: Ray, now: number, t: number): (number, number, number)
	local wave = math.sin(now * 2.4 + ray.phase)
	if t < EMERGE then
		local rise = t / EMERGE
		return DEEP * (1 - rise * rise), 0.82 * rise, 0.72 * rise
	end
	if t < 1 then
		local u = math.min(1, (t - EMERGE) / 0.62)
		local arc = 4 * u * (1 - u)
		return 5.2 * arc + 1.28 * u, 0.82 * (1 - u) - 0.56 * arc * u, 0.72 * (1 - u) - 0.65 * arc
	end
	local dive = math.clamp(1 - (ray.untilTime - now) / DIVE, 0, 1)
	local settle = math.clamp((now - ray.began - ray.travel) / 0.22, 0, 1)
	local impact = math.sin(settle * math.pi)
	return 1.28
		- 0.6 * impact
		+ wave * 0.16
		+ (DEEP - 1.28) * (0.5 - 0.5 * math.cos(dive * math.pi)),
		-0.16 * impact - 0.83 * math.sin(dive * math.pi),
		0.23 * impact
end

local function steer(ray: Ray, now: number, dt: number, speed: number, waterY: number)
	local active = ray.mode == "hunt" or ray.mode == "lure"
	local t = math.clamp((now - ray.began) / ray.travel, 0, 1)
	-- Crossing checks are latched rather than equality tests so combined
	-- server steps cannot skip the breach or play an impact twice.
	if active then
		if not ray.breached and t >= EMERGE then
			ray.breached = true
			burst(ray, true, waterY, now)
		end
		if not ray.landed and t >= 1 then
			ray.landed = true
			ray.pos = ray.target
			burst(ray, false, waterY, now)
		end
	end
	if now >= ray.untilTime then
		if ray.mode == "idle" then
			local limits = CHANNELS[ray.channel]
			local z = math.random(7 - limits.far, -limits.near - 7)
			ray.target = v(math.random(7 - EDGE, EDGE - 7), 0, z)
			ray.untilTime = now + 6
			mode(ray, "patrol")
		else
			ray.untilTime = now + 0.8
			mode(ray, "idle")
		end
		active = false
	end

	if active then
		local u = math.clamp((t - EMERGE) / (1 - EMERGE), 0, 1)
		-- A late acceleration lets the silhouette read before the dash.
		ray.pos = ray.launch:Lerp(ray.target, u * u * (2 - u))
	elseif ray.mode == "patrol" then
		local delta = ray.target - ray.pos
		if delta.Magnitude > 0.2 then
			ray.pos += delta.Unit * math.min(delta.Magnitude, dt * speed * 0.36)
		else
			ray.untilTime = now
		end
	end

	local delta = ray.target - ray.pos
	if ray.mode ~= "idle" and delta.Magnitude > 0.01 then
		local heading = math.atan2(-delta.X, -delta.Z)
		local turn = (heading - ray.angle + math.pi) % (2 * math.pi) - math.pi
		local turnLimit = dt * (if active then 31 else 7)
		ray.angle += math.clamp(turn, -turnLimit, turnLimit)
	end
	-- Idle patrols are completely submerged. Only the foam anchor needs
	-- cadence there; keep their articulated poses still until the next call.
	if now < ray.nextPose then
		return
	end
	ray.nextPose = if active then now else now + 0.22
	local heading = rot(0, ray.angle, 0)
	ray.spray.anchor.CFrame = cf(ray.pos + v(0, waterY + 0.14, 0)) * heading
	if not active then
		-- Avoid replicating the full hidden assembly for every patrol step.
		-- Park below the lowest possible tide, even when submerging at high tide.
		if not ray.parked then
			ray.parked = true
			ray.body:PivotTo(cf(ray.pos + v(0, SEA + DEEP, 0)) * heading)
		end
		return
	end
	local height, pitch, bank = pose(ray, now, t)
	local base = cf(ray.pos + v(0, waterY + height, 0)) * heading * rot(pitch, 0, 0)
	ray.body:PivotTo(base)
	local wave = (now - ray.began) * (if ray.landed then 5.8 else 17) + ray.phase
	local stroke = bank + 0.29 * math.sin(wave)
	for i, wing in ray.wings do
		local side = if i == 1 then -1 else 1
		wing:PivotTo(base * cf(side * 1.34, 0, 0) * rot(0, 0, side * stroke))
	end
	ray.tail:PivotTo(
		base
			* cf(0, 0.1, 1.3)
			* rot(0.12 * math.cos(wave) - pitch * 0.5, 0.32 * math.sin(wave * 0.78), 0)
	)
	ray.antenna:PivotTo(
		base * cf(0, 0.8, -1) * rot(-0.31 + 0.18 * math.sin(wave), 0, math.cos(wave * 0.55) * 0.18)
	)
end

function Hunter.step(self: Pack, dt: number, waterY: number)
	self.time += dt
	self.waterY = waterY
	for i = #self.rings, 1, -1 do
		local ring = self.rings[i]
		if not ring.Parent then
			table.remove(self.rings, i)
		elseif math.abs(ring.Position.Y - waterY - 0.17) > 0.01 then
			ring.Position = v(ring.Position.X, waterY + 0.17, ring.Position.Z)
		end
	end
	for _, ray in self.rays do
		steer(ray, self.time, dt, self.speed, waterY)
	end
end

function Hunter.destroy(self: Pack)
	table.clear(self.rings)
	table.clear(self.rays)
	self.root:Destroy()
end

return Hunter
