--!strict
-- 해무 관측소. High piers are at y = 0. The turquoise shortcuts sit 0.85 studs lower.
local Channels = require(script.Parent.Channels)
local Passages = require(script.Parent.Passages)
local BasinArchitecture = require(script.Parent.BasinArchitecture)
local Lighting = game:GetService("Lighting")
local V = Vector3.new
local CF = CFrame.new
local turn = CFrame.Angles
local rgb = Color3.fromRGB
local metal, light = Enum.Material.Metal, Enum.Material.Neon

local navy, iron, zinc = rgb(20, 39, 54), rgb(48, 79, 90), rgb(114, 148, 146)
local foam, mint, teal = rgb(228, 248, 250), rgb(91, 255, 225), rgb(21, 125, 127)
local brass, honey, rust = rgb(215, 122, 46), rgb(255, 188, 85), rgb(189, 71, 50)
local porcelain = rgb(202, 225, 224)
local sides = { -1, 1 }

export type Map = {
	model: Model,
	lobby: Vector3,
	start: Vector3,
	checkpoints: { Vector3 },
	cameras: { BasePart },
	exit: BasePart,
	gate: BasePart,
	fragile: { BasePart },
	water: BasePart,
	surface: BasePart,
}

local Observatory = {}

local function lightScene()
	Lighting.ClockTime = 14.65
	Lighting.Brightness = 1.95
	Lighting.ExposureCompensation = -0.28
	Lighting.Ambient = rgb(115, 141, 169)
	Lighting.OutdoorAmbient = rgb(120, 149, 166)
	Lighting.FogColor = rgb(101, 174, 196)
	Lighting.FogStart = 46
	Lighting.FogEnd = 200
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.7
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "BeaconGlow"
	bloom.Intensity = 0.14
	bloom.Size = 19
	bloom.Threshold = 0.95
	bloom.Parent = Lighting
end

local function lamp(node: BasePart, color: Color3, range: number)
	local source = Instance.new("PointLight")
	source.Color = color
	source.Brightness = 1.7
	source.Range = range
	source.Parent = node
end

local function lettering(face: BasePart, text: string, color: Color3, front: boolean?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = if front then Enum.NormalId.Front else Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 28
	gui.LightInfluence = 0
	gui.MaxDistance = 120
	gui.Parent = face
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Size = UDim2.fromScale(0.92, 0.78)
	label.Position = UDim2.fromScale(0.04, 0.11)
	label.Parent = gui
end

function Observatory.build(): Map
	-- Retain the editor's spawn object for Roblox respawns. Replace its visible
	-- geometry with our continuous deck, including in older local playtests.
	local editor = workspace:FindFirstChild("TestArea")
	if editor then
		for _, item in editor:GetChildren() do
			if item:IsA("BasePart") and (item.Name == "Spawn" or item.Name == "Floor") then
				item.CanCollide = false
				item.CanTouch = false
				item.CanQuery = false
				item.Transparency = 1
			end
		end
	end
	lightScene()

	local world = Instance.new("Model")
	world.Name = "Observatory"
	local checkpoints: { Vector3 } = {}
	for i = 1, #Channels.bounds - 1 do
		local depth = (Channels.bounds[i].far + Channels.bounds[i + 1].near) / 2
		table.insert(checkpoints, V(0, 4, -depth))
	end
	local cameras: { BasePart } = {}
	local fragile: { BasePart } = {}

	local function part(
		name: string,
		size: Vector3,
		at: Vector3 | CFrame,
		color: Color3,
		mat: Enum.Material?,
		solid: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Material = mat or metal
		p.Color = color
		p.Size = size
		p.CFrame = if typeof(at) == "CFrame" then at else CF(at)
		p.CanCollide = solid == true
		p.CanTouch = solid == true
		p.CanQuery = solid == true
		p.CastShadow = mat ~= light
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = world
		return p
	end

	local function panel(text: string, w: number, h: number, at: Vector3, ink: Color3)
		local p = part("Sign", V(w, h, 0.24), at, navy)
		lettering(p, text, ink)
	end

	local function round(
		name: string,
		diameter: number,
		depth: number,
		at: Vector3,
		color: Color3,
		side: boolean?,
		material: Enum.Material?
	): Part
		local angle = if side then turn(0, math.pi / 2, 0) else turn(0, 0, math.pi / 2)
		local p = part(name, V(depth, diameter, diameter), CF(at) * angle, color, material)
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	local function barrier(at: Vector3, size: Vector3)
		local p = part("Limit", size, at, navy, nil, true)
		p.Transparency = 1
		p.CastShadow = false
	end

	-- A dark enamel backing and three luminous strokes. A moving plate owns
	-- its marks through welds, so there is no false landing signal when submerged.
	local function arrow(from: Vector3, to: Vector3, scale: number, ink: Color3, carrier: BasePart?)
		local basis = CFrame.lookAt(from, V(to.X, from.Y, to.Z))
		local function mark(size: Vector3, offset: Vector3, yaw: number, backing: boolean)
			local pose = basis * CF(offset * scale) * turn(0, yaw, 0)
			local node = part(
				"Guide",
				size * scale,
				pose,
				if backing then navy else ink,
				if backing then metal else light
			)
			node.CastShadow = false
			if carrier then
				node.Parent = carrier
				node.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = carrier, node
				weld.Parent = node
				node.Anchored = false
			end
		end
		mark(V(4.8, 0.06, 5.2), V(0, 0.07, 0), 0, true)
		mark(V(0.88, 0.075, 3.92), V(0, 0.14, 0.24), 0, false)
		for _, s in sides do
			mark(V(2.88, 0.075, 0.82), V(s * 0.89, 0.14, -0.95), -0.79 * s, false)
		end
	end

	-- A porcelain tide gauge with an amber sweep hand.
	local function dial(x: number, y: number, z: number)
		local centre = V(x, y, z)
		round("Drum", 9, 1.3, centre, navy, true)
		round("Rim", 8.5, 0.22, centre + V(0, 0, 0.72), mint, true, light)
		round("Enamel", 8.1, 0.15, centre + V(0, 0, 0.88), iron, true)
		for n = 0, 11 do
			local t = CF(centre) * turn(0, 0, n * math.pi / 6)
			part(
				"Tick",
				V(0.18, if n % 3 == 0 then 0.95 else 0.45, 0.1),
				t * CF(0, 3.26, 1),
				foam,
				light
			)
		end
		part(
			"Tide",
			V(0.32, 4.4, 0.18),
			CF(centre) * turn(0, 0, -0.8) * CF(0, 1.22, 1.2),
			honey,
			light
		)
		round("Hub", 1.05, 0.3, centre + V(0, 0, 1.36), brass, true)
	end

	-- All decks, boundary planes and the fixed collision floor span the entire site.
	local width, half = Channels.halfWidth * 2, Channels.halfWidth
	local archive = Channels.archive
	local endDepth = archive + 61
	local midZ, length = (15 - endDepth) / 2, endDepth + 15
	local water = part(
		"Flood",
		V(width, 2, length),
		V(0, Channels.low - 1, midZ),
		rgb(7, 130, 166),
		Enum.Material.Glass,
		true
	)
	-- A fixed channel floor keeps characters stable. Only the visible water moves.
	local surface = water:Clone()
	surface.Name = "TideSurface"
	surface.CanCollide, surface.CanQuery, surface.CanTouch = false, false, false
	surface.Reflectance = 0.08
	surface.CastShadow = false
	surface.Parent = world
	water.Transparency = 1
	water.CastShadow = false
	barrier(V(0, 15, 15.5), V(width, 45, 1))
	barrier(V(0, 15, -endDepth - 0.5), V(width, 45, 1))
	barrier(V(0, 15, -14), V(width, 45, 1))
	for _, s in sides do
		barrier(V((half + 0.5) * s, 15, midZ), V(1, 45, length))
	end
	BasinArchitecture.build(part, lettering)

	-- A particle field stays with the tide without replicating hundreds of
	-- independently moving glints. The sheet conceals sleeping hunters.
	local glints = Instance.new("ParticleEmitter")
	glints.Name = "Caustics"
	glints.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glints.Color = ColorSequence.new(mint, foam)
	glints.LightEmission = 0.65
	glints.Lifetime = NumberRange.new(1, 2)
	glints.Rate = 195
	glints.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.55, 1.8),
		NumberSequenceKeypoint.new(1, 0),
	})
	glints.Transparency = NumberSequence.new(0.35, 0.78)
	glints.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	glints.LockedToPart = true
	glints.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	glints.Speed = NumberRange.new(0.08, 0.12)
	glints.Parent = surface

	local function deck(z: number, depth: number)
		part(
			"Deck",
			V(width, 3.8, depth),
			V(0, -1.9, z),
			porcelain,
			Enum.Material.CeramicTiles,
			true
		)
		for _, s in sides do
			part("Lip", V(width, 0.55, 0.16), V(0, -0.48, z + s * depth / 2), teal)
			part("Track", V(0.28, 0.04, depth), V(19 * s, 0.025, z), teal)
			part("WharfEdge", V(width, 0.025, 0.21), V(0, 0.013, z + s * (depth / 2 - 0.25)), navy)
			for i = -3, 3 do
				part(
					"Hazard",
					V(2.55, 0.04, 0.4),
					V(i * 4, 0.03, z + s * (depth / 2 - 0.75)),
					honey,
					light
				)
			end
		end
	end
	deck(0.5, 29)
	deck(-22.5, 17)

	for i, pos in checkpoints do
		deck(pos.Z, Channels.bounds[i + 1].near - Channels.bounds[i].far)
	end
	deck(-archive - 30.5, 61)
	arrow(V(0, 0, -8), V(0, 0, -24), 1, mint)
	for _, s in sides do
		arrow(V(5 * s, 0, -archive - 6), V(17 * s, 0, -archive - 14), 1.3, honey)
	end
	arrow(V(0, 0, -archive - 27), V(0, 0, -archive - 44), 1.3, mint)
	arrow(V(0, 0, -archive - 38), V(0, 0, -archive - 44), 1.2, mint)
	round("MarshallingRing", 12, 0.05, V(0, 0.025, 0), mint, false, light)
	round("Inlay", 11.6, 0.06, V(0, 0.04, 0), navy)
	round("Inset", 9.6, 0.08, V(0, 0.05, 0), iron)

	-- Low launch shutter beneath the nameplate. The center remains open to
	-- the view, so players see both the first crossing and its checkpoint.
	for _, s in sides do
		local x = s * 12
		part("Pontoon", V(6, 5, 8), V(x, -0.5, -14), navy)
		part("Crane", V(2, 20, 3), V(x, 9, -14), iron)
		part("GuideLight", V(0.4, 9, 0.25), V(x, 5, -12.4), mint, light)
		part("Collar", V(3.2, 1.2, 3.8), V(x, 10, -14), brass)
		part("Knee", V(1, 9, 2.7), CF(s * 9.3, 8, -14) * turn(0, 0, 0.72 * s), navy)
		part("Antenna", V(0.22, 7, 0.22), V(x, 21, -14), zinc)
		part("Signal", V(0.5, 1.2, 0.5), V(x, 24.6, -14), rust, light)
		part("Buffer", V(20, 1.1, 1.3), V(22 * s, 1, -12), navy)
		for i = 0, 5 do
			part(
				"Reflector",
				V(0.6, 1.14, 1.34),
				CF(s * (14 + i * 3), 1, -12) * turn(0, 0, 0.45),
				brass
			)
		end
		panel(
			if s < 0 then " 01   /   정박지 " else " 02   /   수문 ",
			11,
			2.7,
			V(s * 21, 5, -13),
			foam
		)
		part("Pylon", V(1, 8, 1), V(s * 21, 2.5, -14), navy)
		for i = 1, 3 do
			local mast = V(s * (16 + i * 3.1), 1, 3)
			round("Valve", 2.8, 4, mast, if i == 2 then rust else teal)
			round("Strap", 2.92, 0.38, mast + V(0, 1.1, 0), zinc)
			round("Cap", 2.65, 0.15, mast + V(0, 2, 0), navy)
		end
		lamp(part("Bollard", V(0.65, 1.2, 0.65), V(8 * s, 1.7, -11), honey, light), honey, 15)
		part("Foot", V(0.9, 1.3, 0.9), V(8 * s, 0.65, -11), iron)
	end
	part("Sill", V(19, 1.2, 0.54), V(0, 0.8, -12.75), iron)
	part("Cable", V(19, 0.12, 0.55), V(0, 1.42, -12.75), honey, light)
	part("Lintel", V(26, 5.2, 3.4), V(0, 12.5, -14), navy)
	part("Trim", V(23.6, 0.14, 0.27), V(0, 10, -12.23), mint, light)
	panel("해 무   관 측 소", 19, 3.3, V(0, 13.17, -12.22), foam)
	panel("T I D A L    /    S U R V E Y     0 7", 17, 1.24, V(0, 10.98, -12.22), honey)
	dial(0, 18.7, -14)

	Passages.build(world, fragile, arrow)

	for _, z in { -49, -72, -112, -138, -185, -213, -254, -282 } do
		for _, s in sides do
			local buoy = V(24 * s, -2.5, z)
			round("Buoy", 2.7, 1.2, buoy, rust)
			round("Mast", 0.55, 3, buoy + V(0, 1.4, 0), brass)
			round("Beacon", 0.7, 0.58, buoy + V(0, 3, 0), honey, false, light)
		end
	end

	local function span(z: number, title: string, subtitle: string)
		for _, s in sides do
			local at = V(s * 27, 6, z)
			part("Upright", V(2.2, 16, 3), at, iron)
			part("Rib", V(2.6, 1.6, 3.5), at + V(0, -5, 0), brass)
			part("Brace", V(1.6, 10, 2.2), CF(at - V(3 * s, -3, 0)) * turn(0, 0, 0.73 * s), navy)
			lamp(part("Tube", V(0.35, 7, 0.25), at + V(0, 0, 1.55), mint, light), mint, 15)
			part("Pipe", V(1.5, 19, 1.5), at + V(s * 2.2, 1, 0), teal)
		end
		part("Bridge", V(61, 4.5, 3.4), V(0, 13, z), navy)
		part("Trim", V(60, 0.25, 0.2), V(0, 15.1, z + 1.76), mint, light)
		panel(title, 27, 2.65, V(0, 13.59, z + 1.84), foam)
		panel(subtitle, 32, 1.4, V(0, 11.61, z + 1.84), honey)
	end

	span(
		checkpoints[1].Z,
		"02   /   부표 정비소",
		"주황 발판을 밟으면 바로 뛰세요"
	)
	span(checkpoints[2].Z, "03   /   조위 관측로", "물이 차면 왼쪽 흰 발판으로")
	span(
		checkpoints[3].Z,
		"04   /   교차 수문",
		"만조에는 오른쪽 먼저, 그다음 왼쪽"
	)
	span(
		checkpoints[4].Z,
		"05   /   나선 취수장",
		"중앙 지름길이 잠기면 바깥으로"
	)
	span(
		checkpoints[5].Z,
		"06   /   심해 방수로",
		"양쪽 수문을 돌아 중앙에서 합류"
	)
	span(-archive - 3, "07   /   기록실", "관측기 네 대의 숫자를 촬영하세요")
	for _, s in sides do
		-- Amber filters, oversized tide dials and red spillway vanes distinguish
		-- the three piers without intruding on the central jump lanes.
		for i = 0, 3 do
			local p = V((21 + i * 2.2) * s, 3, -96)
			part("Filter", V(1.9, 9, 2.1), p, iron)
			part("Sleeve", V(2.1, 1, 2.3), p + V(0, 1, 0), if i % 2 == 0 then brass else teal)
		end
		dial(23 * s, 6, -168)
		for i = 0, 4 do
			local p = V((20 + i * 2.1) * s, 3.5, -240)
			part("Vane", V(1.6, 9, 1.3), CF(p) * turn(0, 0, 0.21 * s), rust)
			part("Border", V(1.4, 0.48, 1.36), p + V(-0.51 * s, 2.4, 0), honey, light)
		end
	end

	-- Four numbered stations, clockwise from the near left. The large
	-- medallion shows the station ID only. The server owns all photo clues.
	for i, point in
		{
			V(-17, 0, -archive - 14),
			V(-17, 0, -archive - 35),
			V(17, 0, -archive - 35),
			V(17, 0, -archive - 14),
		}
	do
		local id = string.format("%02d", i)
		round("Pad", 9, 0.05, point, mint, false, light)
		round("Pad", 8.7, 0.07, point, teal)
		round("Body", 3.6, 11, point + V(0, 5.5, 0), navy)
		for _, h in { 0.68, 6.2, 10.5 } do
			round("Band", 4, 0.65, point + V(0, h, 0), brass)
		end
		local plate = part("Station" .. id, V(4.4, 3.5, 3.7), point + V(0, 8.25, 0), teal)
		lettering(plate, id, foam)
		lettering(plate, id, foam, true)
		local lens = point + V(0, 3.5, 1.98)
		round("Aperture", 3.1, 1.15, lens, zinc, true)
		round("Shutter", 2.7, 0.22, lens + V(0, 0, 0.64), navy, true)
		local target = round("Camera" .. id, 1.8, 0.28, lens + V(0, 0, 0.88), honey, true, light)
		target.CanQuery = true
		table.insert(cameras, target)
		lamp(round("Beacon", 2.1, 1.25, point + V(0, 11.64, 0), mint, false, light), mint, 15)
		part(
			"Trail",
			V(8, 0.04, 0.22),
			point + V(if point.X < 0 then 8.5 else -8.5, 0.04, 0),
			mint,
			light
		)
	end

	for _, s in sides do
		local x = (half + 6) / 2 * s
		part("Bulkhead", V(half - 6, 23, 3), V(x, 10, -archive - 50), navy, nil, true)
		part("DoorFrame", V(0.5, 13, 0.5), V(6.2 * s, 6, -archive - 48.42), honey, light)
		for i = 1, 12 do
			local edge = V((7.5 + 4.7 * (i - 1)) * s, 9.7, -archive - 48.27)
			part("Rib", V(0.8, 20, 0.8), edge, iron)
			part("Window", V(3.3, 7, 0.4), edge + V(2.3 * s, 2, 0), teal)
			part("Lamp", V(2.2, 0.34, 0.55), edge + V(2.3 * s, 5, 0), mint, light)
		end
		part("ExitGuide", V(0.3, 0.05, 15), V(s * 4, 0.04, -archive - 52), mint, light)
	end
	part("Lintel", V(12, 10, 3), V(0, 17, -archive - 50), navy, nil, true)
	panel("탈 출   /   EXIT", 11.8, 2.55, V(0, 13.55, -archive - 48.25), foam)
	dial(0, 19.4, -archive - 48)
	local gate =
		part("Gate", V(12, 12, 2.6), V(0, 6, -archive - 50), iron, Enum.Material.DiamondPlate, true)
	lettering(gate, "07", zinc)
	part("ConsoleStand", V(2.6, 2.7, 1.65), V(0, 1.35, -archive - 44), navy)
	local exit = part("Keypad", V(4.6, 2.7, 1.8), V(0, 3.31, -archive - 44), teal)
	exit.CanQuery = true
	lettering(exit, "암호 입력", foam)
	lamp(part("Socket", V(4.65, 0.21, 1.82), V(0, 4.7, -archive - 44), honey, light), honey, 13)
	part("Beyond", V(14, 13, 0.5), V(0, 6, -archive - 61), mint, light)

	world.Parent = workspace
	return {
		model = world,
		lobby = V(0, 4, 0),
		start = V(0, 4, -24),
		checkpoints = checkpoints,
		cameras = cameras,
		exit = exit,
		gate = gate,
		fragile = fragile,
		water = water,
		surface = surface,
	}
end

return Observatory
