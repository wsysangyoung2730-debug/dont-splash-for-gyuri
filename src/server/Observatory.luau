--!strict
-- 해무 관측소. All walkable surfaces are at y = 0, above the shallow flood.
local Lighting = game:GetService("Lighting")
local V = Vector3.new
local CF = CFrame.new
local turn = CFrame.Angles
local rgb = Color3.fromRGB
local metal, light = Enum.Material.Metal, Enum.Material.Neon

local navy, iron, zinc = rgb(20, 39, 54), rgb(48, 79, 90), rgb(114, 148, 146)
local foam, mint, teal = rgb(220, 242, 223), rgb(91, 255, 225), rgb(21, 125, 127)
local brass, honey, rust = rgb(215, 122, 46), rgb(255, 188, 85), rgb(189, 71, 50)
local sides = { -1, 1 }

export type Map = {
	model: Model,
	lobby: Vector3,
	start: Vector3,
	checkpoint: Vector3,
	cameras: { BasePart },
	exit: BasePart,
	gate: BasePart,
	fragile: { BasePart },
	water: BasePart,
}

local Observatory = {}

local function lightScene()
	Lighting.ClockTime = 18.5
	Lighting.Brightness = 2.1
	Lighting.Ambient = rgb(90, 113, 136)
	Lighting.OutdoorAmbient = rgb(120, 149, 166)
	Lighting.FogColor = rgb(68, 130, 147)
	Lighting.FogStart = 25
	Lighting.FogEnd = 187
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.7
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "BeaconGlow"
	bloom.Intensity = 0.36
	bloom.Size = 27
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
	gui.PixelsPerStud = 42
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

	local function arrow(x: number, z: number)
		for _, s in sides do
			part(
				"Guide",
				V(2.2, 0.045, 0.46),
				CF(x + 0.82 * s, 0.035, z) * turn(0, -s * 0.64, 0),
				mint,
				light
			)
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

	local water =
		part("Flood", V(68, 2, 236), V(0, -3.6, -99), rgb(9, 97, 121), Enum.Material.Glass, true)
	water.Reflectance = 0.16
	barrier(V(0, 15, 15.5), V(66, 45, 1))
	barrier(V(0, 15, -215.5), V(66, 45, 1))
	barrier(V(0, 15, -14), V(66, 45, 1))
	for _, s in sides do
		barrier(V(32.5 * s, 15, -100), V(1, 45, 234))
		part("SeaWall", V(1.6, 9, 234), V(33 * s, -0.5, -100), iron, Enum.Material.Concrete)
		part(
			"CopperMain",
			V(235, 1.1, 1.1),
			CF(31.68 * s, 2, -100) * turn(0, math.pi / 2, 0),
			brass
		).Shape =
			Enum.PartType.Cylinder
		for i = 0, 8 do
			local z = -i * 24
			local x = 31 * s
			part("Pier", V(2, 17, 3), V(x, 4, z), navy)
			part("Head", V(2.5, 1, 3.4), V(x, 12.3, z), zinc)
			part(
				"Lens",
				V(0.12, 6, 0.45),
				V(x - 1.1 * s, 6.4, z),
				if i % 3 == 0 then honey else mint,
				light
			)
			part("Marker", V(0.17, 0.55, 3.1), V(x - 1.05 * s, 0.7, z), brass)
			-- Broken silhouettes beyond the sea wall.
			local height = 14 + (7 * i + 3 * s) % 19
			part(
				"Silo",
				V(9, height, 12),
				V((43 + i % 3 * 6) * s, height / 2 - 3, z - 8),
				navy,
				Enum.Material.Concrete
			)
			round("Vent", 3.5, height + 6, V((43 + i % 3 * 6) * s, height / 2, z - 8), iron)
		end
	end
	local random = Random.new(470)
	for _ = 1, 44 do
		local pos = V(random:NextNumber(-29, 29), -2.56, random:NextNumber(-154, -31))
		local glint = part("Ripple", V(random:NextNumber(0.7, 3.3), 0.035, 0.085), pos, mint, light)
		glint.Transparency = 0.66
	end

	local function deck(z: number, depth: number)
		part("Deck", V(64, 3.8, depth), V(0, -1.9, z), iron, Enum.Material.Slate, true)
		for _, s in sides do
			part("Lip", V(64, 0.55, 0.16), V(0, -0.48, z + s * depth / 2), teal)
			part("Track", V(0.28, 0.04, depth), V(8 * s, 0.025, z), zinc)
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
	deck(1.5, 27)
	deck(-24.5, 13)
	deck(-90, 16)
	deck(-184.5, 61)
	for _, z in { -8, -27, -95, -158, -181, -193 } do
		arrow(0, z)
	end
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

	local function float(x: number, z: number, brittle: boolean?)
		if brittle then
			local plate = part(
				"Breakaway",
				V(8, 1, 7),
				V(x, -0.5, z),
				brass,
				Enum.Material.DiamondPlate,
				true
			)
			table.insert(fragile, plate)
			return
		end
		part("Float", V(9, 1.8, 8), V(x, -0.9, z), zinc, Enum.Material.Concrete, true)
		part("Inset", V(7.8, 0.025, 6.7), V(x, 0.02, z), iron, Enum.Material.DiamondPlate)
		part("LeadingEdge", V(7.9, 0.23, 0.23), V(x, -0.18, z + 4), mint, light)
		part("Waymark", V(3.6, 0.04, 0.22), V(x, 0.04, z - 3), mint, light)
		for _, s in sides do
			part("Fender", V(0.38, 1.9, 6.6), V(x + s * 4, -1.02, z), navy)
		end
	end

	-- Four jumps with wide landing strips, then a split chain of amber
	-- breakaways. Even the offset jumps leave overlapping take-off lanes.
	float(0, -39)
	for _, s in sides do
		float(6 * s, -50.5)
		float(11 * s, -62.5)
		float(6 * s, -74)
		float(5 * s, -106)
		float(10 * s, -117, true)
		float(14 * s, -128)
		float(9 * s, -139, true)
		float(5 * s, -148)
	end
	float(0, -128)
	for _, z in { -49, -72, -112, -138 } do
		for _, s in sides do
			local buoy = V(24 * s, -2.5, z)
			round("Buoy", 2.7, 1.2, buoy, rust)
			round("Mast", 0.55, 3, buoy + V(0, 1.4, 0), brass)
			round("Beacon", 0.7, 0.58, buoy + V(0, 3, 0), honey, false, light)
		end
	end

	local function span(z: number, title: string, subtitle: string)
		for _, s in sides do
			local at = V(s * 17, 6, z)
			part("Upright", V(2.2, 16, 3), at, iron)
			part("Rib", V(2.6, 1.6, 3.5), at + V(0, -5, 0), brass)
			part("Brace", V(1.6, 10, 2.2), CF(at - V(3 * s, -3, 0)) * turn(0, 0, 0.73 * s), navy)
			lamp(part("Tube", V(0.35, 7, 0.25), at + V(0, 0, 1.55), mint, light), mint, 15)
			part("Pipe", V(1.5, 19, 1.5), at + V(s * 2.2, 1, 0), teal)
		end
		part("Bridge", V(41, 4.5, 3.4), V(0, 13, z), navy)
		part("Trim", V(40, 0.25, 0.2), V(0, 15.1, z + 1.76), mint, light)
		panel(title, 22, 2.65, V(0, 13.59, z + 1.84), foam)
		panel(subtitle, 25, 1.4, V(0, 11.61, z + 1.84), honey)
	end
	span(-90, "02    /    중계소", "주황색 발판은 잠시 뒤 가라앉습니다")
	span(-157, "03    /    기록실", "관측기 네 대의 숫자를 촬영하세요")
	for _, s in sides do
		local x = 18 * s
		for i = 0, 4 do
			local p = V(x + s * i * 2.2, 3, -96)
			part("Filter", V(1.9, 9, 2.1), p, iron)
			part("Sleeve", V(2.1, 1, 2.3), p + V(0, 1, 0), if i % 2 == 0 then brass else teal)
		end
	end

	-- Four numbered stations, clockwise from the near left. The large
	-- medallion shows the station ID only. The server owns all photo clues.
	for i, point in { V(-17, 0, -168), V(-17, 0, -189), V(17, 0, -189), V(17, 0, -168) } do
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
		local x = 19 * s
		part("Bulkhead", V(26, 23, 3), V(x, 10, -204), navy, nil, true)
		part("DoorFrame", V(0.5, 13, 0.5), V(6.2 * s, 6, -202.42), honey, light)
		for i = 1, 5 do
			local edge = V((7.5 + 4.7 * (i - 1)) * s, 9.7, -202.27)
			part("Rib", V(0.8, 20, 0.8), edge, iron)
			part("Window", V(3.3, 7, 0.4), edge + V(2.3 * s, 2, 0), teal)
			part("Lamp", V(2.2, 0.34, 0.55), edge + V(2.3 * s, 5, 0), mint, light)
		end
		part("ExitGuide", V(0.3, 0.05, 15), V(s * 4, 0.04, -206), mint, light)
	end
	part("Lintel", V(12, 10, 3), V(0, 17, -204), navy, nil, true)
	panel("탈 출   /   EXIT", 11.8, 2.55, V(0, 13.55, -202.25), foam)
	dial(0, 19.4, -202)
	local gate = part("Gate", V(12, 12, 2.6), V(0, 6, -204), iron, Enum.Material.DiamondPlate, true)
	lettering(gate, "07", zinc)
	part("ConsoleStand", V(2.6, 2.7, 1.65), V(0, 1.35, -198), navy)
	local exit = part("Keypad", V(4.6, 2.7, 1.8), V(0, 3.31, -198), teal)
	exit.CanQuery = true
	lettering(exit, "암호 입력", foam)
	lamp(part("Socket", V(4.65, 0.21, 1.82), V(0, 4.7, -198), honey, light), honey, 13)
	part("Beyond", V(14, 13, 0.5), V(0, 6, -215), mint, light)

	world.Parent = workspace
	return {
		model = world,
		lobby = V(0, 4, 0),
		start = V(0, 4, -24),
		checkpoint = V(0, 4, -90),
		cameras = cameras,
		exit = exit,
		gate = gate,
		fragile = fragile,
		water = water,
	}
end

return Observatory
